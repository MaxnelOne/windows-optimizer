# catalogo/: convenciones del contrato de datos

Dueño: sesión A. Las demás sesiones leen esta carpeta y no la modifican.

## Qué hay
- `esquema/`: JSON Schema 2020-12. `atomo` (un cambio), `lote` (archivo de átomos de un tipo),
  `agrupacion` (temas y características), `respaldo` (formato compartido PS/C#), `manifiesto`,
  `ediciones`, `textos`, `proyectos`, `comun` (definiciones compartidas). `REGLAS.md` se **genera**; no se edita.
- `datos/ediciones.json`: EditionID → familia. `datos/proyectos.json`: las 14 fuentes admitidas.
- `manifiesto.json`: índice con hashes, generado (ADR 0012). `LICENCIA.md`: CC0-1.0 y su alcance.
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
   `requisitos.build.rangos`, `efectos.directiva.pisable_por`, `procedencia`, átomos de un lote (por id),
   filas de tablas (por id). Los comprueba R-ORDEN.
4. Los textos no van en el átomo: van en `i18n/es/catalogo.json` con claves **derivadas del id**
   (`atomo.<id>.titulo|descripcion|riesgo|advertencia`, `tema.<id>.…`, `caracteristica.<id>.…`; cuáles
   son obligatorias, ADR 0009). Redactados acá: nunca copiados ni parafraseados de una fuente.
5. Dos átomos que dejan distinta la misma propiedad del mismo objetivo se declaran en conflicto, en los
   dos sentidos. Un cambio de registro tiene una sola forma de escribirse (ADR 0003).
6. Todo requisito lleva evidencia (`fuente`, `nivel`, `referencia`).
   `codigo_proyecto` nunca es `verificado`.
7. Sin HKCR, sin comodines en nombres, rutas de archivo con unidad o `%VARIABLE%` en mayúsculas,
   GUID en minúscula sin llaves.
8. Procedencia (ADR 0010): `clase_fuente` `proyecto`, `microsoft` o `manual`. Buscá siempre el respaldo de
   Microsoft y marcá `respalda: cambio` solo si el documento dice el objetivo y el valor exactos. Un
   proyecto tiene que estar `solo_hechos` en `docs/licencias/fuentes.json`. HoneCtrl está excluido,
   también como fuente secundaria.
9. `comando` (opaco) es el último recurso: solo cuando el cambio no entra en ningún tipo
   estructurado. Lleva al menos una fuente `codigo_propio`: el código lo escribimos nosotros.
10. `tipo_dato` solo en `registro / establecer_valor`. Sin nulos: un campo sin dato se omite.
11. Solo se publican lotes sin tipos ni acciones provisionales (hoy, `registro` sin `eliminar_clave`).

## Para cambiar un esquema
1. ADR nuevo o actualizado.
2. Subir `x-version` en **todos** los esquemas según el ADR 0008 y `version_esquema` en datos y
   ejemplos.
3. Toda restricción nueva con nombre lleva `x-regla` + `$comment`; cada campo nuevo, `description`.
   Condicionales con `if/then/else`, no `oneOf`.
4. Ejemplo válido si es un tipo nuevo; al menos un caso inválido por regla nueva en
   `pruebas/esquema/invalidos/<clase>.json`.
5. Si cambia un comportamiento, vector en `pruebas/vectores/contrato/` y
   `herramientas/contrato/referencia.py` al día.
6. `python -I pruebas/esquema/correr.py --escribir` (regenera REGLAS.md y vectores_id.json) y
   después sin `--escribir` hasta `RESULTADO: OK`.

## Métricas que el validador exige
Esquemas válidos contra el metaesquema; 100 % de campos con descripción; 100 % de documentos válidos
pasan; 100 % de casos inválidos fallan exactamente con las reglas esperadas; 100 % de reglas con al
menos un caso inválido; todos los tipos de átomo con ejemplo; 100 % de vectores de comportamiento;
REGLAS.md, vectores de id y manifiesto al día.
