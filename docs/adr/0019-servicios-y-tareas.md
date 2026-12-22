# 0019. Servicios y tareas programadas

Estado: propuesto (T-016). Contrato **1.2.0** (MENOR, ADR 0008). Cierra H-17 para lo que se ofrece en la versión 0.2.

## Contexto
Los tipos `servicio` y `tarea_programada` eran provisionales. Las fuentes tocan 128 servicios y 150 tareas
(`fuentes/INVENTARIO-SERVICIOS.md`) de muchas maneras: algunas detienen el servicio, otras escriben el registro y otras
borran. Hace falta una sola forma, que se pueda deshacer.

## Decisión
**Se ofrecen tres acciones**, todas reversibles: `servicio / establecer_inicio`, `tarea_programada / deshabilitar` y
`tarea_programada / habilitar`. `detener`, `iniciar` y `eliminar` siguen provisionales: no se publican.

### Servicio
`valor`: `automatico`, `automatico_retrasado` (inicio diferido), `manual` o `deshabilitado`.

| Punto | Regla |
|---|---|
| Leer | `QueryServiceConfigW` (inicio y clase) y `QueryServiceConfig2W` con `SERVICE_CONFIG_DELAYED_AUTO_START_INFO` (marca de inicio diferido) |
| Aplicado si | el inicio es el del átomo. La marca cuenta solo si el inicio es automático: con ella es `automatico_retrasado` y sin ella, `automatico` |
| Escribir | `ChangeServiceConfigW`, solo el tipo de inicio, con `SERVICE_NO_CHANGE` en lo demás. La marca se toca con `ChangeServiceConfig2W` **solo** al dejar un inicio automático o al reponer la que había |
| Está en ejecución | **no se detiene ni se arranca nada**, ni al aplicar ni al revertir. El cambio vale desde el próximo reinicio, y por eso `requiere` es siempre `reiniciar` (R-SVC-REQUIERE). Microsoft documenta que un cambio de configuración de un servicio en ejecución no tiene efecto hasta que se detiene |
| Dependencias | el motor no mira ni cambia otros servicios. Uno que depende de uno deshabilitado no va a poder arrancar: lo resuelve el catálogo, poniéndolos en la misma opción o descartando el cambio, y lo dice la descripción |
| No existe, es un controlador, o es de otra clase | `no_aplicable`: se oculta. Un átomo común no toca una plantilla, y uno de plantilla no toca un servicio común |
| Estado previo | `existia` (siempre `true`), `inicio`, `en_ejecucion`, y `retrasado: true` solo si queda una marca que con ese inicio no hace nada |

`en_ejecucion` es informativo: no se compara ni se repone. Que un servicio arranque o pare solo entre la captura y la
escritura no es un cambio.

La marca sin efecto existe de verdad: en un Windows 11 Pro 26300 sin tocar, `dmwappushservice` es manual y la tiene puesta.

**Servicio por usuario** (`por_usuario: true`). Windows crea las copias `<nombre>_<sufijo>` a partir de una plantilla cuando
cada persona inicia sesión y las quita cuando la cierra. **Se cambia solo la plantilla; las copias no se tocan, no se miran y
no se respaldan.** Microsoft indica cambiarla en el registro: se lee y se escribe el valor `Start` (REG_DWORD: 2 automático, 3 manual,
4 deshabilitado) de `HKLM\SYSTEM\CurrentControlSet\Services\<nombre>`, y `DelayedAutostart` con la misma regla que arriba. Vale
la lectura independiente del ADR 0016. Una plantilla tiene el bit `0x40` en `Type` y no el `0x80`. `requiere` es
`cerrar_sesion`: ahí se vuelven a crear.

### Tarea programada
| Punto | Regla |
|---|---|
| Leer y escribir | objeto COM `Schedule.Service`: `GetFolder(carpeta).GetTask(nombre).Enabled`. Nada de `schtasks`: su salida cambia con el idioma |
| Aplicado si | `Enabled` es `false` (`deshabilitar`) o `true` (`habilitar`) |
| Está en ejecución | no se corta. `requiere` lo dice el átomo; lo normal es `nada` |
| No existe | `no_aplicable`. La carpeta cuenta: una tarea con el mismo nombre en otra carpeta es otra |
| Estado previo | `existia` (siempre `true`) y `habilitada`. Los desencadenadores no se tocan |

### Fallas, iguales en los dos tipos
| Situación | Resultado |
|---|---|
| no se puede leer al respaldar | `omitido`, `CAPTURA_IMPOSIBLE` |
| no está al respaldar, al cambiar o al revertir | `omitido`, `OBJETIVO_INEXISTENTE` |
| cambió entre el respaldo y la escritura | `omitido`, `MODIFICADO_ANTES` |
| Windows rechaza la escritura | `fallido`, `ACCESO_DENEGADO` |
| no da error, pero al releer no quedó | `fallido`, `PROTEGIDO` |
| al revertir está distinto de como quedó y de como estaba | `omitido`, `MODIFICADO_DESPUES`, salvo que se confirme |

**No se busca otro camino si Windows dice que no**: ni escribir `Start` en el registro de un servicio común, ni tomar posesión, ni
ejecutar como SYSTEM. Un servicio que rechaza a un administrador está protegido a propósito (P-31).

Con `ChangeServiceConfigW` y `Schedule.Service` escribe otro proceso de Windows, así que releer por ahí alcanza como
confirmación del ADR 0016. Al abrir, la comparación de ese ADR no incluye estos átomos.

Vectores: `deteccion-servicios-y-tareas.json`, `ida-y-vuelta-servicios-y-tareas.json`, `sesion-servicios-y-tareas.json` y
`filtro-servicios-y-tareas.json`.

## Depende de los ensayos en la máquina virtual
B midió en Windows 11 Enterprise 26100, con un administrador común. Esa máquina no reinicia ni crea copias por usuario: lo que
depende de eso sigue abierto. Si un ensayo da otra cosa, se corrige antes de publicar.

| # | Qué hay que comprobar | Medido | Si falla |
|---|---|---|---|
| V-1 | `ChangeServiceConfigW` deshabilita cada servicio del catálogo, dura después de reiniciar y vuelve | en parte: 212 de 214 comunes van y vuelven idénticos. Falta reiniciar | sale del catálogo |
| V-2 | cambiar el inicio no toca la marca de inicio diferido | sí | se guarda y se repone siempre |
| V-3 | con la plantilla deshabilitada, al volver a entrar las copias nacen deshabilitadas; y al revertir, como antes | la plantilla se cambia y vuelve, las 23. Faltan las copias | `requiere` pasa a `reiniciar` |
| V-4 | un administrador puede cambiar `Enabled` de cada tarea del catálogo, y volver deja su XML igual | 195 de 230 se dejan, y su XML vuelve igual | sale del catálogo |
| V-5 | «Apagar» con inicio rápido no alcanza y «Reiniciar» sí | sin medir | se ajusta el texto que pide reiniciar |

Otros hechos medidos, que confirman las reglas:
- **Solo se sabe intentando** si Windows deja cambiar un servicio: `DoSvc` acepta que le pidan el inicio que ya tiene y rechaza un
  cambio de verdad. Por eso es un `fallido` con `ACCESO_DENEGADO` y no un filtro previo.
- Al volver de automático a manual, `DelayedAutostart` puede quedar en 0 donde antes no estaba. Es el mismo estado: se lee por la API,
  que no los distingue, y no se borra. En una plantilla, donde se lee el registro, faltar y 0 también son lo mismo.
- `BITS` y `CryptSvc` cambian su inicio solos. No se publica un servicio que hace eso: `MODIFICADO_DESPUES` culparía a la persona.

**Windows Update (P-39)**: las tareas de `UpdateOrchestrator` quedan afuera hasta medirlas en un Windows completo. `WaaSMedicSvc` y
`DoSvc` rechazan el cambio, y el primero puede volver a habilitar a `wuauserv`: por eso la opción principal son las directivas.

**Excepción a P-32**: `FallbackOrder` = `MMPC` no sale de ninguna fuente. Existe para compensar P-39: Defender baja sus definiciones
directo de Microsoft, sin Windows Update ni WSUS. Está documentada para Pro desde Windows 10 1809. Por esa vía llegan menos seguido
que por Windows Update, así que la opción avisa que sirve solo si está apagado.

## Alternativas
- Detener el servicio al deshabilitarlo: arrastra a los que dependen de él, puede colgarse, y al revertir habría que arrancarlos en
  orden. Un reinicio logra lo mismo. Descartado.
- API primero y, si falla, el registro (propuesta de R en H-17): pasa por encima de una protección. Descartado.
- Escribir siempre `Start` en el registro: el administrador de servicios no se entera hasta reiniciar y puede pisarlo. Queda solo
  para las plantillas, que es lo que indica Microsoft.
- Cambiar también las copias por usuario: duran lo que dura la sesión y sus nombres cambian. Descartado.
- Mostrar desactivado lo que no existe: el programa muestra solo lo que tiene efecto (ADR 0006). Descartado.

## Consecuencias
- Un motor 1.0.0 o 1.1.0 oculta estos átomos con `MOTOR` y no los revierte (`NO_SOPORTADO_EN_MOTOR`). Una opción que mezcla registro
  y servicios va como `los_compatibles`: sigue sirviendo si falta alguno.
- `arranque` y `sistema` salen de los valores: son de controladores.
- Windows puede volver a habilitar una tarea al actualizarse. RF-10 lo detecta y avisa.
