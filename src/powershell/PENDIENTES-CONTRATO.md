# Pendientes del contrato, para la sesión A

Salieron al escribir el motor PowerShell (T-008 y T-008b). Ninguno frena la versión actual. Para cada uno: qué falta, qué
hace hoy el motor y qué se propone.

| # | Qué falta o no queda claro | Qué hace hoy el motor | Propuesta |
|---|---|---|---|
| 1 | Los esquemas (`catalogo/esquema/`) no figuran en el manifiesto. El motor los necesita para el filtro `MOTOR` y para validar respaldos, y nadie comprueba que estén enteros | Los usa sin comprobar su hash. Si falta uno o tiene una palabra que no conoce, no abre | Agregarlos al manifiesto con clase `esquema`. Es MENOR: un motor viejo ignora las clases que no conoce |
| 2 | El ADR 0008 dice que algo desconocido en una entrada afecta solo a esa entrada. El ADR 0007 dice que un respaldo que no cumple el esquema es ilegible entero. Con un respaldo de una versión MENOR más nueva se aplican las dos | El respaldo entero se da por ilegible, como la implementación de referencia. No se puede revertir con la versión vieja | Decir cuál gana. Si gana el ADR 0008: validar el documento sin las entradas y después cada entrada, y agregar un vector en `carpetas.json` |
| 3 | `claves_restantes` cuando la colmena del usuario no está cargada. La referencia las saca de la lista, aunque no se sabe si siguen estando | No toca la lista y las reintenta cuando la colmena esté cargada | Seguir esto en la referencia y agregar un vector de `reversion_varias` con la colmena sin cargar |
| 4 | El ADR 0007 llama "entero" a lo que "cumple el esquema", y no nombra las reglas semánticas R-RSP-* | Un respaldo que no cumple una R-RSP-* es ilegible | Escribir "cumple el esquema y las reglas R-RSP-*", con un vector en `carpetas.json` |
| 5 | Subcarpetas de la raíz que no se llaman como un UUID o que son un enlace, y respaldos con un `id` distinto del nombre de su carpeta | Se saltean con aviso y no se tocan: `ui.respaldo.ajeno` en los dos primeros casos, `ui.respaldo.ilegible` en el último | Escribirlo en el ADR 0007, con vectores |
| 6 | Resuelto por el ADR 0016 (propuesto). Queda por escribir qué no puede comparar WMI: los datos de `REG_NONE`, de los tipos desconocidos, de un `REG_EXPAND_SZ` con `%` y de un número o un `REG_MULTI_SZ` mal formados | En esos casos compara que exista y el tipo. La relectura propia sigue comparando los bytes exactos | Agregar la lista al ADR 0016, como límite de esta vía |
| 7 | Resuelto por el ADR 0022: aplicar un `habilitar` que da 0x80070032 queda `omitido` con `REINICIO_PENDIENTE` | | |
| 8 | B-03 de la revisión T-017 parte 3: el 50 es ERROR_NOT_SUPPORTED, genérico. Si no viene de un reinicio pendiente, se pide reiniciar para siempre | Siempre `REINICIO_PENDIENTE` al revertir un encendido que da 50. La entrada y el respaldo quedan bien. Queda para después de la 0.3 | Si Windows arrancó después del intento `REINICIO_PENDIENTE` anterior y vuelve a dar 50, `fallido` con el error de Windows. Hace falta guardar o leer la hora de arranque |
