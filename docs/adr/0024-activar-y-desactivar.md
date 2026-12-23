# 0024. Activar, Desactivar y desplegables de valores

Estado: **borrador** (T-027, 0.5.0 por P-56; el superadministrador pasa a la 0.6.0). No cambia esquemas ni catálogo todavía. Decisiones del usuario: P-54, P-55 y U-1 a U-4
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
  son «Activada» y «Desactivada» (`ui.json`).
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
   lectura) o documentado. Si en la instalación limpia el valor no existe, es quitarlo. Usa `eliminar_valor`, que hoy es
   provisional y se congela en esta versión.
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
El motor detecta los átomos de cada valor, y el ajuste muestra:

| Estado | Cuándo |
|---|---|
| el valor elegido, marcado **actual** | Todos los átomos de ese valor dan `aplicado`. |
| el valor «como viene Windows», marcado **actual** | Falta el valor, y lo que hace Windows sin él está documentado o medido. |
| **Sin configurar** | Falta el valor y no hay evidencia de lo que hace Windows sin él. No se adivina (**U-3**). |
| **Otro valor** | El valor existe y no coincide con ninguno de la lista, por ejemplo porque lo dejó así otro programa o una empresa. |
| **A medias** | En un valor de varios átomos, algunos dan `aplicado` y otros no. Elegirlo completa la lista. |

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

### 6. Accesibilidad y efectos visuales: una función dentro de un valor que junta varias
`HKCU\Control Panel\Accessibility\StickyKeys\Flags`, igual que ToggleKeys, Keyboard Response (FilterKeys), MouseKeys y
HighContrast, es un número en texto que junta banderas. `UserPreferencesMask`, de los efectos visuales, es igual pero binario.
Microsoft documenta cada bit en las estructuras de `SystemParametersInfo` (`STICKYKEYS`, `TOGGLEKEYS`, `FILTERKEYS`,
`MOUSEKEYS`, `HIGHCONTRAST`); por ejemplo, `SKF_HOTKEYACTIVE` (4) es el atajo de cinco Mayús. Escribir el número entero, como
hacen las fuentes (506, 58 o 0), pisa lo que la persona eligió en las otras banderas.
- Acción nueva de registro, `establecer_bits`, con `mascara` y `valor`. Lee el número, cambia solo los bits de la máscara y lo
  escribe con el mismo tipo de dato. Si no se puede leer como número, se omite con `CAPTURA_IMPOSIBLE`.
- Detección: `(actual & mascara) == valor`.
- Cada función es un interruptor: dos `establecer_bits` sobre la misma máscara. Se excluyen por R-REL-MISMO-OBJETIVO, que pasa a
  comparar la máscara: dos átomos con máscaras que no se tocan no están en conflicto.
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
Contrato **2.0.0 no hace falta**. Es MENOR (1.6.0 o la que siga) si cumple las tres condiciones del ADR 0022:
1. **Ningún documento válido deja de serlo.** Todo es nuevo y opcional: la clase `ajustes`, sus etiquetas y la acción
   `establecer_bits`. R-REL-MISMO-OBJETIVO solo afloja, porque dos máscaras que no se tocan dejan de estar en conflicto.
2. **Un motor anterior a lo sumo oculta u omite.** No conoce la clase `ajustes` y la ignora, porque `abrir_catalogo` ignora las
   clases desconocidas. Sigue mostrando las preguntas de Sí o No de siempre, y no ve los valores nuevos, ni siquiera como
   opciones sueltas. Un átomo con `establecer_bits` lo oculta con `MOTOR`, porque `accion` es crítico.
3. **Los respaldos se leen y se revierten igual en los dos.** No cambia el formato del respaldo, que es cerrado. Elegir un valor
   escribe entradas comunes, con `id_atomo` y `estado_previo`, y revertir repone el estado previo, igual que hoy. Los respaldos
   de la 0.1 a la 0.4 se revierten sin cambios, porque no tienen entradas nuevas. Falta probar que un motor de la 0.4 revierte
   una entrada de `eliminar_valor` y de `establecer_bits` escrita por la 0.5. Si no puede, se omite y no se pisa nada; los
   vectores lo tienen que fijar.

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
- A genera los valores con un pipeline, congela `eliminar_valor`, define `establecer_bits` y el ajuste, y escribe los vectores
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
