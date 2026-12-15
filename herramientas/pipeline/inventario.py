"""Estima cuántos cambios de registro hay en cada fuente y qué tan mecánico es leerlos (T-005, para T-006).

    python -I herramientas/pipeline/inventario.py                          (tabla por fuente)
    python -I herramientas/pipeline/inventario.py --cruce winutil sophia   (HKCU en común entre fuentes)
    python -I herramientas/pipeline/inventario.py --destino D:\\x

Es una estimación, no un extractor: no emite átomos ni valida datos. Lee los clones como texto, sin red, sin
ejecutar nada y sin escribir. Antes comprueba que cada clon coincide con el lock.

Qué se cuenta: pares (clave, nombre de valor) distintos que la fuente escribe, borra o usa como opción, por
colmena. Una instrucción de escritura cuya clave o nombre no es un literal (o una variable asignada con un
literal en el mismo archivo) cuenta como "sin resolver".
"""
import argparse
import collections
import json
import os
import re
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico  # noqa: E402
from pipeline import fuentes  # noqa: E402

Op = collections.namedtuple('Op', 'colmena clave nombre')  # nombre None: la clave entera
SIN_RESOLVER = None

COLMENAS = {'hkcu': 'HKCU', 'hkey_current_user': 'HKCU', 'hklm': 'HKLM', 'hkey_local_machine': 'HKLM', 'hkcr': 'HKCR',
            'hkey_classes_root': 'HKCR', 'hku': 'HKU', 'hkey_users': 'HKU', 'hkcc': 'HKCC', 'hkey_current_config': 'HKCC'}


def op(ruta, nombre):
    """Op a partir de una ruta con colmena, o SIN_RESOLVER si tiene partes variables."""
    ruta = re.sub(r'^(Microsoft\.PowerShell\.Core\\)?Registry::', '', ruta.strip().strip('\'"'), flags=re.I)
    colmena, _, clave = ruta.replace('\\\\', '\\').replace('/', '\\').partition('\\')
    colmena = COLMENAS.get(colmena.rstrip(':').lower())
    if not colmena or not clave or re.search(r'[${}*]|%\w+%', clave) and not re.search(r'\{[0-9A-Fa-f-]{36}\}', clave):
        return SIN_RESOLVER
    if nombre is not None and re.search(r'^\$|\$\(|\{\{', nombre):
        return SIN_RESOLVER
    return Op(colmena, clave.strip('\\').lower(), None if nombre is None else nombre.lower())


# --- un lector por formato: texto -> lista de Op o SIN_RESOLVER -----------------------------------

def lector_reg(t):
    salida, ruta = [], None
    for linea in t.splitlines():
        linea = linea.strip()
        if m := re.fullmatch(r'\[(-?)(.+)\]', linea):
            ruta = m[2]
            if m[1]:
                salida.append(op(ruta, None))
        elif ruta and (m := re.match(r'(?:"((?:[^"\\]|\\.)*)"|@)\s*=', linea)):
            salida.append(op(ruta, m[1] or ''))
    return salida


def lector_winutil(t):
    # strict=False: el archivo trae tabulaciones o saltos crudos dentro de cadenas, que JSON no admite.
    return [op(r['Path'], r['Name']) for opcion in json.loads(t, strict=False).values() for r in opcion.get('registry', [])]


def lector_bloatynosy(t):
    salida = []
    for seccion in re.split(r'(?m)^\[.+\]\s*$', t)[1:]:
        d = dict(re.findall(r'(?m)^(\w+)=(.*?)(?:\s+;.*)?\s*$', seccion))
        for i in [''] + [str(n) for n in range(2, 100)]:
            if 'ValueName' + i not in d:
                break
            nombre = d['ValueName' + i]
            salida.append(op(d.get('Path' + i, d.get('Path', '')), '' if nombre == '(Default)' else nombre))
    return salida


def lector_ame(t):
    """YAML de playbook: se leen las acciones !registryValue y !registryKey de una línea."""
    salida = []
    for m in re.finditer(r'(?m)^\s*- !registry(Value|Key):(.*)$', t):
        c = dict((k, a if a else b) for k, a, b in re.findall(r"(\w+):\s*(?:'((?:[^']|'')*)'|([^,'}]+))", m[2]))
        salida.append(op(c.get('path', ''), c.get('value', '') if m[1] == 'Value' else None))
    return salida


def lector_atlas(t):
    salida = []
    for m in re.finditer(r"@\{[^{}\n]*\bPath\s*=\s*(['\"])(HK.+?)\1([^\n]*)", t):
        n = re.search(r"\bName\s*=\s*(['\"])(.*?)\1", m[3])
        salida.append(op(m[2], n[2] if n else None))
    return salida


def lector_privacy_sexy(t):
    """Llamadas a las funciones compartidas de registro: cada una trae sus parámetros en las líneas siguientes."""
    salida = []
    for m in re.finditer(r'(?m)^([ -]*)function: (SetRegistryValue|DeleteRegistryValue|SoftDeleteRegistryKey|ClearRegistryValues|'
                         r'SetEdgePolicyViaRegistry|SetEdgeUpdatePolicyViaRegistry)\s*\n', t):
        sangria = ' ' * len(m[1])
        parametros = re.match(sangria + r'parameters:\s*\n((?:' + sangria + r' .*\n|\s*\n)+)', t[m.end():])
        c = dict(re.findall(r'(?m)^\s*(\w+): *(.*?)(?: +#.*)?$', parametros[1] if parametros else ''))
        nombre = c.get('valueName', '').strip('\'"')
        if m[2] == 'SetEdgePolicyViaRegistry':
            salida.append(op(r'HKLM\SOFTWARE\Policies\Microsoft\Edge', nombre))
        elif m[2] == 'SetEdgeUpdatePolicyViaRegistry':
            salida.append(op(r'HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate', nombre))
        else:
            salida.append(op(c.get('keyPath', ''), nombre if 'RegistryValue' in m[2] and 'valueName' in c else None))
    return salida


def lector_powershell(t):
    """Set/New/Remove-ItemProperty, Set-RegistryValue propias y `reg add|delete`."""
    variables = {k.lower(): v for k, _, v in re.findall(r'(?m)^\s*\$(\w+)\s*=\s*(["\'])(.*?)\2\s*;?\s*$', t)}
    ficha = r'(?:"[^"]*"|\'[^\']*\'|@\([^)]*\)|[^\s,;|)]+)(?:\s*,\s*(?:"[^"]*"|\'[^\']*\'|[^\s,;|)]+))*'
    salida = []
    for linea in t.splitlines():
        if linea.lstrip().startswith('#'):
            continue
        if m := re.search(r'\b(?:Set|New|Remove)-ItemProperty\b(.*)', linea, re.I):
            con = {k.lower(): v for k, v in re.findall(r'-(Path|LiteralPath|Name)[\s:]+(' + ficha + ')', m[1], re.I)}
            resto = re.sub(r'-(?:Path|LiteralPath|Name|Value|PropertyType|Type|ErrorAction)[\s:]+' + ficha + r'|-\w+', ' ', m[1], flags=re.I)
            sueltos = re.findall(ficha, resto)
            rutas = con.get('path') or con.get('literalpath') or (sueltos.pop(0) if sueltos else '')
            nombres = con.get('name') or (sueltos.pop(0) if sueltos else '$')
        elif m := re.search(r"\bSet-RegistryValue\s+(['\"])(.+?)\1\s+(['\"])(.*?)\3", linea, re.I):
            rutas, nombres = m[2], m[4]
        elif m := re.search(r'\breg(?:\.exe)?["\']?\s+(?:add|delete)\s+("[^"]+"|\'[^\']+\'|\S+)(.*)', linea, re.I):
            v = re.search(r'/v\s+("[^"]*"|\'[^\']*\'|\S+)', m[2], re.I)
            rutas, nombres = m[1], v[1] if v else ''
        else:
            continue
        for ruta in re.split(r'\s*,\s*', rutas):
            ruta = ruta.strip('\'"')
            ruta = re.sub(r'^\$(\w+)', lambda x: variables.get(x[1].lower(), x[0]), ruta)
            if not ruta.startswith('$') and not re.match(r'(Microsoft|Registry::|HK)', ruta, re.I):
                continue  # ItemProperty de un archivo, no de registro
            for nombre in re.split(r'\s*,\s*', nombres):
                salida.append(op(ruta, nombre.strip('\'"')))
    return salida


def lector_csharp(t):
    """Registry.SetValue(clave, nombre, ...) con literales o constantes del mismo archivo, y `reg add` en plugins."""
    literal = r'@?"((?:[^"\\]|\\.)*)"'
    crudo = r'(@?"(?:[^"]*)"|[\w.]+)'
    const = {k: v for k, v in re.findall(r'\bstring\s+(\w+)\s*=\s*' + literal, t)}

    def valor(x):
        return x.lstrip('@').strip('"') if '"' in x else const.get(x, '$')
    salida = [op(valor(m[1]), valor(m[2])) for m in re.finditer(r'\bRegistry\.SetValue\(\s*' + crudo + r'\s*,\s*' + crudo, t)]
    sueltas = len(re.findall(r'\.(?:SetValue|DeleteValue|DeleteSubKey(?:Tree)?)\(|TryDeleteRegistryValue\(', t)) - len(salida)
    return salida + [SIN_RESOLVER] * max(0, sueltas)


def lector_bleachbit(t):
    return [op(a, n or None) for a, n in re.findall(r'command="winreg"\s+path="([^"]+)"(?:\s+name="([^"]*)")?', t)]


def lector_tiny(t):
    """Escribe en las colmenas de una imagen montada; acá se traducen a su equivalente en un sistema vivo."""
    for montada, viva in (('zNTUSER', 'HKCU'), ('zDEFAULT', r'HKU\.DEFAULT'), ('zSOFTWARE', r'HKLM\SOFTWARE'), ('zSYSTEM', r'HKLM\SYSTEM')):
        t = re.sub(r'HKLM\\' + montada, lambda _: viva, t, flags=re.I)
    return lector_powershell(t)


# Por fuente: [(expresión regular de la ruta completa, lector)]. Solo los archivos que definen cambios; sin pruebas, documentación
# ni variantes repetidas. Lo que se deja afuera está explicado en fuentes/INVENTARIO.md.
LECTORES = {
    'atlas': [(r'package/Executables/AtlasModules/Toggles/.*\.psd1', lector_atlas),
              (r'package/Executables/AtlasModules/Scripts/Tweaks/.*\.psd1', lector_atlas)],
    'bleachbit': [(r'cleaners/.*\.xml', lector_bleachbit)],
    'bloatynosy': [(r'Data/WinRules\.ini', lector_bloatynosy), (r'Plugins/Packs/.*\.ini', lector_bloatynosy)],
    'debloat-windows-10': [(r'scripts/.*\.ps1', lector_powershell), (r'utils/.*\.reg', lector_reg)],
    'optimizer': [(r'Optimizer/OptimizeHelper\.cs', lector_csharp), (r'Optimizer/Resources/Scripts/.*\.reg', lector_reg),
                  (r'Optimizer/Resources/Scripts/.*\.bat', lector_powershell)],
    'privacy-sexy': [(r'src/application/collections/windows\.yaml', lector_privacy_sexy)],
    'revi-playbook': [(r'src/Configuration/Tasks/registry/.*\.yml', lector_ame)],
    'sophia': [(r'src/Sophia_Script_for_Windows_11/Module/Sophia\.psm1', lector_powershell)],
    'thisiswin11': [(r'src/TIW11/Modules/OpenTweaks/.*\.cs', lector_csharp)],
    'tiny11builder': [(r'tiny11maker\.ps1', lector_tiny), (r'tiny11Coremaker\.ps1', lector_tiny)],
    'win11debloat': [(r'Regfiles/[^/]*\.reg', lector_reg)],
    'windows10debloater': [(r'Windows10Debloater\.ps1', lector_powershell), (r'Individual Scripts/.*', lector_powershell)],
    'winutil': [(r'config/tweaks\.json', lector_winutil)],
    'xd-antispy': [(r'xd-AntiSpy/Settings/.*\.cs', lector_csharp), (r'plugins/.*\.json', lector_powershell)],
}


def leer_texto(ruta):
    with open(fuentes.larga(ruta), 'rb') as f:
        datos = f.read()
    if datos[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return datos.decode('utf-16')
    return datos.decode('utf-8-sig', 'replace')


def medir(clon, lectores):
    """(archivos con cambios, operaciones distintas, lecturas resueltas, sin resolver)."""
    rutas = sorted(fuentes.leer_contenido(clon)[0])
    archivos, ops, resueltas, sin = 0, set(), 0, 0
    for patron, lector in lectores:
        for ruta in rutas:
            if not re.fullmatch(patron, ruta):
                continue
            leidas = lector(leer_texto(os.path.join(clon, ruta)))
            buenas = [o for o in leidas if o is not SIN_RESOLVER]
            archivos += bool(leidas)
            resueltas += len(buenas)
            sin += len(leidas) - len(buenas)
            ops.update(buenas)
    return archivos, ops, resueltas, sin


def main(argv):
    sys.stdout.reconfigure(encoding='utf-8')
    p = argparse.ArgumentParser(description='Estimación de cambios de registro por fuente.')
    p.add_argument('--destino', default=fuentes.DESTINO)
    p.add_argument('--cruce', nargs='+', metavar='ID', help='fuentes a comparar (HKCU, solo valores)')
    a = p.parse_args(argv)
    lock = canonico.leer(fuentes.LOCK)[0]['fuentes']
    todo = {}
    print('| Fuente | Archivos | HKCU | HKLM | Otras | Claves enteras | Lecturas resueltas | Sin resolver | Resueltas |')
    print('|---|--:|--:|--:|--:|--:|--:|--:|--:|')
    for f in lock:
        clon = os.path.join(a.destino, f['id'])
        dif = fuentes.revisar(clon, f)
        if dif:
            print(f'ERROR: {f["id"]} no coincide con el lock: {dif[0]}', file=sys.stderr)
            return 2
        archivos, ops, resueltas, sin = medir(clon, LECTORES[f['id']])
        todo[f['id']] = ops
        c = collections.Counter(o.colmena for o in ops)
        print(f'| {f["id"]} | {archivos} | {c["HKCU"]} | {c["HKLM"]} | {len(ops) - c["HKCU"] - c["HKLM"]} | '
              f'{sum(o.nombre is None for o in ops)} | {resueltas} | {sin} | {100 * resueltas // max(1, resueltas + sin)} % |')
    hkcu = {i: {o for o in ops if o.colmena == 'HKCU' and o.nombre is not None} for i, ops in todo.items()}
    veces = collections.Counter(o for ops in hkcu.values() for o in ops)
    print(f'\nValores HKCU distintos en las 14 fuentes: {len(veces)}; en 2 o más: {sum(v >= 2 for v in veces.values())}; '
          f'en 3 o más: {sum(v >= 3 for v in veces.values())}')
    if a.cruce:
        comunes = collections.Counter(o for i in a.cruce for o in hkcu[i])
        print(f'Cruce de {", ".join(a.cruce)}: {len(comunes)} valores HKCU distintos; ' +
              '; '.join(f'en {n} o más: {sum(v >= n for v in comunes.values())}' for n in range(2, len(a.cruce) + 1)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
