# 0024. Activar y Desactivar en lugar de preguntas

Estado: **borrador** (T-027, 0.6.0). No cambia esquemas ni catálogo todavía. Las decisiones del usuario están marcadas con **U-n**.

## Contexto
P-54 (usuario): en la 0.6.0 las opciones reversibles dejan de ser preguntas de Sí o No. Cada una es un título con su estado
(«Limpieza automática del disco · Activada») y se puede activar y desactivar. Con eso entran los valores opuestos, el resto de los
contradictorios, los 5 de accesibilidad y los 17 de otros programas. Lo irreversible sigue con su aviso (P-46).

Hoy cada opción (`caracteristica` de la agrupación) tiene **un solo sentido**: sus átomos dicen qué escribir, y la única vuelta es
revertir, que repone lo que había antes de que el programa lo tocara. Desactivar no es revertir: tiene que servir también en un
equipo donde el programa nunca tocó nada, y su resultado no depende de un respaldo.

Catálogo de main (a421d23): 299 opciones y 405 átomos. Por tipo: 278 de registro (159 directivas), 96 de aplicaciones, 14 tareas,
8 servicios, 7 características, 1 capacidad y 1 comando. 334 átomos son reversibles y 71 irreversibles.

## Decisión

### 1. Los dos sentidos
- Cada opción interruptor tiene dos listas de átomos: la que ya tiene y la **opuesta**. Cada lista es de átomos comunes, con su
  procedencia y su evidencia. Ninguna se deduce en el motor.
- Para cada lista, la opción dice si deja la función de Windows **activada** o **desactivada** (`al_aplicar`). Por ejemplo,
  «Desactivar la telemetría» de hoy pasa a ser «Telemetría», y su lista actual la deja desactivada (**U-1**).
- De dónde sale el sentido opuesto, en este orden de preferencia:
  1. **Directiva** (ADMX o Policy CSP): quitar el valor, que es «No configurada». Es lo que documenta Microsoft como el
     comportamiento de Windows, y deja decidir a la empresa si administra el equipo (**U-2**). Acción `eliminar_valor`, que hoy
     es provisional y se congela en esta versión.
  2. **Tarea y característica**: habilitar. Es el mismo objeto con la acción contraria. Una característica sin su contenido en
     el equipo no se habilita sin red: eso se mide.
  3. **Registro común y servicios**: el valor de una instalación limpia de Windows, medido en el laboratorio (VM recién
     instalada, solo lectura) o documentado por Microsoft. Si el valor no existe en una instalación limpia, el opuesto es
     quitarlo.
  4. **Valor contrario de los proyectos fuente**, de los «contradictorios»: vale solo con 2 fuentes o Microsoft (P-32).
- Sin evidencia del opuesto, la opción no es interruptor en la 0.6.0: sigue con un solo sentido y Revertir (**U-4**).
- Los átomos opuestos van en archivos propios, `catalogo/opuestos/*.json`, con una clase nueva del manifiesto (`opuestos`). Así,
  un motor anterior no los ve ni como opciones sueltas.

### 2. Los estados
El motor detecta las dos listas y muestra uno de estos estados:

| Estado | Cuándo |
|---|---|
| **Activada** o **Desactivada** | Todos los átomos de una de las dos listas están aplicados. |
| **Activada (como viene Windows)** o **Desactivada (como viene Windows)** | Falta el valor, y lo que hace Windows sin él está documentado o medido en una instalación limpia. |
| **Sin configurar** | Falta el valor y no hay evidencia de lo que hace Windows sin él. No se adivina. |
| **Otro valor** | El valor existe y no coincide con ninguna de las dos listas. Por ejemplo, otro programa o una empresa lo dejaron así. |
| **A medias** | Una opción de varios átomos tiene algunos de una lista y otros no. Activar o Desactivar completa la lista entera. |

Una directiva puesta por la empresa (GPO o MDM) se muestra con su estado y con el aviso que ya existe de que la puede pisar.

### 3. Lo que no es un interruptor
- **Quitar aplicaciones** (96 átomos): no hay «activar» que la vuelva a instalar sin la Tienda o sin la copia aprovisionada. Sigue
  como acción con su aviso (P-46).
- **Lo irreversible** (71 átomos): sigue como acción con aviso resaltado. No tiene Desactivar.
- **La capacidad** (1): agregarla necesita red o un origen. Sigue como acción hasta que se mida.
- **Más de dos valores**: un valor con más de dos estados útiles, como un nivel de 0 a 3 o un texto, no es Activada o
  Desactivada. En la 0.6.0 sigue como hoy, con un solo sentido. Un selector de valores documentados queda para otra versión
  (**U-5**). Hay 41 opciones reversibles con un valor distinto de 0 o 1, o de texto; cada una se revisa a mano, porque muchas
  siguen siendo de dos estados (por ejemplo, 2 para apagado).
- **Las de aplicación `los_compatibles`** (8): son interruptores solo si cada átomo tiene su opuesto.

### 4. Accesibilidad: una función dentro de un valor que junta varias
`HKCU\Control Panel\Accessibility\StickyKeys\Flags`, igual que ToggleKeys, FilterKeys y otros, es un número en texto que junta
banderas. Microsoft documenta el significado de cada bit en las estructuras `STICKYKEYS`, `TOGGLEKEYS` y `FILTERKEYS` de
`SystemParametersInfo`; por ejemplo, `SKF_HOTKEYACTIVE` (4) es el atajo de cinco Mayús. Escribir el número entero, como hacen las
fuentes (506, 58 o 0), pisa lo que la persona eligió en las otras banderas.
- Acción nueva de registro, `establecer_bits`, con `mascara` y `valor`. Lee el número, cambia solo los bits de la máscara y lo
  escribe con el mismo tipo de dato. Si no se puede leer como número, se omite con `CAPTURA_IMPOSIBLE`.
- Detección: `(actual & mascara) == valor`.
- Activar y Desactivar son dos `establecer_bits` sobre la misma máscara, con valor distinto. No piden respaldo para funcionar.
- Revertir repone el valor entero que había, como cualquier registro: revertir vuelve a lo que había. Para cambiar solo esa
  función está Desactivar.
- El cambio en el registro hace efecto al volver a iniciar sesión (`requiere` `cerrar_sesion`). Llamar a `SystemParametersInfo`
  no sirve, porque el motor corre elevado y escribe en `HKU\<SID>` (ADR 0005).
- Los 5 de accesibilidad se miden en la VM, función por función, antes de entrar.

### 5. Compatibilidad
Contrato **2.0.0 no hace falta**. Es MENOR (1.6.0 o la que siga) si se cumplen las tres condiciones del ADR 0022:
1. **Ningún documento válido deja de serlo.** Todo es nuevo y opcional: la clase `opuestos`, `al_aplicar`, el título nuevo y la
   acción `establecer_bits`.
2. **Un motor anterior a lo sumo oculta u omite.** No conoce la clase `opuestos` y la ignora, porque `abrir_catalogo` ignora las
   clases desconocidas. Sigue mostrando las preguntas de Sí o No de siempre. Un átomo con `establecer_bits` lo oculta con
   `MOTOR`, porque `accion` es crítico.
3. **Los respaldos se leen y se revierten igual en los dos.** No cambia el formato del respaldo, que es cerrado. Desactivar
   escribe entradas comunes, con `id_atomo` del átomo opuesto y su `estado_previo`, y revertir repone el estado previo, igual
   que hoy. Los respaldos de la 0.1 a la 0.5 se revierten sin cambios: no tienen entradas nuevas. Falta probar que un motor de
   la 0.5 revierte una entrada de `eliminar_valor` y de `establecer_bits` escrita por la 0.6. Si no puede, se omite y no se
   pisa nada; los vectores lo tienen que fijar.

Cambia lo que **no** es contrato: P-38 (títulos en infinitivo) pasa a ser, para los interruptores, el nombre de la función
(«Telemetría», «Limpieza automática del disco»). Las acciones siguen en infinitivo (**U-1**).

### 6. Números (catálogo de main, opción por opción)

| Opciones | Cuántas | Qué falta |
|---|---|---|
| Con los dos sentidos y evidencia de Microsoft | **104** | Generarlos con un pipeline: directiva con ADMX o CSP → quitar el valor; tarea y característica → habilitar. Trabajo mecánico. |
| Con documentación de Microsoft que hay que leer para saber el valor por defecto | **30** | Leer la página de Learn de cada una. |
| Sin evidencia del opuesto | **108** | Registro común solo de proyectos (116 átomos), los 8 servicios, el comando y las directivas sin ADMX. Una pasada de solo lectura en VM limpias (Pro 26300, más las de la lista de soporte) mide el valor por defecto de los 405 objetivos de una vez; después, los contradictorios con 2 fuentes. |
| No son interruptores | **57** | Ninguno: siguen como acción (aplicaciones, irreversibles, capacidad). |

Además: 299 títulos nuevos con el nombre de la función, 38 opciones de varios átomos para el estado A medias, la revisión de las 41
con más de dos valores, los 5 de accesibilidad con `establecer_bits`, y los 17 de otros programas, que siguen la misma regla.

## Alternativas
- **Desactivar = revertir.** No sirve en un equipo que el programa nunca tocó, y depende de un respaldo. Descartado por P-54.
- **Deducir el opuesto en el motor** (DWORD 1 ↔ 0): adivina, y muchos valores no son booleanos (2 apagado, 3 encendido). Descartado:
  el opuesto es dato con evidencia.
- **Desactivar directivas escribiendo el valor contrario.** Sirve donde el opuesto explícito está documentado, pero deja el equipo
  administrado «a mano» y tapa lo que decida la empresa. Queda como excepción medida (**U-2**).
- **Un campo `opuesto` dentro de cada átomo.** Un átomo es un cambio y su id sale de lo que escribe. Mezclar dos cambios en uno
  rompe la identidad y la detección. Descartado.
- **Marcar en el respaldo el sentido de cada entrada.** El respaldo es cerrado: un motor anterior lo rechazaría, y sería MAYOR.
  Descartado.

## Consecuencias
- B cambia la interfaz: lista de títulos con estado y las teclas Activar y Desactivar. Cada cambio se respalda igual que hoy.
- A genera los opuestos con un pipeline, congela `eliminar_valor` y define `establecer_bits` con vectores.
- D hace la pasada de solo lectura en VM limpias y mide accesibilidad.
- R revisa la MENOR con las tres condiciones.

## Decisiones del usuario
- **U-1**: «Activada» describe la función de Windows («Telemetría · Desactivada»), no «la optimización aplicada». Por eso hay
  que reescribir los 299 títulos como el nombre de la función.
- **U-2**: desactivar una directiva la quita («No configurada», como viene Windows y lo que decida la empresa), en lugar de
  escribir el valor contrario.
- **U-3**: cuando falta el valor y no hay evidencia, se muestra «Sin configurar», sin adivinar Activada o Desactivada.
- **U-4**: las opciones sin evidencia del opuesto quedan con un solo sentido y Revertir en la 0.6.0, en lugar de dejarlas afuera.
- **U-5**: las de más de dos valores siguen como hoy en la 0.6.0, y el selector queda para después.
