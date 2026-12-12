# Catálogo de optimizaciones de Windows

Recopilado de **Optimizer (hellzerg)** y proyectos similares, como base para un programa propio.

> ⚠️ Las claves y valores se escribieron de memoria a partir de lo que aplican estos proyectos. Probá cada tweak en una VM antes de incluirlo; algunos cambian entre builds de Windows 10/11.

Riesgo: 🟢 seguro · 🟡 depende del uso · 🔴 riesgoso / solo opt-in

---

## 0. Proyectos de referencia

| Proyecto | Lenguaje | Licencia | Qué conviene mirar |
|---|---|---|---|
| **Optimizer** (hellzerg) | C# / WinForms | GPL-3.0 | Lista de tweaks, startup manager, editor de hosts, cambio de DNS, desinstalador de UWP, telemetría de apps de terceros |
| **WinUtil** (Chris Titus Tech) | PowerShell + WPF | MIT | Tweaks definidos en JSON (`config/tweaks.json`), con valores de aplicar y revertir. Es el mejor modelo de datos para copiar la idea |
| **privacy.sexy** | TS + scripts en YAML | AGPL-3.0 | Cientos de scripts de privacidad, cada uno con su “revert” |
| **Sophia Script** (farag2) | PowerShell | MIT | Funciones con parámetros `-Enable`/`-Disable` muy bien documentadas |
| **Win11Debloat** (Raphire) | PowerShell | MIT | Lista de apps preinstaladas y ajustes de interfaz de W11 |
| **O&O ShutUp10++** | Nativo | Freeware cerrado | Cómo categoriza la privacidad (recomendado / limitado / no recomendado) |
| **BleachBit** | Python | GPL-3.0 | Limpiadores definidos en XML (CleanerML) |
| **Atlas OS / ReviOS** | Playbooks YAML | Varias | Tweaks agresivos de rendimiento y servicios |
| **Hone** | Electron | — | Tweaks de gaming y latencia |
| **ThisIsWin11 / BloatyNosy / xd-AntiSpy** (Belim) | C# | MIT | Detecta el estado actual de cada ajuste |
| **Windows10Debloater** (Sycnex), **Debloat-Windows-10** (W4RH4WK) | PowerShell | MIT / otras | Listas clásicas de debloat |
| **tiny11builder** | PowerShell | MIT | Quitar componentes de la imagen ISO (offline) |

**Licencias:** las claves de registro y los comandos son datos y podés reimplementarlos libremente. Copiar *código* de un proyecto GPL o AGPL te obliga a publicar tu programa con esa misma licencia; el código de proyectos MIT lo podés usar si mantenés el aviso de copyright.

---

## 1. Telemetría y privacidad

| ID | Tweak | Implementación | Riesgo | Fuentes |
|---|---|---|---|---|
| tel.basic | Telemetría al mínimo | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection` → `AllowTelemetry=0` (DWORD) | 🟢 | Todos |
| tel.services | Servicios de telemetría | `DiagTrack`, `dmwappushservice` → Disabled | 🟢 | Optimizer, WinUtil, Sophia |
| tel.tasks | Tareas programadas CEIP | Deshabilitar: `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser`, `...\ProgramDataUpdater`, `\Customer Experience Improvement Program\Consolidator`, `...\UsbCeip`, `\Autochk\Proxy`, `\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector` | 🟢 | Optimizer, privacy.sexy |
| tel.adid | ID de publicidad | `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` → `Enabled=0`; política `HKLM\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo` → `DisabledByGroupPolicy=1` | 🟢 | Todos |
| tel.activity | Historial de actividad / Timeline | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System` → `EnableActivityFeed=0`, `PublishUserActivities=0`, `UploadUserActivities=0` | 🟢 | WinUtil, Optimizer |
| tel.location | Ubicación | `HKLM\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors` → `DisableLocation=1`; servicio `lfsvc` | 🟡 rompe el clima y “buscar mi dispositivo” | WinUtil, ShutUp10 |
| tel.feedback | Pedidos de feedback | `HKCU\Software\Microsoft\Siuf\Rules` → `NumberOfSIUFInPeriod=0`; `...\DataCollection` → `DoNotShowFeedbackNotifications=1` | 🟢 | Sophia, WinUtil |
| tel.tailored | Experiencias personalizadas | `HKCU\Software\Policies\Microsoft\Windows\CloudContent` → `DisableTailoredExperiencesWithDiagnosticData=1` | 🟢 | Sophia |
| tel.wer | Informe de errores | `HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting` → `Disabled=1`; servicio `WerSvc` | 🟢 | Optimizer, WinUtil |
| tel.inking | Recolección de escritura y tecleo | `HKCU\Software\Microsoft\InputPersonalization` → `RestrictImplicitInkCollection=1`, `RestrictImplicitTextCollection=1`; `HKCU\Software\Microsoft\Personalization\Settings` → `AcceptedPrivacyPolicy=0` | 🟢 | privacy.sexy, Sophia |
| tel.cortana | Cortana | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search` → `AllowCortana=0` | 🟢 | Optimizer |
| tel.bing | Bing en la búsqueda del menú Inicio | `HKCU\Software\Policies\Microsoft\Windows\Explorer` → `DisableSearchBoxSuggestions=1`; `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `BingSearchEnabled=0` | 🟢 | Todos |
| tel.copilot | Copilot | `HKCU\Software\Policies\Microsoft\Windows\WindowsCopilot` → `TurnOffWindowsCopilot=1` (+ quitar la AppX `Microsoft.Copilot`) | 🟢 | WinUtil, Win11Debloat |
| tel.recall | Recall / IA | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI` → `DisableAIDataAnalysis=1` | 🟢 | WinUtil, Win11Debloat |
| tel.consumer | Apps sugeridas e instaladas solas | `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent` → `DisableWindowsConsumerFeatures=1`; `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` → `SilentInstalledAppsEnabled=0`, `SystemPaneSuggestionsEnabled=0`, `SoftLandingEnabled=0`, `PreInstalledAppsEnabled=0`, `OemPreInstalledAppsEnabled=0`, `SubscribedContent-338388Enabled=0`, `-338389Enabled=0`, `-353694Enabled=0`, `-353696Enabled=0` | 🟢 | Todos |
| tel.thirdparty | Telemetría de terceros | Office (`HKCU\Software\Policies\Microsoft\Office\16.0\...`), NVIDIA (servicio `NvTelemetryContainer` y sus tareas), VS Code (`telemetry.telemetryLevel: off` en settings.json), políticas de Chrome, Edge y Firefox | 🟢 | **Optimizer** (es su diferencial) |
| tel.hosts | Bloquear dominios de telemetría en `hosts` | Agregar entradas `0.0.0.0 dominio` en `C:\Windows\System32\drivers\etc\hosts` | 🟡 puede romper Store, Xbox o Windows Update | Optimizer (editor de hosts) |

## 2. Rendimiento

| ID | Tweak | Implementación | Riesgo | Fuentes |
|---|---|---|---|---|
| perf.ultimate | Plan Máximo rendimiento | `powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61` y después `powercfg -setactive <GUID>` | 🟡 más consumo en notebooks | WinUtil, Optimizer |
| perf.hibernate | Hibernación off | `powercfg -h off` (libera el espacio de `hiberfil.sys`) | 🟡 notebooks | WinUtil |
| perf.faststartup | Inicio rápido off | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power` → `HiberbootEnabled=0` | 🟢 evita problemas con drivers y dual boot | Varios |
| perf.gamedvr | Game DVR / grabación en segundo plano | `HKCU\System\GameConfigStore` → `GameDVR_Enabled=0`; `HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR` → `AllowGameDVR=0` | 🟢 | Optimizer, WinUtil, Hone |
| perf.hags | Programación de GPU acelerada por hardware | `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers` → `HwSchMode=2` (requiere reiniciar) | 🟡 depende de la GPU y el driver | Hone |
| perf.mmcss | Perfil multimedia y juegos | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` → `SystemResponsiveness=10` (0 es más agresivo), `NetworkThrottlingIndex=0xFFFFFFFF`; `...\Tasks\Games` → `GPU Priority=8`, `Priority=6`, `Scheduling Category="High"` | 🟡 | Optimizer, Hone, Atlas |
| perf.priosep | Prioridad de la ventana en primer plano | `HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl` → `Win32PrioritySeparation=0x26` | 🟡 | Hone, Atlas |
| perf.vfx | Efectos visuales en modo rendimiento | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects` → `VisualFXSetting=2`; `HKCU\Control Panel\Desktop` → `MenuShowDelay="0"` | 🟢 | Optimizer, WinUtil |
| perf.startupdelay | Quitar la demora de las apps de inicio | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize` → `StartupDelayInMSec=0` | 🟢 | Optimizer |
| perf.bgapps | Apps en segundo plano | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy` → `LetAppsRunInBackground=2` | 🟡 notificaciones de apps UWP | Optimizer, Sophia |
| perf.powerthrottle | Power throttling off | `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling` → `PowerThrottlingOff=1` | 🟡 batería | Hone, Atlas |
| perf.svchost | Agrupar procesos svchost | `HKLM\SYSTEM\CurrentControlSet\Control` → `SvcHostSplitThresholdInKB` = RAM total en KB | 🟢 | WinUtil |
| perf.ntfs | NTFS sin last-access ni nombres 8.3 | `fsutil behavior set disablelastaccess 1`; `fsutil behavior set disable8dot3 1` | 🟢 | Optimizer, Atlas |
| perf.sysmain | SysMain (Superfetch) | Servicio `SysMain` → Manual o Disabled | 🟡 solo vale la pena con HDD o poca RAM | Optimizer |
| perf.search | Indexación de búsqueda | Servicio `WSearch` → Manual | 🟡 la búsqueda se vuelve lenta | Optimizer, WinUtil |
| perf.mouse | Sin aceleración del mouse | `HKCU\Control Panel\Mouse` → `MouseSpeed="0"`, `MouseThreshold1="0"`, `MouseThreshold2="0"` | 🟢 | Hone, WinUtil |
| perf.fse | Optimizaciones de pantalla completa off | `HKCU\System\GameConfigStore` → `GameDVR_FSEBehaviorMode=2`, `GameDVR_HonorUserFSEBehaviorMode=1`, `GameDVR_DXGIHonorFSEWindowsCompatible=1` | 🟡 | Hone, Atlas |
| perf.vbs | Desactivar VBS / integridad de memoria | `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity` → `Enabled=0` | 🔴 baja la seguridad (+FPS en algunos juegos) | Atlas, Hone |
| perf.ticks | Timer / dynamic tick | `bcdedit /set disabledynamictick yes`; `bcdedit /deletevalue useplatformclock` | 🔴 resultados dudosos | Hone, Atlas |

## 3. Red

| ID | Tweak | Implementación | Riesgo | Fuentes |
|---|---|---|---|---|
| net.dns | Cambiar DNS (Cloudflare, Google, Quad9, AdGuard) | `Set-DnsClientServerAddress -InterfaceIndex X -ServerAddresses 1.1.1.1,1.0.0.1` | 🟢 | **Optimizer**, WinUtil |
| net.reset | Reiniciar la pila de red | `ipconfig /flushdns`, `netsh winsock reset`, `netsh int ip reset` | 🟢 | Optimizer, WinUtil |
| net.nagle | Algoritmo de Nagle off | `HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\{GUID}` → `TcpAckFrequency=1`, `TCPNoDelay=1` | 🟡 efecto pequeño | Hone, Optimizer |
| net.autotune | Auto-tuning TCP | `netsh int tcp set global autotuninglevel=normal` (dejarlo en normal; `disabled` suele empeorar) | 🟢 | Varios |
| net.dosvc | Delivery Optimization sin P2P | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization` → `DODownloadMode=0` | 🟢 | WinUtil, Optimizer |
| net.smb1 | Desactivar SMBv1 | `Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol` | 🟢 mejora la seguridad | Sophia |
| net.llmnr | Desactivar LLMNR | `HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient` → `EnableMulticast=0` | 🟢 | privacy.sexy |
| net.ipv6 | Desactivar IPv6 | `Disable-NetAdapterBinding -ComponentID ms_tcpip6` | 🔴 Microsoft no lo recomienda | WinUtil (opcional) |

## 4. Debloat (apps y componentes)

| ID | Tweak | Implementación | Riesgo |
|---|---|---|---|
| app.uwp | Quitar apps preinstaladas | `Get-AppxPackage *Nombre* -AllUsers \| Remove-AppxPackage -AllUsers` y `Get-AppxProvisionedPackage -Online \| ? DisplayName -like *Nombre* \| Remove-AppxProvisionedPackage -Online` | 🟡 |
| app.list | Candidatas habituales | `Microsoft.BingNews`, `BingWeather`, `GetHelp`, `Getstarted`, `MicrosoftSolitaireCollection`, `People`, `WindowsFeedbackHub`, `ZuneMusic`, `ZuneVideo`, `Clipchamp.Clipchamp`, `Microsoft.Todos`, `MicrosoftOfficeHub`, `SkypeApp`, `MSTeams`, `Microsoft.549981C3F5F10` (Cortana), `Microsoft.OutlookForWindows`, `Microsoft.Copilot`, `Microsoft.PowerAutomateDesktop`, y apps de terceros (`king.com.*`, Disney, Spotify, TikTok) | 🟢 |
| app.keep | **No quitar** | `Microsoft.WindowsStore`, `DesktopAppInstaller` (winget), `VCLibs`, `UI.Xaml`, `NET.Native.*`, `WindowsCalculator`, `Photos`, `Paint`, `SecHealthUI`; tampoco las apps de Xbox si el usuario juega con Game Pass | 🔴 si las quitás |
| app.onedrive | Desinstalar OneDrive | `%SystemRoot%\System32\OneDriveSetup.exe /uninstall`; política `HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive` → `DisableFileSyncNGSC=1` | 🟡 |
| app.widgets | Widgets y noticias | `HKLM\SOFTWARE\Policies\Microsoft\Dsh` → `AllowNewsAndInterests=0` | 🟢 |
| app.edge | Quitar Edge | Varios hacks de desinstalación | 🔴 rompe WebView2 y algunas apps |
| app.features | Características opcionales | Desactivar `WorkFolders-Client`, `Printing-XPSServices-Features`, `FaxServicesClientPackage`, `MediaPlayback` (con cuidado) | 🟡 |
| app.xbox | Servicios de Xbox | `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc` → Manual | 🟡 gamers |

## 5. Servicios

Consejo de WinUtil: pasalos a **Manual** (arrancan solos si algo los necesita) en lugar de **Disabled**. Es mucho más seguro.

| Servicio | Para qué sirve | Sugerencia |
|---|---|---|
| `DiagTrack`, `dmwappushservice` | Telemetría | Disabled 🟢 |
| `RemoteRegistry` | Registro remoto | Disabled 🟢 |
| `RetailDemo` | Modo demo de tienda | Disabled 🟢 |
| `MapsBroker` | Mapas offline | Manual 🟢 |
| `Fax` | Fax | Manual 🟢 |
| `WMPNetworkSvc` | Compartir medios de WMP | Manual 🟢 |
| `TrkWks` | Seguimiento de vínculos distribuidos | Manual 🟢 |
| `WerSvc` | Informe de errores | Manual 🟢 |
| `Spooler` | Impresión | Manual, solo si no imprime 🟡 |
| `bthserv` | Bluetooth | Manual, solo si no lo usa 🟡 |
| `WbioSrvc` | Biometría (Windows Hello) | 🟡 no tocar si usa huella o rostro |
| `SysMain`, `WSearch` | Ver Rendimiento | 🟡 |
| `TabletInputService` / `TextInputManagementService` | Teclado táctil y entrada de texto | 🔴 no tocar: rompe la escritura en algunas apps |

## 6. Windows Update

| ID | Tweak | Implementación | Riesgo |
|---|---|---|---|
| wu.security | Solo actualizaciones de seguridad (modo “Security” de WinUtil) | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` → `DeferFeatureUpdates=1`, `DeferFeatureUpdatesPeriodInDays=365`, `DeferQualityUpdates=1`, `DeferQualityUpdatesPeriodInDays=4` | 🟢 |
| wu.drivers | No recibir drivers por Windows Update | `...\WindowsUpdate` → `ExcludeWUDriversInQualityUpdate=1` | 🟡 |
| wu.noreboot | No reiniciar solo con la sesión abierta | `...\WindowsUpdate\AU` → `NoAutoRebootWithLoggedOnUsers=1` | 🟢 |
| wu.pin | Fijar la versión (p. ej. quedarse en 23H2) | `...\WindowsUpdate` → `TargetReleaseVersion=1`, `ProductVersion="Windows 11"`, `TargetReleaseVersionInfo="23H2"` | 🟡 |
| wu.off | Desactivar Windows Update por completo | `NoAutoUpdate=1` + servicios `wuauserv`/`UsoSvc` | 🔴 |

## 7. Interfaz y Explorador (calidad de vida)

| ID | Tweak | Implementación |
|---|---|---|
| ui.ext | Mostrar extensiones de archivo | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` → `HideFileExt=0` |
| ui.hidden | Mostrar archivos ocultos | `...\Advanced` → `Hidden=1` |
| ui.thispc | Explorador abre en “Este equipo” | `...\Advanced` → `LaunchTo=1` |
| ui.ctxmenu | Menú contextual clásico (W11) | Crear `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32` con el valor (predeterminado) vacío y reiniciar explorer.exe |
| ui.taskleft | Barra de tareas a la izquierda (W11) | `...\Advanced` → `TaskbarAl=0` |
| ui.searchbox | Ocultar la búsqueda de la barra | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search` → `SearchboxTaskbarMode=0` |
| ui.taskview | Ocultar Vista de tareas | `...\Advanced` → `ShowTaskViewButton=0` |
| ui.endtask | “Finalizar tarea” en la barra (W11) | `...\Advanced\TaskbarDeveloperSettings` → `TaskbarEndTask=1` |
| ui.seconds | Segundos en el reloj | `...\Advanced` → `ShowSecondsInSystemClock=1` |
| ui.dark | Modo oscuro | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` → `AppsUseLightTheme=0`, `SystemUsesLightTheme=0` |
| ui.sticky | Sin el aviso de Teclas especiales | `HKCU\Control Panel\Accessibility\StickyKeys` → `Flags="506"` |
| ui.numlock | NumLock activado al iniciar | `HKU\.DEFAULT\Control Panel\Keyboard` → `InitialKeyboardIndicators="2"` |
| ui.verbose | Mensajes de estado detallados al arrancar | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` → `VerboseStatus=1` |
| ui.lockscreen | Saltar la pantalla de bloqueo | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization` → `NoLockScreen=1` |
| ui.snap | Sin el menú flotante de Snap | `...\Advanced` → `EnableSnapAssistFlyout=0` |

## 8. Limpieza y mantenimiento

| ID | Acción | Implementación |
|---|---|---|
| clean.temp | Archivos temporales | `%TEMP%\*`, `C:\Windows\Temp\*` (ignorar los archivos en uso) |
| clean.wu | Caché de Windows Update | Detener `wuauserv` y `bits`, borrar `C:\Windows\SoftwareDistribution\Download\*` y volver a iniciarlos |
| clean.do | Caché de Delivery Optimization | `Delete-DeliveryOptimizationCache -Force` |
| clean.thumbs | Caché de miniaturas | `%LOCALAPPDATA%\Microsoft\Windows\Explorer\thumbcache_*.db` |
| clean.dumps | Volcados de memoria y reportes de errores | `C:\Windows\Minidump`, `%LOCALAPPDATA%\CrashDumps`, `C:\ProgramData\Microsoft\Windows\WER` |
| clean.browsers | Cachés de navegadores | Ver las definiciones de BleachBit (CleanerML) |
| clean.winsxs | Limpiar el almacén de componentes | `DISM /Online /Cleanup-Image /StartComponentCleanup` (`/ResetBase` impide desinstalar actualizaciones) |
| clean.recycle | Vaciar la Papelera | `Clear-RecycleBin -Force` |
| fix.sfc | Reparar el sistema | `DISM /Online /Cleanup-Image /RestoreHealth` y después `sfc /scannow` |

## 9. Herramientas que conviene incluir (las tiene Optimizer)

- **Punto de restauración** antes de aplicar cambios: `Checkpoint-Computer`. Para saltar el límite de uno cada 24 h: `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore` → `SystemRestorePointCreationFrequency=0`.
- **Administrador de inicio**: claves `Run` y `RunOnce` (HKCU, HKLM y WOW6432Node), carpetas de Inicio y tareas programadas que se ejecutan al iniciar sesión.
- **Editor de hosts**, con listas de bloqueo.
- **Cambio rápido de DNS** y prueba de latencia (ping).
- **Instalador de apps** con `winget` (instalar en lote, como hacen WinUtil y Ninite).
- **Integrador de menú contextual**: “Tomar posesión”, “Abrir CMD o PowerShell aquí”, “Copiar ruta”.
- **Información del hardware**: CPU, GPU, RAM y discos vía WMI/CIM.
- **Exportar e importar** perfiles de tweaks en JSON, para replicarlos en otras PCs.

## 10. Mitos (no los incluyas, o marcalos como placebo)

- Borrar `C:\Windows\Prefetch`: empeora los tiempos de carga.
- `DisablePagingExecutive`, `LargeSystemCache`: sin beneficio en Windows moderno.
- “Liberar el 20 % de ancho de banda reservado por QoS” (`NonBestEffortLimit`): esa reserva no existe en uso normal.
- Limpiadores de registro: no mejoran el rendimiento y pueden romper cosas.
- Desactivar el archivo de paginación: provoca cierres por falta de memoria.
- “Liberadores de RAM”: la RAM en caché no es RAM desperdiciada.
- Desactivar Defender, UAC o SmartScreen “para ganar rendimiento”: el costo en seguridad es altísimo.

---

## Sugerencia de diseño para tu programa

Definí **cada tweak como datos**, no como código suelto, igual que WinUtil:

```json
{
  "id": "tel.adid",
  "category": "Privacidad",
  "name": "Desactivar ID de publicidad",
  "description": "...",
  "risk": "safe",
  "os": ["win10", "win11"],
  "registry": [
    { "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\AdvertisingInfo",
      "name": "Enabled", "type": "DWord", "value": 0, "original": 1 }
  ],
  "services": [],
  "commands": { "apply": [], "revert": [] }
}
```

Lo mínimo que tiene que hacer el motor:

1. **Detectar el estado actual** de cada tweak (si ya está aplicado o no).
2. **Aplicar** el tweak y **guardar los valores originales** para poder revertirlo.
3. **Revertir** usando esos valores guardados.
4. Pedir permisos de administrador y crear un punto de restauración antes de aplicar.
5. Detectar la versión y build de Windows para ocultar los tweaks que no correspondan.
6. Ofrecer presets: “Seguro”, “Gaming”, “Privacidad máxima”.

Con esta estructura el lenguaje es lo de menos: C# con WPF o WinUI (como Optimizer), PowerShell con WPF (como WinUtil) o Tauri/Electron con un backend nativo.
