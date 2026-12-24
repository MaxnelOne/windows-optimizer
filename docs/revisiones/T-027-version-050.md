# T-027: revisión final de la 0.5.0

Revisé `09a1613` (`claude/t-027-interfaz`) contra la v0.4.0 (`87ffa42`). El contrato 1.5.0 ya estaba revisado (`d727d7d`),
así que miré solo lo que cambió después: los datos de los 234 ajustes, el motor y la pantalla. Todo lo probé en memoria, con
el motor del commit en PowerShell 7. No usé la VM, no toqué la PC y no repetí la serie completa. [C] = comprobado
ejecutando. [L] = deducido leyendo.

**Veredicto: apto para publicar.** Ningún hallazgo pone en riesgo los datos de la persona. Hay dos medios para arreglar antes
de publicar o anotar como conocidos, y cinco menores.

## 1. Datos: cada valor contra Windows limpio
- **Los 405 átomos de la 0.4 no cambiaron**, sin contar sus relaciones. Los 405 tienen su lectura en las dos mediciones de
  `fuentes/mediciones/estado-inicial/`. [C]
- **El contrario deshace de verdad.** En los 234 ajustes, todos los valores tocan las mismas propiedades. Elegir cualquiera
  pisa entero lo que dejó otro. [C]
- **«Como viene Windows» coincide con la medición** en todos los ajustes, con dos excepciones:
  - los 12 valores de cuenta que en la cuenta de administrador no existen (ver M-02);
  - `diagnostico.volcado-chico`, que en la cuenta común midió 3. [C]
- **Simulé Windows limpio con cada medición** y corrí el motor del commit [C]:
  - **Cuenta común:** los 233 ajustes visibles muestran «actual», y en 230 coincide con el valor «como viene Windows».
    Los otros 3 dicen el valor real: Impresora XPS y Inventario no tienen valor marcado, y el volcado de la cuenta común es
    3.
  - **Cuenta de administrador:** 222 muestran «actual», 10 «Sin configurar» (el valor no existe) y 1 «A medias»
    (`sugerencias.sin-consejos`: uno de sus dos valores existe). Las tres cosas son ciertas. Ningún «Ahora» afirma un estado
    falso.
  - PowerShell 2 no se muestra como ajuste, porque la característica no existe en 26300. Es correcto.
- **Ida y vuelta, en 4 rondas.** Cada ronda elige el valor siguiente de cada ajuste: 233, 7 o 16, 2 o 3, y 2 ajustes. Los
  292 átomos de la primera ronda dan `aplicado`. Después de aplicar, cada ajuste queda en el valor elegido, sin excepción.
  Revertir deja el registro y el equipo **iguales a Windows limpio, línea por línea**, y ningún respaldo queda mal. Lo
  probé con las dos cuentas. [C]
- **A mano** [C]:
  - **Los 7 desplegables:**
    - Búsqueda en la barra: 0, 1 o 2;
    - Archivo al caerse: 0, 3, 2, 1 o 7;
    - Disposición del Inicio: 1, quitar o 2;
    - Más usadas: 2, 1 o quitar;
    - Equipos cercanos y Activación por voz: 2, 1 o quitar;
    - Alt+Tab: 4, 3, 2, 1 o quitar.

    Cada valor escribe lo que dice su etiqueta. «La elige cada persona» quita la directiva.
  - **Los 8 servicios:** el contrario repone el inicio medido, por ejemplo UsoSvc en automático retrasado y OneSyncSvc
    (plantilla) en manual.
  - **Las 14 tareas:** el contrario las habilita, y en Windows limpio están habilitadas.
  - **Los 3 sin medir:**
    - PowerShell 2 no existe en 26300: no aparece.
    - Impresora XPS está deshabilitada en Windows limpio, pero conserva sus archivos, así que habilitarla anda sin red.
    - En el Inventario, 2 de sus 3 tareas no existen en 26300. El motor no las cuenta y el estado sale bien («Activado»).
- `ajustes.py --verificar` no cambiaría nada. El manifiesto regenerado es igual. `correr.py` da `RESULTADO: OK`, con
  449/449 vectores y 711/711 átomos con vector. [C]

## 2. Motor
- **Respaldo antes de cambiar:** `operaciones.ps1`, `respaldo.ps1` y `registro.ps1` no cambiaron desde la 0.4 [C].
  Elegir un valor arma un plan común con sus átomos (`Get-PlanDe`). [L]
- **Reversión de ajustes:** sale bien en las 8 corridas de ida y vuelta de arriba. [C]
- **Respaldos de la 0.1 a la 0.4:** el motor del commit da 33/33 en `respaldo-anterior.json`. También da bien en
  `compatibilidad`, `reversion-entrada`, `apertura` y `ajuste`, y en `ida-y-vuelta-ajustes` (1004/1004) y
  `deteccion-ajustes` (1149/1149). [C]
- **Dos opciones que tocan el mismo átomo:**
  - No hay átomos en dos opciones, ni propiedades compartidas entre dos ajustes. [C]
  - El único caso es la acción `barra.busqueda-icono`: su átomo es el valor «Solo icono» del ajuste
    `barra.busqueda-oculta`.
  - Elegir los dos con «Solo icono» aplica el átomo una vez.
  - Con «Oculta», el valor de la opción, se desmarca la acción y avisa.
  - Con «Cuadro de búsqueda» se aplica **nada**: el plan frena con una pantalla de conflicto (M-01). [C]
- **Nada sin elegir:** con un valor de cada ajuste, el plan tiene exactamente esos 296 átomos, sin arrastrados. [C]

## 3. Pantalla
- **Lo irreversible está a la vista:** las 41 opciones con peligro (P-46) tienen fila sin desplegar nada, y todas llevan su
  alerta. Las 34 opciones con algún átomo irreversible son visibles. Ningún ajuste tiene peligro (R-AJU-REVERSIBLE). [C]
- **La confirmación de un valor contrario** escribe lo que dice: Windows Update «Activados» pone manual y automático
  retrasado. No lleva riesgo ni «No se puede deshacer», porque ninguno de los 306 átomos nuevos tiene riesgo, advertencia
  ni texto de riesgo. [C]
- **La columna de riesgo** de la lista es la del valor de la opción. Mi opinión es que **no impide publicar**. Exagera
  hacia el lado seguro: los otros valores son todos de riesgo bajo, y el detalle dice «Con «valor»: …». [C]

## 4. Textos
- **Ningún aviso habla del valor contrario.** El aviso de los servicios de Windows Update dice «dejá también «Definiciones
  de Defender solo desde Microsoft» en Activadas», que es correcto. [C]
- **«no la elijas» en Defender no impide publicar.** El renglón de arriba, ya con su valor, dice «Con «Activadas»: … Con
  Windows Update encendido, dejala en Desactivadas». Ver B-03. [C]

## 5. Copias y datos personales
- **Textos:** 910 frases nuevas o cambiadas, de 35 caracteres o más. Ninguna aparece en los archivos de `C:\optsrc` que
  tienen texto en castellano (4227 archivos leídos). Ningún texto nuevo tiene 5 palabras en inglés o más. [C]
- **Datos personales:** en lo agregado no hay nombres, correos, rutas de usuario ni SID reales; los SID son los de prueba.
  [C]
- **Código:** no comparé el código nuevo con las fuentes; es del estilo del repo y usa sus funciones. [L]

## Hallazgos

### M-01 (medio; B y A). La acción «Solo icono» y otro valor de la búsqueda no se excluyen al elegirlos
- **Caso** (`consola.ps1`, `Set-Valor`):
  1. Se elige la acción «Mostrar la búsqueda de la barra solo como icono».
  2. Se elige el valor «Cuadro de búsqueda» del ajuste «Búsqueda en la barra de tareas». El orden da igual.
  3. Las dos quedan elegidas, sin aviso. Al apretar aplicar sale: «Mostrar la búsqueda de la barra solo como icono» y
     «Usar el valor 2 en SearchboxTaskbarMode» no se pueden aplicar juntos. Poné uno de los dos en No.
- **Qué pasa:** no se aplica nada, así que los datos no corren peligro. Pero la pantalla nombra un átomo en lugar del valor
  y habla de «No», que ya no existe. [C]
- **B:** que elegir un valor que no es el de la opción haga las exclusiones del ADR 0017 y avise con `ui.aviso.choque`.
- **A:**
  - pasar `ui.plan.conflicto` a elegir;
  - decidir si la acción `barra.busqueda-icono` sigue, porque repite el valor «Solo icono».

### M-02 (medio; D2 y A). Las dos mediciones de «Windows limpio» no coinciden en lo que es de todo el equipo
- **Caso** (`fuentes/mediciones/estado-inicial/`): en la cuenta común, `CrashDumpEnabled` es 3 y Recall está
  `DisabledWithPayloadRemoved`. En la de administrador, 7 y `Disabled`. Las dos son de la misma build y del mismo
  «limpio».
- **Además**, la cuenta de administrador parece un perfil sin iniciar: 0 aplicaciones instaladas en la cuenta y 10 valores
  de cuenta que no existen.
- **Los datos están bien:** se tomó 7, que es lo que documenta Microsoft, y los valores de cuenta de la cuenta común. La
  pantalla muestra la lectura real de cada equipo. [C]
- **Falta escribir** cuál es la referencia y por qué difieren, o volver a medir la de administrador desde una sesión
  iniciada. Es la base de cada «como viene Windows».

### Menores
- **B-01 (A):** 18 átomos nuevos dicen «Escribe N en la directiva X, según su plantilla de Microsoft», y no son
  directivas. Por ejemplo HideFileExt, CrashDumpEnabled, RestrictAnonymous y EnableTransparency. Sale de la rama `else`
  de `ajustes.py`, línea 148. Hoy la consola no muestra la descripción de esos átomos. [C]
- **B-02 (A):** 186 descripciones de átomos nuevos nombran el valor sin concordar. Por ejemplo, «Es el valor «Activada» de
  «Servicios de Windows Update»», cuando la etiqueta es «Activados». Tampoco se muestran hoy. [C]
- **B-03 (B):**
  - En el detalle, los renglones «Riesgo …» y «Atención …» no llevan «Con «valor»:», que P-62 pide también para las
    advertencias. Con eso, el «no la elijas» de Defender queda ambiguo al lado del ajuste.
  - Queda «Si no la elegís / … si ya está aplicada», que viene de la época de Sí o No. [C]
- **B-04 (B):** en un desplegable cuyo valor actual es el de la opción, Espacio elige el primer valor de la lista sin
  abrirla. En «Archivo que guarda Windows cuando se cae» con «Chico», elige «Ninguno», que no guarda nada. Se ve en «Al
  aplicar» y en la confirmación, así que no aplica sin mostrarlo. Conviene que Espacio abra la lista o vaya a «como viene
  Windows». [L]
- **B-05 (A):** en Impresora XPS y en Inventario, Windows limpio coincide con el valor de la opción, pero ningún valor está
  marcado «como viene Windows». «Ahora» igual dice bien el estado. [C]

## Lo que no comprobé
- Windows real: la serie en la VM es de D2 (213/213 en 5.1 y 7). Mis guiones corrieron solo en PowerShell 7 y en memoria.
- No leí uno por uno los 234 títulos ni las 1359 claves de texto. Miré una muestra y los casos que pidió la orquestadora.
- El código nuevo contra el de las fuentes; solo comparé textos.
- Que el contenido de las páginas de Microsoft citadas diga lo que dice la evidencia.
