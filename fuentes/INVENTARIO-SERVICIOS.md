# Servicios y tareas programadas en las fuentes (T-016)

Generado por `python -I herramientas/pipeline/servicios.py`: no se edita a mano. Son hechos leídos de las fuentes, no
una recomendación. Entre paréntesis, cuántas fuentes. `automatico`, `manual` y `habilitada` suelen ser la vuelta atrás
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

Sin lector: `bleachbit` (limpia historiales, no toca servicios ni tareas).

## Servicios

| Nombre | Fuentes | Estado que ponen |
|---|--:|---|
| `DiagTrack` | 11 | deshabilitado (10: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, thisiswin11, win11debloat, windows10debloater, winutil); automatico (4: sophia, thisiswin11, windows10debloater, xd-antispy) |
| `dmwappushservice` | 7 | deshabilitado (6: debloat-windows-10, optimizer, privacy-sexy, thisiswin11, tiny11builder, windows10debloater); automatico (3: thisiswin11, windows10debloater, xd-antispy) |
| `WerSvc` | 6 | deshabilitado (6: optimizer, privacy-sexy, revi-playbook, sophia, win11debloat, winutil); manual (1: sophia) |
| `diagnosticshub.standardcollector.service` | 4 | deshabilitado (4: debloat-windows-10, optimizer, privacy-sexy, revi-playbook) |
| `MapsBroker` | 4 | deshabilitado (3: atlas, debloat-windows-10, privacy-sexy); automatico (1: atlas); manual (1: winutil) |
| `PcaSvc` | 4 | deshabilitado (4: atlas, optimizer, privacy-sexy, revi-playbook) |
| `wuauserv` | 4 | deshabilitado (4: atlas, privacy-sexy, tiny11builder, winutil); manual (2: atlas, winutil) |
| `lfsvc` | 3 | deshabilitado (3: atlas, debloat-windows-10, winutil); manual (1: atlas) |
| `Sense` | 3 | deshabilitado (3: debloat-windows-10, privacy-sexy, tiny11builder) |
| `UsoSvc` | 3 | deshabilitado (3: atlas, privacy-sexy, winutil); automatico (1: winutil); manual (1: atlas) |
| `WdNisSvc` | 3 | deshabilitado (3: debloat-windows-10, privacy-sexy, tiny11builder) |
| `WinDefend` | 3 | deshabilitado (3: debloat-windows-10, privacy-sexy, tiny11builder) |
| `wisvc` | 3 | deshabilitado (3: optimizer, privacy-sexy, revi-playbook) |
| `WMPNetworkSvc` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) |
| `WSAIFabricSvc` | 3 | manual (2: bloatynosy, win11debloat); deshabilitado (1: winutil) |
| `WSearch` | 3 | deshabilitado (2: optimizer, winutil); según la opción (1: atlas) |
| `XblAuthManager` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) |
| `XblGameSave` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) |
| `XboxNetApiSvc` | 3 | deshabilitado (3: debloat-windows-10, optimizer, privacy-sexy) |
| `diagsvc` | 2 | deshabilitado (2: optimizer, privacy-sexy) |
| `edgeupdate` | 2 | deshabilitado (1: privacy-sexy); manual (1: revi-playbook) |
| `NetBT` | 2 | deshabilitado (2: atlas, revi-playbook); sistema (1: atlas) |
| `NlaSvc` | 2 | deshabilitado (1: privacy-sexy); manual (1: atlas) |
| `NvTelemetryContainer` | 2 | deshabilitado (2: optimizer, privacy-sexy) |
| `OneSyncSvc` | 2 | deshabilitado (2: privacy-sexy, winutil); automatico (1: winutil) |
| `RemoteRegistry` | 2 | deshabilitado (2: debloat-windows-10, optimizer) |
| `SharedAccess` | 2 | deshabilitado (2: debloat-windows-10, winutil) |
| `Spooler` | 2 | automatico (1: atlas); deshabilitado (1: atlas); manual (1: optimizer) |
| `SysMain` | 2 | deshabilitado (1: optimizer); según la opción (1: atlas) |
| `VSS` | 2 | deshabilitado (1: privacy-sexy); manual (1: sophia) |
| `VSStandardCollectorService150` | 2 | deshabilitado (2: optimizer, privacy-sexy); automatico (1: optimizer) |
| `WaaSMedicSvc` | 2 | deshabilitado (2: atlas, privacy-sexy); manual (1: atlas) |
| `WbioSrvc` | 2 | deshabilitado (2: debloat-windows-10, privacy-sexy) |
| `WdFilter` | 2 | deshabilitado (2: privacy-sexy, tiny11builder) |
| `WdiServiceHost` | 2 | deshabilitado (2: optimizer, revi-playbook); automatico (1: optimizer) |
| `WdiSystemHost` | 2 | automatico (1: optimizer); deshabilitado (1: revi-playbook) |
| `WdNisDrv` | 2 | deshabilitado (2: privacy-sexy, tiny11builder) |
| `wercplsupport` | 2 | deshabilitado (2: optimizer, privacy-sexy) |
| `AdobeARMservice` | 1 | deshabilitado (1: privacy-sexy) |
| `adobeupdateservice` | 1 | deshabilitado (1: privacy-sexy) |
| `BITS` | 1 | deshabilitado (1: winutil); manual (1: winutil) |
| `BluetoothUserService` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BTAGService` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthA2dp` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthAvctpSvc` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthEnum` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthHFEnum` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthLEEnum` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthMini` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BTHMODEM` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BthPan` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BTHPORT` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `bthserv` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `BTHUSB` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `cbdhsvc` | 1 | deshabilitado (1: privacy-sexy) |
| `CDPSvc` | 1 | manual (1: atlas) |
| `condrv` | 1 | automatico (1: revi-playbook) |
| `CscService` | 1 | deshabilitado (1: winutil) |
| `dam` | 1 | deshabilitado (1: revi-playbook) |
| `dbupdate` | 1 | deshabilitado (1: privacy-sexy) |
| `dbupdatem` | 1 | deshabilitado (1: privacy-sexy) |
| `DcpSvc` | 1 | deshabilitado (1: optimizer) |
| `DoSvc` | 1 | deshabilitado (1: privacy-sexy) |
| `edgeupdatem` | 1 | deshabilitado (1: privacy-sexy) |
| `eventlog` | 1 | automatico (1: atlas) |
| `Fax` | 1 | deshabilitado (1: optimizer) |
| `fdPHost` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `FDResPub` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `GpuEnergyDrv` | 1 | deshabilitado (1: revi-playbook) |
| `gupdate` | 1 | deshabilitado (1: privacy-sexy) |
| `gupdatem` | 1 | deshabilitado (1: privacy-sexy) |
| `HidBth` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `HomeGroupListener` | 1 | deshabilitado (1: optimizer) |
| `HomeGroupProvider` | 1 | deshabilitado (1: optimizer) |
| `KSecPkg` | 1 | arranque (1: atlas); deshabilitado (1: atlas) |
| `LanmanServer` | 1 | automatico (1: atlas); deshabilitado (1: atlas) |
| `LanmanWorkstation` | 1 | automatico (1: atlas); deshabilitado (1: atlas) |
| `lmhosts` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `LogiRegistryService` | 1 | deshabilitado (1: privacy-sexy) |
| `MDDlpSvc` | 1 | deshabilitado (1: privacy-sexy) |
| `MessagingService` | 1 | deshabilitado (1: privacy-sexy) |
| `Microsoft_Bluetooth_AvrcpTransport` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `MicrosoftEdgeElevationService` | 1 | deshabilitado (1: atlas) |
| `mpsdrv` | 1 | deshabilitado (1: privacy-sexy) |
| `MpsSvc` | 1 | deshabilitado (1: privacy-sexy) |
| `mrxsmb` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `mrxsmb10` | 1 | deshabilitado (1: privacy-sexy) |
| `mrxsmb20` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `MsSecCore` | 1 | deshabilitado (1: privacy-sexy) |
| `MsSecFlt` | 1 | deshabilitado (1: privacy-sexy) |
| `MsSecWfp` | 1 | deshabilitado (1: privacy-sexy) |
| `ndu` | 1 | deshabilitado (1: debloat-windows-10) |
| `netman` | 1 | manual (1: atlas) |
| `netprofm` | 1 | deshabilitado (1: privacy-sexy) |
| `NetTcpPortSharing` | 1 | deshabilitado (1: debloat-windows-10) |
| `NVDisplay.ContainerLocalSystem` | 1 | automatico (1: atlas); deshabilitado (1: atlas) |
| `PrintWorkFlowUserSvc` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `Razer Game Scanner Service` | 1 | deshabilitado (1: privacy-sexy) |
| `rdbss` | 1 | manual (1: atlas); sistema (1: atlas) |
| `rdyboost` | 1 | según la opción (1: atlas) |
| `RemoteAccess` | 1 | deshabilitado (1: debloat-windows-10) |
| `RetailDemo` | 1 | deshabilitado (1: privacy-sexy) |
| `RFCOMM` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `SecurityHealthService` | 1 | deshabilitado (1: privacy-sexy) |
| `SensorService` | 1 | deshabilitado (1: optimizer) |
| `SensrSvc` | 1 | deshabilitado (1: optimizer) |
| `SgrmAgent` | 1 | deshabilitado (1: privacy-sexy) |
| `SgrmBroker` | 1 | deshabilitado (1: privacy-sexy) |
| `srv2` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `SSDPSRV` | 1 | deshabilitado (1: atlas); manual (1: atlas) |
| `StorSvc` | 1 | manual (1: winutil) |
| `swprv` | 1 | manual (1: sophia) |
| `tcpipreg` | 1 | deshabilitado (1: revi-playbook) |
| `Telemetry` | 1 | deshabilitado (1: revi-playbook) |
| `TrkWks` | 1 | deshabilitado (1: debloat-windows-10) |
| `UCPD` | 1 | deshabilitado (1: revi-playbook) |
| `UnistoreSvc` | 1 | deshabilitado (1: privacy-sexy) |
| `UserDataSvc` | 1 | deshabilitado (1: privacy-sexy) |
| `WdBoot` | 1 | deshabilitado (1: privacy-sexy) |
| `webthreatdefsvc` | 1 | deshabilitado (1: privacy-sexy) |
| `webthreatdefusersvc` | 1 | deshabilitado (1: privacy-sexy) |
| `Wecsvc` | 1 | deshabilitado (1: revi-playbook) |
| `wlidsvc` | 1 | deshabilitado (1: privacy-sexy) |
| `WpnService` | 1 | deshabilitado (1: privacy-sexy) |
| `WpnUserService` | 1 | deshabilitado (1: privacy-sexy) |
| `wscsvc` | 1 | deshabilitado (1: privacy-sexy) |
| `xbgm` | 1 | deshabilitado (1: optimizer) |
| `XboxGipSvc` | 1 | deshabilitado (1: optimizer) |

## Tareas

| Nombre | Fuentes | Estado que ponen |
|---|--:|---|
| `\Microsoft\Windows\Customer Experience Improvement Program\Consolidator` | 8 | deshabilitada (8: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat, windows10debloater); habilitada (2: optimizer, windows10debloater) |
| `\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip` | 8 | deshabilitada (8: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat, windows10debloater); habilitada (2: optimizer, windows10debloater) |
| `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector` | 7 | deshabilitada (7: atlas, debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat); habilitada (1: optimizer) |
| `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser` | 6 | deshabilitada (6: debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia, win11debloat); habilitada (1: optimizer) |
| `\Microsoft\Windows\Autochk\Proxy` | 6 | deshabilitada (6: atlas, debloat-windows-10, optimizer, privacy-sexy, sophia, win11debloat); habilitada (1: optimizer) |
| `\Microsoft\Windows\Application Experience\StartupAppTask` | 5 | deshabilitada (5: debloat-windows-10, optimizer, privacy-sexy, sophia, win11debloat); habilitada (1: optimizer) |
| `\Microsoft\Windows\Windows Error Reporting\QueueReporting` | 5 | deshabilitada (5: debloat-windows-10, optimizer, privacy-sexy, revi-playbook, sophia); habilitada (2: optimizer, sophia) |
| `\Microsoft\Windows\Application Experience\PcaPatchDbTask` | 4 | deshabilitada (4: atlas, debloat-windows-10, optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Application Experience\ProgramDataUpdater` | 4 | deshabilitada (4: debloat-windows-10, optimizer, privacy-sexy, win11debloat); habilitada (1: optimizer) |
| `\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask` | 4 | deshabilitada (4: debloat-windows-10, optimizer, privacy-sexy, revi-playbook); habilitada (1: optimizer) |
| `\Microsoft\Office\OfficeTelemetryAgentFallBack` | 3 | deshabilitada (3: debloat-windows-10, optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Office\OfficeTelemetryAgentLogOn` | 3 | deshabilitada (3: debloat-windows-10, optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Application Experience\AitAgent` | 3 | deshabilitada (3: optimizer, privacy-sexy, revi-playbook); habilitada (1: optimizer) |
| `\Microsoft\Windows\Feedback\Siuf\DmClient` | 3 | deshabilitada (3: debloat-windows-10, optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) |
| `\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem` | 3 | deshabilitada (3: atlas, optimizer, revi-playbook); habilitada (2: atlas, optimizer) |
| `\Microsoft\Windows\Windows Defender\Windows Defender Cache Maintenance` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Windows Defender\Windows Defender Cleanup` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Windows Defender\Windows Defender Verification` | 3 | deshabilitada (2: debloat-windows-10, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Office\OfficeTelemetryAgentFallBack2016` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Office\OfficeTelemetryAgentLogOn2016` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\AppID\SmartScreenSpecific` | 2 | deshabilitada (2: debloat-windows-10, optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Application Experience\MareBackup` | 2 | deshabilitada (2: privacy-sexy, sophia) |
| `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp` | 2 | deshabilitada (2: sophia, win11debloat) |
| `\Microsoft\Windows\CloudExperienceHost\CreateObjectTask` | 2 | deshabilitada (2: debloat-windows-10, optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Customer Experience Improvement Program\BthSQM` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Customer Experience Improvement Program\Uploader` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Device Information\Device` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Device Information\Device User` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticResolver` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\ExploitGuard\ExploitGuard MDM policy Refresh` | 2 | deshabilitada (1: privacy-sexy); habilitada (1: optimizer) |
| `\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload` | 2 | deshabilitada (2: optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Scan` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) |
| `\Microsoft\Windows\UpdateOrchestrator\Start Oobe Expedite Work` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScanAfterUpdate` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) |
| `\Microsoft\Windows\WindowsUpdate\Automatic App Update` | 2 | deshabilitada (2: optimizer, privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\Scheduled Start` | 2 | deshabilitada (2: privacy-sexy, revi-playbook) |
| `\Microsoft\XblGameSave\XblGameSaveTask` | 2 | deshabilitada (2: optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) |
| `\Microsoft\XblGameSave\XblGameSaveTaskLogon` | 2 | deshabilitada (2: optimizer, windows10debloater); habilitada (2: optimizer, windows10debloater) |
| `\Mozilla\Firefox Default Browser Agent 308046B0AF4A39CB` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\Mozilla\Firefox Default Browser Agent D2CEEC440E2074BD` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\NvTmMon_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\NvTmRep_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `\NvTmRepOnLogon_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}` | 2 | deshabilitada (2: optimizer, privacy-sexy); habilitada (1: optimizer) |
| `OneDrive*` | 2 | eliminada (2: debloat-windows-10, xd-antispy) |
| `*OneDrive*` | 1 | eliminada (1: sophia) |
| `\Adobe Acrobat Update Task` | 1 | deshabilitada (1: privacy-sexy) |
| `\DropboxUpdateTaskMachineCore` | 1 | deshabilitada (1: privacy-sexy) |
| `\DropboxUpdateTaskMachineUA` | 1 | deshabilitada (1: privacy-sexy) |
| `\GoogleUpdateTaskMachineCore` | 1 | deshabilitada (1: privacy-sexy) |
| `\GoogleUpdateTaskMachineCore{*}` | 1 | deshabilitada (1: privacy-sexy) |
| `\GoogleUpdateTaskMachineUA` | 1 | deshabilitada (1: privacy-sexy) |
| `\GoogleUpdateTaskMachineUA{*}` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Office\*` | 1 | deshabilitada (1: revi-playbook) |
| `\Microsoft\Office\Office 15 Subscription Heartbeat` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319` | 1 | deshabilitada (1: debloat-windows-10) |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319 64` | 1 | deshabilitada (1: debloat-windows-10) |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319 64 Critical` | 1 | deshabilitada (1: debloat-windows-10) |
| `\Microsoft\Windows\.NET Framework\.NET Framework NGEN v4.0.30319 Critical` | 1 | deshabilitada (1: debloat-windows-10) |
| `\Microsoft\Windows\Application Experience\SdbinstMergeDbTask` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\AppxDeploymentClient\UCPD velocity` | 1 | deshabilitada (1: revi-playbook) |
| `\Microsoft\Windows\Customer Experience Improvement Program\Server\ServerCeipAssistant` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\Customer Experience Improvement Program\Server\ServerRoleCollector` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\Customer Experience Improvement Program\Server\ServerRoleUsageCollector` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\DiskCleanup\SilentCleanup` | 1 | habilitada (1: atlas) |
| `\Microsoft\Windows\DiskFootprint\Diagnostics` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\ErrorDetails\EnableErrorDetailsUpdate` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\FileHistory\File History (maintenance mode)` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Flighting\FeatureConfig\UsageDataReporting` | 1 | deshabilitada (1: atlas) |
| `\Microsoft\Windows\HelloFace\FODCleanupTask` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\InstallService\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) |
| `\Microsoft\Windows\InstallService\RestoreDevice` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\InstallService\ScanForUpdates` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\InstallService\ScanForUpdatesAsUser` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\InstallService\SmartRetry` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\InstallService\WakeUpAndContinueUpdates` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\InstallService\WakeUpAndScanForUpdates` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\Maintenance\WinSAT` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\MemoryDiagnostic\ProcessMemoryDiagnosticEvents` | 1 | deshabilitada (1: revi-playbook) |
| `\Microsoft\Windows\MemoryDiagnostic\RunFullMemoryDiagnostic` | 1 | deshabilitada (1: revi-playbook) |
| `\Microsoft\Windows\Mobile Broadband Accounts\MNO Metadata Parser` | 1 | deshabilitada (1: debloat-windows-10) |
| `\Microsoft\Windows\NetTrace\GatherNetworkInfo` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\PI\Sqm-Tasks` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Shell\FamilySafetyMonitor` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Shell\FamilySafetyRefresh` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Shell\FamilySafetyUpload` | 1 | deshabilitada (1: optimizer); habilitada (1: optimizer) |
| `\Microsoft\Windows\Time Synchronization\ForceSynchronizeTime` | 1 | deshabilitada (1: optimizer) |
| `\Microsoft\Windows\Time Synchronization\SynchronizeTime` | 1 | deshabilitada (1: optimizer) |
| `\Microsoft\Windows\UpdateAssistant\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) |
| `\Microsoft\Windows\UpdateOrchestrator\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) |
| `\Microsoft\Windows\UpdateOrchestrator\AC Power Download` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\AC Power Install` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Backup Scan` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Battery Saver Deferred Install` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Driver Install` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Maintenance Install` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\MusUx_LogonUpdateResults` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\MusUx_UpdateInterval` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Policy Install` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Reboot` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Reboot_AC` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Reboot_Battery` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Refresh Settings` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Report policies` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Resume On Boot` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Maintenance Work` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Retry Scan` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Scan Static Task` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Wake To Work` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Schedule Work` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan_LicenseAccepted` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan_OobeAppReady` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Universal Orchestrator Idle Start` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\Universal Orchestrator Start` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistant` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistantAllUsersRun` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistantCalendarRun` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateAssistantWakeupRun` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\UpdateModelTask` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\USO_Broker_Display` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker_Display` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker_ReadyToReboot` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\UpdateOrchestrator\UUS Failover Task` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WaaSMedic\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) |
| `\Microsoft\Windows\WaaSMedic\PerformRemediation` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) |
| `\Microsoft\Windows\WindowsUpdate\AUScheduledInstall` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\AUSessionConnect` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\RUXIM\PLUGScheduler` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\Scheduled Start With Network` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\sih` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\sihboot` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\Windows\WindowsUpdate\sihpostreboot` | 1 | deshabilitada (1: privacy-sexy) |
| `\Microsoft\WindowsUpdate\*` | 1 | deshabilitada (1: winutil); habilitada (1: winutil) |
| `\MicrosoftEdgeUpdateTaskMachineCore{*}` | 1 | deshabilitada (1: privacy-sexy) |
| `\MicrosoftEdgeUpdateTaskMachineUA{*}` | 1 | deshabilitada (1: privacy-sexy) |
| `\OneDrive Per-Machine Standalone Update` | 1 | deshabilitada (1: privacy-sexy) |
| `\OneDrive Reporting Task-*` | 1 | deshabilitada (1: privacy-sexy) |
| `\OneDrive Standalone Update Task-*` | 1 | deshabilitada (1: privacy-sexy) |
| `\Sophia\SoftwareDistribution` | 1 | eliminada (1: sophia) |
| `\Sophia\Temp` | 1 | eliminada (1: sophia) |
| `\Sophia\Windows Cleanup` | 1 | eliminada (1: sophia) |
| `MapsToastTask` | 1 | deshabilitada (1: sophia) |
| `MapsUpdateTask` | 1 | deshabilitada (1: sophia) |
| `OneDrive Standalone Update Task` | 1 | eliminada (1: optimizer) |
| `OneDrive Standalone Update Task v2` | 1 | eliminada (1: optimizer) |
| `OneDrive* Update*` | 1 | habilitada (1: sophia) |
| `RegIdleBackup` | 1 | habilitada (1: sophia) |
