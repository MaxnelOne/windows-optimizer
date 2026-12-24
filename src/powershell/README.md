# Motor PowerShell

Lee el catálogo, muestra las opciones compatibles, las aplica con respaldo y las revierte. Anda en Windows
PowerShell 5.1 y en PowerShell 7. Conoce los tipos `registro` (sin `eliminar_clave`), `servicio` y `tarea_programada`
(ADR 0019), y `appx`, `caracteristica_opcional`, `capacidad` y `comando` (ADR 0021). Aplicaciones, características y
capacidades las maneja un proceso hijo de Windows PowerShell 5.1 de 64 bits (Appx y DISM): cada lista se le pide a
Windows una vez y vale hasta el próximo cambio.

## Abrirlo

En simulación: lee el equipo, muestra lo que haría y no cambia nada. No pide administrador.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File src\powershell\Optimizador.ps1 -Simular
```

De verdad: doble clic en `Optimizador.cmd`. Pide administrador y aplica los cambios a la cuenta que lo abrió.

Si se abre desde otra aplicación, Windows puede darle una copia privada del registro. El programa lo comprueba al abrir
y después de cada cambio: si lo que ve no es lo que tiene Windows, no aplica ni revierte. Con `-Simular` solo avisa.

## Usarlo

Todo se maneja con teclas sueltas. Abajo de cada pantalla están las que valen ahí.

| Tecla | Qué hace |
|---|---|
| Arriba, Abajo, RePág, AvPág, Inicio, Fin | mueven el cursor |
| Derecha, Izquierda | despliega y pliega un grupo; Izquierda sobre una parte vuelve a su grupo |
| Espacio | cambia entre Sí y No una opción, o un grupo entero (`[Parte]`: algunas en Sí). Con No, el programa no toca ese ajuste |
| A | muestra lo que se va a hacer con lo que está en Sí. Todavía no cambia nada |
| S | confirma, en la pantalla que muestra los cambios. Ni A ni Espacio confirman. Si hay algo de eso (ver abajo), en lugar de S se escribe SI |
| D | muestra entero el detalle de la opción |
| R | elige respaldos y cambios para revertir. Enter pasa a la pantalla siguiente |
| T | pone todo en Sí o todo en No, al revertir |
| O | muestra las opciones que no se pueden usar acá, si hay |
| Esc | vuelve. En la lista principal, sale. Mientras trabaja, cancela |

Lo que no se puede deshacer, lo reversible que borra datos (al revertir vuelve vacío) y lo que al revertir vuelve pero
no deshace lo que hizo (`reversion.no_vuelve`, ADR 0022) están siempre a la vista, con
`!!` delante de su alerta. En el detalle y en la confirmación van aparte, arriba de todo. Poner un grupo entero en Sí no
los marca: se marcan uno por uno. Nunca vienen en Sí.

Necesita una ventana de al menos 61 columnas y 20 renglones. Con la entrada o la salida redirigida, o en ISE, lo
avisa y sale con 1.

## Cómo está armado

| Parte | Qué hace |
|---|---|
| `Optimizador.ps1`, `Optimizador.cmd` | abren el programa |
| `interfaz/consola.ps1` | las pantallas y en qué orden van. Todo texto sale de una clave `ui.*`, `error.*` o del catálogo |
| `interfaz/lista.ps1` | la lista: qué cambia con cada tecla (`Get-Paso`) y cómo se ve (`Get-Cuadro`), sin tocar la consola |
| `interfaz/detalle.ps1` | la página de detalle de una opción: qué cambia, qué pasa al revertir y sus fuentes (RF-20) |
| `interfaz/elevacion.ps1` | pasa a administrador: corre una copia comprobada en una carpeta que solo tocan los administradores, y la borra al cargar |
| `interfaz/salida.ps1`, `interfaz/Dibujo.cs` | la consola de verdad: leer teclas y escribir renglones |
| `motor/` | la lógica: catálogo, filtro, plan, registro, respaldo, aplicar y revertir |
| `motor/arbol.ps1` | los grupos que muestra la lista, en qué orden van las opciones y qué más cambia al poner una en Sí o en No (ADR 0017 y 0018) |
| `motor/lectura.ps1` | confirma cada cambio con una lectura de otro proceso, por WMI (ADR 0016). Arriba del archivo dice qué tipos no puede comparar |
| `motor/sistema.ps1` | arma el equipo, real o simulado, que usa la lógica |
| `nativo/Datos.cs` | JSON canónico y validador de esquemas |
| `nativo/Sistema.cs` | lo único que escribe en el registro y en el disco |
| `nativo/Simulado.cs` | registro y disco en memoria, para la simulación y las pruebas |

Lo que el contrato no termina de definir está en [PENDIENTES-CONTRATO.md](PENDIENTES-CONTRATO.md).

## Probarlo

Todas las pruebas, en las dos versiones de PowerShell. No escriben en el registro ni en el sistema.
Incluyen abrir el programa en una consola oculta, con `-Simular`, y manejarlo con teclas de verdad:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\pester\correr.ps1
```

Aplicar y revertir de verdad, dentro de la VM del laboratorio:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\ida-y-vuelta.ps1 -Incluir src\powershell,catalogo,pruebas\pester
```

Con `pruebas\pester\vm\aislado.ps1` en lugar de ese archivo, prueba el motor adentro de una aplicación empaquetada y el
programa con un módulo falso en Documentos.
