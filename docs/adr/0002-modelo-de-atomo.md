# 0002. Modelo de datos: átomos, lotes y agrupación en capas separadas

Estado: aceptado (fase A1).

## Contexto
Los 15 proyectos fuente mezclan en una "opción" varios cambios (claves de registro, servicios,
tareas). Para deduplicar entre proyectos, filtrar por entorno, respaldar y revertir hace falta una
unidad más chica y uniforme.

## Decisión
- La unidad es el **átomo**: un cambio indivisible sobre **un** objetivo (`atomo.schema.json`).
  Campos: identidad (`id`), qué hace (`tipo`, `accion`, `objetivo`, `valor`, `tipo_dato`),
  `portabilidad`, `alcance` + `alcance_regla`, `estado` (detección y predeterminado),
  `reversion`, `requisitos`, `efectos`, `relaciones`, `procedencia`, `textos`.
- 14 tipos cerrados: `registro`, `servicio`, `tarea_programada`, `appx`,
  `caracteristica_opcional`, `capacidad`, `archivo`, `hosts`, `firewall`, `dns`, `defender`,
  `energia`, `arranque_bcd`, `comando`. Cada tipo define en el esquema su forma de `objetivo`, sus
  acciones y si lleva `valor` (reglas R-<TIPO>-*). `energia` y `arranque_bcd` se agregan a la lista
  pedida porque HoneCtrl, Atlas y ReviOS los usan mucho y así no quedan como opacos.
- Normalizaciones de entrada (las aplica el extractor, A2): HKCR no existe (se escribe como
  HKLM\SOFTWARE\Classes o HKCU\Software\Classes); no hay comodines en nombres de paquete,
  característica o capacidad (el extractor los expande a nombres exactos); las rutas de archivo
  empiezan con unidad o con `%VARIABLE%` en mayúsculas; GUID en minúscula sin llaves.
- El catálogo se guarda en **lotes por tipo**: `catalogo/atomos/<tipo>.json` (`lote.schema.json`),
  átomos ordenados por id. Archivos más chicos (PowerShell 5.1 tiene problemas con JSON muy grandes)
  y diffs legibles.
- La **agrupación** (temas y características) es otra capa (`agrupacion.schema.json`) que solo
  referencia ids. Reagrupar no toca átomos ni cambia ids.
- Los textos visibles son **claves de traducción** derivadas del id, nunca texto incrustado
  (ADR 0009).
- Las tablas de apoyo también son datos: `catalogo/datos/ediciones.json` (EditionID → familia) y
  `catalogo/datos/proyectos.json` (los 15 proyectos).

## Alternativas
- Un átomo por "opción" del proyecto original: no deduplica (dos proyectos que tocan la misma clave
  serían dos opciones) y no permite revertir parcialmente. Descartado.
- Un único archivo de catálogo: diffs ilegibles y límite práctico de tamaño en PS 5.1. Descartado.
- Agrupación dentro del átomo (campo `tema`): un átomo puede servir a varias características y
  reagrupar cambiaría átomos. Descartado.

## Consecuencias
- Un tipo nuevo es un cambio MENOR del esquema (ADR 0008) y necesita: su `reglas_<tipo>`, su fila
  en la tabla del ADR 0004, su prefijo de id (ADR 0003), su forma de estado previo en
  `respaldo.schema.json`, al menos un ejemplo válido y casos inválidos.
- Los motores tienen que ignorar con aviso (código `NO_SOPORTADO_EN_MOTOR`) un tipo o acción que
  no conocen, en vez de fallar.
