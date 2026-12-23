"""Valores de cada opción para Activar, Desactivar y los desplegables de la 0.5.0 (T-027, borrador del ADR 0024).

    python -I herramientas/pipeline/opuestos.py              (escribe fuentes/ajustes/opuestos.json)
    python -I herramientas/pipeline/opuestos.py --verificar  (no escribe; sale 1 si cambiaría)

Datos de trabajo: no tocan el catálogo hasta que R apruebe el ADR. Por opción reversible, qué otros valores tiene y con qué
evidencia de Microsoft:
- directiva con ADMX o Policy CSP: «como viene Windows» es quitar el valor («No configurada»); además, los otros estados que
  la plantilla ADMX de esta PC define para el mismo valor (solo lectura de C:\\Windows\\PolicyDefinitions);
- tarea y característica: habilitar;
- registro común con página de Microsoft: queda «a_leer», y lo que se lee de la página va en fuentes/ajustes/lecturas.json.
Lo que no tiene evidencia de Microsoft queda fuera de este archivo (se mide en VM limpias).
"""
import glob
import os
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico  # noqa: E402
from pipeline import admx  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DESTINO = os.path.join(RAIZ, 'fuentes', 'ajustes', 'opuestos.json')
LECTURAS = os.path.join(RAIZ, 'fuentes', 'ajustes', 'lecturas.json')


def microsoft(a):
    return [p for p in a['procedencia'] if p.get('clase_fuente') == 'microsoft']


def clase(a):
    if a['reversion']['reversibilidad'] == 'irreversible' or a['tipo'] in ('appx', 'capacidad'):
        return 'no'
    docs = {p.get('documento') for p in microsoft(a)}
    if a['tipo'] == 'registro':
        if a['efectos']['directiva']['es_directiva']:
            return 'listo' if docs & {'admx', 'policy_csp'} else 'sin_evidencia'
        return 'a_leer' if docs else 'sin_evidencia'
    if a['tipo'] in ('tarea_programada', 'caracteristica_opcional'):
        return 'listo'
    return 'sin_evidencia'


def dato_igual(dato, a):
    return dato is not None and dato[0] == a['tipo_dato'] and str(dato[1]) == str(a['valor'])


def valores(a, plantillas, lecturas):
    o = a['objetivo']
    if a['tipo'] in ('tarea_programada', 'caracteristica_opcional'):
        return [{'accion': 'habilitar', 'etiqueta': 'como_viene_windows', 'evidencia': 'mismo objeto, acción contraria'}]
    if clase(a) == 'a_leer':
        lectura = lecturas.get(a['id'])
        salida = list(lectura['valores']) if lectura else []
    else:
        ref = '; '.join(sorted(f"{p['documento']} {p.get('referencia', '')}".strip() for p in microsoft(a)))
        salida = [{'accion': 'eliminar_valor', 'etiqueta': 'como_viene_windows', 'evidencia': f'No configurada: {ref}'}]
    vistos = {(x.get('tipo_dato'), str(x.get('valor'))) for x in salida}
    for p in plantillas.get((o['colmena'], o['ruta'].lower(), o['nombre'].lower()), []):
        if p['dato'] is None or dato_igual(p['dato'], a) or p['dato'][0] == 'borrar':
            continue
        clave = (p['dato'][0], str(p['dato'][1]))
        if clave in vistos:
            continue
        vistos.add(clave)
        salida.append({'accion': 'establecer_valor', 'tipo_dato': p['dato'][0], 'valor': p['dato'][1], 'etiqueta': p['estado'],
                       'evidencia': f"{p['admx']} {p['version']} {p['politica']}"})
    return salida


def generar():
    atomos = {a['id']: a for f in glob.glob(os.path.join(RAIZ, 'catalogo', 'atomos', '*.json')) for a in canonico.leer(f)[0]['atomos']}
    opciones = canonico.leer(os.path.join(RAIZ, 'catalogo', 'agrupacion', 'agrupacion.json'))[0]['caracteristicas']
    plantillas = admx.indice()
    lecturas = canonico.leer(LECTURAS)[0]['atomos'] if os.path.exists(LECTURAS) else {}
    orden = {'no': 3, 'sin_evidencia': 2, 'a_leer': 1, 'listo': 0}
    filas, cuentas = [], {}
    for c in sorted(opciones, key=lambda c: c['id']):
        peor = max((clase(atomos[i]) for i in c['atomos']), key=orden.get)
        cuentas[peor] = cuentas.get(peor, 0) + 1
        if peor not in ('listo', 'a_leer'):
            continue
        filas.append({'caracteristica': c['id'], 'estado': peor, 'atomos': [
            {'atomo': i, 'tipo': atomos[i]['tipo'], 'accion': atomos[i]['accion'],
             'valor': atomos[i].get('valor'), 'otros_valores': valores(atomos[i], plantillas, lecturas),
             **({'lectura': {k: v for k, v in lecturas[i].items() if k != 'valores'}} if i in lecturas else {})} for i in c['atomos']]})
    return {'formato': 'opuestos-trabajo', 'adr': '0024', 'cuentas': cuentas, 'opciones': filas}


def main(argv):
    texto = canonico.archivo(generar())
    actual = open(DESTINO, encoding='utf-8').read() if os.path.exists(DESTINO) else None
    if '--verificar' in argv:
        print('RESULTADO:', 'OK' if actual == texto else 'FALLA: fuentes/ajustes/opuestos.json desactualizado')
        return 0 if actual == texto else 1
    os.makedirs(os.path.dirname(DESTINO), exist_ok=True)
    with open(DESTINO, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)
    print('escrito: fuentes/ajustes/opuestos.json;', canonico.leer(DESTINO)[0]['cuentas'])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
