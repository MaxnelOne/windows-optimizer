# T-018, parte 2: integración de la apertura, índice de Update-Restantes y revisión por diferencias

Revisé `claude/t-018-motor` @ `286ec61`, que sale de main `c8fe43b`. En orden, trae:
- `b58159d`: M-01 del cierre;
- `5cd4f5b`: la apertura;
- `4e39625`: el índice de `Update-Restantes`;
- `d5e74b8` y `286ec61`: las pruebas en paralelo y la revisión por diferencias.

Todo lo probé en memoria; no usé las VM ni corrí la tanda. [C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: apto, sin hallazgos. El índice no queda viejo en ningún caso que encontré. La revisión por diferencias
detecta lo mismo que la entera.**

## Integración de la apertura (`5cd4f5b`)
Los tres choques están resueltos como pedí en la parte 1. Corrí la misma comparación de 12 equipos al azar con la salida
de main: da **idéntica byte a byte** en 5.1 (`8E693E98…`). [C]

## Índice de `Update-Restantes` (`4e39625`)
### Por qué no puede quedar viejo [L]
- Se arma de cero en cada `Invoke-Revertir`, a partir de lo recién leído del disco. Una reversión anterior, un corte o
  `Open-Sesion` no le dejan nada.
- Durante la reversión, las claves por borrar solo pueden **aparecer** en la entrada que se acaba de revertir, y esa se
  agrega al índice (`secuencia - 1`). `Update-Restantes` solo las achica o las saca.
- Que sobre una posición no cambia nada: se sigue preguntando `claves_restantes` entrada por entrada. Que falte sí
  cambiaría, y no hay otro lugar que las agregue.
- `secuencia - 1` coincide con la posición porque R-RSP-SECUENCIA se exige al leer. Un respaldo que no la cumple es
  ilegible y no entra en `$leidos`.
- Con varios respaldos sobre lo mismo, cada uno tiene su índice. `Update-Restantes` recorre todos los de `$leidos`, con el
  mismo orden de antes. Los índices que quedan colgados de `Sesion.Respaldos` no se vuelven a usar: la próxima reversión
  arma `$leidos` nuevos.

### Comparación al azar, código viejo contra nuevo [C]
Armé dos copias de `286ec61`, iguales salvo por `operaciones.ps1`: una con la de antes del índice (`5cd4f5b`) y otra con
la nueva. Las corrí con las mismas semillas sobre 6 claves anidadas y 18 átomos que crean claves y valores. Cada caso:
- aplica de 1 a 3 planes al azar, así que hay **varios respaldos sobre las mismas claves**;
- siembra valores ajenos en claves que creó el programa, para que al revertir queden claves por borrar;
- hace 6 reversiones con selecciones al azar: respaldos enteros o algunas secuencias.

En cada reversión, al azar:
- se sacan valores ajenos, así las claves que quedaron por borrar ya se pueden borrar;
- a veces se vuelve a abrir la sesión y a veces se reusa, con los índices todavía colgados;
- puede haber una cancelación, falta de lugar o un **corte del proceso a mitad de la reversión** en cualquier paso,
  seguido de un reintento.

Después de cada reversión anoté el registro entero, todos los archivos del disco con su JSON y el resultado de cada
intento. Lo pasé además por `Get-MalEnGuardados` con la revisión completa.

| | |
|---|---|
| Casos | 300 (4 semillas × 75) |
| Reversiones | 1800, con 154 cortes, 209 frenadas y 119 canceladas |
| Entradas con claves por borrar después de cada reversión | 4517 |
| Respaldos mal guardados | 0 |
| Diferencias entre viejo y nuevo | **0 renglones** (4 salidas de 2 a 3 MB) |

## Revisión por diferencias (`286ec61`) y pruebas en paralelo (`d5e74b8`)
- **Recordar por SID y entrada es seguro.** Las tres funciones `Errores` dependen solo de la entrada y del SID:
  `Get-ErroresRegistro`, `Get-ErroresEquipo` y la vacía. No leen el documento ni el estado del módulo, y
  `AccionesMotor` es fija. La clave es el JSON compacto entero, así que dos entradas distintas no pueden compartir
  resultado. El esquema y las reglas del documento se siguen revisando enteros. [L]
- **Instalar y sacar el recordatorio:** `tarea_programada` es un `Clone()` de `servicio`. No comparten tabla, así que
  nada se envuelve dos veces. El `finally` repone las originales aunque la revisión falle. [L]
- **La prueba de cortes.Tests:** con cuatro respaldos mal guardados, las dos formas encuentran lo mismo. Cubre lo que
  podía fallar: una entrada que cambia, otra que no debía cambiar, el estado y el SID con las entradas iguales. [L]
- **Partir `sesion.json` por caso:** cada caso va en su propio It, y cada It comprueba `total = 1`. Un caso que no se
  encuentra falla, no pasa vacío. `-Aparte` con varias expresiones le da una parte a cada una y reparte el resto. [L]
- Que la tanda final vaya con `-RevisionCompleta` está bien. Las pruebas no las corrí: B corre la tanda.

## Lo que no miré
El tiempo real de revertir con el índice (B dice que eran 8,8 s con 333 entradas en 5.1). El ensayo de Windows Update con
reinicios. Nada en una VM.
