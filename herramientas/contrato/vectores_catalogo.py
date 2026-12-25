"""Genera los vectores de los átomos reales del catálogo: pruebas/vectores/catalogo/ (T-007).

    python -I herramientas/contrato/vectores_catalogo.py                 (los escribe)
    python -I herramientas/contrato/vectores_catalogo.py --verificar     (no escribe; sale 1 si no están al día)

Lo esperado sale de la tabla de casos de este archivo y NO de la implementación de referencia: si se
calculara con ella, los vectores no probarían nada. correr.py los comprueba después contra la referencia.
Cubre las acciones de valor (establecer_valor), el inicio de un servicio, deshabilitar una tarea y las acciones de
aplicaciones, características, capacidades y comandos del ADR 0021; con otra acción en el catálogo, falla: hay que ampliarlo.
"""
import glob
import os
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico, crudo  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOTES = [os.path.join(RAIZ, 'catalogo', 'atomos', f'{t}.json') for t in ('registro', 'servicio', 'tarea_programada', 'appx',
                                                                        'caracteristica_opcional', 'capacidad', 'comando')]
AGRUPACION = os.path.join(RAIZ, 'catalogo', 'agrupacion', 'agrupacion.json')
AJUSTES = sorted(glob.glob(os.path.join(RAIZ, 'catalogo', 'ajustes', '*.json')))
DESTINO = os.path.join(RAIZ, 'pruebas', 'vectores', 'catalogo')

SID = 'S-1-5-21-1111111111-2222222222-3333333333-1001'
OTRO_SID = 'S-1-5-21-1111111111-2222222222-3333333333-500'  # la cuenta con la que se elevó
FAMILIAS = ['Home', 'Pro', 'Education', 'Enterprise', 'LTSC', 'IoT', 'Server', 'S', 'SE']
ENTORNO = {'arquitectura': 'x64', 'build': 26100, 'ubr': 1, 'familia': 'Pro', 'proceso': OTRO_SID, 'usuario_destino': SID,
           'motor_acciones': {'registro': ['crear_clave', 'eliminar_valor', 'establecer_valor'], 'servicio': ['establecer_inicio'],
                              'tarea_programada': ['deshabilitar', 'habilitar'], 'appx': ['desaprovisionar', 'desinstalar'],
                              'caracteristica_opcional': ['deshabilitar', 'habilitar'], 'capacidad': ['quitar'], 'comando': ['ejecutar']}}
NUEVOS = ('appx', 'caracteristica_opcional', 'capacidad', 'comando')


def documento(tema, adr, atomos, casos, **mas):
    return {'formato': 'vectores-contrato', 'version_esquema': '1.0.0', 'tema': tema, 'adr': adr, 'atomos': atomos,
            'casos': [{'hallazgo': 'T-007', **c} for c in casos], **mas}


def clave(a, sid=SID):
    return ('HKLM' if de_sistema(a) else f'HKU\\{sid}') + '\\' + a['objetivo']['ruta']


def de_sistema(a):
    return a['alcance'] == 'sistema'


def otra_cuenta(a, e):
    """Una aplicación o un comando de una cuenta no se tocan si el programa se elevó con otra (ADR 0021)."""
    return a['tipo'] in ('appx', 'comando') and not de_sistema(a) and e.get('usuario_destino') not in (None, e['proceso'])


def vuelve(a):
    """Una aplicación que se puede volver a registrar está aprovisionada; una de la Tienda, no."""
    return not irreversible(a) or a['accion'] == 'desaprovisionar'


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
    """El servicio, la tarea, la aplicación, la característica, la capacidad o el comando de este átomo, como lo deja
    (cambiado) o como suele venir."""
    n = a['objetivo'].get('nombre')
    if a['tipo'] == 'appx':
        if a['accion'] == 'desaprovisionar':
            return app(n, True, not cambiado)
        return app(n, not cambiado, vuelve(a))
    if a['tipo'] == 'caracteristica_opcional':
        return {'caracteristicas': {n: {'estado': 'deshabilitada' if cambiado else 'habilitada'}}}
    if a['tipo'] == 'capacidad':
        return {'capacidades': {n: {'estado': 'no_presente' if cambiado else 'instalada'}}}
    if a['tipo'] == 'comando':
        return {'comandos': {a['id']: {'actual': '0' if cambiado else '1', 'deja': '0'}}}
    if a['tipo'] == 'tarea_programada':
        return {'tareas': {a['objetivo']['carpeta'] + a['objetivo']['nombre']: {'habilitada': not cambiado}}}
    return servicio(a, a['valor'] if cambiado else 'automatico', corre=corre)


def servicio(a, inicio, retrasado=False, corre=False):
    clase = {'clase': 'plantilla'} if a['objetivo']['por_usuario'] else {}
    return {'servicios': {a['objetivo']['nombre']: {'inicio': inicio, 'retrasado': retrasado, 'en_ejecucion': corre, **clase}}}


def app(n, instalado, aprovisionado):
    return {'apps': {n: {'instalado': instalado, 'aprovisionado': aprovisionado}}}


def filas_nuevas(a):
    """Detección de los tipos del ADR 0021: (nombre, equipo, resultado)."""
    n = a['objetivo'].get('nombre')
    if a['tipo'] == 'appx' and a['accion'] == 'desaprovisionar':
        return [('aplicado', app(n, True, False), 'aplicado'), ('sin-aplicar', app(n, True, True), 'no_aplicado'),
                ('solo-aprovisionada', app(n, False, True), 'no_aplicado'), ('no-existe', {}, 'aplicado')]
    if a['tipo'] == 'appx' and vuelve(a):
        return [('aplicado', app(n, False, True), 'aplicado'), ('sin-aplicar', app(n, True, True), 'no_aplicado'),
                ('sin-copia-local', app(n, True, False), 'sin_copia_local'), ('no-existe', {}, 'aplicado')]
    if a['tipo'] == 'appx':
        return [('quitada-y-aprovisionada', app(n, False, True), 'aplicado'), ('sin-aplicar', app(n, True, False), 'no_aplicado'),
                ('aprovisionada', app(n, True, True), 'no_aplicado'), ('no-existe', {}, 'aplicado')]
    if a['tipo'] == 'caracteristica_opcional':
        e = [('habilitada', 'no_aplicado'), ('habilitada_pendiente', 'no_aplicado'), ('deshabilitada', 'aplicado'),
             ('deshabilitada_pendiente', 'aplicado'), ('deshabilitada_sin_carga', 'aplicado')]
        return [(x.replace('_', '-'), {'caracteristicas': {n: {'estado': x}}}, r) for x, r in e] + [('no-existe', {}, 'no_aplicable')]
    if a['tipo'] == 'capacidad':
        e = [('instalada', 'no_aplicado'), ('no_presente', 'aplicado'), ('no_presente_pendiente', 'aplicado')]
        return [(x.replace('_', '-'), {'capacidades': {n: {'estado': x}}}, r) for x, r in e] + [('no-existe', {}, 'no_aplicable')]
    return [('aplicado', equipo(a, True), 'aplicado'), ('sin-aplicar', equipo(a, False), 'no_aplicado')]


def deteccion_nuevos(atomos):
    casos = [{'caso': f'{i}-{n}', 'atomo': i, 'equipo': e, 'espera': r} for i, a in atomos.items() for n, e, r in filas_nuevas(a)]
    return documento('deteccion', '0021', atomos, casos, version_esquema='1.4.0')


def previo_nuevo(a, cambiado=False):
    """El estado previo que guarda un tipo del ADR 0021."""
    if a['tipo'] == 'comando':
        return {'valor_inicial': '0' if cambiado else '1'}
    return list(list(equipo(a, cambiado).values())[0].values())[0]


def ida_y_vuelta_nuevos(atomos):
    casos = []
    for i, a in atomos.items():
        antes, despues = equipo(a, False), equipo(a, True)
        fin = {'equipo_final': despues} if irreversible(a) else {'reversion': {'resultado': 'revertido'}}
        casos.append({'caso': f'{i}-de-fabrica', 'atomo': i, 'equipo': antes,
                      'espera': {'resultado': 'aplicado', 'estado_previo': previo_nuevo(a), 'equipo_aplicado': despues, **fin}})
        if not (a['tipo'] == 'appx' and a['accion'] == 'desinstalar' and not vuelve(a)):  # quitada y sin aprovisionar ya no está
            casos.append({'caso': f'{i}-ya-aplicado', 'atomo': i, 'equipo': despues,
                          'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': previo_nuevo(a, True)}})
        if a['tipo'] == 'appx':  # ausente: ya está hecho (ADR 0022)
            casos.append({'caso': f'{i}-no-existe', 'atomo': i, 'equipo': {}, 'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': {'aprovisionado': False, 'instalado': False}}})
        elif a['tipo'] != 'comando':
            casos.append({'caso': f'{i}-no-existe', 'atomo': i, 'equipo': {}, 'espera': {'resultado': 'omitido', 'error': {'codigo': 'OBJETIVO_INEXISTENTE'}}})
    return documento('ida_y_vuelta', '0021', atomos, casos, version_esquema='1.4.0')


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
    antes, despues = ({c: {} for c in ('servicios', 'tareas', 'apps', 'caracteristicas', 'capacidades', 'comandos')} for _ in range(2))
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
                         'entradas': [{'resultado': 'aplicado', 'estado_previo': (previo if es_registro(atomos[i]) else previo_nuevo if atomos[i]['tipo'] in NUEVOS
                                                                                  else previo_equipo)(atomos[i])} for i in aplica],
                         'intentos': [{'resultado': 'revertido'}] * len(aplica), 'registro_aplicado': puesto}}
             for c, registro, previo in [('todo-el-catalogo-sobre-otros-valores', cambiado, lambda a: previo_con(otro_dato(a))),
                                         ('todo-el-catalogo-sobre-un-perfil-vacio', {f'HKU\\{SID}': {}, 'HKLM': {}}, lambda a: nada)]]
    for c in casos:
        for donde in (c['equipo'], c['espera']['equipo_aplicado']):
            for k in [k for k, v in donde.items() if not v]:
                del donde[k]
    return documento('sesion', '0007', atomos, casos, version_esquema='1.4.0')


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


def edicion_sirve(a, familia):
    incluye = a['requisitos']['ediciones']['incluye']
    return incluye == ['*'] or familia in incluye


def filtro(atomos):
    """Los dos lados de cada límite de build que usa el catálogo; todas las ediciones y arquitecturas; y alcance."""
    for a in atomos.values():
        if a['requisitos']['arquitecturas']['incluye'] != ['*']:
            raise SystemExit(f'{a["id"]}: pide arquitectura: falta generar sus casos')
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
        e = {k: v for k, v in {**ENTORNO, **cambios}.items() if v is not None}

        def con_interruptor(a):
            r = espera(a)
            if r != 'MOTOR' and not edicion_sirve(a, e.get('familia')):
                return 'EDICION'  # después del motor y antes del build (ADR 0006)
            return r or ('USUARIO_DESTINO' if otra_cuenta(a, e) else None) or ('IRREVERSIBLE' if irreversible(a) and not opciones else None)
        motivos = {i: con_interruptor(a) for i, a in atomos.items()}
        while any(motivos[i] is None and any(motivos[d] for d in a['relaciones']['depende_de']) for i, a in atomos.items()):
            motivos = {i: 'DEPENDENCIA' if m is None and any(motivos[d] for d in atomos[i]['relaciones']['depende_de']) else m for i, m in motivos.items()}
        return {'caso': nombre, 'entorno': e, 'opciones': opciones or {}, 'detecciones': {}, 'espera': motivos}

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
    return documento('filtro', '0006', atomos, casos, version_esquema='1.4.0')


def plan(atomos):
    """De las características elegidas al plan, con la agrupación real (ADR 0011)."""
    doc = canonico.leer(AGRUPACION)[0]
    if any(atomos[d]['relaciones']['depende_de'] for a in atomos.values() for d in a['relaciones']['depende_de']):
        raise SystemExit('hay dependencias encadenadas: falta generar sus casos')
    tema = {t['id']: (t['orden'], t['id']) for t in doc['temas']}
    en_orden = sorted(doc['caracteristicas'], key=lambda c: (tema[c['tema']], c['id']))
    todas = [c['id'] for c in en_orden]
    choques = {tuple(sorted((c['id'], d['id']))) for c in en_orden for d in en_orden for x in c['atomos'] for y in d['atomos']
               if y in atomos[x]['relaciones']['conflictos']}

    entorno = {**ENTORNO, 'proceso': SID}  # elevado con la misma cuenta: así entran las aplicaciones (ADR 0021)

    def espera(elegidas, build, ubr, usuario=True):
        """Las características visibles, por tema e id; adentro, en su orden. Cada átomo, la primera vez."""
        def visible(x):
            return (not irreversible(atomos[x]) and lo_permite(atomos[x]['requisitos']['build'].get('rangos'), build, ubr)
                    and edicion_sirve(atomos[x], entorno['familia']) and (usuario or de_sistema(atomos[x])) and not otra_cuenta(atomos[x], entorno))
        orden = []
        for c in en_orden:
            sirven = [x for x in c['atomos'] if visible(x) and all(visible(d) for d in atomos[x]['relaciones']['depende_de'])]  # si no, DEPENDENCIA
            if c['id'] in elegidas and (c['aplicacion'] == 'los_compatibles' or sirven == c['atomos']):
                for x in sirven:
                    if any(d not in orden for d in atomos[x]['relaciones']['depende_de']):
                        raise SystemExit(f'{x}: depende de un átomo que no va antes en su opción: faltan los casos de arrastrados')
                    if x not in orden:
                        orden.append(x)
        pares = sorted({tuple(sorted((x, y))) for x in orden for y in atomos[x]['relaciones']['conflictos'] if y in orden})
        return {'conflictos': [list(p) for p in pares]} if pares else {'orden': orden, 'arrastrados': []}

    casos = []  # sin el interruptor de lo irreversible: marcarlo no lo aplica (RF-19)

    def caso(nombre, seleccion, build=26100, ubr=1):
        casos.append({'caso': nombre, 'seleccion': seleccion, 'entorno': {**entorno, 'build': build, 'ubr': ubr}, 'espera': espera(seleccion, build, ubr)})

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
    casos.append({'caso': 'sin-usuario-destino', 'seleccion': [c for c in todas if c not in {x for x, _ in choques}], 'entorno': {k: v for k, v in entorno.items() if k != 'usuario_destino'},
                  'espera': espera([c for c in todas if c not in {x for x, _ in choques}], 26100, 1, False)})
    return documento('plan', '0011', atomos, casos, version_esquema='1.4.0', agrupacion={'temas': doc['temas'],
                     'caracteristicas': [{k: v for k, v in c.items() if k != 'orden'} for c in doc['caracteristicas']]})  # no cambia el plan (ADR 0018)


def presente(a, catalogo):
    """Lo que suele haber en el valor que quita un eliminar_valor: lo que escribe otro átomo sobre lo mismo."""
    for x in a['relaciones']['conflictos']:
        b = catalogo.get(x)
        if b and b['accion'] == 'establecer_valor' and b['objetivo'] == a['objetivo']:
            return del_atomo(b)
    raise SystemExit(f'{a["id"]}: ningún átomo escribe el valor que quita')


def inicio_de(a, x):
    """El servicio de a con el inicio x, tal como lo ve el motor (el retrasado es automático con la marca)."""
    return servicio(a, 'automatico', True) if x == 'automatico_retrasado' else servicio(a, x)


def deteccion_ajustes(atomos, catalogo):
    """Los átomos de los ajustes (ADR 0024): quitar el valor de una directiva, habilitar y los valores de los desplegables."""
    casos = []
    for i, a in atomos.items():
        if a['accion'] == 'establecer_valor':
            casos += deteccion({i: a})['casos']
        elif a['accion'] == 'eliminar_valor':
            k, n = clave(a), a['objetivo']['nombre']
            filas = [('valor-presente', {k: {n: presente(a, catalogo)}}, 'no_aplicado'), ('valor-ausente', {k: {}}, 'aplicado'),
                     ('clave-ausente', vacio(a), 'aplicado')]
            if not de_sistema(a):
                filas.append(('presente-solo-en-la-otra-cuenta', {f'HKU\\{SID}': {}, clave(a, OTRO_SID): {n: presente(a, catalogo)}}, 'aplicado'))
            casos += [{'caso': f'{i}-{e}', 'atomo': i, 'usuario_destino': SID, 'registro': r, 'espera': x, 'hallazgo': 'ADR 0024'} for e, r, x in filas]
        elif a['tipo'] == 'servicio':  # vuelve al inicio que trae Windows limpio
            otros = [x for x in ('automatico', 'automatico_retrasado', 'manual', 'deshabilitado') if x != a['valor']]
            filas = [(f'inicio-{a["valor"].replace("_", "-")}', inicio_de(a, a['valor']), 'aplicado')]
            filas += [(f'inicio-{x.replace("_", "-")}', inicio_de(a, x), 'no_aplicado') for x in otros] + [('no-existe', {}, 'no_aplicable')]
            casos += [{'caso': f'{i}-{e}', 'atomo': i, 'equipo': q, 'espera': x, 'hallazgo': 'ADR 0024'} for e, q, x in filas]
        elif a['tipo'] == 'tarea_programada':
            t = a['objetivo']['carpeta'] + a['objetivo']['nombre']
            filas = [('habilitada', {'tareas': {t: {'habilitada': True}}}, 'aplicado'), ('deshabilitada', {'tareas': {t: {'habilitada': False}}}, 'no_aplicado'),
                     ('no-existe', {}, 'no_aplicable')]
            casos += [{'caso': f'{i}-{e}', 'atomo': i, 'equipo': q, 'espera': x, 'hallazgo': 'ADR 0024'} for e, q, x in filas]
        else:
            n = a['objetivo']['nombre']
            e = [('habilitada', 'aplicado'), ('habilitada_pendiente', 'aplicado'), ('deshabilitada', 'no_aplicado'),
                 ('deshabilitada_pendiente', 'no_aplicado'), ('deshabilitada_sin_carga', 'no_aplicable')]  # habría que bajar los archivos (ADR 0021)
            casos += [{'caso': f'{i}-{x.replace("_", "-")}', 'atomo': i, 'equipo': {'caracteristicas': {n: {'estado': x}}}, 'espera': r, 'hallazgo': 'ADR 0024'} for x, r in e]
            casos.append({'caso': f'{i}-no-existe', 'atomo': i, 'equipo': {}, 'espera': 'no_aplicable', 'hallazgo': 'ADR 0024'})
    return documento('deteccion', '0024', atomos, casos, version_esquema='1.5.0')


def ida_y_vuelta_ajustes(atomos, catalogo):
    casos = []
    nada = {'clave_existia': False, 'ancestro_existente': '', 'valor_existia': False}
    for i, a in atomos.items():
        if a['accion'] == 'establecer_valor':
            casos += ida_y_vuelta({i: a})['casos']
        elif a['accion'] == 'eliminar_valor':
            k, n, v = clave(a), a['objetivo']['nombre'], presente(a, catalogo)
            casos += [{'caso': f'{i}-valor-presente', 'atomo': i, 'usuario_destino': SID, 'registro': {k: {n: v}},
                       'espera': {'resultado': 'aplicado', 'estado_previo': previo_con(v), 'registro_aplicado': {k: {}}, 'reversion': {'resultado': 'revertido'}}},
                      {'caso': f'{i}-valor-ausente', 'atomo': i, 'usuario_destino': SID, 'registro': {k: {}},
                       'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': {'clave_existia': True, 'valor_existia': False}}},
                      {'caso': f'{i}-clave-ausente', 'atomo': i, 'usuario_destino': SID, 'registro': vacio(a),
                       'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': nada}}]
        elif a['tipo'] == 'servicio':
            p = lambda x: {'existia': True, 'inicio': x, 'en_ejecucion': False}
            casos += [{'caso': f'{i}-deshabilitado', 'atomo': i, 'equipo': inicio_de(a, 'deshabilitado'),
                       'espera': {'resultado': 'aplicado', 'estado_previo': p('deshabilitado'), 'equipo_aplicado': inicio_de(a, a['valor']),
                                  'reversion': {'resultado': 'revertido'}}},
                      {'caso': f'{i}-ya-aplicado', 'atomo': i, 'equipo': inicio_de(a, a['valor']),
                       'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': p(a['valor'])}},
                      {'caso': f'{i}-no-existe', 'atomo': i, 'equipo': {}, 'espera': {'resultado': 'omitido', 'error': {'codigo': 'OBJETIVO_INEXISTENTE'}}}]
        else:
            if a['tipo'] == 'tarea_programada':
                t = a['objetivo']['carpeta'] + a['objetivo']['nombre']
                de = lambda h: {'tareas': {t: {'habilitada': h}}}
                antes, despues, p0, p1 = de(False), de(True), {'existia': True, 'habilitada': False}, {'existia': True, 'habilitada': True}
            else:
                n = a['objetivo']['nombre']
                de = lambda s: {'caracteristicas': {n: {'estado': s}}}
                antes, despues, p0, p1 = de('deshabilitada'), de('habilitada'), {'estado': 'deshabilitada'}, {'estado': 'habilitada'}
            casos += [{'caso': f'{i}-deshabilitada', 'atomo': i, 'equipo': antes,
                       'espera': {'resultado': 'aplicado', 'estado_previo': p0, 'equipo_aplicado': despues, 'reversion': {'resultado': 'revertido'}}},
                      {'caso': f'{i}-ya-aplicado', 'atomo': i, 'equipo': despues, 'espera': {'resultado': 'ya_estaba_aplicado', 'estado_previo': p1}},
                      {'caso': f'{i}-no-existe', 'atomo': i, 'equipo': {}, 'espera': {'resultado': 'omitido', 'error': {'codigo': 'OBJETIVO_INEXISTENTE'}}}]
    casos = [{'hallazgo': 'ADR 0024', **c} for c in casos]
    return documento('ida_y_vuelta', '0024', atomos, casos, version_esquema='1.5.0')


def generar():
    """{nombre de archivo: texto}"""
    atomos = {}
    for a in [a for lote in LOTES for a in canonico.leer(lote)[0]['atomos']]:
        if a['accion'] not in ('establecer_valor', 'establecer_inicio', 'deshabilitar', 'desinstalar', 'desaprovisionar', 'quitar', 'ejecutar') \
                or a.get('valor') == 'automatico':
            raise SystemExit(f'{a["id"]}: no hay casos para {a["accion"]}')
        atomos[a['id']] = {k: v for k, v in a.items() if k != 'procedencia'}
    registro = {i: a for i, a in atomos.items() if es_registro(a)}
    nuevos = {i: a for i, a in atomos.items() if a['tipo'] in NUEVOS}
    resto = {i: a for i, a in atomos.items() if i not in registro and i not in nuevos}
    temas = {'deteccion': (deteccion, registro), 'ida-y-vuelta': (ida_y_vuelta, registro), 'deteccion-servicios-y-tareas': (deteccion_equipo, resto),
             'ida-y-vuelta-servicios-y-tareas': (ida_y_vuelta_equipo, resto), 'deteccion-aplicaciones': (deteccion_nuevos, nuevos),
             'ida-y-vuelta-aplicaciones': (ida_y_vuelta_nuevos, nuevos), 'sesion': (sesion, atomos), 'filtro': (filtro, atomos), 'plan': (plan, atomos)}
    salida = {n + '.json': canonico.archivo(f(x)) for n, (f, x) in temas.items()}
    de_ajustes = {a['id']: {k: v for k, v in a.items() if k != 'procedencia'} for f in AJUSTES for a in canonico.leer(f)[0]['atomos']}
    if de_ajustes:
        salida['deteccion-ajustes.json'] = canonico.archivo(deteccion_ajustes(de_ajustes, atomos))
        salida['ida-y-vuelta-ajustes.json'] = canonico.archivo(ida_y_vuelta_ajustes(de_ajustes, atomos))
    return salida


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
