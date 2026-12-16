# Pendiente de probar en Windows real (T-009)

Nada de esto está probado: en la PC del usuario solo se lee (P-14). Los átomos del catálogo se validaron contra el contrato y
con registros simulados. Falta ver **qué hace Windows**. Todo se prueba en la máquina virtual.

## Para cada átomo

1. Anotar edición y build. Probar al menos en Windows 11 y Windows 10 22H2 (19045).
2. Aplicar y releer: queda `aplicado`. Si Windows lo rechaza o lo repone solo, anotar el resultado (`PROTEGIDO`).
3. Mirar el efecto **antes** de reiniciar nada, después de reiniciar el Explorador y después de cerrar sesión. El menor paso que
   alcanza es el `requiere` correcto. Lo que dice hoy es un criterio prudente, no una medición.
4. Revertir: el registro vuelve igual (diff vacío) y el efecto desaparece.
5. Repetir los pasos 2 y 4 habiendo elevado con otra cuenta: cambia la persona que abrió el programa, no la que elevó.

Con lo que salga se corrigen `requiere`, textos y requisitos en `decisiones/registro.json`, con evidencia `laboratorio`.

## Lista

| Átomo | Qué hace | Pide hoy | Efecto que hay que ver | Dudas de este átomo |
|---|---|---|---|---|
| `reg-a0539871c23b629d` | Desactivar la aceleración del mouse | cerrar_sesion | En Configuración, "Mejorar la precisión del puntero" queda apagada; el puntero no acelera | ¿Rige sin cerrar sesión? ¿Alcanza con este valor, o los umbrales en 6 y 10 lo cambian? |
| `reg-ca0fa49c76e6595c` | Ocultar Galería del panel del Explorador | reiniciar_explorer | Galería no está en el panel del Explorador | Build mínimo 22000 inferido: ¿desde qué build existe Galería? `Software\Classes` es un enlace a `HKU\<SID>_Classes`: ¿se escribe y se limpia la clave a través de él? |
| `reg-95f9a7d5504107df` | Ocultar la página Inicio del panel del Explorador | reiniciar_explorer | Inicio no está en el panel del Explorador | Build mínimo 22000 inferido: ¿desde qué build tiene efecto? Mismo enlace que Galería. Con `8ab34d60`, ¿qué abre el Explorador? |
| `reg-529f85c03bff6292` | No abrir la barra de juegos con el control | cerrar_sesion | El botón central del control no abre la barra de juegos; Windows + G sí | Hace falta un control físico: si la VM no lo permite, comprobar solo el interruptor de Configuración. ¿Existe en Windows 10? |
| `reg-e4b2cf7ae5537601` | No aprender de lo que escribís a mano | cerrar_sesion | El interruptor de personalización de entrada manuscrita y escritura queda apagado | ¿Queda apagado con este solo, o hace falta también `798dbbdf` y `76016d80`? |
| `reg-798dbbdf251e8bb1` | No aprender de lo que escribís con el teclado | cerrar_sesion | El mismo interruptor | Lo mismo, con `e4b2cf7a` y `76016d80` |
| `reg-76016d80952dcb7f` | No usar tus contactos para las sugerencias de escritura | cerrar_sesion | El mismo interruptor | Sin respaldo de Microsoft: ¿tiene algún efecto visible por sí solo? |
| `reg-5af8eee3a21639b0` | Poner en cero la cantidad de pedidos de opinión | cerrar_sesion | La frecuencia de comentarios queda en "Nunca" | Va junto con `PeriodInNanoSeconds`: probar los dos, con las tres variantes del período de la fila siguiente |
| `reg-2c6a1d0adb473681` | Poner en cero el tiempo entre pedidos de opinión | cerrar_sesion | La frecuencia de comentarios queda en "Nunca" | Va junto con `5af8eee3`. Medir tres variantes, siempre con la cantidad en 0: período DWORD 0, QWORD 0 y borrado. ¿Con cuáles Configuración muestra "Nunca"? A favor de DWORD: lo documenta Microsoft y así lo escriben optimizer y thisiswin11. En contra: la misma página da 864000000000 para "Una vez al día", que no entra en un DWORD. winutil y win11debloat lo borran |
| `reg-f8ca846fba9f4910` | Desactivar el reconocimiento de voz en línea | cerrar_sesion | El reconocimiento de voz en línea queda apagado; el dictado que lo usa no funciona | ¿Deja de andar también el dictado de Windows + H? El texto de riesgo lo da a entender |
| `reg-7b16d9901565d668` | Desactivar el identificador de publicidad | cerrar_sesion | El interruptor del identificador de publicidad queda apagado | Microsoft lo documenta en HKLM: confirmar que en el usuario mueve el interruptor |
| `reg-b507fed3b670e7dc` | Mostrar los archivos ocultos | reiniciar_explorer | Se ven los archivos ocultos y no los protegidos del sistema | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-bc7f093c39f64942` | Mostrar las extensiones de los archivos | reiniciar_explorer | Se ven las extensiones de todos los archivos | ¿Hace falta reiniciar el Explorador, o cambia solo? Microsoft describe el valor al revés: confirmar que 0 las muestra |
| `reg-8ab34d60af0d8aba` | Abrir el Explorador en Este equipo | reiniciar_explorer | Una ventana nueva del Explorador abre Este equipo | Sin respaldo de Microsoft. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-690b345894a58fc8` | Ocultar el botón Vista de tareas | reiniciar_explorer | El botón Vista de tareas no está; Windows + Tab funciona | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-4ea60cdaabb79f34` | Quitar las sugerencias del menú Inicio | reiniciar_explorer | El interruptor de recomendaciones de Inicio queda apagado | Build mínimo 22000 inferido: ¿desde qué build tiene efecto? ¿Alcanza con reiniciar el Explorador? |
| `reg-cee817213f454dbe` | No registrar qué aplicaciones abrís | cerrar_sesion | Inicio no muestra las más usadas; el interruptor de seguimiento queda apagado | ¿Hace falta cerrar sesión? ¿Se comporta igual en Windows 10 y 11? |
| `reg-a5d43ce1f457b160` | Alinear a la izquierda los iconos de la barra de tareas | reiniciar_explorer | Los iconos están a la izquierda | Build mínimo 22000 inferido: confirmarlo en 22000. Microsoft documenta otro nombre: confirmar que este también rige. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-9f0649ad21b19c42` | Agregar Finalizar tarea a la barra de tareas | reiniciar_explorer | El menú del icono de una aplicación abierta tiene Finalizar tarea | Build 22621.2506 documentado: ¿no hace nada en 22621.2361? ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-0d47678ed833c3e3` | Desactivar las experiencias personalizadas | cerrar_sesion | El interruptor de experiencias personalizadas queda apagado | ¿Rige sin cerrar sesión? |
| `reg-aa58ea9d7b739878` | Desactivar los avisos de las aplicaciones | cerrar_sesion | El interruptor general de notificaciones queda apagado y no aparecen avisos | Sin respaldo de Microsoft. ¿Se silencian también los de seguridad? El texto de riesgo lo da a entender |
| `reg-c808cf3656af00d9` | Ocultar la búsqueda de la barra de tareas | reiniciar_explorer | No hay cuadro ni icono de búsqueda | ¿Hace falta reiniciar el Explorador, o cambia solo? ¿Es igual en Windows 10? |
| `reg-751ca6fd29635d9f` | Mostrar la búsqueda solo como icono | reiniciar_explorer | La búsqueda es solo un icono | ¿Hace falta reiniciar el Explorador, o cambia solo? ¿Es igual en Windows 10? |
| `reg-5b2f19fafab8081a` | Usar el modo oscuro en las aplicaciones | reiniciar_explorer | Configuración y el Explorador se ven oscuros | Microsoft no dice qué número es oscuro: confirmar que es 0. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-1d9068da230966b9` | Desactivar las transparencias | reiniciar_explorer | Barra de tareas e Inicio con fondo sólido | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-85dc7e1b8cc9d506` | Usar el modo oscuro en Windows | reiniciar_explorer | La barra de tareas e Inicio se ven oscuros | Lo mismo: confirmar que 0 es oscuro. ¿Hace falta reiniciar el Explorador, o cambia solo? |

## Tanda 1 de T-011

En todos hay que ver que lo que dice el título pase de verdad y que `requiere` alcance. Primero los que Microsoft no
documenta: si alguno no hace nada en Windows 11, se saca. Dudas propias:
- `DisableSearchBoxSuggestions`: Microsoft lo documenta para el Explorador. ¿Saca también los resultados web de Inicio?
- `BingSearchEnabled`: ¿sigue teniendo efecto en la compilación 26300?
- `DisableGenerativeErase` y `DisableRemoveBackground`: no están en las plantillas de la 26300. ¿Hacen algo?
- `AllowGameDVR`: ¿la barra de juegos se abre igual, sin grabar?

| Átomo | Qué hace | Valor | Pide hoy | Cambio exacto en Microsoft |
|---|---|---|---|---|
| `reg-e569ec3de4cf7ef4` | Activar el Modo de juego | `AutoGameModeEnabled` | cerrar_sesion | sí |
| `reg-dcab27f06403901f` | Quitar el aviso inicial de la barra de juegos | `ShowStartupPanel` | cerrar_sesion | no |
| `reg-11d5a6e00f3cf787` | No agregar las aplicaciones promocionadas del fabricante | `OemPreInstalledAppsEnabled` | cerrar_sesion | no |
| `reg-9c50ccb3285dd65a` | No agregar las aplicaciones promocionadas de Microsoft | `PreInstalledAppsEnabled` | cerrar_sesion | no |
| `reg-8ce2083801fd4c95` | Quitar los textos sobre la imagen de bloqueo | `RotatingLockScreenOverlayEnabled` | cerrar_sesion | no |
| `reg-eecbff5df42cdfc3` | No instalar aplicaciones sugeridas sin avisar | `SilentInstalledAppsEnabled` | cerrar_sesion | no |
| `reg-bfe89973b77fa1b7` | Quitar las ayudas emergentes sobre funciones | `SoftLandingEnabled` | cerrar_sesion | no |
| `reg-da157436aecf5673` | No mostrar las novedades después de actualizar | `SubscribedContent-310093Enabled` | cerrar_sesion | no |
| `reg-3f5d8187529dee1f` | Quitar los consejos de la pantalla de bloqueo | `SubscribedContent-338387Enabled` | cerrar_sesion | no |
| `reg-f5ef0a260740a48e` | Quitar los consejos de Windows | `SubscribedContent-338389Enabled` | cerrar_sesion | no |
| `reg-ce5e79c54b9604ea` | Quitar las sugerencias de Configuración (1 de 3) | `SubscribedContent-338393Enabled` | cerrar_sesion | no |
| `reg-735cf65a32843f26` | Quitar las sugerencias de Configuración (2 de 3) | `SubscribedContent-353694Enabled` | cerrar_sesion | no |
| `reg-f504bb91336c2ecd` | Quitar las sugerencias de Configuración (3 de 3) | `SubscribedContent-353696Enabled` | cerrar_sesion | no |
| `reg-e40104c3f6e76cc4` | Quitar los avisos de servicios en la nube del Explorador | `ShowSyncProviderNotifications` | reiniciar_explorer | no |
| `reg-6f4a47dabef15bca` | Quitar los avisos de cuenta del menú Inicio | `Start_AccountNotifications` | reiniciar_explorer | no |
| `reg-1b66e1483f00f997` | Desactivar las capturas de la barra de juegos | `AppCaptureEnabled` | cerrar_sesion | no |
| `reg-83a30c679523f67f` | Desactivar las notificaciones sugeridas | `Enabled` | cerrar_sesion | no |
| `reg-43c430b78de88531` | Desactivar Cocreator en Paint | `DisableCocreator` | cerrar_sesion | sí |
| `reg-47672954b2b6f174` | Desactivar el borrado generativo de Paint | `DisableGenerativeErase` | cerrar_sesion | no |
| `reg-8139a038ce59d497` | Desactivar el relleno generativo de Paint | `DisableGenerativeFill` | cerrar_sesion | sí |
| `reg-9aea14dce1eff7ba` | Desactivar el Creador de imágenes de Paint | `DisableImageCreator` | cerrar_sesion | sí |
| `reg-dbcc0fea57730d3e` | Desactivar Quitar fondo en Paint | `DisableRemoveBackground` | cerrar_sesion | no |
| `reg-00a288ec22c7786e` | Quitar los resultados de Bing de la búsqueda | `BingSearchEnabled` | reiniciar_explorer | no |
| `reg-79ec36af2a606158` | No pedir que termines de configurar el equipo | `ScoobeSystemSettingEnabled` | cerrar_sesion | no |
| `reg-937e653bc751f875` | Desactivar los widgets | `AllowNewsAndInterests` | reiniciar_explorer | sí |
| `reg-a3720f5c1e8fb55c` | Desactivar el tablero de widgets | `DisableWidgetsBoard` | reiniciar_explorer | sí |
| `reg-c395a65a0f11beaf` | Quitar los widgets de la pantalla de bloqueo | `DisableWidgetsOnLockScreen` | cerrar_sesion | sí |
| `reg-4e50e2efe3f6a987` | No sugerir contenido de otras empresas | `DisableThirdPartySuggestions` | cerrar_sesion | sí |
| `reg-cc6a2e746b49a3e4` | Desactivar las sugerencias del cuadro de búsqueda | `DisableSearchBoxSuggestions` | reiniciar_explorer | sí |
| `reg-461d671c04c48585` | Quitar los sitios web recomendados del menú Inicio | `HideRecommendedPersonalizedSites` | reiniciar_explorer | sí |
| `reg-a67cf2b0d587b621` | Bloquear la grabación y transmisión de juegos | `AllowGameDVR` | cerrar_sesion | sí |
| `reg-5fa0b7dc5a5cbc29` | No buscar en la nube | `AllowCloudSearch` | cerrar_sesion | sí |
| `reg-095c19f5c479fb2c` | No usar la ubicación en la búsqueda | `AllowSearchToUseLocation` | cerrar_sesion | sí |
| `reg-5aafa655c83e8d9a` | Quitar los destacados de la búsqueda | `EnableDynamicContentInWSB` | reiniciar_explorer | sí |
| `reg-5e5e3f4215f696db` | Pausar la indización con batería | `PreventIndexOnBattery` | reiniciar | sí |
| `reg-43820ae7fe04bca8` | Impedir las consultas remotas al índice | `PreventRemoteQueries` | reiniciar | sí |
| `reg-4ef170d5a87eb506` | Desactivar Click to Do | `DisableClickToDo` | cerrar_sesion | sí |
| `reg-23cd5bc80a0c0065` | Desactivar la grabación de juegos | `GameDVR_Enabled` | cerrar_sesion | no |

## Tanda 2 de T-011

Igual que la tanda 1. **Candidatos a salir** si en la 26300 no hacen nada, porque Microsoft no los documenta: los de la tabla con
"no", más `DisableGenerativeErase`, `DisableRemoveBackground` y `BingSearchEnabled` de la tanda 1. Dudas propias:
- `DisableAIDataAnalysis` (Recall, irreversible): ¿aparece solo con Opciones avanzadas? ¿Borra las capturas? Probar solo en la VM.
- `AllowTelemetry` en 1: ¿Configuración muestra los datos opcionales apagados y bloqueados en Pro?
- `HideRecommendedSection`: hubo compilaciones en las que solo regía en Education. ¿Oculta la sección en Pro?
- `SettingsPageVisibility`: `hide:home` pisa otra lista que ya hubiera. Revertir tiene que devolver la anterior.
- `GlobalUserDisabled`: Windows 11 ya no tiene ese interruptor general. ¿Sigue frenando el segundo plano?
- `DisableFileSyncNGSC`: ¿qué pasa con Documentos y Escritorio si OneDrive los respaldaba?
- `EnableNetworkProtection`: ¿rige con otro antivirus instalado?
- Permisos (`ConsentStore`): ¿Configuración los muestra apagados y deja volver a prenderlos?

| Átomo | Qué hace | Valor | Pide hoy | Cambio exacto en Microsoft |
|---|---|---|---|---|
| `reg-0c9fad9f33cb0fdf` | Sin estadísticas de escritura | `InsightsEnabled` | cerrar_sesion | no |
| `reg-b9d32afd44a2d3cb` | Sin autocorrección | `EnableAutocorrection` | cerrar_sesion | no |
| `reg-93de9b722cde5c2c` | No poner punto con dos espacios | `EnableDoubleTapSpace` | cerrar_sesion | no |
| `reg-4cbc8a96d58bb53a` | No agregar un espacio tras la sugerencia | `EnablePredictionSpaceInsertion` | cerrar_sesion | no |
| `reg-2070d93bc4f731e0` | Sin marcar los errores de ortografía | `EnableSpellchecking` | cerrar_sesion | no |
| `reg-4c5e1c835e344623` | No proponer palabras | `EnableTextPrediction` | cerrar_sesion | no |
| `reg-449a738275c3a6a9` | Aplicaciones de la tienda sin segundo plano | `GlobalUserDisabled` | cerrar_sesion | no |
| `reg-ce574e8d359af375` | No recibir archivos de equipos cercanos | `NearShareChannelUserAuthzPolicy` | cerrar_sesion | no |
| `reg-eac9e4d1a58a1e8b` | Que las aplicaciones no vean tus datos de movimiento | `Value` | cerrar_sesion | no |
| `reg-52dd2d2b6edfb3cc` | Que una aplicación no vea datos de las otras | `Value` | cerrar_sesion | no |
| `reg-716ad1833b149e67` | Que las aplicaciones no vean tu calendario | `Value` | cerrar_sesion | no |
| `reg-973780b34610d3e5` | Que las aplicaciones no entren a todos tus archivos | `Value` | cerrar_sesion | no |
| `reg-fdffca957f2a8d55` | Que las aplicaciones no lean tus mensajes | `Value` | cerrar_sesion | no |
| `reg-e6879862b9b10ba2` | Que las aplicaciones no entren a Documentos | `Value` | cerrar_sesion | no |
| `reg-e64672df1f89951b` | Que las aplicaciones no sepan dónde estás | `Value` | cerrar_sesion | no |
| `reg-04d87916a3839d15` | Que las aplicaciones no entren a Imágenes | `Value` | cerrar_sesion | no |
| `reg-a3d5f68efd6fd78d` | Que las aplicaciones no manejen Bluetooth ni wifi | `Value` | cerrar_sesion | no |
| `reg-b1777aade38b8879` | Que las aplicaciones no vean los datos de tu cuenta | `Value` | cerrar_sesion | no |
| `reg-c1e10343db3edf0a` | Que las aplicaciones no vean tus tareas | `Value` | cerrar_sesion | no |
| `reg-544486e6de5a0d85` | Que las aplicaciones no entren a Videos | `Value` | cerrar_sesion | no |
| `reg-7041c8d262aa55e4` | No ofrecer seguir lo que hacías en el teléfono | `IsResumeAllowed` | cerrar_sesion | no |
| `reg-d79a9ec25f5b95e0` | Menú completo con más de 15 archivos elegidos | `MultipleInvokePromptMinimum` | reiniciar_explorer | no |
| `reg-3aeaadff7652b61b` | Ocultar las letras de las unidades | `ShowDriveLettersFirst` | reiniciar_explorer | no |
| `reg-d04cc00bbd37138e` | No mostrar las carpetas frecuentes | `ShowFrequent` | reiniciar_explorer | no |
| `reg-df6d25f7707a5d81` | No mostrar los archivos recientes | `ShowRecent` | reiniciar_explorer | no |
| `reg-72cf5822f9e81bc5` | Sin casillas para seleccionar | `AutoCheckSelect` | reiniciar_explorer | no |
| `reg-4e22db23d672525b` | Que agitar una ventana no minimice las demás | `DisallowShaking` | reiniciar_explorer | no |
| `reg-31ee0c156b4a17bd` | Un clic abre la última ventana usada | `LastActiveClick` | reiniciar_explorer | no |
| `reg-047eca31bd25371e` | Barra de tareas sin animaciones | `TaskbarAnimations` | reiniciar_explorer | no |
| `reg-0ed3494383ff16cc` | Ver el detalle al copiar archivos | `EnthusiastMode` | nada | no |
| `reg-b52d89ff38531649` | Abrir sin espera los programas del inicio | `StartupDelayInMSec` | cerrar_sesion | no |
| `reg-f767dd11d3d508d8` | Sin aviso de poco espacio en disco | `NoLowDiskSpaceChecks` | cerrar_sesion | no |
| `reg-9fef2e12c7664d2c` | Configuración sin su página Inicio | `SettingsPageVisibility` | nada | no |
| `reg-e298d65e97719b96` | No sincronizar el idioma | `Enabled` | cerrar_sesion | no |
| `reg-8d1b1aff3d57b2cd` | Menú Inicio con todas las aplicaciones en una lista | `AllAppsViewMode` | reiniciar_explorer | no |
| `reg-49730132f473db26` | Menú Inicio sin el panel del teléfono | `IsEnabled` | reiniciar_explorer | no |
| `reg-c16131829ef0a630` | No compartir muestras de escritura a mano | `PreventHandwritingDataSharing` | cerrar_sesion | no |
| `reg-6930395eeb3aebd6` | Menú Inicio con más lugar para tus anclados | `Start_Layout` | reiniciar_explorer | sí |
| `reg-c11ff9275fe8da69` | No mostrar archivos abiertos hace poco | `Start_TrackDocs` | reiniciar_explorer | sí |
| `reg-acbac06574e0ebd5` | Configuración sin ayuda por internet | `AllowOnlineTips` | cerrar_sesion | sí |
| `reg-3d40cc8d4f8f554e` | No volver a la ubicación original | `LinkResolveIgnoreLinkInfo` | cerrar_sesion | sí |
| `reg-4ef52e42633d73d7` | No ejecutar los archivos autorun | `NoAutorun` | cerrar_sesion | sí |
| `reg-dab2bdfd0d81ebcb` | Desactivar la reproducción automática en todas las unidades | `NoDriveTypeAutoRun` | cerrar_sesion | sí |
| `reg-15c86ef6b6b9466d` | No recorrer el disco | `NoResolveSearch` | cerrar_sesion | sí |
| `reg-5178d161085e2c96` | No usar el rastreo de NTFS | `NoResolveTrack` | cerrar_sesion | sí |
| `reg-f29ce0c274adde1c` | Menú Inicio sin la lista de todas las aplicaciones | `NoStartMenuMorePrograms` | reiniciar_explorer | sí |
| `reg-40d32ade44cddb43` | No bajar listas de proveedores web | `NoWebServices` | cerrar_sesion | sí |
| `reg-1abd4f98db40e5a5` | No mandar muestras de lo que escribís | `AllowLinguisticDataCollection` | cerrar_sesion | sí |
| `reg-88bf6bb65a71203b` | Fuera del programa de mejora de la experiencia | `CEIPEnable` | reiniciar | sí |
| `reg-2a69c174a747bd9f` | No bajar modelos de voz nuevos | `AllowSpeechModelUpdate` | cerrar_sesion | sí |
| `reg-3b90dca58b3c5d6f` | Buscar definiciones de virus al arrancar | `UpdateOnStartUp` | reiniciar | sí |
| `reg-8554cc3cfc1ad42d` | Bloquear sitios peligrosos en todos los programas | `EnableNetworkProtection` | reiniciar | sí |
| `reg-4e9bc879df247085` | Desactivar la telemetría de aplicaciones | `AITEnable` | reiniciar | sí |
| `reg-88d0f4b0c42f4201` | Desactivar el inventario de programas | `DisableInventory` | reiniciar | sí |
| `reg-3614294336d84c35` | Sin el asistente de compatibilidad | `DisablePCA` | reiniciar | sí |
| `reg-d9d86953c0756116` | Sin la pestaña Compatibilidad | `DisablePropPage` | reiniciar_explorer | sí |
| `reg-646322d25cd58191` | Desactivar la Grabación de acciones | `DisableUAR` | cerrar_sesion | sí |
| `reg-c29c823c620a8f61` | Que las aplicaciones no se activen con tu voz | `LetAppsActivateWithVoice` | cerrar_sesion | sí |
| `reg-fe95fd582fc9a96d` | Que las aplicaciones no hablen con dispositivos cercanos | `LetAppsSyncWithDevices` | cerrar_sesion | sí |
| `reg-11fc4b3aa3c96369` | Mandar solo los datos de diagnóstico obligatorios | `AllowTelemetry` | reiniciar | sí |
| `reg-942bcd37488e7347` | Que el diagnóstico no use un proxy con contraseña | `DisableEnterpriseAuthProxy` | reiniciar | sí |
| `reg-1dfe16aae3c86a30` | Sin avisos sobre cambios en el diagnóstico | `DisableTelemetryOptInChangeNotification` | cerrar_sesion | sí |
| `reg-d7c2a9ea8313378a` | No juntar registros de diagnóstico adicionales | `LimitDiagnosticLogCollection` | reiniciar | sí |
| `reg-8c16698dd82c23ec` | Limitar los volcados de memoria | `LimitDumpCollection` | reiniciar | sí |
| `reg-c37bf0b45e93b2e4` | Explorador sin archivos de tu cuenta en la nube | `DisableGraphRecentItems` | reiniciar_explorer | sí |
| `reg-726eef72872d247f` | Menú Inicio sin la lista de aplicaciones nuevas | `HideRecentlyAddedApps` | reiniciar_explorer | sí |
| `reg-5e4480678e8ed232` | Menú Inicio sin la sección Recomendado | `HideRecommendedSection` | reiniciar_explorer | sí |
| `reg-b6a321f65816bdcf` | Sin reproducción automática en cámaras y teléfonos | `NoAutoplayfornonVolume` | cerrar_sesion | sí |
| `reg-736d9c532d7d7767` | Sin globos que presentan funciones | `NoBalloonFeatureAdvertisements` | cerrar_sesion | sí |
| `reg-efeaa5b8579c1ffc` | No ofrecer la tienda para abrir un archivo | `NoUseStoreOpenWith` | cerrar_sesion | sí |
| `reg-f75af47300341c6a` | Menú Inicio sin la lista de más usadas | `ShowOrHideMostUsedApps` | reiniciar_explorer | sí |
| `reg-160e4d3c227de64e` | No guardar mensajes de texto en la nube | `AllowMessageSync` | cerrar_sesion | sí |
| `reg-b558d7b70d446dec` | No usar OneDrive en este equipo | `DisableFileSyncNGSC` | reiniciar | sí |
| `reg-8bca7ac3bcefc54b` | Sin la revisión automática de problemas | `EnabledExecution` | reiniciar | sí |
| `reg-a588b26b125c5196` | No sincronizar la lista de aplicaciones | `DisableAppSyncSettingSync` | cerrar_sesion | sí |
| `reg-3104369157402d62` | Impedir que se reactive: la lista de aplicaciones | `DisableAppSyncSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-f8e3827591345426` | No sincronizar los ajustes de las aplicaciones | `DisableApplicationSettingSync` | cerrar_sesion | sí |
| `reg-5a7f510b7842527a` | Impedir que se reactive: los ajustes de las aplicaciones | `DisableApplicationSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-e03de717fbf72b2f` | No sincronizar las contraseñas | `DisableCredentialsSettingSync` | cerrar_sesion | sí |
| `reg-28a7f7bbf4c3e20f` | Impedir que se reactive: las contraseñas | `DisableCredentialsSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-f8244e1f170c4c1a` | No sincronizar el tema del escritorio | `DisableDesktopThemeSettingSync` | cerrar_sesion | sí |
| `reg-36b122979379f2b4` | Impedir que se reactive: el tema del escritorio | `DisableDesktopThemeSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-004b804448a0b005` | No sincronizar la personalización | `DisablePersonalizationSettingSync` | cerrar_sesion | sí |
| `reg-e8bc44bba08580a3` | Impedir que se reactive: la personalización | `DisablePersonalizationSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-a9c4ccdfec56a8d0` | No sincronizar los ajustes de Windows | `DisableSettingSync` | cerrar_sesion | sí |
| `reg-179f13fbb249e62b` | Impedir que se reactive: los ajustes de Windows | `DisableSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-467889c7c048b641` | No sincronizar el menú Inicio | `DisableStartLayoutSettingSync` | cerrar_sesion | sí |
| `reg-d0851cfd2cf5ed3c` | Impedir que se reactive: el menú Inicio | `DisableStartLayoutSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-75bd7dae1f4b2ef1` | No sincronizar con conexiones de uso medido | `DisableSyncOnPaidNetwork` | cerrar_sesion | sí |
| `reg-d64290e81bb32a51` | No sincronizar el navegador | `DisableWebBrowserSettingSync` | cerrar_sesion | sí |
| `reg-fac48c8a410b200c` | Impedir que se reactive: el navegador | `DisableWebBrowserSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-dbc63bb141765ae0` | No sincronizar los demás ajustes | `DisableWindowsSettingSync` | cerrar_sesion | sí |
| `reg-0b3ad5a862f68b8d` | Impedir que se reactive: los demás ajustes | `DisableWindowsSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-475f1874f8e875e4` | Sin historial del portapapeles | `AllowClipboardHistory` | nada | sí |
| `reg-e3b3b234e3f83d5b` | No compartir el portapapeles entre equipos | `AllowCrossDeviceClipboard` | nada | sí |
| `reg-ceb8fa2e35e44d50` | Desactivar el registro de actividades | `EnableActivityFeed` | cerrar_sesion | sí |
| `reg-776b6154624c9da1` | No anotar las actividades | `PublishUserActivities` | cerrar_sesion | sí |
| `reg-2d1db6f8357b0c4a` | No subir las actividades a la nube | `UploadUserActivities` | cerrar_sesion | sí |
| `reg-f74956629eda4d99` | No mandar informes de errores | `Disabled` | reiniciar | sí |
| `reg-ae687143c0090ae4` | Informes de errores sin datos adicionales | `DontSendAdditionalData` | cerrar_sesion | sí |
| `reg-e94692350529ed48` | Sin Recall | `DisableAIDataAnalysis` | cerrar_sesion | sí |

## Tandas 3 y 4 de T-011

Vale lo mismo que en la tanda 2: los de la tabla con "no" son los primeros candidatos a salir si no hacen nada. Dudas propias:
- Edge: ¿las 22 directivas rigen en Pro sin dominio? Mirarlas en `edge://policy`: una que se ignora aparece con error.
- `NoAutoRebootWithLoggedOnUsers` con `AUOptions` en 4: ¿espera de verdad? ¿Configuración sigue dejando buscar a mano?
- `PreventDeviceMetadataFromNetwork`: Microsoft va a sacar esa función. ¿Sigue haciendo algo?
- `NoActiveProbe`: ¿qué muestra el icono de red? ¿Qué aplicaciones creen que no hay internet?
- `EnableRegistrars` y `DisableWcnUi`: ¿todavía hay un asistente de WPS en Windows 11?
- `DisableHTTPPrinting`: ¿alguna impresora doméstica deja de andar?
- `AllowUntriggeredNetworkTrafficOnSettingsPage` y `AutoDownloadAndUpdateMapData`: ¿queda la página de mapas?
- `EnableCdp`: ¿se pisa con Uso en proximidad y con el portapapeles compartido? Revertir los tres en distinto orden.
- `DisableWpbtExecution`, `HwSchMode` y `SystemResponsiveness`: la VM puede no alcanzar; hace falta un equipo real.

| Átomo | Qué hace | Valor | Pide hoy | Cambio exacto en Microsoft |
|---|---|---|---|---|
| `reg-a60ad3dffc2c0a3e` | Cerrar sin preguntar lo que traba el apagado | `AutoEndTasks` | cerrar_sesion | no |
| `reg-f33accca3911aa2e` | Mover ventanas mostrando solo el borde | `DragFullWindows` | cerrar_sesion | no |
| `reg-d12ac86287033172` | Fondo de pantalla sin perder calidad | `JPEGImportQuality` | cerrar_sesion | no |
| `reg-deb96f1bedb3ff65` | Que las ventanas no se acomoden solas | `WindowArrangementActive` | cerrar_sesion | no |
| `reg-8b8a9fa58443a1f2` | Sin animación al minimizar | `MinAnimate` | cerrar_sesion | no |
| `reg-270ec26e0244887c` | Que Impr Pant copie la pantalla sin abrir Recortes | `PrintScreenKeyForSnippingEnabled` | cerrar_sesion | no |
| `reg-163068032a6b75df` | Sacar el cartel de equipo no compatible (1 de 2) | `SV1` | cerrar_sesion | no |
| `reg-0d71b5ebf8e7fb9e` | Sacar el cartel de equipo no compatible (2 de 2) | `SV2` | cerrar_sesion | no |
| `reg-f35bbf4d7a7bd9ac` | Sacar la carita | `DisableEmoticon` | reiniciar | no |
| `reg-30b60167a836dd4f` | Mostrar los datos del error | `DisplayParameters` | reiniciar | no |
| `reg-ed6504dd3cbeb621` | Que la placa de video organice su trabajo | `HwSchMode` | reiniciar | no |
| `reg-89a9f642c868bf73` | Que un desconocido no liste cuentas ni carpetas | `RestrictAnonymous` | reiniciar | no |
| `reg-fd26b227c143059e` | No permitir el control remoto | `fAllowFullControl` | cerrar_sesion | no |
| `reg-c620b4be7e6fcb3f` | No permitir invitaciones | `fAllowToGetHelp` | cerrar_sesion | no |
| `reg-f32a7efa5baae36c` | Que la placa madre no instale programas | `DisableWpbtExecution` | reiniciar | no |
| `reg-c1fc36b0f31d859c` | Apagar de verdad (sin inicio rápido) | `HiberbootEnabled` | nada | no |
| `reg-45d2d1b322dc6023` | Hora compatible con Linux en el mismo equipo | `RealTimeIsUniversal` | reiniciar | no |
| `reg-98c3fb485416f369` | Que Windows no maneje las luces | `AmbientLightingEnabled` | nada | no |
| `reg-170d3a95c64831c2` | No mandar datos de uso | `UsageTracking` | cerrar_sesion | no |
| `reg-61e74fb6f133cbe5` | No bajar el volumen durante una llamada | `UserDuckingPreference` | cerrar_sesion | no |
| `reg-fd01e48487036fac` | Quitar el permiso para personalizar la escritura | `AcceptedPrivacyPolicy` | cerrar_sesion | no |
| `reg-223c6aeb937976d9` | Configuración sin la página del programa Insider | `HideInsiderPage` | nada | no |
| `reg-272167f03d219251` | Que los controladores no instalen programas extra | `DisableCoInstallers` | reiniciar | no |
| `reg-406d4c6fe989d4d2` | Sin diseños al pasar por Maximizar | `EnableSnapAssistFlyout` | reiniciar_explorer | no |
| `reg-0a631a8654939673` | Sin diseños al arrastrar hacia arriba | `EnableSnapBar` | reiniciar_explorer | no |
| `reg-012f584b5cfc6833` | No sugerir qué ventana poner al lado | `SnapAssist` | reiniciar_explorer | no |
| `reg-364266f0b307760d` | Escritorio sin el icono sobre la foto del día | `{2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | reiniciar_explorer | no |
| `reg-d1af1175edb0b5d4` | Configuración sin avisos sobre tu cuenta | `EnableAccountNotifications` | nada | no |
| `reg-9cc6ed3f27fd668d` | Sin vista previa del escritorio | `EnableAeroPeek` | reiniciar_explorer | no |
| `reg-13b07a88656a8224` | No mostrar tu lista de idiomas a los sitios web | `HttpAcceptLanguageOptOut` | cerrar_sesion | sí |
| `reg-0d0f1c76095f5230` | Guardar poco cuando Windows se cae | `CrashDumpEnabled` | reiniciar | sí |
| `reg-5f6e8b5cb101a615` | Permitir rutas de más de 260 caracteres | `LongPathsEnabled` | reiniciar | sí |
| `reg-854b6c62227ca30e` | No frenar los programas en segundo plano | `PowerThrottlingOff` | reiniciar | sí |
| `reg-323b168dda51c426` | No conectarse a redes wifi abiertas sugeridas | `AutoConnectAllowedOEM` | reiniciar | sí |
| `reg-704b67228cf60aea` | Más procesador para audio, video y juegos | `SystemResponsiveness` | reiniciar | sí |
| `reg-68f5525ac2254e67` | Que Windows no cambie tu impresora predeterminada | `LegacyDefaultPrinterMode` | cerrar_sesion | sí |
| `reg-7df780f6f82eb90f` | No recibir las novedades antes que los demás | `IsContinuousInnovationOptedIn` | nada | sí |
| `reg-c63ec1d079dca606` | No volver a entrar solo después de reiniciar | `DisableAutomaticRestartSignOn` | nada | sí |
| `reg-9569e323b5f23296` | Cuentas nuevas sin la animación de bienvenida | `EnableFirstLogonAnimation` | nada | sí |
| `reg-c2df8cd9ba913132` | Ver qué está haciendo al arrancar y apagar | `verbosestatus` | nada | sí |
| `reg-c08a694b77a1d320` | Páginas de error sin sugerencias | `AlternateErrorPagesEnabled` | nada | sí |
| `reg-bacd71256230b7ca` | No iniciar sesión en Edge | `BrowserSignin` | nada | sí |
| `reg-24b63152d0a9bb20` | Pedir a los sitios que no te rastreen | `ConfigureDoNotTrack` | nada | sí |
| `reg-5820a5a19430ab11` | Que Edge no pida ser el navegador ni usar Bing | `DefaultBrowserSettingsCampaignEnabled` | nada | sí |
| `reg-33a297871ee557d8` | Que Edge no mande datos de diagnóstico | `DiagnosticData` | nada | sí |
| `reg-305a16bce13d8f8f` | Buscar en el historial sin IA | `EdgeHistoryAISearchEnabled` | nada | sí |
| `reg-0b79a2da678dc1bb` | Edge sin asistente de compras | `EdgeShoppingAssistantEnabled` | nada | sí |
| `reg-2104225d2e3c8ebe` | Que Edge no baje un modelo de IA | `GenAILocalFoundationalModelSettings` | nada | sí |
| `reg-947ff1263935973d` | Edge sin pantalla de bienvenida | `HideFirstRunExperience` | nada | sí |
| `reg-46c475ffa1901003` | Edge sin barra lateral | `HubsSidebarEnabled` | nada | sí |
| `reg-227104343ee67024` | Que Edge no ofrezca importar datos de Chrome | `ImportOnEachLaunch` | nada | sí |
| `reg-8f9239c515563d5d` | Edge sin promoción de versiones de prueba | `MicrosoftEdgeInsiderPromotionEnabled` | nada | sí |
| `reg-90072c5be9d7f3f9` | Nueva pestaña sin Copilot | `NewTabPageBingChatEnabled` | nada | sí |
| `reg-ecd119d46d39fe23` | Nueva pestaña sin sitios puestos por Edge | `NewTabPageHideDefaultTopSites` | nada | sí |
| `reg-273323ed2573af2a` | Nueva pestaña sin accesos rápidos | `NewTabPageQuickLinksEnabled` | nada | sí |
| `reg-b50bc30a3c68fb3b` | Que Edge no personalice anuncios con la navegación | `PersonalizationReportingEnabled` | nada | sí |
| `reg-0901fda4acb7a927` | PDF sin publicidad de Acrobat | `ShowAcrobatSubscriptionButton` | nada | sí |
| `reg-0b594c57c1d8161f` | Edge sin Microsoft Rewards | `ShowMicrosoftRewards` | nada | sí |
| `reg-ec8d5a093fc58272` | Edge sin recomendaciones de funciones | `ShowRecommendationsEnabled` | nada | sí |
| `reg-f0194648259788a8` | Edge sin consejos de servicios de Microsoft | `SpotlightExperiencesAndRecommendationsEnabled` | nada | sí |
| `reg-8a8258133cc00ccc` | Que Edge no arranque con Windows | `StartupBoostEnabled` | nada | sí |
| `reg-cb4b0ccc6316644c` | Edge sin envío de comentarios | `UserFeedbackAllowed` | nada | sí |
| `reg-70a6407bea176fe5` | Visor de eventos sin enlaces a internet | `MicrosoftEventVwrDisableLinks` | nada | sí |
| `reg-706228b8b7951b72` | Desactivar Encontrar mi dispositivo | `AllowFindMyDevice` | nada | sí |
| `reg-0474e8f244459d9a` | Sin red en suspensión, enchufado | `ACSettingIndex` | reiniciar | sí |
| `reg-63c6189d452b3fad` | Sin red en suspensión, con batería | `DCSettingIndex` | reiniciar | sí |
| `reg-45619c2b5f59eb14` | No instalar aplicaciones desde otro dispositivo | `DisablePushToInstall` | nada | sí |
| `reg-589b0cfacb19dae7` | No preguntar nombres a toda la red (LLMNR) | `EnableMulticast` | reiniciar | sí |
| `reg-523c0a3ad1e610e9` | No imprimir por HTTP | `DisableHTTPPrinting` | reiniciar | sí |
| `reg-32eabbbf3dc8ae37` | No bajar controladores por HTTP | `DisableWebPnPDownload` | reiniciar | sí |
| `reg-4a0abfa70bfde74e` | No buscar datos de discos | `PreventCDDVDMetadataRetrieval` | cerrar_sesion | sí |
| `reg-69061f47004e5e69` | No buscar datos de canciones | `PreventMusicFileMetadataRetrieval` | cerrar_sesion | sí |
| `reg-adbbb4c8ce7cddd6` | No archivar las aplicaciones que usás poco | `AllowAutomaticAppArchiving` | nada | sí |
| `reg-6e0ee6b004443ada` | Que nadie proyecte su pantalla en este equipo | `AllowProjectionToPC` | cerrar_sesion | sí |
| `reg-c937a87e20371267` | Sin avisos que llegan por internet | `NoCloudApplicationNotification` | reiniciar | sí |
| `reg-8b45bb38bdf766e2` | No compartir actualizaciones con otros equipos | `DODownloadMode` | nada | sí |
| `reg-98f1a3a426c0078d` | No bajar los programas que pide un dispositivo | `PreventDeviceMetadataFromNetwork` | nada | sí |
| `reg-15396be2d7bd3776` | Sin el panel de notificaciones | `DisableNotificationCenter` | reiniciar_explorer | sí |
| `reg-53bd81a8168a4b56` | Alt + Tab solo con ventanas | `MultiTaskingAltTabFilter` | reiniciar_explorer | sí |
| `reg-e4781776ab7bb3a3` | Apagar la ubicación en todo el equipo | `DisableLocation` | reiniciar | sí |
| `reg-71c07f58e47e83c0` | Apagar los sensores del equipo | `DisableSensors` | reiniciar | sí |
| `reg-b99ac71dc24b039b` | Página de mapas sin internet | `AllowUntriggeredNetworkTrafficOnSettingsPage` | nada | sí |
| `reg-879f2e46ddfca65b` | No actualizar los mapas | `AutoDownloadAndUpdateMapData` | nada | sí |
| `reg-8dd70fe37086784f` | Sin revisiones periódicas | `DisablePassivePolling` | reiniciar | sí |
| `reg-71ecb06b98de45bd` | Sin pruebas activas | `NoActiveProbe` | reiniciar | sí |
| `reg-f75d668ed8272d91` | Ir directo a la contraseña | `NoLockScreen` | cerrar_sesion | sí |
| `reg-33a0217480f81b13` | Sin cámara en la pantalla de bloqueo | `NoLockScreenCamera` | cerrar_sesion | sí |
| `reg-dd58eba3ce10f029` | Anotar lo que ejecuta PowerShell | `EnableScriptBlockLogging` | nada | sí |
| `reg-f13a9af9d93b5a7a` | Que Windows no borre archivos para hacer lugar | `AllowStorageSenseGlobal` | nada | sí |
| `reg-e231fd8e29e0a8dc` | Fondo nítido al escribir la contraseña | `DisableAcrylicBackgroundOnLogon` | cerrar_sesion | sí |
| `reg-d8b2ab34f205ee50` | Sin avisos en la pantalla de bloqueo | `DisableLockScreenAppNotifications` | nada | sí |
| `reg-60aeceefe1504eb9` | No seguir tareas entre equipos de la misma cuenta | `EnableCdp` | reiniciar | sí |
| `reg-05e3d6f8e19039f5` | No vincular un teléfono | `EnableMmx` | reiniciar | sí |
| `reg-ee74a035540129e1` | No anotar las directivas aplicadas | `RSoPLogging` | reiniciar | sí |
| `reg-2c95f2e29a0cbcb0` | Que el mantenimiento no despierte el equipo | `WakeUp` | reiniciar | sí |
| `reg-2e635cf451e6b2dd` | Apagar Conectar ahora de Windows | `EnableRegistrars` | reiniciar | sí |
| `reg-77ee773b0e747be4` | Sacar sus asistentes | `DisableWcnUi` | reiniciar | sí |
| `reg-800dae90bf05b8ee` | Bajar solas e instalar según un horario | `AUOptions` | reiniciar | sí |
| `reg-346142e211d78705` | Esperar a que una persona reinicie | `NoAutoRebootWithLoggedOnUsers` | reiniciar | sí |
| `reg-989d1a942ed984ef` | Mantener las actualizaciones automáticas | `NoAutoUpdate` | reiniciar | sí |
| `reg-6531ccf65cf0042e` | Quitar la IA del Bloc de notas | `DisableAIFeatures` | nada | sí |
| `reg-54594eff0a5b34ff` | No iniciar sesión con huella ni cara | `Enabled` | reiniciar | sí |
| `reg-d54fe82e4a83d868` | Apagar la huella y la cara en todo Windows | `Enabled` | reiniciar | sí |

## Pendiente de T-017: Desactivar Copilot

El grupo se arma en la 0.3, con la desinstalación de la aplicación. Hechos ya encontrados:
- `TurnOffWindowsCopilot` está obsoleta y no rige para la aplicación actual.
- `RemoveMicrosoftCopilotApp` no figura para Pro en la documentación de Microsoft.
- `ShowCopilotButton` era del panel anterior, que ya no existe.

## En conjunto

- Todos los átomos que no chocan entre sí, en un solo plan: un solo pedido al final (`reiniciar`) y una sola reversión.
- Desde un valor de búsqueda distinto de 0 y de 1, aplicar `c808cf36` y, en otra sesión, `751ca6fd`: al revertir solo la primera se pide confirmación.
- Compatibilidad: muchos átomos no tienen build mínimo con evidencia y ninguno tiene edición ni arquitectura. Donde un valor no tenga
  efecto, anotar edición y build: es el dato que falta para ocultarlo.
