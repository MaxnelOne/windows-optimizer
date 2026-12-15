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
| 6 | Un proceso abierto desde una aplicación empaquetada (MSIX) puede ver una copia privada del registro del usuario. Pasó en T-008b: con `-Simular`, el PowerShell 5.1 abierto desde la aplicación de Claude leyó valores distintos que el PowerShell 7 en 10 de 26 átomos. No se probó qué pasa al escribir ni con la ventana elevada | No lo detecta. Muestra lo que ese proceso ve | Probar en la VM si la ventana elevada hereda esa vista. Si la hereda, decidir si el motor lo avisa o no deja aplicar |
