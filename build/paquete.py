# SPDX-License-Identifier: GPL-3.0-or-later
"""Arma el paquete portable en build/salida/: una carpeta y un .zip con lo mismo.

    python -I build/paquete.py [commit]

Sale de los archivos guardados en ese commit (HEAD si no se dice), no de los que están en el disco. El mismo commit da
el mismo .zip byte a byte en cualquier equipo: nombres en orden, la fecha del commit y sin comprimir, porque lo
comprimido cambia con la versión de zlib.
"""
import hashlib
import io
import re
import shutil
import subprocess
import sys
import time
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PROGRAMA = 'src/powershell/'
NO_VAN = {PROGRAMA + 'README.md', PROGRAMA + 'PENDIENTES-CONTRATO.md', 'catalogo/CLAUDE.md'}


def git(*args):
    return subprocess.run(['git', '-C', str(RAIZ), *args], check=True, stdout=subprocess.PIPE).stdout


def con_crlf(datos):
    return datos.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')


def main():
    commit = git('rev-parse', '--verify', (sys.argv[1] if len(sys.argv) > 1 else 'HEAD') + '^{commit}').decode().strip()
    leer = lambda ruta: git('show', f'{commit}:{ruta}')
    version = re.search(rb"version = '([0-9.]+)'", leer(PROGRAMA + 'motor/sistema.ps1')).group(1).decode()
    fecha = time.gmtime(int(git('show', '-s', '--format=%ct', commit)))[:6]

    archivos = {}
    for ruta in git('ls-tree', '-r', '-z', '--name-only', commit, PROGRAMA, 'catalogo/').decode().split('\0'):
        if ruta and ruta not in NO_VAN:
            # El .cmd con CRLF; el resto, tal como está guardado
            datos = leer(ruta)
            archivos[ruta.removeprefix(PROGRAMA)] = con_crlf(datos) if ruta.endswith('.cmd') else datos
    archivos['LICENCIA.txt'] = con_crlf(leer('build/LICENCIA.txt'))
    leeme = leer('build/LEEME.txt').decode().replace('{version}', version)
    archivos['LEEME.txt'] = b'\xef\xbb\xbf' + con_crlf(leeme.encode())

    nombre = f'Optimizer-Rebuild-{version}'
    salida = RAIZ / 'build' / 'salida'
    carpeta = salida / nombre
    if carpeta.exists():
        shutil.rmtree(carpeta)
    memoria = io.BytesIO()
    with zipfile.ZipFile(memoria, 'w', zipfile.ZIP_STORED) as z:
        for ruta in sorted(archivos):
            info = zipfile.ZipInfo(f'{nombre}/{ruta}', fecha)
            info.create_system = 0
            info.external_attr = 0x20
            z.writestr(info, archivos[ruta])
            destino = carpeta / ruta
            destino.parent.mkdir(parents=True, exist_ok=True)
            destino.write_bytes(archivos[ruta])
    (salida / f'{nombre}.zip').write_bytes(memoria.getvalue())
    print(f'commit   {commit}')
    print(f'archivos {len(archivos)}')
    print(f'zip      build/salida/{nombre}.zip, {len(memoria.getvalue())} bytes')
    print(f'sha256   {hashlib.sha256(memoria.getvalue()).hexdigest()}')


if __name__ == '__main__':
    main()