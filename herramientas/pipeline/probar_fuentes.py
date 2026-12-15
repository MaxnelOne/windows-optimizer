"""Pruebas del lock, de la descarga de fuentes y de los lectores del inventario (T-005). Sin red: usa repositorios git locales de mentira.

    python -I herramientas/pipeline/probar_fuentes.py

No lee ni toca C:\\optsrc; todo pasa en una carpeta temporal que se borra al final.
"""
import contextlib
import copy
import io
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico  # noqa: E402
from pipeline import fuentes as F  # noqa: E402
from pipeline import inventario as I  # noqa: E402

FECHA = '2026-01-02T03:04:05Z'
# Contenido con trampas: fin de línea mixto, atributos que convierten, filtro LFS, submódulo, binarios.
ARCHIVOS = {
    '.gitattributes': b'*.reg text eol=crlf\n*.txt ident\nlfs.txt filter=lfs\n*.u16 working-tree-encoding=UTF-16LE\n',
    '.gitmodules': b'[submodule "sub"]\n\tpath = sub\n\turl = https://example.invalid/x\n',
    'a.reg': b'uno\ndos\r\ntres\n',
    'ident.txt': b'$Id$\n',
    'lfs.txt': b'version https://git-lfs.github.com/spec/v1\noid sha256:00\nsize 1\n',
    'texto.u16': b'hola\n',
    'carpeta con espacio/ñandú.ps1': 'Write-Host "ñ"\n'.encode(),
    'herramienta.exe': b'MZ falso, en minuscula',
    'sub2/OTRA.EXE': b'MZ falso, en mayuscula',
    'sub2/hosts': b'127.0.0.1 example.invalid\n',
    'sub2/datos.json': b'{}',
}
BAJADOS = {r for r in ARCHIVOS if not r.lower().endswith(('.exe', '/hosts'))}


def git(carpeta, *args):
    entorno = {k: v for k, v in os.environ.items() if not k.upper().startswith('GIT_')}
    entorno.update(GIT_CONFIG_NOSYSTEM='1', GIT_CONFIG_GLOBAL=os.devnull, GIT_AUTHOR_DATE=FECHA, GIT_COMMITTER_DATE=FECHA)
    base = ['git', '-c', 'user.name=prueba', '-c', 'user.email=prueba@example.invalid', '-c', 'core.autocrlf=false',
            '-c', 'core.safecrlf=false']
    return subprocess.run(base + list(args), cwd=carpeta, env=entorno, check=True, capture_output=True).stdout.decode().strip()


def foto(carpeta):
    """Estado completo de una carpeta: rutas, tamaños, fechas y contenido."""
    salida = {}
    for base, _, nombres in os.walk(F.larga(carpeta)):
        salida[base] = None
        for n in nombres:
            r = os.path.join(base, n)
            e = os.stat(r)
            with open(r, 'rb') as f:
                salida[r] = (e.st_size, e.st_mtime_ns, f.read())
    return salida


class Lock(unittest.TestCase):
    """El lock real contra la auditoría."""

    def setUp(self):
        self.lock, self.texto = canonico.leer(F.LOCK)
        self.esperadas = F.auditadas()

    def con(self, campo, valor, i=0):
        malo = copy.deepcopy(self.lock)
        malo['fuentes'][i][campo] = valor
        return F.validar_lock(malo, self.esperadas)

    def test_lock_valido_con_14_fuentes(self):
        self.assertEqual(F.validar_lock(self.lock, self.esperadas), [])
        self.assertEqual(len(self.lock['fuentes']), 14)

    def test_mismos_datos_que_la_auditoria(self):
        auditoria = {p['id']: p for p in canonico.leer(F.LICENCIAS)[0]['proyectos']}
        for f in self.lock['fuentes']:
            p = auditoria[f['id']]
            self.assertTrue(p['activa'])
            self.assertEqual(p['permitido_tomar']['estado'], 'solo_hechos')
            self.assertEqual((f['url'], f['sha'], f['fecha_commit']), (p['url'], p['commit']['sha'], p['commit']['fecha']))

    def test_sin_fuentes_excluidas(self):
        self.assertNotIn('honectrl', self.texto)
        self.assertNotIn('honectrl', [e['id'] for e in self.esperadas])

    def test_forma_canonica(self):
        self.assertEqual(self.texto, canonico.archivo(self.lock))

    def test_huellas_distintas(self):
        self.assertEqual(len({f['huella'] for f in self.lock['fuentes']}), 14)

    def test_rechaza_lock_alterado(self):
        self.assertTrue(self.con('sha', '0' * 40))
        self.assertTrue(self.con('sha', self.lock['fuentes'][0]['sha'][:12]))
        self.assertTrue(self.con('url', 'https://github.com/otro/repo'))
        self.assertTrue(self.con('fecha_commit', FECHA))
        self.assertTrue(self.con('ruta_util', ['/otra']))
        self.assertTrue(self.con('huella', 'sha256:00'))
        self.assertTrue(self.con('archivos', True))
        self.assertTrue(self.con('id', 'honectrl'))

    def test_rechaza_fuente_de_menos(self):
        malo = copy.deepcopy(self.lock)
        malo['fuentes'].pop()
        self.assertTrue(F.validar_lock(malo, self.esperadas))

    def test_lock_invalido_no_descarga(self):
        with mock.patch.object(F, 'validar_lock', return_value=['x']), mock.patch.object(F, 'correr') as correr, \
                contextlib.redirect_stderr(io.TextIOWrapper(io.BytesIO())), \
                contextlib.redirect_stdout(io.TextIOWrapper(io.BytesIO())):
            self.assertEqual(F.main([]), 2)
        correr.assert_not_called()


class Descarga(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.mkdtemp(prefix='probar-fuentes-')
        cls.addClassCleanup(F.borrar, cls.temp)
        origen = os.path.join(cls.temp, 'origen')
        os.mkdir(origen)
        git(origen, 'init', '-q')
        for ruta, datos in ARCHIVOS.items():
            # Directo a la base de objetos, para que los atributos no cambien el contenido al agregarlo.
            blob = subprocess.run(['git', 'hash-object', '-w', '--stdin', '--no-filters'], cwd=origen, input=datos,
                                  check=True, capture_output=True).stdout.decode().strip()
            git(origen, 'update-index', '--add', '--cacheinfo', f'100644,{blob},{ruta}')
        git(origen, 'update-index', '--add', '--cacheinfo', f'160000,{"1" * 40},sub')
        git(origen, 'commit', '-q', '-m', 'uno')
        sha = git(origen, 'rev-parse', 'HEAD')
        git(origen, 'commit', '-q', '--allow-empty', '-m', 'dos')  # la rama avanza: hay que bajar el fijado
        git(origen, 'config', 'uploadpack.allowFilter', 'true')
        git(origen, 'config', 'uploadpack.allowAnySHA1InWant', 'true')
        cls.base = {'id': 'mentira', 'url': pathlib.Path(origen).as_uri(), 'sha': sha, 'fecha_commit': FECHA, 'ruta_util': ['/']}
        clon = os.path.join(cls.temp, 'medido')
        os.mkdir(clon)
        F.bajar(cls.base, F.OMITIDOS, clon)
        cls.fuente = {**cls.base, **F.medir(clon, cls.base)}

    def setUp(self):
        self.destino = tempfile.mkdtemp(dir=self.temp)
        self.clon = os.path.join(self.destino, 'mentira')

    def correr(self, fuente=None, **opciones):
        self.salida = io.StringIO()
        with contextlib.redirect_stdout(self.salida):
            return F.correr({'omitidos': F.OMITIDOS, 'fuentes': [fuente or self.fuente]}, self.destino, **opciones)

    def test_bytes_exactos_del_commit(self):
        self.assertEqual(self.correr(), 0)
        archivos, ilegibles = F.leer_contenido(self.clon)
        self.assertEqual(ilegibles, [])
        self.assertEqual(set(archivos), BAJADOS)
        for ruta in BAJADOS:
            with open(os.path.join(self.clon, ruta), 'rb') as f:
                self.assertEqual(f.read(), ARCHIVOS[ruta], ruta)
        self.assertEqual(git(self.clon, 'rev-parse', 'HEAD'), self.fuente['sha'])

    def test_omitidos_no_se_traen_ni_a_git(self):
        self.correr()
        faltan = git(self.clon, 'rev-list', '--objects', '--missing=print', 'HEAD').splitlines()
        commit = F.arbol(self.clon)
        self.assertEqual({f[1:] for f in faltan if f.startswith('?')}, 
                         {commit[r] for r in set(ARCHIVOS) - BAJADOS})
        self.assertEqual(self.fuente['archivos_omitidos'], 3)

    def test_submodulo_no_se_baja(self):
        self.correr()
        self.assertFalse(os.path.exists(os.path.join(self.clon, '.git', 'modules')))
        self.assertEqual(os.listdir(os.path.join(self.clon, 'sub')) if os.path.isdir(os.path.join(self.clon, 'sub')) else [], [])

    def test_ruta_util_limita_lo_que_baja(self):
        f = {**self.base, 'ruta_util': ['/sub2/**', '!/sub2/**/*.exe']}
        os.mkdir(self.clon)
        F.bajar(f, F.OMITIDOS, self.clon)
        self.assertEqual(set(F.leer_contenido(self.clon)[0]), {'sub2/datos.json'})

    def test_segunda_corrida_no_escribe_nada(self):
        self.correr()
        antes = foto(self.destino)
        self.assertEqual(self.correr(), 0)
        self.assertIn('sin cambios: 1', self.salida.getvalue())
        self.assertEqual(foto(self.destino), antes)

    def test_dos_clones_desde_cero_misma_huella(self):
        self.correr()
        self.destino = tempfile.mkdtemp(dir=self.temp)
        self.assertEqual(self.correr(), 0)
        self.assertEqual(F.huella(F.leer_contenido(os.path.join(self.destino, 'mentira'))[0]), self.fuente['huella'])

    def test_verificar_no_baja_ni_escribe(self):
        self.assertEqual(self.correr(solo_verificar=True), 1)
        self.assertEqual(os.listdir(self.destino), [])
        self.correr()
        antes = foto(self.destino)
        self.assertEqual(self.correr(solo_verificar=True), 0)
        self.assertEqual(foto(self.destino), antes)

    def alterado(self, texto):
        """Con el clon alterado: lo informa, sale 1 y no lo toca."""
        antes = foto(self.destino)
        for solo_verificar in (True, False):
            self.assertEqual(self.correr(solo_verificar=solo_verificar), 1)
            self.assertIn(texto, self.salida.getvalue())
        self.assertEqual(foto(self.destino), antes)

    def test_archivo_cambiado(self):
        self.correr()
        with open(os.path.join(self.clon, 'a.reg'), 'ab') as f:
            f.write(b'x')
        self.alterado('cambiado: a.reg')

    def test_archivo_de_mas(self):
        self.correr()
        with open(os.path.join(self.clon, 'nuevo.txt'), 'wb'):
            pass
        self.alterado('de más: nuevo.txt')

    def test_archivo_que_falta(self):
        self.correr()
        os.remove(os.path.join(self.clon, 'sub2', 'datos.json'))
        self.alterado('falta: sub2/datos.json')

    def test_otro_commit(self):
        self.correr()
        git(self.clon, 'commit', '-q', '--allow-empty', '-m', 'local')
        self.alterado('commit ')

    def test_otra_url(self):
        self.correr()
        git(self.clon, 'config', 'remote.origin.url', 'https://example.invalid/otro')
        self.alterado('url ')

    def test_carpeta_que_no_es_clon(self):
        os.mkdir(self.clon)
        with open(os.path.join(self.clon, 'mio.txt'), 'wb') as f:
            f.write(b'no borrar')
        self.alterado('no es un clon')

    def test_reemplazar_solo_si_se_pide(self):
        self.correr()
        with open(os.path.join(self.clon, 'a.reg'), 'ab') as f:
            f.write(b'x')
        self.assertEqual(self.correr(reemplazar=['mentira']), 0)
        self.assertEqual(self.correr(solo_verificar=True), 0)
        self.assertEqual(os.listdir(self.destino), ['mentira'])

    def test_reemplazar_conserva_lo_viejo_si_la_descarga_falla(self):
        self.correr()
        mala = {**self.fuente, 'sha': 'f' * 40}
        antes = foto(self.destino)
        self.assertEqual(self.correr(mala, reemplazar=['mentira']), 1)
        self.assertEqual(foto(self.destino), antes)

    def test_reemplazar_no_borra_lo_que_no_es_un_clon_de_la_fuente(self):
        os.mkdir(self.clon)
        with open(os.path.join(self.clon, 'mio.txt'), 'wb') as f:
            f.write(b'no borrar')
        antes = foto(self.destino)
        self.assertEqual(self.correr(reemplazar=['mentira']), 1)
        self.assertEqual(foto(self.destino), antes)
        git(self.clon, 'init', '-q')  # un repo, pero de otra cosa
        git(self.clon, 'config', 'remote.origin.url', 'https://github.com/otra/cosa')
        self.assertEqual(self.correr(reemplazar=['mentira']), 1)
        self.assertTrue(os.path.exists(os.path.join(self.clon, 'mio.txt')))

    def test_reemplazar_interrumpido_devuelve_lo_viejo(self):
        self.correr()
        with open(os.path.join(self.clon, 'a.reg'), 'ab') as f:
            f.write(b'x')
        antes, renombrar = foto(self.destino), os.rename

        def ctrl_c(de, a):
            if os.path.basename(de) == 'nuevo':
                raise KeyboardInterrupt
            return renombrar(de, a)
        with mock.patch('os.rename', ctrl_c), self.assertRaises(KeyboardInterrupt):
            self.correr(reemplazar=['mentira'])
        self.assertEqual(foto(self.destino), antes)

    def test_falla_no_deja_restos(self):
        for mala in ({**self.fuente, 'sha': 'f' * 40}, {**self.fuente, 'huella': 'sha256:' + '0' * 64}):
            self.assertEqual(self.correr(mala), 1)
            self.assertEqual(os.listdir(self.destino), [])

    def test_no_corre_ganchos_ni_filtros_del_equipo(self):
        marca = pathlib.Path(self.destino, 'ejecutado').as_posix()
        ganchos = os.path.join(self.destino, 'ganchos')
        os.mkdir(ganchos)
        for nombre in ('post-checkout', 'reference-transaction', 'post-index-change'):
            with open(os.path.join(ganchos, nombre), 'w', newline='\n') as f:
                f.write(f'#!/bin/sh\necho x >> "{marca}"\n')
        config = os.path.join(self.destino, 'config')
        with open(config, 'w', newline='\n') as f:
            f.write(f'[core]\n\thooksPath = {pathlib.Path(ganchos).as_posix()}\n\tautocrlf = true\n'
                    f'[filter "lfs"]\n\tsmudge = echo x >> \\"{marca}\\"\n\trequired = true\n')
        # Control: con esa misma configuración, git sí corre el gancho.
        control = os.path.join(self.destino, 'control')
        subprocess.run(['git', 'clone', '-q', self.fuente['url'], control], check=True, capture_output=True,
                       env={**os.environ, 'GIT_CONFIG_GLOBAL': config, 'GIT_LFS_SKIP_SMUDGE': '1'})
        self.assertTrue(os.path.exists(marca), 'el control no ejecutó el gancho: la prueba no prueba nada')
        os.remove(marca)
        with mock.patch.dict(os.environ, {'GIT_CONFIG_GLOBAL': config}):
            self.assertEqual(self.correr(), 0)
        self.assertFalse(os.path.exists(marca))

    def test_no_clona_dentro_de_un_repositorio(self):
        lock = {'omitidos': [], 'fuentes': [self.fuente]}
        for destino in (F.RAIZ, os.path.join(F.RAIZ, 'fuentes', 'no-existe')):
            with self.assertRaises(F.ErrorPedido):
                F.correr(lock, destino)
        self.assertFalse(os.path.exists(os.path.join(F.RAIZ, 'fuentes', 'no-existe')))

    def test_fuente_desconocida(self):
        with self.assertRaises(F.ErrorPedido):
            self.correr(ids=['honectrl'])

    def test_enlace_no_se_sigue(self):
        real = tempfile.mkdtemp(dir=self.temp)
        with open(os.path.join(real, 'mio.txt'), 'wb') as f:
            f.write(b'no borrar')
        if os.name == 'nt':
            import _winapi
            _winapi.CreateJunction(real, self.clon)
        else:
            os.symlink(real, self.clon)
        self.assertEqual(self.correr(reemplazar=['mentira']), 1)
        self.assertIn('es un enlace', self.salida.getvalue())
        self.assertEqual(os.listdir(real), ['mio.txt'])

    def test_archivo_ilegible_se_informa(self):
        self.correr()
        abrir = open

        def bloqueado(ruta, *a, **k):
            if str(ruta).endswith('datos.json'):
                raise OSError(22, 'el archivo contiene un virus')
            return abrir(ruta, *a, **k)
        with mock.patch('builtins.open', bloqueado):
            self.assertEqual(self.correr(solo_verificar=True), 1)
        self.assertIn('ilegible: sub2/datos.json', self.salida.getvalue())


class Inventario(unittest.TestCase):
    """Cada lector, con un texto inventado que trae un valor literal y, si el formato lo permite, uno variable."""

    ESPERADO = I.Op('HKCU', 'software\\prueba', 'valor')

    def test_lectores(self):
        casos = [
            (I.lector_reg, '[HKEY_CURRENT_USER\\Software\\Prueba]\n"Valor"=dword:00000001\n', 0),
            (I.lector_winutil, '{"x": {"registry": [{"Path": "HKCU:\\\\Software\\\\Prueba", "Name": "Valor"}]}, "y": {}}', 0),
            (I.lector_bloatynosy, '[Uno]\nPath=HKCU\\Software\\Prueba\nValueName=Valor ; nota\n', 0),
            (I.lector_ame, "  - !registryValue: {path: 'HKCU\\Software\\Prueba', value: 'Valor', type: REG_DWORD, data: '1'}\n", 0),
            (I.lector_atlas, "@{ Path = 'HKCU:\\Software\\Prueba'; Name = 'Valor'; Type = 'DWord'; Data = 1 }", 0),
            (I.lector_privacy_sexy, '  -\n    function: SetRegistryValue\n    parameters:\n        keyPath: HKCU\\Software\\Prueba\n        valueName: Valor # x\n', 0),
            (I.lector_powershell, '$k = "HKCU:\\Software\\Prueba"\nSet-ItemProperty $k Valor -Value 0\n# Set-ItemProperty HKCU:\\a b 1\n'
                                  'Set-ItemProperty -Path $otra -Name x -Value 1\nSet-ItemProperty -Path HKCU:\\a\\$b -Name x -Value 1\n', 2),
            (I.lector_csharp, 'const string k = @"HKEY_CURRENT_USER\\Software\\Prueba";\nRegistry.SetValue(k, "Valor", 1);\nc.SetValue("x", 1);', 1),
            (I.lector_bleachbit, '<action command="winreg" path="HKCU\\Software\\Prueba" name="Valor"/>', 0),
            (I.lector_tiny, "Set-RegistryValue 'HKLM\\zNTUSER\\Software\\Prueba' 'Valor' 'REG_DWORD' '0'", 0),
        ]
        for lector, texto, sin_resolver in casos:
            with self.subTest(lector.__name__):
                leidas = lector(texto)
                self.assertEqual([o for o in leidas if o], [self.ESPERADO])
                self.assertEqual(leidas.count(None), sin_resolver)

    def test_hay_lector_para_cada_fuente(self):
        self.assertEqual(sorted(I.LECTORES), [f['id'] for f in canonico.leer(F.LOCK)[0]['fuentes']])


if __name__ == '__main__':
    r = unittest.main(exit=False, verbosity=1).result
    malas = len(r.failures) + len(r.errors)
    print(f'{r.testsRun - malas}/{r.testsRun} pruebas pasan')
    print('RESULTADO: ' + ('FALLA' if malas else 'OK'))
    sys.exit(1 if malas else 0)
