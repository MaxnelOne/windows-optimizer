# 0004. Semántica por tipo: detección derivada, aplicación, captura y restauración

Estado: aceptado (fase A1).

## Contexto
Un átomo estructurado no trae código: los dos motores (PS y C#) tienen que interpretar los datos de
la misma manera. Si cada motor decide por su cuenta qué significa "aplicado", los resultados
difieren. Esta tabla es contrato: la sesión A4 la convierte en vectores de prueba
(`pruebas/vectores/`) que corren los dos motores.

## Decisión
La detección devuelve uno de cuatro estados, iguales en los dos motores:

| Estado | Significado |
|---|---|
| `aplicado` | el objetivo ya está como el átomo lo deja |
| `no_aplicado` | el objetivo existe y está distinto |
| `no_aplicable` | el objetivo no existe en este equipo (servicio, tarea, característica, regla o paquete ausente) y la acción no lo crea; el átomo se oculta |
| `desconocido` | no se pudo leer (acceso denegado, error); se muestra con aviso |

Con `deteccion.modo = no_detectable` el estado es siempre `no_aplicado`. Con `consulta` (solo
opacos), el código devuelve `$true` → aplicado, `$false` → no_aplicado, error → desconocido.

Detección `derivada`, captura previa (lo que va a `estado_previo` del respaldo) y restauración:

| Tipo / acción | Aplicado si | Estado previo | Restaurar |
|---|---|---|---|
| registro / establecer_valor | el valor existe, su tipo = `tipo_dato` y su dato = `valor` (DWORD/QWORD numérico, SZ exacto, MULTI_SZ elemento a elemento, BINARY byte a byte) | existia, tipo_dato, valor | si existía, escribirlo; si no, borrar el valor |
| registro / eliminar_valor | el valor no existe | igual | igual |
| registro / crear_clave | la clave existe | existia | si no existía, borrarla solo si sigue vacía; si no, informar |
| registro / eliminar_clave | la clave no existe | existia, arbol (subárbol completo) | recrear el árbol |
| servicio / establecer_inicio | `Start` (+`DelayedAutostart`) de `HKLM\SYSTEM\CurrentControlSet\Services\<n>` coincide: 0 arranque, 1 sistema, 2 automatico (con DelayedAutostart=1: automatico_retrasado), 3 manual, 4 deshabilitado. Con `por_usuario`: la plantilla y todas las instancias `<n>_*` | existia, inicio, en_ejecucion, instancias | escribir el inicio previo (por registro, para no depender de `sc`/`Set-Service` con servicios protegidos) |
| servicio / detener, iniciar | el servicio no está / está en ejecución | en_ejecucion | iniciar / detener |
| servicio / eliminar | la clave del servicio no existe | existia, clave (árbol) | recrear la clave; efecto tras reiniciar |
| tarea_programada / deshabilitar, habilitar | la tarea existe y está deshabilitada / habilitada | existia, habilitada | volver a la habilitación previa |
| tarea_programada / eliminar | la tarea no existe | existia, habilitada, xml | registrar el XML |
| appx / desinstalar (usuario) | el usuario destino no tiene paquete con ese Name | instalado, aprovisionado, nombre_completo | reinstalar solo si hay fuente (Tienda/winget); si no, `no_reversible` |
| appx / desinstalar (todos_usuarios) | ningún perfil lo tiene | igual | igual |
| appx / desaprovisionar | no está en la lista de aprovisionados | igual | igual |
| caracteristica_opcional | estado DISM: habilitar → Enabled; deshabilitar → Disabled o DisabledWithPayloadRemoved; deshabilitar_quitando_carga → DisabledWithPayloadRemoved | estado | volver al estado previo (puede necesitar fuente si se quitó la carga) |
| capacidad / agregar, quitar | Installed / NotPresent | estado | volver al estado previo (necesita fuente o Windows Update) |
| archivo / eliminar | la ruta no existe | existia, copia (si se respaldó) | restaurar la copia |
| archivo / renombrar | la ruta original no existe y la hermana con nombre `valor` sí | existia, nombre_anterior | renombrar de vuelta |
| archivo / vaciar_carpeta | `no_detectable` | existia | no reversible (datos_eliminados) |
| hosts / agregar_entrada | hay una línea no comentada con IP = `valor` y el dominio entre sus nombres | lineas (las que mencionaban el dominio) | quitar las líneas agregadas y reponer las previas |
| hosts / quitar_entrada | ninguna línea no comentada nombra el dominio | lineas | reponer las líneas |
| firewall / crear_regla | existe una regla con ese Name y sus propiedades = `valor` | existia, habilitada, regla | si no existía, borrarla; si existía, reponer su definición |
| firewall / eliminar_regla | no existe | igual | recrear |
| firewall / habilitar_regla, deshabilitar_regla | la regla existe con Enabled = true / false | existia, habilitada | volver al Enabled previo |
| dns / establecer_servidores | cada adaptador del conjunto tiene exactamente `valor`, en ese orden | adaptadores (guid, origen, servidores) | reponer servidores u origen DHCP por adaptador |
| dns / restablecer_automatico | cada adaptador del conjunto toma DNS de DHCP | igual | igual |
| defender / establecer_preferencia | `Get-MpPreference`.<preferencia> = `valor` | valor, tipo_dato | escribir el valor previo |
| defender / agregar_exclusion, quitar_exclusion | el elemento está / no está en la lista de la clase | existia | agregar o quitar |
| energia / establecer_indice | el índice AC/DC del esquema (si `activo`, el activo al detectar) = `valor` | esquema (resuelto), valor | escribir el índice previo en ese esquema |
| energia / activar_esquema | el esquema activo es ese GUID; si el esquema no existe, no_aplicable | esquema_activo | activar el previo |
| arranque_bcd / establecer | el elemento de la entrada existe y su valor = `valor` (sin distinguir mayúsculas) | existia, valor | reponer el valor o borrarlo |
| arranque_bcd / eliminar_valor | el elemento no está definido | igual | igual |
| comando / ejecutar | según `deteccion` | (nada) | ejecutar `codigo_reversion` copiado en la entrada |

Detalles comunes:
- **Tamper Protection** y claves protegidas: si una escritura no queda (se relee después de
  escribir), el resultado es `fallido` con código `PROTEGIDO`, nunca `aplicado`.
- Toda aplicación relee y vuelve a detectar; `aplicado` solo si la detección posterior da `aplicado`
  (salvo `no_detectable`).
- **Cambios deshechos por fuera (RF-10)**: un átomo con una entrada `aplicado` en un respaldo vigente
  (no restaurado) cuya detección actual da `no_aplicado` se informa como **revertido por fuera**
  (p. ej. por una actualización de Windows). Es un estado derivado que los motores calculan
  cruzando detección y respaldos; no se guarda en el catálogo.

## Alternativas
- Que cada motor defina su detección: resultados distintos entre PS y C#. Descartado.
- Detección por código en cada átomo también para los estructurados: no portable a C#. Descartado.

## Consecuencias
- La sesión A4 escribe un vector de prueba por fila de esta tabla y estado posible.
- Cambiar una fila es un cambio del contrato (MENOR si agrega, MAYOR si cambia significado).
