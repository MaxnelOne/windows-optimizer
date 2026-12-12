"""Exporta una lista compacta de las opciones de un tema, para redactar descripciones.
Uso: python -I exportar_tema.py catalogo/tweaks.json <tema> <salida.txt>"""
import sys, re
from pathlib import Path
here = Path(__file__).parent
src = (here / 'gen_md.py').read_text(encoding='utf-8').split('# ---- descripción')[0]
tweaks, tema_pedido, salida = sys.argv[1], sys.argv[2], sys.argv[3]
sys.argv = ['gen_md.py', tweaks, 'x', 'x']
ns = {}
exec(src, ns)
T, tema = ns['T'], ns['tema']
def short(s, n):
    s = re.sub(r'\s+', ' ', str(s or '')).strip(); return s[:n]
lines = []
for t in T:
    if tema(t) != tema_pedido:
        continue
    acts = [f"{r.get('name') or '(clave)'}={short(r.get('value'),15)}" for r in t['registry'][:4]]
    acts += [f"svc:{s['name']}" for s in t['services'][:3]] + [f"task:{k.split(chr(92))[-1]}" for k in t['tasks'][:2]]
    acts += [f"appx:{a}" for a in t['appx'][:2]]
    if not acts and t['commands']:
        acts = [short(t['commands'][0], 60)]
    lines.append(f"{t['id']} | {short(t['name'],80)} | {short(t['category'],50)} | {short(t['description'],110)} | {', '.join(acts)[:110]}")
Path(salida).write_text('\n'.join(lines), encoding='utf-8')
print(len(lines), 'opciones')
