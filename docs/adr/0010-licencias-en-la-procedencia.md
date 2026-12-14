# 0010. Licencias en la procedencia

Estado: aceptado (fase A1), sujeto a la revisión de T-004 con la sesión E.

## Contexto
La sesión E escribió `docs/licencias/reglas-para-el-catalogo.md` y `docs/licencias/fuentes.json`.
Mientras el usuario no elija la licencia del proyecto, rige la opción más restrictiva para copiar.
El contrato tiene que poder registrar lo que esas reglas piden y hacer que el validador falle cuando
no se cumplen, sin romper la reproducibilidad byte a byte (RNF-01).

## Decisión
- Ids de proyecto: **los mismos que `docs/licencias/fuentes.json`** (R-PRY-LICENCIAS). Por eso
  ReviOS es `revi-playbook` y Hone apunta a `auraside/Hone`.
- Cada fuente de procedencia lleva, además de proyecto/commit/archivo/línea/opción/extractor:
  - `spdx`: licencia efectiva de esa ruta en ese commit (con las excepciones de `fuentes.json`);
  - `clase`: `hecho`, `codigo_propio`, `codigo_copiado`, `texto_copiado`;
  - `pendiente_licencia` (opcional): la opción depende de lógica GPL/AGPL/CC-BY-SA no copiable aún.
- Correspondencia con la tabla R4 de licencias: `fuente_id` = `proyecto`, `ruta` = `archivo`,
  `lineas` = `linea.desde`–`linea.hasta`.
- `url` **no se guarda**: se deriva siempre igual de `proyectos.json` + commit + archivo + líneas
  (`https://github.com/{repo}/blob/{commit}/{archivo}#L{desde}-L{hasta}`).
- `extraido_el` **no se guarda en el átomo**: una fecha de corrida rompe la igualdad byte a byte
  entre dos corridas. La fecha de extracción va en el manifiesto de cada corrida del pipeline
  (A2), fuera del catálogo. Pendiente de acordar con E.
- En la versión 1 solo se admiten `hecho` y `codigo_propio` (R-PROC-SIN-COPIA): nada copiado vive
  en `catalogo/` (R7). Cuando se defina `codigo/<SPDX>/` (T-004) se agrega, en versión MENOR, la
  referencia del átomo a ese archivo y se habilitan las clases `*_copiado`.
- Un átomo cuya única procedencia es `honectrl` no entra (R-PROC-HONE, regla R8).
- La coincidencia de `commit` y `spdx` con `fuentes.json` (validaciones 2 y 3 de E) y el umbral de 8
  palabras (validación 6) los implementa el pipeline en A2, que es quien tiene los clones.

## Alternativas
- Copiar los nombres de campo de la tabla R4 (`fuente_id`, `ruta`, `lineas`): los nombres actuales
  ya estaban en el esquema y la correspondencia es uno a uno. Se puede renombrar en T-004 si E lo
  pide.
- Guardar `url` y `extraido_el` en el átomo: redundante el primero, no reproducible el segundo.
  Descartado.

## Consecuencias
- Los ejemplos de `pruebas/esquema/` usan `spdx` reales de `fuentes.json` y un commit ficticio.
- Si E cambia un id en `fuentes.json`, el validador falla hasta alinear `proyectos.json`.
