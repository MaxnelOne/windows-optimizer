# Consenso entre proyectos

Ajustes que aparecen en **2 o más proyectos**, ordenados por cuántos los aplican. Cuantos más proyectos coinciden, más probado está el ajuste. Valores entre llaves: lo que escribe cada proyecto (Sophia lista los valores de ambas variantes, activar y desactivar).

## Registro (508 valores compartidos)

| # | Proyectos | Valor de registro | Valores por proyecto | Ejemplo de opción |
|---|---|---|---|---|
| 1 | 10 | `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo\Enabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 0; xd-AntiSpy: 0, 1 | Advertising |
| 2 | 10 | `HKCU\System\GameConfigStore\GameDVR_Enabled` | Atlas: 0, 1; BloatyNosy: 0, 1; Debloat-Windows-10: 0; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 1; playbook: 0; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Configure Windows Settings |
| 3 | 9 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowTaskViewButton` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; winutil: 1; xd-AntiSpy: 0, 1 | Configure Explorer -> Taskbar |
| 4 | 9 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy\TailoredExperiencesWithDiagnosticDataEnabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; winutil: 0; xd-AntiSpy: 0, 1 | AdvertisingID -Disable |
| 5 | 9 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search\SearchboxTaskbarMode` | Atlas: 1; BloatyNosy: 0, 2; Sophia-Script-for-Windows: 0, 1, 2; ThisIsWin11: 0, 1; Win11Debloat: 0, 1, 2; optimizer: 0; playbook: 1; winutil: 1; xd-AntiSpy: 0, 2 | Configure Explorer -> Taskbar |
| 6 | 8 | `HKCU\Software\Microsoft\Siuf\Rules\NumberOfSIUFInPeriod` | Atlas: 0; Sophia-Script-for-Windows: 0; ThisIsWin11: 0; Win11Debloat: 0; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 0 | Configure Windows Settings |
| 7 | 8 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338393Enabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 8 | 8 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-353694Enabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 9 | 8 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-353696Enabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 10 | 8 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowSyncProviderNotifications` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; optimizer: 0, 1; playbook: 0; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Configure Explorer View |
| 11 | 8 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarAl` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 1; winutil: 1; xd-AntiSpy: 0, 1 | Align Taskbar To Center |
| 12 | 8 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize\AppsUseLightTheme` | BloatyNosy: newValue; Debloat-Windows-10: 0; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 1; playbook: 0, 1; winutil: 0 | AppColorMode -Dark |
| 13 | 7 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-310093Enabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 14 | 7 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338389Enabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 15 | 7 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\HideFileExt` | Atlas: 0; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 1; playbook: 0; winutil: 0 | Configure Explorer View |
| 16 | 7 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarMn` | BloatyNosy: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; winutil: 0; xd-AntiSpy: 0, 1 | Configure Explorer -> Taskbar |
| 17 | 7 | `HKCU\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement\ScoobeSystemSettingEnabled` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; xd-AntiSpy: 0, 1 | Configure Explorer -> Notifications |
| 18 | 7 | `HKCU\System\GameConfigStore\GameDVR_FSEBehaviorMode` | Atlas: 2; BloatyNosy: 0, 2; Debloat-Windows-10: 2; ThisIsWin11: 0, 2; optimizer: 0, 2; playbook: 0; xd-AntiSpy: 0, 2 | Configuration |
| 19 | 7 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location\Value` | Atlas: Allow, Deny; BloatyNosy: Allow, Deny; Sophia-Script-for-Windows: Allow; ThisIsWin11: Allow, Deny; privacy.sexy: Deny; winutil: Deny; xd-AntiSpy: Allow, Deny | Configure App Permissions |
| 20 | 7 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowTelemetry` | Atlas: 0; BloatyNosy: 0, 1, 3; ThisIsWin11: 0, 3; optimizer: 0; playbook: 0; privacy.sexy: 0; xd-AntiSpy: 1, 3 | Configure Privacy -> Data Collection |
| 21 | 6 | `HKCU\Control Panel\Accessibility\StickyKeys\Flags` | Atlas: 506; Sophia-Script-for-Windows: 506, 510; Win11Debloat: 506; optimizer: 506, 510; playbook: 0; winutil: 506 | Configure Control Panel |
| 22 | 6 | `HKCU\Control Panel\International\User Profile\HttpAcceptLanguageOptOut` | Atlas: 1; Sophia-Script-for-Windows: 1; Win11Debloat: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 23 | 6 | `HKCU\Software\Microsoft\Input\TIPC\Enabled` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 0 | Configure Windows Settings |
| 24 | 6 | `HKCU\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy\HasAccepted` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 0 | Configure Windows Settings |
| 25 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\GlobalUserDisabled` | Atlas: 1, None; BloatyNosy: 0, 1; ThisIsWin11: 0, 1; privacy.sexy: 1; winutil: 1; xd-AntiSpy: 0, 1 | Background Apps |
| 26 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\RotatingLockScreenOverlayEnabled` | Atlas: 0, 1; BloatyNosy: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 27 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SilentInstalledAppsEnabled` | Atlas: 0; Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0 | Apps Auto Install |
| 28 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338387Enabled` | Atlas: 0, 1; BloatyNosy: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0; xd-AntiSpy: 0, 1 | Configure Content Delivery Manager |
| 29 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Hidden` | Atlas: 1; Sophia-Script-for-Windows: 1, 2; ThisIsWin11: 1, 2; Win11Debloat: 1; optimizer: 0, 1; winutil: 1 | Configure Explorer to Show All Files with File Extensions |
| 30 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Start_IrisRecommendations` | Atlas: 0; BloatyNosy: 0, 1; Sophia-Script-for-Windows: 0; Win11Debloat: 0; playbook: 0; xd-AntiSpy: 0, 1 | Configure Explorer |
| 31 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Start_TrackProgs` | Atlas: 0; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; winutil: 0 | Disable App Launch Tracking |
| 32 | 6 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDa` | Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; optimizer: 0; playbook: 0; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Configure Explorer -> Taskbar |
| 33 | 6 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize\SystemUsesLightTheme` | Sophia-Script-for-Windows: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 1; playbook: 0, 1; winutil: 0 | Configuration |
| 34 | 6 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection\AllowTelemetry` | Sophia-Script-for-Windows: 0, 1, 3; Win11Debloat: 0; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 0 | Configure Privacy -> Data Collection |
| 35 | 6 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\DisableAIDataAnalysis` | Atlas: 1, None; BloatyNosy: 0, 1; Win11Debloat: 1; optimizer: 1; playbook: 1; xd-AntiSpy: 0, 1 | Configure Windows Settings |
| 36 | 5 | `HKCU\Control Panel\Desktop\MenuShowDelay` | Atlas: 0; Debloat-Windows-10: 0; optimizer: 0, 400; playbook: 0; winutil: 200 | Configure Control Panel |
| 37 | 5 | `HKCU\Control Panel\Mouse\MouseSpeed` | Atlas: 0; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; playbook: 0; winutil: 1 | Configure Control Panel |
| 38 | 5 | `HKCU\Control Panel\Mouse\MouseThreshold1` | Atlas: 0; Sophia-Script-for-Windows: 0, 6; Win11Debloat: 0; playbook: 0; winutil: 6 | Configure Control Panel |
| 39 | 5 | `HKCU\Control Panel\Mouse\MouseThreshold2` | Atlas: 0; Sophia-Script-for-Windows: 0, 10; Win11Debloat: 0; playbook: 0; winutil: 10 | Configure Control Panel |
| 40 | 5 | `HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore\HarvestContacts` | Atlas: 0; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; winutil: 0 | Disable Input Telemetry |
| 41 | 5 | `HKCU\Software\Microsoft\Personalization\Settings\AcceptedPrivacyPolicy` | Atlas: 0; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; winutil: 0 | Disable Input Telemetry |
| 42 | 5 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SoftLandingEnabled` | Atlas: 0; BloatyNosy: 0, 1; Win11Debloat: 0; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 43 | 5 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\LaunchTo` | Atlas: 0, 1; Sophia-Script-for-Windows: 1, 2; Win11Debloat: 1, 2, 3; playbook: 1; winutil: 1 | Change the default location that File Explorer opens to 'Downloads' |
| 44 | 5 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings\TaskbarEndTask` | Atlas: 1; Sophia-Script-for-Windows: 1; Win11Debloat: 1; playbook: 1; winutil: 1 | Add 'End task' to the taskbar |
| 45 | 5 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects\VisualFXSetting` | Atlas: 0, 3; BloatyNosy: 0, 2; ThisIsWin11: 0, 2; winutil: 3; xd-AntiSpy: 0, 2 | Animation: Disable |
| 46 | 5 | `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR\AppCaptureEnabled` | Atlas: 0, None; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; optimizer: 0, 1; playbook: 0 | Configure Windows Settings |
| 47 | 5 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search\BingSearchEnabled` | Atlas: 0, None; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 1 | Configure Explorer -> Search |
| 48 | 5 | `HKCU\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot\TurnOffWindowsCopilot` | BloatyNosy: 0, 1; Win11Debloat: 1; optimizer: 1; privacy.sexy: 1; xd-AntiSpy: 0, 1 | Copilot Taskbar |
| 49 | 5 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\UserFeedbackAllowed` | Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; winutil: 0; xd-AntiSpy: 0, 1 | Disable Edge Feedback |
| 50 | 5 | `HKLM\Software\Policies\Microsoft\Windows\AppCompat\AITEnable` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Privacy -> Application Compatibility |
| 51 | 5 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableSoftLanding` | Atlas: 1; BloatyNosy: 0, 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Cloud Content |
| 52 | 5 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\DoNotShowFeedbackNotifications` | Atlas: 1; Win11Debloat: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Data Collection |
| 53 | 5 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\EnableActivityFeed` | Atlas: 0; optimizer: 0; playbook: 0; privacy.sexy: 0; winutil: 1 | Activity History - Disable |
| 54 | 5 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\PublishUserActivities` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0; winutil: 0 | Activity History - Disable |
| 55 | 5 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\UploadUserActivities` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0; winutil: 0 | Activity History - Disable |
| 56 | 4 | `HKCU\Control Panel\Desktop\AutoEndTasks` | Atlas: 1; Debloat-Windows-10: 1; optimizer: 1; playbook: 1 | Configure Control Panel |
| 57 | 4 | `HKCU\Control Panel\Desktop\HungAppTimeout` | Atlas: 2000; Debloat-Windows-10: 4000; optimizer: 1000; playbook: 2000 | Configure Control Panel |
| 58 | 4 | `HKCU\Control Panel\Desktop\WaitToKillAppTimeout` | Atlas: 2000; Debloat-Windows-10: 5000; optimizer: 2000; playbook: 2000 | Configure Control Panel |
| 59 | 4 | `HKCU\Software\Microsoft\GameBar\ShowStartupPanel` | Atlas: 0, None; Sophia-Script-for-Windows: 0, 1; optimizer: 0, 1; playbook: 0 | Disable Game Bar |
| 60 | 4 | `HKCU\Software\Microsoft\InputPersonalization\RestrictImplicitInkCollection` | Atlas: 1; Win11Debloat: 1; optimizer: 1; winutil: 1 | Disable Input Telemetry |
| 61 | 4 | `HKCU\Software\Microsoft\InputPersonalization\RestrictImplicitTextCollection` | Atlas: 1; Win11Debloat: 1; optimizer: 1; winutil: 1 | Disable Input Telemetry |
| 62 | 4 | `HKCU\Software\Microsoft\Siuf\Rules\PeriodInNanoSeconds` | Atlas: None; ThisIsWin11: 0; optimizer: 0; winutil: <RemoveEntry> | Disable Windows Feedback |
| 63 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\OemPreInstalledAppsEnabled` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 64 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\PreInstalledAppsEnabled` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 65 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338388Enabled` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 66 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SystemPaneSuggestionsEnabled` | Atlas: 0; Win11Debloat: 0; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 67 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\EnableSnapAssistFlyout` | Atlas: 0, 1; ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 1 | Disable Snap Assist |
| 68 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowCopilotButton` | Atlas: 0; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0 | Copilot: Disable |
| 69 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Start_AccountNotifications` | Atlas: 0; Sophia-Script-for-Windows: 0; Win11Debloat: 0; playbook: 0 | Configure Explorer |
| 70 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\OperationStatusManager\EnthusiastMode` | Atlas: 1; Sophia-Script-for-Windows: 0, 1; optimizer: 0, 1; playbook: 1 | Configure Explorer |
| 71 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications\ToastEnabled` | ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0; winutil: 0 | Add Cast To Device |
| 72 | 4 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy\01` | Atlas: 1; Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; winutil: 0 | Configure Storage Sense |
| 73 | 4 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\EnableTransparency` | ThisIsWin11: 0, 1; Win11Debloat: 0; optimizer: 0, 00000000, 00000001; playbook: 0 | Configure Windows Settings |
| 74 | 4 | `HKCU\Software\Policies\Microsoft\Windows\Explorer\DisableSearchBoxSuggestions` | Sophia-Script-for-Windows: 1; Win11Debloat: 1; optimizer: 1; playbook: 1 | BingSearch -Disable |
| 75 | 4 | `HKCU\Software\Policies\Microsoft\Windows\WindowsAI\DisableAIDataAnalysis` | BloatyNosy: 0, 1; Win11Debloat: 1; optimizer: 1; xd-AntiSpy: 0, 1 | Disable Co Pilot AI |
| 76 | 4 | `HKLM\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR\value` | Atlas: 0, 1; BloatyNosy: 0, 1; ThisIsWin11: 0, 1; xd-AntiSpy: 0, 1 | Disable Game Bar |
| 77 | 4 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching\SearchOrderConfig` | Debloat-Windows-10: 0; Win11Debloat: 3; privacy.sexy: 0; winutil: 0 | Disable Windows Update driver search |
| 78 | 4 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\VerboseStatus` | Atlas: 1, None; BloatyNosy: 0, 1; winutil: 1; xd-AntiSpy: 0, 1 | Enable verbose startup, shutdown, logon, and logoff status messages |
| 79 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\EdgeShoppingAssistantEnabled` | Win11Debloat: 0; privacy.sexy: 0; winutil: 0; xd-AntiSpy: 0, 1 | Disable Edge Shopping Assistant |
| 80 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\PersonalizationReportingEnabled` | Win11Debloat: 0; optimizer: 0; privacy.sexy: 0; winutil: 0 | Disable Edge Telemetry |
| 81 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\MRT\DontReportInfectionInformation` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure general updates settings |
| 82 | 4 | `HKLM\Software\Policies\Microsoft\SQMClient\Windows\CEIPEnable` | Atlas: 0; optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Privacy -> Customer Experience Improvement Program (CEIP) |
| 83 | 4 | `HKLM\Software\Policies\Microsoft\Windows NT\CurrentVersion\Software Protection Platform\NoGenTicket` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Disable Key Management System Telemetry |
| 84 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo\DisabledByGroupPolicy` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 85 | 4 | `HKLM\Software\Policies\Microsoft\Windows\AppCompat\DisableEngine` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Application Compatibility |
| 86 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat\DisableInventory` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Application Compatibility |
| 87 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat\DisablePCA` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Application Compatibility |
| 88 | 4 | `HKLM\Software\Policies\Microsoft\Windows\AppCompat\DisableUAR` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Application Compatibility |
| 89 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization\DODownloadMode` | Atlas: 0, None; playbook: 0; privacy.sexy: 0; winutil: 0 | Configure general updates settings |
| 90 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer\ShowOrHideMostUsedApps` | Atlas: 2, None; BloatyNosy: 0, 2; ThisIsWin11: 2; xd-AntiSpy: 1, 2 | Configure Start Menu |
| 91 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR\AllowGameDVR` | Atlas: 0; Win11Debloat: 0; optimizer: 0, 1; privacy.sexy: 0 | Disable Game Bar |
| 92 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\OOBE\DisablePrivacyExperience` | Atlas: 1; BloatyNosy: 0, 1; playbook: 1; xd-AntiSpy: 0, 1 | Disable OOBE Privacy Experience |
| 93 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization\NoLockScreen` | Atlas: 1, None; BloatyNosy: 0, 1; winutil: 1; xd-AntiSpy: 0, 1 | Lock Screen |
| 94 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\AllowCrossDeviceClipboard` | Atlas: 0; optimizer: 0; playbook: 1; privacy.sexy: 0 | Configure Windows Settings |
| 95 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\TabletPC\PreventHandwritingDataSharing` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Disable Input Telemetry |
| 96 | 4 | `HKLM\Software\Policies\Microsoft\Windows\Windows Error Reporting\Disabled` | Atlas: 1; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Windows Error Reporting |
| 97 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\AllowCloudSearch` | Atlas: 0, None; optimizer: 0; playbook: 2; privacy.sexy: 0 | Configure Explorer -> Search |
| 98 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\AllowCortana` | Win11Debloat: 0; optimizer: 0; playbook: 1; privacy.sexy: 0 | Configure Explorer -> Search |
| 99 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\ConnectedSearchUseWeb` | Atlas: 0, None; optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Explorer -> Search |
| 100 | 4 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\DisableWebSearch` | Atlas: 1, None; optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Explorer -> Search |
| 101 | 4 | `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling\PowerThrottlingOff` | BloatyNosy: 0, 1; Debloat-Windows-10: 1; ThisIsWin11: 1; xd-AntiSpy: 0, 1 | Power Throttling |
| 102 | 4 | `HKU\S-1-5-20\Software\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Settings\DownloadMode` | Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0; optimizer: 0; privacy.sexy: 0 | DeliveryOptimization -Disable |
| 103 | 3 | `HKCU\Control Panel\Accessibility\Keyboard Response\Flags` | Atlas: 122; optimizer: 122, 126; playbook: 0 | Configure Control Panel |
| 104 | 3 | `HKCU\Control Panel\Accessibility\ToggleKeys\Flags` | Atlas: 58; optimizer: 58, 62; playbook: 0 | Configure Control Panel |
| 105 | 3 | `HKCU\Control Panel\Desktop\JPEGImportQuality` | Atlas: 100; Sophia-Script-for-Windows: 100; playbook: 100 | Configure Control Panel |
| 106 | 3 | `HKCU\Control Panel\Desktop\LowLevelHooksTimeout` | Debloat-Windows-10: 4096; optimizer: 1000; playbook: 1000 | Configure Control Panel |
| 107 | 3 | `HKCU\Control Panel\Desktop\UserPreferencesMask` | Atlas: [144, 18, 3, 128, 16, 0, 0, 0], [158, 30, 7, 128, 18, 0, 0, 0]; Win11Debloat: hex:90,12,07,80,10,00,00,00; winutil: ([byte[]](144,18,3,128,16,0,0,0)) | Animation: Disable |
| 108 | 3 | `HKCU\Control Panel\Desktop\WindowArrangementActive` | Sophia-Script-for-Windows: 1; Win11Debloat: 0; winutil: 1 | Disable window snapping |
| 109 | 3 | `HKCU\Control Panel\Desktop\WindowMetrics\MinAnimate` | Atlas: 0, 1; playbook: 0; winutil: 0 | Animation: Disable |
| 110 | 3 | `HKCU\Control Panel\Keyboard\PrintScreenKeyForSnippingEnabled` | Atlas: 0; Sophia-Script-for-Windows: 0, 1; privacy.sexy: 0 | Disable Print Screen keyboard shortcut for Snipping Tool |
| 111 | 3 | `HKCU\Control Panel\Mouse\MouseHoverTime` | Atlas: 20; optimizer: 0, 400; playbook: 400 | Minimize Mouse Hover Time for Item Info |
| 112 | 3 | `HKCU\Control Panel\UnsupportedHardwareNotificationCache\SV2` | ThisIsWin11: 0; optimizer: 0; playbook: 0 | Bypass requirements |
| 113 | 3 | `HKCU\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}\System.IsPinnedToNameSpaceTree` | Atlas: 0, 1; Win11Debloat: 0; winutil: 0 | File Explorer Home and Gallery - Disable |
| 114 | 3 | `HKCU\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}\System.IsPinnedToNameSpaceTree` | Atlas: 0, None; Win11Debloat: 0; winutil: 0 | Disable File Explorer Home |
| 115 | 3 | `HKCU\Software\Microsoft\Clipboard\EnableClipboardHistory` | optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Windows Settings |
| 116 | 3 | `HKCU\SOFTWARE\Microsoft\GameBar\UseNexusForGameBarEnabled` | Atlas: 0, None; Win11Debloat: 0; optimizer: 0, 1 | Disable Game Bar |
| 117 | 3 | `HKCU\Software\Microsoft\Input\Settings\InsightsEnabled` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 118 | 3 | `HKCU\SOFTWARE\Microsoft\TabletTip\1.7\EnableAutocorrection` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 119 | 3 | `HKCU\SOFTWARE\Microsoft\TabletTip\1.7\EnableDoubleTapSpace` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 120 | 3 | `HKCU\SOFTWARE\Microsoft\TabletTip\1.7\EnablePredictionSpaceInsertion` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 121 | 3 | `HKCU\SOFTWARE\Microsoft\TabletTip\1.7\EnableSpellchecking` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 122 | 3 | `HKCU\SOFTWARE\Microsoft\TabletTip\1.7\EnableTextPrediction` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 123 | 3 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost\EnableWebContentEvaluation` | optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Security |
| 124 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location\Value` | Sophia-Script-for-Windows: Allow; optimizer: Deny; playbook: Deny | Configure Windows Settings |
| 125 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\ContentDeliveryAllowed` | Atlas: 0, 1; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 126 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\FeatureManagementEnabled` | Atlas: 0, 1; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 127 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\PreInstalledAppsEverEnabled` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 128 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\RotatingLockScreenEnabled` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Privacy -> Content Delivery Manager |
| 129 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContentEnabled` | Atlas: 0, 1; optimizer: 0; playbook: 0 | Configure Content Delivery Manager |
| 130 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\DisallowShaking` | Atlas: 1; Sophia-Script-for-Windows: 0, 1; optimizer: 0, 1 | AeroShaking -Disable |
| 131 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Start_Layout` | Atlas: 1; BloatyNosy: 0, 1; xd-AntiSpy: 0, 1 | Show More Pins in Start |
| 132 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarAnimations` | Atlas: 0, 1; playbook: 0; winutil: 0 | Animation: Disable |
| 133 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\UseCompactMode` | Atlas: 0, 1; Sophia-Script-for-Windows: 0, 1; optimizer: 0, 1 | CompactView: Disable |
| 134 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers\DisableAutoplay` | Atlas: 1; Sophia-Script-for-Windows: 0, 1; playbook: 1 | Autoplay -Disable |
| 135 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ShowRecent` | Atlas: 0; Sophia-Script-for-Windows: 0, 1; privacy.sexy: 0 | Disable the display of recently used files in Quick Access |
| 136 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\HideSCAMeetNow` | Win11Debloat: 1; optimizer: 1; playbook: 1 | Configure Explorer -> Taskbar |
| 137 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoLowDiskSpaceChecks` | Atlas: 1; optimizer: 00000001; playbook: 1 | Configure Explorer |
| 138 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoResolveSearch` | Atlas: 1; optimizer: 00000001; playbook: 1 | Configure Explorer -> Start Menu |
| 139 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Search\CortanaConsent` | optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Explorer -> Search |
| 140 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings\IsDeviceSearchHistoryEnabled` | Atlas: 0, None; optimizer: 0; privacy.sexy: 1 | Configure Windows Search Privacy |
| 141 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings\IsDynamicSearchBoxEnabled` | Atlas: 0, 1; Sophia-Script-for-Windows: 0, 1; privacy.sexy: 1 | BingSearch -Disable |
| 142 | 3 | `HKCU\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications\EnableAccountNotifications` | Atlas: 0; Win11Debloat: 0; playbook: 1 | Configure Content Delivery Manager |
| 143 | 3 | `HKCU\SOFTWARE\Policies\Microsoft\Edge\HubsSidebarEnabled` | BloatyNosy: 0, 1; optimizer: 0; xd-AntiSpy: 0, 1 | Copilot MSEdge |
| 144 | 3 | `HKLM\SOFTWARE\Microsoft\Input\TIPC\Enabled` | Atlas: 0; playbook: 0; privacy.sexy: 0 | Configure Windows Settings |
| 145 | 3 | `HKLM\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\config\AutoConnectAllowedOEM` | optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Windows Settings |
| 146 | 3 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\CompatTelRunner.exe\Debugger` | ThisIsWin11: %windir%\System32\taskkill.exe; playbook: %windir%\System32\taskkill.exe; privacy.sexy: %SYSTEMROOT%\System32\taskkill.exe | Compatibility Telemetry |
| 147 | 3 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\NetworkThrottlingIndex` | Debloat-Windows-10: 4294967295; optimizer: tempInt; playbook: 10 | Disable Network Throttling |
| 148 | 3 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\SystemResponsiveness` | Atlas: 10; Debloat-Windows-10: 0; optimizer: 1, 14 | Configure the Multimedia Class Scheduler Service |
| 149 | 3 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Sensor\Overrides\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}\SensorPermissionState` | optimizer: 0; privacy.sexy: 0; winutil: 0 | Disable location |
| 150 | 3 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo\Enabled` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Windows Settings |
| 151 | 3 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appDiagnostics\Value` | Atlas: Deny; playbook: Deny; privacy.sexy: Deny | Configure App Permissions |
| 152 | 3 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userAccountInformation\Value` | Atlas: Deny; playbook: Deny; privacy.sexy: Deny | Configure App Permissions |
| 153 | 3 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\SmartScreenEnabled` | Sophia-Script-for-Windows: Off, Warn; optimizer: Off; privacy.sexy: Off | AppsSmartScreen -Disable |
| 154 | 3 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\AllowOnlineTips` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Control Panel |
| 155 | 3 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\HideSCAMeetNow` | optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Explorer -> Taskbar |
| 156 | 3 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoInternetOpenWith` | Atlas: 1; playbook: 1; privacy.sexy: 1 | Disable "Internet File Association" service |
| 157 | 3 | `HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting\Disabled` | optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Privacy -> Windows Error Reporting |
| 158 | 3 | `HKLM\SOFTWARE\Microsoft\WindowsSelfHost\UI\Visibility\HideInsiderPage` | Atlas: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 159 | 3 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\RestartNotificationsAllowed2` | Atlas: 0, None; Sophia-Script-for-Windows: 0, 1; playbook: 0 | Configure general updates settings |
| 160 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Biometrics\Enabled` | ThisIsWin11: 0, 1; optimizer: 0; privacy.sexy: 0 | Biometrics |
| 161 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Dsh\AllowNewsAndInterests` | Atlas: 0; optimizer: 0; playbook: 0 | Configure Explorer -> Taskbar |
| 162 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\AlternateErrorPagesEnabled` | Win11Debloat: 0; privacy.sexy: 0; winutil: 0 | Disable Edge failed page data collection and suggestions |
| 163 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\DefaultBrowserSettingsCampaignEnabled` | Win11Debloat: 0; optimizer: 0; winutil: 0 | Disable Edge Discover Bar |
| 164 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\DiagnosticData` | Win11Debloat: 0; privacy.sexy: 0; winutil: 0 | Disable Edge diagnostic data sending |
| 165 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\EdgeCollectionsEnabled` | privacy.sexy: 0; winutil: 0; xd-AntiSpy: 0, 1 | Disable Edge Collections feature |
| 166 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\HideFirstRunExperience` | Win11Debloat: 1; winutil: 1; xd-AntiSpy: 0, 1 | Disable ads, suggestions and newsfeed in Edge |
| 167 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\HubsSidebarEnabled` | Win11Debloat: 0; optimizer: 0; privacy.sexy: 0 | Disable AI features in Microsoft Edge |
| 168 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\NewTabPageHideDefaultTopSites` | Win11Debloat: 1; privacy.sexy: 0; xd-AntiSpy: 0, 1 | Default Top Sites |
| 169 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\ShowMicrosoftRewards` | Win11Debloat: 0; privacy.sexy: 0; winutil: 0 | Disable Edge Microsoft Rewards |
| 170 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\ShowRecommendationsEnabled` | Win11Debloat: 0; privacy.sexy: 0; winutil: 0 | Disable Edge feature ads |
| 171 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\SpotlightExperiencesAndRecommendationsEnabled` | Win11Debloat: 0; optimizer: 0; privacy.sexy: 0 | Disable Edge Telemetry |
| 172 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\WebWidgetAllowed` | optimizer: 0; privacy.sexy: 0; winutil: 0 | Disable Edge Discover Bar |
| 173 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\FindMyDevice\AllowFindMyDevice` | Atlas: 0; Win11Debloat: 0; optimizer: 0 | Disable Find My Device |
| 174 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet\SubmitSamplesConsent` | Win11Debloat: 2; playbook: 2; privacy.sexy: 2 | Configure Security |
| 175 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableCloudOptimizedContent` | Atlas: 1, None; optimizer: 1; playbook: 1 | Configure Privacy -> Cloud Content |
| 176 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableWindowsConsumerFeatures` | optimizer: 1; privacy.sexy: 1; winutil: 1 | ConsumerFeatures - Disable |
| 177 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Device Metadata\PreventDeviceMetadataFromNetwork` | Win11Debloat: 1; privacy.sexy: 1; winutil: 1 | Disable Windows Update hardware information collection |
| 178 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer\DisableSearchBoxSuggestions` | Atlas: 1, None; optimizer: 1; privacy.sexy: 1 | Configure Windows Search Privacy |
| 179 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\HandwritingErrorReports\PreventHandwritingErrorReports` | Atlas: 1; playbook: 1; privacy.sexy: 1 | Disable Input Telemetry |
| 180 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableLocation` | Win11Debloat: 1; optimizer: 1; privacy.sexy: 1 | Disable Windows location services & app location access |
| 181 | 3 | `HKLM\Software\Policies\Microsoft\Windows\Messaging\AllowMessageSync` | Atlas: 0; optimizer: 0; playbook: 0 | Disallow Message Service Cloud Sync |
| 182 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds\AllowBuildPreview` | Atlas: 0; playbook: 0; privacy.sexy: 0 | Configure general updates settings |
| 183 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds\EnableConfigFlighting` | Atlas: 0; playbook: 0; privacy.sexy: 0 | Configure Privacy -> Data Collection |
| 184 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableApplicationSettingSync` | optimizer: 2; playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 185 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableApplicationSettingSyncUserOverride` | optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 186 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableCredentialsSettingSync` | optimizer: 2; playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 187 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableCredentialsSettingSyncUserOverride` | optimizer: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 188 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableSettingSync` | Atlas: 2; playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 189 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableSettingSyncUserOverride` | Atlas: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 190 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableSyncOnPaidNetwork` | Atlas: 1; playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 191 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableWindowsSettingSync` | Atlas: 2; playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 192 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\AllowClipboardHistory` | optimizer: 0; playbook: 1; privacy.sexy: 0 | Configure Windows Settings |
| 193 | 3 | `HKLM\Software\Policies\Microsoft\Windows\System\RSoPLogging` | Atlas: 0; optimizer: 0; playbook: 0 | Disable Resultant Set of Policy (RSoP) Logging |
| 194 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\AllowSearchToUseLocation` | Atlas: 0; playbook: 0; privacy.sexy: 0 | Configure Explorer -> Search |
| 195 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\ConnectedSearchUseWebOverMeteredConnections` | optimizer: 0; playbook: 0; privacy.sexy: 0 | Configure Explorer -> Search |
| 196 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot\TurnOffWindowsCopilot` | Win11Debloat: 1; optimizer: 1; privacy.sexy: 1 | Disable Co Pilot AI |
| 197 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\AUOptions` | Atlas: 2, None; optimizer: 2; privacy.sexy: 2 | AutomaticUpdates: Disable |
| 198 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\NoAutoRebootWithLoggedOnUsers` | Atlas: 1; Win11Debloat: 1; optimizer: 1 | Disable Automatic Updates |
| 199 | 3 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\ExcludeWUDriversInQualityUpdate` | Win11Debloat: 1; optimizer: 0, 1; privacy.sexy: 1 | Disable Windows Update driver downloads |
| 200 | 3 | `HKLM\SOFTWARE\Policies\WindowsNotepad\DisableAIFeatures` | Atlas: 1; Win11Debloat: 1; winutil: 1 | Disable AI features in Notepad |
| 201 | 3 | `HKLM\SYSTEM\ControlSet001\Services\DiagTrack\Start` | BloatyNosy: 2, 4; ThisIsWin11: 2, 4; xd-AntiSpy: 2, 4 | Telemetry |
| 202 | 3 | `HKLM\SYSTEM\ControlSet001\Services\dmwappushservice\Start` | BloatyNosy: 2, 4; ThisIsWin11: 2, 4; xd-AntiSpy: 2, 4 | Telemetry |
| 203 | 3 | `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl\DisplayParameters` | Atlas: 1; Sophia-Script-for-Windows: 0, 1; winutil: 1 | BSoD Verbose Mode |
| 204 | 3 | `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\LongPathsEnabled` | Atlas: 1; optimizer: 0, 1; winutil: 1 | Disable Long Paths |
| 205 | 3 | `HKLM\SYSTEM\CurrentControlSet\Control\Remote Assistance\fAllowToGetHelp` | Atlas: 0; optimizer: 0, 1; privacy.sexy: 0 | Disable Performance Tweaks |
| 206 | 3 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\DisableWpbtExecution` | Atlas: 1; Win11Debloat: 1; winutil: 1 | Disable Windows Platform Binary Table Execution (WPBT) |
| 207 | 3 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power\HiberbootEnabled` | Atlas: 0; Debloat-Windows-10: 0; Win11Debloat: 0 | Configure Power Settings |
| 208 | 3 | `HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation\RealTimeIsUniversal` | optimizer: 1; playbook: 1; winutil: 1 | Date & Time - Set Time to UTC |
| 209 | 3 | `HKLM\SYSTEM\Setup\LabConfig\BypassRAMCheck` | ThisIsWin11: 1; optimizer: 1; playbook: 1 | Bypass requirements |
| 210 | 3 | `HKLM\SYSTEM\Setup\LabConfig\BypassSecureBootCheck` | ThisIsWin11: 1; optimizer: 1; playbook: 1 | Bypass requirements |
| 211 | 3 | `HKLM\SYSTEM\Setup\LabConfig\BypassTPMCheck` | ThisIsWin11: 1; optimizer: 1; playbook: 1 | Bypass requirements |
| 212 | 3 | `HKLM\SYSTEM\Setup\UpgradeNotification\UpgradeAvailable` | Atlas: 0, None; optimizer: 0, 1; playbook: 0 | Configure general updates settings |
| 213 | 2 | `HKCR\ms-gamebar\URL Protocol` | Win11Debloat: ; playbook:  | Disable Game Bar integration |
| 214 | 2 | `HKCU\Control Panel\Accessibility\HighContrast\Flags` | Atlas: 4194; playbook: 0 | Configure Control Panel |
| 215 | 2 | `HKCU\Control Panel\Accessibility\MouseKeys\Flags` | Atlas: 186; playbook: 0 | Configure Control Panel |
| 216 | 2 | `HKCU\Control Panel\Desktop\DragFullWindows` | Atlas: 1; winutil: 0 | Animation: Disable |
| 217 | 2 | `HKCU\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}\System.IsPinnedToNameSpaceTree` | Win11Debloat: 0; privacy.sexy: 0 | Hide 'OneDrive' from navigation pane |
| 218 | 2 | `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell\FolderType` | Atlas: NotSpecified; playbook: NotSpecified | AutomaticFolderDiscovery: Disable |
| 219 | 2 | `HKCU\Software\Microsoft\GameBar\AllowAutoGameMode` | optimizer: 0, 1; winutil: 1 | Disable Gaming Mode |
| 220 | 2 | `HKCU\Software\Microsoft\GameBar\AutoGameModeEnabled` | optimizer: 0, 1; winutil: 1 | Disable Gaming Mode |
| 221 | 2 | `HKCU\SOFTWARE\Microsoft\MediaPlayer\Preferences\UsageTracking` | Atlas: 0; privacy.sexy: 0 | Configure Windows Media Player |
| 222 | 2 | `HKCU\SOFTWARE\Microsoft\Multimedia\Audio\UserDuckingPreference` | Atlas: 3; playbook: 3 | Do Not Reduce Sounds While in a Call |
| 223 | 2 | `HKCU\Software\Microsoft\Office\16.0\Outlook\Options\General\HideNewOutlookToggle` | privacy.sexy: 1; winutil: 0 | Microsoft Outlook New Version |
| 224 | 2 | `HKCU\SOFTWARE\Microsoft\Office\16.0\Outlook\Preferences\UseNewOutlook` | privacy.sexy: 0; winutil: 1 | Disable Outlook automatic redirection |
| 225 | 2 | `HKCU\Software\Microsoft\VisualStudio\Telemetry\TurnOffSwitch` | optimizer: 1; privacy.sexy: 1 | Disable Visual Studio Telemetry |
| 226 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost\PreventOverride` | optimizer: 0; privacy.sexy: 0 | Disable Smart Screen |
| 227 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\activity\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 228 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appDiagnostics\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 229 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appointments\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Calendar |
| 230 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\bluetoothSync\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 231 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\broadFileSystemAccess\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 232 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\chat\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 233 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\documentsLibrary\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 234 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone\Value` | ThisIsWin11: Allow, Deny; playbook: Allow | Configure Windows Settings |
| 235 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\picturesLibrary\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 236 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\radios\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 237 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userAccountInformation\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Account Info |
| 238 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userDataTasks\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 239 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\videosLibrary\Value` | ThisIsWin11: Allow, Deny; playbook: Deny | Configure Windows Settings |
| 240 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam\Value` | ThisIsWin11: Allow, Deny; playbook: Allow | Camera |
| 241 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP\CdpSessionUserAuthzPolicy` | Atlas: 1; optimizer: 0 | Disable Shared Experiences |
| 242 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\CDP\NearShareChannelUserAuthzPolicy` | Atlas: 0; optimizer: 0 | Disable Shared Experiences |
| 243 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\RemediationRequired` | Atlas: 0; playbook: 0 | Configure Content Delivery Manager |
| 244 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-314559Enabled` | optimizer: 0; playbook: 0 | Configure Privacy -> Content Delivery Manager |
| 245 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-353698Enabled` | Win11Debloat: 0; playbook: 0 | Configure Windows Settings |
| 246 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration\IsResumeAllowed` | Atlas: 0, 1; playbook: 0 | Configure Windows Settings |
| 247 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\DeliveryOptimization\SystemSettingsDownloadMode` | optimizer: 3; privacy.sexy: 0 | Disable Automatic Updates |
| 248 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\DeviceAccess\Global\LooselyCoupled\Value` | optimizer: Deny; privacy.sexy: Deny | Disable app access to unpaired wireless devices |
| 249 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack\ShowedToastAtLevel` | Sophia-Script-for-Windows: 1, 3; optimizer: 1 | DiagnosticDataLevel -Default |
| 250 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\AutoCheckSelect` | Atlas: 0; Sophia-Script-for-Windows: 0, 1 | CheckBoxes -Disable |
| 251 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\EnableSnapBar` | Atlas: 0, 1; Win11Debloat: 0 | Hide snap layout flyout at top of screen and on maximize button |
| 252 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ListviewAlphaSelect` | Atlas: 1; winutil: 0 | Animation: Disable |
| 253 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ListviewShadow` | Atlas: 1; winutil: 0 | Animation: Disable |
| 254 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\MultiTaskingAltTabFilter` | Atlas: 3; Win11Debloat: 0, 1, 2 | Do Not Show Edge Tabs in Alt-Tab |
| 255 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\SnapAssist` | Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0 | Disable showing app suggestions when snapping windows |
| 256 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Start_TrackDocs` | Atlas: 0; Sophia-Script-for-Windows: 0 | Hide Recent Items |
| 257 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarGlomLevel` | Sophia-Script-for-Windows: 0, 1, 2; Win11Debloat: 0, 1, 2 | Always combine taskbar buttons and hide labels for the main display |
| 258 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarSi` | ThisIsWin11: 0, 1; optimizer: 0, 1 | Enable Chat |
| 259 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel\{2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | Atlas: 0, 1; Win11Debloat: 1 | Disable Windows Spotlight |
| 260 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MultipleInvokePromptMinimum` | Atlas: 100; playbook: 100 | Always Show the Full Context Menu On Items |
| 261 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates\ShortcutNameTemplate` | Atlas: "%s.lnk", None; Sophia-Script-for-Windows: %s.lnk | Remove Shortcut Text |
| 262 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize\Startupdelayinmsec` | Atlas: 0; Win11Debloat: 0 | Disable Startup Delay |
| 263 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ShowFrequent` | Atlas: 0; Sophia-Script-for-Windows: 0, 1 | Hide Recent Items |
| 264 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Feeds\ShellFeedsTaskbarViewMode` | optimizer: 2; playbook: 2 | Configure Explorer -> Taskbar |
| 265 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Mobility\OptedIn` | Win11Debloat: 0; optimizer: 0 | Disable Start Menu Ads |
| 266 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance\Enabled` | playbook: 0; privacy.sexy: 0 | Disable Security and Maintenance push notifications |
| 267 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested\Enabled` | Win11Debloat: 0; optimizer: 0 | Disable Start Menu Ads |
| 268 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Attachments\SaveZoneInformation` | Sophia-Script-for-Windows: 1; optimizer: 1 | Disable Smart Screen |
| 269 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\LinkResolveIgnoreLinkInfo` | optimizer: 00000001; playbook: 1 | Configure Explorer |
| 270 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoInternetOpenWith` | optimizer: 00000001; playbook: 1 | Enable Performance Tweaks |
| 271 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoResolveTrack` | Atlas: 1; optimizer: 00000001 | Disable Searching for Invalid Shortcuts |
| 272 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search\AllowSearchToUseLocation` | optimizer: 0; privacy.sexy: 1 | Disable Cortana |
| 273 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search\DeviceHistoryEnabled` | optimizer: 0; privacy.sexy: 0 | Disable Cortana |
| 274 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search\HistoryViewEnabled` | optimizer: 0; privacy.sexy: 0 | Disable Cortana |
| 275 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SearchSettings\IsAADCloudSearchEnabled` | Atlas: 0, None; privacy.sexy: 0 | Configure Windows Search Privacy |
| 276 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SearchSettings\IsMSACloudSearchEnabled` | Atlas: 0, None; privacy.sexy: 0 | Configure Windows Search Privacy |
| 277 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SearchSettings\SafeSearchMode` | Atlas: 0, None; optimizer: 0 | Enhance Privacy |
| 278 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Credentials\Enabled` | Atlas: 0; privacy.sexy: 0 | Disable "Credentials" setting synchronization |
| 279 | 2 | `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\SettingSync\Groups\Language\Enabled` | optimizer: 0; privacy.sexy: 0 | Disable "Language" setting synchronization |
| 280 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\Start\AllAppsViewMode` | Sophia-Script-for-Windows: 0, 1, 2; Win11Debloat: 0, 1, 2 | Show All Apps in Category view (Default) |
| 281 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy\04` | Atlas: 1; Sophia-Script-for-Windows: 0, 1 | Configure Storage Sense |
| 282 | 2 | `HKCU\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy\2048` | Atlas: 30; Sophia-Script-for-Windows: 0, 30 | Configure Storage Sense |
| 283 | 2 | `HKCU\Software\Microsoft\Windows\DWM\EnableAeroPeek` | Atlas: 0, 1; winutil: 0 | Animation: Disable |
| 284 | 2 | `HKCU\Software\NVIDIA Corporation\NVControlPanel2\Client\OptInOrOutPreference` | Atlas: 0; playbook: 0 | Disable NVIDIA Control Panel Telemetry |
| 285 | 2 | `HKCU\Software\Policies\Microsoft\Office\16.0\Common\QMEnable` | Atlas: 0; privacy.sexy: 0 | Disable Office Telemetry |
| 286 | 2 | `HKCU\Software\Policies\Microsoft\Office\16.0\Outlook\Preferences\NewOutlookMigrationUserSetting` | privacy.sexy: 0; winutil: 0 | Disable Outlook automatic migration |
| 287 | 2 | `HKCU\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableTailoredExperiencesWithDiagnosticData` | Atlas: 1; playbook: 1 | Configure Privacy -> Cloud Content |
| 288 | 2 | `HKCU\Software\Policies\Microsoft\Windows\DisableSearchBoxSuggestions` | BloatyNosy: 0, 1; xd-AntiSpy: 0, 1 | Bing Search |
| 289 | 2 | `HKCU\Software\Policies\Microsoft\Windows\EdgeUI\DisableMFUTracking` | playbook: 1; privacy.sexy: 1 | Disable app usage tracking |
| 290 | 2 | `HKCU\Software\Policies\Microsoft\Windows\Explorer\DisableNotificationCenter` | optimizer: 1; winutil: 1 | Add Cast To Device |
| 291 | 2 | `HKCU\Software\Policies\Microsoft\Windows\WindowsAI\DisableClickToDo` | Atlas: None; Win11Debloat: 1 | Disable Click To Do |
| 292 | 2 | `HKCU\System\GameConfigStore\GameDVR_DXGIHonorFSEWindowsCompatible` | Atlas: 0, 1; Debloat-Windows-10: 0 | FSOGameBar: Disable |
| 293 | 2 | `HKCU\System\GameConfigStore\GameDVR_EFSEFeatureFlags` | Atlas: 0; Debloat-Windows-10: 0 | FSOGameBar: Disable |
| 294 | 2 | `HKCU\System\GameConfigStore\GameDVR_HonorUserFSEBehaviorMode` | Atlas: 0, 1; Debloat-Windows-10: 0 | FSOGameBar: Disable |
| 295 | 2 | `HKLM\SOFTWARE\Microsoft\EdgeUpdate\DoNotUpdateToEdgeWithChromium` | playbook: 1; privacy.sexy: 1 | Configure Deprovisioned Apps |
| 296 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Start\ConfigureStartPins` | Atlas: None; playbook: {"pinnedList":[{"packagedAppId":"Microsoft.WindowsStore_8wekyb3d8bbwe!App"},{"packagedAppId":"windows.immersivecontrolpanel_cw5n1h2txyewy!microsoft.windows.immersivecontrolpanel"},{"packagedAppId":"Microsoft.WindowsNotepad_8wekyb3d8bbwe!App"},{"packagedAppId":"Microsoft.Paint_8wekyb3d8bbwe!App"},{"desktopAppLink":"%APPDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\File Explorer.lnk"},{"packagedAppId":"Microsoft.WindowsCalculator_8wekyb3d8bbwe!App"}]} | Configure Explorer -> Start Menu |
| 297 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Stickers\EnableStickers` | ThisIsWin11: 0, 1; optimizer: 1 | Enable Stickers |
| 298 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\System\AllowExperimentation` | optimizer: 0; playbook: 0 | Configure Privacy -> Data Collection |
| 299 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\Update\ExcludeWUDriversInQualityUpdate` | optimizer: 0, 1; privacy.sexy: 1 | Disable Windows Update driver downloads |
| 300 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ExcludeWUDriversInQualityUpdate` | optimizer: 0, 1; privacy.sexy: 1 | Disable Windows Update driver downloads |
| 301 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ExcludeWUDriversInQualityUpdate\value` | optimizer: 0, 1; privacy.sexy: 1 | Disable Windows Update driver downloads |
| 302 | 2 | `HKLM\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowWiFiHotSpotReporting\value` | playbook: 0; privacy.sexy: 0 | Configure Windows Settings |
| 303 | 2 | `HKLM\SOFTWARE\Microsoft\VSCommon\14.0\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 304 | 2 | `HKLM\SOFTWARE\Microsoft\VSCommon\15.0\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 305 | 2 | `HKLM\SOFTWARE\Microsoft\VSCommon\16.0\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 306 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\DeviceCensus.exe\Debugger` | playbook: %windir%\System32\taskkill.exe; privacy.sexy: %SYSTEMROOT%\System32\taskkill.exe | Disable device and configuration data collection tool |
| 307 | 2 | `HKLM\Software\Microsoft\Windows NT\CurrentVersion\MTCUVC\EnableMtcUvc` | Atlas: 0, None; optimizer: 0, 1 | Disable Legacy Volume Slider |
| 308 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games\GPU Priority` | Debloat-Windows-10: 8; optimizer: 8 | Enable Performance Tweaks |
| 309 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games\Priority` | Debloat-Windows-10: 6; optimizer: 6 | Enable Performance Tweaks |
| 310 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games\Scheduling Category` | Debloat-Windows-10: High; optimizer: High | Enable Performance Tweaks |
| 311 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games\SFIO Priority` | Debloat-Windows-10: High; optimizer: High | Enable Performance Tweaks |
| 312 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance\MaintenanceDisabled` | optimizer: 0, 1; playbook: 1 | Disable Automatic Updates |
| 313 | 2 | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Virtualization\MinVmVersionForCpuBasedMitigations` | Atlas: None; privacy.sexy: 1.0 | Mitigate Spectre Variant 2 and Meltdown in Hyper-V |
| 314 | 2 | `HKLM\Software\Microsoft\Windows Search\Gather\Windows\SystemIndex\RespectPowerModes` | Atlas: 1; playbook: 1 | Configure Explorer -> Search |
| 315 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\activity\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 316 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\appointments\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 317 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\bluetoothSync\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 318 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\broadFileSystemAccess\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 319 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\chat\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 320 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\documentsLibrary\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 321 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone\Value` | playbook: Allow; privacy.sexy: Deny | Configure Windows Settings |
| 322 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\picturesLibrary\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 323 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\radios\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 324 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\userDataTasks\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 325 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\videosLibrary\Value` | playbook: Deny; privacy.sexy: Deny | Configure Windows Settings |
| 326 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam\Value` | playbook: Allow; privacy.sexy: Deny | Configure Windows Settings |
| 327 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config\DODownloadMode` | optimizer: 0; privacy.sexy: 0 | Disable Automatic Updates |
| 328 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer\DisableCoInstallers` | Win11Debloat: 1; winutil: 1 | Prevent automatic installation of device & manufacturer apps |
| 329 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata\PreventDeviceMetadataFromNetwork` | optimizer: 1; privacy.sexy: 1 | Disable Telemetry Services |
| 330 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FlyoutMenuSettings\ShowHibernateOption` | Atlas: 0, 1; winutil: 0 | Hibernation - Disable |
| 331 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{0ddd015d-b06c-45d5-8c4c-f59713854639}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 332 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{31C0DD25-9439-4F12-BF41-7FF4EDA38722}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 333 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{35286a68-3c57-41a1-bbb1-0eae73d76c95}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 334 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 335 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{a0c69a99-21c8-4671-8703-7934162fcf1d}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 336 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 337 | 2 | `HKLM\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 338 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{088e3905-0323-4b02-9826-5d99428e115f}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 339 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{1CF1260C-4DD0-4ebb-811F-33C572699FDE}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 340 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{24ad3ad4-a569-4530-98e1-ab02f9417aa8}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 341 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{3dfdf296-dbec-4fb4-81d1-6a3438bcf4de}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 342 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 343 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{d3162b92-9365-467a-956b-92703aca08af}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 344 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{f86fa3ab-70d2-4fc7-9c99-fcbf05467f3a}\HiddenByDefault` | Win11Debloat: 0; privacy.sexy: 1 | Add common folders back to 'This PC' page |
| 345 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation\Manufacturer` | Atlas: Atlas Team; playbook: Revision | Configure OEM Information |
| 346 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation\SupportURL` | Atlas: https://atlasos.net/discord; playbook: https://discord.gg/962y4pU | Configure OEM Information |
| 347 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE\DisableVoice` | playbook: 1; privacy.sexy: 1 | Disable Cortana voice support during Windows setup |
| 348 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Attachments\ScanWithAntiVirus` | optimizer: 1; privacy.sexy: 1 | Disable Smart Screen |
| 349 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection\MaxTelemetryAllowed` | Sophia-Script-for-Windows: 1, 3; optimizer: 0 | DiagnosticDataLevel -Default |
| 350 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoDriveTypeAutoRun` | playbook: 255; privacy.sexy: 255 | Configure Explorer |
| 351 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoOnlinePrintsWizard` | playbook: 1; privacy.sexy: 1 | Disable "Order Prints" picture task |
| 352 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoPublishingWizard` | playbook: 1; privacy.sexy: 1 | Disable "Publish to Web" option for files and folders |
| 353 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoRecentDocsHistory` | Atlas: 1, None; privacy.sexy: 1 | Disable history of recently opened documents |
| 354 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoWebServices` | playbook: 1; privacy.sexy: 1 | Disable provider list downloads for wizards |
| 355 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\SettingsPageVisibility` | Win11Debloat: hide:home; winutil: hide:aicomponents | Hide Settings 'Home' page |
| 356 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint\DisableCocreator` | Atlas: 1; Win11Debloat: 1 | Disable AI features in Paint |
| 357 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint\DisableGenerativeFill` | Atlas: 1; Win11Debloat: 1 | Disable AI features in Paint |
| 358 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint\DisableImageCreator` | Atlas: 1; Win11Debloat: 1 | Disable AI features in Paint |
| 359 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\DisableAutomaticRestartSignOn` | Atlas: 1; optimizer: 1 | Disable Automatic Restart Sign-On |
| 360 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\PromptOnSecureDesktop` | Atlas: 0; Sophia-Script-for-Windows: 1 | AdminApprovalMode -Default |
| 361 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\TextInput\AllowLinguisticDataCollection` | optimizer: 0; playbook: 0 | Configure Windows Settings |
| 362 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager\ShippedWithReserves` | playbook: 0; privacy.sexy: 0 | Configure general updates settings |
| 363 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\DevHomeUpdate\workCompleted` | Atlas: 1; playbook: 1 | Configure general updates settings |
| 364 | 2 | `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\OutlookUpdate\workCompleted` | Atlas: 1; playbook: 1 | Configure general updates settings |
| 365 | 2 | `HKLM\Software\Microsoft\Windows\Windows Error Reporting\Consent\DefaultConsent` | playbook: 0; privacy.sexy: 1 | Configure Privacy -> Windows Error Reporting |
| 366 | 2 | `HKLM\Software\Microsoft\Windows\Windows Error Reporting\Consent\DefaultOverrideBehavior` | playbook: 1; privacy.sexy: 1 | Configure Privacy -> Windows Error Reporting |
| 367 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\ValueBanner.IdealStateFeatureControlProvider\ActivationType` | Atlas: 0; playbook: 4294967295 | Configure Windows Settings |
| 368 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\PolicyState\ExcludeWUDrivers` | Win11Debloat: 1; privacy.sexy: 1 | Disable Windows Update driver downloads |
| 369 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings\PausedFeatureStatus` | Atlas: 0, 1; privacy.sexy: 1 | Maximize feature update duration (disables resuming updates from setti |
| 370 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings\PausedQualityStatus` | Atlas: 0, 1; privacy.sexy: 1 | Maximize quality update duration (disables resuming updates from setti |
| 371 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\ExcludeWUDriversInQualityUpdate` | optimizer: 0, 1; privacy.sexy: 1 | Disable Windows Update driver downloads |
| 372 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\HideMCTLink` | Atlas: 1, None; playbook: 1 | Configure general updates settings |
| 373 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\IsContinuousInnovationOptedIn` | Sophia-Script-for-Windows: 0, 1; Win11Debloat: 0 | Prevent getting updates as soon as they're available |
| 374 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\PauseFeatureUpdatesEndTime` | Atlas: 3000-12-31T14:03:37Z, None; privacy.sexy: 2963-01-17T00:00:00Z | Maximize update pause duration |
| 375 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\PauseFeatureUpdatesStartTime` | Atlas: 2001-10-25T10:03:37Z, None; privacy.sexy: (Get-Date).ToString('yyyy-MM-ddTHH:mm:ssZ') | Maximize update pause duration |
| 376 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\PauseQualityUpdatesEndTime` | Atlas: 3000-12-31T14:03:37Z, None; privacy.sexy: 2963-01-17T00:00:00Z | Maximize update pause duration |
| 377 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\PauseQualityUpdatesStartTime` | Atlas: 2001-10-25T10:03:37Z, None; privacy.sexy: (Get-Date).ToString('yyyy-MM-ddTHH:mm:ssZ') | Maximize update pause duration |
| 378 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\PauseUpdatesExpiryTime` | Atlas: 3000-12-31T14:03:37Z, None; privacy.sexy: 2963-01-17T00:00:00Z | Maximize update pause duration |
| 379 | 2 | `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\PauseUpdatesStartTime` | Atlas: 2001-10-25T10:03:37Z, None; privacy.sexy: (Get-Date).ToString('yyyy-MM-ddTHH:mm:ssZ') | Maximize update pause duration |
| 380 | 2 | `HKLM\SOFTWARE\Policies\BraveSoftware\Brave\BraveAIChatEnabled` | Win11Debloat: 0; winutil: 0 | Brave Browser - Debloat |
| 381 | 2 | `HKLM\SOFTWARE\Policies\BraveSoftware\Brave\BraveNewsDisabled` | Win11Debloat: 1; winutil: 1 | Brave Browser - Debloat |
| 382 | 2 | `HKLM\SOFTWARE\Policies\BraveSoftware\Brave\BraveRewardsDisabled` | Win11Debloat: 1; winutil: 1 | Brave Browser - Debloat |
| 383 | 2 | `HKLM\SOFTWARE\Policies\BraveSoftware\Brave\BraveTalkDisabled` | Win11Debloat: 1; winutil: 1 | Brave Browser - Debloat |
| 384 | 2 | `HKLM\SOFTWARE\Policies\BraveSoftware\Brave\BraveVPNDisabled` | Win11Debloat: 1; winutil: 1 | Brave Browser - Debloat |
| 385 | 2 | `HKLM\SOFTWARE\Policies\BraveSoftware\Brave\BraveWalletDisabled` | Win11Debloat: 1; winutil: 1 | Brave Browser - Debloat |
| 386 | 2 | `HKLM\SOFTWARE\Policies\Google\Chrome\ChromeCleanupEnabled` | optimizer: 0; privacy.sexy: 0 | Disable Chrome Telemetry |
| 387 | 2 | `HKLM\SOFTWARE\Policies\Google\Chrome\ChromeCleanupReportingEnabled` | optimizer: 0; privacy.sexy: 0 | Disable Chrome Telemetry |
| 388 | 2 | `HKLM\SOFTWARE\Policies\Google\Chrome\MetricsReportingEnabled` | optimizer: 0; privacy.sexy: 0 | Disable Chrome Telemetry |
| 389 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\AppV\CEIP\CEIPEnable` | Atlas: 0; playbook: 0 | Configure Privacy -> Customer Experience Improvement Program (CEIP) |
| 390 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\ComposeInlineEnabled` | Win11Debloat: 0; optimizer: 0 | Disable AI features in Microsoft Edge |
| 391 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\ConfigureDoNotTrack` | privacy.sexy: 1; winutil: 1 | Enable Do Not Track requests |
| 392 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\CopilotCDPPageContext` | Win11Debloat: 0; privacy.sexy: 0 | Disable AI features in Microsoft Edge |
| 393 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\CopilotPageContext` | Win11Debloat: 0; privacy.sexy: 0 | Disable AI features in Microsoft Edge |
| 394 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\DefaultBrowserSettingEnabled` | Win11Debloat: 0; xd-AntiSpy: 0, 1 | Defaut Browser Setting |
| 395 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\MetricsReportingEnabled` | optimizer: 0; privacy.sexy: 0 | Disable Edge Telemetry |
| 396 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\MicrosoftEdgeInsiderPromotionEnabled` | privacy.sexy: 0; winutil: 0 | Disable Edge Insider ads |
| 397 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\NewTabPageBingChatEnabled` | Win11Debloat: 0; privacy.sexy: 0 | Disable AI features in Microsoft Edge |
| 398 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\NewTabPageQuickLinksEnabled` | privacy.sexy: 0; xd-AntiSpy: 0, 1 | Disable Edge quick links on the new tab page |
| 399 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\ShowAcrobatSubscriptionButton` | Win11Debloat: 0; privacy.sexy: 0 | Disable Edge Adobe Acrobat subscription ads |
| 400 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\StartupBoostEnabled` | privacy.sexy: 0; xd-AntiSpy: 0, 1 | Disable Edge automatic startup |
| 401 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Edge\WalletDonationEnabled` | Win11Debloat: 0; winutil: 0 | Disable ads, suggestions and newsfeed in Edge |
| 402 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate\InstallDefault` | playbook: 0; privacy.sexy: 0 | Disable automatic installation of Edge across all channels |
| 403 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate\Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}` | playbook: 0; privacy.sexy: 0 | Disable automatic installation of Edge across all channels |
| 404 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate\Install{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}` | playbook: 1; privacy.sexy: 0 | Disable automatic installation of WebView and WebView2 |
| 405 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\InputPersonalization\AllowInputPersonalization` | optimizer: 0; privacy.sexy: 0 | Disable text and handwriting data collection |
| 406 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Internet Explorer\SQM\DisableCustomerImprovementProgram` | playbook: 1; privacy.sexy: 0 | Configure Privacy -> Customer Experience Improvement Program (CEIP) |
| 407 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\MicrosoftEdge\BooksLibrary\EnableExtendedBooksTelemetry` | optimizer: 0; privacy.sexy: 0 | Disable Edge (Legacy) Books telemetry |
| 408 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\MicrosoftEdge\PhishingFilter\EnabledV9` | playbook: 0; privacy.sexy: 0 | Configure Security |
| 409 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\PCHealth\ErrorReporting\DoReport` | optimizer: 0; playbook: 0 | Disable Error Reporting |
| 410 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Speech\AllowSpeechModelUpdate` | Atlas: 0; optimizer: 0 | Disable Automatic Updates |
| 411 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\VisualStudio\Feedback\DisableEmailInput` | optimizer: 1; privacy.sexy: 1 | Disable Visual Studio Telemetry |
| 412 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\VisualStudio\Feedback\DisableFeedbackDialog` | optimizer: 1; privacy.sexy: 1 | Disable Visual Studio Telemetry |
| 413 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\VisualStudio\Feedback\DisableScreenshotCapture` | optimizer: 1; privacy.sexy: 1 | Disable Visual Studio Telemetry |
| 414 | 2 | `HKLM\Software\Policies\Microsoft\VisualStudio\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 415 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Account protection\UILockdown` | Atlas: 1; privacy.sexy: 1 | Disable "Account protection" section in "Windows Security" |
| 416 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\App and Browser protection\UILockdown` | Atlas: 1, None; privacy.sexy: 1 | Disable "App and browser control" section in "Windows Security" |
| 417 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Device performance and health\UILockdown` | Atlas: 1; privacy.sexy: 1 | Disable "Device performance and health" section in "Windows Security" |
| 418 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Family options\UILockdown` | Atlas: 1; privacy.sexy: 1 | Disable "Family options" section in "Windows Security" |
| 419 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Systray\HideSystray` | playbook: 1; privacy.sexy: 1 | Configure Security |
| 420 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\DisableAntiSpyware` | Debloat-Windows-10: 1; privacy.sexy: 1 | Disable outdated Defender Antivirus |
| 421 | 2 | `HKLM\Software\Policies\Microsoft\Windows Defender\MpEngine\MpEnablePus` | optimizer: 0; privacy.sexy: 0 | Disable Defender Telemetry |
| 422 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Reporting\DisableGenericRePorts` | playbook: 1; privacy.sexy: 1 | Configure Security |
| 423 | 2 | `HKLM\Software\Policies\Microsoft\Windows Defender\Signature Updates\DisableScheduledSignatureUpdateOnBattery` | playbook: 1; privacy.sexy: 1 | Configure Security |
| 424 | 2 | `HKLM\Software\Policies\Microsoft\Windows Defender\SmartScreen\ConfigureAppInstallControlEnabled` | playbook: 1; privacy.sexy: 0 | Configure Security |
| 425 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore\DisableSR` | Atlas: 1, None; optimizer: 1 | Disable System Restore |
| 426 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat\SbEnable` | optimizer: 0; playbook: 1 | Configure Privacy -> Application Compatibility |
| 427 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsActivateWithVoice` | optimizer: 2; privacy.sexy: 2 | Disable app access to voice activation |
| 428 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsSyncWithDevices` | optimizer: 2; privacy.sexy: 2 | Disable app access to unpaired wireless devices |
| 429 | 2 | `HKLM\Software\Policies\Microsoft\Windows\CloudContent\DisableWindowsSpotlightFeatures` | Atlas: 1, None; privacy.sexy: 1 | Disable Windows Spotlight |
| 430 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowCommercialDataPipeline` | playbook: 0; privacy.sexy: 0 | Configure Privacy -> Data Collection |
| 431 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowDeviceNameInTelemetry` | playbook: 0; privacy.sexy: 0 | Configure Privacy -> Data Collection |
| 432 | 2 | `HKLM\Software\Policies\Microsoft\Windows\DataCollection\LimitDiagnosticLogCollection` | Atlas: 1; playbook: 1 | Configure Privacy -> Data Collection |
| 433 | 2 | `HKLM\Software\Policies\Microsoft\Windows\DataCollection\LimitDumpCollection` | Atlas: 1; playbook: 1 | Configure Privacy -> Data Collection |
| 434 | 2 | `HKLM\Software\Policies\Microsoft\Windows\DataCollection\MaxTelemetryAllowed` | BloatyNosy: 1, 3; xd-AntiSpy: 1, 3 | Telemetry |
| 435 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection\MicrosoftEdgeDataOptIn` | playbook: 0; privacy.sexy: 0 | Configure Privacy -> Data Collection |
| 436 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer\HideRecommendedPersonalizedSites` | Atlas: 1; Win11Debloat: 1 | Configure Start Menu |
| 437 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer\HideRecommendedSection` | Atlas: 1; winutil: 0 | Configure Start Menu |
| 438 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableLocationScripting` | optimizer: 1; privacy.sexy: 1 | Disable location scripting |
| 439 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableWindowsLocationProvider` | optimizer: 1; privacy.sexy: 1 | Disable Windows Location Provider |
| 440 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive\DisableFileSyncNGSC` | optimizer: 0, 1; privacy.sexy: 1 | Disable One Drive |
| 441 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization\NoLockScreenCamera` | Atlas: 1; privacy.sexy: 1 | Disable Lockscreen Camera |
| 442 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds\EnableExperimentation` | Atlas: 0; privacy.sexy: 0 | Disable Microsoft feature trials |
| 443 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableDesktopThemeSettingSync` | playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 444 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableDesktopThemeSettingSyncUserOverride` | playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 445 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisablePersonalizationSettingSync` | playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 446 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisablePersonalizationSettingSyncUserOverride` | playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 447 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableStartLayoutSettingSync` | playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 448 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableStartLayoutSettingSyncUserOverride` | playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 449 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableWebBrowserSettingSync` | playbook: 2; privacy.sexy: 2 | Configure Windows Settings |
| 450 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableWebBrowserSettingSyncUserOverride` | playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 451 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableWindowsSettingSyncUserOverride` | playbook: 1; privacy.sexy: 1 | Configure Windows Settings |
| 452 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\EnableSmartScreen` | optimizer: 0; privacy.sexy: 0 | Disable Smart Screen |
| 453 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\System\ShellSmartScreenLevel` | optimizer: Warn; privacy.sexy: Warn | Disable Smart Screen |
| 454 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds\EnableFeeds` | optimizer: 0; playbook: 0 | Configure Explorer -> Taskbar |
| 455 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\AllowCortanaAboveLock` | playbook: 0; privacy.sexy: 0 | Configure Explorer -> Search |
| 456 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\ConnectedSearchPrivacy` | playbook: 3; privacy.sexy: 3 | Configure Explorer -> Search |
| 457 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search\EnableDynamicContentInWSB` | Atlas: 0, None; privacy.sexy: 0 | Configure Windows Search Privacy |
| 458 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\AllowRecallEnablement` | Atlas: 0, None; Win11Debloat: 0 | Disable Recall Snapshots |
| 459 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\DisableClickToDo` | Atlas: 1, None; Win11Debloat: 1 | ClickToDo: Disable |
| 460 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\NoAutoUpdate` | optimizer: 0; privacy.sexy: 1 | Disable Automatic Updates |
| 461 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\TargetReleaseVersion` | Atlas: 1; optimizer: 1 | Disable Feature Updates |
| 462 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\UpdateNotificationLevel` | Atlas: 2, None; playbook: 2 | Configure Explorer -> Notifications |
| 463 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WTDS\Components\CaptureThreatWindow` | Atlas: 0; privacy.sexy: 0 | Disable Enhanced Phishing Protection |
| 464 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WTDS\Components\ServiceEnabled` | Atlas: 0; privacy.sexy: 0 | Disable Enhanced Phishing Protection |
| 465 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\WindowsInkWorkspace\AllowSuggestedAppsInWindowsInkWorkspace` | optimizer: 0, 1; playbook: 0 | Configure Explorer |
| 466 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\WindowsInkWorkspace\AllowWindowsInkWorkspace` | optimizer: 0, 1; playbook: 1 | Configure Explorer |
| 467 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload` | optimizer: 2; playbook: 4 | Configure Updates -> Microsoft Store |
| 468 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\DisableOSUpgrade` | optimizer: 0, 1; playbook: 1 | Configure Updates -> Microsoft Store |
| 469 | 2 | `HKLM\SOFTWARE\Policies\Microsoft\WMDRM\DisableOnline` | Atlas: 1; privacy.sexy: 1 | Configure Windows Media Player |
| 470 | 2 | `HKLM\SOFTWARE\Policies\Mozilla\Firefox\DisableDefaultBrowserAgent` | optimizer: 1; privacy.sexy: 1 | Disable Firefox Telemetry |
| 471 | 2 | `HKLM\SOFTWARE\Policies\Mozilla\Firefox\DisableTelemetry` | optimizer: 1; privacy.sexy: 1 | Disable Firefox Telemetry |
| 472 | 2 | `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\14.0\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 473 | 2 | `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\15.0\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 474 | 2 | `HKLM\SOFTWARE\Wow6432Node\Microsoft\VSCommon\16.0\SQM\OptIn` | optimizer: 0; privacy.sexy: 0 | Disable Visual Studio Telemetry |
| 475 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{0ddd015d-b06c-45d5-8c4c-f59713854639}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 476 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{31C0DD25-9439-4F12-BF41-7FF4EDA38722}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 477 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{35286a68-3c57-41a1-bbb1-0eae73d76c95}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 478 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 479 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{a0c69a99-21c8-4671-8703-7934162fcf1d}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 480 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 481 | 2 | `HKLM\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag\ThisPCPolicy` | Atlas: Hide; privacy.sexy: Hide | Hide Folders from This PC |
| 482 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl\CrashDumpEnabled` | Atlas: 3; optimizer: 3, 7 | Configure Crash Control |
| 483 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\EnableVirtualizationBasedSecurity` | optimizer: 0; privacy.sexy: 0 | Disable Virtualization Based Security |
| 484 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchMode` | Sophia-Script-for-Windows: 1, 2; optimizer: 1, 2 | Disable Gaming Mode |
| 485 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\LSA\restrictanonymous` | Atlas: 1; privacy.sexy: 1 | Disable anonymous enumeration of shares |
| 486 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Lsa\restrictanonymoussam` | Atlas: 1; privacy.sexy: 1 | Block Anonymous Enumeration of SAM Accounts |
| 487 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Power\PlatformAoAcOverride` | optimizer: 0; winutil: 0 | Disable Modern Standby |
| 488 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Remote Assistance\fAllowFullControl` | Atlas: 0; privacy.sexy: 0 | Disable Remote Assistance |
| 489 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Configuration Manager\EnablePeriodicBackup` | Sophia-Script-for-Windows: 1; optimizer: 1 | Enable Periodic Registry Backup |
| 490 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel\DisableExceptionChainValidation` | Atlas: 1, None; privacy.sexy: 0 | Enable Structured Exception Handling Overwrite Protection (SEHOP) |
| 491 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\FeatureSettingsOverride` | Atlas: 3, None; privacy.sexy: 0, 64 | Mitigate Spectre Variant 2 and Meltdown in host operating system |
| 492 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\FeatureSettingsOverrideMask` | Atlas: 3, None; privacy.sexy: 3 | Mitigate Spectre Variant 2 and Meltdown in host operating system |
| 493 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters\EnablePrefetcher` | Debloat-Windows-10: 0; optimizer: 0, 1 | Disable Superfetch |
| 494 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\SvcHostSplitThresholdInKB` | Debloat-Windows-10: 67108864; winutil: $Memory | lower-ram-usage |
| 495 | 2 | `HKLM\SYSTEM\CurrentControlSet\Control\WaitToKillServiceTimeout` | Debloat-Windows-10: 2000; optimizer: 2000, 5000 | Disable Performance Tweaks |
| 496 | 2 | `HKLM\SYSTEM\CurrentControlSet\Services\DiagTrack\Start` | Win11Debloat: 4; optimizer: 2, 4 | Disable Performance Tweaks |
| 497 | 2 | `HKLM\SYSTEM\CurrentControlSet\Services\LanManServer\Parameters\restrictnullsessaccess` | Atlas: 1; privacy.sexy: 1 | Disable anonymous access to named pipes and shares |
| 498 | 2 | `HKLM\SYSTEM\CurrentControlSet\Services\lfsvc\Service\Configuration\Status` | optimizer: 0; privacy.sexy: 0 | Disable app access to location |
| 499 | 2 | `HKLM\SYSTEM\CurrentControlSet\Services\WerSvc\Start` | Win11Debloat: 4; optimizer: 2, 4 | Disable Error Reporting |
| 500 | 2 | `HKLM\SYSTEM\Maps\AutoUpdateEnabled` | playbook: 0; winutil: 0 | Configure Windows Settings |
| 501 | 2 | `HKLM\SYSTEM\Setup\LabConfig\BypassCPUCheck` | optimizer: 1; playbook: 1 | Bypass requirements |
| 502 | 2 | `HKLM\SYSTEM\Setup\LabConfig\BypassStorageCheck` | optimizer: 1; playbook: 1 | Bypass requirements |
| 503 | 2 | `HKLM\SYSTEM\Setup\MoSetup\AllowUpgradesWithUnsupportedTPMOrCPU` | optimizer: 0, 1; playbook: 1 | Bypass requirements |
| 504 | 2 | `HKU\.DEFAULT\Control Panel\Accessibility\Keyboard Response\Flags` | optimizer: 122, 126; playbook: 0 | Configure Control Panel |
| 505 | 2 | `HKU\.DEFAULT\Control Panel\Accessibility\StickyKeys\Flags` | optimizer: 506, 510; playbook: 0 | Configure Control Panel |
| 506 | 2 | `HKU\.DEFAULT\Control Panel\Accessibility\ToggleKeys\Flags` | optimizer: 58, 62; playbook: 0 | Configure Control Panel |
| 507 | 2 | `HKU\.Default\Control Panel\Keyboard\InitialKeyboardIndicators` | Sophia-Script-for-Windows: 2147483648, 2147483650; winutil: 2 | Num Lock on Startup |
| 508 | 2 | `HKU\.DEFAULT\Software\Microsoft\Windows\CurrentVersion\Privacy\TailoredExperiencesWithDiagnosticDataEnabled` | optimizer: 0; playbook: 0 | Configure Windows Settings |

## Servicios (21 compartidos)

| Proyectos | Servicio | Inicio por proyecto |
|---|---|---|
| 7 | `diagtrack` | Atlas: 4,Stop; Sophia-Script-for-Windows: Automatic,Disabled; ThisIsWin11: Disabled,Enabled; optimizer: Disabled,Enabled; playbook: change; privacy.sexy: Disabled,None; winutil: Disabled |
| 5 | `wersvc` | Sophia-Script-for-Windows: Disabled,Manual; optimizer: Disabled,Enabled; playbook: change; privacy.sexy: Disabled; winutil: Disabled |
| 4 | `dmwappushservice` | ThisIsWin11: Disabled,Enabled; Windows10Debloater: Automatic; optimizer: Disabled,Enabled; privacy.sexy: Disabled |
| 4 | `pcasvc` | Atlas: 4,Stop; optimizer: Disabled,Enabled; playbook: change; privacy.sexy: Disabled |
| 3 | `diagnosticshub.standardcollector.service` | optimizer: Disabled,Enabled; playbook: change; privacy.sexy: Disabled |
| 3 | `wisvc` | optimizer: Disabled,Enabled; playbook: change; privacy.sexy: Disabled |
| 2 | `diagsvc` | optimizer: Disabled; privacy.sexy: Disabled |
| 2 | `dosvc` | optimizer: Disabled,Enabled; privacy.sexy: Disabled |
| 2 | `dps` | playbook: change; privacy.sexy: None |
| 2 | `edgeupdate` | playbook: change; privacy.sexy: Disabled |
| 2 | `mapsbroker` | privacy.sexy: Disabled; winutil: Manual |
| 2 | `nvtelemetrycontainer` | optimizer: disabled,enabled; privacy.sexy: Disabled |
| 2 | `onesyncsvc` | privacy.sexy: Disabled; winutil: Disabled |
| 2 | `vss` | optimizer: Disabled,Enabled; privacy.sexy: Disabled |
| 2 | `wercplsupport` | optimizer: Disabled,Enabled; privacy.sexy: Disabled |
| 2 | `wmpnetworksvc` | optimizer: Disabled,Enabled; privacy.sexy: Disabled |
| 2 | `wsearch` | optimizer: Disabled,Enabled; winutil: Disabled |
| 2 | `wuauserv` | privacy.sexy: Disabled,None; tiny11builder: disabled |
| 2 | `xblauthmanager` | optimizer: Disabled; privacy.sexy: Disabled |
| 2 | `xblgamesave` | optimizer: Disabled; privacy.sexy: Disabled |
| 2 | `xboxnetapisvc` | optimizer: Disabled; privacy.sexy: Disabled |

## Tareas programadas (2+ proyectos)

| Proyectos | Tarea | Quiénes |
|---|---|---|
| 2 | `microsoft\windows\application experience\pcapatchdbtask` | Atlas, privacy.sexy |
| 2 | `microsoft\windows\autochk\proxy` | Atlas, privacy.sexy |
| 2 | `microsoft\windows\customer experience improvement program\consolidator` | Atlas, privacy.sexy |
| 2 | `microsoft\windows\customer experience improvement program\usbceip` | Atlas, privacy.sexy |
| 2 | `microsoft\windows\diskdiagnostic\microsoft-windows-diskdiagnosticdatacollector` | Atlas, privacy.sexy |

## Apps AppX que se quitan (2+ proyectos)

| Proyectos | Paquete | Quiénes |
|---|---|---|
| 6 | `microsoft.xboxgamingoverlay` | Debloat-Windows-10, Sophia-Script-for-Windows, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.bingnews` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.bingweather` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.gethelp` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.getstarted` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.microsoft3dviewer` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.microsoftofficehub` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.microsoftsolitairecollection` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.microsoftstickynotes` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.mixedreality.portal` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.mspaint` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.office.onenote` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.people` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.skypeapp` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.windowsalarms` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.windowscamera` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.windowsfeedbackhub` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.windowsmaps` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.windowssoundrecorder` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.xbox.tcui` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.xboxapp` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.xboxgameoverlay` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.xboxidentityprovider` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.xboxspeechtotextoverlay` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.zunemusic` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 5 | `microsoft.zunevideo` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, tiny11builder, xd-AntiSpy |
| 4 | `microsoft.549981c3f5f10` | Debloat-Windows-10, privacy.sexy, tiny11builder, xd-AntiSpy |
| 4 | `microsoft.bioenrollment` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.messaging` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.microsoftedge` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.networkspeedtest` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.office.sway` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.oneconnect` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.print3d` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.screensketch` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.wallet` | Debloat-Windows-10, privacy.sexy, tiny11builder, xd-AntiSpy |
| 4 | `microsoft.windows.photos` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.windowscalculator` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.windowsstore` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.xboxgamecallableui` | Debloat-Windows-10, Windows10Debloater, privacy.sexy, xd-AntiSpy |
| 4 | `microsoft.yourphone` | Debloat-Windows-10, privacy.sexy, tiny11builder, xd-AntiSpy |
| 3 | `king.com.candycrushsaga` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `king.com.candycrushsodasaga` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.3dbuilder` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.appconnector` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.bingfinance` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.bingsports` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.commsphone` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.minecraftuwp` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.windows.cortana` | Debloat-Windows-10, Windows10Debloater, xd-AntiSpy |
| 3 | `microsoft.windowsfeedback` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `microsoft.windowsphone` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 3 | `spotifyab.spotifymusic` | Debloat-Windows-10, privacy.sexy, xd-AntiSpy |
| 2 | `clipchamp.clipchamp` | tiny11builder, xd-AntiSpy |
| 2 | `facebook.facebook` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `king.com.bubblewitch3saga` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.aad.brokerplugin` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.accountscontrol` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.bingfoodanddrink` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.binghealthandfitness` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.bingtranslator` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.bingtravel` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.connectivitystore` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.creddialoghost` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.desktopappinstaller` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.ecapp` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.freshpaint` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.gamingapp` | privacy.sexy, tiny11builder |
| 2 | `microsoft.gamingservices` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.heifimageextension` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.lockapp` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.microsoftedgedevtoolsclient` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.microsoftpowerbiforwindows` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.outlookforwindows` | privacy.sexy, tiny11builder |
| 2 | `microsoft.ppiprojection` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.remotedesktop` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.storepurchaseapp` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.todos` | privacy.sexy, tiny11builder |
| 2 | `microsoft.vp9videoextensions` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.webmediaextensions` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.webpimageextension` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.win32webviewhost` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.apprep.chxapp` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.assignedaccesslockapp` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.capturepicker` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.cloudexperiencehost` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.contentdeliverymanager` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.oobenetworkcaptiveportal` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.oobenetworkconnectionflow` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.parentalcontrols` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.peopleexperiencehost` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.pinningconfirmationdialog` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.sechealthui` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.secondarytileexperience` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.secureassessmentbrowser` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windows.xgpuejectdialog` | Windows10Debloater, privacy.sexy |
| 2 | `microsoft.windowsreadinglist` | Debloat-Windows-10, xd-AntiSpy |
| 2 | `microsoft.windowsterminal` | Sophia-Script-for-Windows, tiny11builder |
| 2 | `microsoftwindows.client.webexperience` | Sophia-Script-for-Windows, privacy.sexy |
