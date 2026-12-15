"""Descarga las fuentes en el commit exacto de fuentes/fuentes.lock.json y comprueba su contenido (T-005).

    python -I herramientas/pipeline/fuentes.py                        (descarga en C:\\optsrc lo que falte)
    python -I herramientas/pipeline/fuentes.py --verificar            (solo comprueba: sin red y sin escribir)
    python -I herramientas/pipeline/fuentes.py --reemplazar atlas     (vuelve a bajar un clon que no coincide)
    python -I herramientas/pipeline/fuentes.py --destino D:\\x --fuente atlas sophia
    python -I herramientas/pipeline/fuentes.py --fijar                (regenera el lock desde la auditoría)

Sale 0 si todo coincide, 1 si alguna fuente falta, difiere o falla, 2 si el pedido o el lock no son válidos.

Las fuentes son contenido no confiable. Este programa solo lee bytes: nunca ejecuta, importa ni interpreta
nada de ellas. Git corre aislado de la configuración del equipo, sin ganchos, filtros, LFS, submódulos ni
credenciales, y los archivos quedan con los bytes exactos del commit (sin conversión de fin de línea).

Huella: SHA-256 de una lista de texto UTF-8 con una línea por archivo, "<sha256 del archivo>  <ruta>\\n",
con rutas relativas separadas por "/" y ordenadas por sus bytes. No incluye .git.
"""
import argparse
import datetime
import hashlib
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from contrato import canonico  # noqa: E402
else:
    from contrato import canonico

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOCK = os.path.join(RAIZ, 'fuentes', 'fuentes.lock.json')
LICENCIAS = os.path.join(RAIZ, 'docs', 'licencias', 'fuentes.json')
PROYECTOS = os.path.join(RAIZ, 'catalogo', 'datos', 'proyectos.json')
DESTINO = 'C:\\optsrc'
FORMATO = 'fuentes-lock/1'

# Lo que no se descarga (tampoco queda en .git): binarios que ningún extractor lee, y los archivos `hosts`, que
# docs/licencias/fuentes.json prohíbe usar y que Defender marca como secuestro de hosts (revi-playbook).
OMITIDOS = ['hosts'] + ['*.' + e for e in (
    '7z ani appimage appx appxbundle avi bin bmp cab cat cur dll dylib eot exe gif gz icns ico iso jpeg jpg lib '
    'lnk mov mp3 mp4 msi msix msixbundle msu nupkg obj ogg otf pdb pdf png psd pyd rar snk so sys tar tif tiff '
    'ttf wav webm webp wim woff woff2 xz zip').split()]

# Anula los atributos que cambiarían los bytes al escribir el archivo, digan lo que digan los de la fuente.
ATRIBUTOS = '* -text -eol -ident -filter -working-tree-encoding\n'


class ErrorPedido(Exception):
    """El pedido o el lock no son válidos: no se hizo nada."""


class ErrorGit(Exception):
    """Git falló."""


def larga(ruta):
    """Ruta absoluta que Windows acepta aunque pase de 260 caracteres."""
    ruta = os.path.abspath(ruta)
    return '\\\\?\\' + ruta if os.name == 'nt' and not ruta.startswith('\\\\') else ruta


# --- git -----------------------------------------------------------------------------------------

def git(carpeta, *args, red=False):
    """Corre git en carpeta, aislado de la configuración del equipo. Devuelve los bytes de la salida."""
    entorno = {k: v for k, v in os.environ.items() if not k.upper().startswith('GIT_')}
    entorno.update(GIT_CONFIG_NOSYSTEM='1', GIT_CONFIG_GLOBAL=os.devnull, GIT_ATTR_NOSYSTEM='1',
                   GIT_TERMINAL_PROMPT='0', GIT_ASKPASS='', SSH_ASKPASS='', GCM_INTERACTIVE='never',
                   GIT_LFS_SKIP_SMUDGE='1', LC_ALL='C')
    if not red:
        entorno['GIT_NO_LAZY_FETCH'] = '1'
        entorno['GIT_ALLOW_PROTOCOL'] = ''
    opciones = ['core.hooksPath=' + os.devnull, 'core.longpaths=true', 'core.autocrlf=false', 'core.symlinks=false',
                'core.fsmonitor=false', 'core.attributesFile=' + os.devnull, 'core.protectNTFS=true',
                'credential.helper=', 'submodule.recurse=false', 'fetch.recurseSubmodules=false',
                'transfer.fsckObjects=true', 'protocol.ext.allow=never', 'gc.auto=0', 'maintenance.auto=false',
                'advice.detachedHead=false']
    if os.name == 'nt':
        opciones.append('http.sslBackend=schannel')
    orden = ['git'] + [x for o in opciones for x in ('-c', o)] + list(args)
    r = subprocess.run(orden, cwd=carpeta, env=entorno, stdin=subprocess.DEVNULL, capture_output=True)
    if r.returncode:
        detalle = r.stderr.decode('utf-8', 'replace').strip().splitlines()[-4:]
        raise ErrorGit(f'git {args[0]} salió con {r.returncode}: ' + ' | '.join(detalle))
    return r.stdout


def arbol(clon):
    """{ruta: sha1 del blob} de todos los archivos del commit, se hayan descargado o no."""
    salida = {}
    for fila in git(clon, 'ls-tree', '-r', '-z', 'HEAD').split(b'\0'):
        if fila:
            datos, ruta = fila.split(b'\t', 1)
            modo, _, sha = datos.split()
            if modo != b'160000':  # submódulo: no se baja
                salida[ruta.decode('utf-8', 'surrogateescape')] = sha.decode()
    return salida


# --- contenido -----------------------------------------------------------------------------------

def leer_contenido(clon):
    """Lee todos los archivos del clon menos .git. Devuelve ({ruta: (sha256, sha1 de blob, bytes)}, [ilegibles])."""
    base = larga(clon)
    archivos, ilegibles = {}, []

    def falla(e):
        ilegibles.append(f'{os.path.relpath(e.filename, base)}: {e.strerror}')

    for carpeta, subcarpetas, nombres in os.walk(base, onerror=falla):
        if carpeta == base and '.git' in subcarpetas:
            subcarpetas.remove('.git')
        for nombre in nombres:
            ruta = os.path.join(carpeta, nombre)
            rel = os.path.relpath(ruta, base).replace(os.sep, '/')
            try:
                with open(ruta, 'rb') as f:
                    datos = f.read()
            except OSError as e:  # por ejemplo, el antivirus (WinError 225)
                ilegibles.append(f'{rel}: {e.strerror}')
                continue
            blob = hashlib.sha1(b'blob %d\0' % len(datos) + datos, usedforsecurity=False).hexdigest()
            archivos[rel] = (hashlib.sha256(datos).hexdigest(), blob, len(datos))
    return archivos, ilegibles


def huella(archivos):
    filas = sorted((r.encode('utf-8', 'surrogateescape'), v[0].encode()) for r, v in archivos.items())
    return 'sha256:' + hashlib.sha256(b''.join(s + b'  ' + r + b'\n' for r, s in filas)).hexdigest()


def patrones(fuente, omitidos):
    """Patrones de sparse-checkout: lo útil de la fuente menos lo omitido, en mayúscula o minúscula."""
    sin_caso = [''.join(f'[{c}{c.upper()}]' if c.isalpha() else c for c in e) for e in omitidos]
    return ['/*' if p == '/' else p for p in fuente['ruta_util']] + [f'!{e}' for e in sin_caso]


def es_enlace(ruta):
    return os.path.islink(ruta) or os.path.isjunction(ruta)


def revisar(clon, fuente):
    """Compara un clon con el lock sin escribir nada. Devuelve la lista de diferencias (vacía: coincide)."""
    if es_enlace(clon):
        return ['es un enlace, no una carpeta']
    if not os.path.isdir(os.path.join(clon, '.git')):
        return ['no es un clon de git']
    try:
        sha = git(clon, 'rev-parse', '--verify', 'HEAD').decode().strip()
        url = git(clon, 'config', '--local', '--get', 'remote.origin.url').decode().strip()
    except ErrorGit as e:
        return [str(e)]
    dif = []
    if sha != fuente['sha']:
        dif.append(f'commit {sha}, se esperaba {fuente["sha"]}')
    if url != fuente['url']:
        dif.append(f'url {url}, se esperaba {fuente["url"]}')
    archivos, ilegibles = leer_contenido(clon)
    dif += [f'ilegible: {x}' for x in ilegibles]
    actual = huella(archivos)
    if actual != fuente['huella']:
        dif.append(f'huella {actual}, se esperaba {fuente["huella"]} ({len(archivos)} archivos de {fuente["archivos"]})')
        if sha == fuente['sha']:
            dif += diferencias_con_commit(clon, archivos)
    return dif


def diferencias_con_commit(clon, archivos):
    """Nombra los archivos que no son los del commit."""
    try:
        commit = arbol(clon)
        bajados = {f[2:].decode('utf-8', 'surrogateescape') for f in git(clon, 'ls-files', '-t', '-z').split(b'\0')
                   if f and not f.startswith(b'S ')}
    except ErrorGit as e:
        return [str(e)]
    dif = [f'de más: {r}' for r in sorted(set(archivos) - set(commit))]
    dif += [f'cambiado: {r}' for r in sorted(set(archivos) & set(commit)) if archivos[r][1] != commit[r]]
    dif += [f'falta: {r}' for r in sorted((bajados & set(commit)) - set(archivos))]
    return dif


# --- descarga ------------------------------------------------------------------------------------

def borrar(ruta):
    """Borra una carpeta creada por este programa; git deja archivos de solo lectura."""
    def reintentar(funcion, r, _):
        os.chmod(r, stat.S_IWRITE)
        funcion(r)
    if os.path.lexists(ruta):
        shutil.rmtree(larga(ruta), onexc=reintentar)


def bajar(fuente, omitidos, clon):
    """Deja en la carpeta vacía `clon` el commit de la fuente, sin los archivos que no se usan."""
    git(clon, 'init', '--quiet', '--template=', '--initial-branch=fuente')
    info = os.path.join(clon, '.git', 'info')
    os.makedirs(info, exist_ok=True)
    for nombre, texto in (('attributes', ATRIBUTOS), ('sparse-checkout', '\n'.join(patrones(fuente, omitidos)) + '\n')):
        with open(os.path.join(info, nombre), 'w', encoding='utf-8', newline='\n') as f:
            f.write(texto)
    for clave, valor in (('core.sparseCheckout', 'true'), ('core.sparseCheckoutCone', 'false'),
                         ('core.autocrlf', 'false'), ('core.longpaths', 'true'), ('remote.origin.url', fuente['url'])):
        git(clon, 'config', '--local', clave, valor)
    git(clon, 'fetch', '--quiet', '--depth=1', '--no-tags', '--no-recurse-submodules', '--filter=blob:none',
        'origin', fuente['sha'], red=True)
    git(clon, 'checkout', '--quiet', '--detach', fuente['sha'], red=True)


def es_clon_de(ruta, fuente):
    """True si es una carpeta con su propio .git y la url de la fuente: lo único que --reemplazar puede borrar."""
    if es_enlace(ruta) or not os.path.isdir(os.path.join(ruta, '.git')):
        return False
    try:
        return git(ruta, 'config', '--local', '--get', 'remote.origin.url').decode().strip() == fuente['url']
    except ErrorGit:
        return False


def descargar(fuente, omitidos, destino, reemplazar=False):
    """Deja la fuente en destino/<id>. Devuelve (estado, detalles); estado: 'sin cambios', 'descargada',
    'reemplazada', 'distinta' o 'error'. Lo que había no se toca salvo con reemplazar=True, solo si es un clon
    de esa misma fuente, y recién cuando lo nuevo está bajado y comprobado."""
    final = os.path.join(destino, fuente['id'])
    existe = os.path.lexists(final)
    dif = []
    if existe:
        dif = revisar(final, fuente)
        if not dif:
            return 'sin cambios', []
        if not reemplazar:
            return 'distinta', dif
        if not es_clon_de(final, fuente):
            return 'distinta', dif + ['no es un clon de esta fuente: no se reemplaza; si no hace falta, borrarlo a mano']
    os.makedirs(destino, exist_ok=True)
    trabajo = tempfile.mkdtemp(prefix='.descarga-', dir=destino)
    nuevo, viejo = os.path.join(trabajo, 'nuevo'), os.path.join(trabajo, 'viejo')
    try:
        os.mkdir(nuevo)
        bajar(fuente, omitidos, nuevo)
        fallas = revisar(nuevo, fuente)
        if fallas:
            return 'error', ['lo descargado no coincide con el lock y se descartó'] + fallas
        if existe:
            os.rename(final, viejo)
        os.rename(nuevo, final)
        return ('reemplazada' if existe else 'descargada'), dif
    except (ErrorGit, OSError) as e:
        return 'error', [str(e)]
    finally:
        # También con Ctrl+C: si lo nuevo no llegó a su lugar, vuelve lo viejo. Si eso falla, la excepción sale y
        # la carpeta de trabajo queda: nunca se borra la única copia.
        if os.path.lexists(viejo) and not os.path.lexists(final):
            os.rename(viejo, final)
        borrar(trabajo)


# --- lock ----------------------------------------------------------------------------------------

def auditadas():
    """Lo que el lock tiene que decir de cada fuente según la auditoría y catalogo/datos/proyectos.json."""
    rutas = {p['id']: p for p in canonico.leer(PROYECTOS)[0]['proyectos']}
    salida = []
    for p in canonico.leer(LICENCIAS)[0]['proyectos']:
        if p['activa'] and p['permitido_tomar']['estado'] == 'solo_hechos':
            salida.append({'id': p['id'], 'url': p['url'], 'sha': p['commit']['sha'], 'fecha_commit': p['commit']['fecha'],
                           'ruta_util': rutas[p['id']]['ruta_util']})
            if rutas[p['id']]['repositorio'] != p['url']:
                raise ErrorPedido(f'{p["id"]}: la url difiere entre la auditoría y proyectos.json')
    return sorted(salida, key=lambda f: f['id'])


def validar_lock(lock, esperadas):
    """Errores del lock: tiene que repetir la auditoría exacta y traer una huella por fuente."""
    errores = []
    if lock.get('formato') != FORMATO:
        errores.append(f'formato: se esperaba {FORMATO}')
    if lock.get('omitidos') != OMITIDOS:
        errores.append('omitidos: difiere de las del programa; correr --fijar')
    fuentes = lock.get('fuentes', [])
    ids = [f.get('id') for f in fuentes]
    if ids != [e['id'] for e in esperadas]:
        errores.append(f'fuentes: son {ids} y la auditoría admite {[e["id"] for e in esperadas]}')
    por_id = {e['id']: e for e in esperadas}
    for f in fuentes:
        for campo, valor in por_id.get(f.get('id'), {}).items():
            if f.get(campo) != valor:
                errores.append(f'{f.get("id")}.{campo}: {f.get(campo)!r} difiere de la auditoría ({valor!r})')
        if not re.fullmatch(r'[0-9a-f]{40}', str(f.get('sha'))):
            errores.append(f'{f.get("id")}.sha: no es un SHA completo')
        if not re.fullmatch(r'https://github\.com/[\w.-]+/[\w.-]+', str(f.get('url')), re.ASCII):
            errores.append(f'{f.get("id")}.url: no es un repositorio https de GitHub')
        if not re.fullmatch(r'sha256:[0-9a-f]{64}', str(f.get('huella'))):
            errores.append(f'{f.get("id")}.huella: formato inválido')
        for campo in ('archivos', 'bytes', 'archivos_omitidos'):
            if type(f.get(campo)) is not int or f[campo] < 0:
                errores.append(f'{f.get("id")}.{campo}: tiene que ser un entero')
    return errores


def medir(clon, fuente):
    """Campos del lock que salen del contenido. Falla si algún archivo no es, byte a byte, el del commit."""
    archivos, ilegibles = leer_contenido(clon)
    sha = git(clon, 'rev-parse', '--verify', 'HEAD').decode().strip()
    segundos = int(git(clon, 'show', '-s', '--format=%ct', 'HEAD'))
    fecha = datetime.datetime.fromtimestamp(segundos, datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    dif = ilegibles + diferencias_con_commit(clon, archivos)
    if sha != fuente['sha']:
        dif.append(f'commit {sha}')
    if fecha != fuente['fecha_commit']:
        dif.append(f'fecha del commit {fecha}, la auditoría dice {fuente["fecha_commit"]}')
    if dif:
        raise ErrorGit('; '.join(dif))
    return {'archivos': len(archivos), 'bytes': sum(v[2] for v in archivos.values()),
            'archivos_omitidos': len(arbol(clon)) - len(archivos), 'huella': huella(archivos)}


def fijar(esperadas):
    """Construye el lock bajando cada fuente en una carpeta temporal."""
    fuentes = []
    trabajo = tempfile.mkdtemp(prefix='fijar-')
    try:
        for e in esperadas:
            clon = os.path.join(trabajo, e['id'])
            os.mkdir(clon)
            bajar(e, OMITIDOS, clon)
            fuentes.append({**e, **medir(clon, e)})
            print(f'medida: {e["id"]}', flush=True)
            borrar(clon)
    finally:
        borrar(trabajo)
    return {'formato': FORMATO, 'omitidos': OMITIDOS, 'fuentes': fuentes}


# --- línea de comandos ---------------------------------------------------------------------------

def comprobar_destino(destino):
    """Los clones nunca van dentro de un repositorio (CLAUDE.md)."""
    destino = carpeta = os.path.realpath(destino)
    while True:
        if os.path.lexists(os.path.join(carpeta, '.git')):
            raise ErrorPedido(f'el destino {destino} está dentro del repositorio {carpeta}')
        if os.path.dirname(carpeta) == carpeta:
            return destino
        carpeta = os.path.dirname(carpeta)


def correr(lock, destino, ids=None, solo_verificar=False, reemplazar=()):
    """Procesa las fuentes pedidas e informa una línea por cada una. Devuelve el código de salida."""
    conocidas = [f['id'] for f in lock['fuentes']]
    for i in list(ids or []) + list(reemplazar):
        if i not in conocidas:
            raise ErrorPedido(f'fuente desconocida: {i}')
    destino = comprobar_destino(destino)
    elegidas = [f for f in lock['fuentes'] if not ids or f['id'] in ids]
    cuenta = {}
    for f in elegidas:
        if not solo_verificar:
            estado, detalles = descargar(f, lock['omitidos'], destino, f['id'] in reemplazar)
        elif not os.path.lexists(os.path.join(destino, f['id'])):
            estado, detalles = 'falta', []
        else:
            detalles = revisar(os.path.join(destino, f['id']), f)
            estado = 'distinta' if detalles else 'coincide'
        cuenta[estado] = cuenta.get(estado, 0) + 1
        print(f'{estado:<12} {f["id"]:<20} {f["sha"][:12]} {f["huella"][7:19]}', flush=True)
        for d in detalles[:20]:
            print(f'             - {d}')
        if len(detalles) > 20:
            print(f'             - y {len(detalles) - 20} diferencias más')
    mal = sum(cuenta.get(e, 0) for e in ('distinta', 'error', 'falta'))
    print(f'\n{len(elegidas) - mal}/{len(elegidas)} coinciden con el lock en {destino} '
          f'({", ".join(f"{k}: {v}" for k, v in sorted(cuenta.items()))})')
    if cuenta.get('distinta') and not solo_verificar:
        print('Lo que difiere no se tocó. Para volver a bajarlo: --reemplazar <id>')
    print('RESULTADO: ' + ('FALLA' if mal else 'OK'))
    return 1 if mal else 0


def main(argv):
    for s in (sys.stdout, sys.stderr):
        s.reconfigure(encoding='utf-8', errors='backslashreplace')
    p = argparse.ArgumentParser(description='Descarga y comprueba las fuentes fijadas en fuentes/fuentes.lock.json.')
    p.add_argument('--destino', default=DESTINO, help=f'carpeta de los clones (por defecto {DESTINO})')
    p.add_argument('--fuente', nargs='+', metavar='ID', help='solo estas fuentes')
    modo = p.add_mutually_exclusive_group()
    modo.add_argument('--verificar', action='store_true', help='solo comprobar: sin red y sin escribir')
    modo.add_argument('--reemplazar', nargs='+', metavar='ID', default=[],
                      help='volver a bajar estas fuentes si no coinciden; borra lo que había')
    modo.add_argument('--fijar', action='store_true', help='regenerar el lock desde la auditoría (usa la red)')
    a = p.parse_args(argv)
    try:
        esperadas = auditadas()
        if a.fijar:
            canonico.escribir(LOCK, fijar(esperadas))
            print('escrito: fuentes/fuentes.lock.json')
            return 0
        lock = canonico.leer(LOCK)[0]
        errores = validar_lock(lock, esperadas)
        if errores:
            raise ErrorPedido('lock inválido:\n  ' + '\n  '.join(errores))
        return correr(lock, a.destino, a.fuente, a.verificar, a.reemplazar)
    except (ErrorPedido, ErrorGit) as e:
        print(f'ERROR: {e}', file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
