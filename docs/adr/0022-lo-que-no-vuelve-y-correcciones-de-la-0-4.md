# 0022. Lo que no vuelve al revertir, y correcciones de la 0.4

Estado: propuesto (T-018). Contrato **1.4.0** (MENOR, ADR 0008). Junta lo que el ADR 0021 dejó «Pendiente para la 0.4» y un
caso que salió al prepararla. El núcleo congelado no cambia: se agrega un campo opcional y se corrigen tres comportamientos de
`appx` y `caracteristica_opcional`.

## Contexto
- P-46 (usuario, 2026-12-22): todo lo irreversible va a la vista con un aviso muy resaltado, y lo que borra datos de la persona
  lleva el mismo trato aunque el componente vuelva. En la 0.3 la interfaz deducía «borra datos» del `riesgo` alto y del tipo, y
  `alto` en el esquema dice otra cosa (romper actualizaciones, seguridad, arranque o la Tienda).
- La directiva `RemoveMicrosoftCopilotApp` vuelve al revertir, pero lo que quitó en otras cuentas no. `irreversible` no sirve:
  R-REV-MOTIVO obliga a la estrategia `ninguna`, y la directiva quedaría puesta para siempre.
- Una aplicación que no está ni instalada ni aprovisionada daba `no_aplicable`: se ocultaba, y con ella todo lo que depende de
  quitarla (la directiva de «Desactivar Copilot» no se ofrecía si Copilot no estaba en la cuenta).
- B-02 y B-03 de R (revisión T-017 parte 3) sobre `REINICIO_PENDIENTE`.
- Pregunta de la orquestadora: quitar una aplicación de la cuenta y también para las cuentas nuevas, en el mismo plan.

## Decisión
### `reversion.no_vuelve`
Campo opcional del átomo, `datos` o `efecto`: lo que se pierde aunque el cambio se revierta.

| Valor | Quiere decir | Átomos de la 0.4 |
|---|---|---|
| `datos` | vuelve el componente, vacío: se borra lo que la persona guardó en él | componente de Recall, Notas rápidas, Reloj, Solitaire, nuevo Outlook, Power Automate |
| `efecto` | vuelve el ajuste, no lo que hizo mientras estuvo puesto | la directiva `RemoveMicrosoftCopilotApp` |

- Solo en átomos `reversible` (R-REV-NO-VUELVE, esquema) y con `riesgo` medio o alto, así llevan el texto `atomo.<id>.riesgo` que
  dice qué se pierde (R-REV-NO-VUELVE-RIESGO, semántica). Esos siete pasan de `alto` (o `bajo` con advertencia) a `medio`.
- La interfaz resalta igual que lo irreversible (P-46): `ui.alerta.borra_datos` y `ui.peligro.borra_datos` para `datos`,
  `ui.alerta.efecto_no_vuelve` y `ui.peligro.efecto_no_vuelve` para `efecto`. No cambia el filtro, el plan, el respaldo ni la
  reversión: el motor revierte lo que puede, como siempre.
- Va dentro de `reversion`, que es un campo crítico (ADR 0008): un motor anterior a 1.4.0 no lo entiende y oculta el átomo con
  `MOTOR`, en lugar de mostrarlo sin el aviso.

### Cuándo un cambio de comportamiento es MENOR (enmienda el ADR 0008)
El ADR 0008 llama MENOR a lo que solo agrega, y MAYOR a cambiar el significado de algo. Un cambio de comportamiento en un tipo
cerrado también es MENOR si cumple las tres condiciones (propuesta M-02 de R, revisión T-018 parte 3):
1. ningún documento válido deja de serlo;
2. un motor anterior, frente al catálogo nuevo, a lo sumo oculta u omite: nunca hace otra cosa;
3. los respaldos de cada versión se leen y se revierten igual en la otra.

Lo de este ADR cumple las tres (R lo comprobó: el motor de la 0.3 con el catálogo 0.31.0 oculta exactamente los siete átomos con
`no_vuelve`).

### Aplicación ausente = aplicado
Para `appx`, «ni instalada ni aprovisionada» es `aplicado` en las dos acciones (regla H-05 del ADR 0004 para lo que elimina). Al
aplicar, la entrada es `ya_estaba_aplicado` con `estado_previo` `{instalado: false, aprovisionado: false}`; antes era
`OBJETIVO_INEXISTENTE`. Al revertir una `desinstalar` cuya aplicación ya no está en ningún lado: `omitido` con
`FUENTE_NO_DISPONIBLE`, como antes. Si el paquete no se puede leer, eso va primero: `desconocido` al detectar y `omitido`
`CAPTURA_IMPOSIBLE` al aplicar, nunca `aplicado` (M-01 de R). Con esto la directiva de Copilot se ofrece aunque Copilot no esté en la cuenta: su dependencia
queda `ya_estaba_aplicado`.

### Quitar de la cuenta y de la imagen en el mismo plan
Si el plan tiene `appx / desaprovisionar` de un paquete y `appx / desinstalar` del mismo paquete, instalado, la segunda se queda sin
la copia de la que vuelve.
- En `preparar`, si la `desaprovisionar` quedó pendiente (no omitida ni ya hecha), esa `desinstalar` se guarda con `estrategia` `ninguna`, igual que `sin_copia_local` (ADR 0021): la confirmación la
  cuenta entre las que no se deshacen y el respaldo no la revierte. Sin el interruptor sería `omitido` con
  `FUENTE_NO_DISPONIBLE`; con P-46 la interfaz siempre lo pasa activado.
- Entre fases, una entrada `appx` con `estrategia` `ninguna` solo compara lo que toca (`instalado` o `aprovisionado`). Sin esto, la
  segunda del plan daba `MODIFICADO_ANTES`, porque la primera ya había cambiado la otra propiedad: con la referencia de la 0.3,
  elegir las dos dejaba la aplicación aprovisionada.
- El catálogo pone «para las cuentas nuevas» (tema `cuentas-nuevas`, orden 285) después de las aplicaciones de la cuenta (283 y
  284), así que en el plan va primero `desinstalar`. Con la comparación de arriba también anda al revés.

### `REINICIO_PENDIENTE` (B-02 y B-03 de R)
- B-02 a: al aplicar un `habilitar` sobre una característica que se apagó sin reiniciar, DISM da `0x80070032`. La entrada queda
  `omitido` con `REINICIO_PENDIENTE` (no se tocó nada) en lugar de `fallido`. Hoy no hay átomos `habilitar` en el catálogo.
- B-02 b: con varios respaldos, una entrada más vieja del mismo objetivo vuelve a intentar encenderla y da el mismo
  `REINICIO_PENDIENTE` hasta reiniciar. Sale solo del comportamiento de Windows; no hace falta una regla.
- B-03 (si Windows ya reinició y vuelve a dar `0x80070032`, informar el error de Windows y no pedir otro reinicio) **queda
  afuera**: pide guardar la hora de arranque en el respaldo, que es núcleo, para un caso que no se midió. Si pasa, la persona
  ve «reiniciá» de nuevo y la entrada sigue para revertir.

Vectores nuevos o cambiados: detección `app-que-no-esta` (ahora `aplicado`); filtro `directiva-sin-copilot-en-la-cuenta` (las dos
se ofrecen); sesión `quitar-de-la-cuenta-y-de-la-imagen` (las dos sin reversión, la aplicación termina sin instalar y sin
aprovisionar) y `aplicar-encender-pide-reiniciar`; detección y sesión `app-ilegible`. Los vectores del catálogo de `appx` dan `aplicado` y `ya_estaba_aplicado` con la
aplicación ausente. Casos inválidos `no-vuelve-en-un-irreversible` y `no-vuelve-con-riesgo-bajo`. En `sesion`, `espera.irreversibles`
opcional: los átomos que quedan sin reversión en el respaldo.

## Alternativas
- Un texto `atomo.<id>.borra_datos` (propuesta de B2): sería una clase de texto nueva que el validador no conoce, y no distingue
  `datos` de `efecto`. Descartado.
- Seguir deduciendo «borra datos» del `riesgo` alto y del tipo: mezcla dos cosas y depende de que nadie más use `alto` en esos
  tipos. Descartado.
- Marcar la directiva de Copilot `irreversible`: quedaría puesta para siempre (R-REV-MOTIVO). Descartado.
- Ordenar el plan para que `desaprovisionar` siempre vaya después: no alcanza, porque la segunda igual daba `MODIFICADO_ANTES`.

## Consecuencias
- Un motor anterior a 1.4.0 oculta con `MOTOR` los siete átomos con `no_vuelve`, y con una aplicación ausente la oculta en lugar
  de mostrarla aplicada. Los respaldos de un motor y del otro se leen igual: `ya_estaba_aplicado` no se revierte.
- Los respaldos 1.3.0 con `OBJETIVO_INEXISTENTE` en una aplicación siguen valiendo: es un omitido.
- Si la `desaprovisionar` del mismo plan no llega a correr después de `preparar` (falla, se cancela o hay un corte), la
  `desinstalar` ya quedó sin reversión aunque la copia siga en el equipo (B-01 de R). Se acepta: la aplicación se puede bajar
  de la Tienda, y la confirmación ya la había mostrado como irreversible.
- B2 cambia el motor una sola vez para las cuatro cosas: el campo, la aplicación ausente, el plan con las dos acciones y el
  `REINICIO_PENDIENTE` al aplicar.
