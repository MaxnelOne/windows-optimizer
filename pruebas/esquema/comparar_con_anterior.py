"""Comprueba que cada bloqueante de T-003 estaba en el contrato anterior y ya no está (ADR 0013).

    python -I pruebas/esquema/comparar_con_anterior.py

Lee pruebas/esquema/bloqueantes.json. Reconstruye el contrato anterior (commit ffe5fbc) desde git en
una carpeta temporal, sin tocar el árbol de trabajo. Tres clases de caso, y los tres tienen que dar
distinto antes y ahora:
  acepta    un documento que tiene que valer: ahora pasa; antes fallaba en el lugar `donde`.
  rechaza   un documento que no tiene que valer (uno del contrato anterior, con un parche): antes
            pasaba; ahora falla con la regla `espera`.
  conducta  un comportamiento: ahora lo fija un vector, que pasa. Antes el texto decía otra cosa
            (`decia`, que tiene que estar en el documento viejo y no en el nuevo) o no lo decía
            (`no_decia`, al revés).
"""
import json
import os
import subprocess
import sys
import tempfile

DIR = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(DIR))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.join(RAIZ, 'herramientas'))
from contrato import canonico, vectores  # noqa: E402
from contrato.esquemas import Esquemas  # noqa: E402
from correr import parchear  # noqa: E402

ANTERIOR = 'ffe5fbc'
VALIDAR_ANTERIOR = """
import json, sys
sys.path.insert(0, sys.argv[1])
from contrato.esquemas import Esquemas
e = Esquemas()
print(json.dumps([e.validar(c, d) for c, d in json.loads(sys.stdin.buffer.read())]))
"""


def git(*args):
    return subprocess.run(['git', '-C', RAIZ, *args], capture_output=True, check=True).stdout


def errores_anteriores(pedidos):
    """[(clase, documento)] -> lista de errores de esquema de cada uno con el contrato anterior."""
    with tempfile.TemporaryDirectory() as tmp:
        for ruta in git('ls-tree', '-r', '--name-only', ANTERIOR, 'catalogo/esquema', 'herramientas').decode('utf-8').split():
            destino = os.path.join(tmp, *ruta.split('/'))
            os.makedirs(os.path.dirname(destino), exist_ok=True)
            with open(destino, 'wb') as f:
                f.write(git('show', f'{ANTERIOR}:{ruta}'))
        r = subprocess.run([sys.executable, '-I', '-c', VALIDAR_ANTERIOR, os.path.join(tmp, 'herramientas')],
                           input=json.dumps(pedidos).encode('utf-8'), capture_output=True, check=True)
    return json.loads(r.stdout)


def plano(texto):
    return ' '.join(texto.split())


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    doc, _ = canonico.leer(os.path.join(DIR, 'bloqueantes.json'))
    esq = Esquemas()
    filas, _ = vectores.correr(os.path.join(RAIZ, 'pruebas', 'vectores', 'contrato'), esq)
    vector_ok = {(f[0], f[1]): f[3] == f[4] for f in filas}

    con_documento = [c for c in doc['casos'] if c['clase'] != 'conducta']
    for c in con_documento:
        if c['clase'] == 'acepta':
            c['documento'] = canonico.leer(os.path.join(RAIZ, *c['base'].split('/')))[0]
        else:
            c['documento'] = parchear(json.loads(git('show', f'{ANTERIOR}:{c["base"]}')), c['parche'])
    for c, e in zip(con_documento, errores_anteriores([(c['esquema'], c['documento']) for c in con_documento])):
        c['antes'] = e

    bien = {}
    for c in doc['casos']:
        if c['clase'] == 'conducta':
            viejo = plano(git('show', f'{ANTERIOR}:{c["documento_adr"]}').decode('utf-8'))
            with open(os.path.join(RAIZ, *c['documento_adr'].split('/')), encoding='utf-8') as f:
                nuevo = plano(f.read())
            antes_mal = all(t in viejo and t not in nuevo for t in c.get('decia', [])) and \
                all(t not in viejo and t in nuevo for t in c.get('no_decia', [])) and bool(c.get('decia') or c.get('no_decia'))
            ahora_bien = vector_ok.get((c['vector'], c['caso'])) is True
        else:
            ahora = esq.validar(c['esquema'], c['documento'])
            if c['clase'] == 'acepta':
                antes_mal = any(e[1] == c['donde'] or e[1].startswith(c['donde'] + '/') for e in c['antes'])
                ahora_bien = not ahora
            else:
                antes_mal = not c['antes']
                ahora_bien = c['espera'] in {e[0] for e in ahora}
        ok = antes_mal and ahora_bien
        bien.setdefault(c['hallazgo'], []).append(ok)
        print(f'{"ok " if ok else "MAL"} {c["hallazgo"]} {c["clase"]:8} {c["caso"]}: anterior {"falla" if antes_mal else "PASA"}, actual {"pasa" if ahora_bien else "FALLA"}')

    esperados = [f'H-0{i}' for i in range(1, 10)]
    cerrados = [h for h in esperados if bien.get(h) and all(bien[h])]
    print(f'bloqueantes con caso que falla antes y pasa ahora: {len(cerrados)}/{len(esperados)} ({len(doc["casos"])} casos)')
    ok = cerrados == esperados and set(bien) == set(esperados)
    print('RESULTADO:', 'OK' if ok else 'FALLA')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
