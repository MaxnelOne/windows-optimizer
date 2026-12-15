# T-010, parte 2: motor PowerShell y consola (T-008 y T-008b)

Revisado: `claude/competent-fermat-540e70` en `e43c439`, sobre `main` `675dcec`. Solo lectura; nada de B se modificó.

## Veredictos

| Pregunta | Respuesta |
|---|---|
| a) ¿Integrable en `main`? | **Sí.** Ningún hallazgo lo impide |
| b) ¿Apto para aplicar de verdad en una PC? | **No todavía.** Lo impide M2-01. Conviene resolver también M2-02 antes |

| Severidad | Cantidad | Ids |
|---|---|---|
| Bloqueante (solo para b) | 1 | M2-01 |
| Importante | 1 | M2-02 |
| Menor | 6 | M2-03 a M2-08 |

El respaldo y la reversión resistieron todo lo que se probó en un Windows común. El bloqueante aparece cuando el
programa se abre desde una aplicación empaquetada.

## Hallazgos

### M2-01. Bloqueante para b. Abierto desde una app empaquetada (MSIX), el motor informa cambios que Windows no recibió
Dueño: B (motor). A escribe la regla y D agrega el ensayo. `motor/registro.ps1:134-157` y `:175-200`, `motor/sistema.ps1:51`.

**Confirmado ejecutando en la VM**, con el motor de B y un paquete de prueba registrado ahí. El motor relee lo que
escribió, pero la relectura sale de la misma copia privada, así que confirma algo falso.

| Caso, con 3 ajustes | Lo que dice el programa | Lo que quedó en Windows |
|---|---|---|
| Aplicar desde adentro del paquete | 3 aplicados | 1 de 3 |
| Aplicar desde afuera y **revertir desde adentro** | 3 revertidos; no queda nada para revertir | 2 siguen cambiados |

El segundo caso es una pérdida: el estado previo sigue en el respaldo, pero el programa lo da por revertido y ya no lo
ofrece, tampoco al abrirlo desde afuera.

**Pasa en esta PC, comprobado solo leyendo:** un PowerShell 5.1 abierto por la aplicación de Claude lee distinto que
Windows 10 de los 26 ajustes. El mismo PowerShell 5.1, abierto desde el PowerShell 7 de la tienda, coincide en los 26.

**Mirar la identidad del paquete no alcanza.** En la PC, ese proceso responde que no pertenece a ningún paquete (código
15700) y aun así ve la copia privada. Lo que sí funcionó, en la PC y adentro del paquete en la VM, es **comparar con una
lectura hecha por otro proceso**: WMI (`StdRegProv`) devolvió siempre el valor de Windows. En la PC, 26 lecturas
tardaron 0,3 s.

**Propuesta: bloquear, no avisar.**
1. Al abrir sin `-Simular`, comparar lo que lee el motor con lo que devuelve WMI para los objetivos del catálogo. Si
   difieren, o WMI no responde, no se aplica ni se revierte, y se explica cómo abrirlo desde el menú Inicio.
2. Comparar al abrir no alcanza si la copia privada todavía está vacía: las dos lecturas coinciden hasta la primera
   escritura. Hay que **confirmar también por WMI después de escribir**, al aplicar y al revertir. Si no coincide, la
   entrada no es `aplicado` ni `revertido`, y se frena todo.
3. Con `-Simular` alcanza un aviso: no escribe, pero muestra un estado que no es el de Windows.

**Ensayo de D que falta.** Con el UAC encendido, abrir el programa desde un paquete, aceptar el permiso y escribir; leer
desde afuera. En la VM, `runas` desde el paquete **siguió adentro**, pero el laboratorio tiene el UAC apagado, así que no
prueba qué pasa en una PC. Ese ensayo decide si el problema llega a la ventana elevada. La comprobación por WMI conviene
igual, porque cuida también a quien abre una consola ya elevada. Incluir Windows Terminal entre las aplicaciones que se
prueban: su manifiesto, igual que el de Claude, lista claves de registro excluidas de la copia privada.

### M2-02. Importante. El programa elevado carga código de carpetas que el usuario común puede escribir
Dueño: B (punto 1) y F (punto 2). `Optimizador.ps1:1-40`, `interfaz/consola.ps1:318-326`.

- **Módulos del usuario. Confirmado en la VM:** con un `Microsoft.PowerShell.Utility` falso en
  `Documentos\WindowsPowerShell\Modules`, el programa ejecutó ese código en lugar del de Windows. `-NoProfile` no lo
  evita. Se probó con `-Simular`; la ventana elevada usa el mismo arranque (deducido).
- **La carpeta del programa.** Entre que se acepta el permiso y se cargan los archivos, otro programa sin permisos puede
  cambiarlos. El hash del manifiesto no protege: está en la misma carpeta y no cubre el código. Deducido leyendo.

Pesa más cuando una cuenta común pide la clave de un administrador (RF-05): ahí se gana un permiso que no se tenía.

**Propuesta.**
1. Que la primera línea de `Optimizador.ps1` deje `$env:PSModulePath` solo con los módulos de `$PSHOME`, antes de
   usar cualquier comando. Es un cambio chico.
2. Para la versión publicada, que el programa elevado corra desde una carpeta que solo escriba un administrador. Es una
   decisión de empaquetado y va en un ADR.

### M2-03. Menor. La pantalla de confirmar no muestra los riesgos
Dueño: B. `interfaz/consola.ps1:144-160`. **Confirmado** en 5.1 y 7: con las 5 características que tienen texto de riesgo
marcadas, la confirmación no muestra ninguno. Se ven antes, en la lista (columna corta y panel de detalle), pero con
varias marcadas la persona confirma sin tenerlos a la vista. Propuesta: repetir riesgo, advertencia y «no se puede
deshacer» debajo de cada cambio.

### M2-04. Menor. Al revertir otro respaldo, se pisa uno que se volvió ilegible
Dueño: B. `motor/operaciones.ps1:177` y `:208-211`. **Confirmado** en memoria, en 5.1 y 7. Hace falta que el respaldo
tenga `claves_restantes` y que su archivo se dañe con el programa abierto: el motor sigue con la copia que tenía en
memoria y lo vuelve a escribir. El ADR 0007 dice que un ilegible «no se borra ni se repara». Propuesta: dejar afuera de
esa reversión los que no se pudieron releer, con su aviso.

### M2-05. Menor. El lanzador toma cualquier `powershell.exe` que esté en la carpeta actual
Dueño: B. `Optimizador.cmd:1`. **Confirmado en la VM** con un ejecutable inofensivo puesto al lado. Propuesta: ruta
completa, `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`.

### M2-06. Menor. Un `-Simular` mal escrito abre el modo real sin avisar
Dueño: B. `Optimizador.ps1:5`. **Confirmado** con un script que tiene la misma línea `param`: `-Simullar` se ignora y
`Simular` queda en falso. Todavía hay que aceptar el permiso, `A` y `S`. Propuesta: agregar `[CmdletBinding()]`, que
rechaza los parámetros desconocidos.

### M2-07. Menor. Al pisar un valor ajeno no se dice cuál se pierde
Dueño: B. `interfaz/consola.ps1:246-250`. Visto leyendo. La pantalla avisa que se pierde «el valor de ahora» y solo
lista títulos. Propuesta: mostrar el valor actual y al que vuelve.

### M2-08. Menor. Ninguna prueba cubre la relectura del respaldo
Dueño: B. `motor/respaldo.ps1:64`, `pruebas/pester/`. **Confirmado:** sin esa comprobación pasan 102 de 102. El código
está bien, pero si alguien lo rompe no se entera nadie. Propuesta: que el disco simulado pueda devolver bytes distintos
de los escritos, y probar que no se cambia nada.

## Qué se probó

| Prueba | Dónde | Resultado |
|---|---|---|
| Secuencias al azar: aplicar, cortar en cualquier paso, revertir en parte, revertir todo | PC, en memoria, 5.1 y 7 | 3300 casos, 6599 sesiones, 2333 cortes: **0** sin volver al estado inicial, 0 respaldos inválidos, 0 restos |
| Alteraciones del motor contra las pruebas de B | VM, 5.1 | detectadas **19 de 20**; sin alterar, 102/102 |
| Vectores: casos en los archivos y casos corridos | PC | 614 = 608 corridos + 6 de `eliminar_clave`, provisional |
| Excepción al dibujar en medio de una aplicación | PC, en memoria, 5.1 y 7 | queda `en_curso`; al reabrir se revierte todo |
| Motor dentro y fuera de un paquete MSIX | VM | M2-01 |
| Dónde compila `Add-Type` elevado en 5.1 | VM | carpeta nueva, que solo escribe Administradores: **sin problema** |
| Resultados de B en la VM | leídos, no repetidos | 102/102 y 17/17 |

Las alteraciones corrieron en la VM y no en la PC porque dos le quitan la protección a `-Simular`.

## Las 8 preguntas

| # | Respuesta |
|---|---|
| 1. Pérdida de datos | No se encontró ninguna fuera de M2-01. El respaldo entero se guarda antes del primer cambio, y cada cambio se anota después |
| 2. Seguridad al elevar | M2-02 y M2-05. Bien: SID validado contra los perfiles del equipo, permisos y enlaces de la carpeta de respaldos. El mutex sigue el ADR 0007: otra cuenta puede ocuparlo y frenar el programa, pero no cambiar nada |
| 3. `-Simular` | No se encontró ningún camino que escriba. Las 2 alteraciones que lo rompían fueron detectadas |
| 4. MSIX | Tiene que **bloquear** (M2-01) |
| 5. Vectores y reglas | Las pruebas comparan de verdad. Falta un caso (M2-08) |
| 6. Consola | `A` no escribe y las teclas acumuladas no confirman; las alteraciones correspondientes fueron detectadas. Faltan los riesgos al confirmar (M2-03) |
| 7. 5.1 y 7 | Mismo resultado en todo lo que se corrió en las dos |
| 8. Pendientes del contrato | Abajo |

### Los 6 pendientes del contrato

| # | ¿Bloquea el uso real? | Por qué |
|---|---|---|
| 1. Esquemas fuera del manifiesto | No | Si falta uno, no abre. Un hash en la misma carpeta detecta daños, no a un atacante |
| 2. Respaldo de una versión menor más nueva | No | Hoy hay una sola versión, y ante la duda no se toca nada. Decidirlo antes de publicar la 1.1 |
| 3. Claves restantes sin la colmena cargada | No | Lo que hace B es lo prudente. Corregir la referencia |
| 4. «Entero» incluye las reglas R-RSP-* | No | Falta escribirlo |
| 5. Carpetas con otro nombre, enlaces, id distinto | No | Se saltean con aviso |
| 6. Registro privado de MSIX | **Sí** | M2-01 |

## Sin revisar

- El pedido de permiso real (UAC): aceptar, rechazar y elevar con otra cuenta. El laboratorio lo tiene apagado.
- Elevar desde el PowerShell 7 de la tienda, y con el programa en una unidad de red.
- Corte de luz y apagado brusco con el disco real. Se simularon los cortes; B probó matar el proceso.
- Otra edición o compilación: la VM es Enterprise 26100.
- Las 20 alteraciones en PowerShell 7.
- La consola a ojo, con una persona manejándola.

Los scripts para repetirlo quedaron en la carpeta de notas compartidas, en `T-010-parte-2-scripts`.
