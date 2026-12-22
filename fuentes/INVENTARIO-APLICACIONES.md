# Aplicaciones, características, capacidades y comandos en las fuentes (T-017)

Generado por `python -I herramientas/pipeline/aplicaciones.py`: no se edita a mano. Son hechos leídos de las fuentes. Cómo se
vuelve a instalar cada aplicación y qué rompe se escribe a mano en [`decisiones/aplicaciones.json`](decisiones/aplicaciones.json).
Entre paréntesis, cuántas fuentes. Un nombre con `*` en la fuente se cuenta sin el `*`.

## Cómo se vuelve atrás

- **Quitar una aplicación para las cuentas** deja el paquete en el equipo si sigue aprovisionado: se vuelve a registrar sin internet.
- **Quitar el aprovisionamiento** borra el paquete: solo vuelve desde la Tienda, y si no está en la Tienda no vuelve.
- **Apagar una característica** deja sus archivos: se vuelve a encender sin internet. Quitarla del todo (`/Remove`) no lo usa ninguna fuente leída.
- **Quitar una capacidad** borra sus archivos: vuelve solo desde Windows Update o un medio de instalación.

## Por fuente

| Fuente | Aplicaciones | Características | Capacidades | Comandos | Sin resolver |
|---|--:|--:|--:|--:|--:|
| atlas | 50 | 1 | 0 | 4 | 1 |
| bleachbit | 0 | 0 | 0 | 0 | 0 |
| bloatynosy | 27 | 0 | 0 | 0 | 0 |
| debloat-windows-10 | 87 | 0 | 0 | 3 | 0 |
| optimizer | 0 | 0 | 0 | 1 | 0 |
| privacy-sexy | 74 | 31 | 50 | 7 | 1 |
| revi-playbook | 45 | 8 | 0 | 6 | 2 |
| sophia | 0 | 5 | 3 | 1 | 0 |
| thisiswin11 | 0 | 3 | 0 | 1 | 0 |
| tiny11builder | 50 | 1 | 0 | 1 | 0 |
| win11debloat | 132 | 3 | 0 | 1 | 2 |
| windows10debloater | 33 | 1 | 0 | 0 | 0 |
| winutil | 36 | 1 | 0 | 5 | 0 |
| xd-antispy | 107 | 1 | 0 | 0 | 0 |
| **Distintos** | 228 | 38 | 51 | 13 | |
| **En 2 o más fuentes** | 117 | 14 | 2 | 10 | |

Sin lista de aplicaciones: `bleachbit` (no toca aplicaciones); `optimizer` (elige las aplicaciones en pantalla, sin lista escrita); `sophia` (elige las aplicaciones en pantalla; solo trae listas de las que no marca); `thisiswin11` (elige las aplicaciones en pantalla, sin lista escrita).

De las 117 aplicaciones en 2 o más fuentes: 40 vienen en la imagen y vuelven sin internet si solo se quitan para las cuentas (4 de ellas no están en la Tienda), 44 vuelven solo desde la Tienda, 33 no vuelven y 0 quedan sin clasificar. Rompen algo conocido y se descartan: 12.

Cómo vuelve cada aplicación de 2 o más fuentes en Windows 11 24H2 y qué rompe. Es lo que se sabe hoy, sin medir: la Tienda cambia, así que se confirma en la VM antes de la rebanada (PENDIENTE-EN-VM).

## Aplicaciones (AppX y MSIX)

| Nombre | Fuentes | Qué hacen | Se reinstala | Rompe |
|---|--:|---|---|---|
| `Microsoft.BingNews` | 10 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.GetHelp` | 10 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.MicrosoftOfficeHub` | 10 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.MicrosoftSolitaireCollection` | 10 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.WindowsFeedbackHub` | 10 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.BingWeather` | 9 | quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_todo (4: atlas, debloat-windows-10, revi-playbook, win11debloat); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.Getstarted` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.Microsoft3DViewer` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.Office.OneNote` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Solo Tienda |  |
| `Microsoft.People` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.SkypeApp` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.WindowsAlarms` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.WindowsMaps` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.WindowsSoundRecorder` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.ZuneMusic` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda | el Reproductor multimedia, que abre la música y los videos |
| `Microsoft.ZuneVideo` | 9 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (3: privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.549981C3F5F10` | 8 | quitar_todo (4: atlas, debloat-windows-10, revi-playbook, win11debloat); quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.WindowsCamera` | 8 | quitar_todo (4: atlas, debloat-windows-10, revi-playbook, win11debloat); quitar (3: privacy-sexy, winutil, xd-antispy); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `microsoft.windowscommunicationsapps` | 8 | quitar_todo (5: atlas, debloat-windows-10, revi-playbook, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.YourPhone` | 8 | quitar (4: bloatynosy, privacy-sexy, winutil, xd-antispy); quitar_todo (3: debloat-windows-10, revi-playbook, win11debloat); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Clipchamp.Clipchamp` | 7 | quitar (3: bloatynosy, winutil, xd-antispy); quitar_todo (3: atlas, revi-playbook, win11debloat); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.MixedReality.Portal` | 7 | quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_todo (3: atlas, debloat-windows-10, win11debloat); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.Xbox.TCUI` | 7 | quitar (3: privacy-sexy, winutil, xd-antispy); quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda | el inicio de sesión de Xbox dentro de los juegos |
| `Microsoft.XboxApp` | 7 | quitar_todo (4: atlas, debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.XboxSpeechToTextOverlay` | 7 | quitar (3: privacy-sexy, winutil, xd-antispy); quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `SpotifyAB.SpotifyMusic` | 7 | quitar_todo (4: atlas, debloat-windows-10, revi-playbook, win11debloat); quitar (3: bloatynosy, privacy-sexy, xd-antispy) | Solo Tienda |  |
| `Microsoft.BingFinance` | 6 | quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_todo (3: atlas, debloat-windows-10, win11debloat) | No |  |
| `Microsoft.BingSearch` | 6 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (2: bloatynosy, winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.BingSports` | 6 | quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_todo (3: atlas, debloat-windows-10, win11debloat) | No |  |
| `Microsoft.MicrosoftStickyNotes` | 6 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (2: privacy-sexy, winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.MSPaint` | 6 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (2: bloatynosy, privacy-sexy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.OneConnect` | 6 | quitar_todo (4: atlas, debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy) | No |  |
| `Microsoft.OutlookForWindows` | 6 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (2: privacy-sexy, winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.ScreenSketch` | 6 | quitar (3: privacy-sexy, winutil, xd-antispy); quitar_todo (3: atlas, debloat-windows-10, win11debloat) | Sin internet; sin aprovisionar, Tienda | Recortes y Win+Mayús+S |
| `Microsoft.Todos` | 6 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (2: privacy-sexy, winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.Wallet` | 6 | quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_todo (2: atlas, debloat-windows-10); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.XboxGameOverlay` | 6 | quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy); quitar_aprovisionado (1: tiny11builder) | No |  |
| `Microsoft.XboxGamingOverlay` | 6 | quitar (3: privacy-sexy, winutil, xd-antispy); quitar_todo (2: debloat-windows-10, win11debloat); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.3DBuilder` | 5 | quitar (3: bloatynosy, privacy-sexy, xd-antispy); quitar_todo (2: debloat-windows-10, win11debloat) | No |  |
| `Microsoft.Messaging` | 5 | quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy) | No |  |
| `Microsoft.NetworkSpeedTest` | 5 | quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy) | Solo Tienda |  |
| `Microsoft.Office.Sway` | 5 | quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy) | Solo Tienda |  |
| `Microsoft.PowerAutomateDesktop` | 5 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (1: winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.Print3D` | 5 | quitar_todo (3: debloat-windows-10, win11debloat, windows10debloater); quitar (2: privacy-sexy, xd-antispy) | No |  |
| `Microsoft.StartExperiencesApp` | 5 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (1: winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, no |  |
| `Microsoft.XboxIdentityProvider` | 5 | quitar (2: privacy-sexy, winutil); quitar_todo (2: win11debloat, windows10debloater); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda | el inicio de sesión de Xbox dentro de los juegos |
| `MicrosoftCorporationII.QuickAssist` | 5 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (1: winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `MicrosoftWindows.Client.WebExperience` | 5 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (2: privacy-sexy, winutil) | Sin internet; sin aprovisionar, Tienda |  |
| `king.com.CandyCrushSaga` | 4 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (2: debloat-windows-10, win11debloat) | Solo Tienda |  |
| `king.com.CandyCrushSodaSaga` | 4 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (2: debloat-windows-10, win11debloat) | Solo Tienda |  |
| `Microsoft.GamingApp` | 4 | quitar (2: privacy-sexy, winutil); quitar_aprovisionado (1: tiny11builder); quitar_todo (1: win11debloat) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.MicrosoftPowerBIForWindows` | 4 | quitar_todo (3: debloat-windows-10, revi-playbook, win11debloat); quitar (1: xd-antispy) | No |  |
| `Microsoft.Paint` | 4 | quitar_todo (2: atlas, win11debloat); quitar (1: winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda | Paint |
| `Microsoft.Whiteboard` | 4 | quitar_todo (4: atlas, revi-playbook, win11debloat, windows10debloater) | Solo Tienda |  |
| `Microsoft.WidgetsPlatformRuntime` | 4 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar (1: winutil) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.Windows.DevHome` | 4 | quitar_todo (2: atlas, win11debloat); quitar (1: winutil); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, no |  |
| `MicrosoftCorporationII.MicrosoftFamily` | 4 | quitar_todo (3: atlas, revi-playbook, win11debloat); quitar_aprovisionado (1: tiny11builder) | Sin internet; sin aprovisionar, Tienda |  |
| `MicrosoftWindows.CrossDevice` | 4 | quitar (2: privacy-sexy, winutil); quitar_todo (2: revi-playbook, win11debloat) | Sin internet; sin aprovisionar, Tienda |  |
| `46928bounde.EclipseManager` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `4DF9E0F8.Netflix` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | Solo Tienda |  |
| `9E2F88E3.Twitter` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `ActiproSoftwareLLC.562882FEEB491` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `AdobeSystemsIncorporated.AdobePhotoshopExpress` | 3 | quitar_todo (2: win11debloat, windows10debloater); quitar (1: privacy-sexy) | Solo Tienda |  |
| `BytedancePte.Ltd.TikTok` | 3 | quitar (2: bloatynosy, xd-antispy); quitar_todo (1: win11debloat) | Solo Tienda |  |
| `ClearChannelRadioDigital.iHeartRadio` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `D5EA27B7.Duolingo-LearnLanguagesforFree` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Disney.37853FC22B2CE` | 3 | quitar_todo (2: atlas, win11debloat); quitar (1: bloatynosy) | Solo Tienda |  |
| `DolbyLaboratories.DolbyAccess` | 3 | quitar (1: xd-antispy); quitar_aprovisionado (1: tiny11builder); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Facebook.Facebook` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | No |  |
| `Flipboard.Flipboard` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `king.com.BubbleWitch3Saga` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | Solo Tienda |  |
| `Microsoft.Appconnector` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `Microsoft.BingFoodAndDrink` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | No |  |
| `Microsoft.BingHealthAndFitness` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | No |  |
| `Microsoft.BingTranslator` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | Solo Tienda |  |
| `Microsoft.BingTravel` | 3 | quitar_todo (2: debloat-windows-10, win11debloat); quitar (1: xd-antispy) | No |  |
| `Microsoft.CommsPhone` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `Microsoft.Copilot` | 3 | quitar (1: winutil); quitar_aprovisionado (1: tiny11builder); quitar_todo (1: atlas) | Sin internet; sin aprovisionar, Tienda |  |
| `Microsoft.MinecraftUWP` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Microsoft.RemoteDesktop` | 3 | quitar_todo (2: win11debloat, windows10debloater); quitar (1: privacy-sexy) | No |  |
| `Microsoft.Windows.Photos` | 3 | quitar (2: privacy-sexy, winutil); quitar_todo (1: win11debloat) | Sin internet; sin aprovisionar, Tienda | el visor de imágenes predeterminado |
| `Microsoft.WindowsCalculator` | 3 | quitar (2: privacy-sexy, winutil); quitar_todo (1: win11debloat) | Sin internet; sin aprovisionar, Tienda | la Calculadora |
| `Microsoft.WindowsPhone` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `PandoraMediaInc.29680B314EFC2` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `ShazamEntertainmentLtd.Shazam` | 3 | quitar (2: privacy-sexy, xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `2FE3CB00.PicsArt-PhotoStudio` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `613EBCEA.PolarrPhotoEditorAcademicEdition` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `6Wunderkinder.Wunderlist` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `7EE7776C.LinkedInforWindows` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `89006A2E.AutodeskSketchBook` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `A278AB0D.DisneyMagicKingdoms` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `A278AB0D.MarchofEmpires` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `AmazonVideo.PrimeVideo` | 2 | quitar (1: bloatynosy); quitar_todo (1: win11debloat) | Solo Tienda |  |
| `CAF9E577.Plex` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `D52A8D61.FarmVille2CountryEscape` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `DB6EA5DB.CyberLinkMediaSuiteEssentials` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Drawboard.DrawboardPDF` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Fitbit.FitbitCoach` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `flaregamesGmbH.RoyalRevolt2` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `GAMELOFTSA.Asphalt8Airborne` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `KeeperSecurityInc.Keeper` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Microsoft.ConnectivityStore` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `Microsoft.GamingServices` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda | los juegos de Xbox y Game Pass no abren |
| `Microsoft.News` | 2 | quitar (1: xd-antispy); quitar_todo (1: windows10debloater) | No |  |
| `Microsoft.StorePurchaseApp` | 2 | quitar (1: privacy-sexy); quitar_todo (1: windows10debloater) | Sin internet; sin aprovisionar, no | las compras en la Tienda y dentro de las aplicaciones |
| `Microsoft.Teams` | 2 | quitar (2: bloatynosy, xd-antispy) | Solo Tienda |  |
| `Microsoft.WindowsNotepad` | 2 | quitar (1: winutil); quitar_todo (1: win11debloat) | Sin internet; sin aprovisionar, Tienda | el Bloc de notas, que abre los .txt |
| `Microsoft.WindowsReadingList` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | No |  |
| `Microsoft.WindowsStore` | 2 | quitar (1: privacy-sexy); quitar_todo (1: win11debloat) | Sin internet; sin aprovisionar, no | la Tienda: no se instalan ni se actualizan aplicaciones |
| `Microsoft.WindowsTerminal` | 2 | quitar_aprovisionado (1: tiny11builder); quitar_todo (1: win11debloat) | Sin internet; sin aprovisionar, Tienda | la consola predeterminada de Windows 11 |
| `NORDCURRENT.COOKINGFEVER` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `Playtika.CaesarsSlotsFreeCasino` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `SlingTVLLC.SlingTV` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `ThumbmunkeysLtd.PhototasticCollage` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `TuneIn.TuneInRadio` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `WinZipComputing.WinZipUniversal` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `XINGAG.XING` | 2 | quitar (1: xd-antispy); quitar_todo (1: debloat-windows-10) | Solo Tienda |  |
| `9426MICRO-STARINTERNATION.BusinessCenter` | 1 | quitar_todo (1: win11debloat) |  |  |
| `9426MICRO-STARINTERNATION.MSICenter` | 1 | quitar_todo (1: win11debloat) |  |  |
| `A025C540.Yandex.Music` | 1 | quitar_todo (1: debloat-windows-10) |  |  |
| `AcerIncorporated.AcerCareCenterS` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AcerIncorporated.AcerRegistration` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPAIExperienceCenter` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPConnectedMusic` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPConnectedPhotopoweredbySnapfish` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPDesktopSupportUtilities` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPEasyClean` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPFileViewer` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPJumpStarts` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPPCHardwareDiagnosticsWindows` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPPowerManager` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPPrinterControl` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPPrivacySettings` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPQuickDrop` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPQuickTouch` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPRegistration` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPSupportAssistant` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPSureShieldAI` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPSystemInformation` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPWelcome` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.HPWorkWell` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.myHP` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AD2F1837.OMENCommandCenter` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Amazon.com.Amazon` | 1 | quitar_todo (1: win11debloat) |  |  |
| `AppUp.IntelManagementandSecurityStatus` | 1 | quitar_aprovisionado (1: tiny11builder) |  |  |
| `B9ECED6F.ASUSPCAssistant` | 1 | quitar_todo (1: win11debloat) |  |  |
| `B9ECED6F.Glidex` | 1 | quitar_todo (1: win11debloat) |  |  |
| `B9ECED6F.ScreenPadMaster` | 1 | quitar_todo (1: win11debloat) |  |  |
| `DellInc.DellDigitalDelivery` | 1 | quitar_todo (1: win11debloat) |  |  |
| `DellInc.DellMobileConnect` | 1 | quitar_todo (1: win11debloat) |  |  |
| `DellInc.DellSupportAssistforPCs` | 1 | quitar_todo (1: win11debloat) |  |  |
| `DolbyLaboratories.DolbyDigitalPlusDecoderOEM` | 1 | quitar_aprovisionado (1: tiny11builder) |  |  |
| `E046963F.LenovoCompanion` | 1 | quitar_todo (1: win11debloat) |  |  |
| `E0469640.SmartAppearance` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Facebook.Instagram` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Facebook.InstagramBeta` | 1 | quitar (1: xd-antispy) |  |  |
| `flaregamesGmbH.RoyalRevolt` | 1 | quitar_todo (1: win11debloat) |  |  |
| `HULULLC.HULUPLUS` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Ink.Handwriting.Main.Store` | 1 | quitar_todo (1: atlas) |  |  |
| `LenovoCompanyLimited.LenovoVantageService` | 1 | quitar_todo (1: win11debloat) |  |  |
| `LGElectronics.LGMonitorApp` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Microsoft.3DViewer` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Advertising` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.Advertising.Xaml` | 1 | quitar_todo (1: debloat-windows-10) |  |  |
| `Microsoft.Alarms` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.DesktopAppInstaller` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.Edge.GameAssist` | 1 | quitar_todo (1: atlas) |  |  |
| `Microsoft.Excel` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Feedback` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.GroupMe10` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.HEIFImageExtension` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.HEVCVideoExtension` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.M365Companions` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Microsoft.Maps` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.MicrosoftEdge.Stable` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.MicrosoftEdge.Stable_8wekyb3d8bbwe` | 1 | quitar_todo (1: atlas) |  |  |
| `Microsoft.MicrosoftEdge_8wekyb3d8bbwe` | 1 | quitar_todo (1: atlas) |  |  |
| `Microsoft.MicrosoftJournal` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Microsoft.MicrosoftTeamsforSurfaceHub` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.MixedReality` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Music` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Office` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Office.Excel` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.Office.Lens` | 1 | quitar_todo (1: windows10debloater) |  |  |
| `Microsoft.Office.PowerPoint` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.Office.Todo.List` | 1 | quitar_todo (1: windows10debloater) |  |  |
| `Microsoft.Office.Word` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.OfficePushNotificationUtility` | 1 | quitar_aprovisionado (1: tiny11builder) |  |  |
| `Microsoft.OneDrive` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Microsoft.OneNote` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Outlook` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Paint3D` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.PowerPoint` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.RawImageExtension` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.Skype` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.Solitaire` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.StickyNotes` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.StickyNotesPreview` | 1 | quitar_todo (1: atlas) |  |  |
| `Microsoft.SurfaceHub` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Microsoft.VP9VideoExtensions` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.Weather` | 1 | quitar (1: xd-antispy) |  |  |
| `Microsoft.WebMediaExtensions` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.WebpImageExtension` | 1 | quitar (1: privacy-sexy) |  |  |
| `Microsoft.Windows.AIHub` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Microsoft.Windows.Copilot` | 1 | quitar_aprovisionado (1: tiny11builder) |  |  |
| `Microsoft.Windows.CrossDevice` | 1 | quitar_aprovisionado (1: tiny11builder) |  |  |
| `Microsoft.Windows.PeopleExperienceHost` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.Windows.SecureAssessmentBrowser` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `Microsoft.Windows.Teams` | 1 | quitar_aprovisionado (1: tiny11builder) |  |  |
| `Microsoft.WindowsBackup` | 1 | quitar_todo (1: atlas) |  |  |
| `Microsoft.Word` | 1 | quitar (1: xd-antispy) |  |  |
| `MicrosoftCorporationII.MailforSurfaceHub` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `MicrosoftCorporationII.Windows365` | 1 | quitar_todo (1: win11debloat) |  |  |
| `MicrosoftWindows.Client.CoreAI` | 1 | quitar (1: winutil) |  |  |
| `MixedReality.Portal` | 1 | quitar_todo (1: revi-playbook) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.Bixby` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.PCGallery` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.PENUP` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.SamsungScreenRecording` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.SamsungStudio` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.SamsungWelcome` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCO.LTD.SmartThingsWindows` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCoLtd.MultiControl` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCoLtd.SamsungFlux` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCoLtd.SamsungNotes` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCoLtd.SamsungQuickShare` | 1 | quitar_todo (1: win11debloat) |  |  |
| `SAMSUNGELECTRONICSCoLtd.SecondScreen` | 1 | quitar_todo (1: win11debloat) |  |  |
| `Sidia.LiveWallpaper` | 1 | quitar_todo (1: win11debloat) |  |  |

## Características opcionales

| Nombre | Fuentes | Qué hacen | Se vuelve atrás | Rompe |
|---|--:|---|---|---|
| `Printing-XPSServices-Features` | 4 | apagar (4: privacy-sexy, sophia, thisiswin11, xd-antispy); encender (2: thisiswin11, xd-antispy) | Sí, sin internet (los archivos quedan) |  |
| `LegacyComponents` | 3 | apagar (2: privacy-sexy, sophia); encender (1: revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `Containers-DisposableClientVM` | 2 | apagar (2: sophia, win11debloat); encender (2: sophia, win11debloat) | Sí, sin internet (los archivos quedan) |  |
| `DirectPlay` | 2 | apagar (1: privacy-sexy); encender (1: revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `MediaPlayback` | 2 | apagar (2: privacy-sexy, sophia) | Sí, sin internet (los archivos quedan) | Windows Media Player heredado y parte de la reproducción multimedia |
| `Microsoft-Windows-Subsystem-Linux` | 2 | apagar (2: thisiswin11, win11debloat); encender (2: thisiswin11, win11debloat) | Sí, sin internet (los archivos quedan) |  |
| `MicrosoftWindowsPowerShellV2` | 2 | apagar (2: privacy-sexy, revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `MicrosoftWindowsPowerShellV2Root` | 2 | apagar (2: privacy-sexy, revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `NetFX3` | 2 | encender (2: tiny11builder, windows10debloater) |  |  |
| `Printing-Foundation-Features` | 2 | apagar (2: privacy-sexy, revi-playbook) | Sí, sin internet (los archivos quedan) | toda la impresión |
| `Printing-Foundation-InternetPrinting-Client` | 2 | apagar (2: privacy-sexy, revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `Recall` | 2 | apagar (2: sophia, winutil); encender (1: sophia) | Sí, sin internet (los archivos quedan) |  |
| `SmbDirect` | 2 | apagar (2: atlas, privacy-sexy); encender (1: atlas) | Sí, sin internet (los archivos quedan) |  |
| `WorkFolders-Client` | 2 | apagar (2: privacy-sexy, revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `FaxServicesClientPackage` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Internet-Explorer-Optional-amd64` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Internet-Explorer-Optional-x64` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Internet-Explorer-Optional-x84` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Microsoft-Hyper-V` | 1 | apagar (1: thisiswin11); encender (1: thisiswin11) | Sí, sin internet (los archivos quedan) |  |
| `Microsoft-Hyper-V-All` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Microsoft-Hyper-V-Management-Clients` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Microsoft-Hyper-V-Management-PowerShell` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Microsoft-Hyper-V-Tools-All` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `MSRDC-Infrastructure` | 1 | apagar (1: revi-playbook) | Sí, sin internet (los archivos quedan) |  |
| `Printing-Foundation-LPDPrintService` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Printing-Foundation-LPRPortMonitor` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Printing-PrintToPDFServices-Features` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) | Microsoft Print to PDF |
| `ScanManagementConsole` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `SearchEngine-Client-Package` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) | la búsqueda de Windows |
| `SMB1Protocol` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `SMB1Protocol-Client` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `SMB1Protocol-Server` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `TelnetClient` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `TFTP` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `VirtualMachinePlatform` | 1 | apagar (1: win11debloat); encender (1: win11debloat) | Sí, sin internet (los archivos quedan) |  |
| `WCF-TCP-PortSharing45` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `WindowsMediaPlayer` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |
| `Xps-Foundation-Xps-Viewer` | 1 | apagar (1: privacy-sexy) | Sí, sin internet (los archivos quedan) |  |

## Capacidades (características a petición)

| Nombre | Fuentes | Qué hacen | Se vuelve atrás | Rompe |
|---|--:|---|---|---|
| `App.StepsRecorder` | 2 | quitar (2: privacy-sexy, sophia) | Con Windows Update o el medio de instalación |  |
| `Browser.InternetExplorer` | 2 | quitar (2: privacy-sexy, sophia) | Con Windows Update o el medio de instalación |  |
| `Accessibility.Braille` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Analog.Holographic.Desktop` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `App.Support.QuickAssist` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `App.WirelessDisplay.Connect` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `DirectX.Configuration.Database` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación | los arreglos de compatibilidad de juegos DirectX |
| `MathRecognizer` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Media.WindowsMediaPlayer` | 1 | quitar (1: sophia) | Con Windows Update o el medio de instalación |  |
| `Microsoft.OneCore.StorageManagement` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación | Espacios de almacenamiento |
| `Microsoft.WebDriver` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Microsoft.Windows.PowerShell.ISE` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Microsoft.Windows.StorageManagement` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación | Espacios de almacenamiento |
| `Msix.PackagingTool.Driver` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `NetFX3` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Network.Irda` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `OneCoreUAP.OneSync` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `OpenSSH.Client` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `OpenSSH.Server` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Print.EnterpriseCloudPrint` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Print.Fax.Scan` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Print.Management.Console` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Print.MopriaCloudService` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `RasCMAK.Client` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `RIP.Listener` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.ActiveDirectory.DS-LDS.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.BitLocker.Recovery.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.CertificateServices.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.DHCP.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.Dns.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.FailoverCluster.Management.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.FileServices.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.GroupPolicy.Management.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.IPAM.Client.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.LLDP.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.NetworkController.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.NetworkLoadBalancing.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.RemoteAccess.Management.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.ServerManager.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.Shielded.VM.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.StorageMigrationService.Management.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.StorageReplica.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.SystemInsights.Management.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.VolumeActivation.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Rsat.WSUS.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `SNMP.Client` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Tools.DeveloperMode.Core` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Tools.Graphics.DirectX` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `Windows.Desktop.EMS-SAC.Tools` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `WMI-SNMP-Provider.Client` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |
| `XPS.Viewer` | 1 | quitar (1: privacy-sexy) | Con Windows Update o el medio de instalación |  |

## Comandos

| Nombre | Fuentes | Qué hacen |
|---|--:|---|
| `takeown` | 5 | /f (5: debloat-windows-10, privacy-sexy, revi-playbook, tiny11builder, win11debloat) |
| `netsh` | 4 | advfirewall (2: privacy-sexy, thisiswin11); interface (2: revi-playbook, winutil) |
| `powercfg` | 3 | /hibernate (2: atlas, winutil); /h (1: privacy-sexy); /pathtype (1: atlas) |
| `set-mppreference` | 3 | -disablecoreservice1dstelemetry (1: privacy-sexy); -disablecoreserviceecsintegration (1: privacy-sexy); -enablenetworkprotection (1: sophia); -force (1: privacy-sexy); -puaprotection (1: sophia); -submitsamplesconsent (1: winutil) |
| `bcdedit` | 2 | /deletevalue (1: revi-playbook); /enum (1: atlas); /set (1: revi-playbook) |
| `disable-mmagent` | 2 | -mc (2: debloat-windows-10, revi-playbook); -applicationprelaunch (1: debloat-windows-10) |
| `disable-netadapterbinding` | 2 | -inputobject (1: atlas); -name (1: winutil) |
| `fsutil` | 2 | behavior (2: debloat-windows-10, optimizer) |
| `setx` | 2 | dotnet_cli_telemetry_optout (2: privacy-sexy, revi-playbook); powershell_telemetry_optout (2: privacy-sexy, revi-playbook) |
| `wevtutil` | 2 | sl (2: privacy-sexy, revi-playbook); cl (1: privacy-sexy) |

Comandos de una sola fuente, sin listar: 3.
