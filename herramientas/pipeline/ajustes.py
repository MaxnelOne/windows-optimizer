"""Ajustes de la 0.5.0 (ADR 0024): Activar, Desactivar y desplegables sobre las opciones que ya tiene el catálogo.

    python -I herramientas/pipeline/ajustes.py              (escribe el catálogo)
    python -I herramientas/pipeline/ajustes.py --verificar  (no escribe; sale 1 si cambiaría)

Entradas: fuentes/ajustes/opuestos.json (qué opciones tienen el sentido contrario con evidencia, estado «listo») y
fuentes/ajustes/titulos.json (títulos aprobados, en qué estado deja la función cada opción y los valores de los
desplegables). Salidas:
- catalogo/ajustes/ajustes.json: los átomos nuevos (el sentido contrario y los valores de los desplegables) y un ajuste
  por opción;
- los conflictos de los átomos de catalogo/atomos/*.json con los nuevos que tocan la misma propiedad (R-REL-SIMETRIA);
- en catalogo/i18n/es/catalogo.json, los títulos de los ajustes, las etiquetas de los valores de los desplegables y el
  título y la descripción de cada átomo nuevo.
El sentido contrario de una directiva es quitar el valor («No configurada», U-2): eso es como viene Windows. El de una
tarea o una característica es habilitarla; no se marca como viene Windows hasta medirlo en una VM limpia (U-3).
Lo irreversible no entra (R-AJU-REVERSIBLE).
"""
import copy
import glob
import os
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
OTRO = {'activada': 'desactivada', 'desactivada': 'activada'}


def leer(ruta):
    return canonico.leer(ruta)[0]


def microsoft(a, respalda):
    return [{**p, 'respalda': respalda} for p in a['procedencia'] if p.get('clase_fuente') == 'microsoft']


def nuevo(base, accion, car, valor=None, respalda='relacionado'):
    """Un átomo sobre el mismo objetivo que base, con otra acción o, en registro, otro valor."""
    a = {k: copy.deepcopy(base[k]) for k in ('alcance', 'efectos', 'objetivo', 'requisitos', 'reversion', 'tipo')}
    a['accion'] = accion
    a['efectos']['riesgo'] = 'bajo'  # vuelve a como viene Windows o a un valor de su plantilla: el riesgo era el del otro sentido
    if valor is not None:
        a['tipo_dato'], a['valor'] = base['tipo_dato'], valor
    a['procedencia'] = sorted(microsoft(base, respalda) + ([] if respalda == 'cambio' else [{**MANUAL, 'opcion': car}]),
                              key=lambda p: (p['clase_fuente'], canonico.archivo(p)))
    a['relaciones'] = {'conflictos': [], 'depende_de': []}
    a['id'] = idatomo.derivar_id(a)
    return a


def contrario(base, car):
    return nuevo(base, 'eliminar_valor' if base['tipo'] == 'registro' else 'habilitar', car)


def vale_para(base, textos):
    desc = textos.get(f"atomo.{base['id']}.descripcion", '')
    for frase in desc.split('. '):
        if frase.startswith('Vale para'):
            return frase.rstrip('.') + '.'
    return 'Vale para todas las cuentas del equipo.' if base['alcance'] == 'sistema' else 'Vale para tu cuenta.'


def textos_atomo(a, base, titulo, etiqueta, textos):
    o = a['objetivo']
    if a['accion'] == 'eliminar_valor':
        t = f"Quitar la directiva {o['nombre']}"
        d = (f"Borra el valor {o['nombre']} de {o['colmena']}\\{o['ruta']}: la directiva queda «No configurada», como la define "
             f"su plantilla de Microsoft. Es el valor «{etiqueta}» de «{titulo}».")
    elif a['accion'] == 'habilitar' and a['tipo'] == 'tarea_programada':
        t = f"Activar la tarea {o['nombre']}"
        d = f"Vuelve a habilitar la tarea programada {o['carpeta']}{o['nombre']}. Es el valor «{etiqueta}» de «{titulo}»."
    elif a['accion'] == 'habilitar':
        t = f"Activar la característica {o['nombre']}"
        d = f"Vuelve a habilitar la característica opcional {o['nombre']}. Es el valor «{etiqueta}» de «{titulo}»."
    else:
        t = f"Usar el valor {a['valor']} en {o['nombre']}"
        d = f"Escribe {a['valor']} en la directiva {o['nombre']}, según su plantilla de Microsoft. Es el valor «{etiqueta}» de «{titulo}»."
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

    def sumar(a, base, titulo, etiqueta):
        if a['id'] in nuevos or a['id'] in catalogo:
            raise SystemExit(f"{a['id']} ya existe: dos opciones usan el mismo valor")
        nuevos[a['id']] = a
        nuevos_textos.update(textos_atomo(a, base, titulo, etiqueta, textos))
        return a['id']

    for car in sorted(titulos):
        t, base_ids = titulos[car], opciones[car]['atomos']
        if car not in opuestos or sorted(base_ids) != sorted(x['atomo'] for x in opuestos[car]['atomos']):
            raise SystemExit(f'{car}: no está lista en opuestos.json o sus átomos cambiaron')
        bases = [catalogo[x] for x in base_ids]
        documentados = {(x['atomo'], v['valor']) for x in opuestos[car]['atomos'] for v in x['otros_valores'] if 'valor' in v}

        def con_evidencia(b, valor):
            if (b['id'], valor) not in documentados:
                raise SystemExit(f'{car}: el valor {valor} no tiene evidencia en opuestos.json')
            return nuevo(b, 'establecer_valor', car, valor, 'cambio')
        nuevos_textos[f'ajuste.{car}.titulo'] = t['titulo']
        if 'valores' not in t:
            aplicado, otro = t['aplicado'], OTRO[t['aplicado']]
            etiqueta = {'activada': 'Activada', 'desactivada': 'Desactivada'}[otro]
            if 'contrario' in t:  # un valor documentado en lugar de quitar la directiva; como viene Windows solo si se sabe
                if len(bases) != 1:
                    raise SystemExit(f'{car}: contrario es para una opción de un solo átomo')
                ids, viene = [sumar(con_evidencia(bases[0], t['contrario']), bases[0], t['titulo'], etiqueta)], t.get('como_viene_windows', False)
            else:
                ids = [sumar(contrario(b, car), b, t['titulo'], etiqueta) for b in bases]
                viene = all(b['tipo'] == 'registro' for b in bases) and opuestos[car]['estado'] == 'listo'
            valores = [{'atomos': sorted(base_ids), 'estado': aplicado, 'id': aplicado},
                       {'atomos': sorted(ids), 'estado': otro, 'id': otro, **({'como_viene_windows': True} if viene else {})}]
        else:
            if len(bases) != 1 or bases[0]['tipo'] != 'registro':
                raise SystemExit(f'{car}: un desplegable es de un solo valor de registro')
            b, valores = bases[0], []
            for v in t['valores']:
                nuevos_textos[f"ajuste.{car}.valor.{v['id']}"] = v['etiqueta']
                if v['valor'] == 'aplicado':
                    valores.append({'atomos': [b['id']], 'id': v['id']})
                elif v['valor'] == 'como_viene':
                    valores.append({'atomos': [sumar(contrario(b, car), b, t['titulo'], v['etiqueta'])], 'como_viene_windows': True, 'id': v['id']})
                else:
                    valores.append({'atomos': [sumar(con_evidencia(b, v['valor']), b, t['titulo'], v['etiqueta'])], 'id': v['id'],
                                    **({'como_viene_windows': True} if v.get('como_viene_windows') else {})})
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
            if otros:
                a['relaciones']['conflictos'] = sorted(set(a['relaciones']['conflictos']) | otros)

    salida = {DESTINO: {'ajustes': ajustes, 'atomos': [nuevos[i] for i in sorted(nuevos)], 'formato': 'ajustes',
                        'version_esquema': '1.5.0'}}
    salida.update(lotes)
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
    return 1 if distintos and '--verificar' in argv else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
