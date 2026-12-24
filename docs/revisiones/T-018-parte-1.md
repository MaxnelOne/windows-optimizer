# T-018, parte 1: arreglo de M-01 y apertura rápida

Revisé el arreglo de M-01 (`9adf0b3`, en `claude/t-017-motor` @ `78594e9`) y la apertura rápida (`8be8f9d`, en
`claude/t-018-apertura` @ `2363c01`). Probé en memoria con el catálogo real, el equipo simulado y la consola con teclas
simuladas. No usé la VM. [C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: los dos están bien. La apertura da exactamente lo mismo que main, más rápido. Hay dos cuidados: la
apertura choca con main en `consola.ps1`, y una de las formas de resolver el choque rompe P-46 sin que se note (M-01).
Del arreglo de M-01 del cierre queda una ventana chica (B-01).**

## Hallazgos

### M-01 (medio, B, al integrar). Unir `claude/t-018-apertura` con main pide resolver tres choques en `consola.ps1`
La rama sale de `f0fb0c8`, de antes de P-46. `git merge-tree` da tres choques en `consola.ps1`. Hay que resolverlos así:
1. **`New-FilaNodo`:** el bucle nuevo, pero **manteniendo `peligro = $peligro`** en la tabla. Si se toma la línea de la
   apertura tal cual, las filas de grupo pierden `peligro`. Entonces el detalle del grupo ya no dice que lo irreversible y
   lo que borra datos se marcan uno por uno (`ui.grupo.sueltas`). A mí me pasó al unirla a mano, y lo vi recién al comparar
   las salidas: las pruebas que miran la lista no fallan por eso. [C]
2. **`New-VistaPrincipal`:** `$filas.Add(...)`, sin la línea de `tema_ocultas`. Si queda `$filas += ...` (main) con
   `$filas` como `List`, la lista se vuelve un arreglo y `ToArray()` falla.
3. **Pie:** el de main, sin el bloque de `avanzadas`. P-46 lo sacó y esos textos ya no existen.

Conviene que B lleve la rama sobre main y que corra las pruebas de consola, en especial la del grupo con algo peligroso.

### B-01 (bajo, B2). Del arreglo de M-01 del cierre queda una ventana: la copia desaparece con la confirmación abierta
`9adf0b3` arregla el caso en que la copia desaparece entre la lista y la confirmación. Con eso la sección aparece y pide SI.
[C: Noticias sin copia antes de apretar A → «pidió SI: True»; con la S sola no se aplica nada, con SI sí.]
Si la copia desaparece mientras la persona lee la confirmación, `Invoke-Aplicar` vuelve a armar las entradas. La entrada
sale con estrategia `ninguna` y se aplica con la S. [C: «pidió SI: False», `aplicado ninguna`.] La ventana es de segundos y
pide que otro programa desaprovisione justo en ese momento. Arreglo: pasarle a `Invoke-Aplicar` los ids que se
confirmaron como irreversibles. Si al volver a leer aparece otro con estrategia `ninguna`, se omite con
`MODIFICADO_ANTES`.

## Lo comprobado

### Mismo resultado, byte a byte
Uní la apertura con main en una copia, resolviendo los choques como dice M-01, y la comparé con main. Usé 12 equipos al azar
con el catálogo real: aplicaciones instaladas o no, con copia o sin ella, algunas características apagadas y un tercio del
registro ya aplicado. En cada uno guardé:
- el árbol: temas, nodos, partes, aplicadas y ocultas;
- todas las filas de la lista, con título, alerta, estado, marca, color y peligro;
- el detalle completo de cada fila, el pie y las acciones;
- el estado de las 243 opciones;
- lo que marca cada nodo puesto en Sí, con sus avisos;
- todos los textos del catálogo con marcadores, `{{`, `}}` y plurales.

La salida, de 2,5 MB, da **idéntica byte a byte** en PowerShell 5.1 y en 7. [C] Las sutilezas que miré [L]:
- un `foreach` sobre `$null` no corre, cuando una tubería corría una vez: todas las llamadas pasan arreglos, así que no
  cambia nada;
- `Select-Object -Unique` contra una tabla: los valores son siempre minúsculas;
- el reemplazo de marcadores sin evaluador: da lo mismo, incluso con `{{` y `}}`.

### Más rápido
Abrir y armar la lista principal, en los mismos 12 equipos: **47,4 s → 35,0 s en 5.1 (−26 %)** y **17,2 s → 9,9 s en 7
(−43 %)**. Por apertura, de 3,95 s a 2,9 s en 5.1. [C] Son tiempos de memoria en esta PC, no del equipo real.

### Arreglo de M-01 (`9adf0b3`)
Las entradas `pendiente` con estrategia `ninguna` cuentan como irreversibles en la sección y en la confirmación, aunque
la lista diga otra cosa. Si la lista decía irreversible y al volver a leer ya no lo es, sigue mostrándose como
irreversible: se equivoca para el lado seguro. [L] Después de aplicar con SI, revertir sigue bien: las aplicaciones de la
cuenta vuelven, la de la imagen figura como «No se puede deshacer» y los respaldos quedan válidos. [C]

## Lo que no miré
- `2363c01` (el índice de `Update-Restantes`), que viaja en la misma rama: va en la parte 2.
- La medición de Windows Update con reinicios del mismo commit.
- Nada en una VM.
