# 0011. Plan de aplicación y de reversión

Estado: aceptado (T-004). Cierra H-11 y parte de H-12.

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

**Ejecutar**, en ese orden, con el ciclo del ADR 0007:
- Un átomo `fallido` u `omitido` deja `omitido` con `DEPENDENCIA_FALLIDA` a los que dependen de él. **El
  resto continúa.** No hay vuelta atrás automática: al final se muestra el resultado y la persona decide.
- `ya_estaba_aplicado` cumple la dependencia.
- Los `requiere` se juntan y se pide una sola vez el más fuerte: reiniciar > cerrar_sesion >
  reiniciar_explorer > nada.
- Cancelar termina el átomo en curso y cierra el respaldo como `incompleto`.

**Sesión interrumpida.** Si al abrir hay un respaldo `en_curso` y el mutex está libre, hubo un corte.
Por cada entrada `pendiente` se detecta el estado actual: si el cambio está, `aplicado`; si no está o no
se puede leer, `fallido` con `SESION_INTERRUMPIDA`. El respaldo queda `incompleto`. **No se escribe nada
en el sistema**; se informa y se ofrece revertir. Las dos situaciones se pueden revertir.

**Revertir** un respaldo entero o algunas entradas, en orden inverso de `secuencia`. Si son de varios
respaldos, primero el más nuevo. Para cada una se compara el estado **actual** con el que dejó el átomo
(`valor` y `tipo_dato` de la entrada) y con el previo:

| Estado actual | Qué se hace |
|---|---|
| igual al que dejó el átomo | se repone el previo |
| igual al previo | no hace falta escribir; se limpian las claves creadas y queda `revertido` |
| otro distinto | alguien lo cambió después: se pide confirmación. Sin ella, `omitido` con `MODIFICADO_DESPUES` |

Esto cubre también dos sesiones sobre el mismo valor: revertir la vieja antes que la nueva cae en la
tercera fila. Al revertir no se arrastran ni se bloquean dependencias: la interfaz avisa si queda
aplicado un átomo que dependía del revertido.

**Revertido por fuera (RF-10).** Un átomo está deshecho por fuera si su **última** entrada es `aplicado`,
no tiene un intento `revertido` y la detección actual da `no_aplicado`. Quedan afuera los `comando` con
`no_detectable` y `archivo / vaciar_carpeta`, que nunca se detectan como aplicados. Lo calcula el motor;
no se guarda.

Vectores: `plan.json`, `interrupcion.json` y, para modificado después, `ida-y-vuelta-registro.json`.

## Alternativas
- Que `depende_de` bloquee hasta que la persona elija la dependencia: traslada a quien usa el programa
  un detalle técnico. Descartado.
- Vuelta atrás automática si algo falla: deshace cambios que sí se querían. Descartado.
- Cortar la sesión en el primer fallo: un servicio protegido impediría el resto. Descartado.
- Continuar sola una sesión interrumpida al abrir: escribe sin que nadie lo pida. Descartado.
- Orden por id: estable, pero no sigue lo que se ve en pantalla. Queda como último desempate.

## Consecuencias
- `secuencia` es el orden del plan y es igual en los dos motores.
- RF-11 (punto de restauración) va entre confirmar y la primera escritura; su registro y qué hacer si
  falla se definen en T-011.
