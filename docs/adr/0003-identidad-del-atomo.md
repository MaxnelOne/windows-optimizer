# 0003. Identidad: id determinista derivado del núcleo normalizado

Estado: aceptado (A1), actualizado en T-004 (H-10, H-23, H-26, S-05).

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
- **Clave de propiedad** = `{tipo, objetivo normalizado, propiedad}`, donde la propiedad es lo que la
  acción toca (en un servicio: inicio, ejecución o existencia). Dos átomos con la misma clave y distinto
  id se contradicen: tienen que declararse en conflicto (R-REL-MISMO-OBJETIVO). `establecer_inicio` y
  `detener` sobre el mismo servicio no chocan. Un `eliminar_clave` choca con todo el que cree o escriba
  en esa clave o debajo. `comando` queda fuera: no se sabe qué toca.
- **Un cambio, una sola forma de escribirlo**, porque dos formas darían dos ids (H-23):
  - sin `Wow6432Node` en la ruta ni `ControlSet00N` (se usa `CurrentControlSet`);
  - `vista: 32` se rechaza, salvo en una **lista cerrada** de ramas que Windows redirige de verdad
    (D-12, R-REG-FORMA-UNICA). En las demás, las dos vistas son la misma clave y un cambio tendría dos
    ids (N-01). **En 1.0.0 la lista está vacía** (`RAMAS_VISTA_32` en `semantica.py`): ningún ajuste de
    la rebanada 1 la necesita. Cada rama que se agregue lleva acá el enlace a la documentación de
    Microsoft que dice que se redirige, y que no tiene adentro claves compartidas. Ampliar la lista es
    MENOR; achicarla, MAYOR. Los motores implementan igual la vista 32, para poder usar un catálogo
    MENOR posterior;
  - en HKU solo `.DEFAULT`, `S-1-5-19` y `S-1-5-20`; `S-1-5-18` es la misma clave que `.DEFAULT` y una
    persona se escribe con HKCU (R-REG-HKU);
  - si hay un tipo propio no se admite la forma por registro: servicios, tareas, reglas de firewall,
    esquemas de energía y BCD (R-REG-TIPO-ESPECIFICO).
- No entran en el id: textos, alcance, requisitos, efectos, reversión, detección ni procedencia.
  Reclasificar (A3) no cambia ids.
- Implementación de referencia: `herramientas/contrato/idatomo.py`. Vectores de prueba para otras
  implementaciones: `pruebas/esquema/vectores_id.json` (núcleo canónico, SHA-256 e id de cada ejemplo,
  más los casos difíciles de `nucleos_dificiles.json`: tildes y Ñ, emoji, caracteres de control, comando
  con CRLF y firewall desordenado).
- **Los motores no recalculan ids**: los leen. Solo los derivan las herramientas del catálogo.

## Alternativas
- `vista: 32` en todo lo que Windows redirige, menos las claves compartidas conocidas (la versión
  anterior, completada): si a la lista le falta una clave compartida, hay dos ids y corregirlo es MAYOR.
  Descartado (D-12).
- UUID aleatorio: no es reproducible. Descartado.
- Id legible elegido a mano (`telemetria.allowtelemetry`): choca entre proyectos y no escala a miles
  de átomos. Descartado (los nombres legibles viven en los textos).
- Hash completo de 64 hex: innecesario; 64 bits dan probabilidad de colisión ~10⁻⁹ con 10⁵ átomos, y
  R-ID-UNICO detecta cualquier colisión.
- `str.lower()`/`ToLowerInvariant()`: difieren en casos Unicode raros entre lenguajes. Descartado.

## Consecuencias
- Cambiar el valor de un átomo cambia su id: es otro cambio. Las referencias a ids viejos las marca
  el validador.
- Cambiar la normalización es un cambio MAYOR del contrato (cambian todos los ids).
