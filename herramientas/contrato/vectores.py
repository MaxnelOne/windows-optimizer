"""Comprueba pruebas/vectores/contrato/*.json contra la implementación de referencia.

Formato de los archivos: pruebas/vectores/contrato/README.md. Los motores leen los mismos archivos.
"""
import copy
import glob
import json
import os
from concurrent.futures import ProcessPoolExecutor

if __package__ in (None, ''):
    from contrato import canonico, crudo, idatomo, referencia as ref
    from contrato.esquemas import Esquemas
else:
    from . import canonico, crudo, idatomo, referencia as ref
    from .esquemas import Esquemas

Registro = ref.Registro


def _codificacion(c, atomos, doc, esq):
    obtenido = crudo.legible(c['crudo']) or None
    if c['espera'] and crudo.codificar(**c['espera']) != c['crudo']:
        obtenido = 'no vuelve al mismo crudo'
    return obtenido, c['espera']


def _deteccion(c, atomos, doc, esq):
    return ref.detectar(atomos[c['atomo']], Registro(c.get('registro', {}), c.get('fallas'), c.get('equipo')), c.get('usuario_destino')), c['espera']


def _fotos(esperado, c, cuales):
    """Agrega cómo quedaron los servicios y las tareas; sin el campo en espera, igual que al empezar."""
    if 'equipo' in c:
        for k in cuales:
            esperado[k] = Registro({}, None, c['espera'].get(k, c['equipo'])).equipo


def _por_fuera(cambios, reg):
    for x in cambios:
        if 'equipo' in x:
            for clase, cosas in x['equipo'].items():
                for n, cambio in cosas.items():
                    if cambio is None:
                        del reg.equipo[clase][ref.m(n)]
                    else:
                        reg.equipo[clase][ref.m(n)].update(cambio)
            continue
        if x.get('borrar'):
            reg.borrar(x['ruta'])
            continue
        reg.crear(x['ruta'])
        if 'nombre' in x:
            reg.poner(x['ruta'], x['nombre'], crudo.codificar(**x['valor']))


def _ida_y_vuelta(c, atomos, doc, esq):
    c = {'registro': {}, 'usuario_destino': None, **c}
    reg = Registro(c['registro'], c.get('fallas'), c.get('equipo'))
    e = ref.aplicar(atomos[c['atomo']], reg, c['usuario_destino'])
    esperado = dict(c['espera'])
    _fotos(esperado, c, ('equipo_aplicado', 'equipo_final'))
    obtenido = {k: e[k] for k in ('resultado', 'error', 'estado_previo') if k in e}
    if 'estado_previo' not in esperado and 'estado_previo' in obtenido:
        del obtenido['estado_previo']  # el caso no lo afirma
    obtenido['registro_aplicado'] = reg.volcado()
    if 'equipo' in c:
        obtenido['equipo_aplicado'] = copy.deepcopy(reg.equipo)
    esperado['registro_aplicado'] = Registro(esperado.get('registro_aplicado', c['registro'])).volcado()
    _por_fuera(c.get('cambios_externos', []), reg)
    r = ref.revertir(e, reg, c.get('confirma', False))
    if r is not None:
        r.pop('frena', None)
        obtenido['reversion'] = r
    obtenido['registro_final'] = reg.volcado()
    if 'equipo' in c:
        obtenido['equipo_final'] = reg.equipo
    esperado['registro_final'] = Registro(esperado.get('registro_final', c['registro'])).volcado()
    return obtenido, esperado


def _reversion_varias(c, atomos, doc, esq):
    reg = Registro(c['registro'])
    entradas = ref.aplicar_plan([atomos[n] for n in c['aplica']], reg, c['usuario_destino'])[1]
    reg.separar(c.get('fallas_al_revertir'))

    def entre(i):
        if i == c.get('cambios_antes_de', {}).get('en'):
            _por_fuera(c['cambios_antes_de']['cambios'], reg)
    obtenido = {'intentos': ref.revertir_varias(entradas, c['revierte'], reg, c.get('falla_respaldo'), c.get('cancela'), entre), 'registro_final': reg.volcado()}
    return obtenido, {'intentos': c['espera'], 'registro_final': Registro(c.get('registro_final', c['registro'])).volcado()}


def _sesion(c, atomos, doc, esq):
    """Aplica un plan entero, cierra la sesión si quedó en_curso y revierte todo en orden inverso."""
    c = {'registro': {}, 'usuario_destino': None, **c}
    reg, lista = Registro(c['registro'], c.get('fallas'), c.get('equipo')), [atomos[n] for n in c['aplica']]
    estado, entradas = ref.aplicar_plan(lista, reg, c['usuario_destino'], c.get('falla_respaldo'),
                                        lambda: _por_fuera(c.get('cambios_entre_fases', []), reg), c.get('cancela'),
                                        c.get('opciones', {}).get('mostrar_irreversibles', False))
    esperado = dict(c['espera'])
    obtenido = {'estado': estado, 'entradas': [{k: e[k] for k in ('resultado', 'error', 'estado_previo') if k in e} for e in entradas],
                'registro_aplicado': reg.volcado()}
    if 'equipo' in c:
        obtenido['equipo_aplicado'] = copy.deepcopy(reg.equipo)
        _fotos(esperado, c, ('equipo_aplicado', 'equipo_final'))
    if estado == 'en_curso':
        detectados = [ref.detectar(a, reg, c['usuario_destino']) for a in lista]
        cerradas = ref.cerrar_interrumpida([(e['resultado'], d) for e, d in zip(entradas, detectados)])
        entradas = [{**e, 'resultado': r} for e, r in zip(entradas, cerradas)]
        obtenido['al_reabrir'] = cerradas
    if 'irreversibles' in esperado:  # las que quedan sin reversión en el respaldo y en la confirmación (ADR 0022)
        nombres = {idatomo.derivar_id(a): n for n, a in atomos.items()}
        obtenido['irreversibles'] = sorted(nombres[e['id_atomo']] for e in entradas if e.get('estrategia') == 'ninguna' and e['resultado'] != 'omitido')
    obtenido['intentos'] = ref.revertir_varias(entradas, list(range(len(entradas)))[::-1], reg)
    obtenido['registro_final'] = reg.volcado()
    if 'equipo' in c:
        obtenido['equipo_final'] = reg.equipo
    for k in ('registro_aplicado', 'registro_final'):
        esperado[k] = Registro(esperado.get(k, c['registro'])).volcado()
    return obtenido, esperado


def _espacio(c, atomos, doc, esq):
    if c.get('operacion') == 'aplicar':
        n = ref.espacio_para_aplicar(c['tamano'], c['claves_creadas'], c.get('otros', 0))
    else:
        n = ref.espacio_necesario(c['tamano'], c['claves_creadas'])
    return {'necesario': n, 'alcanza': c['libre'] >= n}, c['espera']


def _reversion_entrada(c, atomos, doc, esq):
    reg = Registro(c['registro'], c.get('fallas'))
    r = ref.revertir_entrada(c['entrada'], reg, c['motor_acciones'], esq, c.get('confirma', False))
    if r:
        r.pop('frena', None)
    return (r, reg.volcado()), (c['espera'], Registro(c.get('registro_final', c['registro'])).volcado())


def _deshecho(c, atomos, doc, esq):
    def resuelto(x):
        return ref.resolver(atomos[x['atomo']], x['usuario_destino'])
    entradas = [{'id_atomo': atomos[e['atomo']]['id'], 'objetivo_resuelto': resuelto({**c, **e}), 'resultado': e['resultado'],
                 'reversiones': e.get('reversiones', [])} for e in c['entradas']]
    return ref.deshecho_por_fuera(atomos[c['atomo']]['id'], resuelto(c), entradas, c['deteccion']), c['espera']


def _apertura(c, atomos, doc, esq):
    if 'manifiesto' in c:
        return ref.abrir_catalogo(c['manifiesto'], c['contenido']), c['espera']
    return 'usar' if ref.version_admitida(c['respaldo_version_esquema']) else 'rechazar', c['espera']


def _respaldo_anterior(c, atomos, doc, esq):
    """Un respaldo que escribió una versión anterior (P-57): se abre y se revierte en orden inverso, como lo hacía esa versión."""
    apertura = ref.leer_archivo({'texto': json.dumps(c['respaldo'])}, esq)[0]
    reg = Registro(c['registro'], None, c.get('equipo'))
    entradas = c['respaldo']['entradas']
    obtenido = {'apertura': apertura, 'intentos': ref.revertir_varias(entradas, list(range(len(entradas)))[::-1], reg), 'registro_final': reg.volcado()}
    if 'equipo' in c:
        obtenido['equipo_final'] = {k: {x['nombre']: {a: b for a, b in x.items() if a != 'nombre'} for x in v.values()} for k, v in reg.equipo.items() if v}
    return obtenido, c['espera']


def _requiere(c, atomos, doc, esq):
    return ref.juntar_requiere(c['entradas']), c['espera']


def _filtro(c, atomos, doc, esq):
    det = {atomos[n]['id']: d for n, d in c['detecciones'].items()}
    motivos = ref.filtrar(list(atomos.values()), c['entorno'], c['opciones'], det, esq)
    return {n: motivos[atomos[n]['id']] for n in c['espera']}, c['espera']


def _plan(c, atomos, doc, esq):
    ids = {n: a['id'] for n, a in atomos.items()}
    nombres = {i: n for n, i in ids.items()}
    g = {'temas': doc['agrupacion']['temas'],
         'caracteristicas': [{**x, 'atomos': [ids[n] for n in x['atomos']]} for x in doc['agrupacion']['caracteristicas']]}
    lista = list(atomos.values())
    motivos = ref.filtrar(lista, c['entorno'], {}, {}, esq)
    p = ref.planificar(c['seleccion'], g, lista, motivos)
    if 'conflictos' in p:
        return {'conflictos': [sorted(nombres[i] for i in par) for par in p['conflictos']]}, c['espera']
    obtenido = {'orden': [nombres[i] for i in p['orden']], 'arrastrados': sorted(nombres[i] for i in p['arrastrados'])}
    if 'resultados' in c:
        r = ref.ejecutar(p['orden'], lista, {ids[n]: v for n, v in c['resultados'].items()})
        obtenido['resultados'] = {nombres[i]: v for i, v in r.items()}
    return obtenido, c['espera']


def _interrupcion(c, atomos, doc, esq):
    return ref.cerrar_interrumpida(c['entradas']), c['espera']


def _raiz(c, atomos, doc, esq):
    return ref.raiz_segura(c.get('carpeta')), c['espera']


def _carpeta(c, atomos, doc, esq):
    return ref.abrir_carpeta(c['carpeta'], esq), c['espera']


def _vista(c, atomos, doc, esq):
    reg = Registro(c['registro'], c.get('fallas'))
    otro = Registro(c.get('registro_independiente', c['registro']), c.get('fallas_independiente'))
    return ref.comprobar_vista(atomos, reg, otro, c['usuario_destino'], c.get('simulacion', False)), c['espera']


def _arbol(c, atomos, doc, esq):
    nombres = {a['id']: n for n, a in atomos.items()}
    g = {**doc['agrupacion'], 'caracteristicas': [{**x, 'atomos': [atomos[n]['id'] for n in x['atomos']]} for x in doc['agrupacion']['caracteristicas']]}
    lista, det = list(atomos.values()), {atomos[n]['id']: d for n, d in c.get('detecciones', {}).items()}
    motivos = ref.filtrar(lista, c['entorno'], c.get('opciones', {}), det, esq)
    arbol = ref.Arbol(g, lista, motivos, det)
    if 'toca' not in c:
        return arbol.mostrar(c['marcadas']), c['espera']
    marcadas, fuera, elegir = arbol.tocar(c['toca']['clase'], c['toca']['id'], c['marcadas'])
    p = ref.planificar(marcadas, g, lista, motivos)
    return {'marcadas': sorted(marcadas), 'desmarcadas': fuera, 'elegir': elegir, 'plan': [nombres[x] for x in p.get('orden', [])]}, c['espera']


def _ajuste(c, atomos, doc, esq):
    return ref.estado_ajuste(c['ajuste'], c['detecciones'], set(c.get('visibles', c['detecciones'])), c.get('ausente', False)), c['espera']


TEMAS = {'ajuste': _ajuste, 'arbol': _arbol, 'vista': _vista, 'carpeta': _carpeta, 'sesion': _sesion, 'espacio': _espacio, 'codificacion': _codificacion, 'reversion_entrada': _reversion_entrada, 'deshecho': _deshecho, 'apertura': _apertura, 'respaldo_anterior': _respaldo_anterior, 'requiere': _requiere, 'deteccion': _deteccion, 'ida_y_vuelta': _ida_y_vuelta, 'reversion_varias': _reversion_varias,
         'filtro': _filtro, 'plan': _plan, 'interrupcion': _interrupcion, 'raiz': _raiz}


_PROCESO = {}  # en cada proceso de la tanda: los esquemas y los archivos ya leídos


def _tanda(trabajo):
    """Corre los casos [desde, hasta) de un archivo en un proceso aparte. Devuelve [(obtenido, esperado)]."""
    f, desde, hasta = trabajo
    if 'esquemas' not in _PROCESO:
        _PROCESO['esquemas'] = Esquemas()
    if f not in _PROCESO:
        _PROCESO[f] = canonico.leer(f)[0]
    doc = _PROCESO[f]
    return [TEMAS[doc['tema']](c, doc.get('atomos', {}), doc, _PROCESO['esquemas']) for c in doc['casos'][desde:hasta]]


def correr(directorio, esquemas, procesos=1):
    """[(archivo, caso, hallazgo, obtenido, esperado)] y problemas de los archivos en sí.
    procesos > 1 reparte los casos entre procesos; el resultado es el mismo y en el mismo orden."""
    filas, problemas, docs = [], [], []
    for f in sorted(glob.glob(os.path.join(directorio, '*.json'))):
        doc, texto = canonico.leer(f)
        nombre = os.path.basename(f)
        if texto != canonico.archivo(doc):
            problemas.append(f'{nombre}: no está en forma canónica')
        atomos = doc.get('atomos', {})
        for n, a in atomos.items():
            if a['tipo'] in idatomo.PREFIJO and idatomo.derivar_id(a) != a['id']:
                problemas.append(f'{nombre}: el id de {n} no es el derivado')
        # lo de una acción provisional va en archivos provisional-*, y al revés (D-09)
        provisional = any((a['tipo'], a['accion']) in esquemas.acciones_provisionales() for a in atomos.values())
        if 'entrada' in doc['casos'][0]:
            provisional = any((c['entrada']['tipo'], c['entrada']['accion']) in esquemas.acciones_provisionales() for c in doc['casos'])
        if not provisional == nombre.startswith('provisional-') == (doc.get('estado') == 'provisional'):
            problemas.append(f'{nombre}: mal marcado como provisional')
        casos = [c['caso'] for c in doc['casos']]
        if len(set(casos)) != len(casos):
            problemas.append(f'{nombre}: casos repetidos')
        docs.append((f, nombre, doc))
    if procesos <= 1:
        resultados = [TEMAS[doc['tema']](c, doc.get('atomos', {}), doc, esquemas) for f, _, doc in docs for c in doc['casos']]
    else:
        total = sum(len(doc['casos']) for _, _, doc in docs)
        paso = max(1, -(-total // (procesos * 8)))
        trabajos = [(f, i, i + paso) for f, _, doc in docs for i in range(0, len(doc['casos']), paso)]
        with ProcessPoolExecutor(procesos) as pool:
            resultados = [r for parte in pool.map(_tanda, trabajos) for r in parte]
    casos = [(nombre, c) for _, nombre, doc in docs for c in doc['casos']]
    for (nombre, c), (obtenido, esperado) in zip(casos, resultados):
        filas.append((nombre, c['caso'], c['hallazgo'], obtenido, esperado))
    return filas, problemas
