# 0004. Semántica por tipo: detección derivada, aplicación, captura y restauración

Estado: aceptado (A1), reescrito en T-004 (H-05, H-06, H-12, H-17, P-15). Congelado para `registro`,
salvo `eliminar_clave`; provisional para esa acción y los otros 13 tipos (ADR 0008).

## Contexto
Un átomo estructurado no trae código: los dos motores (PS y C#) tienen que interpretar los datos de
la misma manera. Si cada motor decide por su cuenta qué significa "aplicado", los resultados
difieren. Esta tabla es contrato y se prueba con vectores que corren los dos motores.

## Decisión
**Estados de detección**, iguales en los dos motores:

| Estado | Significado |
|---|---|
| `aplicado` | el objetivo ya está como el átomo lo deja |
| `no_aplicado` | está distinto y el átomo se puede aplicar |
| `no_aplicable` | la acción necesita algo que no existe en este equipo; el átomo se oculta |
| `desconocido` | no se pudo leer; se muestra con aviso |

**Para las acciones que eliminan, ausente = `aplicado`, siempre** (H-05). `no_aplicable` queda solo para
las que necesitan que el objetivo exista, y cada fila dice cuándo.

### `registro`
Nunca es `no_aplicable`: una clave o un valor que falta se puede crear.

| Acción | Aplicado si | Aplicar |
|---|---|---|
| establecer_valor | el valor existe y su tipo y sus bytes son los de codificar `tipo_dato` y `valor` | crear las claves que falten y escribir ese tipo y esos bytes |
| eliminar_valor | el valor no existe (tampoco si falta la clave) | borrar el valor; la clave queda |
| crear_clave | la clave existe | crear la clave y las que falten arriba |
| eliminar_clave (provisional, D-09) | la clave no existe | borrar la clave con todo lo que tiene |

Captura y restauración: ADR 0007.

**Leer y escribir en crudo** (P-15). Un valor es un **número de tipo y sus bytes**. Los dos motores leen y
escriben con `RegQueryValueExW` y `RegSetValueExW`, que no interpretan nada: ni expanden REG_EXPAND_SZ
ni le ponen signo a un DWORD. La API de .NET y `Get-ItemProperty` no sirven: en la HKCU de un equipo
real, el 2,2 % de los valores no se puede reponer idéntico con ellas (`docs/revisiones/T-004.md`).

`tipo_dato` y `valor` del átomo pasan a bytes así:

| `tipo_dato` | Número | `valor` en el JSON | Bytes |
|---|---|---|---|
| REG_NONE | 0 | hexadecimal en minúscula | esos bytes |
| REG_SZ | 1 | texto | UTF-16LE + un nulo final |
| REG_EXPAND_SZ | 2 | texto, sin expandir | UTF-16LE + un nulo final |
| REG_BINARY | 3 | hexadecimal en minúscula | esos bytes |
| REG_DWORD | 4 | entero de 0 a 4294967295 | 4 bytes, el menos significativo primero |
| REG_MULTI_SZ | 7 | lista de textos | cada texto en UTF-16LE + un nulo, y un nulo más al final; vacía: un solo nulo |
| REG_QWORD | 11 | entero como cadena | 8 bytes, el menos significativo primero |

- "Nulo" son dos bytes en cero. La codificación es **uno a uno**: por eso un texto no lleva U+0000 y una
  lista no lleva textos vacíos (R-VALOR-COHERENCIA). Si no, dos átomos distintos escribirían lo mismo.
- **De bytes a forma legible** (`tipo_dato` y `valor` en el respaldo): existe solo si volver a codificarla
  da los mismos bytes. Un texto sin nulo final, de 0 bytes, con cantidad impar de bytes o con UTF-16
  inválido, una lista sin doble cierre o con un texto vacío, un DWORD que no tiene 4 bytes y un tipo fuera
  de la tabla no tienen forma legible. El decodificador tiene que fallar con UTF-16 inválido, no
  reemplazarlo.
- **Comparación: mismo número de tipo y mismos bytes**, sin excepciones. Un SZ con el mismo texto y sin
  nulo final da `no_aplicado` y se reescribe: es inofensivo e igual en los dos motores. Los nombres de
  claves y de valores se comparan sin distinguir mayúsculas.
- El valor predeterminado es `nombre: ""`, y solo existe si fue escrito.
- La vista se abre explícitamente (`RegistryView`), sin depender de si el proceso es de 32 o 64 bits.

Vectores: `codificacion.json`, `deteccion-registro.json` e `ida-y-vuelta-registro.json` en
`pruebas/vectores/contrato/`.

**Tres cuidados con las funciones de Windows**, medidos en la máquina virtual (T-009a, ADR 0015). Ninguna avisa:
- **Escribir un valor**: `RegSetValueExW` mira los dos bytes que siguen en memoria a los datos. Si el tipo es 1 o
  2, los datos no terminan en nulo y lo que sigue son ceros, guarda un nulo de más. Se le pasa memoria propia con
  **dos bytes `ff` después de los datos**, que no se cuentan en el largo. Un `byte[]` de .NET no alcanza.
- **Borrar una clave**: se abre con `REG_OPTION_OPEN_LINK` y se borra con `NtDeleteKey`, **nivel por nivel**, de
  la más profunda a la menos profunda. `RegDeleteTreeW`, `RegDeleteKeyExW`, `DeleteSubKeyTree`, `Remove-Item` y
  `reg delete` borran datos o la clave de **destino** de un enlace. Vale también para las claves vacías que se
  limpian al revertir.
- **Rutas de más de 32 niveles**: abrirlas o crearlas de una vez da error 87. Se baja de a tramos.

### Los otros 13 tipos (provisional)
Cada fila se cierra en la rebanada de su tipo, con su columna "aplicar" y sus vectores. Las propuestas
de la revisión que faltan incorporar están en el ADR 0013 (H-16 a H-19 y H-24).

| Tipo / acción | Aplicado si | No aplicable si | Estado previo | Restaurar |
|---|---|---|---|---|
| servicio / establecer_inicio | `Start` (+`DelayedAutostart`) de `HKLM\SYSTEM\CurrentControlSet\Services\<n>` coincide: 0 arranque, 1 sistema, 2 automatico (con DelayedAutostart=1: automatico_retrasado), 3 manual, 4 deshabilitado. Con `por_usuario`: la plantilla y todas las instancias `<n>_*` | el servicio no existe | existia, inicio, en_ejecucion, instancias | escribir el inicio previo (por registro, para no depender de `sc`/`Set-Service` con servicios protegidos) |
| servicio / detener, iniciar | el servicio no está / está en ejecución | el servicio no existe | en_ejecucion | iniciar / detener |
| servicio / eliminar | la clave del servicio no existe | nunca | existia, clave (árbol) | recrear la clave; efecto tras reiniciar |
| tarea_programada / deshabilitar, habilitar | la tarea existe y está deshabilitada / habilitada | la tarea no existe | existia, habilitada | volver a la habilitación previa |
| tarea_programada / eliminar | la tarea no existe | nunca | existia, habilitada, xml | registrar el XML |
| appx / desinstalar (usuario) | el usuario destino no tiene paquete con ese Name | nunca | instalado, aprovisionado, nombre_completo | reinstalar solo si hay fuente (Tienda/winget); si no, `no_reversible` |
| appx / desinstalar (todos_usuarios) | ningún perfil lo tiene | nunca | igual | igual |
| appx / desaprovisionar | no está en la lista de aprovisionados | nunca | igual | igual |
| caracteristica_opcional | estado DISM: habilitar → Enabled; deshabilitar → Disabled o DisabledWithPayloadRemoved; deshabilitar_quitando_carga → DisabledWithPayloadRemoved | DISM no la conoce | estado | volver al estado previo (puede necesitar fuente si se quitó la carga) |
| capacidad / agregar, quitar | Installed / NotPresent | DISM no la conoce | estado | volver al estado previo (necesita fuente o Windows Update) |
| archivo / eliminar | la ruta no existe | nunca | existia, copia (si se respaldó) | restaurar la copia |
| archivo / renombrar | la ruta original no existe y la hermana con nombre `valor` sí | no existe la original ni la renombrada | existia, nombre_anterior | renombrar de vuelta |
| archivo / vaciar_carpeta | nunca: siempre `no_aplicado` | la carpeta no existe | existia | no reversible (datos_eliminados) |
| hosts / agregar_entrada | hay una línea no comentada con IP = `valor` y el dominio entre sus nombres | nunca | lineas (las que mencionaban el dominio) | quitar las líneas agregadas y reponer las previas |
| hosts / quitar_entrada | ninguna línea no comentada nombra el dominio | nunca | lineas | reponer las líneas |
| firewall / crear_regla | existe una regla con ese Name y sus propiedades = `valor` | nunca | existia, habilitada, regla | si no existía, borrarla; si existía, reponer su definición |
| firewall / eliminar_regla | no existe | nunca | igual | recrear |
| firewall / habilitar_regla, deshabilitar_regla | la regla existe con Enabled = true / false | la regla no existe | existia, habilitada | volver al Enabled previo |
| dns / establecer_servidores | cada adaptador del conjunto tiene exactamente `valor`, en ese orden | no hay adaptadores del conjunto | adaptadores (guid, origen, servidores) | reponer servidores u origen DHCP por adaptador |
| dns / restablecer_automatico | cada adaptador del conjunto toma DNS de DHCP | no hay adaptadores del conjunto | igual | igual |
| defender / establecer_preferencia | `Get-MpPreference`.<preferencia> = `valor` | Defender no está | valor | escribir el valor previo |
| defender / agregar_exclusion, quitar_exclusion | el elemento está / no está en la lista de la clase | Defender no está | existia | agregar o quitar |
| energia / establecer_indice | el índice AC/DC del esquema (si `activo`, el activo al detectar) = `valor` | el esquema o la configuración no existe | esquema (resuelto), valor | escribir el índice previo en ese esquema |
| energia / activar_esquema | el esquema activo es ese GUID | el esquema no existe | esquema_activo | activar el previo |
| arranque_bcd / establecer | el elemento de la entrada existe y su valor = `valor` (sin distinguir mayúsculas) | la entrada no existe | existia, valor | reponer el valor o borrarlo |
| arranque_bcd / eliminar_valor | el elemento no está definido | la entrada no existe | igual | igual |
| comando / ejecutar | según `deteccion`; con `no_detectable`, nunca | nunca | (nada) | ejecutar `codigo_reversion` copiado en la entrada |

### Común a todos
- Toda aplicación **relee y vuelve a detectar**; `aplicado` solo si la detección posterior da
  `aplicado`. Se exceptúan los que nunca se detectan como aplicados (`comando` con `no_detectable` y
  `archivo / vaciar_carpeta`).
- Si la escritura no dio error pero no quedó (Tamper Protection, claves protegidas), el resultado es
  `fallido` con `PROTEGIDO`. Si la relectura falla, es `fallido` con `ACCESO_DENEGADO`: se intentó
  escribir y se puede revertir (N-05).
- `comando` con `consulta`: la forma de responder se cierra en su rebanada (H-18).
- Cambios revertidos por fuera (RF-10): ADR 0011.

## Alternativas
- `no_aplicable` para todo objetivo ausente (versión anterior): un motor desinstalaba con éxito, releía
  `no_aplicable` e informaba un fallo. Descartado.
- Comparar el valor interpretado (número, texto, lista) en lugar de los bytes: da por igual lo que no lo
  es y obliga a otra regla por tipo. Descartado (P-15).
- Que cada motor defina su detección: resultados distintos entre PS y C#. Descartado.
- Detección por código en cada átomo también para los estructurados: no portable a C#. Descartado.

## Consecuencias
- Cada rebanada agrega los vectores de las filas que cierra.
- Cambiar una fila es un cambio del contrato (MENOR si agrega, MAYOR si cambia significado).
