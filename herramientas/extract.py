"""Extrae las opciones de cada proyecto de optimización a un catálogo unificado.
Uso: python -I extract.py <carpeta_repos> <carpeta_salida>
Lee los repos solo como datos; no ejecuta nada de ellos."""
import json, re, sys, glob, os
from pathlib import Path
import yaml

REPOS = Path(sys.argv[1])
OUT = Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)

TWEAKS = []
EXTRAS = {}

def read(p):
    for enc in ('utf-8-sig', 'utf-16', 'cp1252'):
        try:
            return Path(p).read_text(encoding=enc)
        except (UnicodeDecodeError, UnicodeError):
            continue
    return Path(p).read_text(encoding='utf-8', errors='replace')

def rel(p, proj):
    return str(Path(p).relative_to(REPOS / proj)).replace('\\', '/')

HIVES = [(r'^(HKEY_LOCAL_MACHINE|HKLM:?)\\', 'HKLM\\'), (r'^(HKEY_CURRENT_USER|HKCU:?)\\', 'HKCU\\'),
         (r'^(HKEY_CLASSES_ROOT|HKCR:?)\\', 'HKCR\\'), (r'^(HKEY_USERS|HKU:?)\\', 'HKU\\'),
         (r'^Registry::', '')]

def norm_path(p):
    p = str(p).strip().strip('"\'').replace('\\\\', '\\').rstrip('\\')
    for _ in range(2):
        for pat, rep in HIVES:
            p = re.sub(pat, lambda _m, r=rep: r, p, flags=re.I)
    return p

def slug(s, n=60):
    return re.sub(r'[^a-z0-9]+', '_', str(s).lower()).strip('_')[:n] or 'x'

def tweak(project, file, name, **kw):
    t = {'project': project, 'source_file': file, 'name': name.strip(),
         'description': '', 'category': '', 'recommend': None,
         'registry': [], 'services': [], 'tasks': [], 'appx': [], 'commands': []}
    t.update({k: v for k, v in kw.items() if v is not None})
    if t['description']:
        t['description'] = re.sub(r'\n\s*\[\d+\]:.*', '', t['description']).strip()[:600]
    for r in t['registry']:
        r['path'] = norm_path(r['path'])
    t['id'] = f"{slug(project, 20)}__{slug(name)}"
    TWEAKS.append(t)
    return t

# ---------- extracción genérica (regex) para código y scripts ----------
RX_REGADD = re.compile(r'reg(?:\.exe)?\s+add\s+"?([^"\r\n]+?)"?\s+/v\s+"?([^"/\r\n]+?)"?\s+(?:/t\s+(\w+)\s+)?/d\s+"?([^"\s]*)"?', re.I)
RX_REGDEL = re.compile(r'reg(?:\.exe)?\s+delete\s+"?([^"\r\n]+?)"?\s+(?:/v\s+"?([^"/\r\n]+?)"?\s+)?/f', re.I)
RX_PSPROP = re.compile(r'(?:Set|New)-ItemProperty\b[^\r\n]*?-Path\s+["\']?([^"\'\r\n]+?)["\']?\s+-Name\s+["\']?([^"\'\s]+)["\']?(?:[^\r\n]*?-(?:Value)\s+["\']?([^"\'\s]+))?(?:[^\r\n]*?-(?:Type|PropertyType)\s+(\w+))?', re.I)
RX_CSREG = re.compile(r'Registry\.SetValue\(\s*@?"([^"]+)"\s*,\s*@?"([^"]*)"\s*,\s*([^,)]+)(?:,\s*RegistryValueKind\.(\w+))?', re.I)
RX_CSREG2 = re.compile(r'(?:OpenSubKey|CreateSubKey)\(\s*@?"([^"]+)"', re.I)
RX_SC = re.compile(r'sc(?:\.exe)?\s+config\s+"?([\w.$-]+)"?\s+start=\s*(\w+)', re.I)
RX_SETSVC = re.compile(r'Set-Service\b[^\r\n]*?-Name\s+["\']?([\w.$*-]+)["\']?[^\r\n]*?-StartupType\s+(\w+)', re.I)
RX_GETSVC = re.compile(r'Get-Service\s+-Name\s+["\']?([\w.$-]+)["\']?[^\r\n]*?\|\s*Set-Service\s+-StartupType\s+(\w+)', re.I)
RX_GETTASK = re.compile(r'Get-ScheduledTask\s+(?:-TaskName\s+)?["\']([^"\'*\r\n]+)["\'][^\r\n]*?\|\s*(?:Disable|Enable)-ScheduledTask', re.I)
RX_CSSVC = re.compile(r'(?:DisableService|EnableService|StopService|StartService)\(\s*"([\w.$-]+)"', re.I)
RX_TASK = re.compile(r'(?:schtasks(?:\.exe)?\s+/change\s+/tn\s+|Disable-ScheduledTask\b[^\r\n]*?-TaskName\s+|DisableTask\(\s*@?)["\']?(\\?Microsoft\\Windows\\[^"\'\r\n/]+)', re.I)
RX_APPX = re.compile(r'\b((?:Microsoft|MicrosoftCorporationII|MicrosoftWindows|Clipchamp|king\.com|SpotifyAB|Disney|Facebook|ByteDanceLtd)\.[A-Za-z0-9.]+)\b')
RX_CMD = re.compile(r'^\s*((?:powercfg|bcdedit|fsutil|netsh|dism|Disable-WindowsOptionalFeature|Enable-WindowsOptionalFeature|Set-MpPreference|Set-ProcessMitigation|Disable-MMAgent|Enable-MMAgent)\b[^\r\n]{0,200})', re.I | re.M)

def scan_text(text):
    reg, svc, tasks, appx, cmds = [], [], [], [], []
    for m in RX_REGADD.finditer(text):
        reg.append({'path': m[1], 'name': m[2], 'type': m[3], 'value': m[4]})
    for m in RX_REGDEL.finditer(text):
        reg.append({'path': m[1], 'name': m[2], 'action': 'delete'})
    for m in RX_PSPROP.finditer(text):
        if '$' in m[1]:
            continue
        reg.append({'path': m[1], 'name': m[2], 'value': m[3], 'type': m[4]})
    for m in RX_CSREG.finditer(text):
        reg.append({'path': m[1], 'name': m[2], 'value': m[3].strip().strip('"'), 'type': m[4]})
    for m in RX_SC.finditer(text):
        svc.append({'name': m[1], 'startup': m[2]})
    for m in RX_SETSVC.finditer(text):
        svc.append({'name': m[1], 'startup': m[2]})
    for m in RX_GETSVC.finditer(text):
        svc.append({'name': m[1], 'startup': m[2]})
    for m in RX_GETTASK.finditer(text):
        tasks.append(m[1].strip())
    for m in RX_CSSVC.finditer(text):
        svc.append({'name': m[1], 'startup': 'Disabled' if 'Disable' in m[0] or 'Stop' in m[0] else 'Enabled'})
    for m in RX_TASK.finditer(text):
        tasks.append(m[1].strip())
    if re.search(r'appx|AppxPackage|UninstallStoreApp', text, re.I):
        appx = sorted({a.rstrip('.') for a in RX_APPX.findall(text)})
    cmds = [c.strip() for c in RX_CMD.findall(text)]
    reg = [r for r in reg if re.match(r'^(HK|Registry::)', r['path'].strip('"\''), re.I)]
    return {'registry': dedupe(reg), 'services': dedupe(svc), 'tasks': sorted(set(tasks)),
            'appx': appx, 'commands': list(dict.fromkeys(cmds))[:30]}

def dedupe(items):
    seen, out = set(), []
    for i in items:
        k = json.dumps(i, sort_keys=True).lower()
        if k not in seen:
            seen.add(k); out.append(i)
    return out

def has_content(d):
    return any(d[k] for k in ('registry', 'services', 'tasks', 'appx', 'commands'))

def split_camel(s):
    return re.sub(r'(?<=[a-z0-9])(?=[A-Z])', ' ', s)

# ---------- WinUtil ----------
def winutil():
    p = 'winutil'
    base = REPOS / p / 'config'
    tw = json.loads(read(base / 'tweaks.json'), strict=False)
    for key, v in tw.items():
        if not isinstance(v, dict) or 'Content' not in v:
            continue
        reg = [{'path': r.get('Path', ''), 'name': r.get('Name'), 'type': r.get('Type'),
                'value': r.get('Value'), 'original': r.get('OriginalValue')} for r in v.get('registry', [])]
        svc = [{'name': s.get('Name'), 'startup': s.get('StartupType'), 'original': s.get('OriginalType')} for s in v.get('service', [])]
        tasks = [t.get('Name') for t in v.get('ScheduledTask', [])]
        cmds = [c for c in v.get('InvokeScript', [])]
        g = scan_text('\n'.join(cmds))
        reg += g['registry']; svc += g['services']; tasks += g['tasks']
        tweak(p, 'config/tweaks.json', v['Content'], key=key, description=v.get('Description', ''),
              category=v.get('category', ''), registry=reg, services=svc, tasks=tasks,
              appx=v.get('appx', []), commands=[c.strip()[:1500] for c in cmds],
              revert_commands=[c.strip()[:1500] for c in v.get('UndoScript', [])], link=v.get('link'))
    for fname in ('feature.json', 'dns.json', 'preset.json', 'appx.json'):
        f = base / fname
        if f.exists():
            data = json.loads(read(f), strict=False)
            if fname == 'feature.json':
                for key, v in data.items():
                    if isinstance(v, dict) and 'Content' in v:
                        tweak(p, 'config/feature.json', v['Content'], key=key, description=v.get('Description', ''),
                              category=v.get('category', 'Features'),
                              commands=[f"Enable-WindowsOptionalFeature -FeatureName {x}" for x in v.get('feature', [])] + [c.strip()[:1500] for c in v.get('InvokeScript', [])])
            else:
                EXTRAS[f'winutil_{fname}'] = data
    apps = json.loads(read(base / 'applications.json'), strict=False)
    EXTRAS['winutil_applications'] = {k: {'name': v.get('content'), 'winget': v.get('winget'), 'category': v.get('category')} for k, v in apps.items() if isinstance(v, dict)}

# ---------- privacy.sexy ----------
class AnyTagLoader(yaml.SafeLoader):
    pass
def _any(loader, tag, node):
    if isinstance(node, yaml.MappingNode):
        d = loader.construct_mapping(node, deep=True); d['__tag'] = tag; return d
    if isinstance(node, yaml.SequenceNode):
        return {'__tag': tag, 'items': loader.construct_sequence(node, deep=True)}
    return {'__tag': tag, 'value': loader.construct_scalar(node)}
AnyTagLoader.add_multi_constructor('', _any)

def privacy_sexy():
    p = 'privacy.sexy'
    f = REPOS / p / 'src/application/collections/windows.yaml'
    data = yaml.load(read(f), Loader=AnyTagLoader)
    funcs = {fn['name']: fn for fn in data.get('functions', [])}

    def calls_of(item):
        c = item.get('call')
        return [] if not c else (c if isinstance(c, list) else [c])

    def resolve(call, depth=0):
        """Expande funciones anidadas y devuelve llamadas hoja con parámetros resueltos."""
        name = call.get('function'); params = call.get('parameters', {}) or {}
        fn = funcs.get(name)
        if not fn or depth > 6 or not fn.get('call'):
            return [(name, params, fn)]
        out = [(name, params, None)]  # nivel intermedio: conserva keyPath/serviceName/etc.
        for sub in calls_of(fn):
            sp = {}
            for k, v in (sub.get('parameters') or {}).items():
                if isinstance(v, str):
                    v = re.sub(r'\{\{\s*\$(\w+)[^}]*\}\}', lambda m: str(params.get(m[1], m[0])), v)
                sp[k] = v
            out += resolve({'function': sub.get('function'), 'parameters': sp}, depth + 1)
        return out

    def walk(node, path):
        if 'category' in node:
            for ch in node.get('children', []):
                walk(ch, path + [node['category']])
            return
        reg, svc, tasks, appx, cmds, fnames = [], [], [], [], [], []
        for c in calls_of(node):
            fnames.append(c.get('function'))
            for fname, prm, fn in resolve(c):
                if fname in ('RunInlineCode', 'Comment', 'RunPowerShell') and fn is not None:
                    code = str(prm.get('code', ''))
                    if code and '{{' not in code:
                        g = scan_text(code); reg.extend(g['registry']); svc.extend(g['services']); tasks.extend(g['tasks'])
                    continue
                if 'keyPath' in prm and ('valueName' in prm or 'data' in prm):
                    reg.append({'path': prm['keyPath'], 'name': prm.get('valueName'), 'type': prm.get('dataType'),
                                'value': prm.get('data'), 'action': 'delete' if 'Delete' in (fname or '') else None})
                elif 'keyPath' in prm:
                    reg.append({'path': prm['keyPath'], 'name': None, 'action': (fname or '').lower()})
                if 'serviceName' in prm:
                    svc.append({'name': prm['serviceName'], 'startup': prm.get('defaultStartupMode') and 'Disabled', 'function': fname})
                if 'taskName' in prm or 'taskNamePattern' in prm:
                    tasks.append(f"{prm.get('taskPathPattern', prm.get('taskPath', ''))}{prm.get('taskName', prm.get('taskNamePattern'))}")
                if 'packageName' in prm:
                    appx.append(prm['packageName'])
                if prm and not any(k in prm for k in ('keyPath', 'serviceName', 'packageName', 'taskName', 'taskNamePattern')) \
                        and '{{' not in json.dumps(prm, default=str):
                    cmds.append(f"{fname}({', '.join(f'{k}={v}' for k, v in prm.items())})"[:300])
        if node.get('code'):
            g = scan_text(node['code'])
            reg += g['registry']; svc += g['services']; tasks += g['tasks']; cmds += [node['code'].strip()[:600]]
        tweak(p, 'src/application/collections/windows.yaml', node.get('name', '?'),
              description=node.get('docs', '') if isinstance(node.get('docs'), str) else '',
              category=' > '.join(path), recommend=node.get('recommend'),
              registry=dedupe([r for r in reg if r.get('path')]), services=dedupe(svc), tasks=sorted(set(tasks)),
              appx=sorted(set(appx)), commands=cmds[:20], functions=sorted(set(f for f in fnames if f)),
              has_revert=bool(node.get('revertCode')) or any(funcs.get(f, {}).get('revertCode') for f in fnames if f))

    for a in data['actions']:
        walk(a, [])

# ---------- Sophia Script ----------
def _bloque(texto, inicio):
    """Devuelve el texto entre la llave que abre en/después de `inicio` y su llave de cierre."""
    a = texto.find('{', inicio)
    if a < 0:
        return None, -1
    nivel = 0
    for i in range(a, len(texto)):
        if texto[i] == '{':
            nivel += 1
        elif texto[i] == '}':
            nivel -= 1
            if nivel == 0:
                return texto[a + 1:i], i
    return None, -1

def sophia_rama(cuerpo, variante):
    """Código común (antes del switch) + la rama `"Variante"` del switch($PSCmdlet.ParameterSetName)."""
    sw = re.search(r'switch\s*\(\s*\$PSCmdlet\.ParameterSetName\s*\)', cuerpo)
    if not sw or not variante:
        return cuerpo, False
    bloque_sw, _ = _bloque(cuerpo, sw.end())
    if bloque_sw is None:
        return cuerpo, False
    m = re.search(r'(?m)^\s*"%s"\s*$' % re.escape(variante), bloque_sw)
    if not m:
        return cuerpo, False
    rama, _ = _bloque(bloque_sw, m.end())
    if rama is None:
        return cuerpo, False
    return cuerpo[:sw.start()] + '\n' + rama, True

def sophia():
    p = 'Sophia-Script-for-Windows'
    d = REPOS / p / 'src/Sophia_Script_for_Windows_11'
    psm = read(d / 'Module/Sophia.psm1')
    bodies = {}
    parts = re.split(r'(?m)^function\s+([\w-]+)', psm)
    for i in range(1, len(parts), 2):
        bodies[parts[i]] = parts[i + 1]
    preset = read(d / 'Sophia.ps1').splitlines()
    region, comment, seen = '', [], set()
    for line in preset:
        s = line.strip()
        if s.startswith('#region'):
            region = s[7:].strip(); comment = []; continue
        m = re.match(r'^(#\s*)?([A-Z][A-Za-z]+)\s+(-[A-Za-z]+.*)$', s)
        if m and m[2] in bodies:
            fn, args = m[2], m[3].strip()
            desc = comment[0] if comment else ''
            key = (fn, args)
            if key not in seen:
                seen.add(key)
                variante = re.match(r'-(\w+)', args)
                cuerpo, solo_rama = sophia_rama(bodies[fn], variante[1] if variante else '')
                g = scan_text(cuerpo)
                t = tweak(p, 'src/Sophia_Script_for_Windows_11/Sophia.ps1', f"{fn} {args}",
                          description=desc, category=region, recommend='default preset' if not m[1] else 'opcional',
                          function=fn, implementation_file='src/Sophia_Script_for_Windows_11/Module/Sophia.psm1', **g)
                t['note'] = ('Registro/servicios de la rama "%s" de la función' % variante[1]) if solo_rama else \
                            'Registro/servicios listados = todos los que toca la función (ambas variantes)'
            comment = []; continue
        if s.startswith('#') and not s.startswith('#region') and not s.startswith('#endregion'):
            txt = s.lstrip('#').strip()
            if txt and re.match(r'^[\x00-\x7F]+$', txt):
                comment.append(txt)
        elif not s:
            pass
        else:
            comment = []

# ---------- Win11Debloat ----------
def parse_reg(text):
    out, key = [], None
    for line in text.splitlines():
        line = line.strip()
        m = re.match(r'^\[(-?)(.+)\]$', line)
        if m:
            key = m[2]
            if m[1]:
                out.append({'path': key, 'name': None, 'action': 'delete_key'})
            continue
        m = re.match(r'^(@|"(.+?)")\s*=\s*(.*)$', line)
        if m and key:
            name = '(Default)' if m[1] == '@' else m[2]
            val = m[3]
            typ = 'String'
            if val == '-':
                out.append({'path': key, 'name': name, 'action': 'delete'}); continue
            if val.startswith('dword:'):
                typ, val = 'DWord', int(val[6:], 16)
            elif val.startswith('hex'):
                typ = 'Binary/Hex'
            else:
                val = val.strip('"')
            out.append({'path': key, 'name': name, 'type': typ, 'value': val})
    return out

def win11debloat():
    p = 'Win11Debloat'
    base = REPOS / p
    feats = json.loads(read(base / 'Config/Features.json'))
    labels = json.loads(read(base / 'Config/Languages/en-US/Features.json')).get('Features', {})
    regdir = base / 'Regfiles'
    for f in feats.get('Features', []):
        fid = f['FeatureId']
        lab = labels.get(fid, {}).get('Label', split_camel(fid))
        reg = []
        if f.get('RegistryKey') and (regdir / f['RegistryKey']).exists():
            reg = parse_reg(read(regdir / f['RegistryKey']))
        tweak(p, f"Regfiles/{f['RegistryKey']}" if f.get('RegistryKey') else 'Config/Features.json', lab,
              key=fid, category=f.get('Category') or '', registry=reg,
              revert_file=f"Regfiles/{f['RegistryUndoKey']}" if f.get('RegistryUndoKey') else None,
              min_version=f.get('MinVersion'), max_version=f.get('MaxVersion'))
    apps = json.loads(read(base / 'Config/Apps.json')).get('Apps', [])
    EXTRAS['win11debloat_apps'] = apps

# ---------- Optimizer (hellzerg) ----------
def optimizer():
    p = 'optimizer'
    base = REPOS / p / 'Optimizer'
    for fname in ('OptimizeHelper.cs',):
        text = read(base / fname)
        parts = re.split(r'(?m)^\s*internal static void\s+(\w+)\s*\(\s*\)', text)
        for i in range(1, len(parts), 2):
            name, body = parts[i], parts[i + 1]
            g = scan_text(body)
            if has_content(g) or 'Utilities.' in body:
                calls = sorted(set(re.findall(r'Utilities\.(\w+)\(', body)))
                tweak(p, f'Optimizer/{fname}', split_camel(name), function=name,
                      category='Enable' if name.startswith('Enable') else 'Disable/Optimize' if name.startswith(('Disable', 'Remove', 'Uninstall')) else '',
                      helper_calls=calls, **g)
    en = base / 'Resources/i18n/EN.json'
    if en.exists():
        EXTRAS['optimizer_labels_en'] = json.loads(read(en), strict=False)
    hosts = sorted(glob.glob(str(REPOS / p / '**/*hosts*'), recursive=True))
    EXTRAS['optimizer_files_hosts'] = [rel(h, p) for h in hosts]

# ---------- BleachBit (solo limpiadores de Windows) ----------
def bleachbit():
    import xml.etree.ElementTree as ET
    p = 'bleachbit'
    for f in sorted((REPOS / p / 'cleaners').glob('*.xml')):
        try:
            root = ET.fromstring(read(f).encode('utf-8'))
        except ET.ParseError:
            continue
        if root.get('os') and root.get('os') != 'windows':
            continue
        clabel = (root.findtext('label') or root.get('id') or '').strip()
        for opt in root.findall('option'):
            acts = [a for a in opt.findall('action') if (a.get('os') in (None, 'windows')) and (root.get('os') == 'windows' or a.get('os') == 'windows' or '%' in (a.get('path') or '') or '$' in (a.get('path') or '') and '\\' in (a.get('path') or ''))]
            if not acts:
                continue
            cmds = [f"{a.get('command')} {a.get('search') or ''} {a.get('path') or a.get('regex') or ''}".strip() for a in acts]
            tweak(p, f"cleaners/{f.name}", f"{clabel}: {(opt.findtext('label') or opt.get('id')).strip()}",
                  description=(opt.findtext('description') or '').strip(), category='Limpieza / ' + clabel,
                  commands=cmds[:20], registry=[{'path': a.get('path'), 'action': 'delete'} for a in acts if a.get('command') == 'winreg'])

# ---------- Playbooks YAML (Atlas, ReviOS) ----------
def playbook(p, root_glob):
    files = [Path(x) for x in glob.glob(str(REPOS / p / root_glob), recursive=True)]
    for f in sorted(files):
        if '.git' in f.parts:
            continue
        try:
            data = yaml.load(read(f), Loader=AnyTagLoader)
        except yaml.YAMLError:
            continue
        if not isinstance(data, dict):
            continue
        actions = data.get('actions') or []
        if not isinstance(actions, list) or not actions:
            continue
        reg, svc, tasks, appx, cmds = [], [], [], [], []
        def visit(a):
            if isinstance(a, list):
                for x in a: visit(x)
                return
            if not isinstance(a, dict):
                return
            tag = a.get('__tag', '')
            if 'registryValue' in tag:
                reg.append({'path': a.get('path'), 'name': a.get('value'), 'type': a.get('type'), 'value': a.get('data'), 'action': a.get('operation')})
            elif 'registryKey' in tag:
                reg.append({'path': a.get('path'), 'name': None, 'action': a.get('operation', 'key')})
            elif 'service' in tag:
                svc.append({'name': a.get('name'), 'startup': a.get('operation') or a.get('startup')})
            elif 'scheduledTask' in tag:
                tasks.append(str(a.get('path')))
            elif 'appx' in tag:
                appx.append(str(a.get('name')))
            elif tag:
                cmds.append(f"{tag.lstrip('!')} " + ' '.join(f"{k}={v}" for k, v in a.items() if k not in ('__tag', 'weight'))[:300])
            for v in a.values():
                if isinstance(v, (list, dict)): visit(v)
        visit(actions)
        reg = [r for r in reg if r.get('path')]
        if not (reg or svc or tasks or appx or cmds):
            continue
        tweak(p, rel(f, p), str(data.get('title') or f.stem), description=str(data.get('description') or ''),
              category=rel(f.parent, p), registry=dedupe(reg), services=dedupe(svc), tasks=sorted(set(tasks)),
              appx=sorted(set(appx)), commands=cmds[:30])

# ---------- Atlas (definiciones .psd1 convertidas a JSON por atlas_psd1_to_json.ps1) ----------
def atlas():
    p = 'Atlas'
    f = REPOS / 'atlas_defs.json'
    if not f.exists():
        print('  falta atlas_defs.json: correr atlas_psd1_to_json.ps1 primero'); return
    d = json.loads(read(f))
    aslist = lambda x: [] if x is None else (x if isinstance(x, list) else [x])

    def work(block):
        reg = [{'path': r.get('Path', ''), 'name': r.get('Name'), 'type': r.get('Type'), 'value': r.get('Data'),
                'action': r.get('Operation')} for r in aslist(block.get('Registry')) if isinstance(r, dict)]
        svc = [{'name': s.get('Name'), 'startup': s.get('StartupType') or s.get('Operation')} for s in aslist(block.get('Services')) if isinstance(s, dict)]
        tasks = [str(t.get('Path')) for t in aslist(block.get('ScheduledTasks')) if isinstance(t, dict)]
        cmds = [f"{k}: {block[k]}" for k in ('MachineAction', 'UserAction', 'Action', 'Script') if block.get(k)]
        return {'registry': reg, 'services': svc, 'tasks': tasks, 'commands': cmds}

    for t in d.get('tweaks', []):
        data = t['data']
        cat = t['slug'].split('/')[0]
        tweak(p, t['file'], str(data.get('Name') or t['slug']), description=str(data.get('Description') or ''),
              category=f'Install tweaks › {cat}', key=t['slug'], **work(data))
    for t in d.get('toggles', []):
        data = t['data']
        group = t['file'].split('/')[-2]
        for st in aslist(data.get('States')):
            if not isinstance(st, dict) or st.get('Internal'):
                continue
            launcher = str(st.get('Launcher') or '')
            tweak(p, t['file'], f"{data.get('Name')}: {st.get('Name')}", description=str(data.get('Description') or ''),
                  category=f'Toggles › {group}', key=f"{data.get('Name')}.{st.get('Name')}",
                  recommend='default' if '(default)' in launcher else None, launcher=launcher or None, **work(st))

# ---------- Genérico: un tweak por archivo / etiqueta ----------
CODE_EXT = {'.ps1', '.psm1', '.bat', '.cmd', '.reg', '.cs', '.ts', '.js', '.tsx', '.jsx'}
SKIP = re.compile(r'[\\/](\.git|node_modules|tests?|docs?|locales?|i18n|Localizations?|dist|build|bin|obj)[\\/]', re.I)

def generic(p):
    for f in sorted((REPOS / p).rglob('*')):
        if not f.is_file() or f.suffix.lower() not in CODE_EXT or SKIP.search(str(f)):
            continue
        text = read(f)
        if f.suffix.lower() == '.reg':
            reg = parse_reg(text)
            if reg:
                tweak(p, rel(f, p), split_camel(f.stem.replace('_', ' ')), category=rel(f.parent, p), registry=reg)
            continue
        sections = []
        if f.suffix.lower() == '.cs':
            # resolver constantes: const string keyName = @"HKEY..."; const int desiredValue = 0;
            consts = dict(re.findall(r'const\s+(?:string|int|uint)\s+(\w+)\s*=\s*@?("?[^;"]*"?)\s*;', text))
            if consts:
                def sub_args(m):
                    args = re.sub(r'\b(' + '|'.join(map(re.escape, consts)) + r')\b',
                                  lambda a: consts[a[1]] if consts[a[1]].startswith('"') else consts[a[1]], m[0])
                    return args
                text = re.sub(r'Registry\.SetValue\([^;]*\);', sub_args, text)
                text = re.sub(r'(?:OpenSubKey|CreateSubKey|DeleteValue)\([^;]*\)', sub_args, text)
            if re.search(r'\b(DoFeature|UndoFeature|CheckFeature|DoAssessment)\b', text):
                g = scan_text(text)
                if has_content(g):
                    m = re.search(r'class\s+(\w+)', text)
                    info = re.search(r'(?:Info|Description)\(\)\s*\{\s*return\s+"([^"]{5,300})"', text)
                    tweak(p, rel(f, p), split_camel(m[1] if m else f.stem), description=info[1] if info else '',
                          category=rel(f.parent, p), **g)
                continue
        if f.suffix.lower() in ('.bat', '.cmd'):
            chunks = re.split(r'(?m)^:([A-Za-z][\w]+)\s*$', text)
            if len(chunks) > 3:
                sections = [(chunks[i], chunks[i + 1]) for i in range(1, len(chunks), 2)]
        elif f.suffix.lower() == '.cs':
            chunks = re.split(r'(?m)^\s*(?:public|internal|private)\s+(?:static\s+|override\s+|async\s+)*[\w<>]+\s+(\w+)\s*\([^)]*\)\s*$', text)
            if len(chunks) > 3:
                sections = [(chunks[i], chunks[i + 1]) for i in range(1, len(chunks), 2)]
        if not sections:
            sections = [(f.stem, text)]
        for name, body in sections:
            g = scan_text(body)
            if has_content(g) and (g['registry'] or g['services'] or g['tasks'] or len(g['appx']) > 0 or len(g['commands']) > 0):
                title = name if name != f.stem else split_camel(f.stem.replace('_', ' ').replace('-', ' '))
                desc = ''
                m = re.search(r'(?:Description|ShortDescription|Info)\s*[=(:]\s*"([^"]{10,300})"', body)
                if m: desc = m[1]
                tweak(p, rel(f, p), title if name == f.stem else f"{split_camel(f.stem)}: {split_camel(name)}",
                      description=desc, category=rel(f.parent, p), **g)

# ---------- ejecución ----------
present = {d.name for d in REPOS.iterdir() if d.is_dir()}
RUN = [('winutil', winutil), ('privacy.sexy', privacy_sexy), ('Sophia-Script-for-Windows', sophia),
       ('Win11Debloat', win11debloat), ('optimizer', optimizer), ('bleachbit', bleachbit),
       ('Atlas', atlas), ('playbook', lambda: playbook('playbook', '**/*.yml'))]
done = set()
for name, fn in RUN:
    if name in present:
        before = len(TWEAKS)
        try:
            fn()
        except Exception as e:
            print(f'ERROR en {name}: {type(e).__name__}: {e}')
        print(f'{name}: {len(TWEAKS) - before} opciones')
        done.add(name)
for name in sorted(present - done):
    before = len(TWEAKS)
    generic(name)
    print(f'{name} (genérico): {len(TWEAKS) - before} opciones')

# ids únicos
seen = {}
for t in TWEAKS:
    i = t['id']
    if i in seen:
        seen[i] += 1; t['id'] = f"{i}_{seen[i]}"
    else:
        seen[i] = 1

(OUT / 'tweaks.json').write_text(json.dumps(TWEAKS, indent=1, ensure_ascii=False, default=str), encoding='utf-8')
(OUT / 'extras.json').write_text(json.dumps(EXTRAS, indent=1, ensure_ascii=False, default=str), encoding='utf-8')
print(f'TOTAL: {len(TWEAKS)} opciones')
