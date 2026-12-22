# Windows Optimizer

**Un programa para ajustar Windows 11 que te dice exactamente qué cambia, de dónde salió cada cambio y cómo volver atrás.**

Cada opción es una pregunta de Sí o No: *¿Quitar la aceleración del mouse?*, *¿Desactivar Recall?*, *¿Mostrar las extensiones de los archivos?* Elegís, ves la lista completa de cambios y recién ahí confirmás.

> **Versión 0.2.0.** Es la primera versión de un programa **escrito de nuevo desde cero**: no comparte código, datos ni historial con las versiones 0.9 a 0.11 que estuvieron antes en este repositorio. Es una versión de prueba para **Windows 11 Pro de 64 bits**.

## Descargar y usar

### Con un comando

Abrí PowerShell (no como administrador) y pegá:

```powershell
irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1 | iex
```

Baja la versión publicada, comprueba que el archivo sea exactamente ese (si no coincide, no abre nada) y abre el programa, que pide permiso de administrador. No instala nada ni cambia la configuración de PowerShell.

Para probarlo sin cambiar nada:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1))) -Simular
```

Si lo pegás en una PowerShell abierta como administrador, el programa no puede saber cuál es tu cuenta y no muestra las opciones que cambian solo tu usuario: te lo avisa.

### Con el .zip

1. Bajá `Optimizer-Rebuild-0.2.0.zip` desde [Releases](../../releases/latest).
2. Descomprimilo entero en una carpeta. No lo abras desde adentro del `.zip`.
3. Doble clic en `Optimizador.cmd` y aceptá el permiso de administrador.

No se instala nada y no hace falta bajar nada más: usa el PowerShell que ya trae Windows.

### Probarlo sin cambiar nada, desde el .zip

Abrí una terminal en la carpeta y escribí:

```powershell
.\Optimizador.cmd -Simular
```

Se ve y se usa igual, pero no toca tu equipo ni pide permiso de administrador.

### Teclas

| Tecla | Qué hace |
|---|---|
| Arriba y abajo | Mover |
| Derecha e izquierda | Desplegar y plegar un grupo |
| Espacio | Cambiar entre Sí y No, en una opción o en un grupo entero |
| D | Detalle: el cambio exacto y sus fuentes |
| A | Ver la lista de cambios y aplicar |
| R | Revertir |
| V | Mostrar las opciones avanzadas, que no se pueden deshacer |
| O | Ver las opciones que no están disponibles en tu equipo |
| Esc | Volver o salir |

**Sí** hace lo que dice la pregunta. **No** significa que el programa no toca ese ajuste; no deshace algo que ya aplicaste. Para eso está Revertir.

## Qué trae la 0.2.0

**236 opciones, que hacen 299 cambios:** 277 de registro, 8 de servicios y 14 de tareas programadas.

| Tema | Opciones | Por ejemplo |
|---|---|---|
| Privacidad | 66 | Sugerencias y publicidad, telemetría, permisos de las aplicaciones, voz y escritura |
| Escritorio | 62 | Barra de tareas, menú Inicio, Explorador, ventanas, modo oscuro, búsqueda, widgets |
| Uso diario y rendimiento | 29 | Mouse, notificaciones, juegos, energía |
| Microsoft Edge | 22 | IA, ofertas y privacidad del navegador |
| Cuenta, nube y otros equipos | 22 | OneDrive, portapapeles, sincronización de ajustes |
| Actualizaciones y controladores | 13 | Desactivar Windows Update, entrega entre equipos, programas de los fabricantes |
| Seguridad | 13 | Reproducción automática, red y acceso remoto |
| Inteligencia artificial | 9 | Recall, Click to Do, Bloc de notas, Paint |

En la lista, al lado de cada Sí o No, una marca dice cómo está tu equipo: ✓ si la opción ya está aplicada, ◐ si lo está en parte. En la consola clásica de Windows se ven `+` y `~`.

**Desactivar Windows Update** es un grupo pensado para equipos que tienen que quedar sin actualizaciones. Tiene riesgo alto: Windows deja de recibir parches de seguridad. Lo que más frena las búsquedas es bloquear la conexión con Windows Update; las demás opciones del grupo, solas, no alcanzan. Al revertir esa opción, Windows vuelve a buscar recién después de reiniciar.

## Cómo cuida tu equipo

- **Primero respalda, después cambia.** Guarda el valor anterior de todo el plan antes de tocar nada. Si el respaldo falla, no cambia nada.
- **Revertir deja el valor que había.** Si no existía, lo borra. Si otro programa lo cambió después, te pregunta antes de pisarlo.
- **Se recupera de un corte.** Si se apaga la PC a mitad de camino, al volver a abrirlo te avisa y se puede revertir.
- **Lo que no se puede deshacer está oculto** hasta que actives las opciones avanzadas. Hoy es una sola: desactivar Recall, que borra las capturas guardadas.
- **No hay opciones para apagar Defender ni el firewall.** Algunas opciones quitan funciones útiles, como Encontrar mi dispositivo o el ingreso con huella: el programa lo avisa.

Los respaldos quedan en `C:\ProgramData\OptimizerRebuild\respaldos`. Si los borrás, el programa ya no puede deshacer esos cambios.

## De dónde sale cada opción

Los ajustes se tomaron como **hechos** (qué clave, qué valor) leyendo proyectos de código abierto, y se contrastaron con la documentación de Microsoft. No se copió código ni textos. Una opción entra si el cambio está en dos o más proyectos, o en uno solo y Microsoft lo documenta exactamente.

De los 277 cambios de registro, Microsoft documenta 173 de forma exacta. El detalle de cada opción (tecla D) dice qué respaldo tiene, con la dirección de Microsoft cuando la hay y el archivo y la línea de cada proyecto.

Proyectos con cambios en esta versión: [Atlas](https://github.com/Atlas-OS/Atlas), [BloatyNosy](https://github.com/builtbybel/Bloatynosy), [Debloat-Windows-10](https://github.com/W4RH4WK/Debloat-Windows-10), [Optimizer](https://github.com/hellzerg/optimizer), [privacy.sexy](https://github.com/undergroundwires/privacy.sexy), [ReviOS](https://github.com/meetrevision/playbook), [Sophia Script](https://github.com/farag2/Sophia-Script-for-Windows), [ThisIsWin11](https://github.com/builtbybel/ThisIsWin11), [tiny11builder](https://github.com/ntdevlabs/tiny11builder), [Win11Debloat](https://github.com/Raphire/Win11Debloat), [Windows10Debloater](https://github.com/Sycnex/Windows10Debloater), [WinUtil](https://github.com/ChrisTitusTech/winutil) y [xd-AntiSpy](https://github.com/builtbybel/xd-AntiSpy).

Este proyecto no está afiliado a ninguno de ellos ni a Microsoft.

## Qué se probó y qué no

**Probado:** en una máquina virtual con Windows 11 Enterprise, el motor aplicó juntos todos los cambios reversibles compatibles entre sí, incluidos servicios y tareas, los revirtió y todo quedó idéntico, también con cortes a mitad de camino. Una revisión aparte simuló miles de casos al azar, con cortes, sin perder ningún valor.

**Falta probar:**
- El uso prolongado en un Windows 11 Pro real.
- Que Windows Update quede apagado después de reiniciar, y que vuelva a buscar después de revertir y reiniciar.
- El efecto visible de cada opción. Está comprobado que el valor se escribe y se revierte, no que cada cambio se note. Las opciones que Microsoft no documenta pueden no tener efecto.

La primera vez, aplicá pocas opciones, mirá el resultado y probá revertirlas.

## Lo que viene

| Versión | Qué suma |
|---|---|
| 0.3 | Desinstalar aplicaciones preinstaladas (ahí va Copilot), características y comandos |
| 0.4 | Correcciones y cierre para Windows 11 Pro |
| 1.0.0 | Todas las ediciones de Windows 11, Windows 10 22H2 y Windows Server |
| Después | Interfaz gráfica en C# y otros idiomas |

## Para quien quiera mirar adentro

| Carpeta | Qué hay |
|---|---|
| [`src/powershell`](src/powershell) | El programa |
| [`catalogo`](catalogo) | Las opciones, sus textos y los esquemas que las validan |
| [`fuentes`](fuentes) | Qué se tomó de cada proyecto, qué se descartó y por qué |
| [`pruebas`](pruebas) | Validador, vectores, pruebas de PowerShell y laboratorio en máquina virtual |
| [`docs`](docs) | Requisitos, arquitectura, decisiones de diseño y revisiones |

El catálogo se valida con:

```powershell
python -m pip install -r herramientas/requirements.txt
python -I pruebas/esquema/correr.py
```

## Licencia

El programa se publica con [GPL-3.0-or-later](LICENSE) y los datos del catálogo con [CC0-1.0](catalogo/LICENCIA.md). Se distribuye sin ninguna garantía.
