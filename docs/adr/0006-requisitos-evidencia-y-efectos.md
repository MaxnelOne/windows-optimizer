# 0006. Requisitos con evidencia, familias de edición, filtro y efectos

Estado: aceptado (fase A1).

## Contexto
El programa muestra solo lo que tiene efecto en la edición, build y arquitectura del equipo. Muchas
directivas (p. ej. AllowTelemetry=0) solo funcionan en Enterprise/Education. La información de
compatibilidad viene de fuentes de calidad muy distinta y hay que saber cuánto confiar en cada dato.

## Decisión
**Requisitos** (`requisitos`): `ediciones.incluye` (familias o `["*"]`), `build.minimo` /
`build.maximo` (CurrentBuildNumber, inclusivos, `null` sin límite) y `arquitecturas.incluye`
(`x64`, `arm64`, `x86` o `["*"]`). Cada uno lleva **evidencia**:
- `fuente`: `admx_supportedOn`, `policy_csp`, `documentacion_microsoft`, `codigo_proyecto`,
  `laboratorio`, `manual`, `ninguna` (orden de prioridad de A3);
- `nivel`: `verificado`, `inferido`, `desconocido`; `desconocido` si y solo si `fuente = ninguna`;
  `codigo_proyecto` da como máximo `inferido` (que un debloater lo haga no prueba que funcione);
- `referencia`: puntero concreto (obligatoria si hay fuente).

**Familias** (enum `familia_edicion`): Home, Pro, Education, Enterprise, LTSC, IoT, Server, S, SE.
La tabla EditionID → familia está en `catalogo/datos/ediciones.json` (con `canal` general/ltsc y
`variante_n`), no en el código de los motores.

**Entorno** (lo detectan los motores, igual en los dos):
- EditionID, CurrentBuildNumber, UBR de `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion`.
- Arquitectura del **sistema operativo** (no del proceso): AMD64 → x64, ARM64 → arm64, x86 → x86;
  un proceso de 32 bits en un sistema de 64 usa `PROCESSOR_ARCHITEW6432` / `IsWow64Process2`.
- Familia por la tabla, comparando EditionID sin distinguir mayúsculas. Si no está: familia
  desconocida.

**Filtro** (contrato; los dos motores dan el mismo resultado). Un átomo se muestra si:
1. `ediciones.incluye` es `["*"]`, o la familia es conocida y está en la lista;
2. `minimo` es null o build ≥ minimo, y `maximo` es null o build ≤ maximo;
3. `arquitecturas.incluye` es `["*"]` o contiene la arquitectura;
4. el proceso está elevado, o el alcance es `usuario`;
5. el motor lo soporta (C# oculta los opacos; ADR 0007);
6. su detección no da `no_aplicable`.

El filtro devuelve, para cada átomo oculto, **el primer motivo** en este orden fijo, para el modo
oculto que muestra los incompatibles en gris (RF-03): `EDICION`, `BUILD`, `ARQUITECTURA`,
`ALCANCE`, `MOTOR`, `NO_APLICABLE`. Los dos motores dan el mismo motivo (vectores de A4). Clave de
texto del motivo: `ui.filtro.<motivo en minúscula>`.

El nivel de evidencia no oculta nada: la interfaz marca como "compatibilidad sin verificar" los
átomos con algún requisito de nivel `desconocido`.

**Efectos**:
- `requiere`: nada, reiniciar_explorer, cerrar_sesion, reiniciar.
- `directiva.es_directiva` + `pisable_por` (gpo_dominio, mdm): si es una clave de directiva, el
  dominio o MDM la pueden sobrescribir; la interfaz lo avisa en equipos unidos a dominio o MDM.
  Todo registro bajo `SOFTWARE\Policies` o `SOFTWARE\Microsoft\Windows\CurrentVersion\Policies`
  es directiva (R-EFE-POLICIES).
- `riesgo.nivel`: **bajo** (cosmético o privacidad sin pérdida de función), **medio** (quita una
  función que alguien puede usar), **alto** (puede romper actualizaciones, seguridad, arranque,
  la Tienda o el inicio de sesión). Medio y alto exigen `motivo` (clave de texto).

## Alternativas
- Requisitos sin evidencia: no se puede medir la calidad (métrica de A3). Descartado.
- Lista de EditionID en cada átomo: miles de átomos que cambiar cuando aparece una edición nueva.
  Descartado (familias + tabla aparte).
- Ocultar los átomos con requisitos desconocidos: al principio serían casi todos. Descartado.

## Consecuencias
- La tabla de ediciones arranca con evidencia `inferido`; la sesión D la verifica por edición.
- Una familia nueva es un cambio MENOR del esquema (enum).
