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
| `reg-a0539871c23b629d` | Quitar la aceleración del mouse | cerrar_sesion | En Configuración, "Mejorar la precisión del puntero" queda apagada; el puntero no acelera | ¿Rige sin cerrar sesión? ¿Alcanza con este valor, o los umbrales en 6 y 10 lo cambian? |
| `reg-ca0fa49c76e6595c` | Ocultar Galería en el panel del Explorador | reiniciar_explorer | Galería no está en el panel del Explorador | Build mínimo 22000 inferido: ¿desde qué build existe Galería? `Software\Classes` es un enlace a `HKU\<SID>_Classes`: ¿se escribe y se limpia la clave a través de él? |
| `reg-95f9a7d5504107df` | Ocultar la página Inicio en el panel del Explorador | reiniciar_explorer | Inicio no está en el panel del Explorador | Build mínimo 22000 inferido: ¿desde qué build tiene efecto? Mismo enlace que Galería. Con `8ab34d60`, ¿qué abre el Explorador? |
| `reg-529f85c03bff6292` | Desactivar el botón de Xbox para la barra de juegos | cerrar_sesion | El botón central del control no abre la barra de juegos; Windows + G sí | Hace falta un control físico: si la VM no lo permite, comprobar solo el interruptor de Configuración. ¿Existe en Windows 10? |
| `reg-e4b2cf7ae5537601` | Desactivar el aprendizaje de lo que escribís a mano | cerrar_sesion | El interruptor de personalización de entrada manuscrita y escritura queda apagado | ¿Queda apagado con este solo, o hace falta también `798dbbdf` y `76016d80`? |
| `reg-798dbbdf251e8bb1` | Desactivar el aprendizaje de lo que escribís con teclado | cerrar_sesion | El mismo interruptor | Lo mismo, con `e4b2cf7a` y `76016d80` |
| `reg-76016d80952dcb7f` | Bloquear el uso de tus contactos al sugerir palabras | cerrar_sesion | El mismo interruptor | Sin respaldo de Microsoft: ¿tiene algún efecto visible por sí solo? |
| `reg-5af8eee3a21639b0` | Limitar a cero la cantidad de pedidos de opinión | cerrar_sesion | La frecuencia de comentarios queda en "Nunca" | Va junto con `PeriodInNanoSeconds`: probar los dos, con las tres variantes del período de la fila siguiente |
| `reg-2c6a1d0adb473681` | Limitar a cero el tiempo entre pedidos de opinión | cerrar_sesion | La frecuencia de comentarios queda en "Nunca" | Va junto con `5af8eee3`. Medir tres variantes, siempre con la cantidad en 0: período DWORD 0, QWORD 0 y borrado. ¿Con cuáles Configuración muestra "Nunca"? A favor de DWORD: lo documenta Microsoft y así lo escriben optimizer y thisiswin11. En contra: la misma página da 864000000000 para "Una vez al día", que no entra en un DWORD. winutil y win11debloat lo borran |
| `reg-f8ca846fba9f4910` | Desactivar el reconocimiento de voz por internet | cerrar_sesion | El reconocimiento de voz en línea queda apagado; el dictado que lo usa no funciona | ¿Deja de andar también el dictado de Windows + H? El texto de riesgo lo da a entender |
| `reg-7b16d9901565d668` | Desactivar el identificador de publicidad | cerrar_sesion | El interruptor del identificador de publicidad queda apagado | Microsoft lo documenta en HKLM: confirmar que en el usuario mueve el interruptor |
| `reg-b507fed3b670e7dc` | Mostrar los archivos ocultos | reiniciar_explorer | Se ven los archivos ocultos y no los protegidos del sistema | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-bc7f093c39f64942` | Mostrar las extensiones de los archivos | reiniciar_explorer | Se ven las extensiones de todos los archivos | ¿Hace falta reiniciar el Explorador, o cambia solo? Microsoft describe el valor al revés: confirmar que 0 las muestra |
| `reg-8ab34d60af0d8aba` | Abrir el Explorador en Este equipo | reiniciar_explorer | Una ventana nueva del Explorador abre Este equipo | Sin respaldo de Microsoft. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-690b345894a58fc8` | Ocultar el botón Vista de tareas | reiniciar_explorer | El botón Vista de tareas no está; Windows + Tab funciona | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-4ea60cdaabb79f34` | Quitar las sugerencias del menú Inicio | reiniciar_explorer | El interruptor de recomendaciones de Inicio queda apagado | Build mínimo 22000 inferido: ¿desde qué build tiene efecto? ¿Alcanza con reiniciar el Explorador? |
| `reg-cee817213f454dbe` | Desactivar el registro de las aplicaciones que abrís | cerrar_sesion | Inicio no muestra las más usadas; el interruptor de seguimiento queda apagado | ¿Hace falta cerrar sesión? ¿Se comporta igual en Windows 10 y 11? |
| `reg-a5d43ce1f457b160` | Alinear a la izquierda los iconos de la barra de tareas | reiniciar_explorer | Los iconos están a la izquierda | Build mínimo 22000 inferido: confirmarlo en 22000. Microsoft documenta otro nombre: confirmar que este también rige. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-9f0649ad21b19c42` | Agregar Finalizar tarea al menú de la barra de tareas | reiniciar_explorer | El menú del icono de una aplicación abierta tiene Finalizar tarea | Build 22621.2506 documentado: ¿no hace nada en 22621.2361? ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-0d47678ed833c3e3` | Desactivar los consejos y ofertas personalizados | cerrar_sesion | El interruptor de experiencias personalizadas queda apagado | ¿Rige sin cerrar sesión? |
| `reg-aa58ea9d7b739878` | Desactivar los avisos de las aplicaciones | cerrar_sesion | El interruptor general de notificaciones queda apagado y no aparecen avisos | Sin respaldo de Microsoft. ¿Se silencian también los de seguridad? El texto de riesgo lo da a entender |
| `reg-c808cf3656af00d9` | Ocultar la búsqueda de la barra de tareas | reiniciar_explorer | No hay cuadro ni icono de búsqueda | ¿Hace falta reiniciar el Explorador, o cambia solo? ¿Es igual en Windows 10? |
| `reg-751ca6fd29635d9f` | Mostrar la búsqueda de la barra solo como icono | reiniciar_explorer | La búsqueda es solo un icono | ¿Hace falta reiniciar el Explorador, o cambia solo? ¿Es igual en Windows 10? |
| `reg-5b2f19fafab8081a` | Activar el modo oscuro en las aplicaciones | reiniciar_explorer | Configuración y el Explorador se ven oscuros | Microsoft no dice qué número es oscuro: confirmar que es 0. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-1d9068da230966b9` | Quitar las transparencias | reiniciar_explorer | Barra de tareas e Inicio con fondo sólido | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-85dc7e1b8cc9d506` | Activar el modo oscuro en Windows | reiniciar_explorer | La barra de tareas e Inicio se ven oscuros | Lo mismo: confirmar que 0 es oscuro. ¿Hace falta reiniciar el Explorador, o cambia solo? |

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
| `reg-dcab27f06403901f` | Quitar el aviso de la barra de juegos al abrir un juego | `ShowStartupPanel` | cerrar_sesion | no |
| `reg-11d5a6e00f3cf787` | Bloquear las aplicaciones promocionadas del fabricante | `OemPreInstalledAppsEnabled` | cerrar_sesion | no |
| `reg-9c50ccb3285dd65a` | Bloquear las aplicaciones promocionadas de Microsoft | `PreInstalledAppsEnabled` | cerrar_sesion | no |
| `reg-8ce2083801fd4c95` | Quitar los textos sobre la imagen de bloqueo | `RotatingLockScreenOverlayEnabled` | cerrar_sesion | no |
| `reg-eecbff5df42cdfc3` | Bloquear la instalación de aplicaciones sugeridas | `SilentInstalledAppsEnabled` | cerrar_sesion | no |
| `reg-bfe89973b77fa1b7` | Quitar las ayudas emergentes sobre funciones | `SoftLandingEnabled` | cerrar_sesion | no |
| `reg-da157436aecf5673` | Quitar la pantalla de novedades después de actualizar | `SubscribedContent-310093Enabled` | cerrar_sesion | no |
| `reg-3f5d8187529dee1f` | Quitar los consejos de la pantalla de bloqueo | `SubscribedContent-338387Enabled` | cerrar_sesion | no |
| `reg-f5ef0a260740a48e` | Quitar los consejos de Windows | `SubscribedContent-338389Enabled` | cerrar_sesion | no |
| `reg-ce5e79c54b9604ea` | Quitar las sugerencias de Configuración (1 de 3) | `SubscribedContent-338393Enabled` | cerrar_sesion | no |
| `reg-735cf65a32843f26` | Quitar las sugerencias de Configuración (2 de 3) | `SubscribedContent-353694Enabled` | cerrar_sesion | no |
| `reg-f504bb91336c2ecd` | Quitar las sugerencias de Configuración (3 de 3) | `SubscribedContent-353696Enabled` | cerrar_sesion | no |
| `reg-e40104c3f6e76cc4` | Quitar los avisos de OneDrive en el Explorador | `ShowSyncProviderNotifications` | reiniciar_explorer | no |
| `reg-6f4a47dabef15bca` | Quitar los avisos sobre tu cuenta en el menú Inicio | `Start_AccountNotifications` | reiniciar_explorer | no |
| `reg-1b66e1483f00f997` | Desactivar las capturas de la barra de juegos | `AppCaptureEnabled` | cerrar_sesion | no |
| `reg-83a30c679523f67f` | Quitar las notificaciones sugeridas | `Enabled` | cerrar_sesion | no |
| `reg-43c430b78de88531` | Desactivar Cocreator en Paint | `DisableCocreator` | cerrar_sesion | sí |
| `reg-47672954b2b6f174` | Desactivar el borrado generativo de Paint | `DisableGenerativeErase` | cerrar_sesion | no |
| `reg-8139a038ce59d497` | Desactivar el relleno generativo de Paint | `DisableGenerativeFill` | cerrar_sesion | sí |
| `reg-9aea14dce1eff7ba` | Desactivar el Creador de imágenes de Paint | `DisableImageCreator` | cerrar_sesion | sí |
| `reg-dbcc0fea57730d3e` | Desactivar el recorte automático del fondo en Paint | `DisableRemoveBackground` | cerrar_sesion | no |
| `reg-00a288ec22c7786e` | Quitar los resultados de internet al buscar | `BingSearchEnabled` | reiniciar_explorer | no |
| `reg-79ec36af2a606158` | Quitar los pedidos de terminar de configurar el equipo | `ScoobeSystemSettingEnabled` | cerrar_sesion | no |
| `reg-937e653bc751f875` | Desactivar todos los widgets | `AllowNewsAndInterests` | reiniciar_explorer | sí |
| `reg-a3720f5c1e8fb55c` | Desactivar el tablero de widgets | `DisableWidgetsBoard` | reiniciar_explorer | sí |
| `reg-c395a65a0f11beaf` | Quitar los widgets de la pantalla de bloqueo | `DisableWidgetsOnLockScreen` | cerrar_sesion | sí |
| `reg-4e50e2efe3f6a987` | Quitar las recomendaciones de otras empresas | `DisableThirdPartySuggestions` | cerrar_sesion | sí |
| `reg-cc6a2e746b49a3e4` | Quitar las sugerencias al buscar en el Explorador | `DisableSearchBoxSuggestions` | reiniciar_explorer | sí |
| `reg-461d671c04c48585` | Quitar los sitios web recomendados del menú Inicio | `HideRecommendedPersonalizedSites` | reiniciar_explorer | sí |
| `reg-a67cf2b0d587b621` | Bloquear la grabación de juegos en todo el equipo | `AllowGameDVR` | cerrar_sesion | sí |
| `reg-5fa0b7dc5a5cbc29` | Desactivar la búsqueda en tus cuentas de la nube | `AllowCloudSearch` | cerrar_sesion | sí |
| `reg-095c19f5c479fb2c` | Bloquear el uso de tu ubicación en la búsqueda | `AllowSearchToUseLocation` | cerrar_sesion | sí |
| `reg-5aafa655c83e8d9a` | Quitar las imágenes y efemérides del buscador | `EnableDynamicContentInWSB` | reiniciar_explorer | sí |
| `reg-5e5e3f4215f696db` | Pausar la indización de archivos con batería | `PreventIndexOnBattery` | reiniciar | sí |
| `reg-43820ae7fe04bca8` | Bloquear las búsquedas de otros equipos en este | `PreventRemoteQueries` | reiniciar | sí |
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
| `reg-0c9fad9f33cb0fdf` | Desactivar las estadísticas de escritura | `InsightsEnabled` | cerrar_sesion | no |
| `reg-b9d32afd44a2d3cb` | Desactivar la autocorrección | `EnableAutocorrection` | cerrar_sesion | no |
| `reg-93de9b722cde5c2c` | Desactivar el punto automático con dos espacios | `EnableDoubleTapSpace` | cerrar_sesion | no |
| `reg-4cbc8a96d58bb53a` | Desactivar el espacio automático tras una sugerencia | `EnablePredictionSpaceInsertion` | cerrar_sesion | no |
| `reg-2070d93bc4f731e0` | Quitar el subrayado de errores de ortografía | `EnableSpellchecking` | cerrar_sesion | no |
| `reg-4c5e1c835e344623` | Desactivar las sugerencias del teclado táctil | `EnableTextPrediction` | cerrar_sesion | no |
| `reg-449a738275c3a6a9` | Bloquear las aplicaciones de la tienda en segundo plano | `GlobalUserDisabled` | cerrar_sesion | no |
| `reg-ce574e8d359af375` | Desactivar Uso compartido en proximidad | `NearShareChannelUserAuthzPolicy` | cerrar_sesion | no |
| `reg-eac9e4d1a58a1e8b` | Bloquear el acceso de las aplicaciones a tu movimiento | `Value` | cerrar_sesion | no |
| `reg-52dd2d2b6edfb3cc` | Bloquear el acceso de una aplicación a datos de las otras | `Value` | cerrar_sesion | no |
| `reg-716ad1833b149e67` | Bloquear el acceso de las aplicaciones a tu calendario | `Value` | cerrar_sesion | no |
| `reg-973780b34610d3e5` | Bloquear el acceso de las aplicaciones a todo el disco | `Value` | cerrar_sesion | no |
| `reg-fdffca957f2a8d55` | Bloquear el acceso de las aplicaciones a tus mensajes | `Value` | cerrar_sesion | no |
| `reg-e6879862b9b10ba2` | Bloquear el acceso de las aplicaciones a Documentos | `Value` | cerrar_sesion | no |
| `reg-e64672df1f89951b` | Bloquear el acceso de las aplicaciones a tu ubicación | `Value` | cerrar_sesion | no |
| `reg-04d87916a3839d15` | Bloquear el acceso de las aplicaciones a Imágenes | `Value` | cerrar_sesion | no |
| `reg-a3d5f68efd6fd78d` | Bloquear el control de Bluetooth y wifi por aplicaciones | `Value` | cerrar_sesion | no |
| `reg-b1777aade38b8879` | Bloquear el acceso de las aplicaciones a tus datos de cuenta | `Value` | cerrar_sesion | no |
| `reg-c1e10343db3edf0a` | Bloquear el acceso de las aplicaciones a tus tareas | `Value` | cerrar_sesion | no |
| `reg-544486e6de5a0d85` | Bloquear el acceso de las aplicaciones a Videos | `Value` | cerrar_sesion | no |
| `reg-7041c8d262aa55e4` | Quitar la propuesta de seguir tareas del teléfono | `IsResumeAllowed` | cerrar_sesion | no |
| `reg-d79a9ec25f5b95e0` | Mostrar el menú completo con más de 15 archivos elegidos | `MultipleInvokePromptMinimum` | reiniciar_explorer | no |
| `reg-3aeaadff7652b61b` | Ocultar las letras de las unidades | `ShowDriveLettersFirst` | reiniciar_explorer | no |
| `reg-d04cc00bbd37138e` | Ocultar las carpetas frecuentes del Explorador | `ShowFrequent` | reiniciar_explorer | no |
| `reg-df6d25f7707a5d81` | Ocultar los archivos recientes del Explorador | `ShowRecent` | reiniciar_explorer | no |
| `reg-72cf5822f9e81bc5` | Ocultar las casillas para seleccionar archivos | `AutoCheckSelect` | reiniciar_explorer | no |
| `reg-4e22db23d672525b` | Desactivar el gesto de agitar para minimizar ventanas | `DisallowShaking` | reiniciar_explorer | no |
| `reg-31ee0c156b4a17bd` | Abrir con un clic la última ventana usada | `LastActiveClick` | reiniciar_explorer | no |
| `reg-047eca31bd25371e` | Quitar las animaciones de la barra de tareas | `TaskbarAnimations` | reiniciar_explorer | no |
| `reg-0ed3494383ff16cc` | Mostrar el detalle al copiar archivos | `EnthusiastMode` | nada | no |
| `reg-b52d89ff38531649` | Quitar la espera de los programas que abren al encender | `StartupDelayInMSec` | cerrar_sesion | no |
| `reg-f767dd11d3d508d8` | Quitar el aviso de poco espacio en disco | `NoLowDiskSpaceChecks` | cerrar_sesion | no |
| `reg-9fef2e12c7664d2c` | Ocultar la página Inicio de Configuración | `SettingsPageVisibility` | nada | no |
| `reg-e298d65e97719b96` | Desactivar la sincronización del idioma | `Enabled` | cerrar_sesion | no |
| `reg-8d1b1aff3d57b2cd` | Mostrar todas las aplicaciones en una lista alfabética | `AllAppsViewMode` | reiniciar_explorer | no |
| `reg-49730132f473db26` | Ocultar el panel del teléfono en el menú Inicio | `IsEnabled` | reiniciar_explorer | no |
| `reg-c16131829ef0a630` | Bloquear el envío de muestras de escritura a mano | `PreventHandwritingDataSharing` | cerrar_sesion | no |
| `reg-6930395eeb3aebd6` | Mostrar más aplicaciones ancladas en el menú Inicio | `Start_Layout` | reiniciar_explorer | sí |
| `reg-c11ff9275fe8da69` | Ocultar los archivos abiertos hace poco | `Start_TrackDocs` | reiniciar_explorer | sí |
| `reg-acbac06574e0ebd5` | Quitar la ayuda por internet de Configuración | `AllowOnlineTips` | cerrar_sesion | sí |
| `reg-3d40cc8d4f8f554e` | Desactivar la búsqueda en la ubicación original | `LinkResolveIgnoreLinkInfo` | cerrar_sesion | sí |
| `reg-4ef52e42633d73d7` | Bloquear los archivos autorun | `NoAutorun` | cerrar_sesion | sí |
| `reg-dab2bdfd0d81ebcb` | Desactivar la reproducción automática en las unidades | `NoDriveTypeAutoRun` | cerrar_sesion | sí |
| `reg-15c86ef6b6b9466d` | Desactivar la búsqueda en todo el disco | `NoResolveSearch` | cerrar_sesion | sí |
| `reg-5178d161085e2c96` | Desactivar el rastreo de NTFS | `NoResolveTrack` | cerrar_sesion | sí |
| `reg-f29ce0c274adde1c` | Ocultar la lista de aplicaciones del menú Inicio | `NoStartMenuMorePrograms` | reiniciar_explorer | sí |
| `reg-40d32ade44cddb43` | Bloquear la descarga de listas de proveedores web | `NoWebServices` | cerrar_sesion | sí |
| `reg-1abd4f98db40e5a5` | Bloquear el envío de muestras de lo que escribís | `AllowLinguisticDataCollection` | cerrar_sesion | sí |
| `reg-88bf6bb65a71203b` | Desactivar el programa de mejora de la experiencia | `CEIPEnable` | reiniciar | sí |
| `reg-2a69c174a747bd9f` | Bloquear la descarga de modelos de voz nuevos | `AllowSpeechModelUpdate` | cerrar_sesion | sí |
| `reg-3b90dca58b3c5d6f` | Buscar definiciones de virus al arrancar | `UpdateOnStartUp` | reiniciar | sí |
| `reg-8554cc3cfc1ad42d` | Bloquear los sitios peligrosos en todos los programas | `EnableNetworkProtection` | reiniciar | sí |
| `reg-4e9bc879df247085` | Desactivar la telemetría de aplicaciones | `AITEnable` | reiniciar | sí |
| `reg-88d0f4b0c42f4201` | Desactivar el inventario de programas | `DisableInventory` | reiniciar | sí |
| `reg-3614294336d84c35` | Desactivar el asistente de compatibilidad | `DisablePCA` | reiniciar | sí |
| `reg-d9d86953c0756116` | Ocultar la pestaña Compatibilidad | `DisablePropPage` | reiniciar_explorer | sí |
| `reg-646322d25cd58191` | Desactivar la Grabación de acciones | `DisableUAR` | cerrar_sesion | sí |
| `reg-c29c823c620a8f61` | Bloquear la activación de aplicaciones con la voz | `LetAppsActivateWithVoice` | cerrar_sesion | sí |
| `reg-fe95fd582fc9a96d` | Bloquear el contacto de aplicaciones con equipos cercanos | `LetAppsSyncWithDevices` | cerrar_sesion | sí |
| `reg-11fc4b3aa3c96369` | Limitar el diagnóstico a los datos obligatorios | `AllowTelemetry` | reiniciar | sí |
| `reg-942bcd37488e7347` | Bloquear el diagnóstico por un proxy con contraseña | `DisableEnterpriseAuthProxy` | reiniciar | sí |
| `reg-1dfe16aae3c86a30` | Quitar los avisos de cambios en el diagnóstico | `DisableTelemetryOptInChangeNotification` | cerrar_sesion | sí |
| `reg-d7c2a9ea8313378a` | Desactivar los registros de diagnóstico adicionales | `LimitDiagnosticLogCollection` | reiniciar | sí |
| `reg-8c16698dd82c23ec` | Limitar los volcados de memoria | `LimitDumpCollection` | reiniciar | sí |
| `reg-c37bf0b45e93b2e4` | Ocultar los archivos recientes de la nube en el Explorador | `DisableGraphRecentItems` | reiniciar_explorer | sí |
| `reg-726eef72872d247f` | Ocultar la lista de aplicaciones nuevas del menú Inicio | `HideRecentlyAddedApps` | reiniciar_explorer | sí |
| `reg-5e4480678e8ed232` | Ocultar la sección Recomendado del menú Inicio | `HideRecommendedSection` | reiniciar_explorer | sí |
| `reg-b6a321f65816bdcf` | Desactivar la reproducción automática en cámaras y teléfonos | `NoAutoplayfornonVolume` | cerrar_sesion | sí |
| `reg-736d9c532d7d7767` | Quitar los globos que presentan funciones | `NoBalloonFeatureAdvertisements` | cerrar_sesion | sí |
| `reg-efeaa5b8579c1ffc` | Quitar la sugerencia de la tienda al abrir un archivo | `NoUseStoreOpenWith` | cerrar_sesion | sí |
| `reg-f75af47300341c6a` | Ocultar la lista de más usadas del menú Inicio | `ShowOrHideMostUsedApps` | reiniciar_explorer | sí |
| `reg-160e4d3c227de64e` | Desactivar la copia de mensajes de texto en la nube | `AllowMessageSync` | cerrar_sesion | sí |
| `reg-b558d7b70d446dec` | Desactivar OneDrive en este equipo | `DisableFileSyncNGSC` | reiniciar | sí |
| `reg-8bca7ac3bcefc54b` | Desactivar la revisión automática de problemas | `EnabledExecution` | reiniciar | sí |
| `reg-a588b26b125c5196` | Desactivar la sincronización de la lista de aplicaciones | `DisableAppSyncSettingSync` | cerrar_sesion | sí |
| `reg-3104369157402d62` | Bloquear la reactivación: la lista de aplicaciones | `DisableAppSyncSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-f8e3827591345426` | Desactivar la sincronización de ajustes de aplicaciones | `DisableApplicationSettingSync` | cerrar_sesion | sí |
| `reg-5a7f510b7842527a` | Bloquear la reactivación: los ajustes de las aplicaciones | `DisableApplicationSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-e03de717fbf72b2f` | Desactivar la sincronización de contraseñas | `DisableCredentialsSettingSync` | cerrar_sesion | sí |
| `reg-28a7f7bbf4c3e20f` | Bloquear la reactivación: las contraseñas | `DisableCredentialsSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-f8244e1f170c4c1a` | Desactivar la sincronización del tema del escritorio | `DisableDesktopThemeSettingSync` | cerrar_sesion | sí |
| `reg-36b122979379f2b4` | Bloquear la reactivación: el tema del escritorio | `DisableDesktopThemeSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-004b804448a0b005` | Desactivar la sincronización de la personalización | `DisablePersonalizationSettingSync` | cerrar_sesion | sí |
| `reg-e8bc44bba08580a3` | Bloquear la reactivación: la personalización | `DisablePersonalizationSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-a9c4ccdfec56a8d0` | Desactivar la sincronización de ajustes de Windows | `DisableSettingSync` | cerrar_sesion | sí |
| `reg-179f13fbb249e62b` | Bloquear la reactivación: los ajustes de Windows | `DisableSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-467889c7c048b641` | Desactivar la sincronización del menú Inicio | `DisableStartLayoutSettingSync` | cerrar_sesion | sí |
| `reg-d0851cfd2cf5ed3c` | Bloquear la reactivación: el menú Inicio | `DisableStartLayoutSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-75bd7dae1f4b2ef1` | Pausar la sincronización en conexiones de uso medido | `DisableSyncOnPaidNetwork` | cerrar_sesion | sí |
| `reg-d64290e81bb32a51` | Desactivar la sincronización del navegador | `DisableWebBrowserSettingSync` | cerrar_sesion | sí |
| `reg-fac48c8a410b200c` | Bloquear la reactivación: el navegador | `DisableWebBrowserSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-dbc63bb141765ae0` | Desactivar la sincronización de los demás ajustes | `DisableWindowsSettingSync` | cerrar_sesion | sí |
| `reg-0b3ad5a862f68b8d` | Bloquear la reactivación: los demás ajustes | `DisableWindowsSettingSyncUserOverride` | cerrar_sesion | sí |
| `reg-475f1874f8e875e4` | Desactivar el historial del portapapeles | `AllowClipboardHistory` | nada | sí |
| `reg-e3b3b234e3f83d5b` | Desactivar el portapapeles compartido entre equipos | `AllowCrossDeviceClipboard` | nada | sí |
| `reg-ceb8fa2e35e44d50` | Desactivar el registro de actividades | `EnableActivityFeed` | cerrar_sesion | sí |
| `reg-776b6154624c9da1` | Bloquear el guardado de actividades | `PublishUserActivities` | cerrar_sesion | sí |
| `reg-2d1db6f8357b0c4a` | Bloquear la subida de actividades a la nube | `UploadUserActivities` | cerrar_sesion | sí |
| `reg-f74956629eda4d99` | Desactivar los informes de errores | `Disabled` | reiniciar | sí |
| `reg-ae687143c0090ae4` | Limitar los informes de errores a los datos básicos | `DontSendAdditionalData` | cerrar_sesion | sí |
| `reg-e94692350529ed48` | Desactivar Recall | `DisableAIDataAnalysis` | cerrar_sesion | sí |

## Tandas 3 y 4 de T-011

Vale lo mismo que en la tanda 2: los de la tabla con "no" son los primeros candidatos a salir si no hacen nada. Dudas propias:
- Edge: ¿las 22 directivas rigen en Pro sin dominio? Mirarlas en `edge://policy`: una que se ignora aparece con error.
- `PreventDeviceMetadataFromNetwork`: Microsoft va a sacar esa función. ¿Sigue haciendo algo?
- `NoActiveProbe`: ¿qué muestra el icono de red? ¿Qué aplicaciones creen que no hay internet?
- `EnableRegistrars` y `DisableWcnUi`: ¿todavía hay un asistente de WPS en Windows 11?
- `DisableHTTPPrinting`: ¿alguna impresora doméstica deja de andar?
- `AllowUntriggeredNetworkTrafficOnSettingsPage` y `AutoDownloadAndUpdateMapData`: ¿queda la página de mapas?
- `EnableCdp`: ¿se pisa con Uso en proximidad y con el portapapeles compartido? Revertir los tres en distinto orden.
- `DisableWpbtExecution`, `HwSchMode` y `SystemResponsiveness`: la VM puede no alcanzar; hace falta un equipo real.

| Átomo | Qué hace | Valor | Pide hoy | Cambio exacto en Microsoft |
|---|---|---|---|---|
| `reg-a60ad3dffc2c0a3e` | Cerrar los programas trabados al apagar | `AutoEndTasks` | cerrar_sesion | no |
| `reg-f33accca3911aa2e` | Mostrar solo el borde al mover una ventana | `DragFullWindows` | cerrar_sesion | no |
| `reg-d12ac86287033172` | Quitar la compresión del fondo de pantalla | `JPEGImportQuality` | cerrar_sesion | no |
| `reg-deb96f1bedb3ff65` | Desactivar el acople automático de ventanas | `WindowArrangementActive` | cerrar_sesion | no |
| `reg-8b8a9fa58443a1f2` | Quitar la animación al minimizar ventanas | `MinAnimate` | cerrar_sesion | no |
| `reg-270ec26e0244887c` | Usar Impr Pant para copiar en vez de abrir Recortes | `PrintScreenKeyForSnippingEnabled` | cerrar_sesion | no |
| `reg-163068032a6b75df` | Ocultar el cartel de requisitos de Windows 11 (1 de 2) | `SV1` | cerrar_sesion | no |
| `reg-0d71b5ebf8e7fb9e` | Ocultar el cartel de requisitos de Windows 11 (2 de 2) | `SV2` | cerrar_sesion | no |
| `reg-f35bbf4d7a7bd9ac` | Ocultar la carita de la pantalla de error | `DisableEmoticon` | reiniciar | no |
| `reg-30b60167a836dd4f` | Mostrar los códigos en la pantalla de error | `DisplayParameters` | reiniciar | no |
| `reg-ed6504dd3cbeb621` | Activar la programación de GPU por hardware | `HwSchMode` | reiniciar | no |
| `reg-89a9f642c868bf73` | Bloquear el acceso anónimo a la lista de cuentas y carpetas | `RestrictAnonymous` | reiniciar | no |
| `reg-fd26b227c143059e` | Bloquear el control del equipo por Asistencia remota | `fAllowFullControl` | cerrar_sesion | no |
| `reg-c620b4be7e6fcb3f` | Bloquear las invitaciones de Asistencia remota | `fAllowToGetHelp` | cerrar_sesion | no |
| `reg-f32a7efa5baae36c` | Bloquear los programas que instala la placa madre | `DisableWpbtExecution` | reiniciar | no |
| `reg-c1fc36b0f31d859c` | Desactivar el inicio rápido | `HiberbootEnabled` | nada | no |
| `reg-45d2d1b322dc6023` | Usar la hora universal en el reloj del equipo | `RealTimeIsUniversal` | reiniciar | no |
| `reg-98c3fb485416f369` | Desactivar la Iluminación dinámica | `AmbientLightingEnabled` | nada | no |
| `reg-170d3a95c64831c2` | Desactivar el envío de datos de uso del reproductor | `UsageTracking` | cerrar_sesion | no |
| `reg-61e74fb6f133cbe5` | Mantener el volumen durante las llamadas | `UserDuckingPreference` | cerrar_sesion | no |
| `reg-fd01e48487036fac` | Quitar el permiso para personalizar la escritura | `AcceptedPrivacyPolicy` | cerrar_sesion | no |
| `reg-223c6aeb937976d9` | Ocultar la página del programa Insider en Configuración | `HideInsiderPage` | nada | no |
| `reg-272167f03d219251` | Bloquear los programas extra de los controladores | `DisableCoInstallers` | reiniciar | no |
| `reg-406d4c6fe989d4d2` | Quitar los diseños al pasar por Maximizar | `EnableSnapAssistFlyout` | reiniciar_explorer | no |
| `reg-0a631a8654939673` | Quitar los diseños al arrastrar una ventana hacia arriba | `EnableSnapBar` | reiniciar_explorer | no |
| `reg-012f584b5cfc6833` | Quitar las sugerencias al acomodar una ventana | `SnapAssist` | reiniciar_explorer | no |
| `reg-364266f0b307760d` | Ocultar el icono de la foto del día en el escritorio | `{2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | reiniciar_explorer | no |
| `reg-d1af1175edb0b5d4` | Quitar los avisos sobre tu cuenta en Configuración | `EnableAccountNotifications` | nada | no |
| `reg-9cc6ed3f27fd668d` | Desactivar la vista previa del escritorio | `EnableAeroPeek` | reiniciar_explorer | no |
| `reg-13b07a88656a8224` | Ocultar tu lista de idiomas a los sitios web | `HttpAcceptLanguageOptOut` | cerrar_sesion | sí |
| `reg-0d0f1c76095f5230` | Guardar solo un archivo chico cuando Windows se cae | `CrashDumpEnabled` | reiniciar | sí |
| `reg-5f6e8b5cb101a615` | Permitir rutas de más de 260 caracteres | `LongPathsEnabled` | reiniciar | sí |
| `reg-854b6c62227ca30e` | Quitar el freno a los programas en segundo plano | `PowerThrottlingOff` | reiniciar | sí |
| `reg-323b168dda51c426` | Bloquear la conexión automática a redes wifi sugeridas | `AutoConnectAllowedOEM` | reiniciar | sí |
| `reg-704b67228cf60aea` | Dar más procesador a audio, video y juegos | `SystemResponsiveness` | reiniciar | sí |
| `reg-68f5525ac2254e67` | Mantener fija la impresora predeterminada | `LegacyDefaultPrinterMode` | cerrar_sesion | sí |
| `reg-7df780f6f82eb90f` | Desactivar la entrega anticipada de novedades | `IsContinuousInnovationOptedIn` | nada | sí |
| `reg-c63ec1d079dca606` | Desactivar el inicio de sesión automático al reiniciar | `DisableAutomaticRestartSignOn` | nada | sí |
| `reg-9569e323b5f23296` | Quitar la animación de bienvenida en cuentas nuevas | `EnableFirstLogonAnimation` | nada | sí |
| `reg-c2df8cd9ba913132` | Mostrar cada paso al arrancar y al apagar | `verbosestatus` | nada | sí |
| `reg-c08a694b77a1d320` | Quitar las sugerencias de las páginas de error de Edge | `AlternateErrorPagesEnabled` | nada | sí |
| `reg-bacd71256230b7ca` | Bloquear el uso de tu cuenta en Edge | `BrowserSignin` | nada | sí |
| `reg-24b63152d0a9bb20` | Pedir a los sitios web que eviten rastrearte | `ConfigureDoNotTrack` | nada | sí |
| `reg-5820a5a19430ab11` | Quitar los pedidos de Edge para ser predeterminado | `DefaultBrowserSettingsCampaignEnabled` | nada | sí |
| `reg-33a297871ee557d8` | Desactivar los datos de diagnóstico de Edge | `DiagnosticData` | nada | sí |
| `reg-305a16bce13d8f8f` | Desactivar la IA al buscar en el historial de Edge | `EdgeHistoryAISearchEnabled` | nada | sí |
| `reg-0b79a2da678dc1bb` | Desactivar el asistente de compras de Edge | `EdgeShoppingAssistantEnabled` | nada | sí |
| `reg-2104225d2e3c8ebe` | Bloquear la descarga de un modelo de IA en Edge | `GenAILocalFoundationalModelSettings` | nada | sí |
| `reg-947ff1263935973d` | Quitar la pantalla de bienvenida de Edge | `HideFirstRunExperience` | nada | sí |
| `reg-46c475ffa1901003` | Ocultar la barra lateral de Edge | `HubsSidebarEnabled` | nada | sí |
| `reg-227104343ee67024` | Quitar la oferta de Edge de importar datos de Chrome | `ImportOnEachLaunch` | nada | sí |
| `reg-8f9239c515563d5d` | Quitar la promoción de versiones de prueba de Edge | `MicrosoftEdgeInsiderPromotionEnabled` | nada | sí |
| `reg-90072c5be9d7f3f9` | Quitar Copilot de la nueva pestaña de Edge | `NewTabPageBingChatEnabled` | nada | sí |
| `reg-ecd119d46d39fe23` | Quitar los sitios puestos por Edge en la nueva pestaña | `NewTabPageHideDefaultTopSites` | nada | sí |
| `reg-273323ed2573af2a` | Ocultar los accesos rápidos en la nueva pestaña de Edge | `NewTabPageQuickLinksEnabled` | nada | sí |
| `reg-b50bc30a3c68fb3b` | Bloquear el uso de tu navegación de Edge para anuncios | `PersonalizationReportingEnabled` | nada | sí |
| `reg-0901fda4acb7a927` | Quitar la publicidad de Acrobat del lector PDF de Edge | `ShowAcrobatSubscriptionButton` | nada | sí |
| `reg-0b594c57c1d8161f` | Ocultar Microsoft Rewards en Edge | `ShowMicrosoftRewards` | nada | sí |
| `reg-ec8d5a093fc58272` | Quitar las recomendaciones de funciones de Edge | `ShowRecommendationsEnabled` | nada | sí |
| `reg-f0194648259788a8` | Quitar los consejos de servicios de Microsoft en Edge | `SpotlightExperiencesAndRecommendationsEnabled` | nada | sí |
| `reg-8a8258133cc00ccc` | Desactivar el arranque anticipado de Edge | `StartupBoostEnabled` | nada | sí |
| `reg-cb4b0ccc6316644c` | Desactivar el envío de comentarios en Edge | `UserFeedbackAllowed` | nada | sí |
| `reg-70a6407bea176fe5` | Quitar los enlaces a internet del Visor de eventos | `MicrosoftEventVwrDisableLinks` | nada | sí |
| `reg-706228b8b7951b72` | Desactivar Encontrar mi dispositivo | `AllowFindMyDevice` | nada | sí |
| `reg-0474e8f244459d9a` | Permitir el corte de la red en suspensión, enchufado | `ACSettingIndex` | reiniciar | sí |
| `reg-63c6189d452b3fad` | Permitir el corte de la red en suspensión, con batería | `DCSettingIndex` | reiniciar | sí |
| `reg-45619c2b5f59eb14` | Bloquear la instalación de aplicaciones a distancia | `DisablePushToInstall` | nada | sí |
| `reg-589b0cfacb19dae7` | Desactivar la búsqueda de equipos por LLMNR | `EnableMulticast` | reiniciar | sí |
| `reg-523c0a3ad1e610e9` | Bloquear la impresión por HTTP | `DisableHTTPPrinting` | reiniciar | sí |
| `reg-32eabbbf3dc8ae37` | Bloquear la descarga de controladores por HTTP | `DisableWebPnPDownload` | reiniciar | sí |
| `reg-4a0abfa70bfde74e` | Desactivar la búsqueda de datos de discos | `PreventCDDVDMetadataRetrieval` | cerrar_sesion | sí |
| `reg-69061f47004e5e69` | Desactivar la búsqueda de datos de canciones | `PreventMusicFileMetadataRetrieval` | cerrar_sesion | sí |
| `reg-adbbb4c8ce7cddd6` | Desactivar el archivado de aplicaciones poco usadas | `AllowAutomaticAppArchiving` | nada | sí |
| `reg-6e0ee6b004443ada` | Bloquear la proyección de otras pantallas en este equipo | `AllowProjectionToPC` | cerrar_sesion | sí |
| `reg-c937a87e20371267` | Bloquear los avisos que llegan por internet | `NoCloudApplicationNotification` | reiniciar | sí |
| `reg-8b45bb38bdf766e2` | Desactivar el intercambio de actualizaciones entre equipos | `DODownloadMode` | nada | sí |
| `reg-98f1a3a426c0078d` | Bloquear la descarga de aplicaciones de los fabricantes | `PreventDeviceMetadataFromNetwork` | nada | sí |
| `reg-15396be2d7bd3776` | Ocultar el panel de notificaciones | `DisableNotificationCenter` | reiniciar_explorer | sí |
| `reg-53bd81a8168a4b56` | Quitar las pestañas de Alt + Tab | `MultiTaskingAltTabFilter` | reiniciar_explorer | sí |
| `reg-e4781776ab7bb3a3` | Desactivar la ubicación en todo el equipo | `DisableLocation` | reiniciar | sí |
| `reg-71c07f58e47e83c0` | Desactivar los sensores del equipo | `DisableSensors` | reiniciar | sí |
| `reg-b99ac71dc24b039b` | Bloquear el uso automático de la red en la página de mapas | `AllowUntriggeredNetworkTrafficOnSettingsPage` | nada | sí |
| `reg-879f2e46ddfca65b` | Desactivar la actualización automática de mapas | `AutoDownloadAndUpdateMapData` | nada | sí |
| `reg-8dd70fe37086784f` | Desactivar las revisiones periódicas de conexión | `DisablePassivePolling` | reiniciar | sí |
| `reg-71ecb06b98de45bd` | Desactivar las pruebas activas de conexión | `NoActiveProbe` | reiniciar | sí |
| `reg-f75d668ed8272d91` | Quitar la pantalla de bloqueo | `NoLockScreen` | cerrar_sesion | sí |
| `reg-33a0217480f81b13` | Desactivar la cámara en la pantalla de bloqueo | `NoLockScreenCamera` | cerrar_sesion | sí |
| `reg-dd58eba3ce10f029` | Registrar lo que ejecuta PowerShell | `EnableScriptBlockLogging` | nada | sí |
| `reg-f13a9af9d93b5a7a` | Desactivar la limpieza automática de archivos | `AllowStorageSenseGlobal` | nada | sí |
| `reg-e231fd8e29e0a8dc` | Quitar el desenfoque del fondo al iniciar sesión | `DisableAcrylicBackgroundOnLogon` | cerrar_sesion | sí |
| `reg-d8b2ab34f205ee50` | Ocultar los avisos en la pantalla de bloqueo | `DisableLockScreenAppNotifications` | nada | sí |
| `reg-60aeceefe1504eb9` | Desactivar la continuidad de tareas entre equipos | `EnableCdp` | reiniciar | sí |
| `reg-05e3d6f8e19039f5` | Bloquear la vinculación con un teléfono | `EnableMmx` | reiniciar | sí |
| `reg-ee74a035540129e1` | Desactivar el registro de directivas aplicadas | `RSoPLogging` | reiniciar | sí |
| `reg-2c95f2e29a0cbcb0` | Bloquear el encendido por mantenimiento automático | `WakeUp` | reiniciar | sí |
| `reg-2e635cf451e6b2dd` | Desactivar Conectar ahora de Windows | `EnableRegistrars` | reiniciar | sí |
| `reg-77ee773b0e747be4` | Bloquear los asistentes de Conectar ahora | `DisableWcnUi` | reiniciar | sí |
| `reg-6531ccf65cf0042e` | Quitar la IA del Bloc de notas | `DisableAIFeatures` | nada | sí |
| `reg-54594eff0a5b34ff` | Bloquear el inicio de sesión con huella o cara | `Enabled` | reiniciar | sí |
| `reg-d54fe82e4a83d868` | Desactivar la huella y la cara en todo Windows | `Enabled` | reiniciar | sí |

## Desactivar Copilot (T-017, `ia.copilot`)

- V-11: `RemoveMicrosoftCopilotApp` en Pro, build 26100 o más nuevo. La ADMX local la da para Pro. Con Copilot y Microsoft 365
  Copilot instalados, Copilot no instalado a mano y sin abrirlo en 28 días: ¿la directiva quita Copilot en otra cuenta? Al borrar el
  valor, ¿vuelve sola? (La opción dice que no.) Si en Pro no hace nada, Pro sale de sus ediciones.
- Después de quitar Copilot, ¿la tecla Copilot abre la búsqueda? Si abre otra cosa, hace falta `SetCopilotHardwareKey`, que hoy no tiene fuentes.
- `TurnOffWindowsCopilot` está obsoleta y `ShowCopilotButton` era del panel anterior: no entran.

## Servicios y tareas programadas (T-016)

Las preguntas del contrato (V-1 a V-5) están en el ADR 0019. En cada uno: que el cambio dure después de **Reiniciar**, que al revertir quede
como antes y que una actualización de Windows no lo reponga. Con lo que salga se corrige `decisiones/servicios.json`.

| Átomo | Objetivo | Efecto que hay que ver | Dudas |
|---|---|---|---|
| `svc-b9ba1cb67d9fceb9` | `DiagTrack` deshabilitado | No corre después de reiniciar | ¿Configuración, la Tienda y Windows Update siguen andando? |
| `svc-57a3151d55535749` | `WSearch` deshabilitado | No corre; el menú Inicio encuentra aplicaciones | ¿Qué deja de encontrar? ¿El Explorador y Configuración siguen buscando? ¿Algo lo vuelve a habilitar? |
| `svc-fa86e70d890e5821` | `PcaSvc` deshabilitado | No corre | ¿Un instalador viejo sigue pudiendo abrirse? |
| `svc-c7983489600ebd1a` | `MapsBroker` deshabilitado | No corre | ¿Qué muestra la página de mapas de Configuración? |
| `svc-2953831ef56b0a27` | `WSAIFabricSvc` manual | No arranca solo al encender | ¿Lo arranca algo enseguida? Si es así, la opción no sirve y se saca |
| `svc-fb7f0573b00a60b7` | plantilla `OneSyncSvc` deshabilitada | Al volver a entrar, la copia no corre | V-3. ¿Falla la configuración de cuentas? |
| `tsk-31ab8f1c2998409c`, `tsk-bb368c0cffafe6ce`, `tsk-e45343d7f7b395c0` | las tres del análisis de programas | Quedan deshabilitadas | ¿Cuáles existen en 24H2 y 25H2? ¿Windows Update sigue ofreciendo la versión siguiente? |
| las otras 11 `tsk-*` | ver `INVENTARIO-SERVICIOS.md` | Quedan deshabilitadas | ¿Existen en 24H2 y 25H2? ¿Alguna vuelve sola? |

## Desactivar Windows Update (P-39)

Hace falta un Windows completo, no la Sandbox, que ya lo trae apagado. **Medido por B** en Pro 26300, con reinicio
(ensayo `20261222-114106-hyperv-actualizaciones-reinicio-c207`):
- «Bloquear la conexión» sola, con `" "`, frena la búsqueda (`0x80072ee6`). Con las ocho opciones, sigue frenada después de
  reiniciar.
- Al revertir todo y reiniciar, vuelve a buscar (6 pendientes) y queda todo como al principio. Sin reiniciar no vuelve.
- `wuauserv` no queda deshabilitado: en las 2 corridas Windows lo pasó a manual unos 5 minutos después de arrancar (evento
  7040, SYSTEM), la segunda sin empujar `WaaSMedicSvc`. Con las directivas de la conexión puestas, igual no busca. `UsoSvc` y la
  tarea `Scheduled Start` sí quedan deshabilitados. Las opciones de servicios lo dicen.
- Defender con `FallbackOrder` = `MMPC` y Windows Update apagado baja definiciones, motor y plataforma con `Update-MpSignature`
  (de 1.437.1.0 a 1.467.123.0; eventos 2000 y 2002; el comando termina con `0x80131500` porque Defender se reinicia al cambiar
  de plataforma). Ensayo de B en `pruebas/pester/vm/ensayos/RESULTADOS.md` (`claude/t-018-apertura`, 9d70cdf).
- Al revertir y reiniciar, los 15 objetivos quedan idénticos y busca al primer intento; el motor da 15 de 15 revertidos.
- `NoAutoUpdate` y `DisableWindowsUpdateAccess` solos no frenan una búsqueda pedida por un programa.

**Falta:**
- Más de 10 minutos después de reiniciar, ¿la búsqueda sigue frenada? (A los 5, con `wuauserv` en manual, seguía.)
- ¿Aplicadas por partes, cada una hace lo que dice?
- ¿Un administrador puede deshabilitar las tareas de `UpdateOrchestrator`? Si puede, entran.
- Defender: ¿baja definiciones solo, sin pedírselo? ¿Y sin `FallbackOrder`? ¿La Tienda abre e instala? ¿Se puede agregar un idioma?

## Aplicaciones y características (T-017)

Las preguntas del contrato (V-6 a V-10) están en el ADR 0021. **Medido por B2** en Hyper-V, Windows 11 Pro 26300.9457, sin red
(`20261222-114758-…-1526` y `20261222-120805-…-0d3a`):
- V-6: 22 de 22 aplicaciones vuelven sin red desde la copia aprovisionada. `InstallLocation` es el manifiesto, con `%SYSTEMDRIVE%`
  sin expandir (M-02, arreglado en el motor). Una aplicación instalada sin copia local se muestra solo con el interruptor (cb1924b).
- V-7: Clipchamp desaprovisionada no vuelve sin red: se confirma irreversible.
- V-8: `Recall`, `Printing-XPSServices-Features` y `Printing-Foundation-InternetPrinting-Client` van y vuelven sin reiniciar.
  `SmbDirect` y `WorkFolders-Client`, apagadas sin reiniciar, no se vuelven a encender hasta reiniciar (`0x80070032`, y la lectura
  ya dice `Disabled`): al revertir da `REINICIO_PENDIENTE` y sus opciones lo avisan. PowerShell 2 (`...V2` y `...V2Root`) no
  existe en 26300.
- V-9: `App.StepsRecorder` queda `UninstallPending` y sin red no vuelve: se confirma irreversible. Con red vuelve
  (`Add-WindowsCapability`, unos 27 minutos; `20261222-125606-…-fa25`).
- V-10: la VM no tiene hibernación; el comando da `desconocido` y queda oculto.
- Copilot de la Tienda (`20261222-134012-hyperv-copilot-c0e4`, winget desde msstore, 1.25121.84.0): no queda aprovisionada, el
  motor la ve `sin_copia_local` y la oculta salvo el interruptor. Quitada, sin red no vuelve; con red, winget la reinstala.
- V-11: en Pro, `RemoveMicrosoftCopilotApp` = 1 y `gpupdate /force` quitaron esa Copilot, recién instalada y nunca abierta, en
  1,7 minutos, sin esperar los 28 días. Medido en una máquina. Por eso la directiva depende de «Quitar Copilot»: si esa
  opción está oculta (sin copia local y sin el interruptor) o se omite, la directiva tampoco va. En la 0.3 tampoco se ofrece si Copilot no está en la
  cuenta (la opción de la app da `no_aplicable`); Revertir repone las dos aunque después queden ocultas.

**Falta:** V-6 en las aplicaciones de la clase `windows` que no estaban en la VM; V-7 si la Tienda la vuelve a ofrecer; V-8 madre e
hija en un Windows con PowerShell 2 (24H2); V-10 en un equipo con hibernación; V-11 con la Copilot que trae la imagen.
Que lo marcado en `rompe` rompa eso y nada más.

## Opciones reversibles que pueden borrar datos (búsqueda de R, T-017 parte 3)

Regla de la 0.3 (P-46: nada se oculta): «reversible» quiere decir que el programa devuelve el componente. Todas las aplicaciones
dicen que se borra lo que guardan en el equipo (B2 midió que vuelven vacías). Donde se pierde contenido propio de la persona va
`reversion.no_vuelve` `datos` (contrato 1.4.0, ADR 0022): el componente de Recall (capturas), Notas rápidas sin sesión (Microsoft
lo documenta) y, sin verificar, Reloj, Solitaire, el nuevo Outlook y Power Automate.

Medido por B2 (Hyper-V, W11 Pro 26300, resultados/20261222-165110-hyperv-datos-0.4-c998): `AllowClipboardHistory` = 0,
`Start_TrackDocs` = 0 y `DisableSearchBoxSuggestions` no borraron nada: el historial, los recientes y las búsquedas siguieron con
la directiva y al revertir. Los textos ya no dicen que puede borrarse. Lo fijado del portapapeles no se pudo crear por programa: no
está medido. Carpetas de trabajo, sin servidor: sus marcas siguieron al apagarla, al reiniciar y al encenderla. Con servidor no
está medido.

## En conjunto

- Todos los átomos que no chocan entre sí, en un solo plan: un solo pedido al final (`reiniciar`) y una sola reversión.
- Desde un valor de búsqueda distinto de 0 y de 1, aplicar `c808cf36` y, en otra sesión, `751ca6fd`: al revertir solo la primera se pide confirmación.
- Compatibilidad: muchos átomos no tienen build mínimo con evidencia y ninguno tiene edición ni arquitectura. Donde un valor no tenga
  efecto, anotar edición y build: es el dato que falta para ocultarlo.
