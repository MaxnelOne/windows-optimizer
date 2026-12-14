# Windows Optimizer

**Optimizá tu Windows sin instalar nada.** Abrí PowerShell y pegá:

```powershell
irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1 | iex
```

> **Versión 0.11.0.** Catálogo atómico (un cambio por opción, sin duplicados) organizado en dos grandes grupos —**reversibles** e **irreversibles**— y, dentro de cada uno, un **desplegable por característica** (Copilot, Xbox, Office, Windows Update…) con todas sus claves adentro. Anda y está probado de punta a punta; queda sumar sub-desplegables en las características grandes y pulir la "plomería" antes de la 1.0 (mirá [Lo que viene](#lo-que-viene)).

Un solo programa que te muestra, ajuste por ajuste, **cómo está hoy tu Windows** y te deja tocarlo con un interruptor — sin comandos raros, sin "bajá este .exe y rezá", y con respaldo de todo lo que cambiás para poder volver atrás.

Adentro hay **2193 optimizaciones** sacadas del código de **15 proyectos** conocidos de debloat y privacidad (Optimizer, WinUtil, privacy.sexy, Sophia Script, Win11Debloat, Atlas OS, ReviOS, BleachBit, ThisIsWin11, BloatyNosy, xd-AntiSpy, Debloat-Windows-10, Windows10Debloater, tiny11builder y HoneCtrl), ordenadas y con sus créditos.

---

## La historia, en corto

Cada uno de esos 15 proyectos toca Windows a su manera: unos editan el registro, otros apagan servicios o tareas, otros desinstalan apps, otros corren comandos sueltos. Si querés "lo mejor de cada uno" terminás con quince scripts distintos, sin saber qué hace cada línea ni cómo volver atrás.

La idea de esto fue simple: **leer el código de los quince, extraer cada ajuste como un dato** (qué clave toca, con qué valor, de qué proyecto salió), **juntarlos en un solo catálogo** y después armar un programa que, en vez de "aplicar todo a ciegas", te muestre **el estado real de tu equipo** y te deje elegir. Cuando varios proyectos hacen lo mismo, se agrupan en un **tema** con un único interruptor; si querés el detalle, lo desplegás y ves opción por opción.

Y lo más importante: **antes de tocar nada, guarda el valor original.** Apagás el interruptor y vuelve exacto a como estaba. Nada de "a ver si después lo puedo revertir".

---

## Cómo se usa (sin instalar nada)

Es **portable**: no hay instalador, no deja nada dado vuelta. Tenés dos caminos.

### La forma más rápida: una línea, sin bajar nada

Abrí PowerShell y pegá esto:

```powershell
irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1 | iex
```

Eso baja el programa a una carpeta temporal y lo abre (te va a pedir permisos de administrador). Es el mismo estilo que usa Microsoft Activation Scripts.

> ⚠️ `irm | iex` ejecuta código bajado de internet sin que lo veas primero. Como es tu propio repo, para vos es seguro; si sos precavido, abrí y leé `get.ps1` y `script/optimizer.ps1` antes, o usá la descarga de acá abajo.

### O bajándolo (si preferís tener los archivos)

1. **Bajá el programa.** En **[Releases](../../releases)** tenés el ZIP liviano (solo el programa); o con el botón verde **Code → Download ZIP** bajás todo el repo. Descomprimilo donde quieras.
2. **Doble clic en `optimizer.cmd`.** Eso es todo. Te va a pedir permisos de administrador (el aviso de Windows / UAC): aceptá. No hace falta escribir ni un comando.
3. La pantalla aparece enseguida y, en unos segundos, cada ajuste te muestra si está **Activo, Inactivo o Parcial** en tu equipo ahora mismo.
4. Movés, marcás lo que quieras, y apretás **A** para aplicar. ¿Te arrepentiste? Apagás el interruptor y volvés a aplicar: queda como antes.

> **La primera vez, probalo sin riesgo.** Corré el programa en una máquina virtual o en **Windows Sandbox** (tenés `Prueba.wsb` para eso) antes de tocar tu equipo de verdad. Y tené en cuenta: los valores son los que escribe cada proyecto, **no una recomendación mía** — fijate qué hace cada ajuste.

Para copiarlo a otra PC alcanza con llevarte `optimizer.cmd` y `optimizer.ps1`: el `.ps1` **trae los datos adentro**, no necesita nada más al lado.

### Si preferís la terminal

Todo lo que hacés con el teclado también se puede por línea de comandos:

```powershell
.\script\optimizer.ps1                 # la interfaz con interruptores (pide admin)
.\script\optimizer.ps1 -SinAdmin       # solo mirar el estado, sin pedir permisos
.\script\optimizer.ps1 -Listar         # tabla: Activo / Inactivo / Parcial / N/A
.\script\optimizer.ps1 -Detalle <id>   # cada valor: el actual y el "privado"
.\script\optimizer.ps1 -Exportar estado.csv
.\script\optimizer.ps1 -Activar <id>   /  -Desactivar <id>    (acepta comodines; * = todos)
.\script\optimizer.ps1 -GuardarPerfil mi-perfil.json   # guardar lo que tenés activo como perfil
.\script\optimizer.ps1 -Perfil mi-perfil.json          # aplicar un perfil guardado
.\script\optimizer.ps1 -BuildSimulado 19045            # ver cómo se vería en Windows 10
```

### Las teclas

`↑/↓` `RePág/AvPág` `Inicio/Fin` para moverte · **Espacio** cambia el interruptor (parado sobre el título de una sección, marca o desmarca todos sus temas de una vez) · `→/←` o `Enter` despliega/pliega un tema · **A** aplica lo marcado · **G/I** guarda/importa un perfil · **D** el detalle · `/` buscar · **P** filtrar por proyecto · **R** releer el estado · **Q** salir.

---

## Qué podés tocar

Son **623 opciones** agrupadas en **349 temas**, repartidas en 11 categorías. Todo lo de abajo es **reversible**, salvo donde diga lo contrario.

**Privacidad y telemetría (422).** El corazón del proyecto. Recall, Copilot, ID de publicidad, ubicación, telemetría, actividad, portapapeles en la nube… cada cosa en su tema, y cuando cinco proyectos apagan lo mismo, un solo interruptor los aplica a todos.

**Debloat de apps (90), en dos secciones.** Opt-in e irreversible (se reinstalan desde la Store): **"apps de terceros y de Microsoft no esenciales"** (71: Candy Crush, Facebook, Spotify, Bing, Zune, Xbox, Mapas, Solitario…) y **"apps del sistema que quizás uses"** (19: Calculadora, Fotos, Paint, Store, Terminal…), separadas a propósito para que no te lleves puesto algo que usás. Las apps críticas (login, shell, runtimes, SmartScreen) **nunca** se ofrecen.

**Interfaz (31), en seis secciones.** Barra de tareas (alinear a la izquierda, ocultar Vista de tareas/widgets/Chat/búsqueda, "Finalizar tarea" en el clic derecho…), Menú Inicio, Explorador (abrir en "Este equipo", casillas, ruta completa, sin " - Acceso directo"…), Escritorio e iconos, Apariencia (modo oscuro, sin transparencias, sin animaciones) y Mouse/teclado. Todos de registro, se respaldan y se restauran exactos.

**Rendimiento y gaming (15), en cuatro secciones.** Modo de juego, apagar Game DVR, HAGS, Power Throttling, Inicio rápido, SysMain/Superfetch, indización de búsqueda, efectos visuales al mínimo… Nada de `powercfg`/`bcdedit` ni hacks de un solo proyecto: cada cosa es un interruptor de registro o servicio que vuelve atrás.

**Red (6).** Preferir IPv4, apagar LLMNR, liberar el ancho de banda que reserva QoS, Network Throttling off… Acotado a propósito: el resto del "red" de los proyectos eran bloqueos del `hosts` (de una sola vez) o cosas que rompen el ícono de conexión.

**Windows Update (8).** Tomar control sin romperlo: avisar antes de bajar/instalar, no reiniciar con sesión abierta, no meter drivers, no saltar a una versión nueva, no previews, nada de almacenamiento reservado, y no compartir updates por P2P. **No** apaga los servicios de update (se auto-reparan y te dejan sin parches).

**Seguridad (19) — solo para endurecer.** Acá no hay **ni una** opción que debilite Defender, SmartScreen, Firewall, VBS/Core Isolation o UAC (el catálogo traía decenas y quedaron todas afuera a propósito). Sí: apagar SSL/TLS viejos y cifrados obsoletos, SMBv1, solo NTLMv2, restringir acceso anónimo, proteger LSASS, AutoPlay off, SEHOP/DEP/Spectre, y quitar PowerShell 2.0 / Telnet / TFTP.

**Servicios opcionales (6).** Apagá los que no uses: Print Spooler, Fax, Bluetooth, sensores, PcaSvc, SMB. Nada de los mega-paquetes que apagan 40 servicios de una (y de paso un driver de arranque que te deja sin bootear).

**Apps y programas (6), en tres secciones.** OneDrive (apagar sync, sacarlo del Explorador), Microsoft Edge (sacarle shopping, Colecciones, Rewards, Discover, barra de búsqueda del escritorio… sin desinstalarlo) y arranque de apps.

**Otros ajustes (5).** El cajón de lo útil que no entra en ningún lado: reloj del hardware en UTC (dual-boot con Linux), reactivar el backup del registro (RegBack), detalles técnicos en la pantalla azul, permitir Win11 en hardware no compatible, y apagar la autocorrección del sistema.

**Limpieza y mantenimiento (9) — el bicho raro.** Esto no son interruptores sino **borrados de una sola vez**: temporales, Prefetch, caché de Windows Update y de miniaturas, volcados de error, la Papelera, archivos recientes. En la lista te dice si **hay datos para limpiar** o está **vacía**; el tamaño exacto (p. ej. "≈ 948 MB") aparece en el **detalle**. Como **no se puede deshacer**, van marcadas como irreversibles y solo corren cuando las elegís a propósito. No toca navegadores, documentos ni datos de apps, y lo que está en uso lo saltea.

**Y un par de utilidades que no son de privacidad:** rutas largas (>260), mostrar extensiones y archivos ocultos, menú contextual clásico, historial del portapapeles, activar **Windows Sandbox** y activar **WSL**.

> **Sobre WSL:** el interruptor enciende las dos características que necesita (Subsistema de Windows para Linux + Plataforma de máquina virtual). Pedís virtualización en el BIOS y un reinicio, y después instalás tu distro con `wsl --install -d Ubuntu`. Ojo: el programa **no corre dentro de WSL** — es nativo de Windows; esta opción solo lo instala.

---

## Cómo hace para no romperte nada

Esta es la parte que más me importó. Antes de cambiar un valor, lo **guarda tal cual estaba** en `%ProgramData%\PrivacidadWin\respaldo.json`. Cuando apagás el interruptor, lo pone de vuelta exacto:

- Si el valor **no existía**, lo borra. Y si la **clave** tampoco existía, borra la clave vacía **y las claves padre que queden vacías** — pero nunca una de primer nivel (como `SOFTWARE`) ni la raíz.
- Las claves que se borran enteras se **exportan antes a un `.reg`** (en `…\PrivacidadWin\claves\`), por si las querés recuperar a mano.
- **Si el respaldo de una clave falla, no la borra** — prefiere dejarla y avisarte antes que hacer algo que no se puede deshacer.

Los ajustes marcados con `!` (desinstalar apps, limpieza) **sí** son definitivos, y por eso están separados y nunca entran en "aplicar todo".

### Windows 10 y Windows 11

El programa detecta tu versión (la muestra arriba) y **apaga las opciones exclusivas de Windows 11 cuando corrés en Windows 10**: aparecen como **"Solo Win11"**, no se pueden marcar y quedan fuera de `-Activar *`. Hoy son 16 (barra a la izquierda, widgets, Chat, menú Inicio de W11, "Finalizar tarea", la marca de agua de "requisitos no cumplidos", y las de IA: Copilot, Recall, IA en Edge/Chrome/Notepad/Paint…). Querés ver cómo se vería en Win10 sin cambiar de equipo: `-BuildSimulado 19045`.

### Perfiles: guardá lo tuyo y repetilo

Lo que marcás se puede guardar en un archivo y volver a cargar, en el mismo equipo o en otro. En la interfaz, **G** guarda un perfil y **I** lo importa (marca esas opciones, desmarca el resto, y después revisás y apretás **A**). Por terminal: `-GuardarPerfil` y `-Perfil`. Si lo llevás a otra versión de Windows, las opciones que no aplican se informan y se saltean solas, sin romper el resto.

---

## Los archivos del repo

| Archivo | Qué es |
|---|---|
| `script/optimizer.cmd` | **Doble clic acá.** Abre el programa. No instala nada. |
| `script/optimizer.ps1` | **El programa.** Trae los datos adentro, así que funciona solo con este archivo. |
| `script/optimizer.json` | Los datos que consume el programa, generados desde el catálogo por `herramientas/gen_opciones.py` (opciones atómicas, sin duplicados, categorizadas). |
| `script/TrustedInstaller.ps1` | **Opcional.** Reintenta con permisos de TrustedInstaller lo que ni el admin puede tocar, pidiéndote confirmación. Si no está, el programa anda igual. |
| `optimizaciones-windows.md` | **Para leer.** Las 2193 opciones con qué hacen, su descripción original, cómo lo hacen y su archivo fuente. |
| `catalogo/tweaks.json` | **El catálogo crudo:** una entrada por opción, con proyecto, archivo, categoría y lo que toca (`registry`, `services`, `tasks`, `appx`, `commands`). |
| `catalogo/consenso.md` | Los ajustes que aplican 2+ proyectos, con el valor de cada uno. Buen punto de partida. |
| `catalogo/resumen.md` | Todas las opciones de cada proyecto, por categoría. |
| `catalogo/extras.json` | Listas aparte: apps de winget, apps a quitar, DNS, presets. |
| `graphify-out/graph.html` | El grafo interactivo (proyecto → opción → valor), agrupado en comunidades. |
| `Prueba.wsb` | Prueba automática en Windows Sandbox. Antes de usarlo, editá la ruta `HostFolder` para que apunte a donde clonaste el repo. |
| `herramientas/` | Los scripts (Python) que generan todo lo anterior. |

---

## Debajo del capó

Un par de detalles que vale la pena saber:

- **Tipos de registro.** Cada acción lleva su tipo (DWord/QWord/String/MultiString/Binary) y se respeta al escribir y al comparar. Si el proyecto de origen no lo trae, el generador lo infiere (numérico → DWord), así no se escribe por error un texto donde Windows espera un número.
- **DWord sin signo.** Se leen y comparan como enteros de 32 bits sin signo, así que valores tipo `0xFFFFFFFF` hacen bien la ida y la vuelta.
- **Claves protegidas.** Lo que ni el admin puede tocar se reintenta con `TrustedInstaller.ps1` (si está, y con tu OK); si no, queda sin aplicar con un aviso claro, nunca con un error mudo.
- **Limitación conocida:** si dos opciones escriben **la misma clave con valores opuestos** y las activás a la vez, gana la que se aplica última. Hoy el único caso es el **historial del portapapeles** (privacidad lo apaga, la utilidad lo prende), y es a propósito. El generador chequea que no aparezcan conflictos nuevos de este tipo.

---

## Créditos y licencias

Esto **no inventa** optimizaciones: las **extrae y unifica** de 15 proyectos de código abierto. El mérito de cada ajuste es de su proyecto. Cada entrada del catálogo guarda de dónde salió (`project` y `source_file`), en el programa **P** filtra por proyecto, y `catalogo/resumen.md` lista todo lo de cada uno.

| Proyecto | Licencia | Entradas | Qué aportó |
|---|---|---:|---|
| [privacy.sexy](https://github.com/undergroundwires/privacy.sexy) | AGPL-3.0 | 920 | Debloat/apps, navegadores (Edge), privacidad/telemetría — el grueso |
| [Atlas OS](https://github.com/Atlas-OS/Atlas) | GPL-3.0 | 356 | Calidad de vida, interfaz y toggles generales |
| [Sophia Script for Windows](https://github.com/farag2/Sophia-Script-for-Windows) | MIT | 219 | UI, sistema, privacidad/telemetría |
| [Optimizer](https://github.com/hellzerg/optimizer) | GPL-3.0 | 129 | Ajustes y servicios, presets, DNS |
| [Win11Debloat](https://github.com/Raphire/Win11Debloat) | MIT | 105 | Explorador, barra de tareas, Inicio, listas de apps |
| [BleachBit](https://github.com/bleachbit/bleachbit) | GPL-3.0 | 104 | Limpieza — base de esa categoría |
| [WinUtil (Chris Titus)](https://github.com/ChrisTitusTech/winutil) | MIT | 102 | Essential/Advanced tweaks, telemetría |
| [BloatyNosy](https://github.com/builtbybel/bloatynosy) | MIT | 80 | Anuncios, experiencia |
| [ThisIsWin11](https://github.com/builtbybel/ThisIsWin11) | MIT | 60 | Apps, privacidad, barra de tareas |
| [ReviOS (playbook)](https://github.com/meetrevision/playbook) | **CC BY-NC-SA 4.0** (no comercial) | 53 | Registro de sistema/explorador |
| [xd-AntiSpy](https://github.com/builtbybel/xd-AntiSpy) | MIT | 45 | Edge, anuncios, barra de tareas |
| [Debloat-Windows-10](https://github.com/W4RH4WK/Debloat-Windows-10) | Beer-Ware (Rev. 42) | 12 | Aportes puntuales |
| [Windows10Debloater](https://github.com/Sycnex/Windows10Debloater) | MIT | 3 | Aportes puntuales |
| [tiny11builder](https://github.com/ntdevlabs/tiny11builder) | **sin licencia** | 3 | Aportes puntuales |
| [HoneCtrl](https://github.com/auraside/HoneCtrl) | no confirmada | 2 | Dos `.reg` de gaming |

Las licencias están **verificadas** y **chocan entre sí**: copyleft fuerte (AGPL/GPL), una **no comercial** (CC BY-NC-SA) y una **sin licencia**. Por eso esto **no se puede ofrecer bajo una sola licencia de código abierto** y se publica **source-available, para uso personal y educativo, no comercial**, respetando la licencia de cada proyecto. El detalle está en [`NOTICE.md`](NOTICE.md). Los valores de registro son hechos sobre Windows (no obra creativa); las descripciones y el código son de cada proyecto.

No está afiliado ni respaldado por ninguno de esos proyectos ni por Microsoft.

---

## Lo que viene

Versión **0.11.0**. El catálogo atómico quedó organizado en dos grandes grupos (reversibles / irreversibles) y, dentro de cada uno, un desplegable por característica que junta todas sus claves (todo Copilot junto, todo Xbox junto, etc.). Anda y está probado de punta a punta (Windows 11 y Windows 10 simulado en Sandbox). Lo que falta para la **1.0**:

- **Sub-desplegables dentro de las características grandes:** anidar un nivel más (ej. dentro de "Copilot": botón en la barra, IA en Edge, Recall) en las categorías más pobladas (Interfaz, Seguridad, "Otros").
- **Repasar a fondo "Sistema / Shell" y "Otros ajustes (revisar)":** la parte de plomería (asociaciones de archivo, menús contextuales, COM) quedó junta en esas dos categorías para mirarla con calma.
- **Portal de instalación de programas:** instalar apps con `winget` desde la misma interfaz (`catalogo/extras.json` ya trae la lista de WinUtil como base).
- **2.0 a futuro:** una interfaz gráfica de verdad (en C#).
- Perfiles "de fábrica" (presets tipo básico / estricto / gaming) y resolver los pares opuestos ambiguos que no se pudieron decidir solos.

Sugerencias y reportes, bienvenidos. 🙌

---

## Para los curiosos

Consultar el grafo:

```powershell
graphify query "GameDVR"
graphify explain "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowTelemetry"
```

Regenerar el catálogo cuando los proyectos publiquen cambios (clona/actualiza los repos en `%TEMP%\optrepos` y los **lee como datos**, no ejecuta nada de ellos):

```powershell
.\herramientas\actualizar.ps1
```

**Límites del extractor:** de Sophia se toma solo la rama de cada variante (`-Disable`, etc.); de privacy.sexy hay 196 scripts que no tocan el registro (borran archivos, etc.) y van solo en `commands`; de HoneCtrl solo se pudieron leer sus `.reg` (distribuye un `.exe`); y en los proyectos con extractor genérico, las claves que se arman con variables pueden faltar. Como siempre: **probá cada tweak en una VM antes de usarlo en serio.**
