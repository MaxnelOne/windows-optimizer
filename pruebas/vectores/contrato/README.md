# Vectores de comportamiento del contrato

Casos con entrada y resultado esperado que fijan lo que los ADR 0004 a 0008, 0011, 0012 y 0019 dicen en
prosa. Los comprueba la implementación de referencia (`herramientas/contrato/referencia.py`) cada vez
que corre `python -I pruebas/esquema/correr.py`, y los motores PowerShell y C# tienen que dar lo mismo.
Son inventados: no salen del catálogo real. Los de los átomos reales están en `pruebas/vectores/catalogo/`.

## Formato común
`{formato, version_esquema, tema, adr, atomos?, casos: [{caso, hallazgo, …, espera}]}`. `atomos` da un
nombre a cada átomo y los casos usan ese nombre. Los átomos traen solo lo que los motores leen (sin
`procedencia`). `hallazgo` es el hallazgo (`docs/revisiones/`) o la decisión (`docs/BACKLOG.md`) que el caso
cierra.

Los archivos `provisional-*` llevan `estado: provisional`: son de `eliminar_clave`, que todavía puede
cambiar (D-09). Un motor que no la implementa corre solo los de filtro y de reversión de una entrada.
Que los vectores distinguen un motor equivocado lo comprueba
`python -I pruebas/esquema/motores_equivocados.py`.

| Archivo | `tema` | Entrada | `espera` |
|---|---|---|---|
| `codificacion.json` | codificacion | `crudo`: número de tipo y bytes | su forma legible, que codificada da el mismo `crudo`; `null` si no tiene |
| `deteccion-registro.json` | deteccion | átomo, registro, usuario destino | estado de detección |
| `ida-y-vuelta-registro.json` | ida_y_vuelta | átomo, registro; opcional `cambios_externos` entre aplicar y revertir (`borrar` borra la clave), y `confirma` | ver abajo |
| `reversion-varias.json` | reversion_varias | átomos que se aplican en orden y posiciones que se revierten; opcionales `falla_respaldo` y `cancela` (posición de la entrada en curso) | los intentos que quedaron guardados |
| `sesion.json` | sesion | átomos en el orden del plan; opcionales `opciones` (`mostrar_irreversibles`: el interruptor, ADR 0021; con P-46 la interfaz siempre lo activa), `cambios_entre_fases` (lo que otro programa tocó entre la captura y la escritura), `falla_respaldo` y `cancela` (posición del átomo en curso, o `preparar` si fue antes del primer cambio) | ver abajo |
| `espacio.json` | espacio | `tamano` del respaldo listo para guardar, largo de las claves creadas por entrada y bytes libres. Con `operacion: aplicar`, lo que se pide para aplicar (D-15), con `otros` = bytes de los demás respaldos con `claves_restantes`; sin ese campo, la cuenta de una sola operación, que es la de revertir | los bytes necesarios y si alcanza |
| `reversion-entrada.json` | reversion_entrada | una entrada de respaldo entera, `motor_acciones` y el registro | el intento; `null` si la entrada no se revierte |
| `deshecho-por-fuera.json` | deshecho | átomo, su `deteccion` y las entradas de todos los respaldos, de la más vieja a la más nueva; `usuario_destino` de una entrada, si es otro | `true` si hay que avisar (RF-10) |
| `filtro.json`, `compatibilidad.json` | filtro | `entorno`, `opciones`, `detecciones` | motivo por átomo; `null` si se muestra |
| `plan.json` | plan | `seleccion` de características; `agrupacion` está al final del archivo | `orden` y `arrastrados`, o `conflictos`; con `resultados`, también el resultado de cada átomo |
| `requiere.json` | requiere | `[resultado, requiere]` por entrada | lo único que se pide al terminar |
| `interrupcion.json` | interrupcion | `[resultado guardado, detección actual]` por entrada | resultado al cerrar |
| `apertura.json` | apertura | `manifiesto` y `contenido` de los archivos, o la versión de un respaldo | `usar` o `rechazar` |
| `respaldo-anterior.json` | respaldo_anterior | un respaldo entero que escribió una versión anterior (P-57), el registro y, si hace falta, el equipo | `apertura` (`entero`), los intentos al revertir en orden inverso y cómo queda todo |
| `ajuste.json` | ajuste | un ajuste, las detecciones de sus átomos y cuáles se ven (ADR 0024) | `estado` y `valor` |
| `carpetas.json` | carpeta | qué hay en una carpeta de la raíz al abrir: `respaldo` (`entero` o `ilegible`) y `temporal` (`entero`, `cortado` o `ilegible`); sin el campo, el archivo no está en la lista de la carpeta. En lugar de cómo está, puede traer `{texto}`: el motor tiene que clasificarlo. `listable: false`: no se pudo listar. `estado` del respaldo o, si falta, del temporal; `reserva` y `otros` archivos | la `accion` y qué se `borra` antes de terminar: `cerrar` la sesión, `recuperar_y_cerrar` o `recuperar_y_usar` desde el temporal, `usar`, `saltear` con aviso o `borrar_carpeta` |
| `vista-registro.json` | vista | `registro` es lo que lee el motor y `registro_independiente`, lo que lee otro proceso (si falta, lo mismo); `fallas`, `fallas_independiente` y `simulacion` | la `accion` al abrir (`seguir`, `bloquear` o `avisar`) y los átomos que `difieren` o quedaron `sin_comparar` |
| `arbol.json` | arbol | `marcadas`, `entorno`, `opciones`, `detecciones`; opcional `toca`, el nodo que se marca o desmarca; `agrupacion` está en el archivo | sin `toca`, el árbol que se muestra; con `toca`, las `marcadas` que quedan, las `desmarcadas` por excluirse, las que hay que `elegir` a mano y el orden del `plan` |
| `arbol-orden.json` | arbol | igual que `arbol.json`, con `orden` en algunas opciones y conjuntos (ADR 0018, contrato 1.1.0) | igual; el `plan` sigue por id |
| `raiz-respaldos.json` | raiz | propiedades de la carpeta encontrada | `crear`, `usar` o `rechazar` |
| `*-servicios-y-tareas.json` | deteccion, ida_y_vuelta, sesion y filtro | igual que los de registro, con `equipo` (contrato 1.2.0, ADR 0019) | igual, con `equipo_aplicado` y `equipo_final` |
| `*-aplicaciones-y-caracteristicas.json` | deteccion, ida_y_vuelta, sesion y filtro | igual, con `equipo` de aplicaciones, características, capacidades y comandos (contrato 1.3.0, ADR 0021) | igual |

**Leerlos desde PowerShell.** El nombre `""` es el valor predeterminado de una clave, y `ConvertFrom-Json` no
admite una propiedad sin nombre. Hay que leerlos como diccionario: `-AsHashtable` en PowerShell 7 y
`JavaScriptSerializer` en 5.1. `pruebas/esquema/leer_con_powershell.ps1` lo hace en los dos.

## Registro simulado
`registro` es `{clave: {nombre: valor}}`. El valor es `{tipo, datos}`, tal cual lo guarda Windows, o
`{tipo_dato, valor}`, que se codifica según el ADR 0004 antes de usarlo; se comparan siempre los bytes. La
clave empieza con `HKLM`, `HKLM(32)` (vista de 32 bits) o `HKU\<sid>`; las claves intermedias existen
aunque no se escriban. Si no hay ninguna clave de un `HKU\<sid>`, esa colmena no está cargada. `fallas`
marca una clave `ilegible` (no se puede leer), `ilegible_al_releer` (deja de poder leerse después de
escribirla) o que `no_conserva` lo escrito sin dar error.
Para la lectura de otro proceso (ADR 0016), una clave `privada` es una en la que lo que escribe el motor lo ve solo él, y
`sin_independiente`, una que esa lectura no puede comparar. `fallas_al_revertir` (en `reversion_varias`) vale desde que
termina de aplicar, y `cambios_antes_de` es lo que otro programa toca antes de revertir la posición `en`; borrar
`HKU\<sid>` es descargar esa colmena.

## Servicios y tareas simulados
`equipo` es `{servicios: {nombre: {…}}, tareas: {ruta completa: {…}}}`. Un servicio tiene `inicio` (`automatico`, `manual` o
`deshabilitado`), `retrasado` (la marca de inicio diferido; si falta, no la tiene), `en_ejecucion` y `clase` (`servicio` si
falta, `plantilla`, `instancia` o `controlador`); una tarea, `habilitada`. `falla`: `ilegible`, `acceso_denegado` al
escribir, o `no_conserva` lo escrito sin dar error. En `cambios_externos` y `cambios_entre_fases`, un elemento con `equipo`
cambia esos campos, y `null` borra el servicio o la tarea. Si falta `equipo_aplicado` o `equipo_final`, quedó **igual que
al empezar**. Los casos sin `registro` ni `usuario_destino` no los usan.

## Aplicaciones, características, capacidades y comandos simulados (ADR 0021)
En el mismo `equipo`: `apps: {nombre: {instalado, aprovisionado}}`; `caracteristicas` y `capacidades: {nombre: {estado}}`, con los
estados de DISM y los pendientes (`<estado>_pendiente`). Una característica madre trae `hijas: [nombres]`: apagarla apaga las hijas y
encenderla no las enciende. Con `reinicio_para_encender: true`, apagarla deja `apagada_sin_reiniciar: true` y encenderla da
`REINICIO_PENDIENTE` hasta reiniciar (el caso puede traer la marca puesta). `comandos` va **por id del átomo**, no por intérprete: `{id: {actual, deja}}`. Es una simulación del
valor que cambia el comando: la captura lee `actual`, aplicar deja `deja` y revertir repone el valor inicial. El código del átomo
(su consulta, su captura, su reversión) **no se ejecuta**: el estado lo dice el `equipo` del caso, aunque la consulta del átomo
de ejemplo sea `exit 1`. Un motor de verdad prueba esos casos con un comando simulado, no corriendo el código del vector. `falla`
suma `codigo_salida` y `tiempo` para los comandos.

## Respaldo y sesión
`falla_respaldo` dice cuándo no se puede guardar el respaldo (P-17, D-10): `preparar` (en `sesion`) o
`inicio` (en `reversion_varias`), antes de empezar; o `{"en": posición, "reserva": sí o no}`, al anotar ese
resultado o ese intento. Sin reserva es también lo que deja un corte de luz.

En `sesion` se aplica el plan; si el respaldo quedó `en_curso` se cierra como al volver a abrir
(`al_reabrir`); y se revierte todo en orden inverso. `espera` lleva `estado` y `entradas`, como quedaron en
el disco (`null` si no se llegó a guardar), `intentos` y los dos registros, con la misma regla que
`ida_y_vuelta`. Opcional `irreversibles`: los átomos que el respaldo guardó sin reversión (`estrategia` `ninguna`), que la
confirmación cuenta entre los que no se deshacen (ADR 0022).

En `ida_y_vuelta`, `espera` lleva `resultado`, `error`, `estado_previo`, `registro_aplicado`,
`reversion` y `registro_final`. Si falta `registro_aplicado` o `registro_final`, el registro quedó
**igual que al empezar**: eso es lo que demuestra que revertir no deja restos. Si falta
`estado_previo`, el caso no lo afirma.
