# Cobertura de la extracción de registro HKCU (T-006)

Generado por `python -I herramientas/pipeline/extraer.py`: no se edita a mano. Lo que se publica, lo que se excluye y
los textos se deciden en [`decisiones/registro-hkcu.json`](decisiones/registro-hkcu.json). El control de textos
copiados solo ve frases iguales en el mismo idioma: no detecta traducciones.

## Métricas

| Métrica | Resultado |
|---|--:|
| Átomos | 26 |
| Sobre valores de registro distintos | 25 |
| Respaldados por 3 proyectos | 22 |
| Respaldados por 2 proyectos | 3 |
| Respaldados solo por Microsoft | 1 |
| Microsoft documenta el cambio exacto (RF-14) | 9 (34 %) |
| Microsoft documenta la función, no este cambio exacto | 12 (46 %) |
| Sin documentación de Microsoft | 5 (19 %) |
| SHA-256 de `catalogo/atomos/registro.json` | `d0544b157cb19511390fd75fa53a80982b527d1b5f9633f31f7cf53b7ae5080c` |

## Por fuente (regla R14)

"Valores HKCU" cuenta claves y nombres distintos que la fuente cambia. "Único respaldo" son los átomos que no tienen otro
proyecto ni el cambio exacto en Microsoft.

| Fuente | Valores HKCU | En el catálogo | Cobertura | Átomos en los que figura | Único respaldo |
|---|--:|--:|--:|--:|--:|
| bloatynosy | 81 | 24 | 29 % | 25 | 0 |
| win11debloat | 90 | 24 | 26 % | 25 | 0 |
| winutil | 54 | 21 | 38 % | 22 | 0 |

## Átomos

| Id | Qué hace | Objetivo | Dato | Fuentes | Microsoft | Riesgo |
|---|---|---|---|--:|---|---|
| `reg-a0539871c23b629d` | Desactivar la aceleración del mouse | `Control Panel\Mouse` → `MouseSpeed` | REG_SZ `0` | 3 | relacionado | bajo |
| `reg-ca0fa49c76e6595c` | Ocultar Galería del panel del Explorador | `Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}` → `System.IsPinnedToNameSpaceTree` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-95f9a7d5504107df` | Ocultar Inicio del panel del Explorador | `Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}` → `System.IsPinnedToNameSpaceTree` | REG_DWORD `0` | 3 | sin respaldo | bajo |
| `reg-529f85c03bff6292` | No abrir la barra de juegos con el control | `Software\Microsoft\GameBar` → `UseNexusForGameBarEnabled` | REG_DWORD `0` | 2 | cambio | medio |
| `reg-e4b2cf7ae5537601` | No aprender de lo que escribís a mano | `Software\Microsoft\InputPersonalization` → `RestrictImplicitInkCollection` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-798dbbdf251e8bb1` | No aprender de lo que escribís con el teclado | `Software\Microsoft\InputPersonalization` → `RestrictImplicitTextCollection` | REG_DWORD `1` | 3 | cambio | medio |
| `reg-76016d80952dcb7f` | No usar tus contactos para las sugerencias de escritura | `Software\Microsoft\InputPersonalization\TrainedDataStore` → `HarvestContacts` | REG_DWORD `0` | 3 | sin respaldo | medio |
| `reg-5af8eee3a21639b0` | Poner en cero la cantidad de pedidos de opinión | `Software\Microsoft\Siuf\Rules` → `NumberOfSIUFInPeriod` | REG_DWORD `0` | 3 | cambio | bajo |
| `reg-2c6a1d0adb473681` | Poner en cero el tiempo entre pedidos de opinión | `Software\Microsoft\Siuf\Rules` → `PeriodInNanoSeconds` | REG_DWORD `0` | 0 | cambio | bajo |
| `reg-f8ca846fba9f4910` | Desactivar el reconocimiento de voz en línea | `Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy` → `HasAccepted` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-7b16d9901565d668` | Desactivar el identificador de publicidad | `Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Enabled` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-b507fed3b670e7dc` | Mostrar los archivos ocultos | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Hidden` | REG_DWORD `1` | 3 | relacionado | bajo |
| `reg-bc7f093c39f64942` | Mostrar las extensiones de los archivos | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `HideFileExt` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-8ab34d60af0d8aba` | Abrir el Explorador en Este equipo | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `LaunchTo` | REG_DWORD `1` | 3 | sin respaldo | bajo |
| `reg-690b345894a58fc8` | Ocultar el botón Vista de tareas | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `ShowTaskViewButton` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-4ea60cdaabb79f34` | Quitar las sugerencias del menú Inicio | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_IrisRecommendations` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-cee817213f454dbe` | No registrar qué aplicaciones abrís | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `Start_TrackProgs` | REG_DWORD `0` | 3 | cambio | medio |
| `reg-a5d43ce1f457b160` | Alinear a la izquierda los iconos de la barra de tareas | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `TaskbarAl` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-9f0649ad21b19c42` | Agregar Finalizar tarea a la barra de tareas | `Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings` → `TaskbarEndTask` | REG_DWORD `1` | 3 | relacionado | bajo |
| `reg-0d47678ed833c3e3` | Desactivar las experiencias personalizadas | `Software\Microsoft\Windows\CurrentVersion\Privacy` → `TailoredExperiencesWithDiagnosticDataEnabled` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-aa58ea9d7b739878` | Desactivar los avisos de las aplicaciones | `Software\Microsoft\Windows\CurrentVersion\PushNotifications` → `ToastEnabled` | REG_DWORD `0` | 3 | sin respaldo | medio |
| `reg-c808cf3656af00d9` | Ocultar la búsqueda de la barra de tareas | `Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-751ca6fd29635d9f` | Mostrar la búsqueda solo como icono | `Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode` | REG_DWORD `1` | 3 | relacionado | bajo |
| `reg-5b2f19fafab8081a` | Usar el modo oscuro en las aplicaciones | `Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `AppsUseLightTheme` | REG_DWORD `0` | 3 | relacionado | bajo |
| `reg-1d9068da230966b9` | Desactivar las transparencias | `Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `EnableTransparency` | REG_DWORD `0` | 2 | cambio | bajo |
| `reg-85dc7e1b8cc9d506` | Usar el modo oscuro en Windows | `Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `SystemUsesLightTheme` | REG_DWORD `0` | 3 | relacionado | bajo |

## Excluidos

| Valor | Motivo |
|---|---|
| `Control Panel\Accessibility\StickyKeys` → `Flags` | Las fuentes difieren en el tipo: winutil escribe REG_DWORD y las otras dos, REG_SZ. Además el valor es un conjunto de banderas: escribir 506 entero pisa las demás preferencias de Teclas especiales y las apaga a quien las necesita. El contrato no expresa el cambio de una sola bandera. |
| `Control Panel\Mouse` → `MouseThreshold1` | No tiene efecto propio: con MouseSpeed en 0 no hay aceleración y Windows no usa los umbrales (Microsoft, mouse_event). |
| `Control Panel\Mouse` → `MouseThreshold2` | No tiene efecto propio: con MouseSpeed en 0 no hay aceleración y Windows no usa los umbrales (Microsoft, mouse_event). |

Quedan 109 valores sin decidir, para las próximas rebanadas: 36 están en dos
fuentes y 73 en una sola. Se exige decisión solo sobre los que están en las 3.

## Comparación del dato entre fuentes

De 137 valores distintos, 64 están en dos o más fuentes. En 62 hay al menos un cambio que hacen igual
todas las que lo tocan. Estos 2 no coinciden:

| Valor | bloatynosy | win11debloat | winutil |
|---|---|---|---|
| `control panel\accessibility\stickykeys` → `flags` | REG_SZ 506 | REG_SZ 506 | REG_DWORD 506 / REG_DWORD 58 |
| `control panel\desktop` → `menushowdelay` | REG_SZ 10 | — | REG_SZ 200 |
