# Cobertura de la extracción de registro (T-006 y T-011)

Generado por `python -I herramientas/pipeline/extraer.py`: no se edita a mano. Lo que se publica, lo que se excluye y
los textos se deciden en [`decisiones/registro.json`](decisiones/registro.json). El control de textos copiados solo
ve frases iguales en el mismo idioma: no detecta traducciones. `bleachbit` no figura: limpia historiales, no ajusta.

## Métricas

| Métrica | Resultado |
|---|--:|
| Átomos | 65 |
| Sobre valores de registro distintos | 64 |
| En HKCU / HKLM | 48 / 17 |
| Respaldados por 2 o más proyectos | 60 |
| Respaldados por 1 proyecto y Microsoft | 5 |
| Respaldados solo por Microsoft | 0 |
| Microsoft documenta el cambio exacto (RF-14) | 26 (40 %) |
| Microsoft documenta la función, no este cambio exacto | 12 (18 %) |
| Sin documentación de Microsoft | 27 (41 %) |
| SHA-256 de `catalogo/atomos/registro.json` | `9b0e4e7a58bf8eeea95a0a073d6efe9eb2b294c41e8899238e86e297d6271fc8` |

## Por fuente (regla R14)

"Valores" cuenta los valores HKCU y HKLM distintos que la fuente cambia y se pudieron leer.

| Fuente | Valores | En el catálogo | Átomos en los que figura |
|---|--:|--:|--:|
| atlas | 416 | 51 | 51 |
| bloatynosy | 176 | 46 | 47 |
| debloat-windows-10 | 162 | 11 | 11 |
| optimizer | 312 | 38 | 38 |
| privacy-sexy | 590 | 16 | 16 |
| revi-playbook | 552 | 31 | 31 |
| sophia | 111 | 25 | 25 |
| thisiswin11 | 61 | 19 | 19 |
| tiny11builder | 55 | 15 | 15 |
| win11debloat | 248 | 50 | 51 |
| windows10debloater | 35 | 8 | 8 |
| winutil | 117 | 23 | 24 |
| xd-antispy | 50 | 16 | 16 |

## Átomos

| Id | Qué hace | Objetivo | Dato | Fuentes | Microsoft | Riesgo |
|---|---|---|---|--:|---|---|
| `reg-a0539871c23b629d` | Desactivar la aceleración del mouse | `HKCU\Control Panel\Mouse` → `MouseSpeed` | REG_SZ `0` | 5 | relacionado | bajo |
| `reg-ca0fa49c76e6595c` | Ocultar Galería del panel del Explorador | `HKCU\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}` → `System.IsPinnedToNameSpaceTree` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-95f9a7d5504107df` | Ocultar Inicio del panel del Explorador | `HKCU\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}` → `System.IsPinnedToNameSpaceTree` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-e569ec3de4cf7ef4` | Activar el Modo de juego | `HKCU\Software\Microsoft\GameBar` → `AutoGameModeEnabled` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-dcab27f06403901f` | Quitar el aviso inicial de la barra de juegos | `HKCU\Software\Microsoft\GameBar` → `ShowStartupPanel` | REG_DWORD `0` | 4 | sin respaldo | bajo |
| `reg-529f85c03bff6292` | No abrir la barra de juegos con el control | `HKCU\Software\Microsoft\GameBar` → `UseNexusForGameBarEnabled` | REG_DWORD `0` | 4 | cambio | medio |
| `reg-e4b2cf7ae5537601` | No aprender de lo que escribís a mano | `HKCU\Software\Microsoft\InputPersonalization` → `RestrictImplicitInkCollection` | REG_DWORD `1` | 8 | cambio | medio |
| `reg-798dbbdf251e8bb1` | No aprender de lo que escribís con el teclado | `HKCU\Software\Microsoft\InputPersonalization` → `RestrictImplicitTextCollection` | REG_DWORD `1` | 8 | cambio | medio |
| `reg-76016d80952dcb7f` | No usar tus contactos para las sugerencias de escritura | `HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore` → `HarvestContacts` | REG_DWORD `0` | 9 | sin respaldo | medio |
| `reg-5af8eee3a21639b0` | Poner en cero la cantidad de pedidos de opinión | `HKCU\Software\Microsoft\Siuf\Rules` → `NumberOfSIUFInPeriod` | REG_DWORD `0` | 9 | cambio | bajo |
| `reg-2c6a1d0adb473681` | Poner en cero el tiempo entre pedidos de opinión | `HKCU\Software\Microsoft\Siuf\Rules` → `PeriodInNanoSeconds` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-f8ca846fba9f4910` | Desactivar el reconocimiento de voz en línea | `HKCU\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy` → `HasAccepted` | REG_DWORD `0` | 8 | cambio | medio |
| `reg-7b16d9901565d668` | Desactivar el identificador de publicidad | `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Enabled` | REG_DWORD `0` | 12 | relacionado | bajo |
| `reg-11d5a6e00f3cf787` | No agregar las aplicaciones promocionadas del fabricante | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `OemPreInstalledAppsEnabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-9c50ccb3285dd65a` | No agregar las aplicaciones promocionadas de Microsoft | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `PreInstalledAppsEnabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-8ce2083801fd4c95` | Quitar los textos sobre la imagen de bloqueo | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `RotatingLockScreenOverlayEnabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-eecbff5df42cdfc3` | No instalar aplicaciones sugeridas sin avisar | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SilentInstalledAppsEnabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-bfe89973b77fa1b7` | Quitar las ayudas emergentes sobre funciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SoftLandingEnabled` | REG_DWORD `0` | 5 | sin respaldo | bajo |
| `reg-da157436aecf5673` | No mostrar las novedades después de actualizar | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-310093Enabled` | REG_DWORD `0` | 8 | sin respaldo | bajo |
| `reg-3f5d8187529dee1f` | Quitar los consejos de la pantalla de bloqueo | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338387Enabled` | REG_DWORD `0` | 6 | sin respaldo | bajo |
| `reg-f5ef0a260740a48e` | Quitar los consejos de Windows | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338389Enabled` | REG_DWORD `0` | 7 | sin respaldo | bajo |
| `reg-ce5e79c54b9604ea` | Quitar las sugerencias de Configuración (1 de 3) | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-338393Enabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-735cf65a32843f26` | Quitar las sugerencias de Configuración (2 de 3) | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-353694Enabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-f504bb91336c2ecd` | Quitar las sugerencias de Configuración (3 de 3) | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SubscribedContent-353696Enabled` | REG_DWORD `0` | 9 | sin respaldo | bajo |
| `reg-b507fed3b670e7dc` | Mostrar los archivos ocultos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Hidden` | REG_DWORD `1` | 8 | relacionado | bajo |
| `reg-bc7f093c39f64942` | Mostrar las extensiones de los archivos | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `HideFileExt` | REG_DWORD `0` | 9 | relacionado | bajo |
| `reg-8ab34d60af0d8aba` | Abrir el Explorador en Este equipo | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `LaunchTo` | REG_DWORD `1` | 7 | sin respaldo | bajo |
| `reg-e40104c3f6e76cc4` | Quitar los avisos de servicios en la nube del Explorador | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowSyncProviderNotifications` | REG_DWORD `0` | 9 | sin respaldo | medio |
| `reg-690b345894a58fc8` | Ocultar el botón Vista de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowTaskViewButton` | REG_DWORD `0` | 9 | relacionado | bajo |
| `reg-6f4a47dabef15bca` | Quitar los avisos de cuenta del menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_AccountNotifications` | REG_DWORD `0` | 4 | sin respaldo | medio |
| `reg-4ea60cdaabb79f34` | Quitar las sugerencias del menú Inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_IrisRecommendations` | REG_DWORD `0` | 6 | cambio | bajo |
| `reg-cee817213f454dbe` | No registrar qué aplicaciones abrís | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_TrackProgs` | REG_DWORD `0` | 6 | cambio | medio |
| `reg-a5d43ce1f457b160` | Alinear a la izquierda los iconos de la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarAl` | REG_DWORD `0` | 7 | relacionado | bajo |
| `reg-9f0649ad21b19c42` | Agregar Finalizar tarea a la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings` → `TaskbarEndTask` | REG_DWORD `1` | 6 | relacionado | bajo |
| `reg-1b66e1483f00f997` | Desactivar las capturas de la barra de juegos | `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` → `AppCaptureEnabled` | REG_DWORD `0` | 6 | sin respaldo | medio |
| `reg-83a30c679523f67f` | Desactivar las notificaciones sugeridas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested` → `Enabled` | REG_DWORD `0` | 2 | sin respaldo | bajo |
| `reg-0d47678ed833c3e3` | Desactivar las experiencias personalizadas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy` → `TailoredExperiencesWithDiagnosticDataEnabled` | REG_DWORD `0` | 10 | relacionado | bajo |
| `reg-aa58ea9d7b739878` | Desactivar los avisos de las aplicaciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications` → `ToastEnabled` | REG_DWORD `0` | 4 | sin respaldo | medio |
| `reg-00a288ec22c7786e` | Quitar los resultados de Bing de la búsqueda | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `BingSearchEnabled` | REG_DWORD `0` | 7 | sin respaldo | bajo |
| `reg-c808cf3656af00d9` | Ocultar la búsqueda de la barra de tareas | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode` | REG_DWORD `0` | 7 | relacionado | bajo |
| `reg-751ca6fd29635d9f` | Mostrar la búsqueda solo como icono | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode` | REG_DWORD `1` | 5 | relacionado | bajo |
| `reg-5b2f19fafab8081a` | Usar el modo oscuro en las aplicaciones | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `AppsUseLightTheme` | REG_DWORD `0` | 6 | relacionado | bajo |
| `reg-1d9068da230966b9` | Desactivar las transparencias | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `EnableTransparency` | REG_DWORD `0` | 4 | cambio | bajo |
| `reg-85dc7e1b8cc9d506` | Usar el modo oscuro en Windows | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `SystemUsesLightTheme` | REG_DWORD `0` | 5 | relacionado | bajo |
| `reg-79ec36af2a606158` | No pedir que termines de configurar el equipo | `HKCU\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement` → `ScoobeSystemSettingEnabled` | REG_DWORD `0` | 7 | sin respaldo | bajo |
| `reg-4e50e2efe3f6a987` | No sugerir contenido de otras empresas | `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableThirdPartySuggestions` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-cc6a2e746b49a3e4` | Desactivar las sugerencias del cuadro de búsqueda | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchBoxSuggestions` | REG_DWORD `1` | 5 | cambio | medio |
| `reg-23cd5bc80a0c0065` | Desactivar la grabación de juegos | `HKCU\System\GameConfigStore` → `GameDVR_Enabled` | REG_DWORD `0` | 10 | sin respaldo | medio |
| `reg-f568f62be93da675` | Ajustar la indización al modo de energía | `HKLM\Software\Microsoft\Windows Search\Gather\Windows\SystemIndex` → `RespectPowerModes` | REG_DWORD `1` | 2 | sin respaldo | medio |
| `reg-43c430b78de88531` | Desactivar Cocreator en Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableCocreator` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-47672954b2b6f174` | Desactivar el borrado generativo de Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableGenerativeErase` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-8139a038ce59d497` | Desactivar el relleno generativo de Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableGenerativeFill` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-9aea14dce1eff7ba` | Desactivar el Creador de imágenes de Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableImageCreator` | REG_DWORD `1` | 3 | cambio | bajo |
| `reg-dbcc0fea57730d3e` | Desactivar Quitar fondo en Paint | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Paint` → `DisableRemoveBackground` | REG_DWORD `1` | 2 | sin respaldo | bajo |
| `reg-937e653bc751f875` | Desactivar los widgets | `HKLM\Software\Policies\Microsoft\Dsh` → `AllowNewsAndInterests` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-a3720f5c1e8fb55c` | Desactivar el tablero de widgets | `HKLM\Software\Policies\Microsoft\Dsh` → `DisableWidgetsBoard` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-c395a65a0f11beaf` | Quitar los widgets de la pantalla de bloqueo | `HKLM\Software\Policies\Microsoft\Dsh` → `DisableWidgetsOnLockScreen` | REG_DWORD `1` | 1 | cambio | bajo |
| `reg-461d671c04c48585` | Quitar los sitios web recomendados de Inicio | `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `HideRecommendedPersonalizedSites` | REG_DWORD `1` | 2 | cambio | bajo |
| `reg-a67cf2b0d587b621` | Bloquear la grabación y transmisión de juegos | `HKLM\Software\Policies\Microsoft\Windows\GameDVR` → `AllowGameDVR` | REG_DWORD `0` | 6 | cambio | medio |
| `reg-5fa0b7dc5a5cbc29` | No buscar en la nube | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AllowCloudSearch` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-095c19f5c479fb2c` | No usar la ubicación en la búsqueda | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AllowSearchToUseLocation` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-5aafa655c83e8d9a` | Quitar los destacados de la búsqueda | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `EnableDynamicContentInWSB` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-5e5e3f4215f696db` | Pausar la indización con batería | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `PreventIndexOnBattery` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-43820ae7fe04bca8` | Impedir las consultas remotas al índice | `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `PreventRemoteQueries` | REG_DWORD `1` | 1 | cambio | medio |
| `reg-4ef170d5a87eb506` | Desactivar Click to Do | `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableClickToDo` | REG_DWORD `1` | 3 | cambio | bajo |

## Excluidos (P-24)

Grupos ya decididos por completo: Copilot, Recall e IA, Widgets, Sugerencias y publicidad, Búsqueda, Barra de juegos y grabación. Cada valor de esos grupos está en el
catálogo o en esta sección.

| Motivo | Valores |
|---|--:|
| Una sola fuente, sin el cambio exacto en Microsoft | 45 |
| Otra edición de Windows | 16 |
| Windows 11 lo ignora | 15 |
| Repetido | 10 |
| Las fuentes se contradicen | 7 |
| Sin efecto propio | 7 |
| Borra datos que no se recuperan | 3 |
| No se sabe qué hace | 3 |
| Debilita la seguridad (P-31) | 1 |
| Se decide en otra tanda | 1 |

| Valor | Datos que ponen las fuentes | Motivo |
|---|---|---|
| `HKCU\Control Panel\Accessibility\StickyKeys` → `Flags` | `REG_SZ 506` (5); `REG_DWORD 506` (2); `REG_DWORD 58` (1); `REG_SZ 0` (1) | Las fuentes se contradicen: Las fuentes difieren en el tipo (REG_DWORD y REG_SZ) y el valor junta varias banderas: escribirlo entero apaga Teclas especiales a quien las necesita. |
| `HKCU\Control Panel\Mouse` → `MouseThreshold1` | `REG_SZ 0` (5); `REG_DWORD 0` (1); `REG_SZ 6` (1) | Sin efecto propio: Con MouseSpeed en 0 no hay aceleración y Windows no usa los umbrales (Microsoft, mouse_event). |
| `HKCU\Control Panel\Mouse` → `MouseThreshold2` | `REG_SZ 0` (5); `REG_DWORD 0` (1); `REG_SZ 10` (1) | Sin efecto propio: Con MouseSpeed en 0 no hay aceleración y Windows no usa los umbrales (Microsoft, mouse_event). |
| `HKCU\Software\Microsoft\GameBar` → `AllowAutoGameMode` | `REG_DWORD 1` (2); `REG_DWORD 0` (1) | Sin efecto propio: Nombre anterior del Modo de juego: el que documenta Microsoft es AutoGameModeEnabled. |
| `HKCU\SOFTWARE\Microsoft\GameBar` → `GamePanelStartupTipIndex` | `REG_DWORD 3` (1); `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Id` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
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
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `CopilotPWAPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `RecallPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowCopilotButton` | `REG_DWORD 0` (4) | Windows 11 lo ignora: Mostraba el botón del panel Copilot, reemplazado por una aplicación común que se desancla como cualquier otra. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowCopilotNudges` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarDa` | `REG_DWORD 0` (5) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband\AuxilliaryPins` → `CopilotPWAPin` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` → `AudioCaptureEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` → `CursorCaptureEnabled` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings` → `AutoOpenCopilotLargeScreens` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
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
| `HKCU\Software\Microsoft\Windows\Shell\Copilot\BingChat` → `IsUserEligible` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows` → `DisableSearchBoxSuggestions` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `ConfigureWindowsSpotlight` | `REG_DWORD 2` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableSpotlightCollectionOnDesktop` | `REG_DWORD 1` (1); `eliminar_valor` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableTailoredExperiencesWithDiagnosticData` | `REG_DWORD 1` (3) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightFeatures` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightOnActionCenter` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightOnSettings` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsSpotlightWindowsWelcomeExperience` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `IncludeEnterpriseSpotlight` | `REG_DWORD 0` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKCU\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableAIDataAnalysis` | `REG_DWORD 1` (3) | Borra datos que no se recuperan: Microsoft dice que al activarla se borran las capturas de Recall ya guardadas: el valor se repone, las capturas no. |
| `HKCU\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableClickToDo` | `REG_DWORD 1` (2); `eliminar_valor` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKCU\Software\Policies\Microsoft\Windows\WindowsCopilot` → `TurnOffWindowsCopilot` | `REG_DWORD 1` (5) | Windows 11 lo ignora: Era para el panel Copilot. Microsoft la marca obsoleta y dice que no rige para la aplicación Copilot actual (policy-csp-windowsai). |
| `HKCU\System\GameConfigStore` → `GameDVR_DSEBehavior` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `GameDVR_DXGIHonorFSEWindowsCompatible` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Las fuentes se contradicen: Unas fuentes ponen 0 y otra 1, y Microsoft no lo documenta. |
| `HKCU\System\GameConfigStore` → `GameDVR_EFSEFeatureFlags` | `REG_DWORD 0` (2) | Las fuentes se contradicen: Solo sirve junto con otros valores de GameConfigStore en los que las fuentes se contradicen. |
| `HKCU\System\GameConfigStore` → `GameDVR_FSEBehavior` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `GameDVR_FSEBehaviorMode` | `REG_DWORD 2` (6) | Las fuentes se contradicen: Solo sirve junto con otros valores de GameConfigStore en los que las fuentes se contradicen. |
| `HKCU\System\GameConfigStore` → `GameDVR_HonorUserFSEBehaviorMode` | `REG_DWORD 0` (2); `REG_DWORD 1` (1) | Las fuentes se contradicen: Unas fuentes ponen 0 y otra 1, y Microsoft no lo documenta. |
| `HKCU\System\GameConfigStore` → `Win32_AutoGameModeDefaultProfile` | `REG_BINARY 0100010000000000000000000…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKCU\System\GameConfigStore` → `Win32_GameModeRelatedProcesses` | `REG_BINARY 0100000000000000000000000…` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR` → `value` | `REG_DWORD 0` (3); `REG_DWORD 1` (1) | Sin efecto propio: Es una copia interna de las directivas: la vía que documenta Microsoft es AllowGameDVR en Policies. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Enabled` | `REG_DWORD 0` (4); `REG_DWORD 1` (1) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Id` | `eliminar_valor` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\generativeAI` → `Value` | `REG_SZ Deny` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CPSS\DevicePolicy\TailoredExperiencesWithDiagnosticDataEnabled` → `DefaultValue` | `REG_DWORD 0` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter` → `ActivationType` | `REG_DWORD 0` (1); `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\WinStore.Tasks.WindowsSearchTask` → `ActivationType` | `REG_DWORD 4294967295` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\WinStore.Tasks.WindowsSearchTask` → `Server` | `REG_SZ ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\PCHealth\HelpSvc` → `MicrosoftKBSearch` | `REG_DWORD 0` (1) | Windows 11 lo ignora: Es de componentes de Windows XP que ya no existen. |
| `HKLM\Software\Policies\Microsoft\SearchCompanion` → `DisableContentFileUpdates` | `REG_DWORD 1` (1) | Windows 11 lo ignora: Es de componentes de Windows XP que ya no existen. |
| `HKLM\Software\Policies\Microsoft\Windows\AdvertisingInfo` → `DisabledByGroupPolicy` | `REG_DWORD 1` (5) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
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
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchBoxSuggestions` | `REG_DWORD 1` (5) | Repetido: Hace lo mismo que otra opción que ya está en el catálogo. |
| `HKLM\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchHistory` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AllowIndexingEncryptedStoresOrItems` | `REG_DWORD 0` (1) | Sin efecto propio: Es lo que Windows ya hace si nadie lo cambia. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `AlwaysUseAutoLangDetection` | `REG_DWORD 0` (1) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `ConnectedSearchPrivacy` | `REG_DWORD 3` (2) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `ConnectedSearchUseWeb` | `REG_DWORD 0` (4) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `ConnectedSearchUseWebOverMeteredConnections` | `REG_DWORD 0` (3) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\Software\Policies\Microsoft\Windows\Windows Search` → `DisableWebSearch` | `REG_DWORD 1` (5) | Windows 11 lo ignora: La plantilla de Microsoft la limita a Windows 8.1 o a un buscador anterior. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search` → `PreventUnwantedAddIns` | `REG_SZ  ` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `AllowRecallEnablement` | `REG_DWORD 0` (3) | Borra datos que no se recuperan: Microsoft dice que al activarla se borran las capturas de Recall ya guardadas: el valor se repone, las capturas no. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableAIDataAnalysis` | `REG_DWORD 1` (6) | Borra datos que no se recuperan: Microsoft dice que al activarla se borran las capturas de Recall ya guardadas: el valor se repone, las capturas no. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `DisableSettingsAgent` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsAI` → `RemoveMicrosoftCopilotApp` | `REG_DWORD 1` (1) | Otra edición de Windows: Microsoft indica en su CSP que no rige en Pro. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI` → `TurnOffSavingSnapshots` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot` → `DisableAIDataAnalysis` | `REG_DWORD 1` (1) | Una sola fuente, sin el cambio exacto en Microsoft |
| `HKLM\Software\Policies\Microsoft\Windows\WindowsCopilot` → `TurnOffWindowsCopilot` | `REG_DWORD 1` (4) | Windows 11 lo ignora: Era para el panel Copilot. Microsoft la marca obsoleta y dice que no rige para la aplicación Copilot actual (policy-csp-windowsai). |

Quedan 1140 valores que aplicarían a Windows 11 Pro x64, en los grupos que faltan; 300 están en dos o más fuentes.

## Comparación del dato entre fuentes

De los valores publicados, en 22 las fuentes ponen más de un dato. Entre paréntesis, cuántas fuentes:

| Valor | Datos |
|---|---|
| `HKCU\control panel\mouse` → `mousespeed` | `REG_SZ 0` (5); `REG_DWORD 0` (1); `REG_SZ 1` (1) |
| `HKCU\software\microsoft\gamebar` → `autogamemodeenabled` | `REG_DWORD 1` (3); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\gamebar` → `showstartuppanel` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\gamebar` → `usenexusforgamebarenabled` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\inputpersonalization` → `restrictimplicitinkcollection` | `REG_DWORD 1` (8); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\inputpersonalization` → `restrictimplicittextcollection` | `REG_DWORD 1` (8); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\inputpersonalization\traineddatastore` → `harvestcontacts` | `REG_DWORD 0` (9); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\siuf\rules` → `periodinnanoseconds` | `eliminar_valor` (5); `REG_DWORD 0` (3); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\contentdeliverymanager` → `subscribedcontent-338389enabled` | `REG_DWORD 0` (7); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `hidden` | `REG_DWORD 1` (8); `REG_DWORD 0` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `hidefileext` | `REG_DWORD 0` (9); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `launchto` | `REG_DWORD 1` (7); `REG_DWORD 2` (1); `REG_DWORD 3` (1); `REG_DWORD 4` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `showtaskviewbutton` | `REG_DWORD 0` (9); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\explorer\advanced` → `taskbaral` | `REG_DWORD 0` (7); `REG_DWORD 1` (2) |
| `HKCU\software\microsoft\windows\currentversion\gamedvr` → `appcaptureenabled` | `REG_DWORD 0` (6); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\pushnotifications` → `toastenabled` | `REG_DWORD 0` (4); `eliminar_valor` (1) |
| `HKCU\software\microsoft\windows\currentversion\search` → `bingsearchenabled` | `REG_DWORD 0` (7); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\search` → `searchboxtaskbarmode` | `REG_DWORD 0` (7); `REG_DWORD 1` (5); `REG_DWORD 2` (1); `REG_DWORD 3` (1) |
| `HKCU\software\microsoft\windows\currentversion\themes\personalize` → `appsuselighttheme` | `REG_DWORD 0` (6); `REG_DWORD 1` (1) |
| `HKCU\software\microsoft\windows\currentversion\themes\personalize` → `systemuseslighttheme` | `REG_DWORD 0` (5); `REG_DWORD 1` (1) |
| `HKCU\system\gameconfigstore` → `gamedvr_enabled` | `REG_DWORD 0` (10); `REG_DWORD 1` (1) |
| `HKLM\software\policies\microsoft\windows\windows search` → `allowcloudsearch` | `REG_DWORD 0` (3); `REG_DWORD 2` (1) |
