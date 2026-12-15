# 0011. Plan de aplicación y de reversión

Estado: aceptado (T-004). Cierra H-11, parte de H-12 y N-02; incorpora P-17 y D-10. Aclarado en T-007 (ADR 0014).

## Contexto
Misma selección, dos motores: sin un orden escrito darían dos secuencias, dos respaldos y quizás dos
estados finales. Tampoco estaba dicho qué pasa con dependencias, conflictos, fallos a mitad de camino,
cortes de luz, ni qué hacer si al revertir alguien cambió lo mismo después. T-008 lo necesita.

## Decisión
**Armar el plan** (no escribe nada):
1. Se toman los átomos **visibles** (ADR 0006) de las características elegidas. Una característica
   oculta no aporta nada.
2. `depende_de` **arrastra**: las dependencias se agregan solas, también las indirectas. La interfaz
   muestra cuáles se agregaron y por qué.
3. Si dos átomos del plan están en `conflictos`, **no se puede confirmar**: la interfaz muestra el par y
   la persona elige.
4. Orden: primero las dependencias. Entre los que ya se pueden aplicar, va el menor según
   (`orden` del tema, id del tema, id de la característica, posición en la característica, id del átomo).
   Un átomo de varias características usa la primera. Los arrastrados van después de los elegidos,
   por id, salvo que alguien los necesite antes. Las cadenas se comparan por punto de código.

**Ejecutar**, en ese orden y con las dos fases del ADR 0007: primero se respalda el plan entero, después se
cambia.
- Un átomo `fallido` u `omitido` deja `omitido` con `DEPENDENCIA_FALLIDA` a los que dependen de él. **El
  resto continúa.** No hay vuelta atrás automática: al final se muestra el resultado y la persona decide.
- `ya_estaba_aplicado` cumple la dependencia, aunque él mismo dependa de uno que falló en la fase 2.
- **La excepción es el respaldo** (P-17): si no se puede guardar, no se empieza; si deja de poder guardarse a
  mitad del plan, se frena todo. Qué queda en cada caso: ADR 0007.
- Si algo cambió por fuera después de la captura, ese átomo no se toca: `omitido` con `MODIFICADO_ANTES`.
- Los `requiere` de lo que se escribió (`aplicado` o `fallido`) se juntan y se pide una sola vez el más
  fuerte: reiniciar > cerrar_sesion > reiniciar_explorer > nada.
- Cancelar termina el átomo en curso; los que faltaban quedan `omitido` con `CANCELADO` y el respaldo se
  cierra `incompleto`, también si era el último. Al cancelar o frenar, **todos** los que faltaban llevan ese
  motivo (`CANCELADO` o `RESPALDO_NO_DISPONIBLE`), también los que dependían de uno que falló. Los que ya habían
  quedado `omitido` en la fase 1 conservan el suyo.

**Sesión interrumpida.** Al abrir se busca **siempre** un respaldo `en_curso`, sin esperar un aviso del mutex (ADR
0007). Si hay uno y el mutex está libre, hubo un corte.
Por cada entrada `pendiente` se detecta el estado actual: si el cambio está, `aplicado`; si no está o no
se puede leer, `fallido` con `SESION_INTERRUMPIDA`, aunque no se haya llegado a escribir: no se puede
saber. El respaldo queda `incompleto` y se borra la reserva. **No se escribe nada en el sistema**; se
informa y se ofrece revertir. Las dos situaciones se pueden revertir. Si el cierre no se puede guardar, se
avisa y no se aplica ni se revierte hasta resolverlo.

**Revertir** un respaldo entero o algunas entradas, en orden inverso de `secuencia`. Si son de varios
respaldos, primero el más nuevo. Antes de empezar se comprueba que los respaldos se leen enteros y que hay
espacio; si no, la reversión no empieza (D-10, ADR 0007). Para cada una se compara, por tipo y bytes, el
estado **actual** con el que dejó el átomo (`tipo_dato` y `valor` de la entrada, codificados) y con el
previo (`crudo`):

| Estado actual | Qué se hace |
|---|---|
| igual al que dejó el átomo | se repone el previo |
| igual al previo | no hace falta escribir; se limpian las claves creadas y queda `revertido` |
| otro distinto | alguien lo cambió después: se pide confirmación. Sin ella, `omitido` con `MODIFICADO_DESPUES` |

Esto cubre también dos sesiones sobre el mismo valor: revertir la vieja antes que la nueva cae en la
tercera fila. Al revertir no se arrastran ni se bloquean dependencias: la interfaz avisa si queda
aplicado un átomo que dependía del revertido.

**Revertido por fuera (RF-10).** Se miran, en todos los respaldos, las entradas sobre **el mismo objetivo**
(`objetivo_resuelto` igual, sin distinguir mayúsculas), sin contar `ya_estaba_aplicado` ni `omitido`,
porque no escribieron. Un átomo está deshecho por fuera si la más reciente es **de ese átomo**, es
`aplicado`, no tiene un intento `revertido`, y la detección actual da `no_aplicado`. Así, volver a aplicar
no tapa el aviso, y no se avisa de lo que cambió el propio programa. Quedan afuera los `comando` con
`no_detectable` y `archivo / vaciar_carpeta`, que nunca se detectan como aplicados. Lo calcula el motor;
no se guarda.

Vectores: `plan.json`, `sesion.json`, `requiere.json`, `interrupcion.json`, `deshecho-por-fuera.json`, y para modificado
después, `ida-y-vuelta-registro.json`.

## Alternativas
- Que `depende_de` bloquee hasta que la persona elija la dependencia: traslada a quien usa el programa
  un detalle técnico. Descartado.
- Vuelta atrás automática si algo falla: deshace cambios que sí se querían. Descartado.
- Cortar la sesión en el primer fallo de un átomo: un servicio protegido impediría el resto. Descartado.
- RF-10 mirando solo la última entrada del propio átomo (versión anterior): no avisa después de volver a
  aplicar, y avisa de lo que el programa cambió con otro átomo (N-02). Descartado.
- Continuar sola una sesión interrumpida al abrir: escribe sin que nadie lo pida. Descartado.
- Orden por id: estable, pero no sigue lo que se ve en pantalla. Queda como último desempate.

## Consecuencias
- `secuencia` es el orden del plan y es igual en los dos motores.
- RF-11 (punto de restauración) va entre las dos fases, después de guardar el respaldo; su registro y qué hacer si
  falla se definen en T-011.
