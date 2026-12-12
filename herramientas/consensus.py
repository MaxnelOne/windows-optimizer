"""Genera catalogo/consenso.md y catalogo/resumen.md a partir de catalogo/tweaks.json."""
import json, sys, collections
from pathlib import Path

T = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))
out = Path(sys.argv[1]).parent

reg = collections.defaultdict(lambda: collections.defaultdict(set))   # clave -> proyecto -> valores
reg_label, reg_tweaks = {}, collections.defaultdict(set)
svc = collections.defaultdict(lambda: collections.defaultdict(set))
task = collections.defaultdict(set)
appx = collections.defaultdict(set)
for t in T:
    p = t['project']
    for r in t['registry']:
        if not r.get('name') or r.get('action') in ('delete', 'delete_key'):
            continue
        k = f"{r['path']}\\{r['name']}".lower()
        reg_label.setdefault(k, f"{r['path']}\\{r['name']}")
        reg[k][p].add(str(r.get('value')))
        reg_tweaks[k].add(t['name'])
    for s in t['services']:
        if s.get('name'):
            svc[s['name'].lower()][p].add(str(s.get('startup')))
    for k in t['tasks']:
        task[k.strip('\\').lower()].add(p)
    for a in t['appx']:
        appx[a.lower()].add(p)

def esc(s):
    return str(s).replace('|', '\\|')

L = ['# Consenso entre proyectos', '',
     'Ajustes que aparecen en **2 o más proyectos**, ordenados por cuántos los aplican. '
     'Cuantos más proyectos coinciden, más probado está el ajuste. Valores entre llaves: lo que escribe cada proyecto '
     '(Sophia lista los valores de ambas variantes, activar y desactivar).', '',
     f'## Registro ({sum(1 for v in reg.values() if len(v) >= 2)} valores compartidos)', '',
     '| # | Proyectos | Valor de registro | Valores por proyecto | Ejemplo de opción |', '|---|---|---|---|---|']
for i, (k, v) in enumerate(sorted(((k, v) for k, v in reg.items() if len(v) >= 2), key=lambda x: (-len(x[1]), x[0])), 1):
    vals = '; '.join(f"{p}: {', '.join(sorted(x)[:3])}" for p, x in sorted(v.items()))
    L.append(f"| {i} | {len(v)} | `{esc(reg_label[k])}` | {esc(vals)} | {esc(sorted(reg_tweaks[k])[0])[:70]} |")
L += ['', f'## Servicios ({sum(1 for v in svc.values() if len(v) >= 2)} compartidos)', '', '| Proyectos | Servicio | Inicio por proyecto |', '|---|---|---|']
for k, v in sorted(((k, v) for k, v in svc.items() if len(v) >= 2), key=lambda x: (-len(x[1]), x[0])):
    L.append(f"| {len(v)} | `{k}` | {esc('; '.join(f'{p}: {chr(44).join(sorted(x))}' for p, x in sorted(v.items())))} |")
L += ['', '## Tareas programadas (2+ proyectos)', '', '| Proyectos | Tarea | Quiénes |', '|---|---|---|']
for k, v in sorted(((k, v) for k, v in task.items() if len(v) >= 2), key=lambda x: (-len(x[1]), x[0])):
    L.append(f"| {len(v)} | `{esc(k)}` | {', '.join(sorted(v))} |")
L += ['', '## Apps AppX que se quitan (2+ proyectos)', '', '| Proyectos | Paquete | Quiénes |', '|---|---|---|']
for k, v in sorted(((k, v) for k, v in appx.items() if len(v) >= 2), key=lambda x: (-len(x[1]), x[0])):
    L.append(f"| {len(v)} | `{esc(k)}` | {', '.join(sorted(v))} |")
(out / 'consenso.md').write_text('\n'.join(L) + '\n', encoding='utf-8-sig')

by = collections.defaultdict(list)
for t in T:
    by[t['project']].append(t)
R = ['# Resumen del catálogo', '', f'**{len(T)} opciones** extraídas de {len(by)} proyectos.', '',
     '| Proyecto | Opciones | Con registro | Con servicios | Con tareas | Con AppX | Categorías |', '|---|---|---|---|---|---|---|']
for p, ts in sorted(by.items(), key=lambda x: -len(x[1])):
    R.append(f"| {p} | {len(ts)} | {sum(bool(t['registry']) for t in ts)} | {sum(bool(t['services']) for t in ts)} | "
             f"{sum(bool(t['tasks']) for t in ts)} | {sum(bool(t['appx']) for t in ts)} | {len({t['category'] for t in ts})} |")
R += ['', f"Valores de registro distintos: {len(reg)} · servicios: {len(svc)} · tareas: {len(task)} · paquetes AppX: {len(appx)}", '']
for p, ts in sorted(by.items(), key=lambda x: -len(x[1])):
    R += [f'## {p}', '']
    cats = collections.defaultdict(list)
    for t in ts:
        cats[t['category'] or '(sin categoría)'].append(t['name'])
    for c, names in sorted(cats.items()):
        R.append(f"- **{c}** ({len(names)}): " + '; '.join(sorted(set(names)))[:1500])
    R.append('')
(out / 'resumen.md').write_text('\n'.join(R), encoding='utf-8-sig')
print(f"consenso: {sum(1 for v in reg.values() if len(v) >= 2)} valores de registro compartidos")
