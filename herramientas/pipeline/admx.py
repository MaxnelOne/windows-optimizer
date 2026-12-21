"""Lee las plantillas de directivas (ADMX) que trae Windows, para saber qué cambios documenta Microsoft (T-011).

    python -I herramientas/pipeline/admx.py      (compara las decisiones con las plantillas de esta PC)

Solo lectura de C:\\Windows\\PolicyDefinitions. Se usa al preparar las decisiones: lo que encuentra queda escrito en
fuentes/decisiones/, así que extraer.py no depende de la PC en la que corre.
"""
import glob
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

CARPETA = r'C:\Windows\PolicyDefinitions'


def _leer(ruta):
    with open(ruta, 'rb') as f:
        datos = f.read()
    for cod in ('utf-8-sig', 'utf-16'):
        try:
            texto = datos.decode('utf-16' if datos[:2] in (b'\xff\xfe', b'\xfe\xff') else cod)
            break
        except UnicodeDecodeError:
            continue
    raiz = ET.fromstring(re.sub(r'^\s*<\?xml.*?\?>', '', texto))
    for x in raiz.iter():  # unas plantillas declaran el espacio de nombres y otras no
        if isinstance(x.tag, str):
            x.tag = '}' + x.tag.rsplit('}', 1)[-1]
    return raiz


def _dato(nodo):
    """(tipo_dato, valor) de un <decimal>, <string> o <delete> dentro de un valor."""
    for x in nodo if nodo is not None else ():
        marca = x.tag.rsplit('}', 1)[-1]
        if marca == 'decimal':
            return 'REG_DWORD', int(x.get('value'))
        if marca == 'longDecimal':
            return 'REG_QWORD', x.get('value')
        if marca == 'string':
            return 'REG_SZ', x.text or ''
        if marca == 'delete':
            return 'borrar', None
    return None


def indice(carpeta=CARPETA):
    """{(colmena, clave, nombre) en minúscula: [{admx, version, politica, estado, dato, soporte, titulo}]}."""
    salida = {}
    for ruta in sorted(glob.glob(os.path.join(carpeta, '*.admx'))):
        raiz, archivo = _leer(ruta), os.path.basename(ruta)
        textos = {}
        adml = os.path.join(carpeta, 'en-US', archivo[:-1] + 'l')
        if os.path.exists(adml):
            textos = {s.get('id'): s.text or '' for s in _leer(adml).iter() if s.tag.endswith('}string')}

        def titulo(x):
            return textos.get(re.sub(r'^\$\(string\.|\)$', '', x or ''), '')
        for p in (x for x in raiz.iter() if x.tag.endswith('}policy')):
            soporte = next((x.get('ref') for x in p if x.tag.endswith('}supportedOn')), '')

            def poner(clave, nombre, estado, dato):
                for colmena in {'Machine': ['HKLM'], 'User': ['HKCU']}.get(p.get('class'), ['HKLM', 'HKCU']):
                    salida.setdefault((colmena, (clave or '').lower(), (nombre or '').lower()), []).append(
                        {'admx': archivo, 'version': raiz.get('revision'), 'politica': p.get('name'), 'estado': estado, 'dato': dato,
                         'soporte': soporte, 'titulo': titulo(p.get('displayName')), 'explica': titulo(p.get('explainText'))})
            clave = p.get('key')
            hijos = {x.tag.rsplit('}', 1)[-1]: x for x in p}
            if p.get('valueName'):
                poner(clave, p.get('valueName'), 'habilitada', _dato(hijos.get('enabledValue')) or ('REG_DWORD', 1))
                poner(clave, p.get('valueName'), 'deshabilitada', _dato(hijos.get('disabledValue')) or ('borrar', None))
            for lista, estado in (('enabledList', 'habilitada'), ('disabledList', 'deshabilitada')):
                for x in hijos.get(lista, ()):
                    valor = next((y for y in x if y.tag.endswith('}value')), None)
                    poner(x.get('key') or hijos[lista].get('defaultKey') or clave, x.get('valueName'), estado, _dato(valor))
            for x in hijos.get('elements', ()):
                marca = x.tag.rsplit('}', 1)[-1]
                if marca == 'enum':
                    for y in (z for z in x if z.tag.endswith('}item')):
                        poner(x.get('key') or clave, x.get('valueName'), f'opción {titulo(y.get("displayName"))!r}', _dato(next((z for z in y if z.tag.endswith('}value')), None)))
                elif marca == 'boolean':
                    for rama in ('trueValue', 'falseValue'):
                        n = next((z for z in x if z.tag.endswith('}' + rama)), None)
                        poner(x.get('key') or clave, x.get('valueName'), rama, _dato(n) or ('REG_DWORD', int(rama == 'trueValue')))
                else:
                    poner(x.get('key') or clave, x.get('valueName'), 'valor libre', None)
    return salida


def comprobar(decisiones, plantillas):
    """Decisiones que dicen que una plantilla documenta el cambio exacto y no es así."""
    malas = []
    for d in decisiones['incluir']:
        hay = plantillas.get((d['colmena'], d['ruta'].lower(), d['nombre'].lower()), [])
        for m in d['microsoft']:
            if m['documento'] == 'admx' and m['respalda'] == 'cambio' and not any(
                    (x['admx'], x['politica'], x['version'], x['dato']) == (m['referencia'], m['identificador'], m['version'], (d['tipo_dato'], d['valor'])) for x in hay):
                malas.append(f'{d["nombre"]}: {m["referencia"]} {m["identificador"]}')
    return malas


if __name__ == '__main__':
    with open(os.path.join(os.path.dirname(__file__), '..', '..', 'fuentes', 'decisiones', 'registro.json'), encoding='utf-8') as f:
        doc = json.load(f)
    fallas = comprobar(doc, indice())
    print(f'{sum(m["documento"] == "admx" for d in doc["incluir"] for m in d["microsoft"])} directivas comparadas con {CARPETA}')
    print('RESULTADO: ' + (f'FALLA: {fallas}' if fallas else 'OK'))
    sys.exit(1 if fallas else 0)
