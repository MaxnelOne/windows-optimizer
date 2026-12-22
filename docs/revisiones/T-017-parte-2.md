# T-017, parte 2: el motor de la 0.3

Versión: B2 `claude/t-017-motor` @ `f0fb0c8` (une A `a640a65` y la 0.2). Leí `paquetes.ps1`, `Paquetes.cs` y los cambios de
`tipos`, `operaciones`, `catalogo` y `sistema`, y probé en memoria. No usé la VM. [C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: bien encaminado. El estado previo se guarda y vuelve en los cuatro tipos, salvo un caso de madre e hijas (M-01)
que se arregla con una línea por átomo en el catálogo. Hay un riesgo de que la reversión de las aplicaciones falle siempre
(M-02): hay que mirarlo en V-6 antes de publicar.**

## Hallazgos

### M-01 (medio, A). Si la hija no se apaga, la madre igual se aplica y se lleva su estado
`todos_o_ninguno` solo decide si la opción se muestra; al aplicar, cada átomo va por su cuenta. Si el cambio de la hija termina
`fallido` u `omitido` (Windows lo rechaza, no queda, o no se puede leer), la madre se aplica igual y DISM apaga a la hija. Esa
hija no tiene entrada con su estado previo, y revertir enciende solo la madre: la hija queda apagada. [C, en memoria: 3 casos de
1500. Ejemplo: Hija y Madre `habilitada`, la escritura de la hija falla, y al final queda Hija `deshabilitada`, Madre `habilitada`.]
El motor ya sabe frenar esto: con `relaciones.depende_de`, la madre queda `omitido DEPENDENCIA_FALLIDA` si falla una hija, y el
orden sale solo. Con la madre dependiendo de la hija, las mismas semillas dan 0 mal. [C]
Arreglo (A): en `MicrosoftWindowsPowerShellV2Root`, `depende_de` = [`MicrosoftWindowsPowerShellV2`], y que la regla madre-hija
del ADR 0021 lo exija.

### M-02 (medio, B2; confirmar en V-6). `RegistrarApp` arma la ruta del manifiesto con `Join-Path $p.InstallLocation 'AppxManifest.xml'`
Por lo que recuerdo de su salida, `InstallLocation` de `Get-AppxProvisionedPackage -Online` no es una carpeta: es la ruta de un
manifiesto (en los paquetes en bundle, `...\AppxMetadata\AppxBundleManifest.xml`) y trae `%SYSTEMDRIVE%` sin expandir. Si es así,
la ruta armada no existe y **ninguna** de las 27 aplicaciones «reversibles» vuelve: revertir da `fallido`. [L: no lo pude
confirmar. La documentación de Microsoft no describe la propiedad, y en esta PC no tengo administrador para leerla.] Lo mismo
hace `mediciones-0.3.ps1` (V-6). Si V-6 da bien, el hallazgo se cae; si da mal, hay que expandir la variable y buscar el
`AppxManifest.xml` del paquete de la arquitectura del equipo.

### B-01 (bajo, A). La descripción de la opción de hibernación sigue diciendo «vuelve como estaba»
M-02 de la parte 1 se arregló en el átomo («con el archivo del tamaño que Windows usa por omisión»), en el código (`-eq '1'`) y en
el ADR (captura sin renglón = `CAPTURA_IMPOSIBLE`, que el motor cumple). Pero `caracteristica.energia.sin-hibernacion.descripcion`,
que es lo primero que se lee, sigue diciendo «Al revertir vuelve como estaba». [L]

### B-02 (bajo, latente, B2). Un comando sin consulta que corre bien queda `fallido PROTEGIDO`
Sin `deteccion.consulta`, `Get-CapturaComando` da siempre `aplicado = $false`, y después de ejecutarlo la confirmación lo toma por
no aplicado. [C: un comando `no_detectable` sale con 0, el equipo cambia, y la entrada queda `fallido PROTEGIDO`.] El ADR permite
estos comandos (irreversibles, ocultos salvo el interruptor). Hoy no hay ninguno. Arreglo: sin consulta, confirmar solo por el
código de salida.

### B-03 (bajo, B2). Rendimiento al aplicar: cada entrada vuelve a leer las listas enteras
Al detectar, cada lista se lee una sola vez. Al aplicar, en cambio, `Invoke-CambioPaquete` llama a `Olvidar` y cada escritura
también la borra. Una aplicación lee instaladas y aprovisionadas antes y después de escribir: 4 procesos hijos más el que escribe.
Una característica lee dos veces la lista completa de DISM. Con todas las aplicaciones elegidas son cientos de procesos de
PowerShell, del orden de minutos. [L, no lo medí] Es correcto (hay que releer antes de escribir), pero alcanza con
releer ese paquete (`Get-AppxPackage -Name`, `Get-WindowsOptionalFeature -FeatureName`) en lugar de la lista entera.

## Lo comprobado
- **En memoria, al azar** (aplicaciones reversibles e irreversibles, desaprovisionar, madre con hija, una característica que se
  enciende, la capacidad, dos comandos con captura, fallas `acceso_denegado`, `no_conserva`, `ilegible`, `tiempo` y
  `codigo_salida`, cortes, alguien que reinstala una aplicación, y al final revertir todo confirmando): **1500 casos, 2869
  sesiones, 774 cortes, 3 mal, los tres de M-01**. Con la madre dependiendo de la hija, las dos semillas que fallaban (600
  casos) dan 0 mal. Con PowerShell 5.1 y 7. [C]
  Se vieron todos los resultados: `CAPTURA_IMPOSIBLE`, `FUENTE_NO_DISPONIBLE`, `OBJETIVO_INEXISTENTE`, `TIEMPO_AGOTADO`,
  `COMANDO_FALLIDO`, `PROTEGIDO`, `RESPALDO_NO_DISPONIBLE` y `DEPENDENCIA_FALLIDA`.
- **Revertir sin el catálogo:** los átomos de la prueba no están en el catálogo y se revirtieron igual: más de 1800 `revertido`. El
  comando revierte con `codigo_reversion` y la copia de la detección de su entrada. [C]
- Dos comandos de `powershell` en un mismo plan no se mezclan: la simulación los guarda por id del átomo (B-01 de la parte 1). [C]
- `CAPTURA_IMPOSIBLE`: una consulta con código distinto de 0 o 1, una captura con código distinto de 0, sin renglón o con más
  de uno, o un tiempo agotado, omiten la entrada. Nunca se guarda un valor vacío. [L, y en memoria con `ilegible`: C]
- Lo irreversible: `desaprovisionar`, `capacidad` y los `desinstalar` irreversibles no se revierten; un `desinstalar` reversible
  de algo que no está aprovisionado es `no_aplicable` o `FUENTE_NO_DISPONIBLE`; las aplicaciones de la cuenta se ocultan con
  `USUARIO_DESTINO` si otra cuenta elevó el programa. [L; los vectores de filtro son de B]
- **Arreglos de la parte 1 en A `a640a65`:**
  - M-01 cerrado. La opción de Copilot dice qué quita la directiva, con qué condiciones y que en otras cuentas no vuelve; pide
    build 26100 o más nuevo y toma las ediciones de la ADMX.
  - M-02 cerrado salvo B-01.
  - M-03 cerrado en el ADR y el orden (hija antes que madre; LegacyComponents afuera), salvo M-01 de esta parte.
  - B-01 cerrado.

## Lo que no miré
Nada en Windows de verdad (la VM es de B y B2): ni `Paquetes.cs` contra Appx y DISM reales, ni M-02, ni los tiempos de B-03. Tampoco
miré la interfaz (`consola`, `detalle`, `salida`), las pruebas Pester de B2 ni el motor C#.
