# 0012. Manifiesto del catálogo

Estado: aceptado (T-004). Cierra H-21.

## Contexto
`respaldo.catalogo.sha256` es obligatorio y salía de un manifiesto sin ruta ni esquema. Además, con
`irm | iex` (RF-07) no se puede listar una carpeta: el motor necesita un índice. T-008 lo usa.

## Decisión
`catalogo/manifiesto.json`, esquema `manifiesto.schema.json`:
- `version_esquema`: versión del contrato. Un motor rechaza el catálogo si la MAYOR no es la suya.
- `version_catalogo`: versión de los datos, independiente. Empieza en `0.1.0`.
- `archivos`: `{ruta, clase, sha256}` de cada archivo que leen los motores (lotes, agrupación,
  `ediciones.json` y textos), ordenados por ruta relativa a `catalogo/`. `proyectos.json` no está: es
  solo para las herramientas.
- `sha256`: hash del catálogo = SHA-256 de la forma compacta canónica (ADR 0003) de `archivos`. Los
  motores lo **copian** al respaldo, no lo recalculan.

**Motor**: lee primero el manifiesto, comprueba el SHA-256 de los bytes de cada archivo antes de usarlo e
ignora las clases que no conoce. Si un hash no coincide, no usa ese catálogo.

**Generación**: `python -I herramientas/contrato/manifiesto.py [--version X.Y.Z]`. Lo corre **quien
cambie cualquier archivo listado**, también B y C al agregar claves a `ui.json`. El validador falla si
quedó viejo (R-MAN-AL-DIA). Un conflicto de git en este archivo se resuelve regenerándolo.

**Partes provisionales**: no se publica un lote de un tipo provisional, ni uno con un átomo de una acción
provisional, hoy `registro / eliminar_clave` (R-MAN-PROVISIONAL, D-09, ADR 0008).

Vectores: `apertura.json`.

## Alternativas
- Un hash de la lista de átomos (lo que decía ARQUITECTURA): no cubre textos ni ediciones y obliga a
  leer todo para comprobarlo. Descartado.
- Generarlo solo al publicar: T-008 no podría usarlo en desarrollo. Descartado.
- Firmar el manifiesto: es de la etapa de publicación (sesión F). Los hashes detectan archivos rotos o
  mezclados, no protegen contra quien pueda cambiar el manifiesto.

## Consecuencias
- Los hashes son de bytes: `.gitattributes` fija LF para que sean iguales en cualquier equipo.
- El manifiesto cambia con cada cambio del catálogo, y eso produce conflictos fáciles de resolver.
