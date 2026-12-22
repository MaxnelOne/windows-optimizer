# Ensayos de servicios, tareas y Windows Update: lo medido (T-016)

Son mediciones, no contrato: el contrato es el ADR 0019. Se hicieron en la VM del laboratorio (Windows Sandbox, Enterprise
26100, x64) como administrador común, sin tomar posesión de nada ni usar permisos de TrustedInstaller. Se repiten con
`servicios.ps1`, `tareas.ps1` y `actualizaciones.ps1` (este con `-ConRed`).

Algunos casos de los ensayos terminan en MAL a propósito: comparan con lo ideal, y lo que difiere es el dato.

## Servicios (2 corridas, 28 datos iguales)

- Hay 268 servicios comunes y 23 plantillas de servicio por usuario.
- Por la API se intentó cambiar los 214 comunes que se dejan abrir: 212 van y vuelven idénticos (clave entera y permisos).
  `DoSvc` y `wscsvc` se dejan abrir pero rechazan el cambio (error 5).
- Otros 34 rechazan siempre el cambio. Un cambio rechazado no deja nada a medias.
- Escribir el inicio en el registro de un servicio común no rige hasta reiniciar: la API lo muestra, pero al arrancarlo
  Windows usa el que tenía. Por eso el motor no lo usa como plan B.
- Pasar un servicio sin marca de inicio diferido a automático crea `DelayedAutostart`, y al volver queda en 0. Es lo mismo
  para Windows, pero no byte a byte.
- Deshabilitar no detiene: de 45 que corrían, siguieron corriendo los 45.
- `BITS` cambia solo entre automático y manual (3 de 3 corridas), y `CryptSvc` lo hizo en 1 de 3.
- Las 23 plantillas, por el registro, cambian y vuelven idénticas (1 corrida).

## Tareas programadas (2 corridas, 17 datos iguales)

- De 230 tareas, 195 se dejan habilitar y deshabilitar. Las otras 35 responden 0x80070005 y quedan como estaban.
- El XML vuelve igual en todas. En 8 el archivo no vuelve byte a byte.
- En 180 segundos ninguna volvió sola a su estado anterior.
- Después de revertir, `AppID\PolicyConverter` y `AppID\VerifiedPublisherCertStoreCheck` terminaron habilitadas aunque se
  habían dejado deshabilitadas. No se sabe por qué.
- Una tarea o una carpeta que no existe da 0x80070002.

Las 35 que se niegan:

- `\Microsoft\Windows\Application Experience\SdbinstMergeDbTask`
- `\Microsoft\Windows\BitLocker\BitLocker Encrypt All Drives`
- `\Microsoft\Windows\BitLocker\BitLocker MDM policy Refresh`
- `\Microsoft\Windows\BitLocker\BitLocker PIN Protector Removal`
- `\Microsoft\Windows\BitLocker\BitLocker PIN Protector Required`
- `\Microsoft\Windows\Chkdsk\SyspartRepair`
- `\Microsoft\Windows\Device Setup\Metadata Refresh`
- `\Microsoft\Windows\DeviceDirectoryClient\HandleCommand`
- `\Microsoft\Windows\DeviceDirectoryClient\HandleWnsCommand`
- `\Microsoft\Windows\DeviceDirectoryClient\IntegrityCheck`
- `\Microsoft\Windows\DeviceDirectoryClient\LocateCommandUserSession`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceAccountChange`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceLocationRightsChange`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterDevicePeriodic24`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterDevicePolicyChange`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceProtectionStateChanged`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceSettingChange`
- `\Microsoft\Windows\DeviceDirectoryClient\RegisterUserDevice`
- `\Microsoft\Windows\EDP\EDP App Launch Task`
- `\Microsoft\Windows\EDP\EDP Auth Task`
- `\Microsoft\Windows\EDP\EDP Inaccessible Credentials Task`
- `\Microsoft\Windows\EDP\StorageCardEncryption Task`
- `\Microsoft\Windows\Shell\ThemeAssetTask_SyncFODState` (ya venía deshabilitada)
- `\Microsoft\Windows\Shell\UpdateUserPictureTask`
- `\Microsoft\Windows\Shell\UpdateUserPictureTaskContained`
- `\Microsoft\Windows\UsageAndQualityInsights\UsageAndQualityInsights-MaintenanceTask`
- `\Microsoft\Windows\WaaSMedic\PerformRemediation` (ya venía deshabilitada)
- `\Microsoft\Windows\WindowsAI\ClickToDo\ModelCachingIdle`
- `\Microsoft\Windows\WindowsAI\ClickToDo\ModelCachingLimit`
- `\Microsoft\Windows\WindowsAI\ClickToDo\ModelCachingUpdate`
- `\Microsoft\Windows\WindowsAI\Recall\InitialConfiguration` (ya venía deshabilitada)
- `\Microsoft\Windows\WindowsAI\Recall\PolicyConfiguration`
- `\Microsoft\Windows\WindowsAI\Settings\InitialConfiguration`
- `\Microsoft\Windows\WindowsUpdate\Refresh Group Policy Cache`
- `\SoftLanding\<SID>\SoftLandingCreativeManagementTask`

## Windows Update (1 corrida, con red)

La Sandbox trae Windows Update apagado por directivas. El ensayo las quita, prende `UsoSvc` y comprueba que la VM pueda
buscar actualizaciones: encuentra 5. Si no pudiera, corta y no da nada por probado.

- `wuauserv`, `UsoSvc` y `BITS` se cambian por la API. `WaaSMedicSvc` y `DoSvc` responden 5 por la API y se cambian por el
  registro. Todos vuelven idénticos.
- La tarea `WindowsUpdate\Scheduled Start` se deja cambiar. `Refresh Group Policy Cache` y `WaaSMedic\PerformRemediation`
  responden 0x80070005.
- Las directivas de `WindowsUpdate` y `WindowsUpdate\AU` se dejan escribir y borrar.
- **Solo los servicios en deshabilitado:** una búsqueda pedida igual encuentra actualizaciones. En 300 segundos Windows no
  los vuelve a prender. `BITS` pasa solo de automático a manual (SYSTEM, evento 7040), como siempre. Las otras vueltas las
  hizo el propio ensayo.
- **Solo las directivas:** `NoAutoUpdate=1` y `DisableWindowsUpdateAccess=1` no impiden una búsqueda pedida por la API. Un
  servidor propio en 127.0.0.1 (`WUServer`, `WUStatusServer`, `UseWUServer=1`) junto con
  `DoNotConnectToWindowsUpdateInternetLocations=1` sí la frena: 0x80240438.
- **Después de borrar esa última, el registro queda idéntico pero la búsqueda sigue fallando.** Se probó reiniciar los
  servicios, `gpupdate /force`, correr las tareas y esperar 10 minutos. Sin reiniciar no vuelve. Lo que pasa al reiniciar
  no se pudo medir.
- Las tres tareas de `UpdateOrchestrator` que las fuentes dan por no modificables (`Schedule Scan`,
  `Start Oobe Expedite Work`, `StartOobeAppsScanAfterUpdate`) existen en el Windows 11 Pro de la PC. Un usuario común no
  puede ni leerlas, ni su clave de `TaskCache`: responde 0x80070005. Si un administrador puede cambiarlas no se midió.

## Lo que esta VM no permite medir

Hace falta un Windows 11 Pro completo, que se pueda reiniciar:

- Las copias de los servicios por usuario al volver a iniciar sesión.
- Si un cambio se mantiene después de reiniciar o de una actualización de Windows.
- Qué hacen `WaaSMedicSvc` y las tareas de `UpdateOrchestrator`: el primero viene deshabilitado y las segundas no están.
