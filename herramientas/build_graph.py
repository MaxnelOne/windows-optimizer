"""Convierte catalogo/tweaks.json en un grafo de graphify (sin LLM: todo EXTRACTED).
Uso (desde la carpeta del proyecto): python -I build_graph.py catalogo/tweaks.json
Nodos: proyecto, categoría, opción (tweak), valor de registro, servicio, tarea programada, app AppX.
Aristas: proyecto->opción, opción->categoría, opción->registro/servicio/tarea/appx."""
import json, re, sys, collections
from pathlib import Path
from graphify.build import build_from_json
from graphify.cluster import cluster, score_all
from graphify.analyze import god_nodes, surprising_connections, suggest_questions
from graphify.report import generate
from graphify.export import to_json

URLS = {
    'optimizer': 'https://github.com/hellzerg/optimizer', 'winutil': 'https://github.com/ChrisTitusTech/winutil',
    'privacy.sexy': 'https://github.com/undergroundwires/privacy.sexy',
    'Sophia-Script-for-Windows': 'https://github.com/farag2/Sophia-Script-for-Windows',
    'Win11Debloat': 'https://github.com/Raphire/Win11Debloat', 'bleachbit': 'https://github.com/bleachbit/bleachbit',
    'Atlas': 'https://github.com/Atlas-OS/Atlas', 'playbook': 'https://github.com/meetrevision/playbook',
    'HoneCtrl': 'https://github.com/auraside/HoneCtrl', 'Hone': 'https://github.com/auraside/Hone',
    'ThisIsWin11': 'https://github.com/builtbybel/ThisIsWin11', 'BloatyNosy': 'https://github.com/builtbybel/BloatyNosy',
    'xd-AntiSpy': 'https://github.com/builtbybel/xd-AntiSpy', 'Windows10Debloater': 'https://github.com/Sycnex/Windows10Debloater',
    'Debloat-Windows-10': 'https://github.com/W4RH4WK/Debloat-Windows-10', 'tiny11builder': 'https://github.com/ntdevlabs/tiny11builder',
}

def slug(s, n=90):
    return re.sub(r'[^a-z0-9]+', '_', str(s).lower()).strip('_')[:n] or 'x'

T = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))
nodes, edges = {}, []

def node(i, label, ftype, src, **extra):
    if i not in nodes:
        nodes[i] = {'id': i, 'label': label, 'file_type': ftype, 'source_file': src, 'source_location': None,
                    'source_url': extra.pop('url', None), 'captured_at': None, 'author': None, 'contributor': None, **extra}
    return i

def edge(a, b, rel, src):
    edges.append({'source': a, 'target': b, 'relation': rel, 'confidence': 'EXTRACTED', 'confidence_score': 1.0,
                  'source_file': src, 'source_location': None, 'weight': 1.0})

for t in T:
    p = t['project']
    src = f"repos/{p}/{t['source_file']}"
    pid = node(f"proj__{slug(p)}", p, 'concept', URLS.get(p, p), url=URLS.get(p))
    tid = node(f"tw__{t['id']}", f"[{p}] {t['name']}"[:140], 'code', src)
    edge(pid, tid, 'implements', src)
    if t.get('category'):
        cid = node(f"cat__{slug(p, 20)}__{slug(t['category'], 60)}", f"{p} › {t['category']}"[:120], 'concept', src)
        edge(tid, cid, 'conceptually_related_to', src)
    for r in t.get('registry', []):
        path = r.get('path') or ''
        if r.get('name'):
            rid = node(f"reg__{slug(path + '__' + str(r['name']), 150)}", f"{path}\\{r['name']}", 'concept', src)
        else:
            rid = node(f"regkey__{slug(path, 150)}", f"{path}\\ (clave)", 'concept', src)
        edge(tid, rid, 'references', src)
    for s in t.get('services', []):
        if s.get('name'):
            edge(tid, node(f"svc__{slug(s['name'])}", f"Servicio {s['name']}", 'concept', src), 'references', src)
    for k in t.get('tasks', []):
        edge(tid, node(f"task__{slug(k, 120)}", f"Tarea {k}", 'concept', src), 'references', src)
    for a in t.get('appx', []):
        edge(tid, node(f"appx__{slug(a)}", f"AppX {a}", 'concept', src), 'references', src)

extraction = {'nodes': list(nodes.values()), 'edges': edges, 'hyperedges': [], 'input_tokens': 0, 'output_tokens': 0}
out = Path('graphify-out'); out.mkdir(exist_ok=True)
(out / '.graphify_extract.json').write_text(json.dumps(extraction, ensure_ascii=False), encoding='utf-8')
root = str(Path('.').resolve())
G = build_from_json(extraction, root=root, directed=False)
print(f'Grafo: {G.number_of_nodes()} nodos, {G.number_of_edges()} aristas')
communities = cluster(G)
cohesion = score_all(G, communities)

# Etiquetas: proyecto + categoría más frecuentes entre las opciones de cada comunidad
labels = {}
for cid, members in communities.items():
    cats = collections.Counter(); projs = collections.Counter(); kinds = collections.Counter()
    for m in members:
        if m.startswith('cat__'):
            cats[nodes[m]['label']] += 1
        elif m.startswith('tw__'):
            projs[nodes[m]['label'].split(']')[0].strip('[')] += 1
        kinds[m.split('__')[0]] += 1
    keys = collections.Counter()
    for m in members:
        if m.startswith(('reg__', 'regkey__')):
            parts = nodes[m]['label'].replace(' (clave)', '').rstrip('\\').split('\\')
            keys['\\'.join(parts[-3:-1]) if m.startswith('reg__') else '\\'.join(parts[-2:])] += 1
        elif m.startswith('svc__'):
            keys['Servicios'] += 1
        elif m.startswith('task__'):
            keys['Tareas programadas'] += 1
        elif m.startswith('appx__'):
            keys['Apps AppX'] += 1
    top_key = keys.most_common(1)[0][0] if keys else ''
    top_cat = cats.most_common(1)[0][0].split('›')[-1].split('/')[-1].strip() if cats else ''
    if len(projs) > 1:
        lab = f"{top_key or top_cat} ({len(projs)} proyectos)"
    else:
        p0 = projs.most_common(1)[0][0] if projs else ''
        lab = f"{p0}: {top_cat or top_key}" if p0 else (top_key or kinds.most_common(1)[0][0])
    labels[cid] = lab[:70]

detection = {'total_files': len({t['project'] + t['source_file'] for t in T}), 'total_words': 0,
             'files': {'code': sorted({f"repos/{t['project']}/{t['source_file']}" for t in T})}, 'scan_root': root}
tokens = {'input': 0, 'output': 0}
gods = god_nodes(G)
surprises = surprising_connections(G, communities)
questions = suggest_questions(G, communities, labels)
if not to_json(G, communities, str(out / 'graph.json'), force=True, community_labels=labels):
    raise SystemExit('to_json se negó a escribir graph.json')
(out / 'GRAPH_REPORT.md').write_text(generate(G, communities, cohesion, labels, gods, surprises, detection, tokens, root,
                                              suggested_questions=questions), encoding='utf-8')
(out / '.graphify_labels.json').write_text(json.dumps({str(k): v for k, v in labels.items()}, ensure_ascii=False), encoding='utf-8')
(out / '.graphify_root').write_text(root, encoding='utf-8')
print(f'Comunidades: {len(communities)}')
