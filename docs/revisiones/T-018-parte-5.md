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

## M-01 cerrado (`e1a6ee0`, `0e3f05e`, README en `297ae03`)
- Las mediciones están en `pruebas/pester/mediciones/0.4/`: un README, los dos `.tsv` valor por valor y los guiones.
  Comparan `0722b54` (la 0.3.0) contra `286ec61`, con 10 corridas alternadas en procesos nuevos, en PowerShell 5.1 y 7.
- Recalculé las medianas desde los `.tsv` y coinciden con la tabla. [C] Abrir, que es leer el equipo más armar la lista:
  - en 5.1, de 2570 a 1776,5 ms, −30,9 %;
  - en 7, de 1115 a 767,5 ms, −31,2 %.
  Si en vez de sumar las medianas se toma la mediana de las sumas, da −29,2 % y −30,5 %; «alrededor de un 31 %» vale.
- Revertir 333 átomos, en 5.1: de 16 008,5 a 5477,5 ms, −66 %. Aplicar queda igual, con 5192,5 y 5162,5 ms. En 7, revertir
  baja solo un 15 %, de 8628 a 7305,5 ms. [C]
- El README de `tarea/T-018-publicacion-0.4` (`297ae03`) ya no dice 21,7 → 8,7 s. Ahora dice 5,5 s en lugar de 16 «con el
  PowerShell que trae Windows», medido sobre un equipo simulado, y enlaza la carpeta de mediciones. Esa rama ya contiene
  `e1a6ee0`, así que el enlace funciona. [C]
- Contra: la carga de CPU al empezar las corridas fue de 2 a 83 %, con dos VM prendidas. Pero las corridas se alternaron,
  y en 5.1 la diferencia de revertir supera cualquier rango (el peor «después», 8345 ms, contra el mejor «antes», 14 723 ms).
  La de apertura es más chica, aunque las medianas son estables entre 5.1 y 7.
- `get.ps1` (`0e3f05e`) solo cambia la huella: `PENDIENTE` pasa a ser la del candidato, `B8CD7D03…6DC6D`. Es lo único que
  difiere de `01bad03` fuera de las mediciones. Ninguno de los dos commits toca `src/` ni `catalogo/`. [C] No probé el
  rechazo con la huella alterada: eso lo informó B. [L]

Veredicto final: **el paquete 0.4.0 está apto, sujeto a la prueba en la VM.** No queda ningún hallazgo abierto.

## Prueba en la VM (`paquetes-real-561d` y `una-cuenta-808f`)
- **La falla es de la prueba, no del programa.** [C] El caso «una sola cuenta» elegía una aplicación aprovisionada que se
  pudiera quitar y que el plan grande no usara. En la VM de 26300, las 22 que se pueden quitar ya estaban en el plan
  («registra desde la imagen las que faltan en la cuenta: 22 de 22»). No quedó candidata, el nombre salió vacío y el caso
  no siguió. El programa no llegó a correr ese caso. `8e4b568` cambia solo la elección de la candidata y no se volvió a
  correr. Los otros 17 casos dan bien, y los 6 respaldos son válidos.
- **El ensayo aparte cubre todo lo que el caso no controló.** [C] El caso que no corrió tiene 5 controles (líneas 212 a
  232 de `paquetes-real.ps1`), y `una-cuenta-808f` corre el mismo código con BingWeather:
  - la condición de partida (solo en esta cuenta y en la imagen: `mia=True otras=0 aprovisionada=True`);
  - la confirmación con las dos en la sección de arriba;
  - las dos que dicen «No se puede deshacer»;
  - las dos aplicadas con `ninguna`;
  - que no quede ni en la cuenta ni en la imagen;
  - el respaldo 1.4.0.
  Todo da bien.
- **Mismo motor que el zip.** [C] La huella del motor que anotó `paquetes-real` (`fcfddc28…`) es la de `src/powershell` del
  worktree `t-017-motor`, que no tiene cambios sin commitear. Comparado con el zip `b8cd7d03…`, solo difiere en el número
  de versión de `sistema.ps1` (`'0.3.0'` contra `'0.4.0'`), que se usa solo en la cabecera y en el campo `motor` del
  respaldo. El catálogo es el mismo. El ensayo no anota la huella. Corrió a las 21:57 desde el mismo worktree, y desde
  `3745b42` el `src/` es igual al que dio esa huella. [L]
- **No falta ningún control** para la 0.4. Volver a correr `8e4b568` sirve para que la prueba quede sana en la 0.5, no para
  este veredicto.

## Prueba del zip en la VM (`paquete-36cf`)
- La corrida `20261223-000239-hyperv-paquete-36cf` usó el zip `b8cd7d03…` sin rearmarlo: es la huella que anota
  `resultado.json`. Da **OK, 4/4** [C]:
  - abre y muestra el detalle;
  - aplica `privacidad.publicidad`: sin clave → DWord 0 en `HKU` de la cuenta común;
  - la revierte: DWord 0 → sin clave;
  - no deja la copia.
- `d088b89` cambia solo la prueba. La cuenta común ya no se carga con una tarea programada, que en la VM de 26300 quedaba
  en cola: se crea su perfil con `Start-Process -Credential` y su colmena se carga de `NTUSER.DAT` en `HKU\<SID>`. Sigue
  comprobando lo mismo: que el motor vea la cuenta y escriba en su colmena, no en la del administrador. La colmena no la
  carga una sesión iniciada, pero el motor solo escribe en `HKU\<SID>` (ADR 0005), así que no cambia lo que se prueba. [L]

**Veredicto final de la 0.4.0: apta para publicar.** El zip, el README y la prueba en la VM están revisados, y no queda
ningún hallazgo abierto.
