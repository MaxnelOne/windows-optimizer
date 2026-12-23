# T-018, parte 5: cierre de la 0.4.0

Revisé el commit del paquete (`01bad03`), el LEEME, los textos y el README de `tarea/T-018-publicacion-0.4` (`45972b7`).
[C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto del paquete: apto, sujeto a la prueba en la VM. El zip es igual al commit. El README tiene un medio (M-01):
las dos cifras de velocidad no tienen respaldo escrito.**

## El commit `01bad03`
- **Respecto de lo revisado (`b82e5dc`), en `src/` y `catalogo/`:** solo cambia `sistema.ps1`, de `version = '0.3.0'` a
  `'0.4.0'`. Fuera de eso cambian `README.md`, `get.ps1` (la huella pendiente) y un ensayo de VM nuevo (`una-cuenta.ps1`),
  que no van en el zip. [C]
- **Catálogo:** igual al de `19d5f04`, en la versión de catálogo 0.31.1. Trae el contrato `fd27ce5`. El manifiesto
  regenerado da los mismos bytes que el commit, y `correr.py` termina en `RESULTADO: OK`. [C]

## LEEME y textos
- `build/LEEME.txt` no oculta nada. Dice que lo que no se deshace o borra datos lleva un aviso resaltado y se confirma
  escribiendo SI. No nombra el superadministrador. [L]
- En `ui.json`, «ocultas» solo se usa para las opciones que no se pueden usar en ese equipo (RF-03). No hay texto de
  opciones avanzadas ni de superadministrador. [C]

## README (`45972b7`)
| Afirmación | Respaldo |
|---|---|
| «Las mismas opciones que la 0.3.0» y «299 opciones, que hacen 405 cambios» con su reparto | Los ids de opciones y cambios son los mismos que en `v0.3.0`. Componentes: 7 características y 1 capacidad, que suman 8. [C] |
| Las dos acciones del mismo plan figuran como irreversibles | Parte 4. [C] |
| Las aplicaciones que no tenés figuran como ya quitadas | Parte 4: ausente da `aplicado`. [C] |
| Revierte lo aplicado con la 0.1, la 0.2 o la 0.3 | Parte 4, con los motores de las tres etiquetas, en memoria. [C] |
| Abre alrededor de un 31 % más rápido | **No está escrito en ningún lado** (M-01). |
| Revertir todo tarda menos de la mitad | 21,7 → 8,7 s es un 40 %, así que la frase es cierta, pero **tampoco está escrito** (M-01). |

Además: la tabla de versiones ya no lista la 0.4, y el superadministrador figura en la 0.5, como pide P-52. [L]

### M-01 (medio, B y la orquestadora). Las cifras de velocidad del README no tienen dónde verificarse
No encontré el 31 % ni el 21,7 → 8,7 s en ningún archivo ni mensaje de commit de ninguna rama, ni en las notas compartidas.
Lo único escrito es lo de `4e39625` («unos 8,8 s en 5.1» antes del índice) y lo que medí yo en memoria. Lo mío no sirve
de respaldo: es otra medida (abrir y armar la lista, 12 equipos simulados, −26 % en 5.1 y −43 % en 7). Pido que B deje
la medición en el repo, con:
- qué se midió;
- en qué equipo y en qué versión de PowerShell;
- las 10 corridas alternadas, con cada valor;
- el commit de antes y el de después.

Por ejemplo, en `pruebas/pester/vm/ensayos/RESULTADOS.md` o en el mensaje del commit. Hasta entonces, el README afirma
algo que nadie puede repetir.

## El zip
Revisé `build/salida/Optimizer-Rebuild-0.4.0.zip` de `t-017-motor`: 2296218 bytes, armado el 22/12 a las 21:53, SHA-256
`b8cd7d038e9dff6737db9b5136300089db281225664828d2a71249f1e2a6dc6d`. B todavía no me había dicho cuál era el candidato:
**si el que pasa tiene otra huella, este punto hay que repetirlo.** [C]
- Tiene 52 archivos. Los 50 de `src/powershell` y `catalogo/` son iguales byte a byte a `01bad03`. Los otros dos son
  `LEEME.txt` y `LICENCIA.txt`, que se generan; el LEEME es la plantilla con «0.4.0».
- Todas las fechas son las del commit (21:31:44 −03), así que se puede volver a armar igual.
- El motor dice 0.4.0.
- No hay datos personales. Las búsquedas de usuario, correo y SID solo encuentran «notebook» y «maximo» como palabras
  comunes del catálogo.

## Cierre
- **El candidato de B es el mismo zip que revisé.** Está en el scratchpad de B y dice 2296218 bytes, SHA-256 `b8cd7d03…`.
  Calculé de nuevo la huella sobre ese archivo y da igual. B lo armó dos veces desde clones limpios, con la misma huella.
  [C]
- **La punta de `tarea/T-018-publicacion-0.4` (`4f2ce2e`)** solo cambia la hoja de ruta del README: la 0.5 pasa a ser
  Activar y desactivar, y la 0.6 el superadministrador (P-56). El zip no cambia. Ojo: el borrador del ADR 0024 de A
  (`f1a8fda`) todavía dice que Activar y desactivar va en la 0.6.0. [L]

Veredicto: el paquete 0.4.0 está apto, sujeto a la prueba en la VM. Queda abierto M-01: escribir la medición de velocidad
que cita el README.
