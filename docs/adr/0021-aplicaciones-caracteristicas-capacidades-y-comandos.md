# 0021. Aplicaciones, características opcionales, capacidades y comandos

Estado: propuesto (T-017). Contrato **1.3.0** (MENOR, ADR 0008). Cierra H-16, H-18 y la parte de H-19 que toca a
características y capacidades, para lo que se ofrece en la versión 0.3.

## Contexto
Los tipos `appx`, `caracteristica_opcional`, `capacidad` y `comando` eran provisionales. Las 14 fuentes tocan 228
aplicaciones, 38 características, 51 capacidades y 13 comandos (`fuentes/INVENTARIO-APLICACIONES.md`). Lo que decide si algo
se puede ofrecer como opción común es si vuelve sin internet (P-18): una aplicación quitada para la cuenta vuelve si el paquete
sigue en el equipo; una característica apagada conserva sus archivos; una capacidad quitada los pierde.

## Decisión
| Tipo / acción | Reversibilidad | Se ofrece |
|---|---|---|
| `appx / desinstalar`, ámbito `usuario`, de una aplicación que viene en la imagen | reversible: se vuelve a registrar el paquete aprovisionado | sí |
| `appx / desinstalar` de una aplicación que no viene en la imagen | irreversible (`paquete_sin_fuente`): vuelve solo desde la Tienda | oculta salvo el interruptor |
| `appx / desaprovisionar` | irreversible (`paquete_sin_fuente`) | oculta salvo el interruptor |
| `caracteristica_opcional / deshabilitar` y `habilitar` | reversible: los archivos quedan | sí |
| `capacidad / quitar` | irreversible (`carga_quitada_de_imagen`) | oculta salvo el interruptor |
| `comando / ejecutar` con captura del valor inicial | reversible con código | sí |
| `comando / ejecutar` sin captura | irreversible | oculta salvo el interruptor |

Siguen provisionales: `appx` con ámbito `todos_usuarios`, `caracteristica_opcional / deshabilitar_quitando_carga`,
`capacidad / agregar` y el intérprete `cmd`.

### Aplicaciones (`appx`)
| Punto | Regla |
|---|---|
| Leer | `Get-AppxPackage -User <SID>` (o `PackageManager.FindPackagesForUser`) por `Name`, y `Get-AppxProvisionedPackage -Online` por `DisplayName`. Nunca con comodines |
| Estado previo | `instalado` y `aprovisionado`. Con `desinstalar`, `instalado` es para el usuario destino; con `desaprovisionar`, para alguna cuenta (`Get-AppxPackage -AllUsers`) |
| Aplicado si | `desinstalar`: no está instalado para el usuario destino. `desaprovisionar`: no está aprovisionado |
| No está ni instalado ni aprovisionado | `no_aplicable`: se oculta |
| `desinstalar` reversible, instalado y sin copia local (no aprovisionado; por ejemplo, bajado de la Tienda) | detección `sin_copia_local`: en este equipo es irreversible. El filtro lo trata como `IRREVERSIBLE`: se ve solo con el interruptor, y la interfaz avisa que vuelve solo desde la Tienda, con internet (`ui.aviso.sin_copia_local`). La sesión recibe el interruptor: con él, la entrada se guarda con `estrategia` `ninguna` y se quita; sin él (si la copia desapareció entre la detección y el respaldo), `omitido` con `FUENTE_NO_DISPONIBLE`. Con copia local sigue reversible. La reversibilidad del catálogo es la que vale con copia; el equipo solo puede volverla irreversible, nunca al revés. Para el aviso de RF-10, `sin_copia_local` cuenta como `no_aplicado` |
| `desinstalar` irreversible de un paquete sin aprovisionar | después de quitarlo ya no aparece: para la confirmación eso cuenta como quitado, no como `PROTEGIDO`. Un paquete que no está ni instalado ni aprovisionado es `OBJETIVO_INEXISTENTE` |
| Escribir | `desinstalar`: `Remove-AppxPackage` del paquete del usuario destino. `desaprovisionar`: `Remove-AppxProvisionedPackage -Online`. Lo instalado en las cuentas no se toca |
| Revertir `desinstalar` | registrar el paquete aprovisionado para el usuario destino (`Add-AppxPackage -Register -DisableDevelopmentMode` con su manifiesto). El aprovisionamiento no se toca. Si ya no está aprovisionado, `omitido` con `FUENTE_NO_DISPONIBLE` |
| Usuario destino | el registro solo se puede hacer desde la cuenta de esa persona. Si el programa se elevó con otra cuenta, las opciones de `appx` para el usuario se ocultan con `USUARIO_DESTINO` (igual que `comando`) |

El catálogo decide la reversibilidad de cada `desinstalar` con `fuentes/decisiones/aplicaciones.json`: reversible si viene en la
imagen de Windows 11; irreversible si no (R-APX-REVERSION).

### Características opcionales
| Punto | Regla |
|---|---|
| Leer | `Get-WindowsOptionalFeature -Online -FeatureName <nombre>` (API de DISM). Estados: habilitada, deshabilitada, deshabilitada sin carga |
| Pendiente de reinicio | cuenta como el estado al que va (H-19): `EnablePending` es habilitada, `DisablePending` es deshabilitada |
| Aplicado si | `deshabilitar`: deshabilitada, con o sin carga. `habilitar`: habilitada |
| No existe en este Windows | `no_aplicable` |
| `habilitar` sin carga | `no_aplicable`: habría que bajar los archivos. Si llega a aplicarse, `FUENTE_NO_DISPONIBLE` |
| Escribir | `Disable-WindowsOptionalFeature -NoRestart` (nunca `-Remove`) o `Enable-WindowsOptionalFeature -NoRestart -LimitAccess`, sin `-All`: no se encienden otras |
| Revertir | el estado previo, con las mismas órdenes. Si alguien le quitó la carga después, `FUENTE_NO_DISPONIBLE`. Si Windows no deja volver a encenderla hasta reiniciar (`Enable-WindowsOptionalFeature` da `0x80070032`; medido en `SmbDirect` y `WorkFolders-Client`, que ya leen `Disabled` y no `DisablePending`), el intento es `omitido` con `REINICIO_PENDIENTE` y la entrada sigue para revertir: después de reiniciar, vuelve. Es el único modo de enterarse: la lectura no muestra el pendiente. **Después de la 0.3** (hoy no hay átomos `habilitar`, así que no pasa con el catálogo): aplicar un `habilitar` sobre algo apagado sin reiniciar daría `omitido` con `REINICIO_PENDIENTE` (B-02 a de R); con varios respaldos, las entradas más viejas del mismo objetivo también esperan (B-02 b de R), y si Windows arrancó después del intento anterior y vuelve a dar `0x80070032`, se informa el error de Windows en lugar de pedir otro reinicio (B-03 de R) |
| `requiere` | siempre `reiniciar` (R-OPT-REQUIERE) |
| Madre e hijas | DISM apaga las hijas al apagar la madre, y encenderla sin `-All` no las enciende. Un átomo sobre una madre se publica solo en la misma opción que átomos sobre todas sus hijas, cada hija antes que la madre y la madre con `depende_de` sobre cada hija (si una hija termina `fallido` u `omitido`, la madre queda `omitido DEPENDENCIA_FALLIDA` y no se lleva el estado de la hija): así cada hija guarda su estado previo, y la reversión, en orden inverso, enciende la madre y después la hija. Si una hija no se puede publicar, la madre tampoco (por eso `LegacyComponents`, madre de `DirectPlay`, queda afuera) |

### Capacidades
`quitar` (`Remove-WindowsCapability -Online -Name <nombre completo con versión>`). Aplicado si no está presente; un pendiente cuenta
como el estado al que va. No existe: `no_aplicable`. No se revierte: volver a agregarla pide Windows Update o un medio de
instalación (R-CAP-REVERSION). `requiere` es siempre `reiniciar` (R-CAP-REQUIERE).

### Comandos
| Punto | Regla |
|---|---|
| Cuándo | último recurso: solo si ningún tipo estructurado lo expresa. Hoy, uno: apagar la hibernación |
| Ejecutar | proceso hijo `powershell.exe` 5.1 de 64 bits, `-NoProfile -NonInteractive -ExecutionPolicy Bypass`, con el código por la entrada estándar. Tiempo límite: 120 s; si se pasa, se corta y es `fallido` con `TIEMPO_AGOTADO` |
| Consulta (`deteccion.consulta`) | código de salida 0 aplicado, 1 no aplicado, otro desconocido |
| Captura (`deteccion.captura`) | escribe una sola línea con el valor actual. Se guarda en `estado_previo.valor_inicial` antes de cambiar nada. Si sale con un código distinto de 0 o no escribe ninguna línea, es `CAPTURA_IMPOSIBLE` y la entrada se omite: nunca se guarda un valor vacío |
| Aplicar | sale con 0; otro código es `fallido` con `COMANDO_FALLIDO`. Después se vuelve a consultar: si no quedó, `PROTEGIDO` |
| Revertir | el código de reversión recibe el valor inicial en la variable de entorno `OPTIMIZER_VALOR_INICIAL`. Si la captura da algo distinto de lo que dejó el comando y del valor inicial, `MODIFICADO_DESPUES`, salvo que se confirme. Después se vuelve a capturar: si no es el valor inicial, `PROTEGIDO` |
| Reversible | solo con consulta y captura (R-CMD-CAPTURA). Sin ellas es irreversible y se oculta |
| Respaldo | la entrada guarda `codigo_reversion` y `deteccion` (copia de la consulta y la captura del átomo): revertir no necesita el catálogo (ADR 0007). `objetivo_resuelto` es el objetivo del átomo tal cual, en los cuatro tipos; la cuenta sale de `usuario_destino` |

La hibernación: aplica `powercfg.exe /hibernate off`, la captura lee `HibernateEnabled` de
`HKLM\SYSTEM\CurrentControlSet\Control\Power`, y la reversión corre `powercfg.exe /hibernate on` solo si el valor inicial era 1 (`-eq '1'`). No guarda el tipo de archivo
(`/type`): vuelve con el que Windows usa por omisión, y la opción lo dice.
Microsoft documenta esa orden para apagar y volver a encender la hibernación. Las otras dos órdenes que salieron del inventario no
son comandos: las variables de telemetría de `setx` son valores de registro, y el `wevtutil sl` de revi-playbook solo pasa `/q:false`,
que no cambia nada (el de privacy-sexy borra registros de eventos, que no tiene vuelta).

Vectores: `deteccion-aplicaciones-y-caracteristicas.json` (16 casos), `ida-y-vuelta-aplicaciones-y-caracteristicas.json` (14) y
`filtro-aplicaciones-y-caracteristicas.json` (4). Revisados a mano contra este ADR, uno de cada cinco: detección
`app-instalada-y-aprovisionada`, `aprovisionada`, `caracteristica-que-no-existe` y `comando-aplicado`; ida y vuelta
`desaprovisionar-no-se-revierte` y `comando-guarda-el-valor-y-lo-repone`; filtro `irreversibles-ocultos`, `sin-paquete-de-donde-volver`, `sin-copia-local-con-el-interruptor` y `grupo-mezclado`; sesión `grupo-mezclado-con-el-interruptor` y `grupo-mezclado-sin-el-interruptor` (una aplicación con copia y otra sin copia en el mismo plan).

## Depende de los ensayos en la máquina virtual
| # | Qué hay que comprobar | Si falla |
|---|---|---|
| V-6 | quitar una aplicación de cada clase de `decisiones/aplicaciones.json` para la cuenta y volver a registrarla sin red, desde el paquete aprovisionado | la aplicación pasa a irreversible |
| V-7 | quitar el aprovisionamiento y ver si la Tienda la ofrece | se corrige su clase |
| V-8 | apagar y volver a encender una característica sin red (`Recall`, `Printing-XPSServices-Features`), con el pendiente de reinicio en el medio | sale del catálogo |
| V-9 | quitar `App.StepsRecorder` y confirmar que sin red no vuelve | se confirma irreversible |
| V-10 | la hibernación: aplicar, reiniciar y revertir; que `HibernateEnabled` siga lo que hace `powercfg` | sale del catálogo |
| V-11 | `RemoveMicrosoftCopilotApp` en Pro: la documentación de Microsoft se contradice (la tabla de ediciones no marca Pro y la descripción dice que vale para Professional; la ADMX de la build 26300 la da para Pro) | si no hace efecto en Pro, se oculta para Pro |

## Alternativas
- `paquetes[]` y `patron` en el objetivo (propuesta de R en H-16): un nombre exacto por átomo alcanza y no arrastra paquetes que no se
  eligieron. Descartado por ahora.
- Reinstalar desde la Tienda al revertir: depende de internet y de que la Tienda siga ofreciendo la aplicación. Por eso eso es
  irreversible.
- Deshabilitar una característica quitando la carga (`-Remove`): libera espacio pero no vuelve sin internet. Queda provisional.
- Ejecutar comandos con `cmd`: una sola forma de ejecutar alcanza; queda provisional.

## Pendiente para la 0.4
- B-02 y B-03 de R (`REINICIO_PENDIENTE` al aplicar un `habilitar`, entradas viejas del mismo objetivo y el `0x80070032` que no
  viene de un reinicio): ver la fila Revertir de las características.
- Propuesta: para `appx`, «ni instalada ni aprovisionada» es `aplicado` (regla H-05 del ADR 0004 para lo que elimina), con
  `ya_estaba_aplicado` en la sesión. Hoy es `no_aplicable`, y por eso en la 0.3 la directiva de «Desactivar Copilot», que
  depende de «Quitar Copilot», no se ofrece si Copilot no está en la cuenta.
- Falta en el contrato el caso «el ajuste se revierte, su efecto no»: la directiva `RemoveMicrosoftCopilotApp` vuelve al revertir,
  pero lo que quitó en otras cuentas no. En la 0.3 se acepta porque el texto lo dice. `irreversible` no sirve: obliga a la
  estrategia `ninguna` y la directiva quedaría puesta para siempre.
- Falta un campo que diga «borra datos de la persona». En la 0.3 (P-46) los seis que pierden contenido propio llevan `riesgo` alto, y la interfaz los
  distingue de los de riesgo alto por Windows Update porque son de tipo `appx` o `caracteristica_opcional`. Además, la
  descripción de `alto` en el esquema habla de romper actualizaciones, seguridad, arranque o la Tienda, no de borrar datos.

## Consecuencias
- Un motor anterior a 1.3.0 oculta estos átomos con `MOTOR`.
- La detección suma un valor, `sin_copia_local`, que solo da `appx / desinstalar` (tipo provisional): los tipos congelados no cambian. Las sesiones reciben `mostrar_irreversibles`.
- Una actualización de Windows puede volver a aprovisionar o a instalar una aplicación. RF-10 lo detecta y avisa.
- Las opciones irreversibles (aplicaciones de la Tienda, desaprovisionar, capacidades) solo se ven con el interruptor.
