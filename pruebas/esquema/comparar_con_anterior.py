"""Comprueba que lo que pidieron las dos revisiones estaba mal en el contrato anterior y ya no (ADR 0013).

    python -I pruebas/esquema/comparar_con_anterior.py

Lee pruebas/esquema/bloqueantes.json. Cada caso dice con qué contrato se compara (`anterior`): ffe5fbc,
el que revisó T-003, 3faf4f5, el que revisó T-004, o contrato-1.0.0, el congelado. Lo reconstruye desde git en una carpeta temporal,
sin tocar el árbol de trabajo. Tres clases de caso, y las tres tienen que dar distinto antes y ahora:
  acepta    un documento que tiene que valer: ahora pasa; antes fallaba en el lugar `donde`.
  rechaza   un documento que no tiene que valer (uno del contrato anterior, con un parche): antes
            pasaba; ahora falla con la regla `espera`.
  conducta  un comportamiento: ahora lo fija un vector, que pasa. Antes el texto decía otra cosa
            (`decia`, que tiene que estar en el documento viejo y no en el nuevo) o no lo decía
            (`no_decia`, al revés).
Además comprueba la promesa del ADR 0008: todo documento válido y todo vector no provisional de la
etiqueta contrato-1.0.0 sigue pasando. Que los esquemas sean los mismos se informa, no se exige.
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

ESPERADOS = {'ffe5fbc': [f'H-0{i}' for i in range(1, 10)],
             '3faf4f5': ['D-09', 'D-10', 'D-11', 'N-01', 'N-02', 'N-04', 'N-05', 'N-06', 'P-15', 'P-16', 'P-17'],
             'contrato-1.0.0': ['D-15'] + [f'T-004/{i}' for i in range(2, 10)]}
CONGELADO = 'contrato-1.0.0'
# Corre con las herramientas de cualquiera de las versiones. Las reglas semánticas, desde 3faf4f5; sin
# las de textos ni las de fuentes, que dependen de otros documentos.
VALIDAR = """
import json, sys
sys.path.insert(0, sys.argv[1])
from contrato import semantica
from contrato.esquemas import Esquemas
e = Esquemas()
class Todo:
    def __contains__(self, x):
        return True
def errores(c, d, lotes):
    salida = e.validar(c, d)
    if salida or sys.argv[2] == 'ffe5fbc':
        return salida
    if c == 'atomo':
        return semantica.validar_atomos([('x', d)], Todo(), Todo())['x']
    if c == 'respaldo':
        return semantica.validar_respaldo(d)
    if c == 'manifiesto':
        resto = [e.es_provisional, lotes] if hasattr(e, 'es_provisional') else [e.tipos_provisionales()]
        return semantica.validar_manifiesto(d, d, *resto)
    return salida
print(json.dumps([errores(*x) for x in json.loads(sys.stdin.buffer.read())]))
"""


def git(*args):
    return subprocess.run(['git', '-C', RAIZ, *args], capture_output=True, check=True).stdout


def errores(herramientas, anterior, pedidos):
    """[(clase, documento, lotes)] -> lista de errores de cada uno con esas herramientas."""
    r = subprocess.run([sys.executable, '-I', '-c', VALIDAR, herramientas, anterior],
                       input=json.dumps(pedidos).encode('utf-8'), capture_output=True, check=True)
    return json.loads(r.stdout)


def errores_anteriores(anterior, pedidos):
    with tempfile.TemporaryDirectory() as tmp:
        for ruta in git('ls-tree', '-r', '--name-only', anterior, 'catalogo/esquema', 'herramientas').decode('utf-8').split():
            destino = os.path.join(tmp, *ruta.split('/'))
            os.makedirs(os.path.dirname(destino), exist_ok=True)
            with open(destino, 'wb') as f:
                f.write(git('show', f'{anterior}:{ruta}'))
        return errores(os.path.join(tmp, 'herramientas'), anterior, pedidos)


def sigue_valiendo(esq):
    """Lo publicado en 1.0.0, con el contrato de hoy: [(qué, bien, total)] y si los esquemas son los mismos."""
    def archivos(carpeta):
        return [r for r in git('ls-tree', '-r', '--name-only', CONGELADO, carpeta).decode('utf-8').split() if r.endswith('.json')]
    # un tipo que era provisional en CONGELADO podía cambiar (ADR 0008): sus ejemplos no son promesa
    defs = json.loads(git('show', f'{CONGELADO}:catalogo/esquema/atomo.schema.json'))['$defs']
    eran = {k.removeprefix('reglas_') for k, v in defs.items() if k.startswith('reglas_') and v.get('x-estado') == 'provisional'}
    docs = [(r.split('/')[3], json.loads(git('show', f'{CONGELADO}:{r}'))) for r in archivos('pruebas/esquema/validos') if '/provisional-' not in r]
    docs = [(c, d) for c, d in docs if not (c == 'atomo' and d.get('tipo') in eran)]
    for c, d in docs:
        if c == 'respaldo':  # tampoco las entradas de esos tipos
            d['entradas'] = [e for e in d['entradas'] if e.get('tipo') not in eran]
    with tempfile.TemporaryDirectory() as tmp:
        for r in archivos('pruebas/vectores/contrato'):
            if '/provisional-' not in r:
                with open(os.path.join(tmp, os.path.basename(r)), 'wb') as f:
                    f.write(git('show', f'{CONGELADO}:{r}'))
        filas, problemas = vectores.correr(tmp, esq)
    iguales = True
    for r in archivos('catalogo/esquema'):
        with open(os.path.join(RAIZ, *r.split('/')), 'rb') as f:
            iguales = iguales and f.read() == git('show', f'{CONGELADO}:{r}')
    return [('documentos válidos', sum(not esq.validar(c, d) for c, d in docs), len(docs)),
            ('vectores', sum(f[3] == f[4] for f in filas) - len(problemas), len(filas))], iguales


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
            c['documento'] = parchear(json.loads(git('show', f'{c["anterior"]}:{c["base"]}')), c['parche'])
        c['lotes'] = {k: canonico.leer(os.path.join(RAIZ, *v.split('/')))[0] for k, v in c.get('lotes', {}).items()}
    for anterior in ESPERADOS:
        grupo = [c for c in con_documento if c['anterior'] == anterior]
        pedidos = [(c['esquema'], c['documento'], c['lotes']) for c in grupo]
        for c, antes, ahora in zip(grupo, errores_anteriores(anterior, pedidos), errores(os.path.join(RAIZ, 'herramientas'), anterior, pedidos)):
            c['antes'], c['ahora'] = antes, ahora

    bien = {}
    for c in doc['casos']:
        if c['clase'] == 'conducta':
            viejo = plano(git('show', f'{c["anterior"]}:{c["documento_adr"]}').decode('utf-8'))
            with open(os.path.join(RAIZ, *c['documento_adr'].split('/')), encoding='utf-8') as f:
                nuevo = plano(f.read())
            antes_mal = all(t in viejo and t not in nuevo for t in c.get('decia', [])) and \
                all(t not in viejo and t in nuevo for t in c.get('no_decia', [])) and bool(c.get('decia') or c.get('no_decia'))
            ahora_bien = vector_ok.get((c['vector'], c['caso'])) is True
        else:
            if c['clase'] == 'acepta':
                antes_mal = any(e[1] == c['donde'] or e[1].startswith(c['donde'] + '/') for e in c['antes'])
                ahora_bien = not c['ahora']
            else:
                antes_mal = not c['antes']
                ahora_bien = c['espera'] in {e[0] for e in c['ahora']}
        ok = antes_mal and ahora_bien
        bien.setdefault(c['anterior'], {}).setdefault(c['hallazgo'], []).append(ok)
        print(f'{"ok " if ok else "MAL"} {c["hallazgo"]} {c["clase"]:8} {c["caso"]}: anterior {"falla" if antes_mal else "PASA"}, actual {"pasa" if ahora_bien else "FALLA"}')

    ok = set(bien) == set(ESPERADOS)
    for anterior, esperados in ESPERADOS.items():
        grupo = bien.get(anterior, {})
        cerrados = [h for h in esperados if grupo.get(h) and all(grupo[h])]
        print(f'contra {anterior}, puntos con caso que falla antes y pasa ahora: {len(cerrados)}/{len(esperados)} ({sum(len(x) for x in grupo.values())} casos)')
        ok = ok and cerrados == esperados and set(grupo) == set(esperados)
    partes, iguales = sigue_valiendo(esq)
    for que, bien_hoy, total in partes:
        print(f'{que} de {CONGELADO} que siguen pasando: {bien_hoy}/{total}')
        ok = ok and bien_hoy == total > 0
    print(f'esquemas iguales a {CONGELADO}: {"sí" if iguales else "no"}')
    print('RESULTADO:', 'OK' if ok else 'FALLA')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
