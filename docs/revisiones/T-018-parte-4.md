# T-018, parte 4: el motor PowerShell con el contrato 1.4.0

Revisé `claude/t-017-motor` en `286ec61..5b4d298` (src/ y pruebas/pester/): `87254a3`, las uniones `b8cdb2c` y `5b4d298`, y `5c82c69`.
Probé en memoria con el catálogo 0.31.0, el equipo simulado y la consola con teclas simuladas. No corrí tandas ni usé VM.
[C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: apto. Los cuatro puntos andan bien. Hay un hallazgo bajo en la confirmación (B-01) y una nota (B-02).**

## Lo comprobado
1. **Quitar Noticias de la cuenta y de la imagen en el mismo plan.** La aplicación estaba en una sola cuenta, instalada y
   en la imagen. [C]
   - La confirmación pide SI, y la sección «ESTO NO SE PUEDE DESHACER» lista las dos.
   - Con SI se aplican las dos. El respaldo queda `desinstalar aplicado ninguna | desaprovisionar aplicado ninguna`.
   - La aplicación termina `-:-` (ni en la cuenta ni en la imagen). Los respaldos guardados quedan bien con la revisión
     completa.
2. **Aplicación ausente e ilegible.** [C]
   - Ausente: las dos acciones detectan `aplicado`, sin motivo para ocultarlas, y las entradas quedan
     `ya_estaba_aplicado`.
   - Ilegible: `desconocido`, con entradas `omitido CAPTURA_IMPOSIBLE`. Nunca `aplicado`.
   - Solo en la imagen: quitarla de la cuenta da `aplicado` y de la imagen, `no_aplicado`.
3. **La unión en `consola.ps1` mantiene el aviso de los grupos.** Los cuatro grupos con partes peligrosas tienen
   `peligro` en la fila y el aviso `ui.grupo.sueltas` en el detalle: Aplicaciones de Microsoft, de la Tienda, Cuentas
   nuevas y Componentes. [C] La directiva de Copilot muestra `!! SU EFECTO NO SE DESHACE` en la lista. En el detalle
   pone arriba «AL REVERTIR VUELVE EL AJUSTE, NO LO QUE HIZO». [C]
4. **La copia desaparece mientras se lee la confirmación (`5c82c69`).** Si desaparece antes de apretar A, se pide SI: la
   S sola no aplica nada, y con SI se aplica sin reversión. Si desaparece con la confirmación abierta, la S no la quita:
   queda `omitido MODIFICADO_ANTES` y la aplicación sigue instalada. Así se cierra B-01 de la parte 1. [C]
   `Opciones.confirmados` solo se pasa desde la consola. Las pruebas y los vectores que no lo pasan siguen como antes. [L]

## Hallazgos
### B-01 (bajo, B2). En el plan, «Quitar Noticias» no dice «No se puede deshacer», y la cuenta dice 1 de 2
En el caso del punto 1, la sección de arriba lista las dos, pero la lista de cambios de abajo no coincide:
- «Quitar Noticias» de la cuenta no trae la línea «No se puede deshacer»;
- el renglón de resumen dice «1 cambio tiene algún riesgo o quizá no se puede deshacer».

[C] `Get-AvisosCambio` y la cuenta miran la reversibilidad del catálogo y `sin_copia_local`, pero no los `$fijos` de
`Show-Plan`. Leyendo el código, tendría que pasar lo mismo cuando la copia desaparece antes de apretar A [L]. No engaña: la sección de arriba está bien y
se pide SI. Arreglo: pasarle `$fijos` a `Get-AvisosCambio`, o marcar como irreversibles, antes de armar las líneas, las
entradas `pendiente` con estrategia `ninguna`.

### B-02 (nota, B2). La regla del mismo plan mira los átomos, no la `desaprovisionar` pendiente
`New-Entradas` deja la `desinstalar` sin reversión si en el plan hay un **átomo** `desaprovisionar` del mismo paquete.
Después de `fd27ce5`, el contrato pide que esa `desaprovisionar` haya quedado `pendiente`. [L] Hoy da lo mismo:
ninguna `desaprovisionar` del catálogo tiene `depende_de`. Si quedara omitida o ya hecha, la `desinstalar` también sería
`sin_copia_local`, o también quedaría omitida. Habría que alinearla con el texto del contrato antes de que un átomo
`desaprovisionar` tenga dependencias.

## Lo que no miré
- El commit que B2 iba a pasar con `operaciones.ps1` y `equipo.Tests.ps1`: no había llegado al cerrar este informe.
- Las pruebas nuevas de `consola.Tests.ps1` y `equipo.Tests.ps1` las leí por encima, no las corrí.
- Los ensayos de VM (`datos-0.4.ps1`, `wu-largo.ps1`).

## Cierre: `b82e5dc`
Volví a correr las cuatro pruebas de arriba sobre `claude/t-017-motor` @ `b82e5dc`. Dan lo mismo que antes y quedan
cerrados B-01 y B-02:
- **B-01 (`b82e5dc`):** con las dos acciones en el mismo plan, la confirmación trae dos «No se puede deshacer.» y el
  resumen dice «2 cambios tienen algún riesgo o quizá no se pueden deshacer». [C]
- **B-02 (`d97fe15`):** la `desinstalar` queda sin vuelta solo si en una primera preparación la `desaprovisionar` del
  mismo paquete quedó `pendiente`, como en la referencia de `fd27ce5`. [L] La prueba de B2 usa una `desaprovisionar` con
  una dependencia cortada.
- **Respaldo 1.4.0 (`c6554ac`):** el del mismo plan sale con `version_esquema` 1.4.0. El motor de main (la 0.3) lo
  abre sin avisos ni bloqueo, y no le encuentra nada mal. [C]

Veredicto: apto, sin pendientes.

## Respaldos entre versiones (pedido de la orquestadora)
Usé los motores de `v0.1.0`, `v0.2.0` y `v0.3.0`, y el de `b82e5dc` (0.4), cada uno con su catálogo. Cada versión aplicó
todo lo que entiende y guardó su respaldo:
- la 0.1: 7 de registro;
- la 0.2: suma 2 servicios y 1 tarea;
- la 0.3 y la 0.4: suman Noticias y una característica.

Después, el otro motor llegó al mismo estado, cambió su respaldo por el ajeno y lo revirtió. [C]

| Respaldo | Lo revierte | Resultado |
|---|---|---|
| 0.1 (1.0.0) | 0.4 | se lee sin avisos, 7/7 revertidos, vuelve al estado inicial |
| 0.2 (1.2.0) | 0.4 | 10/10 revertidos, vuelve al estado inicial |
| 0.3 (1.3.0) | 0.4 | 12/12 revertidos (con la aplicación y la característica), vuelve al estado inicial |
| 0.4 (1.4.0) | 0.3 | **se lee y se revierte entero**: 12/12, vuelve al estado inicial |
| 0.4 (1.4.0) | 0.2 | revierte registro, servicios y tarea. La aplicación y la característica quedan `omitido NO_SOPORTADO_EN_MOTOR` |

En ningún caso quedó un respaldo mal guardado.

**La 0.3 no rechaza un respaldo 1.4.0, y no tiene que hacerlo.** El ADR 0008 dice que un motor restaura cualquier
respaldo con la misma versión MAYOR, y el esquema lo repite en `version_esquema`. El ADR 0022 lo da por hecho: «un motor
1.3 lo lee igual». Rechazar solo corresponde ante otra MAYOR. Lo que la 0.3 no conoce de una entrada lo omite con
`NO_SOPORTADO_EN_MOTOR` y sigue con las demás, y eso es lo que hace la 0.2. Con el contrato 1.4.0 no hay nada en un
respaldo que la 0.3 entienda a medias:
- `ya_estaba_aplicado` no se revierte;
- las entradas con estrategia `ninguna` no se ofrecen.

El respaldo del mismo plan (las dos acciones con `ninguna`) también lo abre la 0.3 sin avisos. [C] Si la orquestadora
quiere que la 0.3 lo rechace, eso es subir la MAYOR, y la 0.3 dejaría de poder deshacer cambios hechos con la 0.4.
