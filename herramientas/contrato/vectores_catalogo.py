"""Genera los vectores de los átomos reales del catálogo: pruebas/vectores/catalogo/ (T-007).

    python -I herramientas/contrato/vectores_catalogo.py                 (los escribe)
    python -I herramientas/contrato/vectores_catalogo.py --verificar     (no escribe; sale 1 si no están al día)

Lo esperado sale de la tabla de casos de este archivo y NO de la implementación de referencia: si se
calculara con ella, los vectores no probarían nada. correr.py los comprueba después contra la referencia.
Cubre las acciones de valor (establecer_valor), el inicio de un servicio y deshabilitar una tarea; con otra acción en
el catálogo, falla: hay que ampliarlo.
"""
import os
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico, crudo  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOTES = [os.path.join(RAIZ, 'catalogo', 'atomos', f'{t}.json') for t in ('registro', 'servicio', 'tarea_programada')]
AGRUPACION = os.path.join(RAIZ, 'catalogo', 'agrupacion', 'agrupacion.json')
DESTINO = os.path.join(RAIZ, 'pruebas', 'vectores', 'catalogo')

SID = 'S-1-5-21-1111111111-2222222222-3333333333-1001'
OTRO_SID = 'S-1-5-21-1111111111-2222222222-3333333333-500'  # la cuenta con la que se elevó
FAMILIAS = ['Home', 'Pro', 'Education', 'Enterprise', 'LTSC', 'IoT', 'Server', 'S', 'SE']
ENTORNO = {'arquitectura': 'x64', 'build': 26100, 'ubr': 1, 'familia': 'Pro', 'proceso': OTRO_SID, 'usuario_destino': SID,
           'motor_acciones': {'registro': ['crear_clave', 'eliminar_valor', 'establecer_valor'], 'servicio': ['establecer_inicio'],
                              'tarea_programada': ['deshabilitar', 'habilitar']}}


def documento(tema, adr, atomos, casos, **mas):
    return {'formato': 'vectores-contrato', 'version_esquema': '1.0.0', 'tema': tema, 'adr': adr, 'atomos': atomos,
            'casos': [{'hallazgo': 'T-007', **c} for c in casos], **mas}


def clave(a, sid=SID):
    return ('HKLM' if de_sistema(a) else f'HKU\\{sid}') + '\\' + a['objetivo']['ruta']


def de_sistema(a):
    return a['objetivo'].get('colmena', 'HKLM') == 'HKLM'


def irreversible(a):
    return a['reversion']['reversibilidad'] == 'irreversible'


def vacio(a):
    return {'HKLM' if de_sistema(a) else f'HKU\\{SID}': {}}


def del_atomo(a):
    return {'tipo_dato': a['tipo_dato'], 'valor': a['valor']}


def otro_dato(a):
    """Mismo tipo, otro valor."""
    if a['tipo_dato'] == 'REG_DWORD':
        return {'tipo_dato': 'REG_DWORD', 'valor': 0 if a['valor'] else 1}
    if a['tipo_dato'] == 'REG_SZ':
        return {'tipo_dato': 'REG_SZ', 'valor': a['valor'] + '1'}
    raise SystemExit(f'{a["id"]}: falta decir cuál es "otro dato" de {a["tipo_dato"]}')


def otro_tipo(a):
    """El mismo número o texto escrito con otro tipo: se lee igual, pero no es lo mismo (P-15)."""
    if a['tipo_dato'] == 'REG_DWORD':
        return {'tipo_dato': 'REG_SZ', 'valor': str(a['valor'])}
    if a['valor'].isdecimal():
        return {'tipo_dato': 'REG_DWORD', 'valor': int(a['valor'])}
    return {'tipo_dato': 'REG_EXPAND_SZ', 'valor': a['valor']}


def previo_con(v):
    return {'clave_existia': True, 'valor_existia': True, 'crudo': crudo.codificar(v['tipo_dato'], v['valor']), **v}


def es_registro(a):
    return a['tipo'] == 'registro'


def equipo(a, cambiado, corre=False):
    """El servicio o la tarea de este átomo, como lo deja (cambiado) o como suele venir."""
    if a['tipo'] == 'tarea_programada':
        return {'tareas': {a['objetivo']['carpeta'] + a['objetivo']['nombre']: {'habilitada': not cambiado}}}
    return servicio(a, a['valor'] if cambiado else 'automatico', corre=corre)


def servicio(a, inicio, retrasado=False, corre=False):
    clase = {'clase': 'plantilla'} if a['objetivo']['por_usuario'] else {}
    return {'servicios': {a['objetivo']['nombre']: {'inicio': inicio, 'retrasado': retrasado, 'en_ejecucion': corre, **clase}}}


def deteccion_equipo(atomos):
    casos = []
    for i, a in atomos.items():
        filas = [('aplicado', equipo(a, True), 'aplicado'), ('sin-aplicar', equipo(a, False), 'no_aplicado'), ('no-existe', {}, 'no_aplicable')]
        if a['tipo'] == 'servicio':
            filas += [(f'inicio-{x}', servicio(a, x), 'aplicado' if x == a['valor'] else 'no_aplicado') for x in ('manual', 'deshabilitado')]
            filas += [('inicio-diferido', servicio(a, 'automatico', True), 'no_aplicado'), ('aplicado-y-en-ejecucion', equipo(a, True, True), 'aplicado')]
        casos += [{'caso': f'{i}-{n}', 'atomo': i, 'equipo': e, 'espera': r} for n, e, r in filas]
    return documento('deteccion', '0019', atomos, casos)


def previo_equipo(a, inicio='automatico', corre=False):
    return {'existia': True, **({'habilitada': True} if a['tipo'] == 'tarea_programada' else {'inicio': inicio, 'en_ejecucion': corre})}


def ida_y_vuelta_equipo(atomos):
    casos = []
    for i, a in atomos.items():
        filas = [('de-fabrica', equipo(a, False), equipo(a, True), previo_equipo(a))]
        if a['tipo'] == 'servicio':
            filas += [('en-ejecucion', equipo(a, False, True), equipo(a, True, True), previo_equipo(a, corre=True)),
                      ('diferido', servicio(a, 'automatico', True), servicio(a, a['valor'], True), previo_equipo(a, 'automatico_retrasado'))]
        casos += [{'caso': f'{i}-{n}', 'atomo': i, 'equipo': antes, 'espera': {'resultado': 'aplicado', 'estado_previo': p, 'equipo_aplicado': despues,
                   'reversion': {'resultado': 'revertido'}}} for n, antes, despues, p in filas]
        hecho = {'existia': True, 'habilitada': False} if a['tipo'] == 'tarea_programada' else previo_equipo(a, a['valor'])
        casos.append({'caso': f'{i}-ya-aplicado', 'atomo': i, 'equipo': equipo(a, True), 'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': hecho}})
        casos.append({'caso': f'{i}-no-existe', 'atomo': i, 'equipo': {}, 'espera': {'resultado': 'omitido', 'error': {'codigo': 'OBJETIVO_INEXISTENTE'}}})
    return documento('ida_y_vuelta', '0019', atomos, casos)


def deteccion(atomos):
    casos = []
    for i, a in atomos.items():
        k, n = clave(a), a['objetivo']['nombre']
        for estado, registro, espera in [
                ('aplicado', {k: {n: del_atomo(a)}}, 'aplicado'),
                ('otro-dato', {k: {n: otro_dato(a)}}, 'no_aplicado'),
                ('otro-tipo', {k: {n: otro_tipo(a)}}, 'no_aplicado'),
                ('valor-ausente', {k: {}}, 'no_aplicado'),
                ('clave-ausente', vacio(a), 'no_aplicado'),
                ('aplicado-solo-en-la-otra-cuenta', {f'HKU\\{SID}': {}, clave(a, OTRO_SID): {n: del_atomo(a)}}, 'no_aplicado')]:
            if de_sistema(a) and estado.endswith('otra-cuenta'):
                continue  # no depende de la cuenta
            casos.append({'caso': f'{i}-{estado}', 'atomo': i, 'usuario_destino': SID, 'registro': registro, 'espera': espera})
    return documento('deteccion', '0004', atomos, casos)


def ida_y_vuelta(atomos):
    """Aplicar deja el valor; revertir deja el registro igual que al empezar (por eso falta registro_final).
    Lo irreversible no tiene reversión: el registro queda como lo dejó el cambio."""
    casos = []
    for i, a in atomos.items():
        k, n = clave(a), a['objetivo']['nombre']
        puesto = {k: {n: del_atomo(a)}}
        for estado, registro, previo in [
                ('otro-dato', {k: {n: otro_dato(a)}}, previo_con(otro_dato(a))),
                ('otro-tipo', {k: {n: otro_tipo(a)}}, previo_con(otro_tipo(a))),
                ('valor-ausente', {k: {}}, {'clave_existia': True, 'valor_existia': False}),
                ('clave-ausente', vacio(a), {'clave_existia': False, 'ancestro_existente': '', 'valor_existia': False})]:
            fin = {'registro_final': puesto} if irreversible(a) else {'reversion': {'resultado': 'revertido'}}
            casos.append({'caso': f'{i}-{estado}', 'atomo': i, 'usuario_destino': SID, 'registro': registro,
                          'espera': {'resultado': 'aplicado', 'estado_previo': previo, 'registro_aplicado': puesto, **fin}})
        casos.append({'caso': f'{i}-ya-aplicado', 'atomo': i, 'usuario_destino': SID, 'registro': puesto,
                      'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': previo_con(del_atomo(a))}})
    return documento('ida_y_vuelta', '0007', atomos, casos)


def sesion(atomos):
    """Todo el catálogo en un solo plan, sin el segundo átomo de cada par en conflicto ni lo irreversible."""
    aplica = []
    for i in atomos:
        if not irreversible(atomos[i]) and not set(atomos[i]['relaciones']['conflictos']) & set(aplica):
            aplica.append(i)
    puesto, cambiado = {}, {}
    antes, despues = {'servicios': {}, 'tareas': {}}, {'servicios': {}, 'tareas': {}}
    for i in aplica:
        a = atomos[i]
        if not es_registro(a):
            for donde, ya in ((antes, False), (despues, True)):
                for k, v in equipo(a, ya).items():
                    donde[k].update(v)
            continue
        puesto.setdefault(clave(a), {})[a['objetivo']['nombre']] = del_atomo(a)
        cambiado.setdefault(clave(a), {})[a['objetivo']['nombre']] = otro_dato(a)
    nada = {'clave_existia': False, 'ancestro_existente': '', 'valor_existia': False}
    casos = [{'caso': c, 'aplica': aplica, 'usuario_destino': SID, 'registro': registro, 'equipo': antes,
              'espera': {'estado': 'completo', 'equipo_aplicado': despues,
                         'entradas': [{'resultado': 'aplicado', 'estado_previo': (previo if es_registro(atomos[i]) else previo_equipo)(atomos[i])} for i in aplica],
                         'intentos': [{'resultado': 'revertido'}] * len(aplica), 'registro_aplicado': puesto}}
             for c, registro, previo in [('todo-el-catalogo-sobre-otros-valores', cambiado, lambda a: previo_con(otro_dato(a))),
                                         ('todo-el-catalogo-sobre-un-perfil-vacio', {f'HKU\\{SID}': {}, 'HKLM': {}}, lambda a: nada)]]
    return documento('sesion', '0007', atomos, casos)


def lo_permite(rangos, build, ubr):
    """Escrito aparte de la referencia, a partir del ADR 0006."""
    if rangos is None:
        return True
    for r in rangos:
        if 'familias' in r:
            raise SystemExit('rangos con familias: falta generar sus casos')
        if r['minimo'] < build <= r.get('maximo', build) or (build == r['minimo'] and ubr >= r.get('ubr_minimo', 0)):
            return True
    return False


def filtro(atomos):
    """Los dos lados de cada límite de build que usa el catálogo; todas las ediciones y arquitecturas; y alcance."""
    for a in atomos.values():
        if a['requisitos']['ediciones']['incluye'] != ['*'] or a['requisitos']['arquitecturas']['incluye'] != ['*']:
            raise SystemExit(f'{a["id"]}: pide edición o arquitectura: falta generar sus casos')
    puntos = {(19045, 6000), (26100, 1)}
    for a in atomos.values():
        for r in a['requisitos']['build'].get('rangos', []):
            u = r.get('ubr_minimo', 0)
            puntos |= {(r['minimo'] - 1, 9999), (r['minimo'], u), (r['minimo'] + 1, 0)}
            if u:
                puntos.add((r['minimo'], u - 1))
            if 'maximo' in r:
                puntos |= {(r['maximo'], max(u, 9999)), (r['maximo'] + 1, 0)}

    def caso(nombre, espera, opciones=None, **cambios):
        def con_interruptor(a):
            return espera(a) or ('IRREVERSIBLE' if irreversible(a) and not opciones else None)
        e = {k: v for k, v in {**ENTORNO, **cambios}.items() if v is not None}
        return {'caso': nombre, 'entorno': e, 'opciones': opciones or {}, 'detecciones': {}, 'espera': {i: con_interruptor(a) for i, a in atomos.items()}}

    def por_build(build, ubr):
        return lambda a: None if lo_permite(a['requisitos']['build'].get('rangos'), build, ubr) else 'BUILD'

    casos = [caso(f'build-{b}-{u}', por_build(b, u), build=b, ubr=u) for b, u in sorted(puntos)]
    casos += [caso(f'edicion-{canonico.minus_ascii(f)}', lambda a: None, familia=f) for f in FAMILIAS]
    casos += [caso('edicion-desconocida', lambda a: None, familia=None),
              caso('con-opciones-avanzadas', lambda a: None, {'mostrar_irreversibles': True}),
              caso('arquitectura-arm64', lambda a: None, arquitectura='arm64'),
              caso('elevado-con-la-misma-cuenta', lambda a: None, proceso=SID),
              caso('sin-usuario-destino', lambda a: None if de_sistema(a) else 'USUARIO_DESTINO', usuario_destino=None),
              caso('sin-usuario-destino-y-build-viejo', lambda a: por_build(19045, 6000)(a) or (None if de_sistema(a) else 'USUARIO_DESTINO'), usuario_destino=None, build=19045, ubr=6000),
              caso('motor-sin-establecer-valor', lambda a: 'MOTOR', motor_acciones={'registro': ['crear_clave', 'eliminar_valor']}),
              caso('motor-de-la-0.1', lambda a: None if es_registro(a) else 'MOTOR', motor_acciones={'registro': ENTORNO['motor_acciones']['registro']})]
    return documento('filtro', '0006', atomos, casos)


def plan(atomos):
    """De las características elegidas al plan, con la agrupación real (ADR 0011)."""
    doc = canonico.leer(AGRUPACION)[0]
    if any(a['relaciones']['depende_de'] for a in atomos.values()):
        raise SystemExit('hay dependencias: falta generar sus casos')
    tema = {t['id']: (t['orden'], t['id']) for t in doc['temas']}
    en_orden = sorted(doc['caracteristicas'], key=lambda c: (tema[c['tema']], c['id']))
    todas = [c['id'] for c in en_orden]
    choques = {tuple(sorted((c['id'], d['id']))) for c in en_orden for d in en_orden for x in c['atomos'] for y in d['atomos']
               if y in atomos[x]['relaciones']['conflictos']}

    def espera(elegidas, build, ubr, usuario=True):
        """Las características visibles, por tema e id; adentro, en su orden. Cada átomo, la primera vez."""
        orden = []
        for c in en_orden:
            sirven = [x for x in c['atomos'] if not irreversible(atomos[x]) and lo_permite(atomos[x]['requisitos']['build'].get('rangos'), build, ubr) and (usuario or de_sistema(atomos[x]))]
            if c['id'] in elegidas and (c['aplicacion'] == 'los_compatibles' or sirven == c['atomos']):
                orden += [x for x in sirven if x not in orden]
        pares = sorted({tuple(sorted((x, y))) for x in orden for y in atomos[x]['relaciones']['conflictos'] if y in orden})
        return {'conflictos': [list(p) for p in pares]} if pares else {'orden': orden, 'arrastrados': []}

    casos = []  # sin el interruptor de lo irreversible: marcarlo no lo aplica (RF-19)

    def caso(nombre, seleccion, build=26100, ubr=1):
        casos.append({'caso': nombre, 'seleccion': seleccion, 'entorno': {**ENTORNO, 'build': build, 'ubr': ubr}, 'espera': espera(seleccion, build, ubr)})

    for c in todas:
        caso('sola-' + c, [c])
    caso('ninguna', [])
    caso('todas', todas)
    for x, y in sorted(choques):
        caso(f'{x}-con-{y}', [x, y])
        for sobra in (x, y):
            resto = [c for c in todas if c != sobra]
            caso(f'todas-menos-{sobra}', resto)
            caso(f'todas-menos-{sobra}-elegidas-al-reves', resto[::-1])
            caso(f'todas-menos-{sobra}-en-windows-10', resto, 19045, 6000)
            caso(f'todas-menos-{sobra}-en-22621-2505', resto, 22621, 2505)
    for t in tema:
        for x in sorted({c for par in choques for c in par} | {''}):
            del_tema = [c['id'] for c in en_orden if c['tema'] == t]
            if x and x not in del_tema or not x and any(set(par) <= set(del_tema) for par in choques):
                continue
            caso(f'tema-{t}' + (f'-sin-{x}' if x else ''), [c for c in del_tema if c != x])
    casos.append({'caso': 'sin-usuario-destino', 'seleccion': [c for c in todas if c not in {x for x, _ in choques}], 'entorno': {k: v for k, v in ENTORNO.items() if k != 'usuario_destino'},
                  'espera': espera([c for c in todas if c not in {x for x, _ in choques}], 26100, 1, False)})
    return documento('plan', '0011', atomos, casos, agrupacion={'temas': doc['temas'],
                     'caracteristicas': [{k: v for k, v in c.items() if k != 'orden'} for c in doc['caracteristicas']]})  # no cambia el plan (ADR 0018)


def generar():
    """{nombre de archivo: texto}"""
    atomos = {}
    for a in [a for lote in LOTES for a in canonico.leer(lote)[0]['atomos']]:
        if a['accion'] not in ('establecer_valor', 'establecer_inicio', 'deshabilitar') or a.get('valor') == 'automatico':
            raise SystemExit(f'{a["id"]}: no hay casos para {a["accion"]}')
        atomos[a['id']] = {k: v for k, v in a.items() if k != 'procedencia'}
    registro = {i: a for i, a in atomos.items() if es_registro(a)}
    resto = {i: a for i, a in atomos.items() if i not in registro}
    temas = {'deteccion': (deteccion, registro), 'ida-y-vuelta': (ida_y_vuelta, registro), 'deteccion-servicios-y-tareas': (deteccion_equipo, resto),
             'ida-y-vuelta-servicios-y-tareas': (ida_y_vuelta_equipo, resto), 'sesion': (sesion, atomos), 'filtro': (filtro, atomos), 'plan': (plan, atomos)}
    return {n + '.json': canonico.archivo(f(x)) for n, (f, x) in temas.items()}


def desactualizados():
    """Archivos que no son los que se generarían hoy, de más o de menos."""
    esperado = generar()
    hay = {n for n in os.listdir(DESTINO) if n.endswith('.json')} if os.path.isdir(DESTINO) else set()
    mal = sorted(hay ^ set(esperado))
    for n in sorted(hay & set(esperado)):
        with open(os.path.join(DESTINO, n), 'rb') as f:
            if f.read() != esperado[n].encode('utf-8'):
                mal.append(n)
    return mal


def main(argv):
    if '--verificar' in argv:
        mal = desactualizados()
        print('RESULTADO:', f'FALLA: {mal}' if mal else 'OK')
        return 1 if mal else 0
    os.makedirs(DESTINO, exist_ok=True)
    for n, texto in generar().items():
        with open(os.path.join(DESTINO, n), 'w', encoding='utf-8', newline='\n') as f:
            f.write(texto)
        print('escrito: pruebas/vectores/catalogo/' + n)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
