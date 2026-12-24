# Cobertura de la extracción de registro (T-006 y T-011)

Generado por `python -I herramientas/pipeline/extraer.py`: no se edita a mano. Lo que se publica, lo que se excluye y
los textos se deciden en [`decisiones/registro.json`](decisiones/registro.json). El control de textos copiados solo
ve frases iguales en el mismo idioma: no detecta traducciones. `bleachbit` no figura: limpia historiales, no ajusta.

## Métricas

| Métrica | Resultado |
|---|--:|
| Átomos | 278 |
| Sobre valores de registro distintos | 277 |
| En HKCU / HKLM | 115 / 163 |
| Respaldados por 2 o más proyectos | 213 |
| Respaldados por 1 proyecto y Microsoft | 56 |
| Respaldados solo por Microsoft | 9 |
| Microsoft documenta el cambio exacto (RF-14) | 174 (62 %) |
| Microsoft documenta la función, no este cambio exacto | 14 (5 %) |
| Sin documentación de Microsoft | 90 (32 %) |
| SHA-256 de `catalogo/atomos/registro.json` | `c38f3d0c2319761ec4ac8de2380a2b77c8d5817a81cf7cefc1e48ec0e7ee813c` |

## Por fuente (regla R14)

"Valores" cuenta los valores HKCU y HKLM distintos que la fuente cambia y se pudieron leer.

| Fuente | Valores | En el catálogo | Átomos en los que figura |
|---|--:|--:|--:|
| atlas | 416 | 129 | 129 |
| bloatynosy | 176 | 92 | 93 |
| debloat-windows-10 | 162 | 19 | 19 |
| optimizer | 312 | 103 | 103 |
| privacy-sexy | 590 | 98 | 98 |
| revi-playbook | 552 | 112 | 112 |
| sophia | 111 | 42 | 42 |
| thisiswin11 | 61 | 36 | 36 |
| tiny11builder | 55 | 21 | 21 |
| win11debloat | 248 | 97 | 98 |
| windows10debloater | 35 | 10 | 10 |
| winutil | 117 | 56 | 57 |
| xd-antispy | 50 | 31 | 31 |

## Átomos

| Id | Qué hace | Objetivo | Dato | Fuentes | Microsoft | Riesgo |
|---|---|---|---|--:|---|---|
| `reg-a60ad3dffc2c0a3e` | Cerrar los programas trabados al apagar | `HKCU\Control Panel\Desktop` → `AutoEndTasks` | REG_SZ `1` | 4 | sin respaldo | medio |
| `reg-f33accca3911aa2e` | Mostrar solo el borde al mover una ventana | `HKCU\Control Panel\Desktop` → `DragFullWindows` | REG_SZ `0` | 2 | sin respaldo | bajo |
| `reg-d12ac86287033172` | Quitar la compresión del fondo de pantalla | `HKCU\Control Panel\Desktop` → `JPEGImportQuality` | REG_DWORD `100` | 3 | sin respaldo | bajo |
| `reg-deb96f1bedb3ff65` | Desactivar el acople automático de ventanas | `HKCU\Control Panel\Desktop` → `WindowArrangementActive` | REG_SZ `0` | 2 | sin respaldo | bajo |
| `reg-8b8a9fa58443a1f2` | Quitar la animación al minimizar ventanas | `HKCU\Control Panel\Desktop\WindowMetrics` → `MinAnimate` | REG_SZ `0` | 3 | sin respaldo | bajo |
| `reg-13b07a88656a8224` | Ocultar tu lista de idiomas a los sitios web | `HKCU\Control Panel\International\User Profile` → `HttpAcceptLanguageOptOut` | REG_DWORD `1` | 7 | cambio | medio |
| `reg-270ec26e0244887c` | Usar Impr Pant para copiar en vez de abrir Recortes | `HKCU\Control Panel\Keyboard` → `PrintScreenKeyForSnippingEnabled` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-a0539871c23b629d` | Quitar la aceleración del mouse | `HKCU\Control Panel\Mouse` → `MouseSpeed` | REG_SZ `0` | 5 | relacionado | bajo |
| `reg-163068032a6b75df` | Ocultar el cartel de requisitos de Windows 11 (1 de 2) | `HKCU\Control Panel\UnsupportedHardwareNotificationCache` → `SV1` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-0d71b5ebf8e7fb9e` | Ocultar el cartel de requisitos de Windows 11 (2 de 2) | `HKCU\Control Panel\UnsupportedHardwareNotificationCache` → `SV2` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-ca0fa49c76e6595c` | Ocultar Galería en el panel del Explorador | `HKCU\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}` → `System.IsPinnedToNameSpaceTree` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-95f9a7d5504107df` | Ocultar la página Inicio en el panel del Explorador | `HKCU\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}` → `System.IsPinnedToNameSpaceTree` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-e569ec3de4cf7ef4` | Activar el Modo de juego | `HKCU\Software\Microsoft\GameBar` → `AutoGameModeEnabled` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-dcab27f06403901f` | Quitar el aviso de la barra de juegos al abrir un juego | `HKCU\Software\Microsoft\GameBar` → `ShowStartupPanel` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-529f85c03bff6292` | Desactivar el botón de Xbox para la barra de juegos | `HKCU\Software\Microsoft\GameBar` → `UseNexusForGameBarEnabled` | REG_DWORD `0` | 4 | cambio | medio |
| `reg-0c9fad9f33cb0fdf` | Desactivar las estadísticas de escritura | `HKCU\Software\Microsoft\Input\Settings` → `InsightsEnabled` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-e4b2cf7ae5537601` | Desactivar el aprendizaje de lo que escribís a mano | `HKCU\Software\Microsoft\InputPersonalization` → `RestrictImplicitInkCollection` | REG_DWORD `1` | 8 | cambio | medio |
| `reg-798dbbdf251e8bb1` | Desactivar el aprendizaje de lo que escribís con teclado | `HKCU\Software\Microsoft\InputPersonalization` → `RestrictImplicitTextCollection` | REG_DWORD `1` | 8 | cambio | medio |
| `reg-76016d80952dcb7f` | Bloquear el uso de tus contactos al sugerir palabras | `HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore` → `HarvestContacts` | REG_DWORD `0` | 9 | sin respaldo | medio |
| `reg-98c3fb485416f369` | Desactivar la Iluminación dinámica | `HKCU\Software\Microsoft\Lighting` → `AmbientLightingEnabled` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-170d3a95c64831c2` | Desactivar el envío de datos de uso del reproductor | `HKCU\Software\Microsoft\MediaPlayer\Preferences` → `UsageTracking` | REG_DWORD `0` | 2 | sin respaldo | medio |
| `reg-61e74fb6f133cbe5` | Mantener el volumen durante las llamadas | `HKCU\Software\Microsoft\Multimedia\Audio` → `UserDuckingPreference` | REG_DWORD `3` | 2 | sin respaldo | bajo |
| `reg-fd01e48487036fac` | Quitar el permiso para personalizar la escritura | `HKCU\Software\Microsoft\Personalization\Settings` → `AcceptedPrivacyPolicy` | REG_DWORD `0` | 8 | sin respaldo | bajo |
| `reg-5af8eee3a21639b0` | Limitar a cero la cantidad de pedidos de opinión | `HKCU\Software\Microsoft\Siuf\Rules` → `NumberOfSIUFInPeriod` | REG_DWORD `0` | 9 | cambio | bajo |
| `reg-2c6a1d0adb473681` | Limitar a cero el tiempo entre pedidos de opinión | `HKCU\Software\Microsoft\Siuf\Rules` → `PeriodInNanoSeconds` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-f8ca846fba9f4910` | Desactivar el reconocimiento de voz por internet | `HKCU\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy` → `HasAccepted` | REG_DWORD `0` | 8 | cambio | medio |
| `reg-b9d32afd44a2d3cb` | Desactivar la autocorrección | `HKCU\Software\Microsoft\TabletTip\1.7` → `EnableAutocorrection` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-93de9b722cde5c2c` | Desactivar el punto automático con dos espacios | `HKCU\Software\Microsoft\TabletTip\1.7` → `EnableDoubleTapSpace` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-4cbc8a96d58bb53a` | Desactivar el espacio automático tras una sugerencia | `HKCU\Software\Microsoft\TabletTip\1.7` → `EnablePredictionSpaceInsertion` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-2070d93bc4f731e0` | Quitar el subrayado de errores de ortografía | `HKCU\Software\Microsoft\TabletTip\1.7` → `EnableSpellchecking` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-4c5e1c835e344623` | Desactivar las sugerencias del teclado táctil | `HKCU\Software\Microsoft\TabletTip\1.7` → `EnableTextPrediction` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-68f5525ac2254e67` | Mantener fija la impresora predeterminada | `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Windows` → `LegacyDefaultPrinterMode` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-7b16d9901565d668` | Desactivar el identificador de publicidad | `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Enabled` | REG_DWORD `0` | 12 | relacionado | bajo |
| `reg-449a738275c3a6a9` | Bloquear las aplicaciones de la tienda en segundo plano | `HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications` → `GlobalUserDisabled` | REG_DWORD `1` | 5 | sin respaldo | medio |
| `reg-eac9e4d1a58a1e8b` | Bloquear el acceso de las aplicaciones a tu movimiento | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\activity` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-52dd2d2b6edfb3cc` | Bloquear el acceso de una aplicación a datos de las otras | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appDiagnostics` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-716ad1833b149e67` | Bloquear el acceso de las aplicaciones a tu calendario | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appointments` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-973780b34610d3e5` | Bloquear el acceso de las aplicaciones a todo el disco | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\broadFileSystemAccess` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-fdffca957f2a8d55` | Bloquear el acceso de las aplicaciones a tus mensajes | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\chat` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-e6879862b9b10ba2` | Bloquear el acceso de las aplicaciones a Documentos | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\documentsLibrary` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-e64672df1f89951b` | Bloquear el acceso de las aplicaciones a tu ubicación | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-04d87916a3839d15` | Bloquear el acceso de las aplicaciones a Imágenes | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\picturesLibrary` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-a3d5f68efd6fd78d` | Bloquear el control de Bluetooth y wifi por aplicaciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\radios` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-b1777aade38b8879` | Bloquear el acceso de las aplicaciones a tus datos de cuenta | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userAccountInformation` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-c1e10343db3edf0a` | Bloquear el acceso de las aplicaciones a tus tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userDataTasks` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-544486e6de5a0d85` | Bloquear el acceso de las aplicaciones a Videos | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\videosLibrary` → `Value` | REG_SZ `Deny` | 2 | sin respaldo | medio |
| `reg-ce574e8d359af375` | Desactivar Uso compartido en proximidad | `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP` → `NearShareChannelUserAuthzPolicy` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-11d5a6e00f3cf787` | Bloquear las aplicaciones promocionadas del fabricante | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `OemPreInstalledAppsEnabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-9c50ccb3285dd65a` | Bloquear las aplicaciones promocionadas de Microsoft | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `PreInstalledAppsEnabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-8ce2083801fd4c95` | Quitar los textos sobre la imagen de bloqueo | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `RotatingLockScreenOverlayEnabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-eecbff5df42cdfc3` | Bloquear la instalación de aplicaciones sugeridas | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SilentInstalledAppsEnabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-bfe89973b77fa1b7` | Quitar las ayudas emergentes sobre funciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SoftLandingEnabled` | REG_DWORD `0` | 5 | sin respaldo | bajo |
| `reg-da157436aecf5673` | Quitar la pantalla de novedades después de actualizar | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-310093Enabled` | REG_DWORD `0` | 8 | sin respaldo | bajo |
| `reg-3f5d8187529dee1f` | Quitar los consejos de la pantalla de bloqueo | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338387Enabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-f5ef0a260740a48e` | Quitar los consejos de Windows | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338389Enabled` | REG_DWORD `0` | 7 | sin respaldo | bajo |
| `reg-ce5e79c54b9604ea` | Quitar las sugerencias de Configuración (1 de 3) | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338393Enabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-735cf65a32843f26` | Quitar las sugerencias de Configuración (2 de 3) | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-353694Enabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-f504bb91336c2ecd` | Quitar las sugerencias de Configuración (3 de 3) | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-353696Enabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-7041c8d262aa55e4` | Quitar la propuesta de seguir tareas del teléfono | `HKCU\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration` → `IsResumeAllowed` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-d79a9ec25f5b95e0` | Mostrar el menú completo con más de 15 archivos elegidos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer` → `MultipleInvokePromptMinimum` | REG_DWORD `100` | 2 | sin respaldo | medio |
| `reg-3aeaadff7652b61b` | Ocultar las letras de las unidades | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer` → `ShowDriveLettersFirst` | REG_DWORD `2` | 2 | sin respaldo | medio |
| `reg-d04cc00bbd37138e` | Ocultar las carpetas frecuentes del Explorador | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer` → `ShowFrequent` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-df6d25f7707a5d81` | Ocultar los archivos recientes del Explorador | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer` → `ShowRecent` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-72cf5822f9e81bc5` | Ocultar las casillas para seleccionar archivos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `AutoCheckSelect` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-4e22db23d672525b` | Desactivar el gesto de agitar para minimizar ventanas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `DisallowShaking` | REG_DWORD `1` | 3 | sin respaldo | bajo |
| `reg-406d4c6fe989d4d2` | Quitar los diseños al pasar por Maximizar | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `EnableSnapAssistFlyout` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-0a631a8654939673` | Quitar los diseños al arrastrar una ventana hacia arriba | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `EnableSnapBar` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-b507fed3b670e7dc` | Mostrar los archivos ocultos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Hidden` | REG_DWORD `1` | 8 | relacionado | bajo |
| `reg-bc7f093c39f64942` | Mostrar las extensiones de los archivos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `HideFileExt` | REG_DWORD `0` | 9 | relacionado | bajo |
| `reg-31ee0c156b4a17bd` | Abrir con un clic la última ventana usada | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `LastActiveClick` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-8ab34d60af0d8aba` | Abrir el Explorador en Este equipo | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `LaunchTo` | REG_DWORD `1` | 7 | sin respaldo | bajo |
| `reg-e40104c3f6e76cc4` | Quitar los avisos de OneDrive en el Explorador | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowSyncProviderNotifications` | REG_DWORD `0` | 9 | sin respaldo | medio |
| `reg-690b345894a58fc8` | Ocultar el botón Vista de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowTaskViewButton` | REG_DWORD `0` | 9 | relacionado | bajo |
| `reg-012f584b5cfc6833` | Quitar las sugerencias al acomodar una ventana | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `SnapAssist` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-6f4a47dabef15bca` | Quitar los avisos sobre tu cuenta en el menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_AccountNotifications` | REG_DWORD `0` | 4 | sin respaldo | medio |
| `reg-4ea60cdaabb79f34` | Quitar las sugerencias del menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_IrisRecommendations` | REG_DWORD `0` | 6 | cambio | bajo |
| `reg-6930395eeb3aebd6` | Mostrar más aplicaciones ancladas en el menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_Layout` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-c11ff9275fe8da69` | Ocultar los archivos abiertos hace poco | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_TrackDocs` | REG_DWORD `0` | 2 | cambio | medio |
| `reg-cee817213f454dbe` | Desactivar el registro de las aplicaciones que abrís | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_TrackProgs` | REG_DWORD `0` | 6 | cambio | medio |
| `reg-a5d43ce1f457b160` | Alinear a la izquierda los iconos de la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarAl` | REG_DWORD `0` | 7 | relacionado | bajo |
| `reg-047eca31bd25371e` | Quitar las animaciones de la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarAnimations` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-9f0649ad21b19c42` | Agregar Finalizar tarea al menú de la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings` → `TaskbarEndTask` | REG_DWORD `1` | 6 | relacionado | bajo |
| `reg-364266f0b307760d` | Ocultar el icono de la foto del día en el escritorio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` → `{2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-0ed3494383ff16cc` | Mostrar el detalle al copiar archivos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\OperationStatusManager` → `EnthusiastMode` | REG_DWORD `1` | 4 | sin respaldo | bajo |
| `reg-b52d89ff38531649` | Quitar la espera de los programas que abren al encender | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize` → `StartupDelayInMSec` | REG_DWORD `0` | 2 | sin respaldo | medio |
| `reg-1b66e1483f00f997` | Desactivar las capturas de la barra de juegos | `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` → `AppCaptureEnabled` | REG_DWORD `0` | 6 | sin respaldo | medio |
| `reg-83a30c679523f67f` | Quitar las notificaciones sugeridas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested` → `Enabled` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-3d40cc8d4f8f554e` | Desactivar la búsqueda en la ubicación original | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `LinkResolveIgnoreLinkInfo` | REG_DWORD `1` | 2 | cambio | medio |
| `reg-f767dd11d3d508d8` | Quitar el aviso de poco espacio en disco | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoLowDiskSpaceChecks` | REG_DWORD `1` | 3 | sin respaldo | medio |
| `reg-15c86ef6b6b9466d` | Desactivar la búsqueda en todo el disco | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoResolveSearch` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-5178d161085e2c96` | Desactivar el rastreo de NTFS | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoResolveTrack` | REG_DWORD `1` | 2 | cambio | medio |
| `reg-f29ce0c274adde1c` | Ocultar la lista de aplicaciones del menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoStartMenuMorePrograms` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-0d47678ed833c3e3` | Desactivar los consejos y ofertas personalizados | `HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy` → `TailoredExperiencesWithDiagnosticDataEnabled` | REG_DWORD `0` | 10 | relacionado | bajo |
| `reg-aa58ea9d7b739878` | Desactivar los avisos de las aplicaciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications` → `ToastEnabled` | REG_DWORD `0` | 4 | sin respaldo | medio |
| `reg-00a288ec22c7786e` | Quitar los resultados de internet al buscar | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `BingSearchEnabled` | REG_DWORD `0` | 7 | sin respaldo | bajo |
| `reg-c808cf3656af00d9` | Ocultar la búsqueda de la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode` | REG_DWORD `0` | 7 | relacionado | bajo |
| `reg-751ca6fd29635d9f` | Mostrar la búsqueda de la barra solo como icono | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode` | REG_DWORD `1` | 5 | relacionado | bajo |
| `reg-e298d65e97719b96` | Desactivar la sincronización del idioma | `HKCU\Software\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Language` → `Enabled` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-8d1b1aff3d57b2cd` | Mostrar todas las aplicaciones en una lista alfabética | `HKCU\Software\Microsoft\Windows\CurrentVersion\Start` → `AllAppsViewMode` | REG_DWORD `2` | 2 | sin respaldo | bajo |
| `reg-49730132f473db26` | Ocultar el panel del teléfono en el menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Start\Companions\Microsoft.YourPhone_8wekyb3d8bbwe` → `IsEnabled` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-d1af1175edb0b5d4` | Quitar los avisos sobre tu cuenta en Configuración | `HKCU\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications` → `EnableAccountNotifications` | REG_DWORD `0` | 2 | sin respaldo | medio |
| `reg-5b2f19fafab8081a` | Activar el modo oscuro en las aplicaciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `AppsUseLightTheme` | REG_DWORD `0` | 6 | relacionado | bajo |
| `reg-1d9068da230966b9` | Quitar las transparencias | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `EnableTransparency` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-85dc7e1b8cc9d506` | Activar el modo oscuro en Windows | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `SystemUsesLightTheme` | REG_DWORD `0` | 5 | relacionado | bajo |
| `reg-79ec36af2a606158` | Quitar los pedidos de terminar de configurar el equipo | `HKCU\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement` → `ScoobeSystemSettingEnabled` | REG_DWORD `0` | 7 | sin respaldo | bajo |
| `reg-9cc6ed3f27fd668d` | Desactivar la vista previa del escritorio | `HKCU\Software\Microsoft\Windows\DWM` → `EnableAeroPeek` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-4e50e2efe3f6a987` | Quitar las recomendaciones de otras empresas | `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableThirdPartySuggestions` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-15396be2d7bd3776` | Ocultar el panel de notificaciones | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `DisableNotificationCenter` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-cc6a2e746b49a3e4` | Quitar las sugerencias al buscar en el Explorador | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchBoxSuggestions` | REG_DWORD `1` | 5 | cambio | medio |
| `reg-53bd81a8168a4b56` | Quitar las pestañas de Alt + Tab | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `MultiTaskingAltTabFilter` | REG_DWORD `4` | 1 | cambio | bajo |
| `reg-736d9c532d7d7767` | Quitar los globos que presentan funciones | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `NoBalloonFeatureAdvertisements` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-efeaa5b8579c1ffc` | Quitar la sugerencia de la tienda al abrir un archivo | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `NoUseStoreOpenWith` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-4a0abfa70bfde74e` | Desactivar la búsqueda de datos de discos | `HKCU\Software\Policies\Microsoft\WindowsMediaPlayer` → `PreventCDDVDMetadataRetrieval` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-69061f47004e5e69` | Desactivar la búsqueda de datos de canciones | `HKCU\Software\Policies\Microsoft\WindowsMediaPlayer` → `PreventMusicFileMetadataRetrieval` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-23cd5bc80a0c0065` | Desactivar la grabación de juegos | `HKCU\System\GameConfigStore` → `GameDVR_Enabled` | REG_DWORD `0` | 10 | sin respaldo | medio |
| `reg-323b168dda51c426` | Bloquear la conexión automática a redes wifi sugeridas | `HKLM\Software\Microsoft\WcmSvc\wifinetworkmanager\config` → `AutoConnectAllowedOEM` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-704b67228cf60aea` | Dar más procesador a audio, video y juegos | `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` → `SystemResponsiveness` | REG_DWORD `10` | 2 | cambio | medio |
| `reg-272167f03d219251` | Bloquear los programas extra de los controladores | `HKLM\Software\Microsoft\Windows\CurrentVersion\Device Installer` → `DisableCoInstallers` | REG_DWORD `1` | 2 | sin respaldo | medio |
| `reg-acbac06574e0ebd5` | Quitar la ayuda por internet de Configuración | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `AllowOnlineTips` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-4ef52e42633d73d7` | Bloquear los archivos autorun | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoAutorun` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-dab2bdfd0d81ebcb` | Desactivar la reproducción automática en las unidades | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoDriveTypeAutoRun` | REG_DWORD `255` | 2 | cambio | medio |
| `reg-40d32ade44cddb43` | Bloquear la descarga de listas de proveedores web | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoWebServices` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-9fef2e12c7664d2c` | Ocultar la página Inicio de Configuración | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `SettingsPageVisibility` | REG_SZ `hide:home` | 2 | sin respaldo | medio |
| `reg-43c430b78de88531` | Desactivar Cocreator en Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableCocreator` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-47672954b2b6f174` | Desactivar el borrado generativo de Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableGenerativeErase` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-8139a038ce59d497` | Desactivar el relleno generativo de Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableGenerativeFill` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-9aea14dce1eff7ba` | Desactivar el Creador de imágenes de Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableImageCreator` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-dbcc0fea57730d3e` | Desactivar el recorte automático del fondo en Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableRemoveBackground` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-c63ec1d079dca606` | Desactivar el inicio de sesión automático al reiniciar | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System` → `DisableAutomaticRestartSignOn` | REG_DWORD `1` | 2 | cambio | medio |
| `reg-9569e323b5f23296` | Quitar la animación de bienvenida en cuentas nuevas | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System` → `EnableFirstLogonAnimation` | REG_DWORD `0` | 1 | cambio | bajo |
| `reg-c2df8cd9ba913132` | Mostrar cada paso al arrancar y al apagar | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System` → `verbosestatus` | REG_DWORD `1` | 4 | cambio | bajo |
| `reg-1abd4f98db40e5a5` | Bloquear el envío de muestras de lo que escribís | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\TextInput` → `AllowLinguisticDataCollection` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-223c6aeb937976d9` | Ocultar la página del programa Insider en Configuración | `HKLM\Software\Microsoft\WindowsSelfHost\UI\Visibility` → `HideInsiderPage` | REG_DWORD `1` | 3 | sin respaldo | bajo |
| `reg-7df780f6f82eb90f` | Desactivar la entrega anticipada de novedades | `HKLM\Software\Microsoft\WindowsUpdate\UX\Settings` → `IsContinuousInnovationOptedIn` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-d54fe82e4a83d868` | Desactivar la huella y la cara en todo Windows | `HKLM\Software\Policies\Microsoft\Biometrics` → `Enabled` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-54594eff0a5b34ff` | Bloquear el inicio de sesión con huella o cara | `HKLM\Software\Policies\Microsoft\Biometrics\Credential Provider` → `Enabled` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-937e653bc751f875` | Desactivar todos los widgets | `HKLM\Software\Policies\Microsoft\Dsh` → `AllowNewsAndInterests` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-a3720f5c1e8fb55c` | Desactivar el tablero de widgets | `HKLM\Software\Policies\Microsoft\Dsh` → `DisableWidgetsBoard` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-c395a65a0f11beaf` | Quitar los widgets de la pantalla de bloqueo | `HKLM\Software\Policies\Microsoft\Dsh` → `DisableWidgetsOnLockScreen` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-c08a694b77a1d320` | Quitar las sugerencias de las páginas de error de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `AlternateErrorPagesEnabled` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-bacd71256230b7ca` | Bloquear el uso de tu cuenta en Edge | `HKLM\Software\Policies\Microsoft\Edge` → `BrowserSignin` | REG_DWORD `0` | 2 | cambio | medio |
| `reg-24b63152d0a9bb20` | Pedir a los sitios web que eviten rastrearte | `HKLM\Software\Policies\Microsoft\Edge` → `ConfigureDoNotTrack` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-5820a5a19430ab11` | Quitar los pedidos de Edge para ser predeterminado | `HKLM\Software\Policies\Microsoft\Edge` → `DefaultBrowserSettingsCampaignEnabled` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-33a297871ee557d8` | Desactivar los datos de diagnóstico de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `DiagnosticData` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-305a16bce13d8f8f` | Desactivar la IA al buscar en el historial de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `EdgeHistoryAISearchEnabled` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-0b79a2da678dc1bb` | Desactivar el asistente de compras de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `EdgeShoppingAssistantEnabled` | REG_DWORD `0` | 5 | cambio | bajo |
| `reg-2104225d2e3c8ebe` | Bloquear la descarga de un modelo de IA en Edge | `HKLM\Software\Policies\Microsoft\Edge` → `GenAILocalFoundationalModelSettings` | REG_DWORD `1` | 2 | cambio | medio |
| `reg-947ff1263935973d` | Quitar la pantalla de bienvenida de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `HideFirstRunExperience` | REG_DWORD `1` | 4 | cambio | bajo |
| `reg-46c475ffa1901003` | Ocultar la barra lateral de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `HubsSidebarEnabled` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-227104343ee67024` | Quitar la oferta de Edge de importar datos de Chrome | `HKLM\Software\Policies\Microsoft\Edge` → `ImportOnEachLaunch` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-8f9239c515563d5d` | Quitar la promoción de versiones de prueba de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `MicrosoftEdgeInsiderPromotionEnabled` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-90072c5be9d7f3f9` | Quitar Copilot de la nueva pestaña de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `NewTabPageBingChatEnabled` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-ecd119d46d39fe23` | Quitar los sitios puestos por Edge en la nueva pestaña | `HKLM\Software\Policies\Microsoft\Edge` → `NewTabPageHideDefaultTopSites` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-273323ed2573af2a` | Ocultar los accesos rápidos en la nueva pestaña de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `NewTabPageQuickLinksEnabled` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-b50bc30a3c68fb3b` | Bloquear el uso de tu navegación de Edge para anuncios | `HKLM\Software\Policies\Microsoft\Edge` → `PersonalizationReportingEnabled` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-0901fda4acb7a927` | Quitar la publicidad de Acrobat del lector PDF de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `ShowAcrobatSubscriptionButton` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-0b594c57c1d8161f` | Ocultar Microsoft Rewards en Edge | `HKLM\Software\Policies\Microsoft\Edge` → `ShowMicrosoftRewards` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-ec8d5a093fc58272` | Quitar las recomendaciones de funciones de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `ShowRecommendationsEnabled` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-f0194648259788a8` | Quitar los consejos de servicios de Microsoft en Edge | `HKLM\Software\Policies\Microsoft\Edge` → `SpotlightExperiencesAndRecommendationsEnabled` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-8a8258133cc00ccc` | Desactivar el arranque anticipado de Edge | `HKLM\Software\Policies\Microsoft\Edge` → `StartupBoostEnabled` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-cb4b0ccc6316644c` | Desactivar el envío de comentarios en Edge | `HKLM\Software\Policies\Microsoft\Edge` → `UserFeedbackAllowed` | REG_DWORD `0` | 6 | cambio | bajo |
| `reg-70a6407bea176fe5` | Quitar los enlaces a internet del Visor de eventos | `HKLM\Software\Policies\Microsoft\EventViewer` → `MicrosoftEventVwrDisableLinks` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-706228b8b7951b72` | Desactivar Encontrar mi dispositivo | `HKLM\Software\Policies\Microsoft\FindMyDevice` → `AllowFindMyDevice` | REG_DWORD `0` | 4 | cambio | medio |
| `reg-0474e8f244459d9a` | Permitir el corte de la red en suspensión, enchufado | `HKLM\Software\Policies\Microsoft\Power\PowerSettings\f15576e8-98b7-4186-b944-eafa664402d9` → `ACSettingIndex` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-63c6189d452b3fad` | Permitir el corte de la red en suspensión, con batería | `HKLM\Software\Policies\Microsoft\Power\PowerSettings\f15576e8-98b7-4186-b944-eafa664402d9` → `DCSettingIndex` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-45619c2b5f59eb14` | Bloquear la instalación de aplicaciones a distancia | `HKLM\Software\Policies\Microsoft\PushToInstall` → `DisablePushToInstall` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-2a69c174a747bd9f` | Bloquear la descarga de modelos de voz nuevos | `HKLM\Software\Policies\Microsoft\Speech` → `AllowSpeechModelUpdate` | REG_DWORD `0` | 2 | cambio | medio |
| `reg-88bf6bb65a71203b` | Desactivar el programa de mejora de la experiencia | `HKLM\Software\Policies\Microsoft\SQMClient\Windows` → `CEIPEnable` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-514fadd0fa12d380` | Usar la descarga directa de Microsoft para Defender | `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `FallbackOrder` | REG_SZ `MMPC` | 0 | cambio | medio |
| `reg-3b90dca58b3c5d6f` | Buscar definiciones de virus al arrancar | `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `UpdateOnStartUp` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-8554cc3cfc1ad42d` | Bloquear los sitios peligrosos en todos los programas | `HKLM\Software\Policies\Microsoft\Windows Defender\Windows Defender Exploit Guard\Network Protection` → `EnableNetworkProtection` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-589b0cfacb19dae7` | Desactivar la búsqueda de equipos por LLMNR | `HKLM\Software\Policies\Microsoft\Windows NT\DNSClient` → `EnableMulticast` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-523c0a3ad1e610e9` | Bloquear la impresión por HTTP | `HKLM\Software\Policies\Microsoft\Windows NT\Printers` → `DisableHTTPPrinting` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-32eabbbf3dc8ae37` | Bloquear la descarga de controladores por HTTP | `HKLM\Software\Policies\Microsoft\Windows NT\Printers` → `DisableWebPnPDownload` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-4e9bc879df247085` | Desactivar la telemetría de aplicaciones | `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `AITEnable` | REG_DWORD `0` | 5 | cambio | medio |
| `reg-88d0f4b0c42f4201` | Desactivar el inventario de programas | `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `DisableInventory` | REG_DWORD `1` | 4 | cambio | medio |
| `reg-3614294336d84c35` | Desactivar el asistente de compatibilidad | `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `DisablePCA` | REG_DWORD `1` | 4 | cambio | medio |
| `reg-d9d86953c0756116` | Ocultar la pestaña Compatibilidad | `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `DisablePropPage` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-646322d25cd58191` | Desactivar la Grabación de acciones | `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `DisableUAR` | REG_DWORD `1` | 4 | cambio | medio |
| `reg-c29c823c620a8f61` | Bloquear la activación de aplicaciones con la voz | `HKLM\Software\Policies\Microsoft\Windows\AppPrivacy` → `LetAppsActivateWithVoice` | REG_DWORD `2` | 1 | cambio | medio |
| `reg-fe95fd582fc9a96d` | Bloquear el contacto de aplicaciones con equipos cercanos | `HKLM\Software\Policies\Microsoft\Windows\AppPrivacy` → `LetAppsSyncWithDevices` | REG_DWORD `2` | 1 | cambio | bajo |
| `reg-adbbb4c8ce7cddd6` | Desactivar el archivado de aplicaciones poco usadas | `HKLM\Software\Policies\Microsoft\Windows\Appx` → `AllowAutomaticAppArchiving` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-6e0ee6b004443ada` | Bloquear la proyección de otras pantallas en este equipo | `HKLM\Software\Policies\Microsoft\Windows\Connect` → `AllowProjectionToPC` | REG_DWORD `0` | 1 | cambio | bajo |
| `reg-c937a87e20371267` | Bloquear los avisos que llegan por internet | `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications` → `NoCloudApplicationNotification` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-11fc4b3aa3c96369` | Limitar el diagnóstico a los datos obligatorios | `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowTelemetry` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-942bcd37488e7347` | Bloquear el diagnóstico por un proxy con contraseña | `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `DisableEnterpriseAuthProxy` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-1dfe16aae3c86a30` | Quitar los avisos de cambios en el diagnóstico | `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `DisableTelemetryOptInChangeNotification` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-d7c2a9ea8313378a` | Desactivar los registros de diagnóstico adicionales | `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `LimitDiagnosticLogCollection` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-8c16698dd82c23ec` | Limitar los volcados de memoria | `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `LimitDumpCollection` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-8b45bb38bdf766e2` | Desactivar el intercambio de actualizaciones entre equipos | `HKLM\Software\Policies\Microsoft\Windows\DeliveryOptimization` → `DODownloadMode` | REG_DWORD `0` | 6 | cambio | medio |
| `reg-98f1a3a426c0078d` | Bloquear la descarga de aplicaciones de los fabricantes | `HKLM\Software\Policies\Microsoft\Windows\Device Metadata` → `PreventDeviceMetadataFromNetwork` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-dcc267cc83135182` | Bloquear la búsqueda de controladores en Windows Update | `HKLM\Software\Policies\Microsoft\Windows\DriverSearching` → `SearchOrderConfig` | REG_DWORD `0` | 0 | cambio | alto |
| `reg-c37bf0b45e93b2e4` | Ocultar los archivos recientes de la nube en el Explorador | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `DisableGraphRecentItems` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-726eef72872d247f` | Ocultar la lista de aplicaciones nuevas del menú Inicio | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `HideRecentlyAddedApps` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-461d671c04c48585` | Quitar los sitios web recomendados del menú Inicio | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `HideRecommendedPersonalizedSites` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-5e4480678e8ed232` | Ocultar la sección Recomendado del menú Inicio | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `HideRecommendedSection` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-b6a321f65816bdcf` | Desactivar la reproducción automática en cámaras y teléfonos | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `NoAutoplayfornonVolume` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-f75af47300341c6a` | Ocultar la lista de más usadas del menú Inicio | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `ShowOrHideMostUsedApps` | REG_DWORD `2` | 3 | cambio | bajo |
| `reg-a67cf2b0d587b621` | Bloquear la grabación de juegos en todo el equipo | `HKLM\Software\Policies\Microsoft\Windows\GameDVR` → `AllowGameDVR` | REG_DWORD `0` | 6 | cambio | medio |
| `reg-e4781776ab7bb3a3` | Desactivar la ubicación en todo el equipo | `HKLM\Software\Policies\Microsoft\Windows\LocationAndSensors` → `DisableLocation` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-71c07f58e47e83c0` | Desactivar los sensores del equipo | `HKLM\Software\Policies\Microsoft\Windows\LocationAndSensors` → `DisableSensors` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-b99ac71dc24b039b` | Bloquear el uso automático de la red en la página de mapas | `HKLM\Software\Policies\Microsoft\Windows\Maps` → `AllowUntriggeredNetworkTrafficOnSettingsPage` | REG_DWORD `0` | 1 | cambio | bajo |
| `reg-879f2e46ddfca65b` | Desactivar la actualización automática de mapas | `HKLM\Software\Policies\Microsoft\Windows\Maps` → `AutoDownloadAndUpdateMapData` | REG_DWORD `0` | 1 | cambio | bajo |
| `reg-160e4d3c227de64e` | Desactivar la copia de mensajes de texto en la nube | `HKLM\Software\Policies\Microsoft\Windows\Messaging` → `AllowMessageSync` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-8dd70fe37086784f` | Desactivar las revisiones periódicas de conexión | `HKLM\Software\Policies\Microsoft\Windows\NetworkConnectivityStatusIndicator` → `DisablePassivePolling` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-71ecb06b98de45bd` | Desactivar las pruebas activas de conexión | `HKLM\Software\Policies\Microsoft\Windows\NetworkConnectivityStatusIndicator` → `NoActiveProbe` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-b558d7b70d446dec` | Desactivar OneDrive en este equipo | `HKLM\Software\Policies\Microsoft\Windows\OneDrive` → `DisableFileSyncNGSC` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-f75d668ed8272d91` | Quitar la pantalla de bloqueo | `HKLM\Software\Policies\Microsoft\Windows\Personalization` → `NoLockScreen` | REG_DWORD `1` | 4 | cambio | bajo |
| `reg-33a0217480f81b13` | Desactivar la cámara en la pantalla de bloqueo | `HKLM\Software\Policies\Microsoft\Windows\Personalization` → `NoLockScreenCamera` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-dd58eba3ce10f029` | Registrar lo que ejecuta PowerShell | `HKLM\Software\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging` → `EnableScriptBlockLogging` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-8bca7ac3bcefc54b` | Desactivar la revisión automática de problemas | `HKLM\Software\Policies\Microsoft\Windows\ScheduledDiagnostics` → `EnabledExecution` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-f8e3827591345426` | Desactivar la sincronización de ajustes de aplicaciones | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableApplicationSettingSync` | REG_DWORD `2` | 3 | cambio | bajo |
| `reg-5a7f510b7842527a` | Bloquear la reactivación: los ajustes de las aplicaciones | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableApplicationSettingSyncUserOverride` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-a588b26b125c5196` | Desactivar la sincronización de la lista de aplicaciones | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableAppSyncSettingSync` | REG_DWORD `2` | 1 | cambio | bajo |
| `reg-3104369157402d62` | Bloquear la reactivación: la lista de aplicaciones | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableAppSyncSettingSyncUserOverride` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-e03de717fbf72b2f` | Desactivar la sincronización de contraseñas | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableCredentialsSettingSync` | REG_DWORD `2` | 3 | cambio | medio |
| `reg-28a7f7bbf4c3e20f` | Bloquear la reactivación: las contraseñas | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableCredentialsSettingSyncUserOverride` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-f8244e1f170c4c1a` | Desactivar la sincronización del tema del escritorio | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableDesktopThemeSettingSync` | REG_DWORD `2` | 2 | cambio | bajo |
| `reg-36b122979379f2b4` | Bloquear la reactivación: el tema del escritorio | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableDesktopThemeSettingSyncUserOverride` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-004b804448a0b005` | Desactivar la sincronización de la personalización | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisablePersonalizationSettingSync` | REG_DWORD `2` | 2 | cambio | bajo |
| `reg-e8bc44bba08580a3` | Bloquear la reactivación: la personalización | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisablePersonalizationSettingSyncUserOverride` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-a9c4ccdfec56a8d0` | Desactivar la sincronización de ajustes de Windows | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableSettingSync` | REG_DWORD `2` | 3 | cambio | medio |
| `reg-179f13fbb249e62b` | Bloquear la reactivación: los ajustes de Windows | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableSettingSyncUserOverride` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-467889c7c048b641` | Desactivar la sincronización del menú Inicio | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableStartLayoutSettingSync` | REG_DWORD `2` | 2 | cambio | bajo |
| `reg-d0851cfd2cf5ed3c` | Bloquear la reactivación: el menú Inicio | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableStartLayoutSettingSyncUserOverride` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-75bd7dae1f4b2ef1` | Pausar la sincronización en conexiones de uso medido | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableSyncOnPaidNetwork` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-d64290e81bb32a51` | Desactivar la sincronización del navegador | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableWebBrowserSettingSync` | REG_DWORD `2` | 2 | cambio | bajo |
| `reg-fac48c8a410b200c` | Bloquear la reactivación: el navegador | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableWebBrowserSettingSyncUserOverride` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-dbc63bb141765ae0` | Desactivar la sincronización de los demás ajustes | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableWindowsSettingSync` | REG_DWORD `2` | 3 | cambio | bajo |
| `reg-0b3ad5a862f68b8d` | Bloquear la reactivación: los demás ajustes | `HKLM\Software\Policies\Microsoft\Windows\SettingSync` → `DisableWindowsSettingSyncUserOverride` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-f13a9af9d93b5a7a` | Desactivar la limpieza automática de archivos | `HKLM\Software\Policies\Microsoft\Windows\StorageSense` → `AllowStorageSenseGlobal` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-475f1874f8e875e4` | Desactivar el historial del portapapeles | `HKLM\Software\Policies\Microsoft\Windows\System` → `AllowClipboardHistory` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-e3b3b234e3f83d5b` | Desactivar el portapapeles compartido entre equipos | `HKLM\Software\Policies\Microsoft\Windows\System` → `AllowCrossDeviceClipboard` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-e231fd8e29e0a8dc` | Quitar el desenfoque del fondo al iniciar sesión | `HKLM\Software\Policies\Microsoft\Windows\System` → `DisableAcrylicBackgroundOnLogon` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-d8b2ab34f205ee50` | Ocultar los avisos en la pantalla de bloqueo | `HKLM\Software\Policies\Microsoft\Windows\System` → `DisableLockScreenAppNotifications` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-ceb8fa2e35e44d50` | Desactivar el registro de actividades | `HKLM\Software\Policies\Microsoft\Windows\System` → `EnableActivityFeed` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-60aeceefe1504eb9` | Desactivar la continuidad de tareas entre equipos | `HKLM\Software\Policies\Microsoft\Windows\System` → `EnableCdp` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-05e3d6f8e19039f5` | Bloquear la vinculación con un teléfono | `HKLM\Software\Policies\Microsoft\Windows\System` → `EnableMmx` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-776b6154624c9da1` | Bloquear el guardado de actividades | `HKLM\Software\Policies\Microsoft\Windows\System` → `PublishUserActivities` | REG_DWORD `0` | 6 | cambio | bajo |
| `reg-ee74a035540129e1` | Desactivar el registro de directivas aplicadas | `HKLM\Software\Policies\Microsoft\Windows\System` → `RSoPLogging` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-2d1db6f8357b0c4a` | Bloquear la subida de actividades a la nube | `HKLM\Software\Policies\Microsoft\Windows\System` → `UploadUserActivities` | REG_DWORD `0` | 5 | cambio | bajo |
| `reg-c16131829ef0a630` | Bloquear el envío de muestras de escritura a mano | `HKLM\Software\Policies\Microsoft\Windows\TabletPC` → `PreventHandwritingDataSharing` | REG_DWORD `1` | 5 | relacionado | bajo |
| `reg-2c95f2e29a0cbcb0` | Bloquear el encendido por mantenimiento automático | `HKLM\Software\Policies\Microsoft\Windows\Task Scheduler\Maintenance` → `WakeUp` | REG_DWORD `0` | 1 | cambio | bajo |
| `reg-2e635cf451e6b2dd` | Desactivar Conectar ahora de Windows | `HKLM\Software\Policies\Microsoft\Windows\WCN\Registrars` → `EnableRegistrars` | REG_DWORD `0` | 1 | cambio | medio |
| `reg-77ee773b0e747be4` | Bloquear los asistentes de Conectar ahora | `HKLM\Software\Policies\Microsoft\Windows\WCN\UI` → `DisableWcnUi` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-f74956629eda4d99` | Desactivar los informes de errores | `HKLM\Software\Policies\Microsoft\Windows\Windows Error Reporting` → `Disabled` | REG_DWORD `1` | 5 | cambio | medio |
| `reg-ae687143c0090ae4` | Limitar los informes de errores a los datos básicos | `HKLM\Software\Policies\Microsoft\Windows\Windows Error Reporting` → `DontSendAdditionalData` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-5fa0b7dc5a5cbc29` | Desactivar la búsqueda en tus cuentas de la nube | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AllowCloudSearch` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-095c19f5c479fb2c` | Bloquear el uso de tu ubicación en la búsqueda | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AllowSearchToUseLocation` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-5aafa655c83e8d9a` | Quitar las imágenes y efemérides del buscador | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `EnableDynamicContentInWSB` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-5e5e3f4215f696db` | Pausar la indización de archivos con batería | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `PreventIndexOnBattery` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-43820ae7fe04bca8` | Bloquear las búsquedas de otros equipos en este | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `PreventRemoteQueries` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-e94692350529ed48` | Desactivar Recall | `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableAIDataAnalysis` | REG_DWORD `1` | 6 | cambio | alto |
| `reg-4ef170d5a87eb506` | Desactivar Click to Do | `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableClickToDo` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-cab370b7ecf69f9b` | Quitar Copilot con la directiva de Microsoft | `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `RemoveMicrosoftCopilotApp` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-37280bc4fa321d1c` | Bloquear todas las funciones de Windows Update | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `DisableWindowsUpdateAccess` | REG_DWORD `1` | 0 | cambio | alto |
| `reg-288f6da39217a633` | Bloquear los servidores de Windows Update en internet | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `DoNotConnectToWindowsUpdateInternetLocations` | REG_DWORD `1` | 0 | cambio | alto |
| `reg-a741663b4ba77bc6` | Bloquear los controladores en las actualizaciones | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `ExcludeWUDriversInQualityUpdate` | REG_DWORD `1` | 4 | cambio | alto |
| `reg-21ef687c5e221547` | Bloquear la búsqueda manual de actualizaciones | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `SetDisableUXWUAccess` | REG_DWORD `1` | 0 | cambio | alto |
| `reg-a2a20d192f6f5b20` | Usar una dirección alternativa vacía para descargar | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `UpdateServiceUrlAlternate` | REG_SZ ` ` | 0 | cambio | alto |
| `reg-ad3fe829067cef95` | Usar una dirección vacía para buscar actualizaciones | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `WUServer` | REG_SZ ` ` | 0 | cambio | alto |
| `reg-45f3c221e24a8406` | Usar una dirección vacía para informar el estado | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `WUStatusServer` | REG_SZ ` ` | 0 | cambio | alto |
| `reg-37d4c26805a836f4` | Desactivar las actualizaciones automáticas | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate\AU` → `NoAutoUpdate` | REG_DWORD `1` | 1 | cambio | alto |
| `reg-496221d4e6ef1576` | Usar el servidor propio en lugar del de Microsoft | `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate\AU` → `UseWUServer` | REG_DWORD `1` | 0 | cambio | alto |
| `reg-feea336961ab030a` | Desactivar la actualización automática de la Tienda | `HKLM\Software\Policies\Microsoft\WindowsStore` → `AutoDownload` | REG_DWORD `2` | 2 | cambio | alto |
| `reg-6531ccf65cf0042e` | Quitar la IA del Bloc de notas | `HKLM\Software\Policies\WindowsNotepad` → `DisableAIFeatures` | REG_DWORD `1` | 5 | cambio | bajo |
| `reg-0d0f1c76095f5230` | Guardar solo un archivo chico cuando Windows se cae | `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl` → `CrashDumpEnabled` | REG_DWORD `3` | 2 | cambio | medio |
| `reg-f35bbf4d7a7bd9ac` | Ocultar la carita de la pantalla de error | `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl` → `DisableEmoticon` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-30b60167a836dd4f` | Mostrar los códigos en la pantalla de error | `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl` → `DisplayParameters` | REG_DWORD `1` | 4 | sin respaldo | bajo |
| `reg-5f6e8b5cb101a615` | Permitir rutas de más de 260 caracteres | `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem` → `LongPathsEnabled` | REG_DWORD `1` | 5 | cambio | medio |
| `reg-ed6504dd3cbeb621` | Activar la programación de GPU por hardware | `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers` → `HwSchMode` | REG_DWORD `2` | 3 | sin respaldo | medio |
| `reg-89a9f642c868bf73` | Bloquear el acceso anónimo a la lista de cuentas y carpetas | `HKLM\SYSTEM\CurrentControlSet\Control\Lsa` → `RestrictAnonymous` | REG_DWORD `1` | 2 | relacionado | medio |
| `reg-854b6c62227ca30e` | Quitar el freno a los programas en segundo plano | `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling` → `PowerThrottlingOff` | REG_DWORD `1` | 4 | cambio | medio |
| `reg-fd26b227c143059e` | Bloquear el control del equipo por Asistencia remota | `HKLM\SYSTEM\CurrentControlSet\Control\Remote Assistance` → `fAllowFullControl` | REG_DWORD `0` | 2 | sin respaldo | medio |
| `reg-c620b4be7e6fcb3f` | Bloquear las invitaciones de Asistencia remota | `HKLM\SYSTEM\CurrentControlSet\Control\Remote Assistance` → `fAllowToGetHelp` | REG_DWORD `0` | 3 | sin respaldo | medio |
| `reg-f32a7efa5baae36c` | Bloquear los programas que instala la placa madre | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager` → `DisableWpbtExecution` | REG_DWORD `1` | 3 | sin respaldo | medio |
| `reg-c1fc36b0f31d859c` | Desactivar el inicio rápido | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power` → `HiberbootEnabled` | REG_DWORD `0` | 4 | sin respaldo | medio |
| `reg-45d2d1b322dc6023` | Usar la hora universal en el reloj del equipo | `HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation` → `RealTimeIsUniversal` | REG_DWORD `1` | 2 | sin respaldo | medio |

## Excluidos (P-24)

Grupos ya decididos por completo: Copilot, Recall e IA, Widgets, Sugerencias y publicidad, Búsqueda, Barra de juegos y grabación, Diagnóstico y telemetría, Explorador de archivos, Menú Inicio, Barra de tareas, Sincronización y cuenta, Permisos de las aplicaciones, Voz y escritura, Microsoft Defender y seguridad de Windows, Edge, Windows Update y controladores, Red, Impresoras y asistencia remota, Juegos y rendimiento, Energía, Escritorio y ventanas, Pantalla de bloqueo e inicio de sesión, Notificaciones, Colores y fondo, Sin clasificar, Ubicación y sensores, Reproductor multimedia y sonido, Espacio de almacenamiento, Accesibilidad, Configuración y panel de control, Mouse y teclado. Cada valor de esos grupos está en el
catálogo o en esta sección.

| Motivo | Valores |
|---|--:|
| Una sola fuente, sin el cambio exacto en Microsoft | 624 |
| Toca una protección de Windows y no consta que la mejore (P-31) | 148 |
| Windows 11 lo ignora | 67 |
| Repetido | 50 |
| Sin efecto propio | 39 |
| Las fuentes se contradicen | 37 |
| Debilita la seguridad (P-31) | 19 |
| Otra edición de Windows | 16 |
| No se sabe qué hace | 8 |
| Solo con cuenta de trabajo o equipo administrado | 7 |
| No se puede expresar como una opción | 6 |
| Es de otro programa, no de Windows | 6 |
| Duda sobre la seguridad (P-31) | 4 |
| Se decide en otra tanda | 2 |
| Windows no deja escribirla | 1 |

| Valor | Datos que ponen las fuentes | Motivo |
|---|---|---|
| `HKCU\Control Panel\Accessibility` → `DynamicScrollbars` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility` → `Sound on Activation` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility` → `Warning Sounds` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\AudioDescription` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\Blind Access` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\HighContrast` → `Flags` | `REG_SZ 0` (1); `REG_SZ 4194` (1) | Las fuentes se contradicen |
| `HKCU\Control Panel\Accessibility\Keyboard Preference` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\Keyboard Response` → `Flags` | `REG_SZ 122` (2); `REG_DWORD 122` (1); `REG_SZ 0` (1) | Las fuentes se contradicen: Las fuentes difieren, y el valor junta varias banderas: escribirlo entero cambia la ayuda de teclado a quien la necesita. |
| `HKCU\Control Panel\Accessibility\MouseKeys` → `Flags` | `REG_SZ 0` (1); `REG_SZ 186` (1) | Las fuentes se contradicen |
| `HKCU\Control Panel\Accessibility\MouseKeys` → `MaximumSpeed` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\MouseKeys` → `TimeToMaximumSpeed` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\On` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\ShowSounds` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\SlateLaunch` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\SlateLaunch` → `LaunchAT` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\SoundSentry` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\SoundSentry` → `WindowsEffect` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\StickyKeys` → `Flags` | `REG_SZ 506` (5); `REG_DWORD 506` (2); `REG_DWORD 58` (1); `REG_SZ 0` (1) | Las fuentes se contradicen: Las fuentes difieren en el tipo (REG_DWORD y REG_SZ) y el valor junta varias banderas: escribirlo entero apaga Teclas especiales a quien las necesita. |
| `HKCU\Control Panel\Accessibility\TimeOut` → `Flags` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Accessibility\ToggleKeys` → `Flags` | `REG_SZ 58` (2); `REG_DWORD 58` (1); `REG_SZ 0` (1) | Las fuentes se contradicen: Las fuentes difieren, y el valor junta varias banderas: escribirlo entero cambia la ayuda de teclado a quien la necesita. |
| `HKCU\Control Panel\Cursors` → `ContactVisualization` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Cursors` → `GestureVisualization` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Desktop` → `ActiveWndTrkTimeout` | `REG_DWORD 10` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Desktop` → `DockMoving` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Desktop` → `FontSmoothing` | `REG_SZ 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Desktop` → `HungAppTimeout` | `REG_SZ 2000` (2); `REG_SZ 1000` (1); `REG_SZ 4000` (1) | Las fuentes se contradicen: Las fuentes ponen tiempos distintos y Microsoft no recomienda ninguno. |
| `HKCU\Control Panel\Desktop` → `LowLevelHooksTimeout` | `REG_SZ 1000` (2); `REG_DWORD 4096` (1) | Las fuentes se contradicen: Las fuentes ponen tiempos distintos y Microsoft no recomienda ninguno. |
| `HKCU\Control Panel\Desktop` → `MenuShowDelay` | `REG_SZ 0` (4); `REG_SZ 10` (1); `REG_SZ 200` (1) | Las fuentes se contradicen: Las fuentes ponen tiempos distintos y Microsoft no recomienda ninguno. |
| `HKCU\Control Panel\Desktop` → `UserPreferencesMask` | `REG_BINARY 9012078010000000` (1); `REG_SZ ([byte[]](0x9e,` (1) | Las fuentes se contradicen |
| `HKCU\Control Panel\Desktop` → `WaitToKillAppTimeOut` | `REG_SZ 2000` (3); `REG_SZ 5000` (1) | Las fuentes se contradicen: Las fuentes ponen tiempos distintos y Microsoft no recomienda ninguno. |
| `HKCU\Control Panel\Desktop` → `WaitToKillServiceTimeout` | `REG_DWORD 8192` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Keyboard` → `InitialKeyboardIndicators` | `REG_SZ 0` (1); `REG_SZ 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Keyboard` → `KeyboardDelay` | `REG_SZ 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Mouse` → `MouseHoverTime` | `REG_SZ 0` (1); `REG_SZ 20` (1) | Las fuentes se contradicen |
| `HKCU\Control Panel\Mouse` → `MouseSensitivity` | `REG_DWORD 10` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Mouse` → `MouseThreshold1` | `REG_SZ 0` (5); `REG_DWORD 0` (1); `REG_SZ 6` (1) | Sin efecto propio: Con MouseSpeed en 0 no hay aceleración y Windows no usa los umbrales (Microsoft, mouse_event). |
| `HKCU\Control Panel\Mouse` → `MouseThreshold2` | `REG_SZ 0` (5); `REG_DWORD 0` (1); `REG_SZ 10` (1) | Sin efecto propio: Con MouseSpeed en 0 no hay aceleración y Windows no usa los umbrales (Microsoft, mouse_event). |
| `HKCU\Control Panel\Mouse` → `SmoothMouseXCurve` | `REG_SZ ([byte[]](0x00,` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Mouse` → `SmoothMouseYCurve` | `REG_SZ ([byte[]](0x00,` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Quick Actions\Control Center\QuickActionsStateCapture` → `Toggles` | `REG_SZ Toggles,Microsoft.QuickAction…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Control Panel\Sound` → `Beep` | `REG_SZ no` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Environment` → `OneDrive` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Printers\Defaults` → `NetID` | `REG_SZ {00000000    }` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Clipboard` → `CloudClipboardAutomaticUpload` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Clipboard` → `EnableClipboardHistory` | `REG_DWORD 0` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\DirectX\UserGpuPreferences` → `C:\Windows\explorer.exe` | `REG_SZ GpuPreference=2;` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Ease of Access` → `selfscan` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Ease of Access` → `selfvoice` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Edge\SmartScreenEnabled` → `` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Edge\SmartScreenPuaEnabled` → `` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\GameBar` → `AllowAutoGameMode` | `REG_DWORD 1` (2); `REG_DWORD 0` (1) | Sin efecto propio: Nombre anterior del Modo de juego: el que documenta Microsoft es AutoGameModeEnabled. |
| `HKCU\SOFTWARE\Microsoft\GameBar` → `GamePanelStartupTipIndex` | `REG_DWORD 3` (1); `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Input\Settings` → `EnableHwkbAutocorrection` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Input\Settings` → `EnableHwkbTextPrediction` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Input\Settings` → `MultilingualEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Input\TIPC` → `Enabled` | `REG_DWORD 0` (8) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Lighting` → `ControlledByForegroundApp` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\MediaPlayer\Preferences` → `AcceptedPrivacyStatement` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Multimedia\Audio\DeviceCpl` → `ShowDisconnectedDevices` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Multimedia\Audio\DeviceCpl` → `ShowHiddenDevices` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Narrator\NoRoam` → `OnlineServicesEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Narrator\NoRoam` → `WinEnterLaunchEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Narrator\QuickStart` → `SkipQuickStart` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\PolicyManager\default\Connectivity\DisableCrossDeviceResume` → `Value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Shell\USB` → `NotifyOnUsbErrors` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Shell\USB` → `NotifyOnWeakCharger` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Speech_OneCore\Preferences` → `ModelDownloadAllowed` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Speech_OneCore\Preferences` → `VoiceActivationEnableAboveLockscreen` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Speech_OneCore\Preferences` → `VoiceActivationOn` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Speech_OneCore\Settings\VoiceActivation\UserPreferenceForAllApps` → `AgentActivationEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Speech_OneCore\Settings\VoiceActivation\UserPreferenceForAllApps` → `AgentActivationOnLockScreenEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableAutoShiftEngage` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableInkingWithTouch` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableKeyAudioFeedback` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Terminal Server Client` → `RdpLaunchConsentAccepted` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\VSCommon\16.0\IntelliCode` → `DisableRemoteAnalysis` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\VSCommon\17.0\IntelliCode` → `DisableRemoteAnalysis` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Sensor\Permissions\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}` → `SensorPermissionState` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Winlogon` → `RestartApps` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows Script\Settings` → `AmsiEnable` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows Security Health\State` → `AccountProtection_MicrosoftAccount_Disconnected` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Id` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\AppHost` → `EnableWebContentEvaluation` | `REG_DWORD 0` (4) | Debilita la seguridad (P-31): Apaga SmartScreen para las aplicaciones de la tienda, o deja pasar sus avisos. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\AppHost` → `PreventOverride` | `REG_DWORD 0` (2) | Debilita la seguridad (P-31): Apaga SmartScreen para las aplicaciones de la tienda, o deja pasar sus avisos. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost\EnableWebContentEvaluation` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Applets\Regedit` → `LastKey` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\bluetooth` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\bluetoothSync` → `Value` | `REG_SZ Deny` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\cellularData` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\contacts` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\email` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\gazeInput` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location` → `ShowGlobalPrompts` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone` → `Value` | `REG_SZ Allow` (1); `REG_SZ Deny` (1) | Las fuentes se contradicen |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\phoneCall` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\phoneCallHistory` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userNotificationListener` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam` → `Value` | `REG_SZ Allow` (1); `REG_SZ Deny` (1) | Las fuentes se contradicen |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP` → `CdpSessionUserAuthzPolicy` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP` → `EnablePromotionalAppsForShare` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP` → `RomeSdkChannelUserAuthzPolicy` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP\SettingsPage` → `BluetoothLastDisabledNearShare` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `ContentDeliveryAllowed` | `REG_DWORD 0` (5) | No se sabe qué hace: Ni las fuentes ni Microsoft permiten saber qué apaga exactamente. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `DisableTailoredExperiencesWithDiagnosticData` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `DisableWindowsSpotlightFeatures` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `PreInstalledAppsEverEnabled` | `REG_DWORD 0` (5) | Sin efecto propio: Es una marca que Windows anota, no un ajuste. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `RemediationRequired` | `REG_DWORD 0` (2) | Sin efecto propio: Es una marca que Windows anota, no un ajuste. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `RotatingLockScreenEnabled` | `REG_DWORD 0` (4) | Se decide en otra tanda: Cambia la imagen de la pantalla de bloqueo: se decide con ese grupo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SlideshowEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-202914Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-280810Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-280811Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-280815Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-314559Enabled` | `REG_DWORD 0` (2) | No se sabe qué hace: Ni las fuentes ni Microsoft permiten saber qué apaga exactamente. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-314563Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338388Enabled` | `REG_DWORD 0` (5) | Windows 11 lo ignora: Pertenece al menú Inicio o a la búsqueda de Windows 10. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-353698Enabled` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Pertenece al menú Inicio o a la búsqueda de Windows 10. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-88000326Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContentEnabled` | `REG_DWORD 0` (4) | No se sabe qué hace: Ni las fuentes ni Microsoft permiten saber qué apaga exactamente. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SystemPaneSuggestionsEnabled` | `REG_DWORD 0` (6); `REG_DWORD 1` (1) | Windows 11 lo ignora: Pertenece al menú Inicio o a la búsqueda de Windows 10. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\Context\CloudExperienceHostIntent\Wireless` → `ScoobeCheckCompleted` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration` → `IsOneDriveResumeAllowed` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\DeliveryOptimization` → `SystemSettingsDownloadMode` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\DeviceAccess\Global\LooselyCoupled` → `InitialAppValue` | `REG_SZ Unspecified` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\DeviceAccess\Global\LooselyCoupled` → `Type` | `REG_SZ LooselyCoupled` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\DeviceAccess\Global\LooselyCoupled` → `Value` | `REG_SZ Deny` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack` → `ShowedToastAtLevel` | `REG_DWORD 1` (2) | Sin efecto propio: No cambia qué se manda: bloquea la pantalla de Configuración, marca un aviso como visto o depende de otro valor. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer` → `EnableAutoTray` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer` → `link` | `REG_BINARY 00000000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer` → `NoPreviousVersionsPage` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer` → `ShowCloudFilesInQuickAccess` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `CopilotPWAPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `HideDrivesWithNoMedia` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `HideMergeConflicts` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `IconsOnly` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `IsBatteryPercentageEnabled` | `REG_DWORD 1` (1); `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ListviewAlphaSelect` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ListviewShadow` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `MMTaskbarEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `MMTaskbarGlomLevel` | `REG_DWORD 0` (1); `REG_DWORD 1` (1); `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `MMTaskbarMode` | `REG_DWORD 0` (1); `REG_DWORD 1` (1); `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `MultiTaskingAltTabFilter` | `REG_DWORD 3` (2); `REG_DWORD 0` (1); `REG_DWORD 1` (1); `REG_DWORD 2` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `NavPaneExpandToCurrentFolder` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `PersistBrowsers` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `RecallPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowClockInNotificationCenter` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowCopilotButton` | `REG_DWORD 0` (4) | Windows 11 lo ignora: Mostraba el botón del panel Copilot, reemplazado por una aplicación común que se desancla como cualquier otra. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowCopilotNudges` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowInfoTip` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowSecondsInSystemClock` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowTypeOverlay` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarAppsVisibleInTabletMode` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarAutoHideInTabletMode` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarCompanion` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarDa` | `REG_DWORD 0` (5) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarGlomLevel` | `REG_DWORD 0` (2); `REG_DWORD 1` (1); `REG_DWORD 2` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia: combinar siempre los botones. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarLocation` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarMn` | `REG_DWORD 0` (7) | Windows 11 lo ignora: Es del menú Inicio de Windows 7 y 10, o del botón Chat que Windows 11 ya no tiene y Microsoft marca obsoleto. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarSi` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarSmallIcons` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `UseCompactMode` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoComplete` → `Append Completion` | `REG_SZ yes` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoComplete` → `AutoSuggest` | `REG_SZ yes` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState` → `FullPath` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ControlPanel` → `AllItemsIconView` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ControlPanel` → `StartupPage` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` → `{20D04FE0-3AEA-1069-A2D8-08002B30309D}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MultiTaskingView\AllUpView` → `Enabled` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates` → `ShortcutNameTemplate` | `REG_SZ "%s.lnk"` (1); `REG_SZ %s.lnk` (1) | Las fuentes se contradicen |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize` → `WaitForIdleState` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband` → `FavoritesVersion` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband\AuxilliaryPins` → `CopilotPWAPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband\AuxilliaryPins` → `MailPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects` → `VisualFXSetting` | `REG_DWORD 3` (3); `REG_DWORD 0` (1); `REG_DWORD 2` (1) | Las fuentes se contradicen: Tres fuentes piden el modo personalizado, que solo tiene sentido con otros valores; otras dos, modos distintos. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` → `AudioCaptureEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` → `CursorCaptureEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Holographic` → `FirstRunSucceeded` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell` → `ConvertibleSlateModePromptPreference` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell` → `SignInMode` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell` → `TabletMode` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\LocationAndSensors` → `LocationEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Mobility` → `CrossDeviceEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Mobility` → `OptedIn` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings` → `AutoOpenCopilotLargeScreens` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Sophia` → `ShowBanner,` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.ActionCenter.SmartOptOut` → `Enable` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.BackupReminder` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Attachments` → `SaveZoneInformation` | `REG_DWORD 1` (2) | Debilita la seguridad (P-31): Quita la marca de los archivos bajados de internet o deja de pasarlos por el antivirus. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `HideSCAMeetNow` | `REG_DWORD 1` (3) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoDriveTypeAutoRun` | `REG_DWORD 255` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoInternetOpenWith` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoOnlinePrintsWizard` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoPublishingWizard` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoWebServices` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `SettingsPageVisibility` | `REG_SZ hide:home` (1); `REG_SZ show:home` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\TabletPC` → `PreventHandwritingDataSharing` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search` → `AllowSearchToUseLocation` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search` → `BackgroundAppGlobalToggle` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `DeviceHistoryEnabled` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Pertenece al menú Inicio o a la búsqueda de Windows 10. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search` → `DisableSearchBoxSuggestions` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `HistoryViewEnabled` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Pertenece al menú Inicio o a la búsqueda de Windows 10. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarModeCache` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search` → `VoiceShortcut` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `IsAADCloudSearchEnabled` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `IsDeviceSearchHistoryEnabled` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Las fuentes se contradicen: Unas fuentes ponen 0 y otra 1, y Microsoft no lo documenta. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `IsDynamicSearchBoxEnabled` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `IsMSACloudSearchEnabled` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `IsStoreSuggestionsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `IsWebSuggestionsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings` → `SafeSearchMode` | `REG_DWORD 0` (2) | Debilita la seguridad (P-31): Apaga el filtro de contenido para adultos de la búsqueda. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync` → `BackupPolicy` | `REG_DWORD 60` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync` → `DeviceMetadataUploaded` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync` → `PriorLogons` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync` → `SyncPolicy` | `REG_DWORD 5` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Accessibility` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync\Groups\BrowserSettings` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Credentials` → `Enabled` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Personalization` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Windows` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Start` → `RightCompanionToggledOpen` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Start` → `ShowFrequentList` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Start` → `ShowRecentList` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `01` | `REG_DWORD 0` (2); `REG_DWORD 1` (2) | Las fuentes se contradicen: Dos fuentes activan la limpieza automática y otras dos la apagan. La opción publicada usa la directiva de Microsoft. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `02` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `04` | `REG_DWORD 1` (2) | Las fuentes se contradicen: Dos fuentes activan la limpieza automática y otras dos la apagan. La opción publicada usa la directiva de Microsoft. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `08` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `1024` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `128` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `2048` | `REG_DWORD 30` (2) | Las fuentes se contradicen: Dos fuentes activan la limpieza automática y otras dos la apagan. La opción publicada usa la directiva de Microsoft. |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `256` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy` → `32` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes` → `ThemeChangesDesktopIcons` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes` → `ThemeChangesMousePointers` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `ColorPrevalence` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\DWM` → `AlwaysHibernateThumbnails` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Microsoft\Windows\DWM` → `ColorPrevalence` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\Shell\ClickToDo` → `DisableClickToDo` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\Shell\Copilot\BingChat` → `IsUserEligible` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Assistance\Client\1.0` → `NoExplicitFeedback` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es del centro de ayuda de Windows Vista y 7, que Windows 11 no tiene. |
| `HKCU\Software\Policies\Microsoft\Assistance\Client\1.0` → `NoImplicitFeedback` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es del centro de ayuda de Windows Vista y 7, que Windows 11 no tiene. |
| `HKCU\Software\Policies\Microsoft\Assistance\Client\1.0` → `NoOnlineAssist` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es del centro de ayuda de Windows Vista y 7, que Windows 11 no tiene. |
| `HKCU\Software\Policies\Microsoft\Edge` → `HubsSidebarEnabled` | `REG_DWORD 0` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\SOFTWARE\Policies\Microsoft\Edge` → `MetricsReportingEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Policies\Microsoft\Edge` → `PersonalizationReportingEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Policies\Microsoft\Edge` → `SpotlightExperiencesAndRecommendationsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Policies\Microsoft\Edge` → `UserFeedbackAllowed` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Policies\Microsoft\InputPersonalization` → `AllowInputPersonalization` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Policies\Microsoft\Power\PowerSettings\f15576e8-98b7-4186-b944-eafa664402d9` → `ACSettingIndex` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\SOFTWARE\Policies\Microsoft\PreviousVersions` → `DisableLocalPage` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows` → `DisableSearchBoxSuggestions` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows NT\CurrentVersion\Software Protection Platform` → `NoGenTicket` | `REG_DWORD 1` (1) | Sin efecto propio: Solo alcanza a equipos activados con KMS, que es de empresas. |
| `HKCU\Software\Policies\Microsoft\Windows NT\Printers` → `DisableHTTPPrinting` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows NT\Printers` → `DisableWebPnPDownload` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `ConfigureWindowsSpotlight` | `REG_DWORD 2` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableSpotlightCollectionOnDesktop` | `REG_DWORD 1` (1); `eliminar_valor` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableTailoredExperiencesWithDiagnosticData` | `REG_DWORD 1` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightFeatures` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightOnActionCenter` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightOnSettings` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightWindowsWelcomeExperience` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `IncludeEnterpriseSpotlight` | `REG_DWORD 0` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications` → `NoTileApplicationNotification` | `REG_DWORD 1` (2); `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 7, o es de los mosaicos de Inicio, que Windows 11 no tiene. |
| `HKCU\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications` → `NoToastApplicationNotification` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows\DataCollection` → `AllowTelemetry` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Repetido: Hace lo mismo que la directiva de AllowTelemetry que ya está. Las fuentes que ponen 0 piden un nivel que Microsoft admite solo en Enterprise, Education y Server. |
| `HKCU\Software\Policies\Microsoft\Windows\EdgeUI` → `DisableMFUTracking` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Las plantillas de Microsoft la limitan a Windows 8 y 8.1. |
| `HKCU\Software\Policies\Microsoft\Windows\EdgeUI` → `DisableRecentApps` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Las plantillas de Microsoft la limitan a Windows 8 y 8.1. |
| `HKCU\Software\Policies\Microsoft\Windows\EdgeUI` → `TurnOffBackstack` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Las plantillas de Microsoft la limitan a Windows 8 y 8.1. |
| `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `HidePeopleBar` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `HideRecommendedSection` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `HideSCAMeetNow` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `NoAutoTrayNotify` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows\Explorer,` → `DisableNotificationCenter` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows\TabletPC` → `PreventHandwritingDataSharing` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\Windows Error Reporting` → `Disabled` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableAIDataAnalysis` | `REG_DWORD 1` (3) | Repetido: Es la misma función que apaga DisableAIDataAnalysis en todo el equipo; AllowRecallEnablement además desinstala el componente. |
| `HKCU\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableClickToDo` | `REG_DWORD 1` (2); `eliminar_valor` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\WindowsCopilot` → `TurnOffWindowsCopilot` | `REG_DWORD 1` (5) | Windows 11 lo ignora: Era para el panel Copilot. Microsoft la marca obsoleta y dice que no rige para la aplicación Copilot actual (policy-csp-windowsai). |
| `HKCU\Software\Policies\Microsoft\WindowsMediaPlayer` → `PreventRadioPresetsRetrieval` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKCU\Software\Winaero.com\Winaero Tweaker\Changes` → `pageContextMenuSelectionLimit` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `GameDVR_DSEBehavior` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `GameDVR_DXGIHonorFSEWindowsCompatible` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Las fuentes se contradicen: Unas fuentes ponen 0 y otra 1, y Microsoft no lo documenta. |
| `HKCU\System\GameConfigStore` → `GameDVR_EFSEFeatureFlags` | `REG_DWORD 0` (2) | Las fuentes se contradicen: Solo sirve junto con otros valores de GameConfigStore en los que las fuentes se contradicen. |
| `HKCU\System\GameConfigStore` → `GameDVR_FSEBehavior` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `GameDVR_FSEBehaviorMode` | `REG_DWORD 2` (6) | Las fuentes se contradicen: Solo sirve junto con otros valores de GameConfigStore en los que las fuentes se contradicen. |
| `HKCU\System\GameConfigStore` → `GameDVR_HonorUserFSEBehaviorMode` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Las fuentes se contradicen: Unas fuentes ponen 0 y otra 1, y Microsoft no lo documenta. |
| `HKCU\System\GameConfigStore` → `Win32_AutoGameModeDefaultProfile` | `REG_BINARY 0100010000000000000000000…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `Win32_GameModeRelatedProcesses` | `REG_BINARY 0100000000000000000000000…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\ClickToRun\OverRide` → `DisableLogManagement` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Clipboard` → `EnableClipboardHistory` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\EdgeUpdate` → `DoNotUpdateToEdgeWithChromium` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\SOFTWARE\Microsoft\FTH` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Input\Settings` → `EnableHwkbAutocorrection` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Input\Settings` → `EnableHwkbTextPrediction` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Input\Settings` → `InsightsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Input\Settings` → `MultilingualEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Input\TIPC` → `Enabled` | `REG_DWORD 0` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Bluetooth` → `AllowAdvertising` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Education` → `IsEducationEnvironment` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderDocuments` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderDocuments_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderDownloads` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderDownloads_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderFileExplorer` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderFileExplorer_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderMusic` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderMusic_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderNetwork` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderNetwork_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderPersonalFolder` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderPersonalFolder_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderPictures` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderPictures_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderSettings` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderSettings_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderVideos` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `AllowPinnedFolderVideos_ProviderSet` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `ConfigureStartPins` | `REG_SZ {"pinnedList": [{}]}` (1); `REG_SZ {"pinnedList":[{"packagedAppI…` (1); `eliminar_valor` (1) | Las fuentes se contradicen |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start` → `HideRecommendedSection` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Stickers` → `EnableStickers` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\System` → `AllowExperimentation` | `REG_DWORD 0` (2) | Sin efecto propio: Es la copia interna de las directivas de administración, no el ajuste. |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Update` → `ExcludeWUDriversInQualityUpdate` | `REG_DWORD 1` (2) | Repetido: Hace lo mismo que las dos directivas de controladores del grupo «Desactivar Windows Update» (P-39), que Microsoft documenta. |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR` → `value` | `REG_DWORD 0` (3); `REG_DWORD 1` (1) | Sin efecto propio: Es una copia interna de las directivas: la vía que documenta Microsoft es AllowGameDVR en Policies. |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Connectivity\AllowBluetooth` → `value` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Connectivity\DisableCrossDeviceResume` → `value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\System\AllowExperimentation` → `value` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\System\AllowTelemetry` → `value` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update` → `ExcludeWUDriversInQualityUpdate` | `REG_DWORD 1` (2) | Repetido: Hace lo mismo que las dos directivas de controladores del grupo «Desactivar Windows Update» (P-39), que Microsoft documenta. |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ConfigureDeadlineForFeatureUpdates` → `value` | `REG_DWORD 30` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ConfigureDeadlineForQualityUpdates` → `value` | `REG_DWORD 30` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\DeferFeatureUpdatesPeriodInDays` → `value` | `REG_DWORD 365` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\DeferQualityUpdatesPeriodInDays` → `value` | `REG_DWORD 30` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ExcludeWUDriversInQualityUpdate` → `value` | `REG_DWORD 1` (2) | Repetido: Hace lo mismo que las dos directivas de controladores del grupo «Desactivar Windows Update» (P-39), que Microsoft documenta. |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\Pause` → `value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\PauseFeatureUpdates` → `value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\PauseQualityUpdates` → `value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\RequireDeferUpdate` → `value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\RequireDeferUpgrade` → `value` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowWiFiHotSpotReporting` → `value` | `REG_DWORD 0` (3) | Sin efecto propio: Es la plantilla interna de las directivas de administración, no el ajuste. |
| `HKLM\SOFTWARE\Microsoft\Settings\FindMyDevice` → `LocationSyncEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Speech_OneCore\Preferences` → `VoiceActivationDefaultOn` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Speech_OneCore\Preferences` → `VoiceActivationEnableAboveLockscreen` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\SQMClient` → `UploadDisableFlag` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\SQMClient\Windows` → `CEIPEnable` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableAutocorrection` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableDoubleTapSpace` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\TabletTip\1.7` → `EnablePredictionSpaceInsertion` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableSpellchecking` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\TabletTip\1.7` → `EnableTextPrediction` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\VSCommon\14.0\SQM` → `OptIn` | `REG_DWORD 0` (2) | Es de otro programa, no de Windows: Es un ajuste de Visual Studio, no de Windows. |
| `HKLM\SOFTWARE\Microsoft\VSCommon\15.0\SQM` → `OptIn` | `REG_DWORD 0` (2) | Es de otro programa, no de Windows: Es un ajuste de Visual Studio, no de Windows. |
| `HKLM\SOFTWARE\Microsoft\VSCommon\16.0\SQM` → `OptIn` | `REG_DWORD 0` (2) | Es de otro programa, no de Windows: Es un ajuste de Visual Studio, no de Windows. |
| `HKLM\SOFTWARE\Microsoft\WcmSvc\Tethering` → `Hotspot2SignUp` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WcmSvc\Tethering` → `RemoteStartupDisabled` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\features` → `PaidWifi` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\features` → `WiFiSenseOpen` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows Defender` → `IsServiceRunning` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender` → `ProductAppDataPath` | `eliminar_valor` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender` → `ServiceStartStates` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications` → `DisableEnhancedNotifications` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications` → `DisableNotifications` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\CoreService` → `DisableCoreService1DSTelemetry` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\CoreService` → `DisableCoreServiceECSIntegration` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\Features` → `TamperProtection` | `REG_DWORD 4` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\Features` → `TamperProtectionSource` | `REG_DWORD 2` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\MpEngine` → `MpBafsExtendedTimeout` | `REG_DWORD 50` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\MpEngine` → `MpCloudBlockLevel` | `REG_DWORD 2` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Microsoft\Windows Defender\SpyNet` → `DisableBlockAtFirstSeen` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\Spynet` → `SpyNetReporting` | `REG_DWORD 0` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\Spynet` → `SubmitSamplesConsent` | `REG_DWORD 0` (1); `REG_DWORD 2` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows Defender\UX Configuration` → `DisablePrivacyMode` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion` → `EditionSubManufacturer` | `REG_SZ MeetRevision` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion` → `EditionSubstring` | `REG_SZ Revision` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion` → `EditionSubVersion` | `REG_SZ ReviOS` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\sihost.exe\PerfOptions` → `CpuPriorityClass` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\sihost.exe\PerfOptions` → `IoPriority` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\MTCUVC` → `EnableMtcUvc` | `REG_DWORD 0` (1); `REG_DWORD 1` (1); `eliminar_valor` (1) | Las fuentes se contradicen |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` → `AlwaysOn` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` → `NetworkThrottlingIndex` | `REG_DWORD 4294967295` (2); `REG_DWORD 10` (1) | Las fuentes se contradicen: Las fuentes ponen valores distintos y Microsoft no dice cuál conviene. |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` → `NoLazyMode` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `Background Only` | `REG_SZ True` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `Priority` | `REG_DWORD 6` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `Scheduling Category` | `REG_SZ Medium` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `Background Only` | `REG_SZ True` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `Priority` | `REG_DWORD 5` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `Scheduling Category` | `REG_SZ Medium` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Capture` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `Background Only` | `REG_SZ True` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `BackgroundPriority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `Scheduling Category` | `REG_SZ High` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `Background Only` | `REG_SZ True` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `Priority` | `REG_DWORD 4` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `Scheduling Category` | `REG_SZ Medium` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Distribution` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `Background Only` | `REG_SZ False` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `GPU Priority` | `REG_DWORD 8` (2) | Sin efecto propio: Microsoft dice que no se usa, o que con la categoría en High el número no cuenta. |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `Priority` | `REG_DWORD 6` (3) | Sin efecto propio: Microsoft dice que no se usa, o que con la categoría en High el número no cuenta. |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `Scheduling Category` | `REG_SZ High` (3) | Sin efecto propio: Solo alcanza a los juegos que se anotan en esa tarea, y ninguna fuente muestra una mejora medida. |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` → `SFIO Priority` | `REG_SZ High` (3) | Sin efecto propio: Microsoft dice que no se usa, o que con la categoría en High el número no cuenta. |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Low Latency` → `GPU Priority` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Low Latency` → `Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Low Latency` → `Scheduling Category` | `REG_SZ Medium` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Low Latency` → `SFIO Priority` | `REG_SZ High` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `Background Only` | `REG_SZ False` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `BackgroundPriority` | `REG_DWORD 4` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `Priority` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `Scheduling Category` | `REG_SZ Medium` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Playback` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `Background Only` | `REG_SZ False` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `Priority` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `Scheduling Category` | `REG_SZ High` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `Affinity` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `Background Only` | `REG_SZ True` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `Clock Rate` | `REG_DWORD 10000` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `GPU Priority` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `Priority` | `REG_DWORD 5` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `Scheduling Category` | `REG_SZ Medium` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Window Manager` → `SFIO Priority` | `REG_SZ Normal` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance` → `MaintenanceDisabled` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Sensor\Overrides\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}` → `SensorPermissionState` | `REG_DWORD 0` (4) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Sensor\Overrides\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore` → `RPSessionInterval` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore` → `SystemRestorePointCreationFrequency` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore\cfg` → `DiskPercent` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows NT\CurrentVersion\UnattendSettings\SQMClient` → `CEIPEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Virtualization` → `MinVmVersionForCpuBasedMitigations` | `REG_SZ 1.0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon` → `EnableFirstLogonAnimation` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities` → `ApplicationDescription` | `REG_SZ @%ProgramFiles%\Windows Photo…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities` → `ApplicationName` | `REG_SZ @%ProgramFiles%\Windows Photo…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows Search\Gather\Windows\SystemIndex` → `RespectPowerModes` | `REG_DWORD 1` (2) | Windows no deja escribirla: En la máquina virtual, Windows rechazó la escritura como administrador: es una clave protegida. Microsoft no la documenta. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Enabled` | `REG_DWORD 0` (4); `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Id` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost` → `PreventOverride` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\activity` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appDiagnostics` → `Value` | `REG_SZ Deny` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appointments` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\bluetoothSync` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\broadFileSystemAccess` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\chat` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\documentsLibrary` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\generativeAI` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location` → `Value` | `REG_SZ Deny` (4) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone` → `Value` | `REG_SZ Allow` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\picturesLibrary` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\radios` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userAccountInformation` → `Value` | `REG_SZ Deny` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userDataTasks` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\videosLibrary` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam` → `Value` | `REG_SZ Allow` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CPSS\DevicePolicy\AllowTelemetry` → `DefaultValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CPSS\DevicePolicy\TailoredExperiencesWithDiagnosticDataEnabled` → `DefaultValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CPSS\Store\AllowTelemetry` → `Value` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config` → `DODownloadMode` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata` → `DeviceMetadataServiceURL` | `REG_SZ http://127.0.0.1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Device Metadata` → `PreventDeviceMetadataFromNetwork` | `REG_DWORD 1` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack\EventTranscriptKey` → `EnableEventTranscript` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\DriverSearching` → `DriverUpdateWizardWuSearchEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\DriverSearching` → `SearchOrderConfig` | `REG_DWORD 0` (3); `REG_DWORD 3` (1) | Repetido: Hace lo mismo que las dos directivas de controladores del grupo «Desactivar Windows Update» (P-39), que Microsoft documenta. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer` → `AicEnabled` | `REG_SZ Anywhere` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer` → `DisableEdgeDesktopShortcutCreation` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer` → `HubMode` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer` → `SmartScreenEnabled` | `REG_SZ Off` (2); `REG_SZ Warn` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `CheckedValue` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `DefaultValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `HKeyRoot` | `REG_DWORD 2147483649` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `Id` | `REG_DWORD 13` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `RegPath` | `REG_SZ Software\Classes\CLSID\{e8886…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `Text` | `REG_SZ Show Gallery` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `Type` | `REG_SZ checkbox` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `UncheckedValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowGallery` → `ValueName` | `REG_SZ System.IsPinnedToNameSpaceTree` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `CheckedValue` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `DefaultValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `HKeyRoot` | `REG_DWORD 2147483649` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `Id` | `REG_DWORD 13` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `RegPath` | `REG_SZ Software\Classes\CLSID\{f8743…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `Text` | `REG_SZ Show Home` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `Type` | `REG_SZ checkbox` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `UncheckedValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowHome` → `ValueName` | `REG_SZ System.IsPinnedToNameSpaceTree` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `CheckedValue` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `DefaultValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `HKeyRoot` | `REG_DWORD 2147483649` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `Id` | `REG_DWORD 13` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `RegPath` | `REG_SZ Software\Classes\CLSID\{018D5…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `Text` | `REG_SZ Show OneDrive` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `Type` | `REG_SZ checkbox` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `UncheckedValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\NavPane\ShowOneDrive` → `ValueName` | `REG_SZ System.IsPinnedToNameSpaceTree` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ControlPanel\NameSpace\{D15ED2E1-C75B-443c-BD7C-FC03B2F08C17}` → `` | `REG_SZ All Tasks` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{0ddd015d-b06c-45d5-8c4c-f59713854639}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{31C0DD25-9439-4F12-BF41-7FF4EDA38722}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{35286a68-3c57-41a1-bbb1-0eae73d76c95}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{a0c69a99-21c8-4671-8703-7934162fcf1d}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` → `{2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\HomeFolderDesktop\NameSpace\DelegateFolders\{3134ef9c-6b18-4996-ad04-ed5912e00eb5}` → `(Default)` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` → `29` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Thumbnail Cache` → `Autorun` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell` → `UseWin32BatteryFlyout` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell` → `UseWin32TrayClockExperience` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Attachments` → `SaveZoneInformation` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Attachments` → `ScanWithAntiVirus` | `REG_DWORD 1` (2) | Debilita la seguridad (P-31): Quita la marca de los archivos bajados de internet o deja de pasarlos por el antivirus. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\DataCollection` → `AllowTelemetry` | `REG_DWORD 0` (7); `REG_DWORD 1` (3) | Repetido: Hace lo mismo que la directiva de AllowTelemetry que ya está. Las fuentes que ponen 0 piden un nivel que Microsoft admite solo en Enterprise, Education y Server. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection` → `DoNotShowFeedbackNotifications` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection` → `MaxTelemetryAllowed` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `HideSCAMeetNow` | `REG_DWORD 1` (3) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoInstrumentation` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoInternetOpenWith` | `REG_DWORD 1` (3) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoOnlinePrintsWizard` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoPhysicalCameraLED` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoPublishingWizard` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Es de asistentes, botones o tareas de versiones anteriores que Windows 11 no tiene. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoStartMenuMFUprogramsList` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es del menú Inicio de Windows 7 y 10, o del botón Chat que Windows 11 ya no tiene y Microsoft marca obsoleto. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `ConsentPromptBehaviorAdmin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System` → `DisableStartupSound` | `REG_DWORD 1` (1) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 7, o es de los mosaicos de Inicio, que Windows 11 no tiene. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `EnableLinkedConnections` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System` → `MSAOptional` | `REG_DWORD 1` (1) | Solo con cuenta de trabajo o equipo administrado: Solo cambia algo para quien entra con una cuenta de empresa. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `NoConnectedUser` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `PromptOnSecureDesktop` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `ShutdownWithoutLogon` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System\Audit` → `ProcessCreationIncludeCmdLine_Enabled` | `REG_DWORD 1` (1) | Sin efecto propio: Solo cuenta si además se activa una auditoría, y deja las contraseñas escritas en el registro de seguridad. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager` → `MiscPolicyInfo` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager` → `PassedPolicy` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\ReserveManager` → `ShippedWithReserves` | `REG_DWORD 0` (3) | Se decide en otra tanda: El almacenamiento reservado se cambia con un comando de Windows (T-017): el valor solo cuenta al instalar. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{1d27f844-3a1f-4410-85ac-14651078412d}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{7AD84985-87B4-4a16-BE58-8B72A5B390F7}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{b8cdcb65-b1bf-4b42-9428-1dfdb7ee92af}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{BD472F60-27FA-11cf-B8B4-444553540000}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{CB3B0003-8088-4EDE-8769-8B354AB2FF8C}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{D12E3394-DE4B-4777-93E9-DF0AC88F8584}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{e2bf9676-5f8f-435c-97eb-11607a5bedf7}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{EE07CEF5-3441-4CFB-870A-4002C724783A}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell\ShellUIHosts\CrossDeviceResumeHost` → `ProcessPath` | `REG_SZ %SystemRoot%\system32\ShellHo…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\SideBySide\Configuration` → `DisableResetbase` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\SmartGlass` → `UserAuthPolicy` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Sudo` → `Enabled` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\0\Theme0` → `Color` | `REG_DWORD 4279374354` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\0\Theme1` → `Color` | `REG_DWORD 4278190294` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\1\Theme0` → `Color` | `REG_DWORD 4294926889` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\1\Theme1` → `Color` | `REG_DWORD 4282117119` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\2\Theme0` → `Color` | `REG_DWORD 4278229247` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\2\Theme1` → `Color` | `REG_DWORD 4283680768` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\3\Theme0` → `Color` | `REG_DWORD 4294901930` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Accents\3\Theme1` → `Color` | `REG_DWORD 4294967064` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `AppsUseLightTheme` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsStore\WindowsUpdate` → `AutoDownload` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\DevHomeUpdate` → `workCompleted` | `REG_DWORD 1` (3) | Sin efecto propio: Son marcas internas que evitan instalar una aplicación que Windows 11 ya trae o que Microsoft retiró. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\OutlookUpdate` → `workCompleted` | `REG_DWORD 1` (3) | Sin efecto propio: Son marcas internas que evitan instalar una aplicación que Windows 11 ya trae o que Microsoft retiró. |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate` → `workCompleted` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-DeviceSetupManager\Admin` → `Enabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender\Operational` → `Enabled` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender\WHC` → `Enabled` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Microsoft\Windows\DriverSearching` → `DriverUpdateWizardWuSearchEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\Dwm` → `OverlayTestMode` | `REG_DWORD 5` (1); `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting` → `Disabled` | `REG_DWORD 1` (4) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Microsoft\Windows\Windows Error Reporting` → `DontSendAdditionalData` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\Windows Error Reporting` → `LoggingDisabled` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Microsoft\Windows\Windows Error Reporting\Consent` → `DefaultConsent` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKLM\Software\Microsoft\Windows\Windows Error Reporting\Consent` → `DefaultOverrideBehavior` | `REG_DWORD 1` (2) | Sin efecto propio: No cambia qué se manda: bloquea la pantalla de Configuración, marca un aviso como visto o depende de otro valor. |
| `HKLM\SOFTWARE\Microsoft\Windows\WindowsUpdate` → `ExcludeWUDriversInQualityUpdate` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsMitigation` → `UserPreference` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Microsoft.Xbox.GamingAI.Companion.Host.GamingCompanionHostOptions` → `ActivationType` | `REG_DWORD 4294967295` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Microsoft.Xbox.GamingAI.Companion.Host.GamingCompanionHostOptions` → `Server` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\ValueBanner.IdealStateFeatureControlProvider` → `ActivationType` | `REG_DWORD 0` (1); `REG_DWORD 4294967295` (1) | Las fuentes se contradicen |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\ValueBanner.IdealStateFeatureControlProvider` → `Server` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter` → `ActivationType` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\WinStore.Tasks.WindowsSearchTask` → `ActivationType` | `REG_DWORD 4294967295` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\WinStore.Tasks.WindowsSearchTask` → `Server` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe` → `BlockedOobeUpdaters` | `REG_SZ ["MS_Outlook"]` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate` → `BlockedOobeUpdaters` | `REG_SZ ["MS_Outlook"]` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings` → `PausedFeatureStatus` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings` → `PausedQualityStatus` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `AllowMUUpdateService` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `ExcludeWUDriversInQualityUpdate` | `REG_DWORD 1` (2) | Repetido: Hace lo mismo que las dos directivas de controladores del grupo «Desactivar Windows Update» (P-39), que Microsoft documenta. |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `FlightSettingsMaxPauseDays` | `REG_DWORD 36500` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `HideMCTLink` | `REG_DWORD 1` (2) | No se sabe qué hace: Microsoft no lo documenta y las fuentes no explican qué cambia. |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `IsExpedited` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `PauseFeatureUpdatesEndTime` | `REG_SZ 2963-01-17T00:00:00Z` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `PauseQualityUpdatesEndTime` | `REG_SZ 2963-01-17T00:00:00Z` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `PauseUpdatesExpiryTime` | `REG_SZ 2963-01-17T00:00:00Z` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `RestartNotificationsAllowed2` | `REG_DWORD 0` (1); `REG_DWORD 1` (1); `eliminar_valor` (1) | Las fuentes se contradicen |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `SmartActiveHoursState` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `TrayIconVisibility` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` → `UxOption` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WlanSvc\AnqpCache` → `OsuRegistrationStatus` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\AppHVSI` → `AllowAppHVSI_ProviderSet` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\AppHVSI` → `AuditApplicationGuard` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\AppV\CEIP` → `CEIPEnable` | `REG_DWORD 0` (2) | Otra edición de Windows: App-V es solo de Enterprise y Education. |
| `HKLM\Software\Policies\Microsoft\DeviceHealthAttestationService` → `EnableDeviceHealthAttestationService` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `AddressBarMicrosoftSearchInBingProviderEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `AIGenThemesEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `AllowGamesMenu` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `AutofillAddressEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `AutofillCreditCardEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `BingAdsSuppression` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `BlockThirdPartyCookies` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `BuiltInAIAPIsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `ComposeInlineEnabled` | `REG_DWORD 0` (3) | Solo con cuenta de trabajo o equipo administrado: La documentación de Edge dice que solo rige con una cuenta de trabajo o escuela, o en equipos unidos a un dominio. |
| `HKLM\Software\Policies\Microsoft\Edge` → `CopilotCDPPageContext` | `REG_DWORD 0` (3) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\Software\Policies\Microsoft\Edge` → `CopilotPageContext` | `REG_DWORD 0` (3) | Solo con cuenta de trabajo o equipo administrado: La documentación de Edge dice que solo rige con una cuenta de trabajo o escuela, o en equipos unidos a un dominio. |
| `HKLM\Software\Policies\Microsoft\Edge` → `DefaultBrowserSettingEnabled` | `REG_DWORD 0` (3) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `DiscoverPageContextEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `Edge3PSerpTelemetryEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `EdgeAssetDeliveryServiceEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `EdgeCollectionsEnabled` | `REG_DWORD 0` (4) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `EdgeDiscoverEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `EdgeEnhanceImagesEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `EdgeEntraCopilotPageContext` | `REG_DWORD 0` (2) | Solo con cuenta de trabajo o equipo administrado: La documentación de Edge dice que solo rige con una cuenta de trabajo o escuela, o en equipos unidos a un dominio. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `EdgeFollowEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `ExperimentationAndConfigurationServiceControl` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `ExtensionManifestV2Availability` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `FamilySafetySettingsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `GamerModeEnabled` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `InAppSupportEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `MetricsReportingEnabled` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\Software\Policies\Microsoft\Edge` → `Microsoft365CopilotChatIconEnabled` | `REG_DWORD 0` (2) | Solo con cuenta de trabajo o equipo administrado: La documentación de Edge dice que solo rige con una cuenta de trabajo o escuela, o en equipos unidos a un dominio. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `NewSmartScreenLibraryEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `NewTabPageAllowedBackgroundTypes` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `NewTabPageContentEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `PreventSmartScreenPromptOverride` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `PreventSmartScreenPromptOverrideForFiles` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `PromotionalTabsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `RelatedMatchesCloudServiceEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `ResolveNavigationErrorsUseWebService` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SearchbarAllowed` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SearchbarIsEnabledOnStartup` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SearchSuggestEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SendSiteInfoToImproveServices` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `ShareBrowsingHistoryWithCopilotSearchAllowed` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SignInCtaOnNtpEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SiteSafetyServicesEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SmartScreenDnsRequestsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `SmartScreenEnabled` | `REG_DWORD 0` (1) | Debilita la seguridad (P-31): Apaga SmartScreen, que avisa de sitios y descargas peligrosos. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SmartScreenForTrustedDownloadsEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `SmartScreenPuaEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `StandaloneHubsSidebarEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `TabServicesEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `TrackingPrevention` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Edge` → `WalletDonationEnabled` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\Software\Policies\Microsoft\Edge` → `WebWidgetAllowed` | `REG_DWORD 0` (3) | Windows 11 lo ignora: Es de una función que Edge ya no tiene, o Microsoft dice que la directiva dejó de regir o solo rige en Windows 7. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge` → `WebWidgetIsEnabledOnStartup` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge\ExtensionInstallBlocklist` → `1` | `REG_SZ ofefcgjbeghpigppfmkologfjadafddi` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `AutoUpdateCheckPeriodMinutes` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `CreateDesktopShortcutDefault` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `DoNotUpdateToEdgeWithChromium` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\EdgeUpdate` → `InstallDefault` | `REG_DWORD 0` (2) | Solo con cuenta de trabajo o equipo administrado: La documentación de Edge dice que solo rige con una cuenta de trabajo o escuela, o en equipos unidos a un dominio. |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Install{0D50BFEC-CD6A-4F9A-964C-C7416E3ACB10}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Install{2CD8A007-E189-409D-A2C8-9AF4EF3C72AA}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\EdgeUpdate` → `Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}` | `REG_DWORD 0` (2) | Solo con cuenta de trabajo o equipo administrado: La documentación de Edge dice que solo rige con una cuenta de trabajo o escuela, o en equipos unidos a un dominio. |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Install{65C35B14-6C1D-4122-AC46-7148CC9D6497}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Install{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `UpdateDefault` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `UpdatesSuppressedDurationMin` | `REG_DWORD 1440` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `UpdatesSuppressedStartHour` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `UpdatesSuppressedStartMin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Update{0D50BFEC-CD6A-4F9A-964C-C7416E3ACB10}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Update{2CD8A007-E189-409D-A2C8-9AF4EF3C72AA}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Update{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Update{65C35B14-6C1D-4122-AC46-7148CC9D6497}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Update{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate` → `Update{F3C4FE00-EFD5-403B-9569-398A20F1BA4A}` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\InputPersonalization` → `AllowInputPersonalization` | `REG_DWORD 0` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\InputPersonalization` → `RestrictImplicitInkCollection` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\InputPersonalization` → `RestrictImplicitTextCollection` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Messenger\Client` → `CEIP` | `REG_DWORD 2` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\SOFTWARE\Policies\Microsoft\Microsoft Antimalware` → `AllowFastServiceStartup` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Microsoft Antimalware` → `ServiceKeepAlive` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Microsoft Antimalware\Signature Updates` → `SignatureDisableNotification` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\MRT` → `DontOfferThroughWUAU` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\MRT` → `DontReportInfectionInformation` | `REG_DWORD 1` (4) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\PCHealth\ErrorReporting` → `DoReport` | `REG_DWORD 0` (2) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKLM\Software\Policies\Microsoft\PCHealth\HelpSvc` → `Headlines` | `REG_DWORD 0` (1) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKLM\Software\Policies\Microsoft\PCHealth\HelpSvc` → `MicrosoftKBSearch` | `REG_DWORD 0` (1) | Windows 11 lo ignora: Es de componentes de Windows XP que ya no existen. |
| `HKLM\Software\Policies\Microsoft\SearchCompanion` → `DisableContentFileUpdates` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de componentes de Windows XP que ya no existen. |
| `HKLM\Software\Policies\Microsoft\TabletPC` → `DisableSnippingTool` | `REG_DWORD 1` (1) | No se sabe qué hace: La plantilla es de la herramienta Recortes de Windows Vista, y no dice si alcanza a la aplicación actual. |
| `HKLM\SOFTWARE\Policies\Microsoft\Teams` → `DisableInstallation` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows Defender` → `AllowFastServiceStartup` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender` → `DisableAntiSpyware` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender` → `DisableRoutinelyTakingAction` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender` → `RandomizeScheduleTaskTimes` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender` → `ServiceKeepAlive` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Account protection` → `UILockdown` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\App and Browser protection` → `UILockdown` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device performance and health` → `UILockdown` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device security` → `DisableClearTpmButton` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device security` → `DisableTpmFirmwareUpdateWarning` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device security` → `HideSecureBoot` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device security` → `HideTPMTroubleshooting` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device security` → `UILockdown` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Family options` → `UILockdown` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Firewall and network protection` → `UILockdown` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications` → `DisableEnhancedNotifications` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications` → `DisableNotifications` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Systray` → `HideSystray` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Virus and threat protection` → `HideRansomwareRecovery` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Virus and threat protection` → `UILockdown` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions` → `DisableAutoExclusions` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Features` → `DisableCoreService1DSTelemetry` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Features` → `DisableCoreServiceECSIntegration` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\MpEngine` → `EnableFileHashComputation` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\MpEngine` → `MpBafsExtendedTimeout` | `REG_DWORD 50` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\MpEngine` → `MpCloudBlockLevel` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\MpEngine` → `MpEnablePus` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\NIS` → `DisableProtocolRecognition` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\NIS\Consumers\IPS` → `DisableSignatureRetirement` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\NIS\Consumers\IPS` → `ThrottleDetectionEventsRate` | `REG_DWORD 10000000` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Quarantine` → `PurgeItemsAfterDelay` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableBehaviorMonitoring` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableInformationProtectionControl` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableIntrusionPreventionSystem` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableIOAVProtection` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableOnAccessProtection` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableRawWriteNotification` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableRealtimeMonitoring` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableScanOnRealtimeEnable` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `IOAVMaxSize` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Real-Time Protection` → `RealTimeScanDirection` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Remediation` → `Scan_ScheduleDay` | `REG_DWORD 8` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Reporting` → `DisableEnhancedNotifications` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Reporting` → `DisableGenericRePorts` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Reporting` → `WppTracingLevel` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `ArchiveMaxDepth` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `ArchiveMaxSize` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `AvgCPULoadFactor` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `CheckForSignaturesBeforeRunningScan` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableArchiveScanning` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableCatchupFullScan` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableCatchupQuickScan` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableCpuThrottleOnIdleScans` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableEmailScanning` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableHeuristics` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisablePackedExeScanning` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableRemovableDriveScanning` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableReparsePointScanning` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableRestorePoint` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableScanningMappedNetworkDrivesForFullScan` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `DisableScanningNetworkFiles` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `MissedScheduledScanCountBeforeCatchup` | `REG_DWORD 20` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `PurgeItemsAfterDelay` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `QuickScanInterval` | `REG_DWORD 24` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `ScanOnlyIfIdle` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `ScanParameters` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Scan` → `ScheduleDay` | `REG_DWORD 8` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `ASSignatureDue` | `REG_DWORD 4294967295` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `AVSignatureDue` | `REG_DWORD 4294967295` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `CheckAlternateDownloadLocation` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `CheckAlternateHttpLocation` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `DisableScanOnUpdate` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `DisableScheduledSignatureUpdateOnBattery` | `REG_DWORD 1` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `DisableUpdateOnStartupWithoutEngine` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `ForceUpdateFromMU` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `RealtimeSignatureDelivery` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `ScheduleDay` | `REG_DWORD 8` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `SignatureDisableNotification` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `SignatureUpdateCatchupInterval` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates` → `SignatureUpdateInterval` | `REG_DWORD 24` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\SmartScreen` → `ConfigureAppInstall` | `REG_SZ Anywhere` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\SmartScreen` → `ConfigureAppInstallControl` | `REG_SZ Anywhere` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\SmartScreen` → `ConfigureAppInstallControlEnabled` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\SpyNet` → `DisableBlockAtFirstSeen` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet` → `LocalSettingOverrideSpynetReporting` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet` → `SpynetReporting` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet` → `SubmitSamplesConsent` | `REG_DWORD 2` (3) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Threats` → `Threats_ThreatSeverityDefaultAction` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Threats\ThreatSeverityDefaultAction` → `1` | `REG_SZ 9` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Threats\ThreatSeverityDefaultAction` → `2` | `REG_SZ 9` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Threats\ThreatSeverityDefaultAction` → `3` | `REG_SZ 9` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Threats\ThreatSeverityDefaultAction` → `4` | `REG_SZ 9` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Threats\ThreatSeverityDefaultAction` → `5` | `REG_SZ 9` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\UX Configuration` → `Notification_Suppress` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\UX Configuration` → `SuppressRebootNotification` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\UX Configuration` → `UILockdown` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows Defender\Windows Defender Exploit Guard\Controlled Folder Access` → `EnableControlledFolderAccess` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows NT\CurrentVersion\Software Protection Platform` → `NoGenTicket` | `REG_DWORD 1` (4) | Sin efecto propio: Solo alcanza a equipos activados con KMS, que es de empresas. |
| `HKLM\Software\Policies\Microsoft\Windows NT\SystemRestore` → `DisableConfig` | `REG_DWORD 1` (1) | Debilita la seguridad (P-31): Apaga Restaurar sistema, que permite recuperar el equipo después de un problema. |
| `HKLM\Software\Policies\Microsoft\Windows NT\SystemRestore` → `DisableSR` | `REG_DWORD 1` (1); `eliminar_valor` (1) | Debilita la seguridad (P-31): Apaga Restaurar sistema, que permite recuperar el equipo después de un problema. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services` → `AllowBasic` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services\Client` → `RedirectionWarningDialogVersion` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\AdvertisingInfo` → `DisabledByGroupPolicy` | `REG_DWORD 1` (5) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `DisableEngine` | `REG_DWORD 1` (4) | Debilita la seguridad (P-31): Microsoft avisa que sin ese motor no rigen las mitigaciones que usan UAC y la protección de recursos de Windows. |
| `HKLM\Software\Policies\Microsoft\Windows\AppCompat` → `SbEnable` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Las fuentes se contradicen: Una fuente pone 0 y otra 1. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableCloudOptimizedContent` | `REG_DWORD 1` (4) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableConsumerAccountStateContent` | `REG_DWORD 1` (2) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableCopilotPinScreen` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableGetStarted` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableSoftLanding` | `REG_DWORD 1` (4) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableTailoredExperiencesWithDiagnosticData` | `REG_DWORD 1` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent` → `DisableThirdPartySuggestions` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsConsumerFeatures` | `REG_DWORD 1` (6); `REG_DWORD 0` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightFeatures` | `REG_DWORD 1` (2) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightOnActionCenter` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightOnSettings` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightWindowsWelcomeExperience` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\AppHost` → `EnableWebContentEvaluation` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\Internet Settings` → `CallLegacyWCMPolicies` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings` → `EnableSSL3Fallback` | `REG_DWORD 0` (1) | Windows 11 lo ignora: Es de Internet Explorer, que Windows 11 ya no abre. |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings` → `PreventIgnoreCertErrors` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de Internet Explorer, que Windows 11 ya no abre. |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\0` → `2301` | `REG_DWORD 3` (1) | Debilita la seguridad (P-31): Apaga el filtro SmartScreen en una zona de internet. |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\1` → `2301` | `REG_DWORD 3` (1) | Debilita la seguridad (P-31): Apaga el filtro SmartScreen en una zona de internet. |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\2` → `2301` | `REG_DWORD 3` (1) | Debilita la seguridad (P-31): Apaga el filtro SmartScreen en una zona de internet. |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\3` → `2301` | `REG_DWORD 3` (1) | Debilita la seguridad (P-31): Apaga el filtro SmartScreen en una zona de internet. |
| `HKLM\Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\4` → `2301` | `REG_DWORD 3` (1) | Debilita la seguridad (P-31): Apaga el filtro SmartScreen en una zona de internet. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowBuildPreview` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowCommercialDataPipeline` | `REG_DWORD 0` (2) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowDesktopAnalyticsProcessing` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowDeviceNameInTelemetry` | `REG_DWORD 0` (2) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowUpdateComplianceProcessing` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `AllowWUfBCloudProcessing` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `DisableOneSettingsDownloads` | `REG_DWORD 1` (1) | Duda sobre la seguridad (P-31): Corta la configuración que Windows baja de Microsoft, y la documentación no dice si incluye ajustes de seguridad. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `DisableTelemetryOptInSettingsUx` | `REG_DWORD 1` (1) | Sin efecto propio: No cambia qué se manda: bloquea la pantalla de Configuración, marca un aviso como visto o depende de otro valor. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `DoNotShowFeedbackNotifications` | `REG_DWORD 1` (6) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `LimitEnhancedDiagnosticDataWindowsAnalytics` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `MaxTelemetryAllowed` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\DataCollection` → `MicrosoftEdgeDataOptIn` | `REG_DWORD 0` (2) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard` → `ConfigureSystemGuardLaunch` | `REG_DWORD 2` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard` → `EnableVirtualizationBasedSecurity` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard` → `HVCIMATRequired` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard` → `HypervisorEnforcedCodeIntegrity` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard` → `RequirePlatformSecurityFeatures` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows\DriverSearching` → `DontSearchWindowsUpdate` | `REG_DWORD 1` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows Vista y anteriores. |
| `HKLM\Software\Policies\Microsoft\Windows\DriverSearching` → `DriverServerSelection` | `REG_DWORD 1` (1) | Sin efecto propio: Elige entre Windows Update y un servidor de empresa. Con la búsqueda de controladores bloqueada no cambia nada. |
| `HKLM\Software\Policies\Microsoft\Windows\DriverSearching` → `DriverUpdateWizardWuSearchEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\EdgeUI` → `AllowEdgeSwipe` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\EdgeUI` → `DisableHelpSticker` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Las plantillas de Microsoft la limitan a Windows 8 y 8.1. |
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `ConfigureStartPins` | `REG_DWORD 1` (1) | No se puede expresar como una opción: Necesita además la lista de aplicaciones a anclar, que depende de cada persona. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer` → `ConfigureStartPinsJSON` | `REG_EXPAND_SZ %SystemRoot%\AtlasModu…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchBoxSuggestions` | `REG_DWORD 1` (5) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchHistory` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `NoDataExecutionPrevention` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer` → `NoRemoteDestinations` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `NoUseStoreOpenWith` | `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Windows\Installer` → `AlwaysInstallElevated` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\Internet Connection Wizard` → `ExitOnMSICW` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKLM\Software\Policies\Microsoft\Windows\LocationAndSensors` → `DisableLocationScripting` | `REG_DWORD 1` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Windows\LocationAndSensors` → `DisableWindowsLocationProvider` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKLM\Software\Policies\Microsoft\Windows\OneDrive` → `DisableFileSync` | `REG_DWORD 1` (1) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1. |
| `HKLM\Software\Policies\Microsoft\Windows\Personalization` → `LockScreenOverlaysDisabled` | `REG_DWORD 1` (1) | No se puede expresar como una opción: Necesita además la ruta de una imagen. Los textos de la pantalla de bloqueo se sacan con otra opción. |
| `HKLM\Software\Policies\Microsoft\Windows\Personalization` → `NoChangingLockScreen` | `eliminar_valor` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\PowerShell\ModuleLogging` → `EnableModuleLogging` | `REG_DWORD 1` (1) | No se puede expresar como una opción: Necesita además la lista de módulos a registrar. |
| `HKLM\Software\Policies\Microsoft\Windows\PreviewBuilds` → `AllowBuildPreview` | `REG_DWORD 0` (3) | Windows 11 lo ignora: Las plantillas de Microsoft la limitan a Windows 10 1703 y anteriores, o a Windows 8. |
| `HKLM\Software\Policies\Microsoft\Windows\PreviewBuilds` → `EnableConfigFlighting` | `REG_DWORD 0` (3) | No se sabe qué hace: Microsoft no lo documenta y las fuentes no explican qué cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\PreviewBuilds` → `EnableExperimentation` | `REG_DWORD 0` (2) | No se sabe qué hace: Microsoft no lo documenta y las fuentes no explican qué cambia. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Psched` → `NonBestEffortLimit` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Registration Wizard Control` → `NoRegistration` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync` → `SyncPolicy` | `REG_DWORD 5` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\System` → `AllowOnlineTips` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\System` → `DisableHHDEP` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\System` → `EnableSmartScreen` | `REG_DWORD 0` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\System` → `ShellSmartScreenLevel` | `REG_SZ Warn` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\Windows\WCN\Registrars` → `DisableFlashConfigRegistrar` | `REG_DWORD 0` (1) | Sin efecto propio: Con la configuración rápida apagada ya no cuentan; en 0, además, es lo que Windows ya hace. |
| `HKLM\Software\Policies\Microsoft\Windows\WCN\Registrars` → `DisableInBand802DOT11Registrar` | `REG_DWORD 0` (1) | Sin efecto propio: Con la configuración rápida apagada ya no cuentan; en 0, además, es lo que Windows ya hace. |
| `HKLM\Software\Policies\Microsoft\Windows\WCN\Registrars` → `DisableUPnPRegistrar` | `REG_DWORD 0` (1) | Sin efecto propio: Con la configuración rápida apagada ya no cuentan; en 0, además, es lo que Windows ya hace. |
| `HKLM\Software\Policies\Microsoft\Windows\WCN\Registrars` → `DisableWPDRegistrar` | `REG_DWORD 0` (1) | Sin efecto propio: Con la configuración rápida apagada ya no cuentan; en 0, además, es lo que Windows ya hace. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WDI\{9c5a40da-b965-4fc3-8781-88dd50a6299d}` → `ScenarioExecutionEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Chat` → `ChatIcon` | `REG_DWORD 3` (2) | Windows 11 lo ignora: Es del menú Inicio de Windows 7 y 10, o del botón Chat que Windows 11 ya no tiene y Microsoft marca obsoleto. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Error Reporting` → `AutoApproveOSDumps` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft dice que solo rige en Windows 10 1809, en Windows 8.1 o en programas retirados. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Error Reporting` → `DontShowUI` | `REG_DWORD 1` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Error Reporting` → `LoggingDisabled` | `REG_DWORD 1` (1) | Duda sobre la seguridad (P-31): Deja de anotar las fallas en el registro de eventos, que sirve para investigar un problema o un ataque. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting\Consent` → `0` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Mail` → `PreventRun` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AllowIndexingEncryptedStoresOrItems` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AlwaysUseAutoLangDetection` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `ConnectedSearchPrivacy` | `REG_DWORD 3` (2) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `ConnectedSearchUseWeb` | `REG_DWORD 0` (4) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `ConnectedSearchUseWebOverMeteredConnections` | `REG_DWORD 0` (3) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `DisableWebSearch` | `REG_DWORD 1` (5) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search` → `PreventUnwantedAddIns` | `REG_SZ  ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `AllowRecallEnablement` | `REG_DWORD 0` (3) | Repetido: Es la misma función que apaga DisableAIDataAnalysis en todo el equipo; AllowRecallEnablement además desinstala el componente. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableSettingsAgent` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI` → `TurnOffSavingSnapshots` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot` → `DisableAIDataAnalysis` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsCopilot` → `TurnOffWindowsCopilot` | `REG_DWORD 1` (4) | Windows 11 lo ignora: Era para el panel Copilot. Microsoft la marca obsoleta y dice que no rige para la aplicación Copilot actual (policy-csp-windowsai). |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `DeferFeatureUpdates` | `REG_DWORD 1` (1) | No se puede expresar como una opción: Solo no hace nada: necesita además una cantidad de días o una versión de Windows. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferFeatureUpdatesPeriodInDays` | `REG_DWORD 365` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `DeferQualityUpdates` | `REG_DWORD 1` (1) | No se puede expresar como una opción: Sola no hace nada: necesita además una cantidad de días. Para cortar los arreglos está el grupo «Desactivar Windows Update» (P-39). |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferQualityUpdatesPeriodInDays` | `REG_DWORD 30` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferUpdate` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferUpdatePeriod` | `REG_DWORD 4` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferUpgrade` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferUpgradePeriod` | `REG_DWORD 8` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `ManagePreviewBuilds` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `ManagePreviewBuildsPolicyValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `Pause` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `PauseDeferrals` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `PauseFeatureUpdates` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `PauseFeatureUpdatesPeriodInDays` | `REG_DWORD 365` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `PauseQualityUpdates` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `SetAutoRestartNotificationDisable` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `SetDisablePauseUXAccess` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `SetUpdateNotificationLevel` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `TargetReleaseVersion` | `REG_DWORD 1` (1) | No se puede expresar como una opción: Solo no hace nada: necesita además una cantidad de días o una versión de Windows. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate` → `UpdateNotificationLevel` | `REG_DWORD 2` (1); `eliminar_valor` (1) | Duda sobre la seguridad (P-31): Oculta también el aviso de que falta reiniciar para terminar una actualización. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate\AU` → `AlwaysAutoRebootAtScheduledTime` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate\AU` → `AUOptions` | `REG_DWORD 2` (3); `REG_DWORD 3` (1); `REG_DWORD 4` (1) | Windows 11 lo ignora: Microsoft dice que las directivas heredadas de reinicio no se aplican a Windows 11, y que bloquear el reinicio puede dejar los arreglos sin terminar (M3-01). |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` → `AUPowerManagement` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate\AU` → `NoAutoRebootWithLoggedOnUsers` | `REG_DWORD 1` (4) | Windows 11 lo ignora: Microsoft dice que las directivas heredadas de reinicio no se aplican a Windows 11, y que bloquear el reinicio puede dejar los arreglos sin terminar (M3-01). |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` → `ScheduledInstallDay` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` → `ScheduledInstallTime` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WinRM\Client` → `AllowBasic` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WTDS\Components` → `CaptureThreatWindow` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WTDS\Components` → `ServiceEnabled` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\Software\Policies\Microsoft\WindowsFirewall\DomainProfile` → `EnableFirewall` | `REG_DWORD 0` (1) | Debilita la seguridad (P-31): Apaga el firewall. |
| `HKLM\SOFTWARE\Policies\Microsoft\WindowsFirewall\PrivateProfile` → `EnableFirewall` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\WindowsFirewall\PublicProfile` → `EnableFirewall` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\WindowsFirewall\StandardProfile` → `EnableFirewall` | `REG_DWORD 0` (1) | Debilita la seguridad (P-31): Apaga el firewall. |
| `HKLM\Software\Policies\Microsoft\WindowsMediaPlayer` → `DisableAutoUpdate` | `REG_DWORD 1` (1) | Duda sobre la seguridad (P-31): Corta las actualizaciones del reproductor heredado. |
| `HKLM\Software\Policies\Microsoft\WindowsStore` → `DisableOSUpgrade` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Las plantillas de Microsoft la limitan a Windows 10 1703 y anteriores, o a Windows 8. |
| `HKLM\Software\Policies\Microsoft\WMDRM` → `DisableOnline` | `REG_DWORD 1` (2) | Windows 11 lo ignora: Es de asistentes, centros de ayuda o protecciones de Windows XP y Server 2003 que Windows 11 no tiene. |
| `HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdateDev` → `AllowUninstall` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\14.0\SQM` → `OptIn` | `REG_DWORD 0` (2) | Es de otro programa, no de Windows: Es un ajuste de Visual Studio, no de Windows. |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\15.0\SQM` → `OptIn` | `REG_DWORD 0` (2) | Es de otro programa, no de Windows: Es un ajuste de Visual Studio, no de Windows. |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\16.0\SQM` → `OptIn` | `REG_DWORD 0` (2) | Es de otro programa, no de Windows: Es un ajuste de Visual Studio, no de Windows. |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\17.0\SQM` → `OptIn` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows Media Foundation` → `EnableFrameServerMode` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer` → `SmartScreenEnabled` | `REG_SZ Off` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{0ddd015d-b06c-45d5-8c4c-f59713854639}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{31C0DD25-9439-4F12-BF41-7FF4EDA38722}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{35286a68-3c57-41a1-bbb1-0eae73d76c95}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{a0c69a99-21c8-4671-8703-7934162fcf1d}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag` → `ThisPCPolicy` | `REG_SZ Hide` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\HomeFolderDesktop\NameSpace\DelegateFolders\{3134ef9c-6b18-4996-ad04-ed5912e00eb5}` → `(Default)` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Thumbnail Cache` → `Autorun` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Policies\DataCollection` → `AllowTelemetry` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que la directiva de AllowTelemetry que ya está. Las fuentes que ponen 0 piden un nivel que Microsoft admite solo en Enterprise, Education y Server. |
| `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked` → `{1d27f844-3a1f-4410-85ac-14651078412d}` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows Defender` → `DisableAntiSpyware` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows Defender` → `DisableRoutinelyTakingAction` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows Defender\Real-Time Protection` → `DisableRealtimeMonitoring` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\AppCompat` → `DisableEngine` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\AppCompat` → `DisablePCA` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\AppCompat` → `SbEnable` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\OneDrive` → `DisableFileSyncNGSC` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\WindowsUpdate\AU` → `AUOptions` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\WindowsUpdate\AU` → `NoAutoUpdate` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\WindowsUpdate\AU` → `ScheduledInstallDay` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\WindowsUpdate\AU` → `ScheduledInstallTime` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control` → `WaitToKillServiceTimeout` | `REG_SZ 1500` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\BitLocker` → `PreventDeviceEncryption` | `REG_DWORD 1` (2) | Debilita la seguridad (P-31): Evita que Windows cifre el disco. |
| `HKLM\SYSTEM\ControlSet001\Control\CrashControl` → `AutoReboot` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\CrashControl` → `CrashDumpEnabled` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\PriorityControl` → `Win32PrioritySeparation` | `REG_DWORD 38` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\SafeBoot\Minimal\MSIServer` → `` | `REG_SZ Service` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\SafeBoot\Network\MSIServer` → `` | `REG_SZ Service` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\Session Manager` → `DisableWpbtExecution` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\WMI\AutoLogger\AutoLogger-Diagtrack-Listener` → `Start` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\WMI\Autologger\Diagtrack-Listener` → `Start` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\WMI\Autologger\SetupPlatformTel` → `Start` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\ControlSet001\Control\WMI\Autologger\SQMLogger` → `Start` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control` → `SvcHostSplitThresholdInKB` | `REG_DWORD 67108864` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control` → `WaitToKillServiceTimeout` | `REG_SZ 2000` (2); `REG_SZ 1000` (1) | Las fuentes se contradicen: Las fuentes ponen tiempos distintos y Microsoft no recomienda ninguno. |
| `HKLM\SYSTEM\CurrentControlSet\Control\BitLocker` → `PreventDeviceEncryption` | `REG_DWORD 1` (2) | Debilita la seguridad (P-31): Evita que Windows cifre el disco. |
| `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl` → `AutoReboot` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl` → `LogEvent` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl\StorageTelemetry` → `DeviceDumpEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `EnableVirtualizationBasedSecurity` | `REG_DWORD 0` (2) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `Locked` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `Mandatory` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `NoLock` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `RequireMicrosoftSignedBootChain` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `RequirePlatformSecurityFeatures` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard` → `Unlocked` | `REG_DWORD 1` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity` → `Enabled` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity` → `HVCIMATRequired` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity` → `Locked` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\SystemGuard` → `Enabled` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\Diagnostics\Performance` → `DisableDiagnosticTracing` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\EarlyLaunch` → `BackupPath` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers` → `DisableOverlays` | `REG_DWORD 1` (1); `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Lsa` → `LmCompatibilityLevel` | `REG_DWORD 5` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Lsa` → `NoLMHash` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Lsa` → `RestrictAnonymousSAM` | `REG_DWORD 1` (2) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power` → `HibernateEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power` → `HibernateEnabledDefault` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power` → `PlatformAoAcOverride` | `REG_DWORD 0` (2); `eliminar_valor` (1) | No se sabe qué hace: Cambia el tipo de suspensión sin documentación de Microsoft, y puede dejar al equipo sin poder suspenderse. |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3\d4e98f31-5ffe-4ce1-be31-1b38b384c009\DefaultPowerSchemeValues\381b4222-f694-41f0-9685-ff5bb260df2e` → `ACSettingIndex` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3\d4e98f31-5ffe-4ce1-be31-1b38b384c009\DefaultPowerSchemeValues\381b4222-f694-41f0-9685-ff5bb260df2e` → `DCSettingIndex` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3\d4e98f31-5ffe-4ce1-be31-1b38b384c009\DefaultPowerSchemeValues\8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c` → `ACSettingIndex` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\3b04d4fd-1cc7-4f23-ab1c-d1337819c4bb\DefaultPowerSchemeValues\381b4222-f694-41f0-9685-ff5bb260df2e` → `ACSettingIndex` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\3b04d4fd-1cc7-4f23-ab1c-d1337819c4bb\DefaultPowerSchemeValues\381b4222-f694-41f0-9685-ff5bb260df2e` → `DCSettingIndex` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\3b04d4fd-1cc7-4f23-ab1c-d1337819c4bb\DefaultPowerSchemeValues\8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c` → `ACSettingIndex` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\943c8cb6-6f93-4227-ad87-e9a3feec08d1` → `Attributes` | `REG_DWORD 2` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl` → `Win32PrioritySeparation` | `REG_DWORD 38` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL` → `AllowInsecureRenegoClients` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL` → `AllowInsecureRenegoServers` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL` → `DisableRenegoOnClient` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL` → `DisableRenegoOnServer` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL` → `UseScsvForTls` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Configuration Manager` → `EnablePeriodicBackup` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment` → `__COMPAT_LAYER` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment` → `DOTNET_CLI_TELEMETRY_OPTOUT` | `REG_SZ 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel` → `DisableExceptionChainValidation` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel` → `GlobalTimerResolutionRequests` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management` → `FeatureSettingsOverride` | `REG_DWORD 0` (1); `REG_DWORD 64` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management` → `FeatureSettingsOverrideMask` | `REG_DWORD 3` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters` → `EnablePrefetcher` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters` → `EnableSuperfetch` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters` → `SfTracingState` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\System\CurrentControlSet\Control\Session Manager\Power` → `HibernateEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\System\CurrentControlSet\Control\Ubpm` → `CriticalMaintenance_UsageDataReporting` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\CurrentControlSet\Control\WMI\AutoLogger\AutoLogger-Diagtrack-Listener` → `Start` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\System\CurrentControlSet\Control\WMI\Autologger\DefenderApiLogger` → `Start` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\System\CurrentControlSet\Control\WMI\Autologger\DefenderAuditLogger` → `Start` | `REG_DWORD 0` (1) | Toca una protección de Windows y no consta que la mejore (P-31) |
| `HKLM\SYSTEM\CurrentControlSet\Control\WMI\AutoLogger\SQMLogger` → `Start` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\Maps` → `AutoUpdateEnabled` | `REG_DWORD 0` (2) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\SYSTEM\Maps` → `UpdateOnlyOnWifi` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SYSTEM\Setup\MoSetup` → `AllowUpgradesWithUnsupportedTPMOrCPU` | `REG_DWORD 1` (3) | Debilita la seguridad (P-31): Saltea el TPM y los demás requisitos de seguridad de Windows 11. |
| `HKLM\SYSTEM\Setup\UpgradeNotification` → `UpgradeAvailable` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |

Quedan 9 valores que aplicarían a Windows 11 Pro x64, en los grupos que faltan; 1 están en dos o más fuentes.

## Comparación del dato entre fuentes

De los valores publicados, en 53 las fuentes ponen más de un dato. Entre paréntesis, cuántas fuentes:

| Valor | Datos |
|---|---|
| `HKCU\control panel\desktop` → `dragfullwindows` | `REG_SZ 0` (2); `REG_SZ 1` (1) |
| `HKCU\control panel\desktop` → `windowarrangementactive` | `REG_SZ 0` (2); `REG_SZ 1` (1) |
| `HKCU\control panel\keyboard` → `printscreenkeyforsnippingenabled` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) |
| `HKCU\control panel\mouse` → `mousespeed` | `REG_SZ 0` (5); `REG_DWORD 0` (1); `REG_SZ 1` (1) |
| `HKCU\software\microsoft\gamebar` → `autogamemodeenabled` | `REG_DWORD 1` (3); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\gamebar` → `showstartuppanel` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\gamebar` → `usenexusforgamebarenabled` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\inputpersonalization` → `restrictimplicitinkcollection` | `REG_DWORD 1` (8); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\inputpersonalization` → `restrictimplicittextcollection` | `REG_DWORD 1` (8); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\inputpersonalization\traineddatastore` → `harvestcontacts` | `REG_DWORD 0` (9); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\personalization\settings` → `acceptedprivacypolicy` | `REG_DWORD 0` (8); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\siuf\rules` → `periodinnanoseconds` | `eliminar_valor` (5); `REG_DWORD 0` (3); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\contentdeliverymanager` → `subscribedcontent-338389enabled` | `REG_DWORD 0` (7); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer` → `showdrivelettersfirst` | `REG_DWORD 2` (2); `REG_DWORD 0` (1); `REG_DWORD 1` (1); `REG_DWORD 4` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `disallowshaking` | `REG_DWORD 1` (3); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `enablesnapassistflyout` | `REG_DWORD 0` (4); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `enablesnapbar` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `hidden` | `REG_DWORD 1` (8); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `hidefileext` | `REG_DWORD 0` (9); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `launchto` | `REG_DWORD 1` (7); `REG_DWORD 2` (1); `REG_DWORD 3` (1); `REG_DWORD 4` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `showtaskviewbutton` | `REG_DWORD 0` (9); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `taskbaral` | `REG_DWORD 0` (7); `REG_DWORD 1` (2) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `taskbaranimations` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\hidedesktopicons\newstartpanel` → `{2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | `REG_DWORD 1` (2); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\gamedvr` → `appcaptureenabled` | `REG_DWORD 0` (6); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\policies\explorer` → `nostartmenumoreprograms` | `REG_DWORD 1` (1); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\pushnotifications` → `toastenabled` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\search` → `bingsearchenabled` | `REG_DWORD 0` (7); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\search` → `searchboxtaskbarmode` | `REG_DWORD 0` (7); `REG_DWORD 1` (5); `REG_DWORD 2` (1); `REG_DWORD 3` (1) |
| `HKCU\software\microsoft\windows\currentversion\start` → `allappsviewmode` | `REG_DWORD 2` (2); `REG_DWORD 0` (1); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\systemsettings\accountnotifications` → `enableaccountnotifications` | `REG_DWORD 0` (2); `REG_DWORD 1` (1); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\themes\personalize` → `appsuselighttheme` | `REG_DWORD 0` (6); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\themes\personalize` → `systemuseslighttheme` | `REG_DWORD 0` (5); `REG_DWORD 1` (1) |
| `HKCU\system\gameconfigstore` → `gamedvr_enabled` | `REG_DWORD 0` (10); `REG_DWORD 1` (1) |
| `HKLM\software\microsoft\windows nt\currentversion\multimedia\systemprofile` → `systemresponsiveness` | `REG_DWORD 10` (2); `REG_DWORD 0` (1); `REG_DWORD 1` (1) |
| `HKLM\software\microsoft\windows\currentversion\policies\explorer` → `settingspagevisibility` | `REG_SZ hide:home` (2); `REG_SZ hide:aicomponents` (1) |
| `HKLM\software\microsoft\windows\currentversion\policies\system` → `verbosestatus` | `REG_DWORD 1` (4); `REG_DWORD 0` (1); `eliminar_valor` (1) |
| `HKLM\software\policies\microsoft\edge` → `newtabpagehidedefaulttopsites` | `REG_DWORD 0` (2); `REG_DWORD 1` (2) |
| `HKLM\software\policies\microsoft\windows\datacollection` → `allowtelemetry` | `REG_DWORD 0` (7); `REG_DWORD 1` (2) |
| `HKLM\software\policies\microsoft\windows\explorer` → `hiderecommendedsection` | `REG_DWORD 1` (2); `REG_DWORD 0` (1) |
| `HKLM\software\policies\microsoft\windows\explorer` → `showorhidemostusedapps` | `REG_DWORD 2` (3); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windows\personalization` → `nolockscreen` | `REG_DWORD 1` (4); `eliminar_valor` (1) |
| `HKLM\software\policies\microsoft\windows\system` → `allowclipboardhistory` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windows\system` → `allowcrossdeviceclipboard` | `REG_DWORD 0` (4); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windows\system` → `disableacrylicbackgroundonlogon` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windows\system` → `enableactivityfeed` | `REG_DWORD 0` (4); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windows\windows search` → `allowcloudsearch` | `REG_DWORD 0` (3); `REG_DWORD 2` (1) |
| `HKLM\software\policies\microsoft\windows\windowsupdate\au` → `noautoupdate` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windowsstore` → `autodownload` | `REG_DWORD 2` (2); `REG_DWORD 4` (1) |
| `HKLM\system\currentcontrolset\control\crashcontrol` → `disableemoticon` | `REG_DWORD 1` (2); `REG_DWORD 0` (1) |
| `HKLM\system\currentcontrolset\control\crashcontrol` → `displayparameters` | `REG_DWORD 1` (4); `REG_DWORD 0` (1) |
| `HKLM\system\currentcontrolset\control\filesystem` → `longpathsenabled` | `REG_DWORD 1` (5); `REG_DWORD 0` (1) |
| `HKLM\system\currentcontrolset\control\timezoneinformation` → `realtimeisuniversal` | `REG_DWORD 1` (2); `REG_QWORD 1` (1) |
