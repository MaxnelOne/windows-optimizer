# 0024. Activar, Desactivar y desplegables de valores

Estado: **aceptado** (R, revisión T-027-adr-0024, f2de50f). Contrato **1.5.0**, para la 0.5.0 (P-56); el superadministrador pasa a la
0.6.0. El contrato de T-019 (ADR 0023) se renumera a 1.6.0 cuando se una. Decisiones del usuario: P-54, P-55 y U-1 a U-4.
(abajo, ya aprobadas).

## Contexto
P-54 (usuario): en la 0.5.0 las opciones reversibles dejan de ser preguntas de Sí o No. Cada una es un título con su estado
(«Limpieza automática del disco · Activada») y se puede activar y desactivar. Entran los valores opuestos, el resto de los
contradictorios, los 5 de accesibilidad y los 17 de otros programas. Lo irreversible sigue con su aviso (P-46).

P-55 (usuario): las opciones de más de dos valores entran en la 0.5.0 como un desplegable con cada valor adentro. Al elegir uno se
desmarcan los otros, como ya hace el programa con las opciones que se excluyen.

Hoy cada opción (`caracteristica` de la agrupación) tiene **un solo sentido**, y la única vuelta es revertir, que repone lo que
había antes de que el programa lo tocara. Desactivar no es revertir: tiene que servir también en un equipo donde el programa
nunca tocó nada, y su resultado no depende de un respaldo.

Catálogo de main (a421d23): 299 opciones y 405 átomos. Por tipo: 278 de registro (159 directivas), 96 de aplicaciones, 14 tareas,
8 servicios, 7 características, 1 capacidad y 1 comando. 334 átomos son reversibles y 71 irreversibles.

## Decisión

### 1. Un solo modelo: una opción con valores que se excluyen
Un **ajuste** es una función de Windows con un título (el nombre de la función) y una lista de **valores**. Cada valor es una
lista de átomos comunes, con su procedencia y su evidencia. Se elige un valor por vez.
- **Interruptor**: un ajuste con dos valores, uno que deja la función activada y otro que la deja desactivada. Las etiquetas
  concuerdan con el título: «Activadas» y «Desactivadas» para «Transparencias», «Activado» y «Desactivado» para «OneDrive»
  (`ajuste.<opción>.valor.<id>`, ver «Cómo queda en el contrato 1.5.0»).
- **Desplegable**: un ajuste con tres valores o más. Cada valor tiene su propia etiqueta, por ejemplo «Volcado chico» o
  «Sin volcado».

**La exclusión ya existe y alcanza** (ADR 0017): dos opciones se excluyen si un átomo de una está en `conflictos` con uno de la
otra, y R-REL-MISMO-OBJETIVO obliga a declarar ese conflicto entre átomos que escriben la misma propiedad con otro valor. Los
valores de un ajuste escriben la misma propiedad, así que ya se excluyen entre sí. Elegir uno desmarca los otros, como hoy al
marcar una opción. No hace falta otro mecanismo: el ajuste solo dice qué opciones son sus valores y en qué orden se muestran.

El validador exige que los valores de un ajuste se excluyan de a pares. Si dos no se excluyen, no son valores del mismo ajuste.

### 2. De dónde sale cada valor
Ninguno se deduce en el motor. En orden de preferencia:
1. **«Como viene Windows»**: para una directiva (ADMX o Policy CSP), quitar el valor, que es «No configurada»: lo que documenta
   Microsoft y deja decidir a la empresa (**U-2**). Para el resto, el valor de una instalación limpia medido en la VM (solo
   lectura) o documentado. Si en la instalación limpia el valor no existe, es quitarlo. Usa `eliminar_valor`, que está congelado desde
   la 1.0.0 y la 0.1 ya revierte. «Como viene Windows» es `establecer_valor` solo si la instalación limpia **tiene** el valor;
   si no lo tiene, es siempre `eliminar_valor`.
2. **Tarea y característica**: habilitar, que es el mismo objeto con la acción contraria. Una característica sin su contenido en
   el equipo no se habilita sin red: eso se mide.
3. **Valores documentados**: los que lista la ADMX (`enabledValue`, `disabledValue` y las listas de una directiva) o una página de
   Microsoft. Un desplegable solo ofrece valores con evidencia; no hay campo libre para escribir un número.
4. **Valor de los proyectos fuente** (los «contradictorios»): vale con 2 fuentes o Microsoft (P-32).

Un valor puede marcarse **«como viene Windows»** (`ui.json`) si tiene la evidencia del punto 1. Sin evidencia de un segundo
valor, la opción no es un ajuste en la 0.5.0: sigue con un solo sentido y Revertir (**U-4**).

Los valores nuevos (átomos y la definición de cada ajuste) van en archivos propios, `catalogo/ajustes/*.json`, con una clase nueva
del manifiesto (`ajustes`). La opción de hoy pasa a ser uno de los valores y no cambia su id.

### 3. Qué se muestra
El motor detecta los átomos **visibles** de cada valor (los que pasan el filtro de edición, versión y motor; ADR 0017). Un valor
sin átomos visibles no se muestra, y un ajuste con menos de dos valores visibles se muestra como hoy, con un solo sentido. El
ajuste muestra el primer estado de esta tabla que se cumple, en este orden:

| Orden | Estado | Cuándo |
|---|---|---|
| 1 | **No se pudo leer** | Algún átomo visible da `desconocido`. No se marca ningún valor. Se puede elegir uno, y al aplicar ese átomo se omite con `CAPTURA_IMPOSIBLE`, como hoy. |
| 2 | el valor, marcado **actual** | Todos los átomos visibles de un valor dan `aplicado`. Si se cumple en dos (no debería, porque se excluyen), gana el primero en el orden del ajuste. |
| 3 | **A medias** | Algún valor de varios átomos tiene al menos uno `aplicado`. Se muestra el valor con más átomos aplicados; si empatan, el primero en el orden del ajuste. Elegirlo completa la lista. |
| 4 | el valor «como viene Windows», marcado **actual** | Ese valor es `eliminar_valor` y el valor falta. Es la detección de siempre de `eliminar_valor`, así que coincide con el paso 2. |
| 5 | **Sin configurar** | El valor falta y el ajuste no tiene un valor «como viene Windows» que sea `eliminar_valor`. No se adivina (**U-3**). |
| 6 | **Otro valor** | El valor existe y no coincide con ninguno de la lista, por ejemplo porque lo dejó así otro programa o una empresa. |

Con eso no hay caso en que la tabla diga «actual» y la detección diga `no_aplicado`: un «como viene Windows» que es
`establecer_valor` (la instalación limpia tiene el valor) solo es actual por el paso 2, y si el valor falta queda «Sin configurar».

En un interruptor, «actual» se muestra como el estado: «Telemetría · Desactivada». Una directiva puesta por la empresa (GPO o MDM)
se muestra con su valor y con el aviso que ya existe de que la puede pisar.

### 4. Igual en la consola y en la interfaz C#
Lo que se muestra sale de los datos y de `ui.json`, no del motor. Las dos interfaces muestran lo mismo:
- una línea por ajuste: título, el valor actual o el estado de la tabla, y si cambió sin confirmar;
- la lista de valores en el orden del ajuste, cada uno con su etiqueta y, si corresponde, «actual» y «como viene Windows»;
- elegir un valor desmarca el que estaba elegido (ADR 0017) y avisa con `ui.aviso.choque`, que ya existe.

Cambia solo el control:
- en la consola, Enter abre la lista y las flechas eligen; en un interruptor, Espacio pasa de un valor al otro;
- en C#, un desplegable o un interruptor.

Los vectores de la interfaz fijan qué líneas y etiquetas salen para cada estado, y los dos motores los cumplen.

### 5. Lo que no es un ajuste
- **Quitar aplicaciones** (96 átomos): no hay valor que la vuelva a instalar sin la Tienda o sin la copia aprovisionada. Sigue
  como acción con su aviso (P-46).
- **Lo irreversible** (71 átomos): sigue como acción con aviso resaltado.
- **Lo que Windows no deja escribir a un administrador** (6): va con el superadministrador en la 0.6.0 (P-56).
- **La capacidad** (1): agregarla necesita red o un origen. Sigue como acción hasta que se mida.
- **Una lista libre**: valores que son un texto armado (`ConfigureStartPins` con JSON). No entra.
- **Las de aplicación `los_compatibles`** (8): son ajustes solo si cada átomo tiene sus valores.

Lo controla R-AJU-REVERSIBLE (M-01 de R): todo átomo de un ajuste tiene `reversibilidad` `reversible`, no lleva `no_vuelve`
y no es `appx` ni `capacidad`. Un `comando` con código de reversión entra.

### 6. Accesibilidad y efectos visuales: una función dentro de un valor que junta varias
**Pasa a la 0.6.0 (P-58).** Ninguna de las 299 opciones de la 0.5 lo usa, así que el contrato 1.5.0 no trae `establecer_bits`.
El diseño de abajo queda como propuesta para cuando lleguen los contradictorios.

`HKCU\Control Panel\Accessibility\StickyKeys\Flags`, igual que ToggleKeys, Keyboard Response (FilterKeys), MouseKeys y
HighContrast, es un número en texto que junta banderas. `UserPreferencesMask`, de los efectos visuales, es igual pero binario.
Microsoft documenta cada bit en las estructuras de `SystemParametersInfo` (`STICKYKEYS`, `TOGGLEKEYS`, `FILTERKEYS`,
`MOUSEKEYS`, `HIGHCONTRAST`); por ejemplo, `SKF_HOTKEYACTIVE` (4) es el atajo de cinco Mayús. Escribir el número entero, como
hacen las fuentes (506, 58 o 0), pisa lo que la persona eligió en las otras banderas.
- Acción nueva de registro, `establecer_bits`, con `mascara` y `valor` (con `valor & ~mascara == 0`). Lee el número, cambia solo
  los bits de la máscara y lo escribe con el mismo tipo de dato. Tipos:
  - `REG_DWORD` y `REG_SZ` con un entero decimal de 0 a 4294967295: máscara y valor son enteros en ese rango.
  - `REG_BINARY`: máscara y valor son textos hexadecimales del mismo largo, y se operan byte a byte desde el primero, sin pasar
    a un número (así no hay orden de bytes ni límite de 2^53). Si el valor actual es más corto que la máscara, no se puede
    aplicar.
- Si el valor **no existe**, o no se puede leer como número del tipo esperado, la detección da `desconocido` y aplicar se omite
  con `CAPTURA_IMPOSIBLE`. No se crea, porque no se sabe qué poner en las otras banderas.
- Detección: `(actual & mascara) == valor`.
- **Conflictos** (R-REL-MISMO-OBJETIVO, que pasa a comparar la máscara):
  - Dos `establecer_bits` sobre el mismo valor están en conflicto si sus máscaras se tocan (`m = m1 & m2 != 0`) y escriben
    distinto ahí (`v1 & m != v2 & m`).
  - Un `establecer_bits` está siempre en conflicto con un `establecer_valor` o un `eliminar_valor` del mismo valor, porque
    esos escriben todos los bits. Las fuentes que escriben el número entero (506, 58 o 0) no entran como `establecer_valor`
    (P-36): se reemplazan por una función con `establecer_bits` cada una.
- Cada función es un interruptor: dos `establecer_bits` sobre la misma máscara, que se excluyen por la regla de arriba.
- **En el respaldo**, la entrada se escribe como `establecer_valor`, con el número entero que quedó y con el `id_atomo` del átomo
  de bits (A-01 de R). Revertir es lo mismo, reponer el valor entero que había, y así la leen de la 0.1 a la 0.5.
  R-RSP-REG-ACCION no cambia. Una entrada omitida sin poder leer el valor lleva el número que quedaría sobre cero: no se escribe
  ni se revierte, y así el respaldo sigue sin acciones nuevas.
- Revertir repone el valor entero que había, como cualquier registro: revertir vuelve a lo que había. Para cambiar solo esa
  función está el ajuste.
- Hace efecto al volver a iniciar sesión (`requiere` `cerrar_sesion`). Llamar a `SystemParametersInfo` no sirve, porque el motor
  corre elevado y escribe en `HKU\<SID>` (ADR 0005).
- Se mide en la VM función por función antes de entrar.

### 7. Qué va al desplegable

**De los 37 contradictorios** (fuentes que escriben valores distintos en la misma propiedad):

| Qué pasa a ser | Cuántos | Cuáles |
|---|---|---|
| Desplegable (números o modos) | 9 | `MenuShowDelay` (demora de los menús), `VisualFXSetting` (efectos visuales: lo decide Windows, apariencia, rendimiento, personalizado), `HungAppTimeout`, `WaitToKillAppTimeOut`, `WaitToKillServiceTimeout`, `LowLevelHooksTimeout`, `MouseHoverTime`, `NetworkThrottlingIndex`, Sensor de almacenamiento `2048` (cada cuántos días) |
| Interruptores de una función con `establecer_bits` | 6 | StickyKeys, ToggleKeys, Keyboard Response, MouseKeys, HighContrast, `UserPreferencesMask` |
| Interruptor (las fuentes difieren solo en el sentido o el tipo) | 21 | Micrófono y cámara (Allow o Deny), `CdpSessionUserAuthzPolicy`, `ListviewAlphaSelect`, `ListviewShadow`, `AllowSearchToUseLocation`, `IsDeviceSearchHistoryEnabled`, Sensor de almacenamiento `01` y `04`, los 4 de `GameConfigStore`, `ShortcutNameTemplate`, `EnableMtcUvc`, `MaxTelemetryAllowed`, `DefaultConsent`, `ValueBanner.IdealStateFeatureControl`, `RestartNotificationsAllowed2`, la instalación de Edge, `SbEnable` |
| No entra | 1 | `ConfigureStartPins` (lista libre en JSON) |

**De las 41 opciones con un valor distinto de 0 o 1, o de texto:**

| Qué pasa a ser | Cuántas | Cuáles |
|---|---|---|
| Desplegable | 12 | `archivos.menu-con-muchos`, `archivos.sin-letras`, `diagnostico.volcado-chico`, `energia.prioridad-multimedia`, `escritorio.fondo-sin-comprimir`, `inicio.sin-mas-usadas`, `inicio.todas-en-lista`, `permisos.otros-dispositivos`, `permisos.por-voz`, `seguridad.sin-reproduccion-automatica` (valores de la ADMX), `uso.sin-bajar-volumen`, `ventanas.alt-tab-sin-pestanas` |
| Interruptor (dos estados, aunque el número no sea 0 o 1) | 29 | Los 13 `permisos.*` de Allow o Deny, los 7 `sincronizacion.*` (2 es «deshabilitada» en la ADMX), `apagar-actualizaciones.conexion`, `.defender` y `.tienda`, `escritorio.cerrar-trabados-al-apagar`, `juegos.gpu-por-hardware`, `sugerencias.configuracion-sin-inicio`, `uso.mouse-sin-aceleracion`, `ventanas.mover-sin-contenido`, `ventanas.sin-acople`, `ventanas.sin-animacion` |

Cada valor de un desplegable necesita su evidencia (punto 2). Los números de los proyectos (por ejemplo 0, 10 y 200 en
`MenuShowDelay`) entran como valores solo con 2 fuentes o Microsoft; si no, queda el de Windows más los que la tengan.

### 8. Compatibilidad
Contrato **2.0.0 no hace falta**. Es MENOR (1.5.0) si cumple las tres condiciones del ADR 0022:
1. **Ningún documento válido deja de serlo.** Todo es nuevo y opcional: la clase `ajustes`, sus etiquetas y la acción
   `establecer_bits`. R-REL-MISMO-OBJETIVO solo afloja, porque dos `establecer_bits` que no se pisan dejan de estar en conflicto;
   entre `establecer_valor` y `eliminar_valor` queda igual.
2. **Un motor anterior a lo sumo oculta u omite.** No conoce la clase `ajustes` y la ignora, porque `abrir_catalogo` ignora las
   clases desconocidas. Sigue mostrando las preguntas de Sí o No de siempre, y no ve los valores nuevos, ni siquiera como
   opciones sueltas. Un átomo con `establecer_bits` lo oculta con `MOTOR`, porque `accion` es crítico.
3. **La 0.5 revierte los respaldos de la 0.1 a la 0.4** (P-57: cada versión revierte los de las anteriores, no al revés). El
   formato del respaldo no cambia. Elegir un valor escribe entradas comunes, con `id_atomo` y `estado_previo`, y revertir
   repone el estado previo, igual que hoy. Vector: `respaldo-anterior.json`.

Cambia lo que **no** es contrato: P-38 (títulos en infinitivo) pasa a ser, para los ajustes, el nombre de la función
(«Telemetría», «Demora de los menús»). Las acciones siguen en infinitivo (**U-1**).

### 9. Números (catálogo de main, opción por opción)

| Opciones | Cuántas | Qué falta |
|---|---|---|
| Con un segundo valor y evidencia de Microsoft | **104** | Generarlos con un pipeline: directiva con ADMX o CSP → quitar el valor; tarea y característica → habilitar. Trabajo mecánico. |
| Con documentación de Microsoft que hay que leer para saber el valor por defecto | **30** | Leer la página de Learn de cada una. |
| Sin evidencia de un segundo valor | **108** | Registro común solo de proyectos (116 átomos), los 8 servicios, el comando y las directivas sin ADMX. Una pasada de solo lectura en VM limpias (Pro 26300, más las de la lista de soporte) mide el valor por defecto de los 405 objetivos de una vez; después, los contradictorios con 2 fuentes. |
| No son ajustes | **57** | Ninguno: siguen como acción (aplicaciones, irreversibles, capacidad). |

Además:
- 299 títulos nuevos con el nombre de la función, y etiquetas para los valores de los 21 desplegables (12 del catálogo y 9 de
  los contradictorios);
- 38 opciones de varios átomos para el estado A medias;
- los 6 interruptores con `establecer_bits`;
- 21 contradictorios de dos estados, y los 17 de otros programas, con la misma regla.

## Cómo queda en el contrato 1.5.0
- `establecer_bits` no entra (P-58, §6).
- `ajustes.schema.json` (clase `ajustes` del manifiesto, archivos `catalogo/ajustes/*.json`): `atomos` nuevos y `ajustes`, uno
  por opción (`caracteristica`), con `valores` `{id, atomos, estado?, como_viene_windows?}`. Reglas R-AJU-OPCION, R-AJU-ATOMOS,
  R-AJU-EXCLUYEN, R-AJU-ESTADO y R-AJU-UNICO. Textos: `ajuste.<opción>.titulo` y `ajuste.<opción>.valor.<id>` para cada
  valor.
  - En un interruptor, la etiqueta es Activado, Activada, Activados o Activadas, y su par lleva la misma forma con Des.
    Concuerda con el sustantivo principal del título. Es cosa del idioma: va en el texto, no en el ajuste.
  - Las otras etiquetas de estado (Sin configurar, A medias…) están en `ui.json` (`ui.ajuste.*`).
  - `ui.ajuste.activada` y `ui.ajuste.desactivada` quedan solo para un ajuste cuyo idioma no traiga la etiqueta.
  - El esquema no cambia.
  - `semantica.estados_de_interruptores` (correr.py [3e]) falla si a un interruptor del catálogo le falta la etiqueta o las
    dos no concuerdan.
  - Un texto que nombra otra opción usa el título del ajuste y dice qué valor dejar («dejá también «X» en Activadas»).
    `semantica.citas_de_titulos_viejos` (correr.py [3e]) falla si un texto cita entre comillas el título viejo de la
    característica o de un átomo de una opción que ya tiene ajuste.
- Referencia: `estado_ajuste` (§3).
- Vectores: `ajuste.json` (10 casos) y `respaldo-anterior.json` (33): respaldos que escribió el motor de referencia de cada
  versión publicada (v0.1.0 a v0.3.0 y la 0.4) con sus propios vectores de sesión. La 0.5 los abre y los revierte igual que la
  versión que los escribió.
- Simulador de aplicaciones de la referencia, como Windows (B2, resultados/20261222-215758-hyperv-una-cuenta-808f): el ámbito
  usuario lee solo la cuenta destino (`-User`); el ámbito imagen, lo que se lista para todas (`-AllUsers`), que incluye la app
  de otras cuentas y la que quedó preparada en el equipo sin ninguna cuenta. Es lo que ya hacen los motores; no cambia ningún
  resultado de la 0.4, porque una app sin reversión se compara solo en lo que toca (ADR 0022). Dos casos nuevos en
  `sesion-aplicaciones-y-caracteristicas.json`.
- Respaldo: sin cambios.

## Datos de la 0.5.0, primera parte (las 104)
`herramientas/pipeline/ajustes.py` genera `catalogo/ajustes/ajustes.json` a partir de `fuentes/ajustes/opuestos.json` y de
`fuentes/ajustes/titulos.json`, que trae los títulos aprobados (U-1 y regla de la orquestadora: el nombre de la función, corto
y sin verbo) y en qué estado deja la función cada opción. El pipeline también suma los conflictos a los átomos de los lotes y
los textos.
- 103 ajustes: 99 interruptores y 4 desplegables (más usadas de Inicio, contacto con equipos cercanos, activación por voz y
  pestañas en Alt + Tab, con los valores de su plantilla ADMX). `ia.quitar-componente-recall` no entra porque lleva `no_vuelve`
  (R-AJU-REVERSIBLE).
- 144 átomos nuevos: 121 que quitan una directiva (como viene Windows), 17 que habilitan una tarea o una característica y 6
  valores de desplegables. Riesgo bajo, porque vuelven a lo de Windows o a un valor de su plantilla.
- Habilitar una tarea o una característica **no** se marca como viene Windows hasta que la lectura de Windows limpio de D2 lo
  mida (U-3). Fuentes: la plantilla ADMX o la página de Learn del átomo original (`relacionado`) y `opuestos.json` (`manual`).
- `semantica.titulos_de_ajustes` (en correr.py [3e]): un título no empieza con verbo, no lleva signos ni niega, no se repite y
  no se parece a otro del mismo tema con la misma palabra principal.
- **Segunda parte (las 30 de lectura):** entran 12, las que tienen en Learn o en la ADMX el valor contrario. Son 10 interruptores
  con un valor documentado en lugar de quitar el valor (`contrario` en `titulos.json`) y 2 desplegables: el archivo que guarda
  Windows cuando se cae (0, 1, 2, 3 y 7) y la disposición del menú Inicio (0, que Learn da como predeterminada, 1 y 2). El
  pipeline exige que cada valor esté en `opuestos.json` con su evidencia. Como viene Windows se marca solo donde la página lo
  dice. Las otras 18 esperan la lectura de Windows limpio: 16 sin valor contrario en la página y 2 en las que Learn da otro
  tipo o nombre de valor (`TaskbarAl`, el botón Vista de tareas).
- Vectores de catálogo de los átomos nuevos: `deteccion-ajustes.json` e `ida-y-vuelta-ajustes.json` (`vectores_catalogo.py`),
  con quitar el valor, habilitar una tarea o una característica y los valores de los desplegables.
- **Tercera parte (las 18 de lectura y las 108 sin evidencia):** con la lectura de Windows limpio de D2 (Pro 26300.9457, punto
  limpio; copia en `fuentes/mediciones/estado-inicial/`), el pipeline decide solo el sentido contrario de cada átomo. Lo de una
  cuenta sale de `local_estandar`, que inició sesión de verdad, y lo del equipo, de `local_admin`.
  - **Por qué cada una (M-02 de R):**
    - Lo del equipo sale de `local_admin` porque el programa corre siempre como administrador (P-13). Donde las dos difieren,
      `local_admin` es la que coincide con Microsoft: `CrashDumpEnabled` 7, el volcado automático.
    - Lo de la cuenta sale de `local_estandar`. La cuenta de administrador parece un perfil que nunca inició sesión: tiene 0
      aplicaciones instaladas y 10 valores de cuenta que no existen. No representa la cuenta de una persona.
    - Las dos son del mismo punto limpio y difieren en dos valores del equipo: `CrashDumpEnabled` (3 en la cuenta común, 7 en la
      de administrador) y Recall (`DisabledWithPayloadRemoved` y `Disabled`). Una medición nueva de la cuenta de administrador, con
      la sesión iniciada, dio `CrashDumpEnabled` 3: la diferencia no depende del tipo de cuenta, y su causa no se sabe. Se
      elige 7 porque es lo que documenta Microsoft.
    - La pantalla no depende de esto: siempre muestra lo que lee en cada equipo. La referencia decide solo qué valor se marca
      como viene Windows. En un equipo donde no coincide, «Ahora» muestra el valor real o «Sin configurar».
  - Un valor de registro que no existe se quita, y uno que existe con otro dato se escribe con ese dato. Una tarea o una
    característica habilitada se habilita, y un servicio vuelve a su inicio de fábrica. Las cuatro cosas son como viene Windows.
    La fuente es la medición (`manual`), y se suma la de Microsoft del átomo original cuando la hay.
  - Si la medición no da un valor de fábrica, la opción queda con un solo sentido y sin ajuste. Pasa cuando ya viene como la
    deja el átomo (casillas del Explorador, uso compartido en proximidad, identificador de publicidad, cartel de requisitos y
    grabación de juegos) o cuando no hay lectura (hibernación, un `comando`).
  - La medición también marca como viene Windows 17 valores de las dos primeras partes.
    - 8 habilitan tareas o características que vienen habilitadas.
    - En 5 el valor documentado no existe en Windows limpio, y en lugar de escribirlo se quita: sugerencias de Inicio, freno
      de energía, modo de juego, wifi sugeridas y botón de Xbox.
    - En 3 el dato de fábrica es el documentado: rutas largas, prioridad multimedia y volcado automático.
    - La impresora predeterminada vuelve a 4294967295, el dato medido, en lugar de 0.
    - La disposición predeterminada del menú Inicio es quitar el valor, no escribir 0.
  - Las dos opciones de la búsqueda de la barra (oculta, 0, y solo icono, 1) escriben el mismo valor, así que quedan en un solo
    desplegable con el cuadro de fábrica (2).
  - Cada interruptor lleva en `titulos.json` su `forma` (activado, activada, activados o activadas). La decidió un guion
    por la terminación del sustantivo principal, y después la corregí leyendo los 227: «Programa», «Portapapeles», «Red»,
    «Conexión», «Tu cuenta», «Más procesador» y los nombres propios («OneDrive», «Click to Do» → activado).
  - Quedan 234 ajustes (227 interruptores y 7 desplegables) y 306 átomos nuevos. En 3 interruptores ningún
    valor se marca como viene Windows. Las otras 64 opciones quedan con un solo sentido: las irreversibles, las aplicaciones y
    las 6 sin valor de fábrica.
    - PowerShell 2: la característica no existe en 26300 y la medición no da un estado.
    - La impresora XPS está medida: viene deshabilitada, igual que la deja la opción. El pipeline solo marca el valor contrario
      a la opción, y acá el contrario (habilitarla) no es el de fábrica.
    - El inventario de programas está medido en parte: sus dos valores de registro no existen y una de sus tres tareas viene
      habilitada, pero las otras dos no existen en 26300. Sin las tres medidas, el pipeline no marca el valor contrario.
    - La marca es lo único que falta: «Ahora» muestra el estado que se lee en cada equipo.
  - La acción del icono de la búsqueda sale del catálogo (M-01 de R). Repetía el valor «Solo icono» y no se excluía con los
    otros valores al elegirlos. Su átomo sigue en el catálogo como ese valor (`"valor": "atomo"` en `titulos.json`), así que
    los respaldos que lo nombran se revierten igual: un respaldo guarda átomos, no opciones.

## Alternativas
- **Desactivar = revertir.** No sirve en un equipo que el programa nunca tocó, y depende de un respaldo. Descartado por P-54.
- **Un mecanismo nuevo de «grupo excluyente»** para el desplegable. Repite lo que ya hacen `conflictos` y el ADR 0017.
  Descartado: el ajuste solo da el orden y las etiquetas.
- **Deducir el opuesto en el motor** (DWORD 1 ↔ 0): adivina, y muchos valores no son booleanos (2 apagado, 3 encendido).
  Descartado: cada valor es dato con evidencia.
- **Desplegable con número libre.** Deja escribir valores que nadie probó. Descartado: solo valores con evidencia.
- **Desactivar directivas escribiendo el valor contrario.** Sirve donde el opuesto explícito está documentado, pero deja el
  equipo administrado «a mano» y tapa lo que decida la empresa. Queda como valor más del desplegable cuando está documentado
  (**U-2**).
- **Un campo `opuesto` dentro de cada átomo.** Un átomo es un cambio y su id sale de lo que escribe. Mezclar dos cambios en uno
  rompe la identidad y la detección. Descartado.
- **Marcar en el respaldo el valor elegido.** El respaldo es cerrado: un motor anterior lo rechazaría, y sería MAYOR. Descartado.

## Consecuencias
- B cambia la interfaz de la consola: una línea por ajuste, con la lista de valores y la tecla para elegir. Cada cambio se
  respalda igual que hoy.
- La futura interfaz C# usa los mismos datos, textos y vectores.
- A genera los valores con un pipeline, define `establecer_bits` y el ajuste, y escribe los vectores
  de interfaz.
- D hace la pasada de solo lectura en VM limpias y mide accesibilidad y los valores de los desplegables.
- R revisa la MENOR con las tres condiciones.

## Decisiones del usuario (aprobadas)
- **U-1**: «Activada» describe la función de Windows («Telemetría · Desactivada»), no «la optimización aplicada». Por eso los
  títulos pasan a ser el nombre de la función.
- **U-2**: desactivar una directiva la quita («No configurada», como viene Windows y lo que decida la empresa).
- **U-3**: cuando falta el valor y no hay evidencia, se muestra «Sin configurar», sin adivinar.
- **U-4**: las opciones sin un segundo valor con evidencia quedan con un solo sentido y Revertir en la 0.5.0.
- **P-55** reemplaza a U-5: las de más de dos valores entran como desplegable.
