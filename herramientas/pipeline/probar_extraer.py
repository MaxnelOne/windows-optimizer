"""Pruebas del extractor de registro (T-006) y de los inventarios de servicios (T-016) y aplicaciones (T-017), sin red ni clones.

    python -I herramientas/pipeline/probar_extraer.py
"""
import copy
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico  # noqa: E402
from pipeline import aplicaciones as A, extraer as X, lectores as L, lectores_texto as T, servicios as S  # noqa: E402

RUTA = 'Software\\Prueba'


def escribir(clon, archivo, datos):
    ruta = os.path.join(clon, *archivo.split('/'))
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, 'wb') as f:
        f.write(datos)


def crudo(proyecto, dato='1', tipo='DWord', archivo='a.json', clave='HKCU:\\' + RUTA, nombre='Valor', accion='establecer_valor'):
    return {'proyecto': proyecto, 'archivo': archivo, 'linea': {'desde': 3, 'hasta': 4}, 'opcion': 'Opcion', 'clave': clave,
            'nombre': nombre, 'tipo': tipo, 'dato': dato, 'accion': accion}


def decision(valor=1, **cambios):
    return {'colmena': 'HKCU', 'ruta': RUTA, 'nombre': 'Valor', 'accion': 'establecer_valor', 'tipo_dato': 'REG_DWORD', 'valor': valor,
            'requiere': 'nada', 'riesgo': 'bajo', 'microsoft': [], 'textos': {'titulo': 'T', 'descripcion': 'D'}, **cambios}


def decisiones(*incluir, excluir=()):
    return {'fuentes': ['a', 'b'], 'grupos_cerrados': ['Sin clasificar'], 'incluir': list(incluir),
            'excluir': [{'motivo': 'repetido', 'nota': 'n', 'valores': [d]} for d in excluir]}


LOCK = {i: {'sha': i * 40} for i in 'ab'}
AUDITORIA = {i: {'id': i, 'licencia': {'spdx': 'MIT'}, 'excepciones': []} for i in 'ab'}


def pares(*crudos):
    return [(c, X.normalizar(c)) for c in crudos]


class Normalizar(unittest.TestCase):
    def test_tres_formatos_dan_el_mismo_nucleo(self):
        casos = [crudo('a', '10'), crudo('a', '0x0A'), crudo('a', '0000000a', 'dword', 'x.reg', 'HKEY_CURRENT_USER\\' + RUTA),
                 crudo('a', '10', 'DWORD', 'x.ini', 'HKEY_CURRENT_USER\\' + RUTA)]
        for c in casos:
            n = X.normalizar(c)
            self.assertEqual((n['tipo_dato'], n['valor'], n['objetivo']), ('REG_DWORD', 10, X.normalizar(casos[0])['objetivo']))

    def test_datos_de_reg(self):
        casos = [('sz', '"C:\\\\a \\"b\\""', ('REG_SZ', 'C:\\a "b"')), ('hex', '0a,ff', ('REG_BINARY', '0aff')),
                 ('hex(b)', '01,00,00,00,00,00,00,00', ('REG_QWORD', '1')),
                 ('hex(2)', '25,00,61,00,25,00,00,00', ('REG_EXPAND_SZ', '%a%'))]
        for tipo, texto, esperado in casos:
            with self.subTest(tipo):
                self.assertEqual(X.dato(crudo('a', texto, tipo, 'x.reg')), esperado)

    def test_colmenas(self):
        self.assertEqual(X.normalizar(crudo('a', clave='HKEY_CLASSES_ROOT\\.txt'))['objetivo']['ruta'], 'SOFTWARE\\Classes\\.txt')
        for malo in (crudo('a', clave='$ruta\\x'), crudo('a', tipo='Raro'), crudo('a', '4294967296')):
            with self.assertRaises(X.ErrorExtraccion):
                X.normalizar(malo)


class Armar(unittest.TestCase):
    def test_une_fuentes_y_ordena(self):
        datos = pares(crudo('b'), crudo('a'), crudo('a', '2'), crudo('b', '2'))
        d = decisiones(decision(1), decision(2))
        atomos, textos = X.armar(datos, d, LOCK, AUDITORIA)
        self.assertEqual(canonico.archivo(atomos), canonico.archivo(X.armar(datos[::-1], decisiones(*d['incluir'][::-1]), LOCK, AUDITORIA)[0]))
        self.assertEqual([a['id'] for a in atomos], sorted(a['id'] for a in atomos))
        self.assertEqual([f['proyecto'] for f in atomos[0]['procedencia']], ['a', 'b'])
        self.assertEqual(atomos[0]['relaciones']['conflictos'], [atomos[1]['id']])
        self.assertEqual(atomos[1]['relaciones']['conflictos'], [atomos[0]['id']])
        self.assertEqual(len(textos), 4)

    def test_rechaza(self):
        prohibido = copy.deepcopy(AUDITORIA)
        prohibido['a']['excepciones'] = [{'patron': 'a.*', 'uso': 'prohibido'}]
        casos = {'una sola fuente': (pares(crudo('a')), decisiones(decision()), AUDITORIA),
                 'las fuentes ponen otro dato': (pares(crudo('a', '2'), crudo('b', '2')), decisiones(decision()), AUDITORIA),
                 'decisión repetida': (pares(crudo('a'), crudo('b')), decisiones(decision(), decision()), AUDITORIA),
                 'archivo prohibido': (pares(crudo('a'), crudo('b')), decisiones(decision()), prohibido)}
        for nombre, (datos, d, auditoria) in casos.items():
            with self.subTest(nombre), self.assertRaises(X.ErrorExtraccion):
                X.armar(datos, d, LOCK, auditoria)

    def test_alcanza_con_el_cambio_exacto_de_microsoft(self):
        m = {'documento': 'learn', 'referencia': 'https://learn.microsoft.com/x', 'identificador': 'x', 'version': '2026-01-01'}
        atomos, _ = X.armar([], decisiones(decision(microsoft=[{**m, 'respalda': 'cambio'}])), LOCK, AUDITORIA)
        self.assertEqual([f['clase_fuente'] for f in atomos[0]['procedencia']], ['microsoft'])
        with self.assertRaises(X.ErrorExtraccion):
            X.armar([], decisiones(decision(microsoft=[{**m, 'respalda': 'relacionado'}])), LOCK, AUDITORIA)

    def test_directiva(self):
        ruta = 'Software\\Policies\\Prueba'
        datos = pares(*(crudo(i, clave='HKCU:\\' + ruta) for i in 'ab'))
        a = X.armar(datos, decisiones(decision(ruta=ruta)), LOCK, AUDITORIA)[0][0]
        self.assertTrue(a['efectos']['directiva']['es_directiva'])

    def test_decisiones_completas(self):
        datos = pares(crudo('a'), crudo('b'))
        X.comprobar_decisiones(datos, decisiones(decision()))
        X.comprobar_decisiones(datos, decisiones(excluir=[decision()]))
        with self.assertRaises(X.ErrorExtraccion):
            X.comprobar_decisiones(datos, decisiones())
        with self.assertRaises(X.ErrorExtraccion):
            X.comprobar_decisiones(datos, decisiones(decision(), excluir=[decision(nombre='Otro')]))
        with self.assertRaises(X.ErrorExtraccion):
            X.comprobar_decisiones(datos, decisiones(decision(), excluir=[decision()]))

    def test_motivo_automatico(self):
        for crudos, motivo in (([crudo('a')], 'una_fuente'), ([crudo('a'), crudo('b', '2')], 'contradictorio'), ([crudo('a'), crudo('b')], None)):
            self.assertEqual(list(X.sin_decidir(pares(*crudos), decisiones()).values()), [motivo])

    def test_regla_de_seguridad(self):
        d = {**decisiones(), 'regla_seguridad': ['Sin clasificar']}
        self.assertEqual(list(X.sin_decidir(pares(crudo('a'), crudo('b')), d).values()), ['protegido'])

    def test_irreversible_y_sin_verificar(self):
        atomos, textos = X.armar(pares(crudo('a'), crudo('b')), decisiones(decision(irreversible=True)), LOCK, AUDITORIA)
        self.assertEqual(atomos[0]['reversion']['reversibilidad'], 'irreversible')
        self.assertIn('Sin verificar', textos[f'atomo.{atomos[0]["id"]}.descripcion'])

    def test_equipo(self):
        datos = pares(*(crudo(i, clave='HKLM:\\' + RUTA) for i in 'ab'))
        a = X.armar(datos, decisiones(decision(colmena='HKLM')), LOCK, AUDITORIA)[0][0]
        self.assertEqual((a['alcance'], a['objetivo']['colmena']), ('sistema', 'HKLM'))


class Decisiones(unittest.TestCase):
    """Lo que corrigió la revisión T-010 en los textos no vuelve."""

    def setUp(self):
        self.incluir = canonico.leer(X.DECISIONES)[0]['incluir']

    def textos(self, nombre, ruta=''):
        return [' '.join(d['textos'].values()).lower() for d in self.incluir if d['nombre'] == nombre and ruta in d['ruta']]

    def test_opinion_completa(self):  # I-03
        dos = {d['nombre']: d['valor'] for d in self.incluir if d['ruta'].endswith('Siuf\\Rules')}
        self.assertEqual(dos, {'NumberOfSIUFInPeriod': 0, 'PeriodInNanoSeconds': 0})
        for n in dos:
            self.assertNotIn('no recibir', self.textos(n)[0])

    def test_galeria_y_mouse_reescritos(self):  # M-02
        self.assertNotIn('fotos no se tocan', self.textos('System.IsPinnedToNameSpaceTree', 'e88865ea')[0])
        self.assertNotIn('misma distancia', self.textos('MouseSpeed')[0])

    def test_contactos_no_habla_de_voz(self):  # M-03
        for palabra in ('voz', 'dictar', 'dictado'):
            self.assertNotIn(palabra, self.textos('HarvestContacts')[0])


class ConClones(unittest.TestCase):
    """Clones de mentira: carpetas con los archivos que lee cada lector."""

    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.d = t.name

    def test_lectores(self):
        escribir(os.path.join(self.d, 'bloatynosy'), 'Plugins/Packs/Vacio.ini', b'')
        for i, archivo, datos in [
                ('winutil', 'config/tweaks.json', json.dumps({'X': {'registry': [
                    {'Path': 'HKCU:\\' + RUTA, 'Name': 'Valor', 'Type': 'DWord', 'Value': '1', 'OriginalValue': '0'}]}}, indent=2).encode()),
                ('win11debloat', 'Regfiles/X.reg',
                 f'Windows Registry Editor Version 5.00\r\n\r\n[HKEY_CURRENT_USER\\{RUTA}]\r\n"Valor"=dword:00000001\r\n'.encode('utf-16')),
                ('bloatynosy', 'Data/WinRules.ini',
                 f'[X]\r\nPath=HKEY_CURRENT_USER\\{RUTA}\r\nValueName=Valor\r\nType=DWORD\r\nRecommendedValue=1\r\n'.encode())]:
            with self.subTest(i):
                clon = os.path.join(self.d, i)
                escribir(clon, archivo, datos)
                n = [X.normalizar(c) for c in L.LECTORES[i](clon)]
                self.assertEqual([(x['objetivo']['ruta'], x['objetivo']['nombre'], x['valor']) for x in n], [(RUTA, 'Valor', 1)])

    def test_lectores_de_codigo(self):
        """Solo lo que la fuente aplica, y nada que salga de una variable."""
        cs = ('class X { const string k = @"HKEY_CURRENT_USER\\' + RUTA.replace('\\', '\\\\')[0:8] + '\\Prueba"; const int v = 1;\n'
              'public override bool DoFeature() {\nRegistry.SetValue(k, "Valor", v, RegistryValueKind.DWord);\nRegistry.SetValue(otra, "Valor", 1);\n}\n'
              'public override bool UndoFeature() {\nRegistry.SetValue(k, "Valor", 0, RegistryValueKind.DWord);\n}}')
        sophia = 'src/Sophia_Script_for_Windows_11/'
        escribir(os.path.join(self.d, 'sophia'), sophia + 'Sophia.ps1', b'Uno -Disable\n# Dos -Disable\n')
        rama = '\t\t"{}"\n\t\t{{\n\t\t\tNew-ItemProperty -Path HKCU:\\{} -Name Valor -PropertyType DWord -Value {} -Force\n\t\t}}\n'
        for i, archivo, datos in [
                ('xd-antispy', 'xd-AntiSpy/Settings/X.cs', cs),
                ('debloat-windows-10', 'scripts/x.ps1', f'$r = 1\nSet-ItemProperty -Path "HKCU:\\{RUTA}" "Valor" 1\nSet-ItemProperty "HKCU:\\{RUTA}" "Otro" $r\n# Set-ItemProperty "HKCU:\\{RUTA}" "No" 1\n'),
                ('revi-playbook', 'src/Configuration/Tasks/registry/x.yml', f"  - !registryValue: {{path: 'HKCU\\{RUTA}', value: 'Valor', type: REG_DWORD, data: '1'}}\n"),
                ('privacy-sexy', 'src/application/collections/windows.yaml',
                 f'  -\n    function: SetRegistryValue\n    parameters:\n      keyPath: HKCU\\{RUTA}\n      valueName: Valor\n      dataType: REG_DWORD\n      data: "1" # nota\n  -\n'),
                ('atlas', 'package/Executables/AtlasModules/Scripts/Tweaks/x.psd1', f"@{{ Path = 'HKCU\\{RUTA}'; Name = 'Valor'; Type = 'DWord'; Data = 1 }}\n"),
                ('sophia', sophia + 'Module/Sophia.psm1', 'function Uno\n' + rama.format('Disable', RUTA, 1) + rama.format('Enable', RUTA, 0) + 'function Dos\n' + rama.format('Disable', RUTA, 2))]:
            with self.subTest(i):
                clon = os.path.join(self.d, i)
                escribir(clon, archivo, datos.encode())
                n = [X.normalizar(c) for c in T.LECTORES[i](clon)]
                self.assertEqual([(x['objetivo']['ruta'], x['objetivo']['nombre'], x['valor']) for x in n], [(RUTA, 'Valor', 1)])

    def test_textos_copiados(self):
        escribir(self.d, 'a/x.json', 'uno dos tres cuatro cinco seis siete ocho nueve'.encode())
        escribir(self.d, 'b/x.reg', 'diez once doce trece catorce quince dieciséis diecisiete'.encode('utf-16'))
        textos = {'copia': 'Uno, dos tres; cuatro cinco seis siete OCHO.', 'copia16': 'diez once doce trece catorce quince dieciséis diecisiete',
                  'corta': 'uno dos tres cuatro cinco seis siete', 'propia': 'nada que ver con lo que dice esa otra gente'}
        self.assertEqual(X.textos_copiados(textos, self.d, ['a', 'b']), ['copia', 'copia16'])

    def test_referencia_de_build(self):
        escribir(self.d, 'a/f.json', b'{\n"MinVersion": 22000\n}')
        d = decision(build={'evidencia': {'fuente': 'codigo_proyecto', 'referencia': 'a:f.json:2'}, 'rangos': [{'minimo': 22000}]})
        X.comprobar_referencias(decisiones(d), self.d)
        d['build']['rangos'][0]['minimo'] = 22621
        with self.assertRaises(X.ErrorExtraccion):
            X.comprobar_referencias(decisiones(d), self.d)


class Servicios(unittest.TestCase):
    def leidas(self, texto, archivo='x.ps1'):
        return [(x['tipo'], x['nombre'], x['estado']) for x in S.ordenes('a', archivo, texto)]

    def test_formas_de_escribir_un_servicio(self):
        for texto, espera in [
                ('Set-Service -Name Uno -StartupType Disabled', [('servicio', 'Uno', 'deshabilitado')]),
                ('Set-Service "Uno" -StartupType Manual', [('servicio', 'Uno', 'manual')]),
                ('Get-Service -Name Uno, Dos | Set-Service -StartupType Automatic', [('servicio', 'Uno', 'automatico'), ('servicio', 'Dos', 'automatico')]),
                ('sc.exe config Uno start= delayed-auto', [('servicio', 'Uno', 'automatico_retrasado')]),
                ("Cambiar -Name 'Uno' -StartupType $(if ($x) { 2 } else { 4 })", [('servicio', 'Uno', 'automatico'), ('servicio', 'Uno', 'deshabilitado')]),
                ("Cambiar -Name 'Uno' -StartupType $y", [('servicio', 'Uno', S.VARIABLE)]),
                ('$s = @(\n "Uno" # nota\n #"Dos"\n "Tres"\n)\nforeach ($x in $s) {\n Get-Service -Name $x | Set-Service -StartupType Disabled\n}',
                 [('servicio', 'Uno', 'deshabilitado'), ('servicio', 'Tres', 'deshabilitado')]),
                ('Set-Service -Name $otro -StartupType Disabled', [('servicio', None, None)]),
                ('# Set-Service -Name Uno -StartupType Disabled', [])]:
            with self.subTest(texto):
                self.assertEqual(self.leidas(texto), espera)

    def test_formas_de_escribir_una_tarea(self):
        for texto, archivo, espera in [
                ('schtasks /change /tn "\\A\\B c" /disable', 'x.bat', [('tarea', '\\A\\B c', 'deshabilitada')]),
                ('schtasks /end /tn "\\A\\B"', 'x.bat', []),
                ('rem schtasks /change /tn "\\A\\B" /disable', 'x.bat', []),
                ("Disable-ScheduledTask -TaskPath '\\A\\' -TaskName 'B'", 'x.ps1', [('tarea', '\\A\\B', 'deshabilitada')]),
                ('Get-ScheduledTask  B | Enable-ScheduledTask', 'x.ps1', [('tarea', 'B', 'habilitada')])]:
            with self.subTest(texto):
                self.assertEqual(self.leidas(texto, archivo), espera)

    def test_completa_la_carpeta_solo_si_hay_una(self):
        tareas = [S._lectura('a', 'x', 1, 'tarea', n, 'deshabilitada') for n in ('\\A\\B', 'b', '\\A\\C', '\\D\\C', 'C')]
        self.assertEqual([x['nombre'] for x in S.completar_rutas(tareas)], ['\\A\\B', '\\A\\B', '\\A\\C', '\\D\\C', 'C'])


class Aplicaciones(unittest.TestCase):
    def test_listas_de_aplicaciones(self):
        for texto, forma, espera in [
                ('$apps = @(\n "Microsoft.Uno" # nota\n #"Microsoft.Dos"\n \'Tres.Cuatro\'\n "sinpunto"\n)', 'bloque', ['Microsoft.Uno', 'Tres.Cuatro']),
                ("[pscustomobject]@{ Name = 'Microsoft.Uno*'; Option = $null }", 'atlas', ['Microsoft.Uno']),
                ('[A]\nSafety=Protected\nPackage=Microsoft.Tienda\n[B]\nSafety=Safe\nPackage=Microsoft.Uno\nPackage=*_sufijo', 'ini', ['Microsoft.Uno']),
                ('Get-AppxPackage -AllUsers "*Copilot*" | Remove-AppxPackage -AllUsers\nGet-AppxPackage $x | Remove-AppxPackage', 'orden', []),
                ('Get-AppxPackage Microsoft.Uno | Remove-AppxPackage', 'orden', ['Microsoft.Uno'])]:
            with self.subTest(texto):
                self.assertEqual([x['nombre'] for x in A.apps('a', 'x.ps1', texto, forma, 'quitar')], espera)

    def test_caracteristicas_capacidades_y_comandos(self):
        for texto, espera in [
                ('Disable-WindowsOptionalFeature -Online -FeatureName "Uno" -NoRestart', [('caracteristica', 'Uno', 'apagar')]),
                ('dism /online /enable-feature /featurename:Uno /all', [('caracteristica', 'Uno', 'encender')]),
                ('$c = @("A.B", "C.D")\nforeach ($x in $c) { Remove-WindowsCapability -Online -Name $x }', [('capacidad', 'A.B', 'quitar'), ('capacidad', 'C.D', 'quitar')]),
                ('Get-WindowsOptionalFeature -Online -FeatureName Uno', []),
                ('powercfg /hibernate off', [('comando', 'powercfg', '/hibernate')]),
                ('powercfg -h off', [('comando', 'powercfg', '/h')]),
                ('Write-Host "netsh failed"\n# fsutil behavior set x 1', []),
                ('Start-Process cleanmgr -ArgumentList "/sagerun:1"', [])]:
            with self.subTest(texto):
                self.assertEqual([(x['tipo'], x['nombre'], x['accion']) for x in A.ordenes('a', 'x.ps1', texto)], espera)

    def test_clasificacion_sin_repetidos(self):
        with self.assertRaises(L.ErrorLectura):
            A.clasificacion({'reinstalar': [{'valor': 'no', 'nombres': ['A.B']}, {'valor': 'tienda', 'nombres': ['a.b']}]})


if __name__ == '__main__':
    r = unittest.main(exit=False, verbosity=1).result
    malas = len(r.failures) + len(r.errors)
    print(f'{r.testsRun - malas}/{r.testsRun} pruebas pasan')
    print('RESULTADO: ' + ('FALLA' if malas else 'OK'))
    sys.exit(1 if malas else 0)
