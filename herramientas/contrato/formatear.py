"""Pone archivos del catálogo en forma canónica y, si son átomos, recalcula su id.

    python -I herramientas/contrato/formatear.py <archivo.json>...
    python -I herramientas/contrato/formatear.py --verificar <archivo.json>...   (no escribe; sale 1 si algo cambiaría)

Ojo: si cambia el id de un átomo, las referencias a su id viejo (relaciones, inversos, agrupación)
no se actualizan solas; el validador las va a marcar con R-REL-EXISTE o R-AGR-REF-ATOMO.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico, idatomo  # noqa: E402


def main(argv):
    verificar = '--verificar' in argv
    cambios = 0
    for ruta in [a for a in argv if a != '--verificar']:
        doc, texto = canonico.leer(ruta)
        if isinstance(doc, dict) and 'tipo' in doc and 'objetivo' in doc and 'accion' in doc:
            doc['id'] = idatomo.derivar_id(doc)
        nuevo = canonico.archivo(doc)
        if nuevo != texto:
            cambios += 1
            print(('cambiaría: ' if verificar else 'formateado: ') + ruta)
            if not verificar:
                canonico.escribir(ruta, doc)
    return 1 if (verificar and cambios) else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
