"""Lectores de las fuentes que escriben el registro desde código o desde listas propias (T-011).

Dan registros crudos con la misma forma que lectores.py, pero con una diferencia: el código trae rutas o datos que
salen de variables, y eso no se puede leer sin ejecutarlo. Lo que no es un literal se saltea y se cuenta en
`SIN_LEER`; nunca se adivina. Solo se toma el estado que la fuente aplica: lo que hace al deshacer no respalda nada.
"""
import collections
import os
import re

from pipeline import fuentes
from pipeline.lectores import _crudo, _texto, leer_reg

SIN_LEER = collections.Counter()
VALOR = r'"(?:[^"`]|`.)*"|\'(?:[^\']|\'\')*\'|[^\s;|)}]+'


def _archivos(clon, patron):
    return sorted(r for r in fuentes.leer_contenido(clon)[0] if re.fullmatch(patron, r))


def _sin_comillas(x):
    return x[1:-1] if len(x) > 1 and x[0] in '"\'' and x[-1] == x[0] else x


def _ruta(x):
    """Clave con colmena, o None si tiene partes variables."""
    x = re.sub(r'^(Microsoft\.PowerShell\.Core\\)?Registry::', '', _sin_comillas(x.strip()), flags=re.I)
    x = x.replace('\\\\', '\\').replace('/', '\\')
    sin_guid = re.sub(r'\{[0-9A-Fa-f-]{36}\}', '', x)
    if not re.match(r'(?i)(HKCU|HKLM|HKU|HKCR|HKEY_\w+):?\\', x) or re.search(r'[${}*%]', sin_guid):
        return None
    return re.sub(r'^(\w+):\\', r'\1\\', x).rstrip('\\')


def _agregar(salida, proyecto, archivo, n, opcion, ruta, nombre, accion, tipo=None, dato=None, hasta=None):
    clave = _ruta(ruta or '')
    entero = tipo and re.fullmatch(r'(?i)(reg_)?[dq]word', tipo)
    if clave is None or nombre is not None and re.search(r'[$]|\{\{', nombre) or \
            dato is not None and (re.search(r'\$|\{\{', dato) or entero and not re.fullmatch(r'0[xX][0-9a-fA-F]+|\d+', dato)):
        SIN_LEER[proyecto] += 1
        return
    if tipo:
        tipo = re.sub(r'(?i)^reg_', '', tipo).replace('_', '')
        tipo = {'multisz': 'multistring', 'expandsz': 'expandstring', 'sz': 'string'}.get(tipo.lower(), tipo.lower())
        if entero and not dato.lower().startswith('0x'):
            dato = str(int(dato))
    salida.append(_crudo(proyecto, archivo, n, hasta or n, opcion, clave, nombre, accion, tipo, dato))


def _escribir(salida, proyecto, archivo, n, opcion, ruta, nombre, tipo, dato, hasta=None):
    forma = (tipo or '').lower().replace('reg_', '').replace('_', '')
    if forma in ('multisz', 'multistring', 'none') or forma == 'binary' and not re.fullmatch(r'([0-9a-fA-F]{2}[\s,]*)+', dato):
        SIN_LEER[proyecto] += 1
        return
    _agregar(salida, proyecto, archivo, n, opcion, ruta, nombre, 'establecer_valor', tipo, dato, hasta)


# --- PowerShell y reg.exe ---------------------------------------------------------------------------

def _lineas_powershell(proyecto, archivo, opcion, lineas, texto, traducir=lambda x: x, quitar=True):
    """lineas: [(número, línea, opción o None)]. Set/New/Remove-ItemProperty, Set-RegistryValue y reg add|delete."""
    variables = {k.lower(): v for k, _, v in re.findall(r'(?m)^\s*\$(\w+)\s*=\s*(["\'])(.*?)\2\s*;?\s*$', texto)}
    salida = []
    for n, linea, propia in lineas:
        op = propia or opcion
        if linea.lstrip().startswith(('#', '//', '::', 'rem ', 'REM ')):
            continue
        linea = traducir(linea)
        if m := re.search(r'(?i)\b(Set|New|Remove)-ItemProperty\b(.*)', linea):
            con = {k.lower(): _sin_comillas(v) for k, v in re.findall(r'(?i)-(Path|LiteralPath|Name|Value|PropertyType|Type)[\s:]+(' + VALOR + ')', m[2])}
            resto = re.sub(r'(?i)-(?:Path|LiteralPath|Name|Value|PropertyType|Type|ErrorAction)[\s:]+(?:' + VALOR + r')|-\w+', ' ', m[2])
            sueltos = [_sin_comillas(x) for x in re.findall(VALOR, resto)]
            ruta = con.get('path') or con.get('literalpath') or (sueltos.pop(0) if sueltos else '')
            nombre = con.get('name') or (sueltos.pop(0) if sueltos else '$')
            ruta = re.sub(r'^\$(\w+)', lambda x: variables.get(x[1].lower(), x[0]), ruta)
            if re.match(r'(?i)[A-Z]:\\|\$env', ruta):
                continue  # un archivo
            if m[1].lower() == 'remove':
                if quitar:
                    _agregar(salida, proyecto, archivo, n, op, ruta, nombre, 'eliminar_valor')
                continue
            dato = con.get('value', sueltos[0] if sueltos else '$')
            # Sin tipo, PowerShell guarda un entero como DWORD y lo demás como texto.
            tipo = con.get('propertytype') or con.get('type') or ('DWord' if re.fullmatch(r'\d+|0x[0-9a-fA-F]+', dato) else 'String')
            _escribir(salida, proyecto, archivo, n, op, ruta, '' if nombre == '(default)' else nombre, tipo, dato)
        elif m := re.search(r'(?i)\bSet-RegistryValue\s+(' + VALOR + r')\s+(' + VALOR + r')\s+(' + VALOR + r')\s+(' + VALOR + ')', linea):
            _escribir(salida, proyecto, archivo, n, op, *(_sin_comillas(m[k]) for k in (1, 2, 3, 4)))
        elif m := re.search(r'(?i)\breg(?:\.exe)?["\']?\s+(add|delete)\s+("[^"]+"|\'[^\']+\'|\S+)(.*)', linea):
            c = {k.lower(): _sin_comillas(v) for k, v in re.findall(r'(?i)/(v|t|d)\s+("[^"]*"|\'[^\']*\'|[^\s"\'&,]+)', m[3])}
            if 'v' in c and m[1].lower() == 'delete':
                _agregar(salida, proyecto, archivo, n, op, m[2], c['v'], 'eliminar_valor')
            elif 'v' in c:
                _escribir(salida, proyecto, archivo, n, op, m[2], c['v'], c.get('t', 'REG_SZ'), c.get('d', ''))
    return salida


def _powershell(proyecto, patron, traducir=lambda x: x):
    def leer(clon):
        salida = []
        for archivo in _archivos(clon, patron):
            if archivo.endswith('.reg'):
                salida += leer_reg(proyecto, archivo, archivo.rsplit('/', 1)[-1][:-4], _texto(clon, archivo))
                continue
            t = _texto(clon, archivo)
            salida += _lineas_powershell(proyecto, archivo, archivo.rsplit('/', 1)[-1].rsplit('.', 1)[0],
                                         [(n, x, None) for n, x in enumerate(t.splitlines(), 1)], t, traducir)
        return salida
    return leer


def _imagen(linea):
    for montada, viva in (('zNTUSER', 'HKCU'), ('zDEFAULT', r'HKU\.DEFAULT'), ('zSOFTWARE', r'HKLM\SOFTWARE'), ('zSYSTEM', r'HKLM\SYSTEM')):
        linea = re.sub(r'HKLM\\' + montada, lambda _: viva, linea, flags=re.I)
    return linea


def sophia(clon):
    """Las funciones que Sophia.ps1 llama sin comentar, y de cada una solo la rama que pide."""
    base = 'src/Sophia_Script_for_Windows_11/'
    pide = dict(re.findall(r'(?m)^([A-Z]\w+) -(\w+)\s*$', _texto(clon, base + 'Sophia.ps1')))
    archivo, funcion, rama, lineas = base + 'Module/Sophia.psm1', None, None, []
    texto = _texto(clon, archivo)
    for n, linea in enumerate(texto.splitlines(), 1):
        if m := re.match(r'function (\w+)', linea):
            funcion, rama = m[1], None
        elif m := re.match(r'\t\t"(\w+)"\s*$', linea):
            rama = m[1]
        if funcion in pide and rama == pide[funcion]:
            lineas.append((n, linea, f'{funcion} -{rama}'))
    return _lineas_powershell('sophia', archivo, None, lineas, texto)


# --- C# ---------------------------------------------------------------------------------------------

# optimizer: los métodos que deshacen una opción o que son la otra alternativa que ofrece.
OPTIMIZER_DESHACE = re.compile(r'(?!Enable(PerformanceTweaks|GamingMode|LongPaths|UTCTime|DarkTheme|TaskbarColor)$)Enable\w+|'
                               r'Disable(PerformanceTweaks|GamingMode|LongPaths|UTCTime|TaskbarColor)|CompromisePrivacy|Show\w+|Restore\w+|'
                               r'AlignTaskbarToCenter|DefaultTaskbarSize|IncludeDrivers|InstallOneDrive|RemoveCastToDevice')


def _csharp(proyecto, patron, deshace, *otros):
    literal = r'@?"(?:[^"\\]|\\.)*"'

    def leer(clon):
        salida = []
        for archivo in _archivos(clon, patron):
            texto = _texto(clon, archivo)
            const = {k: v for k, v in re.findall(r'\bstring\s+(\w+)\s*=\s*(' + literal + ')', texto)}
            const.update({k: v for k, v in re.findall(r'\bint\s+(\w+)\s*=\s*(\d+)', texto)})
            metodo = None
            for n, linea in enumerate(texto.splitlines(), 1):
                if m := re.search(r'\b(?:void|bool)\s+(\w+)\(', linea):
                    metodo = m[1]
                if linea.lstrip().startswith('//') or metodo is None or deshace.fullmatch(metodo):
                    continue
                for m in re.finditer(r'\bRegistry\.SetValue\(\s*(' + literal + r'|\w+)\s*,\s*(' + literal + r'|\w+)\s*,\s*(' + literal + r'|[\w.]+)\s*(?:,\s*([\w.]+))?\s*\)', linea):
                    partes = [const.get(x, x) for x in (m[1], m[2], m[3])]
                    texto_ = [x.lstrip('@').strip('"') if '"' in x else x for x in partes]
                    if '"' not in partes[0] or '"' not in partes[1]:
                        SIN_LEER[proyecto] += 1
                        continue
                    tipo = m[4].rsplit('.', 1)[1] if m[4] else 'String' if '"' in partes[2] else 'DWord'
                    opcion = metodo if proyecto == 'optimizer' else archivo.rsplit('/', 1)[-1][:-3]
                    _escribir(salida, proyecto, archivo, n, opcion, texto_[0], texto_[1], tipo, texto_[2])
        for otro in otros:
            salida += otro(clon)
        return salida
    return leer


# --- listas propias ---------------------------------------------------------------------------------

def _campos(texto):
    return {k: a if a is not None and c == '' else c for k, _, a, c in
            ((m[1], m[2], m[3] if m[3] is not None else m[4], m[5] or '') for m in
             re.finditer(r"(\w+)\s*=\s*((?:'((?:[^']|'')*)')|(?:\"([^\"]*)\")|([^;}\s]+))", texto))}


def atlas(clon):
    """Scripts/Tweaks entero y, de Toggles, el estado cuyo lanzador dice `(default)`."""
    salida = []
    for archivo in _archivos(clon, r'package/Executables/AtlasModules/(Toggles|Scripts/Tweaks)/.*\.psd1'):
        lineas = _texto(clon, archivo).splitlines()
        toggle, aplica = '/Toggles/' in archivo, '/Toggles/' not in archivo
        for n, linea in enumerate(lineas, 1):
            if toggle and re.match(r'\s{12}Name\s*=', linea):
                aplica = any('(default)' in x for x in lineas[n - 1:n + 4])
            m = re.search(r"@\{\s*(Path\s*=\s*['\"]HK[^\n]*)", linea)
            if not m or not aplica or linea.lstrip().startswith('#'):
                continue
            c = _campos(re.sub(r'(VerifyWithToggle|When|If)\s*=\s*@\{[^}]*\}', '', m[1]))
            opcion = archivo.rsplit('/', 1)[-1][:-5]
            if re.search(r'(?i)delete|remove', c.get('Operation', '')):
                _agregar(salida, 'atlas', archivo, n, opcion, c['Path'], c.get('Name'), 'eliminar_valor' if 'Name' in c else 'eliminar_clave')
            elif 'Name' in c and 'Data' in c:
                _escribir(salida, 'atlas', archivo, n, opcion, c['Path'], c['Name'], c.get('Type', 'DWord'), c['Data'])
            else:
                SIN_LEER['atlas'] += 1
    return salida


def revi(clon):
    """YAML de playbook: acciones !registryValue de una línea, sin las comentadas."""
    salida = []
    for archivo in _archivos(clon, r'src/Configuration/Tasks/registry/.*\.yml'):
        for n, linea in enumerate(_texto(clon, archivo).splitlines(), 1):
            if m := re.match(r'\s*- !registryValue:\s*\{(.*)\}', linea):
                c = {k: a if a else b.strip() for k, a, b in re.findall(r"(\w+):\s*(?:'((?:[^']|'')*)'|([^,'}]+))?", m[1])}
                opcion = archivo.rsplit('/', 1)[-1][:-4]
                if c.get('operation') == 'delete':
                    _agregar(salida, 'revi-playbook', archivo, n, opcion, c['path'], c.get('value', ''), 'eliminar_valor')
                else:
                    _escribir(salida, 'revi-playbook', archivo, n, opcion, c['path'], c.get('value', ''), c.get('type', 'REG_SZ'), c.get('data', ''))
    return salida


def privacy_sexy(clon):
    """Llamadas a las funciones compartidas de registro con sus parámetros literales."""
    archivo = 'src/application/collections/windows.yaml'
    lineas = _texto(clon, archivo).splitlines()
    fijas = {'SetEdgePolicyViaRegistry': r'HKLM\SOFTWARE\Policies\Microsoft\Edge', 'SetEdgeUpdatePolicyViaRegistry': r'HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate'}
    salida = []
    for i, linea in enumerate(lineas):
        m = re.match(r'([ -]*)function: (SetRegistryValue|DeleteRegistryValue|SetEdgePolicyViaRegistry|SetEdgeUpdatePolicyViaRegistry)\s*$', linea)
        if not m:
            continue
        sangria, c, j = len(m[1]), {}, i + 1
        while j < len(lineas) and (not lineas[j].strip() or len(lineas[j]) - len(lineas[j].lstrip()) >= sangria and not lineas[j].lstrip().startswith('- ')):
            if p := re.match(r'\s*(\w+): *(\'[^\']*\'|"[^"]*"|.*?)(?: +#.*)?$', lineas[j]):
                c[p[1]] = _sin_comillas(p[2].strip())
            j += 1
        ruta, nombre = fijas.get(m[2]) or c.get('keyPath', ''), c.get('valueName', '')
        if m[2] == 'DeleteRegistryValue':
            _agregar(salida, 'privacy-sexy', archivo, i + 1, m[2], ruta, nombre, 'eliminar_valor', hasta=j)
        elif 'evaluateDataAsPowerShell' in c:
            SIN_LEER['privacy-sexy'] += 1
        else:
            _escribir(salida, 'privacy-sexy', archivo, i + 1, m[2], ruta, nombre, c.get('dataType', 'REG_DWORD'), c.get('data', c.get('dwordData', '$')), hasta=j)
    return salida


_DESHACE = re.compile(r'Undo\w*|Check\w*')
LECTORES = {
    'atlas': atlas,
    'debloat-windows-10': _powershell('debloat-windows-10', r'scripts/.*\.ps1|utils/.*\.reg'),
    'optimizer': _csharp('optimizer', r'Optimizer/OptimizeHelper\.cs', OPTIMIZER_DESHACE),
    'privacy-sexy': privacy_sexy,
    'revi-playbook': revi,
    'sophia': sophia,
    'thisiswin11': _csharp('thisiswin11', r'src/TIW11/Modules/OpenTweaks/.*\.cs', _DESHACE),
    'tiny11builder': _powershell('tiny11builder', r'tiny11maker\.ps1|tiny11Coremaker\.ps1', _imagen),
    'windows10debloater': _powershell('windows10debloater', r'Windows10Debloater\.ps1'),
    'xd-antispy': _csharp('xd-antispy', r'xd-AntiSpy/Settings/.*\.cs', _DESHACE),
}
