"""Comprueba pruebas/vectores/contrato/*.json contra la implementación de referencia.

Formato de los archivos: pruebas/vectores/contrato/README.md. Los motores leen los mismos archivos.
"""
import glob
import os

if __package__ in (None, ''):
    from contrato import canonico, crudo, idatomo, referencia as ref
else:
    from . import canonico, crudo, idatomo, referencia as ref

Registro = ref.Registro


def _codificacion(c, atomos, doc, esq):
    obtenido = crudo.legible(c['crudo']) or None
    if c['espera'] and crudo.codificar(**c['espera']) != c['crudo']:
        obtenido = 'no vuelve al mismo crudo'
    return obtenido, c['espera']


def _deteccion(c, atomos, doc, esq):
    return ref.detectar(atomos[c['atomo']], Registro(c['registro'], c.get('fallas')), c['usuario_destino']), c['espera']


def _ida_y_vuelta(c, atomos, doc, esq):
    reg = Registro(c['registro'], c.get('fallas'))
    e = ref.aplicar(atomos[c['atomo']], reg, c['usuario_destino'])
    esperado = dict(c['espera'])
    obtenido = {k: e[k] for k in ('resultado', 'error', 'estado_previo') if k in e}
    if 'estado_previo' not in esperado and 'estado_previo' in obtenido:
        del obtenido['estado_previo']  # el caso no lo afirma
    obtenido['registro_aplicado'] = reg.volcado()
    esperado['registro_aplicado'] = Registro(esperado.get('registro_aplicado', c['registro'])).volcado()
    for x in c.get('cambios_externos', []):
        if x.get('borrar'):
            reg.borrar(x['ruta'])
            continue
        reg.crear(x['ruta'])
        if 'nombre' in x:
            reg.poner(x['ruta'], x['nombre'], crudo.codificar(**x['valor']))
    r = ref.revertir(e, reg, c.get('confirma', False))
    if r is not None:
        obtenido['reversion'] = r
    obtenido['registro_final'] = reg.volcado()
    esperado['registro_final'] = Registro(esperado.get('registro_final', c['registro'])).volcado()
    return obtenido, esperado


def _reversion_varias(c, atomos, doc, esq):
    reg = Registro(c['registro'])
    entradas = [ref.aplicar(atomos[n], reg, c['usuario_destino']) for n in c['aplica']]
    obtenido = {'intentos': ref.revertir_varias(entradas, c['revierte'], reg, c.get('falla_respaldo')), 'registro_final': reg.volcado()}
    return obtenido, {'intentos': c['espera'], 'registro_final': Registro(c.get('registro_final', c['registro'])).volcado()}


def _reversion_entrada(c, atomos, doc, esq):
    reg = Registro(c['registro'], c.get('fallas'))
    r = ref.revertir_entrada(c['entrada'], reg, c['motor_acciones'], esq, c.get('confirma', False))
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
    if 'resultados' in c or 'falla_respaldo' in c:
        falla = c.get('falla_respaldo')
        if isinstance(falla, dict):
            falla = {k: ids[n] for k, n in falla.items()}
        guardado, escritos = ref.ejecutar(p['orden'], lista, {ids[n]: v for n, v in c.get('resultados', {}).items()}, falla)
        obtenido['resultados'] = {nombres[i]: v for i, v in guardado.items()}
        if falla:
            obtenido['escritos'] = [nombres[i] for i in escritos]
    return obtenido, c['espera']


def _interrupcion(c, atomos, doc, esq):
    return ref.cerrar_interrumpida(c['entradas']), c['espera']


def _raiz(c, atomos, doc, esq):
    return ref.raiz_segura(c.get('carpeta')), c['espera']


TEMAS = {'codificacion': _codificacion, 'reversion_entrada': _reversion_entrada, 'deshecho': _deshecho, 'apertura': _apertura, 'requiere': _requiere, 'deteccion': _deteccion, 'ida_y_vuelta': _ida_y_vuelta, 'reversion_varias': _reversion_varias,
         'filtro': _filtro, 'plan': _plan, 'interrupcion': _interrupcion, 'raiz': _raiz}


def correr(directorio, esquemas):
    """[(archivo, caso, hallazgo, obtenido, esperado)] y problemas de los archivos en sí."""
    filas, problemas = [], []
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
        for c in doc['casos']:
            obtenido, esperado = TEMAS[doc['tema']](c, atomos, doc, esquemas)
            filas.append((nombre, c['caso'], c['hallazgo'], obtenido, esperado))
    return filas, problemas
