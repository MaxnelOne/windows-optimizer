# 0014. Aclaraciones al contrato 1.0.0

Estado: aceptado (T-007; OK del usuario el 2026-12-15, P-21). Cierra los puntos 2 a 9 de "Para tareas posteriores" de `docs/revisiones/T-004.md`.

## Contexto
La comprobación final de T-004 aprobó el contrato y dejó puntos en los que dos motores podían hacer cosas
distintas sin contradecir el texto. T-008 los necesita cerrados. Ninguno justifica cambiar un esquema.

## Decisión
El texto está en el ADR 0007 y el 0011; acá queda qué se eligió y qué vector lo fija.

| Punto | Decisión | Vector |
|---|---|---|
| 2 | `ya_estaba_aplicado` no cambia si en la fase 2 falla algo de lo que depende. En la fase 1 sí gana la dependencia | `sesion.json` |
| 3 | cancelar o frenar en el último átomo cierra `incompleto` | `sesion.json` |
| 4 | la dependencia gana a cualquier otro motivo; se corta ya en la fase 1; cuentan como propias las claves que creó un `fallido`; al cancelar o frenar, todo lo pendiente lleva ese motivo | `sesion.json` |
| 5 | cambio por fuera más corte en el mismo átomo: límite aceptado, con sus dos casos a la vista | `sesion.json` |
| 6 | plan vacío: sin respaldo; todo aplicado de antes: con respaldo; cancelar en la fase 1: no queda nada; cancelar una reversión: termina la entrada en curso | `sesion.json`, `reversion-varias.json` |
| 7 | `respaldo.json` aparece recién cuando está comprobado. Sin él, la carpeta se borra solo si el temporal no está o se leyó y está cortado; entero se recupera según su `estado`, e ilegible se saltea (T-010, M-05 y M-06) | `carpetas.json` |
| 8 | una reserva por reversión, del tamaño de todos sus respaldos; la que sobra se borra al abrir, sea cual sea el estado | `carpetas.json`, `espacio.json` |
| 9 | un respaldo ilegible se saltea con aviso y no bloquea, salvo que sea el que se quiere revertir | `carpetas.json` |

En 2 a 5 se dejó lo que ya hacía la implementación de referencia. En 6, la referencia daba `completo` a un plan
vacío y ahora no deja respaldo.

**Versión: sigue 1.0.0.** Ningún esquema cambió, ningún documento válido deja de serlo y ninguna regla escrita
cambió de significado. `comparar_con_anterior.py` lo comprueba contra la etiqueta `contrato-1.0.0`: los
documentos y los vectores de entonces siguen pasando.

## Alternativas
- **Punto 3, `completo` si no quedó nada pendiente**: la descripción del esquema ("se procesó todo el plan") lo
  sugiere, pero obliga a tratar distinto al último átomo, y la persona que canceló no lo vería. Descartado.
- **Punto 4, `DEPENDENCIA_FALLIDA` también al cancelar**: exige recorrer las dependencias al frenar, con el disco
  lleno. Descartado.
- **Punto 5, anotar antes de escribir**: agrega un volcado a disco por átomo y no cierra el caso, solo lo corre.
  Descartado.
- **Punto 6, no dejar respaldo si todo estaba aplicado**: una regla más y se pierde el registro. Descartado.
- **Punto 7, reconocer un `respaldo.json` cortado**: no se distingue de uno dañado que sí tiene cambios adentro, y
  borrarlo perdería el estado previo. Descartado.
- **Punto 9, bloquear hasta resolverlo**: un archivo dañado dejaría el programa inservible sin proteger nada.
  Descartado.

## Consecuencias
- Un respaldo dañado puede hacer que RF-10 avise de más o de menos. Es solo un aviso y no escribe nada.
- Los puntos 7 y 8 se contrastaron escribiendo en la máquina virtual (ADR 0015). Faltan el 5 y el 9.
