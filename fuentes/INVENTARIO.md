# Inventario de cambios de registro por fuente (T-005, insumo de T-006)

**Los números son estimaciones.** Salen de leer los archivos como texto en los commits de
[`fuentes.lock.json`](fuentes.lock.json); no son átomos ni pasaron por el contrato. Se repiten con:

```powershell
python -I herramientas/pipeline/inventario.py --cruce winutil win11debloat bloatynosy
```

## Números

HKCU, HKLM y Otras (HKU, HKCR, HKCC) cuentan pares distintos de clave y nombre de valor; una clave que se borra o
se crea entera cuenta como uno y se repite en "Claves enteras". "Sin resolver" son las escrituras cuya clave o
nombre no es un literal: hay que seguir el código para leerlas.

| Fuente | Archivos | HKCU | HKLM | Otras | Claves enteras | Lecturas resueltas | Sin resolver | Resueltas |
|---|--:|--:|--:|--:|--:|--:|--:|--:|
| atlas | 201 | 194 | 213 | 68 | 47 | 680 | 3 | 99 % |
| bleachbit | 12 | 117 | 0 | 1 | 83 | 118 | 0 | 100 % |
| bloatynosy | 3 | 81 | 88 | 6 | 0 | 176 | 1 | 99 % |
| debloat-windows-10 | 11 | 57 | 102 | 3 | 0 | 169 | 2 | 98 % |
| optimizer | 16 | 188 | 409 | 98 | 10 | 840 | 281 | 74 % |
| privacy-sexy | 1 | 136 | 799 | 1 | 336 | 941 | 39 | 96 % |
| revi-playbook | 39 | 188 | 378 | 197 | 90 | 774 | 9 | 98 % |
| sophia | 1 | 137 | 107 | 14 | 0 | 441 | 23 | 95 % |
| thisiswin11 | 56 | 51 | 11 | 0 | 0 | 120 | 8 | 93 % |
| tiny11builder | 2 | 26 | 31 | 2 | 0 | 69 | 7 | 90 % |
| win11debloat | 92 | 90 | 142 | 15 | 12 | 274 | 2 | 99 % |
| windows10debloater | 10 | 16 | 12 | 8 | 0 | 111 | 8 | 93 % |
| winutil | 1 | 54 | 63 | 1 | 0 | 121 | 0 | 100 % |
| xd-antispy | 46 | 32 | 24 | 0 | 0 | 111 | 1 | 99 % |

En las 14 fuentes hay unos 617 valores HKCU distintos: 227 están en 2 o más fuentes y 123 en 3 o más.

## Dónde están y qué tan fácil es leerlos

| Fuente | Archivos | Formato | Lectura mecánica | Qué queda afuera del conteo |
|---|---|---|---|---|
| winutil | `config/tweaks.json` | JSON con clave, nombre, tipo, dato y valor original | **Fácil.** No es JSON estricto: trae saltos de línea crudos dentro de cadenas | `InvokeScript`, `functions/`, `tools/autounattend.xml` |
| win11debloat | `Regfiles/*.reg` | `.reg` en UTF-16 (los 92); versiones mínima y máxima en `Config/Features.json` | **Fácil.** Formato estándar de Windows | `Regfiles/Undo` y `Regfiles/Sysprep` (reversión y perfil Default) |
| bloatynosy | `Data/WinRules.ini`, `Plugins/Packs/*.ini` | INI documentado en su cabecera, con valor aplicado, valor de vuelta y `OsVersion` | **Fácil.** Los valores de una sección se numeran y heredan `Path` y `ValueType` | `legacy/` (versiones viejas en C#) |
| revi-playbook | `src/Configuration/Tasks/registry/**/*.yml` | YAML con etiquetas propias `!registryValue` y `!registryKey`, una por línea | **Fácil a media.** Las etiquetas no son YAML estándar; hay acciones comentadas | `revert.yml`, `start.yml`, `final.yml`, `packages/` |
| atlas | `package/Executables/AtlasModules/{Toggles,Scripts/Tweaks}/**/*.psd1` | Datos de PowerShell (`@{ Path; Name; Type; Data }`) | **Media.** Son datos, pero hace falta un lector propio: no se evalúan. Los valores binarios pueden traer máscara y cada `Toggle` trae varios estados | Scripts `.ps1` y archivos `.reg` |
| privacy-sexy | `src/application/collections/windows.yaml` | YAML con llamadas a funciones con parámetros | **Media.** El registro usa pocas funciones, pero otras plantillas también escriben en él. 336 de sus cambios son claves enteras (`eliminar_clave`, provisional) | Funciones que escriben en el registro por dentro, y `code:` suelto |
| xd-antispy | `xd-AntiSpy/Settings/**/*.cs`, `plugins/*.json` | C# con constantes; JSON con órdenes `reg add` | **Media.** Una clase por ajuste, con forma repetida | `plugins/*.ps1`; `Super_God_Mode.ps1` es de otro autor (GPL-3.0) |
| thisiswin11 | `src/TIW11/Modules/OpenTweaks/**/*.cs` | C# con constantes | **Media.** Igual que xd-antispy, del mismo autor | `collections/` |
| sophia | `src/Sophia_Script_for_Windows_11/Module/Sophia.psm1` | Funciones de PowerShell | **Media a difícil.** Los literales se leen, pero cada función mezcla opciones, condiciones y limpieza de directivas | Las otras 9 variantes del script, casi iguales |
| debloat-windows-10 | `scripts/*.ps1`, `utils/*.reg` | PowerShell lineal y `.reg` | **Media.** Hay bucles con listas | `lib/` |
| windows10debloater | `Windows10Debloater.ps1`, `Individual Scripts/*` | PowerShell con rutas en variables | **Media.** Pocas opciones y muy repetidas | La versión con ventana, que repite lo mismo |
| tiny11builder | `tiny11maker.ps1`, `tiny11Coremaker.ps1` | PowerShell sobre las colmenas de una imagen montada | **Media.** Hay que traducir `zNTUSER`, `zSOFTWARE` y `zSYSTEM`. Su "HKCU" es el perfil Default, no un usuario | `PolicyCatalog.cs`, que es la lista de la versión nueva y arma claves en bucles |
| bleachbit | `cleaners/*.xml` | XML | **Fácil, pero no sirve para la rebanada 1.** Borra historiales de programas: es limpieza, no ajustes | `bleachbit/*.py` |
| optimizer | `Optimizer/OptimizeHelper.cs`, `Optimizer/Resources/Scripts/*` | C# con `Registry.SetValue` y métodos propios | **Difícil.** 281 escrituras pasan por métodos propios o claves abiertas antes | `Utilities.cs` y el resto del programa |

## Propuesta para T-006: winutil, win11debloat y bloatynosy

| Criterio | winutil | win11debloat | bloatynosy |
|---|---|---|---|
| Escrituras resueltas sin interpretar código | 100 % | 99 % | 99 % |
| Cambios HKCU | 54 | 90 | 81 |
| Trae el valor de vuelta | sí, en 119 de 121 | en `Regfiles/Undo` | sí, en `WinRules.ini` |
| Trae versión de Windows | no | sí, en `Config/Features.json` | sí (`OsVersion`) |
| Licencia (informativa: solo se toman hechos) | MIT | MIT | MIT |

1. **Tres formatos de datos y ningún código que interpretar.** Los tres lectores son cortos y se pueden probar por
   completo. Los errores que aparezcan van a ser del contrato o del pipeline, que es lo que la rebanada busca.
2. **Se cruzan lo suficiente para probar la deduplicación.** Suman 137 valores HKCU distintos; 64 están en dos o más y
   **24 en las tres**. Con esos 24 ya se llega a la meta de 10–30 átomos, y cada uno se apoya en tres fuentes.
   El cruce compara clave y nombre, no el dato: donde difieran los datos, salen átomos distintos en conflicto, que
   también conviene ejercitar.
3. **Sin directivas.** Ninguno de los 24 está en una rama `\Policies\`, así que la rebanada 1 no adelanta lo que
   le toca a T-011.
4. **Ninguna depende de una sola fuente**, lo que baja el riesgo de extracción sustancial (regla R14 de
   `docs/licencias/reglas-para-el-catalogo.md`).

Alternativa: cambiar bloatynosy por revi-playbook suma más cambios (245 valores HKCU) pero se cruzan menos
(16 en las tres) y su formato es más frágil. Queda como primera candidata para T-011: 378 cambios HKLM.

### Para tener en cuenta en T-006
- `.reg` escribe el dato en hexadecimal y `=-` para borrar; winutil escribe `<RemoveEntry>` y bloatynosy
  `<deletevalue>`.
- De las descripciones, categorías y preselecciones de las tres fuentes no se guarda nada (reglas R2 y R3).

## Qué no se descarga
El lock deja afuera los binarios (`omitidos`) y los archivos `hosts` de optimizer y revi-playbook, que
`docs/licencias/fuentes.json` prohíbe usar. En la primera descarga, Microsoft Defender marcó
`src/Executables/hosts` de revi-playbook como `SettingsModifier:Win32/PossibleHostsFileHijack` (gravedad media). No
se tocó el antivirus ni se agregaron exclusiones: el archivo no se necesita y dejó de bajarse. La cantidad de
archivos omitidos de cada fuente está en `archivos_omitidos`.

## Estimación para T-011: Windows 11 Pro x64 y grupos

Se repite con `python -I herramientas/pipeline/inventario.py --grupos`. **Es un techo, no un resultado**: clasifica por
el nombre de la clave, sin leer qué hace cada valor.
- "Aplicarían" descuenta lo que seguro no va. No detecta los valores que Windows 11 ignora ni las directivas que solo
  valen en Enterprise o Education: eso se sabe al buscar cada uno en la documentación.
- Varios valores pueden ser una sola opción, y las escrituras "sin resolver" de arriba no están contadas.

| Fuente | Valores HKCU y HKLM | Aplicarían | De esos, en 2 o más fuentes |
|---|--:|--:|--:|
| atlas | 389 | 360 | 232 |
| bleachbit | 35 | 0 | 0 |
| bloatynosy | 169 | 145 | 132 |
| debloat-windows-10 | 159 | 139 | 52 |
| optimizer | 596 | 296 | 229 |
| privacy-sexy | 599 | 504 | 203 |
| revi-playbook | 494 | 378 | 205 |
| sophia | 244 | 231 | 115 |
| thisiswin11 | 62 | 58 | 48 |
| tiny11builder | 57 | 47 | 41 |
| win11debloat | 226 | 178 | 130 |
| windows10debloater | 28 | 24 | 23 |
| winutil | 117 | 96 | 81 |
| xd-antispy | 56 | 52 | 50 |
| **Distintos en total** | 2003 | 1430 | 463 |

| No aplicaría porque | Valores |
|---|--:|
| menú contextual o asociación de archivos | 230 |
| programa de otro fabricante u Office | 129 |
| solo Windows 10 o ya retirado | 64 |
| servicio o controlador (versión 0.2) | 62 |
| datos o marca del equipo, no un ajuste | 53 |
| limpieza de historiales | 35 |

| Grupo | Valores | En 2 o más fuentes | Fuentes |
|---|--:|--:|--:|
| Microsoft Defender y seguridad de Windows | 155 | 29 | 8 |
| Explorador de archivos | 138 | 38 | 12 |
| Sin clasificar | 130 | 39 | 12 |
| Edge | 111 | 39 | 10 |
| Windows Update y controladores | 100 | 36 | 10 |
| Juegos y rendimiento | 97 | 16 | 9 |
| Diagnóstico y telemetría | 64 | 32 | 13 |
| Sincronización y cuenta | 60 | 27 | 9 |
| Sugerencias y publicidad | 58 | 32 | 13 |
| Permisos de las aplicaciones | 53 | 20 | 9 |
| Menú Inicio | 50 | 18 | 11 |
| Búsqueda | 40 | 20 | 13 |
| Voz y escritura | 37 | 15 | 10 |
| Mouse y teclado | 36 | 5 | 9 |
| Red | 33 | 2 | 6 |
| Pantalla de bloqueo e inicio de sesión | 28 | 6 | 8 |
| Colores y fondo | 27 | 8 | 13 |
| Copilot, Recall e IA | 26 | 13 | 9 |
| Accesibilidad | 24 | 5 | 9 |
| Escritorio y ventanas | 24 | 15 | 10 |
| Notificaciones | 24 | 9 | 13 |
| Barra de tareas | 22 | 9 | 10 |
| Barra de juegos y grabación | 20 | 12 | 11 |
| Energía | 19 | 2 | 9 |
| Ubicación y sensores | 13 | 5 | 9 |
| Impresoras y asistencia remota | 12 | 2 | 7 |
| Espacio de almacenamiento | 10 | 4 | 5 |
| Reproductor multimedia y sonido | 10 | 2 | 3 |
| Configuración y panel de control | 5 | 1 | 7 |
| Widgets | 4 | 2 | 7 |
