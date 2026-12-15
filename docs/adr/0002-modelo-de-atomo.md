# 0002. Modelo de datos: átomos, lotes y agrupación en capas separadas

Estado: aceptado (A1), actualizado en T-004 (S-02, S-03, S-05, S-07, D-05, D-06).

## Contexto
Los proyectos fuente mezclan en una "opción" varios cambios (claves de registro, servicios,
tareas). Para deduplicar entre proyectos, filtrar por entorno, respaldar y revertir hace falta una
unidad más chica y uniforme.

## Decisión
- La unidad es el **átomo**: un cambio indivisible sobre **un** objetivo (`atomo.schema.json`).
  Campos: identidad (`id`), qué hace (`tipo`, `accion`, `objetivo`, `valor`, `tipo_dato`),
  `alcance`, `reversion`, `requisitos`, `efectos`, `relaciones`, `procedencia` y, solo en `comando`,
  `deteccion`. `tipo_dato` existe solo en `registro / establecer_valor`; en los demás tipos la forma de
  `valor` la fijan el tipo y la acción (D-06).
- **No se guarda lo que se deduce de otro campo**: las claves de texto salen del id, "opaco" es
  `tipo = comando` y la regla de alcance sale del objetivo. Tampoco el valor de fábrica de Windows: se
  revierte al estado previo, no al de fábrica. Se puede agregar más adelante en una versión MENOR.
- 14 tipos cerrados: `registro`, `servicio`, `tarea_programada`, `appx`,
  `caracteristica_opcional`, `capacidad`, `archivo`, `hosts`, `firewall`, `dns`, `defender`,
  `energia`, `arranque_bcd`, `comando`. Cada tipo define en el esquema su forma de `objetivo`, sus
  acciones y si lleva `valor` (reglas R-<TIPO>-*). `energia` y `arranque_bcd` existen para que esos
  cambios no queden como opacos. Se congela `registro`; los otros 13 son provisionales (ADR 0008).
- Normalizaciones de entrada (las aplica el extractor, A2): HKCR no existe (se escribe como
  HKLM\SOFTWARE\Classes o HKCU\Software\Classes); no hay comodines en nombres de paquete,
  característica o capacidad (el extractor los expande a nombres exactos); las rutas de archivo
  empiezan con unidad o con `%VARIABLE%` en mayúsculas; GUID en minúscula sin llaves; una sola forma de
  escribir cada cambio de registro (ADR 0003).
- El catálogo se guarda en **lotes por tipo**: `catalogo/atomos/<tipo>.json` (`lote.schema.json`),
  átomos ordenados por id. Archivos más chicos (PowerShell 5.1 tiene problemas con JSON muy grandes)
  y diffs legibles.
- La **agrupación** (temas y características) es otra capa (`agrupacion.schema.json`) que solo
  referencia ids. Reagrupar no toca átomos ni cambia ids.
- Los textos visibles no están en el átomo: se buscan con claves derivadas del id (ADR 0009).
- Las tablas de apoyo también son datos: `catalogo/datos/ediciones.json` (EditionID → familia) y
  `catalogo/datos/proyectos.json` (las 14 fuentes admitidas, ADR 0010).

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
- Qué hace un motor con algo que no conoce: ADR 0008.
