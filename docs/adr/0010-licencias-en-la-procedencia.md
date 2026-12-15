# 0010. Licencias y fuentes en la procedencia

Estado: aceptado (A1), reescrito en T-004 (H-07, H-22, P-04, P-05, P-08, RF-13, RF-14).

## Contexto
El usuario decidió: código GPL-3.0-or-later (P-04), catálogo CC0 sin exigir atribución y nada copiado
(P-08, RF-13), HoneCtrl excluido (P-05), y la documentación de Microsoft como fuente preferida de los
hechos (RF-14). Las reglas completas son de la sesión E (`docs/licencias/`). El validador tiene que
fallar cuando no se cumplen.

## Decisión
**Catálogo CC0-1.0**: texto en `catalogo/LICENSES/CC0-1.0.txt` y alcance en `catalogo/LICENCIA.md`.
`ui.json`, `error.json` y los esquemas van con el código.

**Tres clases de fuente** (`procedencia[].clase_fuente`), cada una con sus campos y ninguno ajeno:

| `clase_fuente` | Para qué | Campos |
|---|---|---|
| `proyecto` | dónde se descubrió el cambio | `proyecto`, `commit`, `archivo`, `linea`, `opcion`, `extractor`, `spdx` |
| `microsoft` | documentación oficial del hecho | `documento`, `referencia`, `identificador`, `version`, `respalda` |
| `manual` | material de este repo | `archivo`, `opcion` |

- `documento`: `admx`, `policy_csp`, `learn` o `ayuda_cmdlet`. `referencia`: el nombre del `.admx`, o una
  URL https de `microsoft.com` o de `github.com/MicrosoftDocs`.
- `respalda`: `cambio` si el documento dice exactamente el objetivo y el valor; `relacionado` si documenta
  la función pero no el dato. **La métrica de RF-14 cuenta los átomos con al menos un `cambio`.**
- `clase`: `hecho` o `codigo_propio`. `codigo_propio` solo con `manual`, y todo `comando` lleva al menos
  una fuente así: alguien de este repo afirma que lo escribió.

**Fuentes admitidas**: `catalogo/datos/proyectos.json` tiene exactamente los proyectos con
`permitido_tomar.estado = solo_hechos` en `docs/licencias/fuentes.json` (R-PRY-LICENCIAS), y toda
procedencia tiene que ser de uno de ellos (R-PROC-PROYECTO). **Cualquier otro estado** (`dudoso`,
`excluido` o uno futuro) es no permitido, también como fuente secundaria. Hoy son 14.

**No se guardan** `url` (se deriva de repo + commit + archivo + líneas) ni la fecha de extracción, que
rompería la igualdad entre corridas (RNF-01); va en el informe de cada corrida. E lo aceptó.

La coincidencia de `commit` y `spdx` con `fuentes.json` y el umbral de palabras iguales los comprueba el
pipeline, que es quien tiene los clones (T-005 y T-006).

## Alternativas
- Nombrar a HoneCtrl en una regla propia: si E excluye otra fuente, habría que cambiar el validador. La
  lista de estados permitidos lo resuelve sola.
- Mantener `codigo_copiado`, `texto_copiado` y `pendiente_licencia`: P-08 descartó copiar (S-06).
- Poner a Microsoft como un proyecto más: no tiene commit, líneas ni SPDX de un repo. Descartado.

## Consecuencias
- Si E cambia el estado de una fuente, el validador falla hasta alinear `proyectos.json` y los átomos.
- El contrato es más estricto que las reglas de E en un punto: `codigo_propio` nunca lleva
  `clase_fuente: proyecto`. La idea tomada de un proyecto se anota como otra fuente, con `clase: hecho`.
