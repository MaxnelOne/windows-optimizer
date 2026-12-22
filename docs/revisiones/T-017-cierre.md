# T-017, cierre: paquete 0.3.0

Zip `Optimizer-Rebuild-0.3.0.zip`, 2289018 bytes, SHA-256 `f453bbd0d13077b409d3360f00dc708a2e00d9d6240e295419873b0932b10674`,
del commit `759729c`. Revisé la diferencia desde la parte 3 y la pantalla nueva de P-46. Probé en memoria con el catálogo
real y la consola real, con teclas simuladas y el equipo simulado. No usé la VM. [C] = comprobado ejecutando. [L] = deducido
leyendo.

**Veredicto: apto. No hay bloqueantes. Queda un medio de B2 (M-01), que pide que la copia local desaparezca con el programa
abierto; conviene arreglarlo pronto.**

## El zip
- Contra el zip anterior (`5bb33221…`, de `93a6814`) solo cambia `LEEME.txt`. Ahora dice que lo que no se deshace o borra
  datos «lleva un aviso resaltado y se confirma escribiendo SI». Los otros 51 archivos son iguales byte a byte. [C]
- En el zip anterior, comparado con `93a6814`: los 50 archivos de `src/powershell` y `catalogo/` eran iguales al commit, y
  las fechas son las del commit, así que se puede rearmar igual. No encontré datos personales: ni cuentas, ni rutas de
  usuario, ni SID, ni correos. [C] La orquestadora ya lo comprobó también en el zip nuevo.
- `ui.json` ya no tiene texto de la tecla V ni de opciones avanzadas, y el código no usa claves sin texto. [C]

## La pantalla (P-46), con la salida real de la consola
- **Lista:** «¿Quitar Notas rápidas?» sale con `!! BORRA DATOS` y «¿Quitar Copilot para las cuentas nuevas?» con
  `!! NO SE DESHACE`. Una aplicación sin contenido propio, como «¿Quitar Noticias?», no lleva marca. La marca `!!` es ASCII:
  se ve aunque no haya colores. [C]
- **Detalle:** arriba de todo, «BORRA DATOS: al revertir vuelve vacía» o «ESTO NO SE PUEDE DESHACER», con el título del
  cambio, y después el riesgo. [C]
- **Confirmación:** lo peligroso va primero, en secciones aparte: «ESTO NO SE PUEDE DESHACER» y «BORRA DATOS…». Después
  viene el plan con su riesgo en cada cambio. [C]
- **Grupos:** probé los 26 grupos poniendo cada uno en Sí. Ninguno marca algo irreversible o que borre datos. Por ejemplo,
  «Aplicaciones de Microsoft» marca 17 de 22, «Aplicaciones de la Tienda» marca 0 de 8 y «Cuentas nuevas» marca 0 de 24, y
  cada uno avisa cuántas hay que marcar a mano. [C]
- **Confirmar:** con Notas rápidas en el plan, la S sola no aplica nada: no hay escrituras ni respaldo, y aparece el aviso
  de tecla. Escribiendo SI se aplica. [C]
- **Revertir después:** apliqué con SI Noticias, Notas rápidas y Copilot para las cuentas nuevas. Al revertir, las dos
  aplicaciones de la cuenta quedan `revertido` y vuelven a estar instaladas y en la imagen. Copilot de la imagen no se
  ofrece para revertir: la pantalla dice «No se puede deshacer: Quitar Copilot para las cuentas nuevas». Los respaldos
  quedan válidos. [C]
- B2 tiene pruebas de todo esto en `consola.Tests.ps1` y `equipo.Tests.ps1`. Las leí; no las corrí porque en esta PC no está
  Pester 5. Probé lo mismo por mi cuenta, con la consola.

## Hallazgo
### M-01 (medio, B2). Si la copia local desaparece con el programa abierto, se quita sin vuelta pidiendo solo la S
`Show-Plan` decide qué es peligroso con las detecciones de la lista (`$App.Detecciones`). `New-Entradas`, en cambio, vuelve
a leer el equipo. Supongamos que una aplicación reversible pierde su copia en la imagen después de que se armó la lista: la
desaprovisiona otro programa o una actualización. Con el interruptor encendido desde P-46, la entrada queda con estrategia
`ninguna`. En la confirmación no sale como irreversible, alcanza con la S, y la aplicación se quita sin poder volver.
[C: Noticias con copia en la lista, se le saca la copia antes de apretar A o en la confirmación; en los dos casos «pidió SI:
False», la entrada queda `aplicado ninguna` y la aplicación queda quitada.]
Es raro, pero es justo lo que P-46 quiere evitar. Arreglo de una línea: en `Show-Plan`, contar también como peligrosa toda
entrada `pendiente` con estrategia `ninguna`, o volver a calcular las detecciones antes de armar la confirmación.

## Lo que no miré
Nada en Windows real en esta tanda: el motor no cambió desde el 17/17 en la VM. Tampoco Copilot ni V-11 medidos, ni el
motor C#.
