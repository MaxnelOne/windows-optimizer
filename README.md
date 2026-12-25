# Windows Optimizer

**Un programa para ajustar Windows 11 que te dice exactamente qué cambia, de dónde salió cada cambio y cómo volver atrás.**

Cada ajuste muestra cómo está ahora en tu equipo y se puede activar o desactivar: la aceleración del mouse, Recall, las extensiones de los archivos. Elegís, ves la lista completa de cambios y recién ahí confirmás.

> **Versión 0.5.0.** Es un programa **escrito de nuevo desde cero**: no comparte código, datos ni historial con las versiones 0.9 a 0.11 que estuvieron antes en este repositorio. Es una versión de prueba para **Windows 11 Pro de 64 bits**.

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

1. Bajá `Optimizer-Rebuild-0.5.0.zip` desde [Releases](../../releases/latest).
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
| Espacio | Cambiar el valor de un ajuste o elegir una acción. Si el ajuste tiene más de dos valores (▾), abre la lista |
| Enter | Ver los valores de un ajuste |
| D | Detalle: el cambio exacto y sus fuentes |
| A | Ver la lista de cambios y aplicar |
| R | Revertir |
| O | Ver las opciones que no están disponibles en tu equipo |
| Esc | Volver o salir |

La columna **Ahora** dice cómo está tu equipo y **Al aplicar**, cómo va a quedar. Lo que no elegís, el programa no lo toca.

Desactivar no es lo mismo que revertir. **Desactivar** pone el ajuste en ese valor, aunque nunca hayas usado el programa. **Revertir** repone lo que había justo antes de un cambio hecho con el programa.

## Qué trae la 0.5.0

Las opciones de la 0.4.0, con otra forma de usarlas:

- **Activar y desactivar.** 234 ajustes van en los dos sentidos. Antes eran preguntas de Sí o No y la única vuelta era Revertir.
- **El estado actual a la vista.** Si el valor no está escrito dice "Sin configurar"; si no es ninguno de los que ofrece, "Otro valor"; y si no lo puede leer, "No se pudo leer". No adivina.
- **Desplegables.** 7 de esos ajustes tienen más de dos valores, como la búsqueda de la barra de tareas: oculta, solo icono o cuadro de búsqueda.
- **Volver a como viene Windows.** El valor que trae Windows está marcado con un asterisco.
- **64 acciones** siguen con un solo sentido, casi todas para quitar aplicaciones.
- **Revierte lo que hayas aplicado con la 0.1, la 0.2, la 0.3 o la 0.4.**

**298 opciones: 234 ajustes y 64 acciones.** Son 405 cambios (278 de registro, 96 de aplicaciones, 14 de tareas programadas, 8 de servicios, 8 de componentes de Windows y 1 comando) y otros 306 para el sentido contrario o los demás valores. La 0.4.0 contaba 299 porque "solo icono" de la búsqueda era una opción aparte.

| Tema | Opciones | Por ejemplo |
|---|---|---|
| Privacidad | 66 | Sugerencias y publicidad, telemetría, permisos de las aplicaciones, voz y escritura |
| Escritorio | 61 | Barra de tareas, menú Inicio, Explorador, ventanas, modo oscuro, búsqueda, widgets |
| Aplicaciones y componentes | 60 | Clipchamp, el nuevo Outlook, Xbox, Solitaire, widgets, SMB Direct |
| Uso diario y rendimiento | 30 | Mouse, notificaciones, juegos, energía, hibernación |
| Microsoft Edge | 22 | IA, ofertas y privacidad del navegador |
| Cuenta, nube y otros equipos | 22 | OneDrive, portapapeles, sincronización de ajustes |
| Actualizaciones y controladores | 13 | Desactivar Windows Update, entrega entre equipos, programas de los fabricantes |
| Seguridad | 13 | Reproducción automática, red y acceso remoto |
| Inteligencia artificial | 11 | Copilot, Recall, Click to Do, Bloc de notas, Paint |

### Aplicaciones

Hay tres casos, y la lista los separa:

- **Aplicaciones de Microsoft que vuelven sin internet.** Se quitan de tu cuenta. Al revertir vuelven desde la copia que guarda Windows, pero **vacías**: lo que tenían guardado en el equipo se borra. Por ejemplo, las notas de Notas rápidas que no estén sincronizadas.
- **Aplicaciones que vuelven solo desde la Tienda.** Windows no guarda copia, así que el programa no las puede devolver. Copilot suele ser una de ellas.
- **Quitarlas para las cuentas nuevas.** Windows deja de instalarlas en las cuentas que se creen después. Borra la copia guardada, así que no se puede deshacer. Si también quitás esa aplicación de tu cuenta, el programa ya no la puede devolver.

Desactivar SMB Direct o Carpetas de trabajo se puede revertir, pero recién después de reiniciar: el programa te lo avisa.

### Windows Update

**Desactivar Windows Update** es un grupo pensado para equipos que tienen que quedar sin actualizaciones. Tiene riesgo alto: Windows deja de recibir parches de seguridad. Lo que frena las búsquedas es bloquear la conexión con Windows Update; las demás opciones del grupo, solas, no alcanzan. Windows vuelve a habilitar uno de sus servicios a los pocos minutos de arrancar, así que es normal que ese ajuste no figure como lo dejaste. Después de revertir hay que reiniciar para que vuelva a buscar.

## Cómo cuida tu equipo

- **Primero respalda, después cambia.** Guarda el valor anterior de todo el plan antes de tocar nada. Si el respaldo falla, no cambia nada.
- **Revertir deja el valor que había.** Si no existía, lo borra. Si otro programa lo cambió después, te pregunta antes de pisarlo.
- **Se recupera de un corte.** Si se apaga la PC a mitad de camino, al volver a abrirlo te avisa y se puede revertir.
- **Lo que no se puede deshacer o borra datos está muy resaltado,** en la lista, en el detalle y antes de confirmar. Elegir un grupo entero no incluye esas opciones: se eligen una por una.
- **No hay opciones para apagar Defender ni el firewall.** Algunas opciones quitan funciones útiles, como Encontrar mi dispositivo o el ingreso con huella: el programa lo avisa.

Los respaldos quedan en `C:\ProgramData\OptimizerRebuild\respaldos`. Si los borrás, el programa ya no puede deshacer esos cambios.

## De dónde sale cada opción

Los ajustes se tomaron como **hechos** (qué clave, qué valor) leyendo proyectos de código abierto, y se contrastaron con la documentación de Microsoft. No se copió código ni textos. Una opción entra si el cambio está en dos o más proyectos, o en uno solo y Microsoft lo documenta exactamente.

De los 278 cambios de registro principales, Microsoft documenta 174 de forma exacta. Los 306 del sentido contrario salen de lo que documenta Microsoft o de lo medido en un Windows recién instalado. Los nombres de las aplicaciones y los componentes salen de los proyectos. El detalle de cada opción (tecla D) dice qué respaldo tiene, con la dirección de Microsoft cuando la hay y el archivo y la línea de cada proyecto.

Proyectos con cambios en esta versión: [Atlas](https://github.com/Atlas-OS/Atlas), [BloatyNosy](https://github.com/builtbybel/Bloatynosy), [Debloat-Windows-10](https://github.com/W4RH4WK/Debloat-Windows-10), [Optimizer](https://github.com/hellzerg/optimizer), [privacy.sexy](https://github.com/undergroundwires/privacy.sexy), [ReviOS](https://github.com/meetrevision/playbook), [Sophia Script](https://github.com/farag2/Sophia-Script-for-Windows), [ThisIsWin11](https://github.com/builtbybel/ThisIsWin11), [tiny11builder](https://github.com/ntdevlabs/tiny11builder), [Win11Debloat](https://github.com/Raphire/Win11Debloat), [Windows10Debloater](https://github.com/Sycnex/Windows10Debloater), [WinUtil](https://github.com/ChrisTitusTech/winutil) y [xd-AntiSpy](https://github.com/builtbybel/xd-AntiSpy).

Este proyecto no está afiliado a ninguno de ellos ni a Microsoft.

## Qué se probó y qué no

**Probado en máquinas virtuales:**
- **Activar y desactivar,** en Windows 11 Pro: 232 de los 234 ajustes se pusieron en cada uno de sus valores y volvieron, y todo quedó como al principio. De otro, la animación del primer inicio de sesión, solo se probó activarlo. Una muestra se comprobó también después de reiniciar. El que falta es PowerShell 2, que esa versión de Windows ya no trae.
- **Respaldos de la 0.1, la 0.2, la 0.3 y la 0.4,** en Windows 11 Pro: esta versión los revirtió.
- **Aplicaciones y componentes,** en Windows 11 Pro: se quitaron 22 aplicaciones y 3 componentes y volvieron al revertir, también con cortes a mitad de camino. SMB Direct y Carpetas de trabajo volvieron después de reiniciar.
- **Copilot,** en Windows 11 Pro: el programa lo quita. Volvió con internet; sin internet, no.
- **Windows Update,** en Windows 11 Pro: con el grupo entero aplicado no pudo buscar actualizaciones, tampoco después de reiniciar. Al revertir y reiniciar volvió a buscar.
- **Registro, servicios y tareas,** en Windows 11 Enterprise: se aplicaron juntos todos los cambios reversibles compatibles entre sí, se revirtieron y todo quedó idéntico.

**Falta probar:**
- El uso prolongado en un Windows 11 Pro real.
- Que Windows Update siga sin buscar durante días. La prueba miró los primeros minutos después de reiniciar.
- Que Defender se actualice solo con Windows Update apagado: no está probado por completo. En una prueba que se cortó a las 7 horas y media no lo había hecho. Pidiéndoselo a mano, funcionó.
- Desactivar la hibernación: las máquinas virtuales no pueden hibernar.
- Las aplicaciones que la versión probada de Windows no trae, como Películas y TV o Microsoft Family.
- El efecto visible de cada opción. Está comprobado que el valor se escribe y se revierte, no que cada cambio se note. Las opciones que Microsoft no documenta pueden no tener efecto.

La primera vez, aplicá pocas opciones, mirá el resultado y probá revertirlas.

## Lo que viene

| Versión | Qué suma |
|---|---|
| 0.6 y 0.7 | Más opciones, probadas una por una |
| 0.8 | Modo superadministrador |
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
