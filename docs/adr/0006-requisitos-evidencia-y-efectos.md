# 0006. Requisitos con evidencia, entorno, filtro y efectos

Estado: aceptado (A1), actualizado en T-004 (H-05, H-09, H-14, H-20, P-10, P-13, P-18, D-09).

## Contexto
El programa muestra solo lo que tiene efecto en la edición, build y arquitectura del equipo. La
información de compatibilidad viene de fuentes de calidad muy distinta y hay que saber cuánto confiar
en cada dato. Los dos motores tienen que ocultar lo mismo y por el mismo motivo.

## Decisión
**Requisitos** (`requisitos`), cada uno con su **evidencia**:
- `ediciones.incluye`: familias, o `["*"]`.
- `build.rangos`: lista de `{minimo, ubr_minimo?, maximo?, familias?}` unidos por "o", con límites
  inclusivos. Ausente = cualquier build. Un rango se cumple si la familia está en `familias` (cuando
  está), `minimo ≤ build ≤ maximo`, y **solo cuando build = minimo**, `ubr ≥ ubr_minimo`. Para pedir un
  UBR en varios builds se pone un rango por build, que es como los publica Microsoft.
- `arquitecturas.incluye`: `x64`, `arm64`, o `["*"]`.

Evidencia: `fuente` (`admx_supportedOn`, `policy_csp`, `documentacion_microsoft`, `codigo_proyecto`,
`laboratorio`, `manual`, `ninguna`), `nivel` (`verificado`, `inferido`, `desconocido`) y `referencia`
(obligatoria si hay fuente). `desconocido` si y solo si `fuente = ninguna`; `codigo_proyecto` da como
máximo `inferido`: que un proyecto lo haga no prueba que funcione.

**Familias**: Home, Pro, Education, Enterprise, LTSC, IoT, Server, S, SE. La tabla EditionID → familia
está en `catalogo/datos/ediciones.json`, no en el código de los motores.

**Entorno**, detectado igual en los dos motores:

| Dato | De dónde |
|---|---|
| EditionID, CurrentBuildNumber, UBR, `instalacion` (InstallationType) | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion`, vista de 64 bits |
| Familia | la tabla, comparando EditionID sin distinguir mayúsculas; si no está, desconocida |
| Arquitectura | la del **sistema operativo**: `IsWow64Process2`, o `PROCESSOR_ARCHITEW6432` y si falta `PROCESSOR_ARCHITECTURE` |
| `administracion.dominio` | `NetGetJoinInformation` = NetSetupDomainName, o `Win32_ComputerSystem.PartOfDomain` |
| `administracion.mdm` | `IsDeviceRegisteredWithManagement` (mdmregistration.dll) |
| Usuario destino | ADR 0005 |

`instalacion = Server Core` no está soportada (RNF-05): el motor avisa y no aplica. El programa siempre
corre como administrador (P-13), así que la elevación no es parte del entorno ni del filtro.

**Filtro.** Cada átomo oculto lleva **el primer motivo** que se cumpla, en este orden:

| # | Motivo | Se oculta si |
|---|---|---|
| 1 | `MOTOR` | trae en un campo crítico algo que el motor no conoce (ADR 0008), o el motor no implementa su tipo **o su acción** (D-09) |
| 2 | `EDICION` | `ediciones.incluye` no es `["*"]` y la familia no está, o es desconocida |
| 3 | `BUILD` | hay `rangos` y no se cumple ninguno |
| 4 | `ARQUITECTURA` | `arquitecturas.incluye` no es `["*"]` y la arquitectura no está |
| 5 | `USUARIO_DESTINO` | alcance usuario y el usuario destino es desconocido; o es un `comando` de usuario y el destino no es la cuenta del proceso |
| 6 | `IRREVERSIBLE` | `reversibilidad = irreversible` y el interruptor `mostrar_irreversibles` está apagado, como viene (P-10) |
| 7 | `NO_APLICABLE` | la detección da `no_aplicable` (ADR 0004) |
| 8 | `DEPENDENCIA` | depende, directa o indirectamente, de un átomo oculto |

- Texto del motivo: `ui.filtro.<motivo en minúscula>`.
- `reversibilidad = desconocida` **se muestra**, con aviso. También la detección `desconocido` y los
  requisitos con evidencia `desconocido` ("compatibilidad sin verificar").
- Un `comando` no lleva ninguna marca propia (P-18): es una opción común si se puede revertir, y si no,
  irreversible. Cómo lo ejecuta cada motor: ADR 0007.
- Característica: `los_compatibles` se muestra si queda visible al menos uno de sus átomos;
  `todos_o_ninguno`, solo si quedan todos.

**Efectos**:
- `requiere`: nada, reiniciar_explorer, cerrar_sesion, reiniciar.
- `directiva.es_directiva` + `pisable_por`: `gpo_dominio` avisa si `administracion.dominio`; `mdm`, si
  `administracion.mdm`. Todo registro bajo `SOFTWARE\Policies` o
  `SOFTWARE\Microsoft\Windows\CurrentVersion\Policies` es directiva (R-EFE-POLICIES).
- `riesgo`: **bajo** (cosmético o privacidad sin pérdida de función), **medio** (quita una función que
  alguien puede usar), **alto** (puede romper actualizaciones, seguridad, arranque, la Tienda o el
  inicio de sesión). Medio y alto exigen el texto `atomo.<id>.riesgo`.

Vectores: `pruebas/vectores/contrato/filtro.json`.

## Alternativas
- Un solo `minimo`/`maximo`: no expresa los requisitos que publica Microsoft (TurnOffWindowsCopilot
  tiene cuatro tramos, tres con UBR), y pasar a lista después sería un cambio MAYOR (H-14).
- Comparar el UBR en todo el rango: cada build tiene su propia numeración. Descartado.
- `union: ninguna | dominio | entra | mdm` (propuesta de H-20): un equipo puede estar en un dominio y en
  MDM a la vez. Se usan dos booleanos, uno por valor de `pisable_por`. Entra sin MDM no pisa directivas.
- Lista de EditionID en cada átomo: miles de átomos que cambiar por cada edición nueva. Descartado.
- Ocultar lo que tiene evidencia desconocida: al principio sería casi todo. Descartado.

## Consecuencias
- La tabla de ediciones arranca con evidencia `inferido`; la sesión D la verifica.
- El orden de los motivos queda fijo: agregar uno en el medio cambia resultados ya publicados y es un
  cambio MAYOR; agregarlo al final es MENOR.
