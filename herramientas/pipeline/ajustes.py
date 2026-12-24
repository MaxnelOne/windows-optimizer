"""Ajustes de la 0.5.0 (ADR 0024): Activar, Desactivar y desplegables sobre las opciones que ya tiene el catálogo.

    python -I herramientas/pipeline/ajustes.py              (escribe el catálogo)
    python -I herramientas/pipeline/ajustes.py --verificar  (no escribe; sale 1 si cambiaría)

Entradas: fuentes/ajustes/opuestos.json (qué opciones tienen el sentido contrario con evidencia, estado «listo») y
fuentes/ajustes/titulos.json (títulos aprobados, en qué estado deja la función cada opción, la forma de Activado que
concuerda con el título y los valores de los desplegables). Salidas:
- catalogo/ajustes/ajustes.json: los átomos nuevos (el sentido contrario y los valores de los desplegables) y un ajuste
  por opción;
- los conflictos de los átomos de catalogo/atomos/*.json con los nuevos que tocan la misma propiedad (R-REL-SIMETRIA);
- en catalogo/i18n/es/catalogo.json, los títulos de los ajustes, las etiquetas de los valores (en un interruptor,
  Activado o Desactivado en el género y el número del título) y el
  título y la descripción de cada átomo nuevo.
El sentido contrario sale de lo que trae Windows limpio, medido por D2 (fuentes/mediciones/estado-inicial/, Pro 26300):
- un valor de registro que no existe → quitarlo; uno que existe con otro dato → escribir ese dato; los dos son como viene
  Windows (en una directiva es «No configurada», U-2);
- una tarea o una característica habilitada → habilitarla; un servicio → su tipo de inicio de fábrica;
- una directiva con ADMX o CSP se puede quitar aunque la medición no lo confirme, pero entonces no es como viene Windows;
- sin un valor de fábrica medido ni documentado, la opción queda con un solo sentido y sin ajuste.
Lo irreversible no entra (R-AJU-REVERSIBLE).
"""
import copy
import glob
import os
import re
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico, idatomo  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OPUESTOS = os.path.join(RAIZ, 'fuentes', 'ajustes', 'opuestos.json')
TITULOS = os.path.join(RAIZ, 'fuentes', 'ajustes', 'titulos.json')
AGRUPACION = os.path.join(RAIZ, 'catalogo', 'agrupacion', 'agrupacion.json')
TEXTOS = os.path.join(RAIZ, 'catalogo', 'i18n', 'es', 'catalogo.json')
DESTINO = os.path.join(RAIZ, 'catalogo', 'ajustes', 'ajustes.json')
MANUAL = {'archivo': 'fuentes/ajustes/opuestos.json', 'clase': 'hecho', 'clase_fuente': 'manual'}
MEDICION = {c: os.path.join(RAIZ, 'fuentes', 'mediciones', 'estado-inicial', f'local_{c}.json') for c in ('admin', 'estandar')}
OTRO = {'activada': 'desactivada', 'desactivada': 'activada'}
GENERADO = {}  # para el resumen de main
INICIOS = {'automatico': 'automático', 'automatico_retrasado': 'automático retrasado', 'manual': 'manual', 'deshabilitado': 'deshabilitado'}


def leer(ruta):
    return canonico.leer(ruta)[0]


def microsoft(a, respalda):
    return [{**p, 'respalda': respalda} for p in a['procedencia'] if p.get('clase_fuente') == 'microsoft']


def nuevo(base, accion, car, valor=None, respalda='relacionado', medido=None):
    """Un átomo sobre el mismo objetivo que base, con otra acción o, en registro, otro valor. medido: el archivo de la
    medición de Windows limpio que lo respalda."""
    a = {k: copy.deepcopy(base[k]) for k in ('alcance', 'efectos', 'objetivo', 'requisitos', 'reversion', 'tipo')}
    a['accion'] = accion
    a['efectos']['riesgo'] = 'bajo'  # vuelve a como viene Windows o a un valor de su plantilla: el riesgo era el del otro sentido
    if valor is not None:
        a['valor'] = valor
        if base['tipo'] == 'registro':
            a['tipo_dato'] = base['tipo_dato']
    manual = [{**MANUAL, 'opcion': car}] if respalda != 'cambio' and not medido else []
    if medido:
        manual.append({'archivo': medido, 'clase': 'hecho', 'clase_fuente': 'manual', 'opcion': car})
    a['procedencia'] = sorted(microsoft(base, respalda) + manual,
                              key=lambda p: (p['clase_fuente'], canonico.archivo(p)))
    a['relaciones'] = {'conflictos': [], 'depende_de': []}
    a['id'] = idatomo.derivar_id(a)
    return a


def contrario(base, car, medido=None):
    return nuevo(base, 'eliminar_valor' if base['tipo'] == 'registro' else 'habilitar', car, medido=medido)


def leer_fabrica():
    """{id del átomo: (qué trae Windows limpio, archivo)}: ('ausente',), ('valor', dato), ('inicio', tipo), ('habilitada',),
    ('igual',) si ya viene como lo deja el átomo, o ('otro',) si no se puede usar. Lo de una cuenta se lee de la estándar,
    que inició sesión de verdad; lo del equipo, de la administradora."""
    salida = {}
    for cuenta, ruta in MEDICION.items():
        if not os.path.exists(ruta):
            return {}
        rel = os.path.relpath(ruta, RAIZ).replace(os.sep, '/')
        for r in leer(ruta)['atomos']:
            salida.setdefault(r['id'], {})[cuenta] = (r, rel)
    return salida


def fabrica(a, medicion):
    r, rel = medicion[a['id']]['estandar' if a['alcance'] == 'usuario' else 'admin']
    if a['tipo'] == 'registro':
        if r['existe_clave'] is None:
            return ('otro',), rel
        if not r['existe_valor']:
            return ('ausente',), rel
        if r['igual_al_atomo']:
            return ('igual',), rel
        return (('valor', r['dato']) if r['tipo'] == a['tipo_dato'] and r['dato'] is not None else ('otro',)), rel
    if a['tipo'] == 'servicio':
        x = r.get('plantilla', r)
        if not x.get('existe'):
            return ('otro',), rel
        return (('igual',) if x['inicio'] == a['valor'] else ('inicio', x['inicio'])), rel
    if a['tipo'] == 'tarea_programada':
        return (('habilitada',) if r['existe'] and r['habilitada'] else ('otro',)), rel
    if a['tipo'] == 'caracteristica_opcional':
        return (('habilitada',) if r['estado'] in ('Enabled', 'EnablePending') else ('otro',)), rel
    return ('otro',), rel


def vale_para(base, textos):
    desc = textos.get(f"atomo.{base['id']}.descripcion", '')
    for frase in desc.split('. '):
        if frase.startswith('Vale para'):
            return frase.rstrip('.') + '.'
    return 'Vale para todas las cuentas del equipo.' if base['alcance'] == 'sistema' else 'Vale para tu cuenta.'


def textos_atomo(a, base, titulo, etiqueta, textos, medido=False):
    o = a['objetivo']
    if a['accion'] == 'eliminar_valor' and a['efectos']['directiva']['es_directiva']:
        t = f"Quitar la directiva {o['nombre']}"
        d = (f"Borra el valor {o['nombre']} de {o['colmena']}\\{o['ruta']}: la directiva queda «No configurada», como la define "
             f"su plantilla de Microsoft. Es el valor «{etiqueta}» de «{titulo}».")
    elif a['accion'] == 'eliminar_valor':  # un nombre o una ruta con llaves o puntos no entra en un texto (R-I18N-MARCADOR, RF-21)
        nombre = o['nombre'] if not re.search(r'[{}.:?]', o['nombre']) else None
        t = f"Quitar el valor {nombre}" if nombre else f"Quitar el valor de registro de {titulo}"
        donde = f" de {o['colmena']}\\{o['ruta']}" if '{' not in o['ruta'] and '}' not in o['ruta'] else f" de {o['colmena']}"
        d = (f"Borra el valor {nombre or 'que usa esta opción'}{donde}, que en Windows limpio no existe. "
             f"Es el valor «{etiqueta}» de «{titulo}».")
    elif a['tipo'] == 'servicio':
        t = f"Usar el inicio {INICIOS[a['valor']]} en el servicio {o['nombre']}"
        d = f"Deja el servicio {o['nombre']} con el tipo de inicio que trae Windows limpio. Es el valor «{etiqueta}» de «{titulo}»."
    elif a['accion'] == 'establecer_valor' and medido:
        t = f"Usar el valor {a['valor']} en {o['nombre']}"
        d = f"Escribe {a['valor']} en {o['nombre']}, el dato que trae Windows limpio. Es el valor «{etiqueta}» de «{titulo}»." 
    elif a['accion'] == 'habilitar' and a['tipo'] == 'tarea_programada':
        t = f"Activar la tarea {o['nombre']}"
        d = f"Vuelve a habilitar la tarea programada {o['carpeta']}{o['nombre']}. Es el valor «{etiqueta}» de «{titulo}»."
    elif a['accion'] == 'habilitar':
        t = f"Activar la característica {o['nombre']}"
        d = f"Vuelve a habilitar la característica opcional {o['nombre']}. Es el valor «{etiqueta}» de «{titulo}»."
    else:
        t = f"Usar el valor {a['valor']} en {o['nombre']}"
        donde = f"la directiva {o['nombre']}, según su plantilla de Microsoft" if a['efectos']['directiva']['es_directiva'] else o['nombre']
        d = f"Escribe {a['valor']} en {donde}. Es el valor «{etiqueta}» de «{titulo}»."
    return {f"atomo.{a['id']}.titulo": t, f"atomo.{a['id']}.descripcion": f'{d} {vale_para(base, textos)}'}


def generar():
    opuestos = {x['caracteristica']: x for x in leer(OPUESTOS)['opciones'] if x['estado'] in ('listo', 'a_leer')}
    titulos = leer(TITULOS)['ajustes']
    opciones = {c['id']: c for c in leer(AGRUPACION)['caracteristicas']}
    lotes = {f: leer(f) for f in sorted(glob.glob(os.path.join(RAIZ, 'catalogo', 'atomos', '*.json')))}
    catalogo = {a['id']: a for d in lotes.values() for a in d['atomos']}
    textos_doc = leer(TEXTOS)
    textos = textos_doc['textos']
    nuevos, ajustes, nuevos_textos = {}, [], {}

    medicion = leer_fabrica()
    viejos = {a['id'] for a in leer(DESTINO)['atomos']} if os.path.exists(DESTINO) else set()  # los de la corrida anterior
    un_sentido = []

    def sumar(a, base, titulo, etiqueta, medido=False):
        if a['id'] in nuevos or a['id'] in catalogo:
            raise SystemExit(f"{a['id']} ya existe ({car}, {base['id']}): dos opciones usan el mismo valor")
        nuevos[a['id']] = a
        nuevos_textos.update(textos_atomo(a, base, titulo, etiqueta, textos, medido))
        return a['id']

    for car in sorted(titulos):
        t, base_ids = titulos[car], opciones[car]['atomos']
        if not t.get('fabrica') and (car not in opuestos or sorted(base_ids) != sorted(x['atomo'] for x in opuestos[car]['atomos'])):
            raise SystemExit(f'{car}: no está lista en opuestos.json o sus átomos cambiaron')
        bases = [catalogo[x] for x in base_ids]
        documentados = {(x['atomo'], v['valor']) for x in opuestos.get(car, {'atomos': []})['atomos'] for v in x['otros_valores'] if 'valor' in v}
        listo = opuestos.get(car, {}).get('estado') == 'listo'

        def con_evidencia(b, valor):
            if (b['id'], valor) not in documentados:
                raise SystemExit(f'{car}: el valor {valor} no tiene evidencia en opuestos.json')
            return nuevo(b, 'establecer_valor', car, valor, 'cambio')

        def de_fabrica(b, etiqueta, valor_doc=None):
            """(átomo contrario, como viene Windows) o None si no hay sentido contrario con evidencia."""
            f, rel = fabrica(b, medicion) if medicion else (('otro',), None)
            if b['tipo'] == 'registro':
                if f[0] == 'ausente':
                    return contrario(b, car, rel), True
                if f[0] == 'valor':
                    if valor_doc is not None and f[1] == valor_doc:
                        return con_evidencia(b, valor_doc), True
                    return nuevo(b, 'establecer_valor', car, f[1], medido=rel), True
                if valor_doc is not None:
                    return con_evidencia(b, valor_doc), False
                return (contrario(b, car), False) if listo else None
            if b['tipo'] == 'servicio':
                return (nuevo(b, 'establecer_inicio', car, f[1], medido=rel), True) if f[0] == 'inicio' else None
            if b['tipo'] in ('tarea_programada', 'caracteristica_opcional'):
                if f[0] == 'habilitada':
                    return contrario(b, car, rel), True
                return (contrario(b, car), False) if listo else None
            return None

        if 'valores' not in t:
            aplicado, otro = t['aplicado'], OTRO[t['aplicado']]
            etiqueta = {'activada': 'Activada', 'desactivada': 'Desactivada'}[otro]
            if 'contrario' in t and len(bases) != 1:
                raise SystemExit(f'{car}: contrario es para una opción de un solo átomo')
            pares = [de_fabrica(b, etiqueta, t.get('contrario')) for b in bases]
            if None in pares:
                un_sentido.append(car)
                continue
            ids = [sumar(a, b, t['titulo'], etiqueta, a['procedencia'][-1].get('archivo', '').startswith('fuentes/mediciones'))
                   for (a, _), b in zip(pares, bases)]
            viene = all(v for _, v in pares)
            if t.get('forma') not in ('activado', 'activada', 'activados', 'activadas'):
                raise SystemExit(f'{car}: falta forma (activado, activada, activados o activadas, según el título)')
            nuevos_textos[f'ajuste.{car}.valor.activada'] = t['forma'].capitalize()
            nuevos_textos[f'ajuste.{car}.valor.desactivada'] = 'Des' + t['forma']
            valores = [{'atomos': sorted(base_ids), 'estado': aplicado, 'id': aplicado},
                       {'atomos': sorted(ids), 'estado': otro, 'id': otro, **({'como_viene_windows': True} if viene else {})}]
        else:
            if len(bases) != 1 or bases[0]['tipo'] != 'registro':
                raise SystemExit(f'{car}: un desplegable es de un solo valor de registro')
            b, valores = bases[0], []
            f, rel = fabrica(b, medicion) if medicion else (('otro',), None)
            for v in t['valores']:
                nuevos_textos[f"ajuste.{car}.valor.{v['id']}"] = v['etiqueta']
                if v['valor'] == 'aplicado':
                    valores.append({'atomos': [b['id']], 'id': v['id']})
                elif v['valor'] == 'atomo':  # un átomo del catálogo sobre el mismo valor que ya no es opción propia
                    if v['atomo'] not in catalogo or catalogo[v['atomo']]['objetivo'] != b['objetivo']:
                        raise SystemExit(f"{car}: {v['atomo']} no es un valor del mismo objetivo")
                    valores.append({'atomos': [v['atomo']], 'id': v['id']})
                elif v['valor'] == 'fabrica':
                    if f[0] != 'valor':
                        raise SystemExit(f'{car}: Windows limpio no trae un dato para {b["id"]}')
                    valores.append({'atomos': [sumar(nuevo(b, 'establecer_valor', car, f[1], medido=rel), b, t['titulo'], v['etiqueta'], True)],
                                    'como_viene_windows': True, 'id': v['id']})
                elif v['valor'] == 'como_viene':
                    valores.append({'atomos': [sumar(contrario(b, car, rel if f[0] == 'ausente' else None), b, t['titulo'], v['etiqueta'])],
                                    'id': v['id'], **({'como_viene_windows': True} if f[0] == 'ausente' else {})})
                else:
                    valores.append({'atomos': [sumar(con_evidencia(b, v['valor']), b, t['titulo'], v['etiqueta'])], 'id': v['id'],
                                    **({'como_viene_windows': True} if f == ('valor', v['valor']) else {})})
        nuevos_textos[f'ajuste.{car}.titulo'] = t['titulo']
        ajustes.append({'caracteristica': car, 'valores': valores})

    # conflictos: todo lo que toca la misma propiedad, de los dos lados (R-REL-MISMO-OBJETIVO, R-REL-SIMETRIA)
    por_propiedad = {}
    for a in list(catalogo.values()) + list(nuevos.values()):
        por_propiedad.setdefault(idatomo.clave_propiedad(a), []).append(a)
    for a in nuevos.values():
        a['relaciones']['conflictos'] = sorted(b['id'] for b in por_propiedad[idatomo.clave_propiedad(a)] if b['id'] != a['id'])
    for d in lotes.values():
        for a in d['atomos']:
            otros = {b['id'] for b in por_propiedad[idatomo.clave_propiedad(a)] if b['id'] in nuevos}
            sigue = {x for x in a['relaciones']['conflictos'] if x in catalogo or x in nuevos or x not in viejos}
            a['relaciones']['conflictos'] = sorted(sigue | otros)

    GENERADO.update(ajustes=ajustes, un_sentido=un_sentido)
    salida = {DESTINO: {'ajustes': ajustes, 'atomos': [nuevos[i] for i in sorted(nuevos)], 'formato': 'ajustes',
                        'version_esquema': '1.5.0'}}
    salida.update(lotes)
    textos = {k: v for k, v in textos.items() if not (k.startswith('atomo.') and k.split('.')[1] in viejos and k.split('.')[1] not in nuevos)}
    textos = {k: v for k, v in textos.items() if not k.startswith('ajuste.') or k in nuevos_textos}
    textos_doc['textos'] = dict(sorted({**textos, **nuevos_textos}.items()))
    salida[TEXTOS] = textos_doc
    return salida


def main(argv):
    distintos = []
    for ruta, doc in generar().items():
        texto = canonico.archivo(doc)
        actual = open(ruta, encoding='utf-8').read() if os.path.exists(ruta) else None
        if actual != texto:
            distintos.append(os.path.relpath(ruta, RAIZ))
            if '--verificar' not in argv:
                os.makedirs(os.path.dirname(ruta), exist_ok=True)
                with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
                    f.write(texto)
    print(('cambiaría: ' if '--verificar' in argv else 'escrito: ') + (', '.join(distintos) or 'nada'))
    print(f'ajustes: {len(GENERADO["ajustes"])}; con un solo sentido por falta de valor de fábrica: {GENERADO["un_sentido"]}')
    return 1 if distintos and '--verificar' in argv else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
