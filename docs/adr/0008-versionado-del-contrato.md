# 0008. Versionado, partes provisionales y compatibilidad

Estado: aceptado (A1), actualizado en T-004 (S-01, D-05, H-08).

## Contexto
Los motores y las herramientas avanzan por separado. Hace falta saber cuándo un catálogo nuevo rompe un
motor viejo y cuándo un respaldo viejo sigue siendo restaurable. Congelar los 14 tipos antes de usarlos
obligaría a subir la versión MAYOR en cada rebanada.

## Decisión
**Versión.** Cada esquema declara `x-version` (semver) y cada documento, `version_esquema`. Todos los
esquemas suben juntos.
- **MAYOR**: un documento válido antes puede dejar de serlo, o cambia el significado de algo (id,
  semántica de un tipo, codificación, orden de los motivos del filtro).
- **MENOR**: solo agrega (campo opcional, tipo, acción, valor de enum, familia).
- **PARCHE**: descripciones, comentarios y ejemplos.

**Estado** (`x-estado`). En la raíz de cada esquema: `candidato` o `congelado`. Dentro, solo
`provisional`, que se hereda hacia abajo.
- Se congela el **núcleo** y el tipo **`registro`**. Los otros 13 tipos son provisionales (D-05).
- Una parte provisional puede cambiar **sin** subir MAYOR, hasta que se cierra su rebanada. Cerrarla es
  quitar su `x-estado: provisional`, en una versión MENOR.
- El manifiesto no publica lotes de un tipo provisional (R-MAN-PROVISIONAL, ADR 0012). Por eso ningún
  motor publicado recibe algo que todavía puede cambiar.
- `correr.py` informa cuántas reglas y campos hay de cada estado.
- Pasar de `candidato` a `congelado` lo confirma la orquestadora después de la revisión de R. Hasta
  entonces, lo que R pida se corrige dentro de 1.0.0.

**Un motor frente a un catálogo o respaldo más nuevo:**

| Qué encuentra | Qué hace |
|---|---|
| MAYOR distinta de la suya | rechaza el catálogo o el respaldo entero, con aviso |
| clave o valor desconocido en un **campo crítico** | oculta **ese átomo** con `MOTOR`; el resto del lote sigue |
| clave desconocida en cualquier otro lugar | la ignora |
| `efectos.requiere` desconocido | lo trata como `reiniciar` |
| `efectos.riesgo` desconocido | lo trata como `alto` |
| `caracteristica.aplicacion` desconocida | oculta la característica |
| `caracteristica.recomendacion` desconocida | la trata como `avanzada` |
| algo desconocido en una entrada del respaldo | no revierte **esa entrada** (`omitido`, `NO_SOPORTADO_EN_MOTOR`); sigue con las demás |

Campos críticos: `tipo`, `accion`, `objetivo`, `valor`, `tipo_dato`, `alcance`, `deteccion`,
`reversion`, `requisitos` y `relaciones`, a cualquier profundidad, salvo `evidencia` y `motivo`, que no
cambian lo que se hace. A cambio, **el contrato promete** que todo lo que cambie el efecto de un átomo
se agregará dentro de un campo crítico, nunca como un campo nuevo en la raíz.

En C#, leer los enums como texto y comprobarlos después: con `JsonStringEnumConverter` un valor nuevo
lanza una excepción y se pierde el lote.

Vectores: `pruebas/vectores/contrato/compatibilidad.json`.

## Alternativas
- Congelar los 14 tipos: 61 reglas que nadie usó todavía. Descartado (S-01).
- Esquemas separados por estado: duplica `$ref` y parte los tipos en dos archivos. Descartado.
- Ignorar lo desconocido siempre: el motor viejo aplicaría otra cosa sin avisar (H-08). Descartado.
- Rechazar todo el catálogo ante algo desconocido: cada versión MENOR rompería a todos. Descartado.

## Consecuencias
- Todo cambio de esquema viene con su ADR (nuevo o actualizado) y su subida de versión.
- La regla de campos críticos no se puede agregar después: los motores publicados ya la tienen que
  cumplir. Por eso entra en 1.0.0.
