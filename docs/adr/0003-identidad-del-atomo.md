# 0003. Identidad: id determinista derivado del núcleo normalizado

Estado: aceptado (fase A1).

## Contexto
Los ids tienen que ser estables entre corridas del pipeline (A2), iguales cuando dos proyectos hacen
el mismo cambio, y distintos cuando el cambio es distinto. No pueden depender del orden de
extracción ni de textos.

## Decisión
`nucleo = {tipo, accion, objetivo normalizado, valor normalizado (si hay), tipo_dato (si hay)}`

`id = PREFIJO[tipo] + "-" + primeros 16 hex de SHA-256( JSON compacto canónico de nucleo )`

- JSON compacto canónico: claves ordenadas por punto de código, separadores `,` y `:` sin espacios,
  UTF-8 sin escapar no ASCII, solo escapes obligatorios de JSON (`\"`, `\\`, `\n`, `\r`, `\t`,
  `\b`, `\f`, `\u00xx` en minúscula para el resto de los de control). Solo enteros.
- Normalización del **objetivo**: toda cadena, a cualquier profundidad, pasa a minúscula **ASCII**
  (solo A–Z → a–z; el resto igual). Windows compara esas cosas sin distinguir mayúsculas; la
  minúscula ASCII no depende del idioma ni de la tabla Unicode de cada lenguaje.
- Normalización del **valor**: se conserva (REG_SZ distingue mayúsculas), salvo `comando` (CRLF/CR
  → LF, sin espacios al final de línea, sin líneas vacías al principio ni al final) y `firewall`
  `crear_regla` (se ordenan `perfiles`, `puertos_remotos`, `direcciones_remotas`).
- Prefijos: registro `reg`, servicio `svc`, tarea_programada `tsk`, appx `apx`,
  caracteristica_opcional `opt`, capacidad `cap`, archivo `fil`, hosts `hst`, firewall `fwl`, dns
  `dns`, defender `def`, energia `pwr`, arranque_bcd `bcd`, comando `cmd`.
- **Clave de objetivo** = SHA-256 del canónico de `{tipo, objetivo normalizado}`. Dos átomos con la
  misma clave y distinto id actúan distinto sobre lo mismo: tienen que declararse en conflicto
  (R-REL-MISMO-OBJETIVO).
- No entran en el id: textos, requisitos, efectos, reversión, procedencia, estado. Reclasificar (A3)
  no cambia ids.
- Implementación de referencia: `herramientas/contrato/idatomo.py`. Vectores de prueba para otras
  implementaciones: `pruebas/esquema/vectores_id.json` (núcleo canónico, SHA-256 e id de cada
  ejemplo).

## Alternativas
- UUID aleatorio: no es reproducible. Descartado.
- Id legible elegido a mano (`telemetria.allowtelemetry`): choca entre proyectos y no escala a miles
  de átomos. Descartado (los nombres legibles viven en `textos`).
- Hash completo de 64 hex: innecesario; 64 bits dan probabilidad de colisión ~10⁻⁹ con 10⁵ átomos, y
  R-ID-UNICO detecta cualquier colisión.
- `str.lower()`/`ToLowerInvariant()`: difieren en casos Unicode raros entre lenguajes. Descartado.

## Consecuencias
- Cambiar el valor de un átomo cambia su id: es otro cambio. Las referencias a ids viejos las marca
  el validador.
- Cambiar la normalización es un cambio MAYOR del contrato (cambian todos los ids).
