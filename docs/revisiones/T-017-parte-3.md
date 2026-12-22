# T-017, parte 3: lo que cambió desde la parte 2

Revisé solo lo que cambió desde la parte 2 (`f0fb0c8`). Código del motor: B2 `claude/t-017-motor` @ `ca294f9`, que une A `d504bd7` y
`4e1c557`. Textos: A `claude/t-017-apps-y-caracteristicas` @ `5efa2c0` y el motor @ `a20a7ff` (`55bfd70` cambia frases de Defender).
Prueba real: `resultados/20261222-125929-hyperv-paquetes-real-d12d` del worktree `t-017-motor`. Probé en memoria en esta PC; no
usé las VM. [C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: apta para armar el paquete. No hay bloqueantes ni medios. Hay cuatro bajos: uno es un texto que contradice una
medición y dos están latentes (hoy no hay átomos que los disparen).**

## Hallazgos

### B-01 (bajo, A). La descripción del átomo de `UsoSvc` dice lo contrario de lo medido
`atomo.svc-0d67156b11b92f72.descripcion` (UsoSvc) dice «Windows puede volver a habilitarlo por su cuenta: solo no alcanza».
`RESULTADOS.md` (`9d70cdf`) midió lo contrario: «`UsoSvc` sí queda deshabilitado (25 minutos mirando)». El que vuelve solo es
`wuauserv`, y su átomo lo dice bien. Igual en `5efa2c0` y en `a20a7ff`. [L] El resto de los textos de Windows Update y Defender
dice lo medido, o lo que Microsoft documenta y que el texto no presenta como medido. Ver «Lo comprobado».

### B-02 (bajo, latente, B2). `0x80070032` solo se reconoce al revertir y no frena lo más viejo del mismo objetivo
- Al **aplicar** un `habilitar` sobre una característica apagada sin reiniciar, el mismo 50 da `fallido ERROR_INTERNO`, no
  `REINICIO_PENDIENTE`. [C, en memoria]
- Al **revertir**, si una entrada nueva queda `REINICIO_PENDIENTE`, la más vieja del mismo objetivo sigue igual. Si coincide con
  lo que hay ahora, queda `revertido`. Después del reinicio, la nueva repone su estado previo, que es el intermedio, no el
  original. [C, en memoria: 4 de 1200 casos. F2 empieza `deshabilitada`, `habilitar` y después `deshabilitar` sin reiniciar,
  revertir todo y reiniciar: termina `habilitada`.]

Hoy no pasa: el catálogo no tiene `habilitar`, y con dos `deshabilitar` las dos entradas esperan el reinicio. Hay que
arreglarlo antes de agregar un átomo `habilitar`. Arreglo: cuando una entrada queda `REINICIO_PENDIENTE`, las más viejas del
mismo objetivo también esperan; y que aplicar también reconozca el 50.

### B-03 (bajo, B2). `REINICIO_PENDIENTE` puede repetirse para siempre si el 50 no viene de un reinicio pendiente
`0x80070032` es `ERROR_NOT_SUPPORTED`, un código genérico. Que en `SmbDirect` y `WorkFolders-Client` signifique «reiniciá» está
medido. Que DISM no lo dé por otra causa, no. Si lo da, la persona reinicia y recibe otra vez «Reiniciá y volvé a revertir».
No se pierde nada: la entrada sigue para revertir y el respaldo queda intacto. [C en memoria: dos intentos `omitido`, cero
respaldos inválidos, y después del reinicio `revertido`; en la VM, la fase 2 lo repuso]. Arreglo barato: si el equipo
arrancó después del intento anterior con `REINICIO_PENDIENTE` y vuelve a dar 50, informar el error de Windows y no pedir otro
reinicio.

### B-04 (bajo, B2/D). El resultado de la prueba real no dice qué código corrió
`laboratorio.json` no trae el commit ni la huella del paquete (`resultado_sha256: null`). Que corrió `4e1c557` lo deduzco por la
hora: el commit es de las 12:59:27 y la carpeta, de las 12:59:29. Para una prueba que respalda una publicación, conviene
guardar el commit y el SHA-256 del paquete usado. [L]

## Lo comprobado

### 1. `sin_copia_local`
- **Nunca se quita sin el interruptor:** está oculta (`IRREVERSIBLE` en el filtro). Si igual llega al plan, `New-Entradas` la
  deja `omitido FUENTE_NO_DISPONIBLE`. [C: sin el interruptor la aplicación sigue instalada]
- **Con el interruptor:** `aplicado`, estrategia `ninguna`, y revertir no la toca (cero intentos). El respaldo es válido. [C]
- **La copia desaparece entre detectar y aplicar:** `omitido FUENTE_NO_DISPONIBLE`, con o sin el interruptor; la aplicación
  queda. **Aparece entre detectar y aplicar:** `omitido MODIFICADO_ANTES`, nada se quita. [C, inyectado en el evento
  `entrada` de la fase 2]
- **Aviso:** `ui.aviso.sin_copia_local` («si la quitás, vuelve solo desde la Tienda, con internet») en rojo, con la gravedad
  de un irreversible. Lo pone `Get-AvisosCambio` solo cuando la detección es `sin_copia_local`. [L]

### 2. `REINICIO_PENDIENTE`
Solo se reconoce el 50 (Windows sin el prefijo `0x8007`) al volver a encender una característica. La entrada sigue para
revertir y el respaldo sigue válido entre intentos y después del reinicio. [C en memoria; también en la VM, fases 1 y 2]
Riesgos en B-02 y B-03.

### 3. `4a1718f` y el arreglo de M-02 (`058c8e5`)
- `4a1718f`: la imagen pasa `[NullString]::Value`, y el equipo en memoria con `CuentaEstricta` da 87 si llega "". Con eso,
  `desaprovisionar` detecta `no_aplicado` y no `desconocido`. [C] En la VM, `sid=` da `estado=1`. [C, en la VM, por B2]
- **M-02 queda cerrado por medición:** `RegistrarApp` expande `%SYSTEMDRIVE%`, acepta que `InstallLocation` ya sea el
  manifiesto y comprueba que exista. En la VM registró 22 de 22 aplicaciones desde la imagen. El motor revirtió las 22
  desinstalaciones y la foto final de Windows es igual a la inicial. [C, en la VM, por B2]
- B-02 de la parte 2: un comando sin consulta que sale con 0 queda `aplicado`. [L]
- B-03 de la parte 2: al aplicar se relee solo el paquete; las aprovisionadas siguen yendo enteras. Aplicar 25 tardó 166 s y
  revertirlos, 131 s. [C, en la VM]
- M-01 y B-01 de la parte 2: cerrados en `cc55204`, en el catálogo, el ADR y el texto. [L]

### 4. Textos de Windows Update y Defender contra `RESULTADOS.md`
- `wuauserv` «vuelve a manual a los pocos minutos, aun sin que nadie lo pidiera»: medido (2 corridas, la segunda sin empujar).
- La conexión: frenó la búsqueda y siguió frenada después de reiniciar con todo el grupo; al revertir, busca recién después
  de reiniciar. Medido.
- Defender por MMPC: «las bajó al pedírselas», y el riesgo dice que falta medir si las baja solo. Medido y bien acotado.
- Lo demás (automáticas, manual, controladores) es lo que documenta Microsoft y no se presenta como medido.
- Salvo B-01.

### 5. La prueba real 17/17 prueba lo que dice, con este alcance
- El plan tiene 25 átomos reversibles: 22 `appx/desinstalar` y 3 características. Por eso **no** prueba `desaprovisionar`,
  `capacidad`, los irreversibles, `sin_copia_local` ni el comando (la hibernación queda `desconocido` en Hyper-V). El caso del
  comando solo dice que ocultarlo no rompe nada.
- Los cortes son de verdad: el proceso se mata con `Kill()` en las posiciones 1, 11 y 22, y a mitad de una reversión. Revertir
  deja la foto igual a la inicial. Los tres respaldos cortados quedan `incompleto`, con 34 entradas `SESION_INTERRUMPIDA`. Los
  seis respaldos son válidos.
- `SmbDirect` y `WorkFolders-Client` quedan `REINICIO_PENDIENTE` (dos intentos cada una). Después del reinicio, la fase 2
  las revierte y la foto entera vuelve a ser la inicial.
- «No hace falta reiniciar nada» corresponde: el caso 5 usa las tres primeras del plan, que son aplicaciones.
- La foto compara presencia en la cuenta y en la imagen, y el estado de cada característica; no la versión de los paquetes.

### Además
- **Al azar, en memoria:** 1200 casos con `mostrar_irreversibles` al azar, características que piden reinicio, cortes y fallas,
  con PowerShell 5.1 y 7. Dio 0 mal, salvo los 4 de B-02. Los 51 `REINICIO_PENDIENTE` se revirtieron después del «reinicio».
  [C]
- `correr.py` en `ca294f9`: `RESULTADO: OK`. [C]
- `comun.schema.json` sumó `REINICIO_PENDIENTE` y sigue diciendo `1.3.0 congelado`. Como 1.3.0 todavía no se publicó, no
  rompe nada. Si se publica, sumar un código es un cambio MENOR (ADR 0004). [L]

## Lo que no miré
- Copilot y V-11 (van con el paquete).
- Las pruebas Pester de B2: en esta PC no está Pester 5.
- El motor C#, ni nada en una VM.

## Agregado: opciones reversibles que pierden datos que revertir no devuelve (sobre A `39445a5`)
Lo pidió la orquestadora después del caso de Recall. Lo busqué por mi cuenta, sin mirar la lista de A, en dos pasos:
1. Recorrí los 405 átomos y me quedé con los reversibles cuyo título, descripción, riesgo o advertencia hablan de borrar,
   perder, eliminar, vaciar o limpiar, o de historial, capturas, archivos o copias.
2. Juzgué cada uno contra lo que hace Windows. [L: nada medido]

**Pierden datos seguro:**
- `opt-a564e30697ca920f` Recall: las capturas se borran. Es el caso que encontró la orquestadora.
- **Los 27 `appx/desinstalar` reversibles.** Todos dicen «Se borran sus datos y ajustes en tu cuenta», y al revertir la
  aplicación vuelve «como recién instalada». Es la misma clase que Recall: vuelve el componente, los datos no. Pesa más en
  cuatro:
  - `apx-f25e0b7d129a1008` Notas rápidas: se pierden las notas sin sincronizar.
  - `apx-624effdcc6876ed8` nuevo Outlook: se pierde lo que estaba solo en el equipo.
  - `apx-d7a48aaa4212d389` Reloj: se pierden las alarmas y los temporizadores.
  - `apx-84ce13dd781fdc42` Power Automate: se pierden los flujos guardados en el equipo.

  El texto avisa en todos, pero los 27 están a la vista sin el interruptor. Hay que decidir una sola regla para Recall y para
  estas aplicaciones. Una opción: reversible quiere decir que vuelve el componente, el texto dice qué datos se pierden, y las
  cuatro llevan riesgo. La otra: irreversible si se pierden datos de la persona.

**Posibles, a medir en la VM:**
- `reg-475f1874f8e875e4` `AllowClipboardHistory = 0`: puede vaciar el historial del portapapeles, también lo fijado.
- `reg-c11ff9275fe8da69` `Start_TrackDocs = 0`: puede borrar la lista de recientes, no solo ocultarla.
- `reg-cc6a2e746b49a3e4` `DisableSearchBoxSuggestions`: el riesgo dice «Perdés la lista de búsquedas recientes». Si la
  borra, es esta clase; si solo la oculta, hay que corregir el texto.
- `opt-a25d37e57a11eaa7` Carpetas de trabajo: los archivos quedan, pero puede perderse la asociación con el servidor.

**Descartados:**
- El modelo de IA de Edge: se vuelve a bajar.
- El archivo de hibernación: no son datos de la persona.
- La directiva de Copilot: ya está aceptada para la 0.3.
- La sincronización de contraseñas, `BrowserSignin`, `AutoEndTasks` y Finalizar tarea: lo que se pierde no lo borra el ajuste.
