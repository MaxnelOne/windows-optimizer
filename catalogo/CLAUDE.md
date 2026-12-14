# catalogo/: convenciones del contrato de datos

Dueño: sesión A. Las demás sesiones leen esta carpeta y no la modifican.

## Qué hay
- `esquema/`: JSON Schema 2020-12. `atomo` (un cambio), `lote` (archivo de átomos de un tipo),
  `agrupacion` (temas y características), `respaldo` (formato compartido PS/C#), `ediciones`,
  `textos`, `proyectos`, `comun` (definiciones compartidas). `REGLAS.md` se **genera**; no se edita.
- `datos/ediciones.json`: EditionID → familia. `datos/proyectos.json`: los 15 proyectos fuente.
- `i18n/<idioma>/<espacio>.json`: textos (espacios catalogo, ui, error). `es` es el idioma base y
  tiene que tener todas las claves; en el espacio catalogo no puede haber claves huérfanas.
- `atomos/<tipo>.json` (A2), `agrupacion/` (A4), `manual/` (átomos a mano, A2/A3).

## Reglas para escribir datos
1. **Nunca edites un id a mano.** Se deriva del núcleo (tipo, accion, objetivo, valor, tipo_dato)
   según el ADR 0003. `python -I herramientas/contrato/formatear.py <archivo>` lo recalcula y deja
   el archivo en forma canónica.
2. Forma canónica: claves ordenadas, 2 espacios, UTF-8 sin BOM, LF, salto final, solo enteros
   (REG_QWORD como cadena decimal, REG_BINARY como hex minúscula).
3. Arreglos que son conjuntos, ordenados: `relaciones.*`, `requisitos.*.incluye`,
   `efectos.directiva.pisable_por`, `procedencia` (por proyecto, archivo, línea, opción), átomos de
   un lote (por id), filas de tablas (por id).
4. Textos: solo claves de traducción, **derivadas del id**: `atomo.<id>.titulo|descripcion|advertencia|riesgo`,
   `tema.<id>.titulo|descripcion`, `caracteristica.<id>.titulo|descripcion`. El texto va en
   `i18n/es/catalogo.json`, redactado acá: nunca copiado ni parafraseado de una fuente (licencias R2).
5. Dos átomos sobre el mismo objetivo con distinto efecto se declaran en conflicto, en los dos
   sentidos.
6. Todo requisito y todo valor por defecto lleva evidencia (`fuente`, `nivel`, `referencia`).
   `codigo_proyecto` nunca es `verificado`.
7. Sin HKCR, sin comodines en nombres, rutas de archivo con unidad o `%VARIABLE%` en mayúsculas,
   GUID en minúscula sin llaves.
8. Procedencia: `proyecto` = id de `docs/licencias/fuentes.json`, con `spdx` y `clase`
   (`hecho` o `codigo_propio`; nada copiado en v1). Nunca un átomo con Hone como única fuente.
9. `comando` (opaco) es el último recurso: solo cuando el cambio no entra en ningún tipo
   estructurado. Lleva `alcance_regla: ALC-MANUAL` y lo justifica la procedencia.

## Para cambiar un esquema
1. ADR nuevo o actualizado.
2. Subir `x-version` en **todos** los esquemas según el ADR 0008 y `version_esquema` en datos y
   ejemplos.
3. Toda restricción nueva con nombre lleva `x-regla` + `$comment`; cada campo nuevo, `description`.
   Condicionales con `if/then/else`, no `oneOf`.
4. Ejemplo válido si es un tipo nuevo; al menos un caso inválido por regla nueva en
   `pruebas/esquema/invalidos/<clase>.json`.
5. `python -I pruebas/esquema/correr.py --escribir` (regenera REGLAS.md y vectores_id.json) y
   después sin `--escribir` hasta `RESULTADO: OK`.

## Métricas que el validador exige
Esquemas válidos contra el metaesquema; 100 % de campos con descripción; 100 % de documentos válidos
pasan; 100 % de casos inválidos fallan exactamente con las reglas esperadas; 100 % de reglas con al
menos un caso inválido; todos los tipos de átomo con ejemplo; REGLAS.md y vectores al día.
