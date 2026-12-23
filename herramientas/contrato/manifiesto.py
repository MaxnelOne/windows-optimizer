"""Genera catalogo/manifiesto.json: el índice del catálogo, con el hash de cada archivo (ADR 0012).

    python -I herramientas/contrato/manifiesto.py                      (regenera con la misma versión)
    python -I herramientas/contrato/manifiesto.py --version 0.2.0      (cambia version_catalogo)

Hay que correrlo después de cambiar cualquier archivo que el manifiesto liste, también ui.json y
error.json. Si dos ramas lo tocaron, el conflicto se resuelve regenerándolo, no a mano.
"""
import glob
import hashlib
import os
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from contrato import canonico  # noqa: E402
else:
    from . import canonico

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGO = os.path.join(RAIZ, 'catalogo')
RUTA = os.path.join(CATALOGO, 'manifiesto.json')
PATRONES = [('agrupacion/*.json', 'agrupacion'), ('ajustes/*.json', 'ajustes'), ('atomos/*.json', 'lote'),
            ('datos/ediciones.json', 'ediciones'), ('i18n/*/*.json', 'textos')]


def construir(version_catalogo, version_esquema):
    archivos = []
    for patron, clase in PATRONES:
        for f in glob.glob(os.path.join(CATALOGO, *patron.split('/'))):
            with open(f, 'rb') as h:
                resumen = hashlib.sha256(h.read()).hexdigest()
            archivos.append({'ruta': os.path.relpath(f, CATALOGO).replace('\\', '/'), 'clase': clase, 'sha256': resumen})
    archivos.sort(key=lambda a: a['ruta'])
    return {'formato': 'manifiesto', 'version_esquema': version_esquema, 'version_catalogo': version_catalogo,
            'sha256': hashlib.sha256(canonico.compacta(archivos)).hexdigest(), 'archivos': archivos}


def main(argv):
    previo = canonico.leer(RUTA)[0] if os.path.exists(RUTA) else {}
    version = argv[argv.index('--version') + 1] if '--version' in argv else previo.get('version_catalogo', '0.1.0')
    esquema = canonico.leer(os.path.join(CATALOGO, 'esquema', 'manifiesto.schema.json'))[0]['x-version']
    canonico.escribir(RUTA, construir(version, esquema))
    print('escrito: catalogo/manifiesto.json')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
