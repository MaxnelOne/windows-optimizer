# Servicios y tareas programadas en las fuentes (T-016)

Generado por `python -I herramientas/pipeline/servicios.py`: no se edita a mano. Son hechos leídos de las fuentes; lo que se
publica se decide en [`decisiones/servicios.json`](decisiones/servicios.json). Entre paréntesis, cuántas fuentes.
`automatico`, `manual` y `habilitada` suelen ser la vuelta atrás
de la misma fuente. `según la opción`: el estado sale de una variable. Un nombre con `*` abarca varios.

## Por fuente

| Fuente | Servicios | Tareas | Lecturas | Sin resolver |
|---|--:|--:|--:|--:|
| atlas | 46 | 8 | 93 | 7 |
| bleachbit | 0 | 0 | 0 | 0 |
| bloatynosy | 1 | 0 | 1 | 0 |
| debloat-windows-10 | 19 | 25 | 50 | 0 |
| optimizer | 28 | 51 | 126 | 0 |
| privacy-sexy | 61 | 103 | 166 | 0 |
| revi-playbook | 16 | 16 | 33 | 0 |
| sophia | 4 | 17 | 26 | 2 |
| thisiswin11 | 2 | 0 | 6 | 0 |
| tiny11builder | 7 | 0 | 9 | 0 |
| win11debloat | 3 | 8 | 11 | 2 |
| windows10debloater | 2 | 6 | 32 | 0 |
| winutil | 13 | 6 | 39 | 0 |
| xd-antispy | 2 | 1 | 3 | 0 |
| **Distintos** | 128 | 150 | | |
| **En 2 o más fuentes** | 38 | 45 | | |
| **En el catálogo** | 8 | 14 | | |

Sin lector: `bleachbit` (limpia historiales, no toca servicios ni tareas).

## Servicios

| Nombre | Fuentes | Estado que ponen | Decisión |
|---|--:|---|---|
| `DiagTrack` | 11 | deshabilitado (10: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, thisiswin11, win11debloat, windows10debloater, winutil); automatico (4: sophia, thisiswin11, windows10debloater, xd-antispy) | **En el catálogo** |
| `dmwappushservice` | 7 | deshabilitado (6: debloat-windows-10, optimizer, privacy-sexy, thisiswin11, tiny11builder, windows10debloater); automatico (3: thisiswin11, windows10debloater, xd-antispy) | Sin efecto propio. Arranca solo cuando algo lo pide: apagarlo no libera nada y puede romper lo que lo pide. |
| `WerSvc` | 6 | deshabilitado (6: optimizer, privacy-sexy, revi-playbook, sophia, win11debloat, winutil); manual (1: sophia) | Repetido. La opción de registro que ya está logra lo mismo sin tocar el servicio: informes de errores, ubicación del equipo y huella y cara. |
| `diagnosticshub.standardcollector.service` | 4 | deshabilitado (4: debloat-windows-10, optimizer, privacy-sexy, revi-playbook) | Sin efecto propio. Arranca solo cuando algo lo pide: apagarlo no libera nada y puede romper lo que lo pide. |
| `MapsBroker` | 4 | deshabilitado (3: atlas, debloat-windows-10, privacy-sexy); automatico (1: atlas); manual (1: winutil) | **En el catálogo** |
| `PcaSvc` | 4 | deshabilitado (4: atlas, optimizer, privacy-sexy, revi-playbook) | **En el catálogo** |
| `wuauserv` | 4 | deshabilitado (4: atlas, privacy-sexy, tiny11builder, winutil); manual (2: atlas, winutil) | **En el catálogo** |
| `lfsvc` | 3 | deshabilitado (3: atlas, debloat-windows-10, winutil); manual (1: atlas) | Repetido. La opción de registro que ya está logra lo mismo sin tocar el servicio: informes de errores, ubicación del equipo y huella y cara. |
| `Sense` | 3 | deshabilitado (3: debloat-windows-10, privacy-sexy, tiny11builder) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `UsoSvc` | 3 | deshabilitado (3: atlas, privacy-sexy, winutil); automatico (1: winutil); manual (1: atlas) | **En el catálogo** |
| `WdNisSvc` | 3 | deshabilitado (3: debloat-windows-10, privacy-sexy, tiny11builder) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `WinDefend` | 3 | deshabilitado (3: debloat-windows-10, privacy-sexy, tiny11builder) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `wisvc` | 3 | deshabilitado (3: optimizer, privacy-sexy, revi-playbook) | Sin efecto propio. Arranca solo cuando algo lo pide: apagarlo no libera nada y puede romper lo que lo pide. |
| `WMPNetworkSvc` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) | Sin efecto propio. Arranca solo cuando algo lo pide: apagarlo no libera nada y puede romper lo que lo pide. |
| `WSAIFabricSvc` | 3 | manual (2: bloatynosy, win11debloat); deshabilitado (1: winutil) | **En el catálogo** |
| `WSearch` | 3 | deshabilitado (2: optimizer, winutil); según la opción (1: atlas) | **En el catálogo** |
| `XblAuthManager` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) | Rompe algo que se usa, sin una mejora medible. Arrancan solo a pedido, así que no se gana nada, y sin ellos fallan la cuenta, las partidas guardadas y el juego en red de Xbox. |
| `XblGameSave` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) | Rompe algo que se usa, sin una mejora medible. Arrancan solo a pedido, así que no se gana nada, y sin ellos fallan la cuenta, las partidas guardadas y el juego en red de Xbox. |
| `XboxNetApiSvc` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) | Rompe algo que se usa, sin una mejora medible. Arrancan solo a pedido, así que no se gana nada, y sin ellos fallan la cuenta, las partidas guardadas y el juego en red de Xbox. |
| `diagsvc` | 2 | deshabilitado (2: optimizer, privacy-sexy) | Sin efecto propio. Arranca solo cuando algo lo pide: apagarlo no libera nada y puede romper lo que lo pide. |
| `edgeupdate` | 2 | deshabilitado (1: privacy-sexy); manual (1: revi-playbook) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `NetBT` | 2 | deshabilitado (2: atlas, revi-playbook); sistema (1: atlas) | Rompe algo que se usa, sin una mejora medible. Red: sin ellos fallan la conexión, la red local, el punto de acceso móvil o la red de WSL y las máquinas virtuales. |
| `NlaSvc` | 2 | deshabilitado (1: privacy-sexy); manual (1: atlas) | Rompe algo que se usa, sin una mejora medible. Red: sin ellos fallan la conexión, la red local, el punto de acceso móvil o la red de WSL y las máquinas virtuales. |
| `NvTelemetryContainer` | 2 | deshabilitado (2: optimizer, privacy-sexy) | Es de otro programa, no de Windows. De NVIDIA y de Visual Studio. |
| `OneSyncSvc` | 2 | deshabilitado (2: privacy-sexy, winutil); automatico (1: winutil) | **En el catálogo** |
| `RemoteRegistry` | 2 | deshabilitado (2: debloat-windows-10, optimizer) | Sin efecto propio. Windows 11 ya lo trae deshabilitado. |
| `SharedAccess` | 2 | deshabilitado (2: debloat-windows-10, winutil) | Rompe algo que se usa, sin una mejora medible. Red: sin ellos fallan la conexión, la red local, el punto de acceso móvil o la red de WSL y las máquinas virtuales. |
| `Spooler` | 2 | automatico (1: atlas); deshabilitado (1: atlas); manual (1: optimizer) | Rompe algo que se usa, sin una mejora medible. Impresión. Además las fuentes no coinciden en el estado. |
| `SysMain` | 2 | deshabilitado (1: optimizer); según la opción (1: atlas) | Rompe algo que se usa, sin una mejora medible. SysMain también maneja la compresión de memoria: con poca RAM puede andar peor, y Microsoft no documenta una mejora. |
| `VSS` | 2 | deshabilitado (1: privacy-sexy); manual (1: sophia) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `VSStandardCollectorService150` | 2 | deshabilitado (2: optimizer, privacy-sexy); automatico (1: optimizer) | Es de otro programa, no de Windows. De NVIDIA y de Visual Studio. |
| `WaaSMedicSvc` | 2 | deshabilitado (2: atlas, privacy-sexy); manual (1: atlas) | Windows no deja escribirla. Son de Windows Update (P-39), pero rechazan el cambio a un administrador: medido en la máquina virtual. No se toma posesión. |
| `WbioSrvc` | 2 | deshabilitado (2: debloat-windows-10, privacy-sexy) | Repetido. La opción de registro que ya está logra lo mismo sin tocar el servicio: informes de errores, ubicación del equipo y huella y cara. |
| `WdFilter` | 2 | deshabilitado (2: privacy-sexy, tiny11builder) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `WdiServiceHost` | 2 | deshabilitado (2: optimizer, revi-playbook); automatico (1: optimizer) | Rompe algo que se usa, sin una mejora medible. Los solucionadores de problemas de Windows dependen de ellos, y arrancan solo a pedido. |
| `WdiSystemHost` | 2 | automatico (1: optimizer); deshabilitado (1: revi-playbook) | Rompe algo que se usa, sin una mejora medible. Los solucionadores de problemas de Windows dependen de ellos, y arrancan solo a pedido. |
| `WdNisDrv` | 2 | deshabilitado (2: privacy-sexy, tiny11builder) | Debilita la seguridad (P-31). Antivirus, actualizaciones de Edge y copias para restaurar el sistema. |
| `wercplsupport` | 2 | deshabilitado (2: optimizer, privacy-sexy) | Sin efecto propio. Arranca solo cuando algo lo pide: apagarlo no libera nada y puede romper lo que lo pide. |
| `AdobeARMservice` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `adobeupdateservice` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `BITS` | 1 | deshabilitado (1: winutil); manual (1: winutil) | Rompe algo que se usa, sin una mejora medible. Lo usan otros programas para descargar, y para apagar Windows Update no hace falta. Además cambia su inicio solo. |
| `BluetoothUserService` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BTAGService` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthA2dp` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthAvctpSvc` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthEnum` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthHFEnum` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthLEEnum` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthMini` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BTHMODEM` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BthPan` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BTHPORT` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `bthserv` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `BTHUSB` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `cbdhsvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `CDPSvc` | 1 | manual (1: atlas) | Una sola fuente |
| `condrv` | 1 | automatico (1: revi-playbook) | Una sola fuente |
| `CscService` | 1 | deshabilitado (1: winutil) | Una sola fuente |
| `dam` | 1 | deshabilitado (1: revi-playbook) | Una sola fuente |
| `dbupdate` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `dbupdatem` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `DcpSvc` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `DoSvc` | 1 | deshabilitado (1: privacy-sexy) | Windows no deja escribirla. Son de Windows Update (P-39), pero rechazan el cambio a un administrador: medido en la máquina virtual. No se toma posesión. |
| `edgeupdatem` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `eventlog` | 1 | automatico (1: atlas) | Una sola fuente |
| `Fax` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `fdPHost` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `FDResPub` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `GpuEnergyDrv` | 1 | deshabilitado (1: revi-playbook) | Una sola fuente |
| `gupdate` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `gupdatem` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `HidBth` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `HomeGroupListener` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `HomeGroupProvider` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `KSecPkg` | 1 | arranque (1: atlas); deshabilitado (1: atlas) | Una sola fuente |
| `LanmanServer` | 1 | automatico (1: atlas); deshabilitado (1: atlas) | Una sola fuente |
| `LanmanWorkstation` | 1 | automatico (1: atlas); deshabilitado (1: atlas) | Una sola fuente |
| `lmhosts` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `LogiRegistryService` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `MDDlpSvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `MessagingService` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `Microsoft_Bluetooth_AvrcpTransport` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `MicrosoftEdgeElevationService` | 1 | deshabilitado (1: atlas) | Una sola fuente |
| `mpsdrv` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `MpsSvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `mrxsmb` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `mrxsmb10` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `mrxsmb20` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `MsSecCore` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `MsSecFlt` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `MsSecWfp` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `ndu` | 1 | deshabilitado (1: debloat-windows-10) | Una sola fuente |
| `netman` | 1 | manual (1: atlas) | Una sola fuente |
| `netprofm` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `NetTcpPortSharing` | 1 | deshabilitado (1: debloat-windows-10) | Una sola fuente |
| `NVDisplay.ContainerLocalSystem` | 1 | automatico (1: atlas); deshabilitado (1: atlas) | Una sola fuente |
| `PrintWorkFlowUserSvc` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `Razer Game Scanner Service` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `rdbss` | 1 | manual (1: atlas); sistema (1: atlas) | Una sola fuente |
| `rdyboost` | 1 | según la opción (1: atlas) | Una sola fuente |
| `RemoteAccess` | 1 | deshabilitado (1: debloat-windows-10) | Una sola fuente |
| `RetailDemo` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `RFCOMM` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `SecurityHealthService` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `SensorService` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `SensrSvc` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `SgrmAgent` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `SgrmBroker` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `srv2` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `SSDPSRV` | 1 | deshabilitado (1: atlas); manual (1: atlas) | Una sola fuente |
| `StorSvc` | 1 | manual (1: winutil) | Una sola fuente |
| `swprv` | 1 | manual (1: sophia) | Una sola fuente |
| `tcpipreg` | 1 | deshabilitado (1: revi-playbook) | Una sola fuente |
| `Telemetry` | 1 | deshabilitado (1: revi-playbook) | Una sola fuente |
| `TrkWks` | 1 | deshabilitado (1: debloat-windows-10) | Una sola fuente |
| `UCPD` | 1 | deshabilitado (1: revi-playbook) | Una sola fuente |
| `UnistoreSvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `UserDataSvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `WdBoot` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `webthreatdefsvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `webthreatdefusersvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `Wecsvc` | 1 | deshabilitado (1: revi-playbook) | Una sola fuente |
| `wlidsvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `WpnService` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `WpnUserService` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `wscsvc` | 1 | deshabilitado (1: privacy-sexy) | Una sola fuente |
| `xbgm` | 1 | deshabilitado (1: optimizer) | Una sola fuente |
| `XboxGipSvc` | 1 | deshabilitado (1: optimizer) | Una sola fuente |

## Tareas

| Nombre | Fuentes | Estado que ponen | Decisión |
|---|--:|---|---|
| `\Microsoft\Windows\Customer Experience Improvement Program\Consolidator` | 8 | deshabilitada (8: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat, windows10debloater); habilitada (2: optimizer, windows10debloater) | **En el catálogo** |
| `\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip` | 8 | deshabilitada (8: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat, windows10debloater); habilitada (2: optimizer, windows10debloater) | **En el catálogo** |
| `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector` | 7 | deshabilitada (7: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat); habilitada (1: optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser` | 6 | deshabilitada (6: debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat); habilitada (1: optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Autochk\Proxy` | 6 | deshabilitada (6: atlas, debloat-windows-10, optimizer, privacy-sexy, sophia, win11debloat); habilitada (1: optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Application Experience\StartupAppTask` | 5 | deshabilitada (5: debloat-windows-10, optimizer, privacy-sexy, sophia, win11debloat); habilitada (1: optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Windows Error Reporting\QueueReporting` | 5 | deshabilitada (5: debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia); habilitada (2: optimizer, sophia) | **En el catálogo** |
| `\Microsoft\Windows\Application Experience\PcaPatchDbTask` | 4 | deshabilitada (4: atlas, debloat-windows-10, optimizer, privacy-sexy); habilitada (1: optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Application Experience\ProgramDataUpdater` | 4 | deshabilitada (4: debloat-windows-10, optimizer, privacy-sexy, win11debloat); habilitada (1: optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask` | 4 | deshabilitada (4: debloat-windows-10, optimizer, privacy-sexy, revi-playbook); habilitada (1: optimizer) | No existe en Windows 11. No está en Windows 11. |
| `\Microsoft\Office\OfficeTelemetryAgentFallBack` | 3 | deshabilitada (3: debloat-windows-10, optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\Microsoft\Office\OfficeTelemetryAgentLogOn` | 3 | deshabilitada (3: debloat-windows-10, optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\Microsoft\Windows\Application Experience\AitAgent` | 3 | deshabilitada (3: optimizer, privacy-sexy, revi-playbook); habilitada (1: optimizer) | No existe en Windows 11. No está en Windows 11. |
| `\Microsoft\Windows\Feedback\Siuf\DmClient` | 3 | deshabilitada (3: debloat-windows-10, optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) | **En el catálogo** |
| `\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem` | 3 | deshabilitada (3: atlas, optimizer, revi-playbook); habilitada (2: atlas, optimizer) | **En el catálogo** |
| `\Microsoft\Windows\Windows Defender\Windows Defender Cache Maintenance` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) | Debilita la seguridad (P-31). Antivirus y SmartScreen. |
| `\Microsoft\Windows\Windows Defender\Windows Defender Cleanup` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) | Debilita la seguridad (P-31). Antivirus y SmartScreen. |
| `\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) | Debilita la seguridad (P-31). Antivirus y SmartScreen. |
| `\Microsoft\Windows\Windows Defender\Windows Defender Verification` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) | Debilita la seguridad (P-31). Antivirus y SmartScreen. |
| `\Microsoft\Office\OfficeTelemetryAgentFallBack2016` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\Microsoft\Office\OfficeTelemetryAgentLogOn2016` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\Microsoft\Windows\AppID\SmartScreenSpecific` | 2 | deshabilitada (2: debloat-windows-10, optimizer); habilitada (1: optimizer) | Debilita la seguridad (P-31). Antivirus y SmartScreen. |
| `\Microsoft\Windows\Application Experience\MareBackup` | 2 | deshabilitada (2: privacy-sexy, sophia) | Rompe algo que se usa, sin una mejora medible. Junta la lista de programas que usa la copia de seguridad de Windows. |
| `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp` | 2 | deshabilitada (2: sophia, win11debloat) | **En el catálogo** |
| `\Microsoft\Windows\CloudExperienceHost\CreateObjectTask` | 2 | deshabilitada (2: debloat-windows-10, optimizer); habilitada (1: optimizer) | No se sabe qué hace. No consta qué deja de andar. |
| `\Microsoft\Windows\Customer Experience Improvement Program\BthSQM` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | No existe en Windows 11. No está en Windows 11. |
| `\Microsoft\Windows\Customer Experience Improvement Program\Uploader` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | No existe en Windows 11. No está en Windows 11. |
| `\Microsoft\Windows\Device Information\Device` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Duda sobre la seguridad (P-31). Censo del equipo: puede servir para decidir qué actualizaciones le tocan. |
| `\Microsoft\Windows\Device Information\Device User` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Duda sobre la seguridad (P-31). Censo del equipo: puede servir para decidir qué actualizaciones le tocan. |
| `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticResolver` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Duda sobre la seguridad (P-31). Es la que avisa cuando un disco está por fallar. |
| `\Microsoft\Windows\ExploitGuard\ExploitGuard MDM policy Refresh` | 2 | deshabilitada (1: privacy-sexy); habilitada (1: optimizer) | Debilita la seguridad (P-31). Antivirus y SmartScreen. |
| `\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload` | 2 | deshabilitada (2: optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) | **En el catálogo** |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Scan` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) | Windows no deja escribirla. Son de Windows Update (P-39), pero las fuentes necesitan tomar permisos para cambiarlas. Falta medirlo: la máquina virtual no las tiene. |
| `\Microsoft\Windows\UpdateOrchestrator\Start Oobe Expedite Work` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) | Windows no deja escribirla. Son de Windows Update (P-39), pero las fuentes necesitan tomar permisos para cambiarlas. Falta medirlo: la máquina virtual no las tiene. |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScanAfterUpdate` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) | Windows no deja escribirla. Son de Windows Update (P-39), pero las fuentes necesitan tomar permisos para cambiarlas. Falta medirlo: la máquina virtual no las tiene. |
| `\Microsoft\Windows\WindowsUpdate\Automatic App Update` | 2 | deshabilitada (2: optimizer, privacy-sexy) | No existe en Windows 11. No está en el Windows 11 26300 que se miró, y la opción de la Tienda ya lo cubre. |
| `\Microsoft\Windows\WindowsUpdate\Scheduled Start` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) | **En el catálogo** |
| `\Microsoft\XblGameSave\XblGameSaveTask` | 2 | deshabilitada (2: optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) | Rompe algo que se usa, sin una mejora medible. Partidas guardadas de Xbox. |
| `\Microsoft\XblGameSave\XblGameSaveTaskLogon` | 2 | deshabilitada (2: optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) | Rompe algo que se usa, sin una mejora medible. Partidas guardadas de Xbox. |
| `\Mozilla\Firefox Default Browser Agent 308046B0AF4A39CB` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\Mozilla\Firefox Default Browser Agent D2CEEC440E2074BD` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\NvTmMon_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\NvTmRep_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `\NvTmRepOnLogon_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) | Es de otro programa, no de Windows. De Office, NVIDIA y Firefox. |
| `OneDrive*` | 2 | eliminada (2: debloat-windows-10, xd-antispy) | No se puede expresar como una opción. Eliminar no se ofrece (ADR 0019), y es de OneDrive. |
| `*OneDrive*` | 1 | eliminada (1: sophia) | Una sola fuente |
| `\Adobe Acrobat Update Task` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\DropboxUpdateTaskMachineCore` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\DropboxUpdateTaskMachineUA` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\GoogleUpdateTaskMachineCore` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\GoogleUpdateTaskMachineCore{*}` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\GoogleUpdateTaskMachineUA` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\GoogleUpdateTaskMachineUA{*}` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Office\*` | 1 | deshabilitada (1: revi-playbook) | Una sola fuente |
| `\Microsoft\Office\Office 15 Subscription Heartbeat` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319` | 1 | deshabilitada (1: debloat-windows-10) | Una sola fuente |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319 64` | 1 | deshabilitada (1: debloat-windows-10) | Una sola fuente |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319 64 Critical` | 1 | deshabilitada (1: debloat-windows-10) | Una sola fuente |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319 Critical` | 1 | deshabilitada (1: debloat-windows-10) | Una sola fuente |
| `\Microsoft\Windows\Application Experience\SdbinstMergeDbTask` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\AppxDeploymentClient\UCPD velocity` | 1 | deshabilitada (1: revi-playbook) | Una sola fuente |
| `\Microsoft\Windows\Customer Experience Improvement Program\Server\ServerCeipAssistant` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\Customer Experience Improvement Program\Server\ServerRoleCollector` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\Customer Experience Improvement Program\Server\ServerRoleUsageCollector` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\DiskCleanup\SilentCleanup` | 1 | habilitada (1: atlas) | Una sola fuente |
| `\Microsoft\Windows\DiskFootprint\Diagnostics` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\ErrorDetails\EnableErrorDetailsUpdate` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\FileHistory\File History (maintenance mode)` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\Flighting\FeatureConfig\UsageDataReporting` | 1 | deshabilitada (1: atlas) | Una sola fuente |
| `\Microsoft\Windows\HelloFace\FODCleanupTask` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\InstallService\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) | Una sola fuente |
| `\Microsoft\Windows\InstallService\RestoreDevice` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\InstallService\ScanForUpdates` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\InstallService\ScanForUpdatesAsUser` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\InstallService\SmartRetry` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\InstallService\WakeUpAndContinueUpdates` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\InstallService\WakeUpAndScanForUpdates` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\Maintenance\WinSAT` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\MemoryDiagnostic\ProcessMemoryDiagnosticEvents` | 1 | deshabilitada (1: revi-playbook) | Una sola fuente |
| `\Microsoft\Windows\MemoryDiagnostic\RunFullMemoryDiagnostic` | 1 | deshabilitada (1: revi-playbook) | Una sola fuente |
| `\Microsoft\Windows\Mobile Broadband Accounts\MNO Metadata Parser` | 1 | deshabilitada (1: debloat-windows-10) | Una sola fuente |
| `\Microsoft\Windows\NetTrace\GatherNetworkInfo` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\PI\Sqm-Tasks` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\Shell\FamilySafetyMonitor` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\Shell\FamilySafetyRefresh` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\Shell\FamilySafetyUpload` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\Time Synchronization\ForceSynchronizeTime` | 1 | deshabilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\Time Synchronization\SynchronizeTime` | 1 | deshabilitada (1: optimizer) | Una sola fuente |
| `\Microsoft\Windows\UpdateAssistant\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\AC Power Download` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\AC Power Install` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Backup Scan` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Battery Saver Deferred Install` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Driver Install` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Maintenance Install` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\MusUx_LogonUpdateResults` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\MusUx_UpdateInterval` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Policy Install` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Reboot` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Reboot_AC` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Reboot_Battery` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Refresh Settings` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Report policies` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Resume On Boot` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Maintenance Work` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Retry Scan` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Scan Static Task` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Wake To Work` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Work` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan_LicenseAccepted` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan_OobeAppReady` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Universal Orchestrator Idle Start` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\Universal Orchestrator Start` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistant` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistantAllUsersRun` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistantCalendarRun` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistantWakeupRun` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateModelTask` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\USO_Broker_Display` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker_Display` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker_ReadyToReboot` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\UpdateOrchestrator\UUS Failover Task` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WaaSMedic\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) | Una sola fuente |
| `\Microsoft\Windows\WaaSMedic\PerformRemediation` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\AUScheduledInstall` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\AUSessionConnect` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\RUXIM\PLUGScheduler` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\Scheduled Start With Network` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\sih` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\sihboot` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\Windows\WindowsUpdate\sihpostreboot` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Microsoft\WindowsUpdate\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) | Una sola fuente |
| `\MicrosoftEdgeUpdateTaskMachineCore{*}` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\MicrosoftEdgeUpdateTaskMachineUA{*}` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\OneDrive Per-Machine Standalone Update` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\OneDrive Reporting Task-*` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\OneDrive Standalone Update Task-*` | 1 | deshabilitada (1: privacy-sexy) | Una sola fuente |
| `\Sophia\SoftwareDistribution` | 1 | eliminada (1: sophia) | Una sola fuente |
| `\Sophia\Temp` | 1 | eliminada (1: sophia) | Una sola fuente |
| `\Sophia\Windows Cleanup` | 1 | eliminada (1: sophia) | Una sola fuente |
| `MapsToastTask` | 1 | deshabilitada (1: sophia) | Una sola fuente |
| `MapsUpdateTask` | 1 | deshabilitada (1: sophia) | Una sola fuente |
| `OneDrive Standalone Update Task` | 1 | eliminada (1: optimizer) | Una sola fuente |
| `OneDrive Standalone Update Task v2` | 1 | eliminada (1: optimizer) | Una sola fuente |
| `OneDrive* Update*` | 1 | habilitada (1: sophia) | Una sola fuente |
| `RegIdleBackup` | 1 | habilitada (1: sophia) | Una sola fuente |
