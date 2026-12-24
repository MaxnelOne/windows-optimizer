# T-018, parte 3: borrador del contrato 1.4.0 (ADR 0022)

Revisé `cf67fe1` (rama `claude/t-018-contrato-1-4-0`) antes de que B2 avance. Miré el ADR 0022, los esquemas, `referencia.py`,
`semantica.py` y `vectores.py`. No volví a correr `correr.py`: A lo dio OK. [C] = comprobado ejecutando. [L] = deducido
leyendo.

**Veredicto: se puede seguir, con dos arreglos chicos de A antes de que B2 implemente. Ninguno cambia el diseño:**
- **M-01:** la referencia se rompe con una aplicación que no se puede leer.
- **M-02:** que sea MENOR está bien, pero contradice la definición del ADR 0008 tal como está escrita.

## Hallazgos

### M-01 (medio, A). Una aplicación que no se puede leer rompe la referencia, o sale «aplicado»
`capturar_equipo` pregunta «ni instalada ni aprovisionada» **antes** de mirar `falla`. [C, con la referencia de `cf67fe1`]
- `{falla: ilegible}` da `KeyError: 'instalado'`.
- `{falla: ilegible, instalado: false, aprovisionado: false}` da `aplicado`. Antes daba `None`, que es
  `CAPTURA_IMPOSIBLE`.

Ningún vector tiene una aplicación ilegible, así que `correr.py` no lo ve. Si B2 copia ese orden, un
`Get-AppxPackage` que falla se muestra como hecho, cuando tendría que salir `desconocido`. El arreglo es mirar
`falla == 'ilegible'` primero y agregar el vector `app-ilegible` en detección y en sesión. Conviene hacerlo ahora: después
el vector queda congelado y hay que tocar los dos motores.

### M-02 (medio, A). Que sea MENOR se sostiene, pero el ADR 0008 dice otra cosa: hay que enmendarlo
`appx` y `caracteristica_opcional` se cerraron en 1.3.0. El ADR 0008 llama MAYOR a todo lo que «cambia el significado de algo
(… semántica de un tipo …)», y define MENOR como «solo agrega». El 1.4.0 cambia la semántica de esos dos tipos:
- una aplicación ausente pasa de `OBJETIVO_INEXISTENTE` a `ya_estaba_aplicado`;
- entre fases, la comparación es parcial;
- `REINICIO_PENDIENTE` al aplicar pasa de `fallido` a `omitido`.

Subir a 2.0.0 sería peor: la 0.3 rechazaría el catálogo y los respaldos nuevos. Así que la decisión de A está bien, pero
hoy queda como excepción sin regla, y el motor C# va a implementar contra el texto del 0008. Propongo que el ADR 0022
enmiende el 0008 con el criterio. Un cambio de comportamiento en un tipo cerrado es MENOR si se cumplen las tres:
1. ningún documento válido deja de serlo;
2. un motor anterior, frente al catálogo nuevo, nunca hace algo distinto del nuevo: a lo sumo oculta u omite;
3. los respaldos de cada uno se leen y se revierten igual en el otro.

Comprobé que el 1.4.0 cumple las tres:
1. El esquema de respaldo solo cambia `x-version`. El de átomo agrega un campo opcional. [L]
2. El motor de la 0.3 (main), con el catálogo de `cf67fe1`, no entiende exactamente 7 átomos de 405: los seis `datos` y
   la directiva `efecto`. Los oculta con `MOTOR`. [C] Con una aplicación ausente la oculta. Con las dos acciones en el
   mismo plan, omite la segunda con `MODIFICADO_ANTES`. Con `REINICIO_PENDIENTE` no toca nada. En ningún caso hace más
   que el motor nuevo. [L]
3. Un respaldo 1.4 tiene entradas `ya_estaba_aplicado` con `{instalado: false, aprovisionado: false}` y `desinstalar`
   con estrategia `ninguna` y copia en la imagen. Las dos son válidas en 1.3, porque ninguna regla ata `ninguna` a
   `aprovisionado`, y ninguna de las dos se revierte. Un respaldo 1.3 con una `desinstalar` cuya aplicación ya no está
   en ningún lado da `FUENTE_NO_DISPONIBLE` con las dos referencias, con o sin `confirma`. [L]

### B-01 (bajo, A, se puede aceptar). Si `desaprovisionar` no llega a correr, la desinstalación igual queda sin reversión
`sin_copia` sale de los **átomos** del plan, no de lo que efectivamente se va a hacer. Si `desaprovisionar` queda omitida
(captura imposible, conflicto), falla, o la reversión se corta o se cancela antes, la `desinstalar` ya se aplicó con
estrategia `ninguna`. La copia sigue en la imagen, pero el respaldo no la vuelve a instalar. La persona había confirmado
con SI algo que no se deshace, así que no la engaña: solo pierde una vuelta que tenía. Para achicarlo, `sin_copia` puede
salir de las entradas `desaprovisionar` que quedaron `pendiente`. El corte a mitad no tiene arreglo barato; lo dejaría
escrito en Consecuencias.

## Lo que pidió A en especial

### La comparación parcial entre fases no deja pasar nada peligroso [L]
Solo se relaja en entradas `appx` con estrategia `ninguna`, que ya se confirmaron como irreversibles. Son tres casos:
- **Irreversible por catálogo (para las cuentas nuevas):** mira solo `aprovisionado`. Lo que se ignora (`instalado`) no
  cambia lo que hace.
- **`sin_copia_local`:** si la copia vuelve entre fases, se quita igual sin reversión. Pierde una vuelta posible, pero no
  hace nada que la persona no haya confirmado.
- **Mismo plan:** mira solo `instalado`. Anda en cualquier orden.

La dirección peligrosa es otra: una entrada que se preparó reversible, cuya copia desaparece entre fases. Esa sigue
comparando todo y da `MODIFICADO_ANTES`, así que no se quita sin vuelta. Del lado de la interfaz, la confirmación ya
cuenta como irreversible toda entrada `pendiente` con `ninguna` (arreglo de M-01 del cierre), y eso cubre el caso del
mismo plan. Que la copia desaparezca con la confirmación abierta lo resuelve el motor (B-01 de la parte 1), no el
contrato.

### El resto [L]
- **`no_vuelve` dentro de `reversion`** está bien elegido: es campo crítico, así que la 0.3 oculta en vez de mostrar sin
  aviso. Que valga también en un átomo `registro` (la directiva) es una adición opcional y no toca lo congelado.
  R-REV-NO-VUELVE (esquema) y R-REV-NO-VUELVE-RIESGO (semántica) cierran las dos combinaciones sin sentido. Bajar los
  siete a `medio` separa por fin «borra datos» de `alto`. B2 tiene que dejar de deducirlo del riesgo y del tipo.
- **Revertir con la aplicación ausente:** el cambio de `revertir_equipo` (AUSENTE ya no es posible para `appx`) sigue
  dando `FUENTE_NO_DISPONIBLE` por el camino de `cumple`. Coincide con lo que dice el ADR.
- **B-02 a:** está bien que quede `omitido`, porque no se tocó nada. Hoy no hay átomos `habilitar`, así que el costo es
  cero.
- **B-03 afuera:** lo acepto. Lo que queda está bien dicho en el ADR: la persona puede ver «reiniciá» más de una vez, y la
  entrada sigue para revertir.

## Lo que no miré
Los 4165 casos de vectores uno por uno. Los textos nuevos de `ui.json`. Las mutaciones de `motores_equivocados`. Nada en
una VM.

## Cierre: arreglos de A en `fd27ce5`
Los tres hallazgos quedan cerrados. **El contrato 1.4.0 está listo para que B2 lo implemente.**
- **M-01:** `capturar_equipo` mira primero si la lectura falló. Lo probé con la referencia de `fd27ce5`: una aplicación
  ilegible da `None` (`CAPTURA_IMPOSIBLE`), con o sin `instalado` y `aprovisionado`. Una ausente da `aplicado`, y una con
  `acceso_denegado` (que falla al escribir) se sigue leyendo bien. Hay vectores `app-ilegible` en detección y en sesión, y
  una mutación nueva. [C]
- **M-02:** el ADR 0022 trae las tres condiciones como enmienda, y el 0008 apunta a ellas desde la definición de MENOR. [L]
- **B-01:** la `desinstalar` queda sin reversión solo si la `desaprovisionar` quedó `pendiente` en `preparar`. La
  referencia lo resuelve preparando dos veces; el resultado es el mismo que hacerlo en un solo paso. Lo que no corre
  después de `preparar` queda dicho en Consecuencias. Que no haya vector de la `desaprovisionar` omitida está bien: con el
  mismo paquete, lo que la omite también omite la `desinstalar`. [L]
