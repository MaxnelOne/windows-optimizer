# Catálogo de optimizaciones de Windows

> **Versión 0.9 — pre-1.0, en desarrollo.** El motor y las 11 categorías funcionan y están probados de punta a punta, pero todavía faltan funciones (ver [Estado y próximos pasos](#estado-y-próximos-pasos)).

2193 opciones extraídas del código de 15 proyectos: Optimizer, WinUtil, privacy.sexy, Sophia Script, Win11Debloat, Atlas OS, ReviOS, BleachBit, ThisIsWin11, BloatyNosy, xd-AntiSpy, Debloat-Windows-10, Windows10Debloater, tiny11builder y HoneCtrl.

## Archivos

| Archivo | Qué es |
|---|---|
| `optimizaciones-windows.md` | **Para leer.** La guía rápida y, después, las 2193 opciones agrupadas por tema (Privacidad, Rendimiento, Red…) y proyecto, cada una con qué hace, su descripción original, cómo lo hace y su archivo fuente |
| `catalogo/guia_rapida.md` | La primera lista curada (riesgos, mitos, diseño), incluida al principio del archivo anterior |
| `catalogo/tweaks.json` | **El catálogo.** Una entrada por opción, con su proyecto de origen, archivo, categoría, descripción y lo que hace: `registry` (path, name, type, value), `services`, `tasks`, `appx` y `commands` |
| `catalogo/consenso.md` | Ajustes que aplican 2 o más proyectos, con el valor que usa cada uno. El mejor punto de partida para elegir qué incluir |
| `catalogo/resumen.md` | Todas las opciones de cada proyecto, agrupadas por categoría |
| `catalogo/extras.json` | Listas aparte: apps instalables con winget (WinUtil), apps a quitar (Win11Debloat), DNS, presets y etiquetas de Optimizer |
| `graphify-out/graph.json` | El grafo: proyecto → opción → valor de registro, servicio, tarea o app |
| `graphify-out/graph.html` | Vista interactiva (agrupada en 360 comunidades porque el grafo supera los 5000 nodos) |
| `graphify-out/GRAPH_REPORT.md` | Reporte de graphify: nodos centrales, comunidades y conexiones |
| `script/Privacidad.ps1` | **El programa.** 422 opciones de privacidad/telemetría, 90 apps de debloat, 31 ajustes de interfaz, 15 de rendimiento, 8 de Windows Update, 6 de red, 19 de seguridad (solo endurecer), 6 servicios opcionales, 6 de apps y programas, 9 de limpieza, 5 ajustes varios y 7 utilidades para el equipo, en 349 temas, con interruptores y estado actual (ver abajo) |
| `script/Privacidad.cmd` | Abre el programa con doble clic. Para usarlo en otra PC alcanza con copiar `Privacidad.cmd` y `Privacidad.ps1` (el `.ps1` trae los datos adentro) |
| `script/privacidad.json` | Los datos del programa, generados desde el catálogo por `herramientas/gen_privacidad.py`; incluye la lista `no_incluidas` con el motivo de cada una |
| `Prueba.wsb` | Prueba automática del programa en Windows Sandbox; deja los resultados en `resultados-sandbox/`. Antes de usarlo, editá la ruta `HostFolder` (`C:\RUTA\DEL\PROYECTO`) para que apunte a donde clonaste el repo |
| `script/TrustedInstaller.ps1` | **Opcional, aparte.** Reintenta con permisos de TrustedInstaller los cambios que ni el administrador puede tocar. Pide tu confirmación antes de usar ese nivel de acceso. Si no está, el programa funciona igual |
| `herramientas/` | Los scripts que generan todo lo anterior (`agrupar.py` arma los temas) |

## Cómo usarlo (paso a paso)

1. **Descargá el proyecto:** botón verde **Code → Download ZIP** (o `git clone`) y descomprimilo en una carpeta.
2. **Abrilo:** doble clic en `script\Privacidad.cmd` (o desde PowerShell: `.\script\Privacidad.ps1`). Pide permisos de administrador (aviso de Windows): aceptá. Para solo mirar sin permisos, usá `-SinAdmin`.
3. **Mirá el estado:** cada ajuste muestra su estado actual (Activo / Inactivo / Parcial). La pantalla sale enseguida y el estado se completa en unos segundos.
4. **Moverte:** flechas ↑/↓ (RePág/AvPág, Inicio/Fin). `→` o Enter despliega un tema; `D` abre el detalle con los valores actuales.
5. **Marcar:** `Espacio` activa/desactiva el interruptor de un tema. Sobre el título de una sección, marca o desmarca todos sus temas de una vez. Podés marcar varios.
6. **Aplicar:** apretá `A`. Antes de cambiar nada, el programa **guarda el valor original**.
7. **Revertir:** desactivá el interruptor y aplicá de nuevo: restaura el valor exacto. Ojo: lo marcado con `!` desinstala o borra y **no se puede deshacer**.
8. **Perfiles:** `G` guarda lo que marcaste en un archivo; `I` lo importa (útil para dejar varias PC igual). También por línea de comandos con `-GuardarPerfil` / `-Perfil`.
9. **Buscar y filtrar:** `/` busca, `P` filtra por proyecto. `Q` o Esc sale.

> **La primera vez, probá sin riesgo:** corré el programa en una máquina virtual o en **Windows Sandbox** (usá `Prueba.wsb`, editando antes la ruta `HostFolder`) antes de tocar tu equipo real. Y acordate: los valores son los que escribe cada proyecto, no una recomendación; revisá cada ajuste.

## Programa de privacidad

Doble clic en `script\Privacidad.cmd`, o desde PowerShell:

```powershell
.\script\Privacidad.ps1                 # interfaz con interruptores; pide permisos de administrador (aviso de Windows)
.\script\Privacidad.ps1 -SinAdmin       # solo ver el estado, sin pedir permisos
.\script\Privacidad.ps1 -Listar         # estado de cada ajuste: Activo / Inactivo / Parcial / N/A
.\script\Privacidad.ps1 -Detalle <id>   # cada valor: actual y privado
.\script\Privacidad.ps1 -Exportar estado.csv
.\script\Privacidad.ps1 -Activar <id>   /  -Desactivar <id>   (acepta comodines; * = todos)
.\script\Privacidad.ps1 -GuardarPerfil mi-perfil.json   # guardar lo que está activo ahora como perfil
.\script\Privacidad.ps1 -Perfil mi-perfil.json         # aplicar un perfil guardado
.\script\Privacidad.ps1 -BuildSimulado 19045           # probar cómo se ve en Windows 10 sin cambiar de equipo
```

Las opciones (422 de privacidad, 90 de debloat de apps, 31 de interfaz, 15 de rendimiento, 8 de Windows Update, 6 de red, 19 de seguridad, 6 servicios opcionales, 6 de apps y programas, 9 de limpieza, 5 ajustes varios y 7 utilidades para el equipo) están agrupadas en 349 **temas**, y los temas en secciones (Recall, Ubicación, Copilot, ID de publicidad…): cuando varios proyectos hacen lo mismo, un solo interruptor los aplica a todos, y el tema se despliega para cambiar cada opción por separado.

Teclas: ↑/↓ RePág/AvPág Inicio/Fin moverse · **Espacio** cambiar el interruptor (sobre el título de una sección, marca o desmarca todos sus temas) · →/← o Enter desplegar/plegar el tema (sobre una sección, todos sus temas) · **A** aplicar lo marcado · **G/I** guardar/importar perfil · D detalle · `/` buscar · P filtrar por proyecto · R releer · Q salir. La pantalla aparece enseguida y el estado actual se completa en unos segundos.

Antes de cambiar un valor guarda el original en `%ProgramData%\PrivacidadWin\respaldo.json` (las claves borradas, como `.reg`), y desactivar el interruptor lo restaura. Los ajustes marcados con `!` desinstalan apps o componentes y eso no se deshace con el interruptor.

**Windows 10 y Windows 11.** El programa detecta la versión de Windows (lo muestra en el encabezado) y deshabilita las opciones exclusivas de Windows 11 cuando corre en Windows 10: aparecen como **"Solo Win11"**, no se pueden marcar y quedan fuera de `-Activar *`. Hoy son 16 (alinear la barra a la izquierda, botones de widgets y Chat, menú Inicio de W11, vista compacta, «Finalizar tarea», la marca de agua de «requisitos no cumplidos», y las de IA de W11: Copilot, Recall, IA en Edge/Chrome/Notepad/Paint, sugerencias al acoplar ventanas y los anuncios de Copilot 365). La clasificación sale del `min_version` que declaran los propios proyectos del catálogo, más una lista curada para las que el catálogo no marca. El resto de las opciones funciona igual en ambas versiones. Se puede probar el comportamiento de Windows 10 sin cambiar de equipo con `-BuildSimulado 19045`.

Las desinstalaciones van en dos secciones aparte: **"Desinstalar apps y componentes"** (quitas inocuas: Cortana, Sugerencias, Centro de opiniones…) y **"Desinstalar apps que usás a diario (riesgo medio, se reinstalan)"**, separada a propósito para que marcar toda la sección no te lleve puestas la Cámara, Correo y Calendario, Cross Device y OneSync. Todas se reinstalan desde la Store o desde Características opcionales.

La última sección, **"Utilidades y ajustes del equipo (no son de privacidad)"**, reúne cosas que mucha gente busca y no quiere ir a buscar por los menús: rutas largas (>260 caracteres), mostrar las extensiones de archivo, mostrar archivos ocultos, menú contextual clásico de Windows 10, historial del portapapeles (Win+V), activar Windows Sandbox y activar WSL (Subsistema de Windows para Linux). Todas se activan y se desactivan con el interruptor. La sincronización del portapapeles en la nube se desactiva en la sección de privacidad (tema "Portapapeles").

**Activar WSL** enciende las dos características de Windows que necesita (Subsistema de Windows para Linux y Plataforma de máquina virtual). Requiere virtualización activada en el BIOS/UEFI y reiniciar; después instalás una distribución con `wsl --install -d Ubuntu` o desde la Microsoft Store. Desactivar el interruptor vuelve a apagar esas características. El programa **no corre dentro de WSL** (es nativo de Windows: toca registro, servicios y tareas); esta opción solo lo instala.

**Perfiles (exportar e importar lo marcado).** Lo que marcás se puede guardar en un archivo y volver a cargar, en este equipo o en otro. En la interfaz, **G** guarda un perfil (las opciones marcadas) y **I** lo importa (marca esas opciones y desmarca el resto; después revisás y apretás **A** para aplicar). Por línea de comandos, `-GuardarPerfil mi-perfil.json` guarda lo que está activo ahora en el equipo y `-Perfil mi-perfil.json` aplica un perfil guardado. El perfil es un JSON con la lista de ids; al importarlo en otra versión de Windows, las opciones que no existen o que son exclusivas de Windows 11 se informan y se saltean (no rompen el resto).

El **debloat de apps** va en dos secciones, ambas opt-in (irreversibles, se reinstalan desde la Store): **"Debloat: apps de terceros y de Microsoft no esenciales"** (71 apps: Candy Crush, Facebook, Spotify, Bing, Zune, Xbox, Mapas, Solitario…) y **"Debloat: apps del sistema que quizás uses (riesgo medio)"** (19: Calculadora, Fotos, Paint, Store, Terminal, extensiones multimedia…). Las listas son curadas: las apps críticas del sistema (login, shell, runtimes, SmartScreen, Store de componentes) nunca se ofrecen.

Los **ajustes de interfaz** (Explorador, barra de tareas y escritorio) van en seis secciones, todos reversibles: **"Barra de tareas"** (alinear a la izquierda, ocultar Vista de tareas / widgets / Chat / búsqueda, segundos en el reloj, no combinar botones, "Finalizar tarea" en el clic derecho), **"Menú Inicio"** (más espacio para anclados), **"Explorador de archivos"** (abrir en "Este equipo", proceso separado por ventana, todas las carpetas en el panel, ruta completa en el título, casillas de selección, vista compacta, sin sufijo " - Acceso directo"), **"Escritorio e iconos"** (mostrar Este equipo / carpeta del usuario / Red / Panel de control, ocultar todos los iconos o la Papelera), **"Apariencia y efectos"** (modo oscuro, sin transparencias, color de acento en barras de título, sin animaciones) y **"Mouse y teclado"** (sin aceleración del mouse, Bloq Num al iniciar, sin avisos de Teclas especiales/de filtro). Todos son interruptores de registro: al activar se respalda el valor real y al desactivar se restaura exacto. El botón de widgets se oculta con una directiva del equipo (`Dsh\AllowNewsAndInterests`) porque en Windows 11 moderno el valor por usuario está bloqueado.

Los ajustes de **rendimiento y gaming** van en cuatro secciones, todos reversibles: **"Juegos (gaming)"** (Modo de juego, desactivar la grabación en segundo plano Game DVR, programación de GPU por hardware HAGS, prioridad alta del perfil de juegos, reservar menos CPU para el fondo), **"Energía y arranque"** (desactivar Power Throttling, desactivar el Inicio rápido, mostrar Hibernar en el menú), **"Memoria y servicios"** (desactivar SysMain/Superfetch y la indización de búsqueda WSearch, ambos servicios reversibles) y **"Capacidad de respuesta"** (efectos visuales al mejor rendimiento, menús sin retraso, cerrar servicios más rápido al apagar, sin retraso de apps de inicio, cerrar apps colgadas al apagar). Se evitaron los comandos `powercfg`/`bcdedit` y los hacks de un solo proyecto; cada opción es un interruptor de registro o de servicio que se respalda y se restaura exacto.

Los ajustes de **red** van en dos secciones, todos reversibles: **"Protocolos y servicios de red"** (preferir IPv4 sobre IPv6, desactivar LLMNR, desactivar el uso compartido de Windows Media Player, activar el cliente de NFS) y **"Rendimiento de red"** (desactivar la limitación de red / Network Throttling, liberar el ancho de banda reservado por QoS). El tema "red" del catálogo es en su mayoría bloqueos del archivo `hosts` (una sola vez, no son interruptores), duplicados de privacidad o cambios que rompen el indicador de conexión; por eso esta sección es acotada y solo trae lo que tiene sentido como interruptor reversible.

Los ajustes de **Windows Update** van en dos secciones, todos reversibles y pensados para *tomar control del update sin romperlo*: **"Actualizaciones de Windows"** (avisar antes de descargar/instalar, no reiniciar con la sesión iniciada, no incluir drivers, no actualizar a una versión nueva de Windows, no recibir compilaciones preview, desactivar el almacenamiento reservado) y **"Delivery Optimization y Store"** (no compartir actualizaciones con otras PC por P2P, no actualizar las apps de la Store automáticamente). Se evita a propósito apagar los servicios `wuauserv`/`UsoSvc`/`WaaSMedicSvc` (se auto-reparan y dejan el equipo sin parches de seguridad), las firmas de Defender (van en Seguridad) y los hacks de fechas de pausa.

Los **servicios opcionales** van en una sección (**"Servicios opcionales (apagá los que no uses)"**), todos reversibles: cola de impresión (Print Spooler), Fax, Bluetooth, servicios de sensores, Asistente de compatibilidad de programas (PcaSvc) y servidor SMB (compartir carpetas/impresoras). Se evitan los mega-paquetes de Atlas/playbook que apagan decenas de servicios de una, incluidos drivers de arranque (`BTHPORT`, `rdbss`, `srv2`…) que pueden impedir que Windows arranque.

Los ajustes de **seguridad** son **solo para endurecer o quitar componentes obsoletos**: no hay ni una sola opción que apague o debilite Defender, SmartScreen, el Firewall, VBS/Core Isolation ni UAC (el catálogo trae decenas de esas y quedaron todas afuera a propósito). Van en cinco secciones, todas reversibles: **"Cifrados y protocolos TLS/SSL"** (desactivar SSL 2.0/3.0, TLS 1.0/1.1, DTLS 1.0 y cifrados viejos RC4/DES/3DES/RC2/NULL), **"Red e inicio de sesión"** (desactivar SMBv1, no guardar hashes LM, usar solo NTLMv2, desactivar WinRM básico y la Asistencia remota), **"Acceso anónimo y credenciales"** (restringir el acceso anónimo a SAM/shares/named pipes, proteger LSASS con RunAsPPL), **"Mitigaciones y endurecimiento"** (AutoPlay/AutoRun off, SEHOP, DEP, Spectre/Meltdown, impedir instalaciones MSI elevadas, ARSO off, cámara de pantalla de bloqueo off) y **"Características obsoletas que podés quitar"** (PowerShell 2.0, cliente Telnet, cliente TFTP). Varias requieren reiniciar y algunas (TLS 1.0/1.1, solo-NTLMv2, RunAsPPL, Spectre) avisan de posibles efectos en equipos o apps muy viejos.

La sección **"Otros ajustes del sistema"** reúne lo reversible y útil que no encajaba en ningún tema: reloj del hardware en UTC (para arranque dual con Linux), reactivar la copia automática del registro (RegBack), mostrar los detalles técnicos en la pantalla azul (BSOD), permitir Windows 11 en hardware no compatible (omitir el chequeo de TPM/CPU) y desactivar la autocorrección y predicción de texto del sistema.

Los ajustes de **apps y programas** (de registro, no desinstalaciones) van en tres secciones, todos reversibles: **"OneDrive"** (desactivar la sincronización por directiva, quitar OneDrive del panel del Explorador), **"Microsoft Edge"** (quitar funciones agregadas: asistente de compras, Colecciones, Rewards, Follow, Discover/barra lateral, barra de búsqueda en el escritorio, aviso de inicio de sesión y Startup Boost; sin desinstalar Edge) y **"Apps y arranque"** (reabrir las ventanas del Explorador al reiniciar, mensajes detallados de inicio/apagado, quitar la marca de agua de «requisitos no cumplidos»).

La **limpieza y mantenimiento** es un caso aparte: no son interruptores sino **borrados de una sola vez**, así que usan un tipo de acción nuevo (`limpiar`). En la lista cada opción indica si **hay datos para limpiar** o está **vacía** (una comprobación barata, para que la lista no se trabe); el **tamaño exacto** (p. ej. «≈ 948 MB para limpiar») se calcula al abrir el **detalle** de la opción. Al ejecutarla borra el contenido de la carpeta; **no se puede deshacer**, por eso van marcadas como irreversibles (como el debloat de apps) y solo corren cuando las elegís a propósito. La lista es curada y segura: temporales del usuario y de Windows, Prefetch, caché de Windows Update y de Delivery Optimization, caché de miniaturas e iconos, volcados de error, la Papelera de reciclaje y el historial de archivos recientes. No toca perfiles de navegador, documentos ni datos de apps; los archivos en uso se saltean.

## Detalles de implementación y limitaciones conocidas

Cómo funciona el motor por dentro y qué tener en cuenta:

- **Respaldo y reversión.** Antes de tocar un valor se guarda el original en `%ProgramData%\PrivacidadWin\respaldo.json`. Al desactivar un interruptor se restaura exacto: si el valor no existía, se borra; y si la clave tampoco existía, se borra la clave vacía **y las claves padre que queden vacías**, sin tocar nunca una clave de primer nivel (p. ej. `SOFTWARE`) ni la raíz del hive. Las claves que se borran enteras (p. ej. apps *deprovisioned*) se exportan antes a un `.reg` en `…\PrivacidadWin\claves\`; ese archivo se elimina solo cuando la opción se revierte. **Si el respaldo `.reg` de una clave falla, el programa no la borra** (evita un borrado irreversible y avisa).
- **Tipos de registro.** Cada acción `reg` lleva su tipo (DWord/QWord/String/MultiString/Binary) y se respeta al escribir y al comparar. Cuando el catálogo de origen no trae tipo, el generador lo infiere: valor numérico → `DWord`, resto → `String` (así un valor que Windows espera como DWord no se escribe por error como texto).
- **Valores DWord sin signo.** Se leen y se comparan como enteros sin signo de 32 bits, así que valores como `0xFFFFFFFF` (p. ej. *Network Throttling*) hacen bien el ida y vuelta.
- **Claves protegidas por Windows.** Lo que ni el administrador puede cambiar se reintenta con el módulo opcional `TrustedInstaller.ps1` (si está, y con tu confirmación); si no, queda sin aplicar con un aviso claro, nunca con un error silencioso.
- **Detección de versión.** El build de Windows se lee una vez al inicio (o se fuerza con `-BuildSimulado`, que se conserva aunque el programa se reabra pidiendo permisos de administrador). Las opciones exclusivas de Windows 11 quedan como *Solo Win11* en Windows 10 y fuera del aplicar.

**Limitación conocida:** si dos opciones escriben **la misma clave con valores opuestos** y se activan las dos a la vez, el valor final depende del orden en que se aplican (la detección de "clave en uso" solo protege la reversión, no resuelve el conflicto). Hoy el único caso es el del **historial del portapapeles** (privacidad lo desactiva; la utilidad del equipo lo activa), y es intencional. Los chequeos del generador garantizan que no aparezcan conflictos nuevos de este tipo entre categorías.

## Créditos y fuentes

Este proyecto **no inventa** optimizaciones: **extrae y unifica** las que ya publicaron 15 proyectos de código abierto. El mérito de cada ajuste es de su proyecto de origen. Cada entrada del catálogo guarda de qué proyecto salió (campo `project`) y de qué archivo (`source_file`); en el programa la tecla **P** filtra por proyecto, y `catalogo/resumen.md` lista todas las opciones de cada uno.

| Proyecto | Licencia | Entradas | Qué aportó |
|---|---|---:|---|
| [privacy.sexy](https://github.com/undergroundwires/privacy.sexy) | AGPL-3.0 | 920 | Remoción de bloatware/apps, configuración de navegadores (Edge), privacidad/telemetría — el grueso del catálogo |
| [Atlas OS](https://github.com/Atlas-OS/Atlas) | GPL-3.0 | 356 | Tweaks de calidad de vida, interfaz y toggles generales |
| [Sophia Script for Windows](https://github.com/farag2/Sophia-Script-for-Windows) | MIT | 219 | UI y personalización, sistema, privacidad/telemetría |
| [Optimizer](https://github.com/hellzerg/optimizer) | GPL-3.0 | 129 | Activar/desactivar ajustes y servicios, presets, DNS |
| [Win11Debloat](https://github.com/Raphire/Win11Debloat) | MIT | 105 | Explorador, barra de tareas, Inicio/búsqueda, listas de apps |
| [BleachBit](https://github.com/bleachbit/bleachbit) | GPL-3.0 | 104 | Limpieza (temporales, cachés, navegadores) — base de la categoría Limpieza |
| [WinUtil (Chris Titus)](https://github.com/ChrisTitusTech/winutil) | MIT | 102 | Essential/Advanced tweaks, preferencias, telemetría |
| [BloatyNosy](https://github.com/builtbybel/bloatynosy) | MIT | 80 | Anuncios, experiencia, «walks» |
| [ThisIsWin11](https://github.com/builtbybel/ThisIsWin11) | MIT | 60 | Apps, privacidad, barra de tareas |
| [ReviOS (playbook)](https://github.com/meetrevision/playbook) | **CC BY-NC-SA 4.0** (no comercial) | 53 | Registro de sistema/explorador/misceláneos |
| [xd-AntiSpy](https://github.com/builtbybel/xd-AntiSpy) | MIT | 45 | Edge, anuncios, barra de tareas |
| [Debloat-Windows-10](https://github.com/W4RH4WK/Debloat-Windows-10) | Beer-Ware (Rev. 42) | 12 | Aportes puntuales |
| [Windows10Debloater](https://github.com/Sycnex/Windows10Debloater) | MIT | 3 | Aportes puntuales |
| [tiny11builder](https://github.com/ntdevlabs/tiny11builder) | **sin licencia** (todos los derechos reservados) | 3 | Aportes puntuales |
| [HoneCtrl](https://github.com/auraside/HoneCtrl) | no confirmada | 2 | Dos `.reg` de gaming |

Las licencias de arriba están **verificadas** (diciembre de 2026) y se mezclan entre sí de forma incompatible: copyleft fuerte (AGPL/GPL), una **no comercial** (CC BY-NC-SA) y una **sin licencia**. Por eso este repositorio **no puede ofrecerse bajo una sola licencia de código abierto**: se publica como **source-available, para uso personal y educativo, no comercial**, respetando la licencia de cada proyecto. Los detalles están en [`NOTICE.md`](NOTICE.md). Los valores de registro/servicios son hechos sobre Windows (no obra creativa); el texto de las descripciones y el código son de cada proyecto, no una recomendación propia.

## Estado y próximos pasos

Versión **0.9 (pre-1.0)**. Lo que hay hoy funciona y está probado de punta a punta (Windows 11 y Windows 10 simulado en Sandbox): las 11 categorías, el respaldo/reversión, los perfiles y la detección de versión. Todavía **no es 1.0** porque faltan funciones que quiero sumar:

- **Portal de instalación de programas:** instalar aplicaciones con `winget` desde la misma interfaz (el catálogo ya trae en `catalogo/extras.json` la lista de apps de WinUtil como base).
- Más adelante: perfiles "de fábrica" (presets tipo básico/estricto/gaming) y pulir los conflictos de valor documentados en las limitaciones.

Sugerencias y reportes son bienvenidos mientras el proyecto llega a 1.0.

## Consultar el grafo

```powershell
graphify query "GameDVR"                       # qué proyectos tocan Game DVR y cómo
graphify query "DiagTrack servicio" --budget 2000
graphify explain "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowTelemetry"
```

## Actualizar (cuando los proyectos publiquen cambios)

```powershell
.\herramientas\actualizar.ps1
```

Clona o actualiza los repos en `%TEMP%\optrepos` y vuelve a generar el catálogo, el consenso y el grafo. Solo lee los repos como datos; no ejecuta nada de ellos.

## Limitaciones

- **Sophia:** cada opción toma solo la rama de su variante dentro de la función (por ejemplo, `-Disable`). Lo que la función hace antes del `switch` se incluye en todas.
- **privacy.sexy:** 196 scripts no tocan el registro (borran archivos, desinstalan capacidades, etc.) y figuran solo en `commands`.
- **HoneCtrl:** hoy el repo distribuye un `.exe` compilado; solo se pudieron leer sus `.reg`.
- **Proyectos con extractor genérico** (ThisIsWin11, BloatyNosy, Debloat-Windows-10 y otros): se detectan las claves escritas literalmente en el código. Las que se arman con variables pueden faltar.
- **Valores:** son los que escribe cada proyecto, no una recomendación. Probá cada tweak en una VM antes de usarlo.
