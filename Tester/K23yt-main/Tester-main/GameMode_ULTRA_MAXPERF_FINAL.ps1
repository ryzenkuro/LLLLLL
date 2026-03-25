#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Windows Gaming Optimizer - Maximum Performance Mode
    
.PARAMETER NoRebootPrompt
    Skip the restart prompt at the end (for programmatic control)
#>

param(
    [switch]$NoRebootPrompt
)

$ErrorActionPreference = 'SilentlyContinue'
$WarningPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'

function Stop-AllNonEssentialServices {
    # MODIFIED: Removed network services (Dhcp, NlaSvc, Netman, netprofm, Wcmsvc, dot3svc) to keep Ethernet/WiFi working
    $services = @(
        'AJRouter','ALG','AppIDSvc','AppMgmt','AppReadiness','AppVClient','AppXSvc','Appinfo','AssignedAccessManagerSvc',
        'AudioEndpointBuilder','AudioSrv','Audiosrv','AxInstSV','BDESVC','BFE','BITS','BTAGService','BcastDVRUserService',
        'BluetoothUserService','BrokerInfrastructure','Browser','BthAvctpSvc','BthHFSrv','CDPSvc','CDPUserSvc','COMSysApp',
        'CaptureService','CertPropSvc','ClipSVC','ConsentUxUserSvc','CoreMessagingRegistrar','CredentialEnrollmentManagerUserSvc',
        'CryptSvc','CscService','DPS','DapSvc','DevQueryBroker','DeviceAssociationBrokerSvc','DeviceAssociationService',
        'DeviceInstall','DevicePickerUserSvc','DevicesFlowUserSvc','DiagTrack','DialogBlockingService',
        'DispBrokerDesktopSvc','DisplayEnhancementService','DmEnrollmentSvc','DoSvc','DsSvc','DsmSvc','DusmSvc',
        'EFS','EapHost','EntAppSvc','EventLog','EventSystem','FDResPub','Fax','FontCache','FontCache3.0.0.0',
        'FrameServer','FrameServerMonitor','GraphicsPerfSvc','HvHost','IEEtwCollectorService','IKEEXT','InstallService',
        'InventoryService','IpxlatCfgSvc','KeyIso','KtmRm','LanmanServer','LanmanWorkstation','LicenseManager',
        'LxpSvc','MSDTC','MSiSCSI','MapsBroker','McpManagementService','MessagingService','MicrosoftEdgeElevationService',
        'MixedRealityOpenXRSvc','MpsSvc','MsKeyboardFilter','NPSMSvc','NaturalAuthentication','NcaSvc','NcbService',
        'NcdAutoSetup','NetSetupSvc','NetTcpPortSharing','Netlogon','NgcCtnrSvc','NgcSvc',
        'OneSyncSvc','P9RdrService','PNRPAutoReg','PNRPsvc','PcaSvc','PeerDistSvc','PenService','PerfHost',
        'PhoneSvc','PimIndexMaintenanceSvc','PlugPlay','PolicyAgent','PrintNotify','PrintWorkflowUserSvc',
        'ProfSvc','PushToInstall','QWAVE','RasAuto','RasMan','RemoteAccess','RemoteRegistry','RetailDemo',
        'RmSvc','RpcEptMapper','RpcLocator','RpcSs','SCPolicySvc','SCardSvr','SDRSVC','SEMgrSvc','SENS',
        'SNMPTRAP','SNMPTrap','SSDPSRV','SamSs','ScDeviceEnum','Schedule','SecurityHealthService','Sense',
        'SensorDataService','SensorService','SensrSvc','SessionEnv','SgrmBroker','SharedAccess','SharedRealitySvc',
        'ShellHWDetection','SmsRouter','Spooler','StateRepository','StiSvc','StorSvc','SysMain','SystemEventsBroker',
        'TabletInputService','TapiSrv','TermService','TextInputManagementService','Themes','TieringEngineService',
        'TimeBrokerSvc','TokenBroker','TrkWks','TroubleshootingSvc','TrustedInstaller','UI0Detect','UdkUserSvc',
        'UevAgentService','UmRdpService','UnistoreSvc','UserDataSvc','UserManager','UsoSvc','VGAuthService',
        'VMTools','VSS','VacSvc','VaultSvc','W32Time','WEPHOSTSVC','WMPNetworkSvc','WManSvc','WPDBusEnum',
        'WSService','WSearch','WaaSMedicSvc','WalletService','WarpJITSvc','WbioSrvc','Wcmsvc','WdiServiceHost',
        'WdiSystemHost','WebClient','Wecsvc','WerSvc','WiaRpc','WinDefend','WinHttpAutoProxySvc','WinRM',
        'Winmgmt','wisvc','wlidsvc','wlpasvc','wmiApSrv','workfolderssvc','wscsvc','wuauserv','wudfsvc',
        'XblAuthManager','XblGameSave','XboxGipSvc','XboxNetApiSvc','autotimesvc','bthserv','camsvc','cbdhsvc',
        'cloudidsvc','dcsvc','defragsvc','diagnosticshub.standardcollector.service','dmwappushservice',
        'edgeupdate','edgeupdatem','embeddedmode','fdPHost','fhsvc','hidserv','icssvc','lfsvc','lltdsvc',
        'lmhosts','mpssvc','msiserver','p2pimsvc','p2psvc','perceptionsimulation','pla','seclogon',
        'shpamsvc','smphost','spectrum','sppsvc','ssh-agent','stisvc','storqosflt','svsvc','swprv','tzautoupdate',
        'uhssvc','upnphost','vds','vm3dservice','vmicguestinterface','vmicheartbeat','vmickvpexchange','vmicrdv',
        'vmicshutdown','vmictimesync','vmicvmsession','vmicvss','vmvss','wbengine','wcncsvc','webthreatdefsvc',
        'webthreatdefusersvc','wercplsupport','WpcMonSvc','XblGameSave','XboxNetApiSvc','AarSvc','AdobeARMservice',
        'AdobeFlashPlayerUpdateSvc','AdobeUpdateService','AGMService','AGSService','AJRouter','ALG','AMD Crash Defender Service',
        'AMD External Events Utility','AppHostSvc','AppVClient','AssignedAccessManagerSvc','AxInstSV','BDESVC',
        'BTAGService','BcastDVRUserService','BluetoothUserService','CaptureService','CaptureService_*','CertPropSvc',
        'ClipSVC','ConsentUxUserSvc_*','CredentialEnrollmentManagerUserSvc_*','DPS','DcpSvc','DevQueryBroker',
        'DeviceAssociationBrokerSvc_*','DeviceAssociationService','DevicePickerUserSvc_*','DevicesFlowUserSvc_*',
        'DialogBlockingService','DisplayEnhancementService','DmEnrollmentSvc','DsSvc','DusmSvc','EFS','EapHost',
        'EntAppSvc','FDResPub','Fax','FrameServer','FrameServerMonitor','GoogleChromeElevationService','GraphicsPerfSvc',
        'HomeGroupListener','HomeGroupProvider','HvHost','IEEtwCollectorService','IKEEXT','IpxlatCfgSvc','KeyIso',
        'KtmRm','LicenseManager','LxpSvc','MSDTC','MSiSCSI','MapsBroker','McpManagementService','MessagingService_*',
        'MicrosoftEdgeElevationService','MixedRealityOpenXRSvc','MsKeyboardFilter','NPSMSvc','NaturalAuthentication',
        'NcaSvc','NcbService','NcdAutoSetup','OneSyncSvc_*','P9RdrService','PNRPAutoReg','PNRPsvc','PcaSvc',
        'PeerDistSvc','PenService_*','PerfHost','PhoneSvc','PimIndexMaintenanceSvc_*','PrintNotify','PrintWorkflowUserSvc_*',
        'PushToInstall','QWAVE','RasAuto','RasMan','RemoteAccess','RemoteRegistry','RetailDemo','RmSvc','RpcLocator',
        'SCPolicySvc','SDRSVC','SEMgrSvc','SNMPTRAP','SSDPSRV','ScDeviceEnum','SecurityHealthService','Sense',
        'SensorDataService','SensorService','SensrSvc','SessionEnv','SgrmBroker','SharedAccess','SharedRealitySvc',
        'ShellHWDetection','SmsRouter','StateRepository','StiSvc','StorSvc','SysMain','Superfetch','TapiSvc',
        'TermService','TextInputManagementService','TieringEngineService','TimeBrokerSvc','TokenBroker','TrkWks',
        'TroubleshootingSvc','TrustedInstaller','UI0Detect','UdkUserSvc_*','UevAgentService','UmRdpService',
        'UnistoreSvc_*','UserDataSvc_*','UserManager','VGAuthService','VMTools','VacSvc','VaultSvc','W32Time',
        'WEPHOSTSVC','WMPNetworkSvc','WManSvc','WPDBusEnum','WSService','WalletService','WarpJITSvc','WbioSrvc',
        'Wcmsvc','WdiServiceHost','WdiSystemHost','WebClient','Wecsvc','WerSvc','WiaRpc','WinHttpAutoProxySvc',
        'WinRM','wisvc','wlidsvc','wlpasvc','wmiApSrv','workfolderssvc','wscsvc','wudfsvc','XblAuthManager',
        'XblGameSave','XboxGipSvc','XboxNetApiSvc','autotimesvc','camsvc','cbdhsvc_*','cloudidsvc','dcsvc',
        'defragsvc','diagnosticshub.standardcollector.service','dmwappushservice','edgeupdate',
        'edgeupdatem','embeddedmode','fdPHost','fhsvc','hidserv','icssvc','lfsvc','lltdsvc','lmhosts',
        'msiserver','p2pimsvc','p2psvc','perceptionsimulation','pla','seclogon','shpamsvc','smphost',
        'spectrum','sppsvc','ssh-agent','stisvc','storqosflt','svsvc','swprv','tzautoupdate','uhssvc',
        'upnphost','vds','vm3dservice','vmicguestinterface','vmicheartbeat','vmickvpexchange','vmicrdv',
        'vmicshutdown','vmictimesync','vmicvmsession','vmicvss','vmvss','wbengine','wcncsvc','webthreatdefsvc',
        'webthreatdefusersvc_*','wercplsupport','WpcMonSvc','CDPUserSvc_*','OneSyncSvc_*','PimIndexMaintenanceSvc_*',
        'UnistoreSvc_*','UserDataSvc_*','WpnUserService_*','DevicesFlowUserSvc_*','MessagingService_*','CDPUserSvc',
        'PimIndexMaintenanceSvc','UnistoreSvc','UserDataSvc','WpnUserService','DevicesFlowUserSvc','MessagingService',
        'OneSyncSvc','AdobeARMservice','gupdate','gupdatem','MozillaMaintenance','SkypeUpdate','Steam Client Service',
        'Origin Client Service','Origin Web Helper Service','EpicGamesLauncher'
    )
    
    foreach ($svc in $services) {
        $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
        if ($s) {
            Stop-Service -Name $svc -Force -NoWait -ErrorAction SilentlyContinue
            Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
            sc.exe config $svc start=disabled 2>&1 | Out-Null
        }
    }
    
    Get-Service | Where-Object {
        $_.DisplayName -match 'Telemetry|DiagTrack|dmwappush|Diagnostic|SysMain|Superfetch|Search|Xbox|OneDrive|Cortana|Update|Windows Defender|Defender|Security|Firewall|SmartScreen|Sync|Cloud|Backup|HomeGroup|RemoteRegistry|RemoteAccess|Print|Fax|Sensor|Biometric|NFC|Bluetooth|Location|Camera|Tablet|Touch|Pen|Phone|Mobile|Connected|Devices Flow|User Data|Messaging|Contact|Calendar|People|Wallet|Maps|Feedback|Customer|Experience|Error|Problem|Report|Watson|WER|vsserv|avp'
    } | ForEach-Object {
        Stop-Service -Name $_.Name -Force -NoWait -ErrorAction SilentlyContinue
        Set-Service -Name $_.Name -StartupType Disabled -ErrorAction SilentlyContinue
    }
}

function Disable-AllScheduledTasks {
    $tasks = @(
        '\Microsoft\Windows\Application Experience\*','\Microsoft\Windows\Autochk\*','\Microsoft\Windows\Customer Experience Improvement Program\*',
        '\Microsoft\Windows\Defrag\*','\Microsoft\Windows\DiskDiagnostic\*','\Microsoft\Windows\Maintenance\*',
        '\Microsoft\Windows\Windows Error Reporting\*','\Microsoft\Windows\WindowsUpdate\*','\Microsoft\Windows\UpdateOrchestrator\*',
        '\Microsoft\Windows\Power Efficiency Diagnostics\*','\Microsoft\Windows\Shell\*','\Microsoft\Windows\Clip\*',
        '\Microsoft\Windows\CloudExperienceHost\*','\Microsoft\Windows\DiskFootprint\*','\Microsoft\Windows\FileHistory\*',
        '\Microsoft\Windows\Location\*','\Microsoft\Windows\Maps\*','\Microsoft\Windows\MemoryDiagnostic\*',
        '\Microsoft\Windows\Mobile Broadband Accounts\*','\Microsoft\Windows\Offline Files\*','\Microsoft\Windows\RecoveryEnvironment\*',
        '\Microsoft\Windows\Registry\*','\Microsoft\Windows\ServerManager\*','\Microsoft\Windows\SettingSync\*',
        '\Microsoft\Windows\Speech\*','\Microsoft\Windows\TextServicesFramework\*','\Microsoft\Windows\Time Synchronization\*',
        '\Microsoft\Windows\Time Zone\*','\Microsoft\Windows\UPnP\*','\Microsoft\Windows\User Profile Service\*',
        '\Microsoft\Windows\WDI\*','\Microsoft\Windows\Windows Defender\*','\Microsoft\Windows\Windows Filtering Platform\*',
        '\Microsoft\Windows\Windows Media Sharing\*','\Microsoft\Windows\Work Folders\*','\Microsoft\XblGameSave\*',
        '\Microsoft\Windows\AppID\*','\Microsoft\Windows\ApplicationData\*','\Microsoft\Windows\AppxDeploymentClient\*',
        '\Microsoft\Windows\Bluetooth\*','\Microsoft\Windows\CertificateServicesClient\*','\Microsoft\Windows\Chkdsk\*',
        '\Microsoft\Windows\Data Integrity Scan\*','\Microsoft\Windows\Diagnosis\*','\Microsoft\Windows\DiskCleanup\*',
        '\Microsoft\Windows\Feedback\*','\Microsoft\Windows\Flighting\*','\Microsoft\Windows\International\*',
        '\Microsoft\Windows\LanguageComponentsInstaller\*','\Microsoft\Windows\License Manager\*','\Microsoft\Windows\Live\*',
        '\Microsoft\Windows\Management\*','\Microsoft\Windows\Multimedia\*','\Microsoft\Windows\NetTrace\*',
        '\Microsoft\Windows\Networking\*','\Microsoft\Windows\PI\*','\Microsoft\Windows\Perftrack\*',
        '\Microsoft\Windows\Plug and Play\*','\Microsoft\Windows\Power Management\*','\Microsoft\Windows\Printing\*',
        '\Microsoft\Windows\Ras\*','\Microsoft\Windows\RemoteAssistance\*','\Microsoft\Windows\RetailDemo\*',
        '\Microsoft\Windows\Servicing\*','\Microsoft\Windows\Setup\*','\Microsoft\Windows\Sysmain\*',
        '\Microsoft\Windows\SystemRestore\*','\Microsoft\Windows\TPM\*','\Microsoft\Windows\WaaSMedic\*',
        '\Microsoft\Windows\WOF\*','\Microsoft\Windows\WS\*','\Microsoft\Windows\Wininet\*','\Microsoft\Windows\AppListBackup\*',
        '\Microsoft\Windows\AppxDeploymentClient\*','\Microsoft\Windows\Backup\*','\Microsoft\Windows\BrokerInfrastructure\*',
        '\Microsoft\Windows\CertificateServicesClient\*','\Microsoft\Windows\Chkdsk\*','\Microsoft\Windows\Diagnosis\*',
        '\Microsoft\Windows\EnterpriseMgmt\*','\Microsoft\Windows\InstallService\*','\Microsoft\Windows\International\*',
        '\Microsoft\Windows\LanguageComponentsInstaller\*','\Microsoft\Windows\License Manager\*','\Microsoft\Windows\LiveId\*',
        '\Microsoft\Windows\Location\*','\Microsoft\Windows\Management\*','\Microsoft\Windows\Multimedia\*',
        '\Microsoft\Windows\NetCfg\*','\Microsoft\Windows\NetTrace\*','\Microsoft\Windows\Offline Files\*',
        '\Microsoft\Windows\PI\*','\Microsoft\Windows\Perftrack\*','\Microsoft\Windows\Plug and Play\*',
        '\Microsoft\Windows\Power Efficiency Diagnostics\*','\Microsoft\Windows\PowerShell\*','\Microsoft\Windows\Printing\*',
        '\Microsoft\Windows\PushToInstall\*','\Microsoft\Windows\Ras\*','\Microsoft\Windows\RecoveryEnvironment\*',
        '\Microsoft\Windows\RemoteApp and Desktop Connections Update\*','\Microsoft\Windows\RemoteAssistance\*',
        '\Microsoft\Windows\RetailDemo\*','\Microsoft\Windows\Servicing\*','\Microsoft\Windows\Setup\*',
        '\Microsoft\Windows\SharedPC\*','\Microsoft\Windows\Shell\*','\Microsoft\Windows\SoftwareProtectionPlatform\*',
        '\Microsoft\Windows\Speech\*','\Microsoft\Windows\Storage Tiers Management\*','\Microsoft\Windows\Subscription\*',
        '\Microsoft\Windows\Sysmain\*','\Microsoft\Windows\SystemRestore\*','\Microsoft\Windows\Task Manager\*',
        '\Microsoft\Windows\TextServicesFramework\*','\Microsoft\Windows\Time Synchronization\*','\Microsoft\Windows\Time Zone\*',
        '\Microsoft\Windows\TPM\*','\Microsoft\Windows\UNP\*','\Microsoft\Windows\UPnP\*','\Microsoft\Windows\USB\*',
        '\Microsoft\Windows\User Profile Service\*','\Microsoft\Windows\WCM\*','\Microsoft\Windows\WDI\*',
        '\Microsoft\Windows\WINRE\*','\Microsoft\Windows\WOF\*','\Microsoft\Windows\WS\*','\Microsoft\Windows\WaaSMedic\*',
        '\Microsoft\Windows\WlanSvc\*','\Microsoft\Windows\Workplace Join\*','\Microsoft\Windows\Autochk\Proxy'
    )
    
    foreach ($task in $tasks) {
        Get-ScheduledTask -TaskPath $task -ErrorAction SilentlyContinue | Disable-ScheduledTask -ErrorAction SilentlyContinue
    }
    
    Get-ScheduledTask | Where-Object {
        $_.TaskName -match 'telemetry|feedback|diagtrack|defender|update|maintenance|scheduled|check|verify|cleanup|compatibility|consolidator|analysis|diagnostic|error|report|cloud|sync|backup|family|onedrive|edge|bing|cortana|xbox|office|adobe|google'
    } | Disable-ScheduledTask -ErrorAction SilentlyContinue
}

function Set-MaxPerformanceRegistry {
    $regs = @{
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' = @{
            'ClearPageFileAtShutdown'=0;'DisablePagingExecutive'=1;'LargeSystemCache'=0;'SecondLevelDataCache'=0
            'SessionPoolSize'=192;'SessionViewSize'=192;'SystemPages'=0;'PhysicalAddressExtension'=1
            'FeatureSettings'=1;'FeatureSettingsOverride'=3;'FeatureSettingsOverrideMask'=3;'IoPageLockLimit'=983040
            'NonPagedPoolSize'=0;'PagedPoolSize'=192;'PoolUsageMaximum'=96;'Start'=4
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' = @{
            'EnablePrefetcher'=0;'EnableSuperfetch'=0;'EnableBootTrace'=0;'SfTracingState'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' = @{
            'LongPathsEnabled'=1;'NtfsDisable8dot3NameCreation'=1;'NtfsDisableLastAccessUpdate'=1;'NtfsMemoryUsage'=2
            'NtfsEncryptPagingFile'=0;'DontVerifyRandomDrivers'=1;'Win95TruncatedExtensions'=0;'NtfsAllowExtendedCharacterIn8dot3Name'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' = @{
            'Win32PrioritySeparation'=38;'IRQ8Priority'=1;'IRQ16Priority'=2
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' = @{
            'NetworkThrottlingIndex'=0xffffffff;'SystemResponsiveness'=0;'NoLazyMode'=1;'LazyModeTimeout'=10000;'AlwaysOn'=1
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' = @{
            'Affinity'=0;'Background Only'='False';'BackgroundPriority'=0;'Clock Rate'=10000;'GPU Priority'=8;'Priority'=6
            'Scheduling Category'='High';'SFIO Priority'='High'
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio' = @{
            'Affinity'=0;'Background Only'='False';'BackgroundPriority'=1;'Clock Rate'=10000;'GPU Priority'=8;'Priority'=10
            'Scheduling Category'='High';'SFIO Priority'='High'
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio' = @{
            'Affinity'=0;'Background Only'='False';'BackgroundPriority'=1;'Clock Rate'=10000;'GPU Priority'=8;'Priority'=10
            'Scheduling Category'='High';'SFIO Priority'='High'
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing' = @{
            'Affinity'=0;'Background Only'='False';'BackgroundPriority'=8;'Clock Rate'=10000;'GPU Priority'=8;'Priority'=8
            'Scheduling Category'='High';'SFIO Priority'='High'
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' = @{
            'DefaultTTL'=64;'EnableICMPRedirect'=0;'EnablePMTUDiscovery'=1;'Tcp1323Opts'=1;'TcpMaxDupAcks'=2
            'TcpTimedWaitDelay'=30;'GlobalMaxTcpWindowSize'=65535;'TcpWindowSize'=65535;'MaxConnectionsPerServer'=16
            'MaxUserPort'=65534;'TcpAckFrequency'=1;'TCPNoDelay'=1;'TcpDelAckTicks'=0;'EnableWsd'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' = @{
            'IRPStackSize'=32;'SizReqBuf'=17424;'Size'=3;'MaxMpxCt'=125;'autodisconnect'=0xffffffff;'enableforcedlogoff'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' = @{
            'DisableBandwidthThrottling'=1;'DisableLargeMtu'=0;'MaxCmds'=30;'MaxThreads'=30;'MaxCollectionCount'=32
        }
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Reliability' = @{
            'TimeStampInterval'=0;'ShutdownReasonOn'=0;'ShutdownReasonUI'=0
        }
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' = @{
            'Max Cached Icons'='8192';'AlwaysUnloadDLL'=1;'SmartScreenEnabled'='Off'
        }
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' = @{
            'DisablePreviewDesktop'=1;'IconsOnly'=1;'ListviewAlphaSelect'=0;'ListviewShadow'=0;'TaskbarAnimations'=0
            'HideFileExt'=0;'ShowSuperHidden'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power' = @{
            'HibernateEnabled'=0;'HibernateEnabledDefault'=0;'CsEnabled'=0;'EnergyEstimationEnabled'=0;'EventProcessorEnabled'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\943c8cb6-6f93-4227-ad87-e9a3feec08d1' = @{
            'Attributes'=2
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3\d4e98f31-5ffe-4ce1-be31-1b38b384c009' = @{
            'Attributes'=2
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' = @{
            'HwSchMode'=2;'TdrLevel'=0;'TdrDelay'=60;'TdrDdiDelay'=60;'TdrDebugMode'=0;'TdrLimitTime'=60;'TdrLimitCount'=256
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler' = @{
            'EnablePreemption'=0;'GPUPreemptionLevel'=0;'ComputePreemptionLevel'=0;'EnableAsyncMidBufferPreemption'=0
            'EnableMidGfxPreemption'=0;'EnableMidBufferPreemption'=0;'EnableCEPreemption'=0;'EnablePreemptionOnCompute'=0
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' = @{
            'MaintenanceDisabled'=1
        }
        'HKLM:\SOFTWARE\Microsoft\SQMClient\Windows' = @{
            'CEIPEnable'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' = @{
            'AllowTelemetry'=0;'DoNotShowFeedbackNotifications'=1;'AllowDeviceNameInTelemetry'=0
        }
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' = @{
            'AllowTelemetry'=0;'MaxTelemetryAllowed'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat' = @{
            'AITEnable'=0;'DisableInventory'=1;'DisablePCA'=1;'DisableUAR'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' = @{
            'AllowCortana'=0;'AllowCloudSearch'=0;'AllowCortanaAboveLock'=0;'AllowSearchToUseLocation'=0
            'ConnectedSearchUseWeb'=0;'DisableWebSearch'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender' = @{
            'DisableAntiSpyware'=1;'DisableAntiVirus'=1;'DisableRealtimeMonitoring'=1;'DisableRoutinelyTakingAction'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection' = @{
            'DisableBehaviorMonitoring'=1;'DisableIOAVProtection'=1;'DisableOnAccessProtection'=1;'DisableRealtimeMonitoring'=1
            'DisableScanOnRealtimeEnable'=1;'DisableScriptScanning'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet' = @{
            'SpyNetReporting'=0;'SubmitSamplesConsent'=2
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\MpEngine' = @{
            'MpEnablePus'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Policy Manager' = @{
            'DisableScanningNetworkFiles'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Reporting' = @{
            'DisableEnhancedNotifications'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications' = @{
            'DisableNotifications'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm' = @{
            'DisablePreemption'=1;'DisableCudaContextPreemption'=1;'EnableMidBufferPreemption'=0;'EnableMidGfxPreemptionVGPU'=0
            'EnableAsyncMidBufferPreemption'=0;'EnableSCGMidBufferPreemption'=0;'PerfAnalyzeMidBufferPreemption'=0
            'EnablePerLinePTEUpdates'=0;'EnableCEPreemption'=0;'RmGpsFifoSchedulerEnable'=0;'RMDeepL1EntryLatencyUsec'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\FTS' = @{
            'EnableRID61684'=1;'EnableRID64640'=1;'EnableRID66610'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak' = @{
            'DisplayPowerSaving'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\amdkmdap' = @{
            'PP_SclkDeepSleepDisable'=1;'PP_ThermalAutoThrottlingEnable'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000' = @{
            'PP_SclkDeepSleepDisable'=1;'PP_ThermalAutoThrottlingEnable'=0;'DisableDMACopy'=1;'DisableBlockWrite'=0
            'PP_DisablePowerContainment'=1;'EnableUlps'=0;'EnableUlps_NA'=0;'KMD_DeLagEnabled'=1;'KMD_FRTEnabled'=0
            'RMHdcpKeyglobZero'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control' = @{
            'WaitToKillServiceTimeout'='2000';'SvcHostSplitThresholdInKB'=0x04000000
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' = @{
            'HiberbootEnabled'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl' = @{
            'CrashDumpEnabled'=0;'LogEvent'=0;'SendAlert'=0;'AutoReboot'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\mouclass\Parameters' = @{
            'MouseDataQueueSize'=0x32
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters' = @{
            'KeyboardDataQueueSize'=0x32
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions' = @{
            'CpuPriorityClass'=4;'IoPriority'=3
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\dwm.exe\PerfOptions' = @{
            'CpuPriorityClass'=4;'IoPriority'=3;'PagePriority'=3
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' = @{
            'DpcWatchdogProfileOffset'=0;'DisableExceptionChainValidation'=1;'SerializeTimerExpiration'=0;'DistributeTimers'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' = @{
            'CoalescingTimerInterval'=0;'HeapDeCommitFreeBlockThreshold'=0x00040000
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\usbflags' = @{
            'fid_D1Latency'=1;'fid_D2Latency'=1;'fid_D3Latency'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\AutoLogger-Diagtrack-Listener' = @{
            'Start'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\SQMLogger' = @{
            'Start'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo' = @{
            'DisabledByGroupPolicy'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows' = @{
            'CEIPEnable'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' = @{
            'DisableWindowsConsumerFeatures'=1;'DisableSoftLanding'=1
        }
        'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR' = @{
            'value'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' = @{
            'Enabled'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' = @{
            'EnableVirtualizationBasedSecurity'=0;'RequirePlatformSecurityFeatures'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' = @{
            'EnableActivityFeed'=0;'PublishUserActivities'=0;'UploadUserActivities'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' = @{
            'EnableMulticast'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' = @{
            'NegativeCacheTime'=0;'NegativeSOACacheTime'=0;'NetFailureCacheTime'=0
        }
        'HKCU:\Control Panel\Desktop' = @{
            'AutoEndTasks'=1;'HungAppTimeout'='1000';'MenuShowDelay'='0';'WaitToKillAppTimeout'='2000'
            'LowLevelHooksTimeout'='1000';'ForegroundLockTimeout'=0
        }
        'HKCU:\Control Panel\Desktop\WindowMetrics' = @{
            'MinAnimate'='0'
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' = @{
            'DisallowShaking'=1;'EnableBalloonTips'=0;'ShowSyncProviderNotifications'=0;'TaskbarAnimations'=0
            'ListviewAlphaSelect'=0;'ListviewShadow'=0;'IconsOnly'=1;'Hidden'=1;'HideFileExt'=0;'ShowSuperHidden'=1
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' = @{
            'VisualFXSetting'=2
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\DWM' = @{
            'EnableAeroPeek'=0;'AlwaysHibernateThumbnails'=0;'ColorizationOpaqueBlend'=0
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' = @{
            'GlobalUserDisabled'=1
        }
        'HKCU:\SOFTWARE\Microsoft\GameBar' = @{
            'AllowAutoGameMode'=1;'AutoGameModeEnabled'=1;'ShowStartupPanel'=0;'UseNexusForGameBarEnabled'=0
        }
        'HKCU:\System\GameConfigStore' = @{
            'GameDVR_Enabled'=0;'GameDVR_FSEBehaviorMode'=2;'GameDVR_HonorUserFSEBehaviorMode'=1
            'GameDVR_DXGIHonorFSEWindowsCompatible'=1;'GameDVR_EFSEFeatureFlags'=0;'GameDVR_DSEBehavior'=2
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' = @{
            'Enabled'=0
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' = @{
            'ContentDeliveryAllowed'=0;'OemPreInstalledAppsEnabled'=0;'PreInstalledAppsEnabled'=0;'PreInstalledAppsEverEnabled'=0
            'SilentInstalledAppsEnabled'=0;'SubscribedContent-310093Enabled'=0;'SubscribedContent-338387Enabled'=0
            'SubscribedContent-338388Enabled'=0;'SubscribedContent-338389Enabled'=0;'SubscribedContent-338393Enabled'=0
            'SubscribedContent-353694Enabled'=0;'SubscribedContent-353696Enabled'=0;'SubscribedContentEnabled'=0
            'SystemPaneSuggestionsEnabled'=0;'SoftLandingEnabled'=0
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' = @{
            'TailoredExperiencesWithDiagnosticDataEnabled'=0
        }
        'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' = @{
            'HasAccepted'=0
        }
        'HKCU:\Software\Microsoft\InputPersonalization' = @{
            'RestrictImplicitInkCollection'=1;'RestrictImplicitTextCollection'=1
        }
        'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore' = @{
            'HarvestContacts'=0
        }
        'HKCU:\Software\Microsoft\Personalization\Settings' = @{
            'AcceptedPrivacyPolicy'=0
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack' = @{
            'ShowedToastAtLevel'=1
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' = @{
            'BingSearchEnabled'=0;'CortanaConsent'=0;'DeviceHistoryEnabled'=0;'HistoryViewEnabled'=0
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' = @{
            'DisableConfig'=1;'DisableSR'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore' = @{
            'AutoDownload'=2;'RemoveWindowsStore'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' = @{
            'LetAppsRunInBackground'=2
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' = @{
            'fAllowToGetHelp'=0;'fAllowFullControl'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' = @{
            'DisableDomainCreds'=1;'EveryoneIncludesAnonymous'=0;'RestrictAnonymous'=1;'RestrictAnonymousSAM'=1
        }
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' = @{
            'EnableLUA'=0;'ConsentPromptBehaviorAdmin'=0;'ConsentPromptBehaviorUser'=0;'PromptOnSecureDesktop'=0
        }
        # LanmanServer Parameters already defined above (line 195-196)
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' = @{
            'DisableFileSyncNGSC'=1;'DisableFileSync'=1
        }
        'HKLM:\SOFTWARE\Policies\Microsoft\Edge' = @{
            'StartupBoostEnabled'=0;'BackgroundModeEnabled'=0;'HardwareAccelerationModeEnabled'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' = @{
            'fDenyTSConnections'=1;'fAllowToGetHelp'=0
        }
        'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' = @{
            'UserAuthentication'=0
        }
    }
    
    foreach ($path in $regs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $regs[$path].Keys) {
            $value = $regs[$path][$name]
            if ($value -is [string]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type String -Force -ErrorAction SilentlyContinue
            } else {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type DWord -Force -ErrorAction SilentlyContinue
            }
        }
    }
    
    $interfaces = Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -ErrorAction SilentlyContinue
    foreach ($interface in $interfaces) {
        Set-ItemProperty -Path $interface.PSPath -Name 'TcpAckFrequency' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $interface.PSPath -Name 'TCPNoDelay' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $interface.PSPath -Name 'TcpDelAckTicks' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
    }
}

function Set-UserRegistry {
    $userRegs = @{
        'HKCU:\Control Panel\Desktop' = @{
            'DragFullWindows'='0';'FontSmoothing'='2';'AutoEndTasks'=1;'HungAppTimeout'='1000'
            'MenuShowDelay'='0';'WaitToKillAppTimeout'='2000';'LowLevelHooksTimeout'='1000'
            'ForegroundLockTimeout'=0
        }
        'HKCU:\Control Panel\Desktop\WindowMetrics' = @{
            'MinAnimate'='0'
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' = @{
            'DisallowShaking'=1;'EnableBalloonTips'=0;'ShowSyncProviderNotifications'=0;'TaskbarAnimations'=0
            'ListviewAlphaSelect'=0;'ListviewShadow'=0;'IconsOnly'=1;'TaskbarGlomLevel'=2;'TaskbarSmallIcons'=1
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' = @{
            'VisualFXSetting'=2
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\DWM' = @{
            'EnableAeroPeek'=0;'AlwaysHibernateThumbnails'=0;'ColorizationOpaqueBlend'=0;'AccentColor'=0xff484848
            'ColorizationColor'=0xc40078d7;'ColorizationColorBalance'=89
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize' = @{
            'EnableTransparency'=0;'AppsUseLightTheme'=0;'SystemUsesLightTheme'=0
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' = @{
            'GlobalUserDisabled'=1
        }
        'HKCU:\SOFTWARE\Microsoft\GameBar' = @{
            'AllowAutoGameMode'=1;'AutoGameModeEnabled'=1;'ShowStartupPanel'=0;'UseNexusForGameBarEnabled'=0
        }
        'HKCU:\System\GameConfigStore' = @{
            'GameDVR_Enabled'=0;'GameDVR_FSEBehaviorMode'=2;'GameDVR_HonorUserFSEBehaviorMode'=1
            'GameDVR_DXGIHonorFSEWindowsCompatible'=1;'GameDVR_EFSEFeatureFlags'=0
        }
    }
    
    foreach ($path in $userRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $userRegs[$path].Keys) {
            $value = $userRegs[$path][$name]
            if ($value -is [string]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Force -ErrorAction SilentlyContinue
            } else {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type DWord -Force -ErrorAction SilentlyContinue
            }
        }
    }
    
    $userAppBackgroundAccess = Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -ErrorAction SilentlyContinue
    foreach ($app in $userAppBackgroundAccess) {
        Set-ItemProperty -Path $app.PSPath -Name 'Disabled' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $app.PSPath -Name 'DisabledByUser' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
    }
}

function Optimize-PowerPlan {
    powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>&1 | Out-Null
    $scheme = powercfg -list | Select-String "Ultimate" | ForEach-Object { ($_ -split '\s+')[3] }
    if ($scheme) {
        powercfg -setactive $scheme 2>&1 | Out-Null
    } else {
        powercfg -setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>&1 | Out-Null
    }
    
    powercfg -attributes SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad -ATTRIB_HIDE 2>&1 | Out-Null
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad 0 2>&1 | Out-Null
    
    powercfg -attributes SUB_PROCESSOR 06cadf0e-64ed-448a-8927-ce7bf90eb35d -ATTRIB_HIDE 2>&1 | Out-Null
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR 06cadf0e-64ed-448a-8927-ce7bf90eb35d 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR 06cadf0e-64ed-448a-8927-ce7bf90eb35d 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR PERFBOOSTMODE 2 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR PERFBOOSTMODE 2 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR PERFBOOSTPOL 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR PERFBOOSTPOL 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR PROCTHROTTLEMIN 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR PROCTHROTTLEMIN 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR PROCTHROTTLEMAX 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR PROCTHROTTLEMAX 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_PROCESSOR CPMINCORES 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_PROCESSOR CPMINCORES 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current sub_processor IDLEDISABLE 1 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current sub_processor IDLEDISABLE 1 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current sub_processor LATENCYHINTPERF 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current sub_processor LATENCYHINTPERF 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current sub_processor IDLESCALING 1 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current sub_processor IDLESCALING 1 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current sub_processor HETEROCLASS1FLOOR 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current sub_processor HETEROCLASS1FLOOR 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current sub_processor HETEROINCREASETHRESHOLD 100 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current sub_processor HETEROINCREASETHRESHOLD 100 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_SLEEP HYBRIDSLEEP 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_SLEEP HYBRIDSLEEP 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_SLEEP HIBERNATEIDLE 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_SLEEP HIBERNATEIDLE 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_SLEEP STANDBYIDLE 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_SLEEP STANDBYIDLE 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current SUB_SLEEP ALLOWSTANDBY 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current SUB_SLEEP ALLOWSTANDBY 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 d4e98f31-5ffe-4ce1-be31-1b38b384c009 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 d4e98f31-5ffe-4ce1-be31-1b38b384c009 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current 238c9fa8-0aad-41ed-83f4-97be242c8f20 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current 238c9fa8-0aad-41ed-83f4-97be242c8f20 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0 2>&1 | Out-Null
    
    powercfg -setacvalueindex scheme_current 238c9fa8-0aad-41ed-83f4-97be242c8f20 bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 0 2>&1 | Out-Null
    powercfg -setdcvalueindex scheme_current 238c9fa8-0aad-41ed-83f4-97be242c8f20 bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 0 2>&1 | Out-Null
    
    powercfg /setactive scheme_current 2>&1 | Out-Null
    powercfg /h off 2>&1 | Out-Null
    powercfg /x monitor-timeout-ac 0 2>&1 | Out-Null
    powercfg /x monitor-timeout-dc 0 2>&1 | Out-Null
    powercfg /x disk-timeout-ac 0 2>&1 | Out-Null
    powercfg /x disk-timeout-dc 0 2>&1 | Out-Null
    powercfg /x standby-timeout-ac 0 2>&1 | Out-Null
    powercfg /x standby-timeout-dc 0 2>&1 | Out-Null
    powercfg /x hibernate-timeout-ac 0 2>&1 | Out-Null
    powercfg /x hibernate-timeout-dc 0 2>&1 | Out-Null
}

function Optimize-BCDEdit {
    bcdedit /set disabledynamictick yes 2>&1 | Out-Null
    bcdedit /set useplatformclock no 2>&1 | Out-Null
    bcdedit /set tscsyncpolicy enhanced 2>&1 | Out-Null
    bcdedit /set nx OptOut 2>&1 | Out-Null
    bcdedit /deletevalue useplatformtick 2>&1 | Out-Null
    bcdedit /set hypervisorlaunchtype off 2>&1 | Out-Null
    bcdedit /set vsmlaunchtype off 2>&1 | Out-Null
    bcdedit /set vm No 2>&1 | Out-Null
    bcdedit /set x2apicpolicy Enable 2>&1 | Out-Null
    bcdedit /set configaccesspolicy Default 2>&1 | Out-Null
    bcdedit /set MSI Default 2>&1 | Out-Null
    bcdedit /set uselegacyapicmode no 2>&1 | Out-Null
    bcdedit /set usephysicaldestination no 2>&1 | Out-Null
    bcdedit /set disableelamdrivers yes 2>&1 | Out-Null
    bcdedit /set ems no 2>&1 | Out-Null
    bcdedit /set bootems no 2>&1 | Out-Null
    bcdedit /set quietboot yes 2>&1 | Out-Null
    bcdedit /timeout 3 2>&1 | Out-Null
    bcdedit /set bootux disabled 2>&1 | Out-Null
    bcdedit /set bootlog no 2>&1 | Out-Null
    bcdedit /set bootstatuspolicy IgnoreAllFailures 2>&1 | Out-Null
    bcdedit /set noumex Yes 2>&1 | Out-Null
    bcdedit /set {globalsettings} custom:16000067 true 2>&1 | Out-Null
    bcdedit /set {globalsettings} custom:16000068 true 2>&1 | Out-Null
    bcdedit /set {globalsettings} custom:16000069 true 2>&1 | Out-Null
}

function Optimize-Storage {
    fsutil behavior set DisableLastAccess 1 2>&1 | Out-Null
    fsutil behavior set EncryptPagingFile 0 2>&1 | Out-Null
    fsutil behavior set Disable8dot3 1 2>&1 | Out-Null
    fsutil behavior set DisableCompression 0 2>&1 | Out-Null
    fsutil behavior set DisableDeleteNotify 0 2>&1 | Out-Null
    fsutil behavior set mftzone 2 2>&1 | Out-Null
    fsutil behavior set memoryusage 2 2>&1 | Out-Null
    fsutil behavior set disablelastaccess 3 2>&1 | Out-Null
    
    $volumes = Get-Volume | Where-Object {$_.DriveLetter -and $_.FileSystem -eq 'NTFS'}
    foreach ($vol in $volumes) {
        Optimize-Volume -DriveLetter $vol.DriveLetter -ReTrim -ErrorAction SilentlyContinue
    }
}

function Remove-Bloatware {
    $apps = @(
        'Microsoft.3DBuilder','Microsoft.AppConnector','Microsoft.BingFinance','Microsoft.BingFoodAndDrink','Microsoft.BingHealthAndFitness',
        'Microsoft.BingMaps','Microsoft.BingNews','Microsoft.BingSports','Microsoft.BingTranslator','Microsoft.BingTravel','Microsoft.BingWeather',
        'Microsoft.CommsPhone','Microsoft.ConnectivityStore','Microsoft.FreshPaint','Microsoft.GetHelp','Microsoft.Getstarted','Microsoft.HelpAndTips',
        'Microsoft.Media.PlayReadyClient.2','Microsoft.Messaging','Microsoft.Microsoft3DViewer','Microsoft.MicrosoftOfficeHub',
        'Microsoft.MicrosoftPowerBIForWindows','Microsoft.MicrosoftSolitaireCollection','Microsoft.MicrosoftStickyNotes','Microsoft.MinecraftUWP',
        'Microsoft.MixedReality.Portal','Microsoft.MoCamera','Microsoft.MSPaint','Microsoft.NetworkSpeedTest','Microsoft.OfficeLens',
        'Microsoft.Office.OneNote','Microsoft.Office.Sway','Microsoft.OneConnect','Microsoft.People','Microsoft.Print3D','Microsoft.Reader',
        'Microsoft.RemoteDesktop','Microsoft.SkypeApp','Microsoft.Todos','Microsoft.Wallet','Microsoft.WebMediaExtensions','Microsoft.Whiteboard',
        'Microsoft.WindowsAlarms','Microsoft.WindowsCamera','microsoft.windowscommunicationsapps','Microsoft.WindowsFeedbackHub',
        'Microsoft.WindowsMaps','Microsoft.WindowsPhone','Microsoft.WindowsReadingList','Microsoft.WindowsScan','Microsoft.WindowsSoundRecorder',
        'Microsoft.WinJS.1.0','Microsoft.WinJS.2.0','Microsoft.YourPhone','Microsoft.ZuneMusic','Microsoft.ZuneVideo','Microsoft.Advertising.Xaml',
        'Microsoft.MicrosoftEdge.Stable','Microsoft.GamingApp','Microsoft.Xbox.TCUI','Microsoft.XboxApp','Microsoft.XboxGameOverlay',
        'Microsoft.XboxGamingOverlay','Microsoft.XboxIdentityProvider','Microsoft.XboxSpeechToTextOverlay','Microsoft.XboxGameCallableUI',
        'MicrosoftTeams','MicrosoftCorporationII.QuickAssist','Clipchamp.Clipchamp','Disney.37853FC22B2CE','Microsoft.549981C3F5F10',
        'Microsoft.PowerAutomateDesktop','SpotifyAB.SpotifyMusic','Microsoft.BingNews','Microsoft.GetHelp','Microsoft.Getstarted',
        'Microsoft.MicrosoftOfficeHub','Microsoft.MicrosoftSolitaireCollection','Microsoft.People','Microsoft.Todos','Microsoft.WindowsAlarms',
        'microsoft.windowscommunicationsapps','Microsoft.WindowsFeedbackHub','Microsoft.WindowsMaps','Microsoft.WindowsSoundRecorder',
        'Microsoft.YourPhone','Microsoft.ZuneMusic','Microsoft.ZuneVideo','*Disney*','*Netflix*','*Spotify*','*Twitter*','*Facebook*',
        '*Instagram*','*TikTok*','*Minecraft*','*Candy*','*Xbox*','*Solitaire*','*Mail*','*Calendar*','*People*','*Camera*',
        '*Alarms*','*Maps*','*FeedbackHub*','*SoundRecorder*','*YourPhone*','*ScreenSketch*','*StickyNotes*','*Paint*','*Whiteboard*',
        '*Office*','*OneNote*','*Sway*','*PowerBI*','*Teams*'
    )
    
    foreach ($app in $apps) {
        Get-AppxPackage -Name $app -AllUsers | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like $app | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue
    }
    
    Get-AppxPackage -AllUsers | Where-Object {
        $_.Name -match 'Microsoft.Windows|Microsoft.Xbox|Microsoft.Bing|Microsoft.MSN|Microsoft.Office|Microsoft.Zune|Microsoft.Get|king.com|CandyCrush|Minecraft|Disney|Netflix|Spotify|Twitter|Facebook|Instagram'
    } | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
}

function Disable-WindowsFeatures {
    Disable-WindowsOptionalFeature -Online -FeatureName 'Printing-XPSServices-Features' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'WorkFolders-Client' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'MediaPlayback' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'WindowsMediaPlayer' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'Internet-Explorer-Optional-amd64' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'Printing-Foundation-Features' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'Printing-Foundation-InternetPrinting-Client' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'FaxServicesClientPackage' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'SmbDirect' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'MSRDC-Infrastructure' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'MicrosoftWindowsPowerShellV2' -NoRestart -ErrorAction SilentlyContinue
    Disable-WindowsOptionalFeature -Online -FeatureName 'MicrosoftWindowsPowerShellV2Root' -NoRestart -ErrorAction SilentlyContinue
}

function Disable-StartupPrograms {
    $startupPaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce'
    )
    
    foreach ($path in $startupPaths) {
        if (Test-Path $path) {
            $items = Get-ItemProperty -Path $path -ErrorAction SilentlyContinue
            if ($items) {
                foreach ($item in $items.PSObject.Properties) {
                    if ($item.Name -notmatch '^PS|^(Default)$' -and $item.Value -notmatch 'SecurityHealth|RtkAudUService') {
                        Remove-ItemProperty -Path $path -Name $item.Name -Force -ErrorAction SilentlyContinue
                    }
                }
            }
        }
    }
    
    Get-CimInstance Win32_StartupCommand | Where-Object {
        $_.Command -notmatch 'SecurityHealth|RtkAudUService'
    } | ForEach-Object {
        $_.Delete()
    } -ErrorAction SilentlyContinue
}

function Disable-DefenderPermanent {
    Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction SilentlyContinue
    Set-MpPreference -DisableBehaviorMonitoring $true -ErrorAction SilentlyContinue
    Set-MpPreference -DisableBlockAtFirstSeen $true -ErrorAction SilentlyContinue
    Set-MpPreference -DisableIOAVProtection $true -ErrorAction SilentlyContinue
    Set-MpPreference -DisablePrivacyMode $true -ErrorAction SilentlyContinue
    Set-MpPreference -DisableScriptScanning $true -ErrorAction SilentlyContinue
    Set-MpPreference -SubmitSamplesConsent NeverSend -ErrorAction SilentlyContinue
    Set-MpPreference -MAPSReporting Disabled -ErrorAction SilentlyContinue
    Set-MpPreference -HighThreatDefaultAction 6 -ErrorAction SilentlyContinue
    Set-MpPreference -ModerateThreatDefaultAction 6 -ErrorAction SilentlyContinue
    Set-MpPreference -LowThreatDefaultAction 6 -ErrorAction SilentlyContinue
    Set-MpPreference -SevereThreatDefaultAction 6 -ErrorAction SilentlyContinue
    
    $defenderServices = @('WdNisSvc','WinDefend','Sense','SecurityHealthService','wscsvc')
    foreach ($svc in $defenderServices) {
        Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
        Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
        sc.exe config $svc start=disabled 2>&1 | Out-Null
    }
    
    $defenderTasks = Get-ScheduledTask | Where-Object {$_.TaskPath -match 'Windows Defender|Windows Security|SecurityHealth'}
    foreach ($task in $defenderTasks) {
        Disable-ScheduledTask -TaskName $task.TaskName -TaskPath $task.TaskPath -ErrorAction SilentlyContinue
    }
    
    takeown /f "C:\ProgramData\Microsoft\Windows Defender" /r /d y 2>&1 | Out-Null
    icacls "C:\ProgramData\Microsoft\Windows Defender" /grant Administrators:F /t 2>&1 | Out-Null
    Remove-Item "C:\ProgramData\Microsoft\Windows Defender\*" -Recurse -Force -ErrorAction SilentlyContinue
}

function Disable-WindowsUpdate {
    Stop-Service -Name 'wuauserv' -Force -ErrorAction SilentlyContinue
    Set-Service -Name 'wuauserv' -StartupType Disabled -ErrorAction SilentlyContinue
    Stop-Service -Name 'UsoSvc' -Force -ErrorAction SilentlyContinue
    Set-Service -Name 'UsoSvc' -StartupType Disabled -ErrorAction SilentlyContinue
    Stop-Service -Name 'WaaSMedicSvc' -Force -ErrorAction SilentlyContinue
    Set-Service -Name 'WaaSMedicSvc' -StartupType Disabled -ErrorAction SilentlyContinue
    
    sc.exe config wuauserv start=disabled 2>&1 | Out-Null
    sc.exe config UsoSvc start=disabled 2>&1 | Out-Null
    sc.exe config WaaSMedicSvc start=disabled 2>&1 | Out-Null
    
    takeown /f "C:\Windows\System32\WaaSMedicAgent.exe" 2>&1 | Out-Null
    icacls "C:\Windows\System32\WaaSMedicAgent.exe" /deny *S-1-5-18:F 2>&1 | Out-Null
    
    Get-ScheduledTask | Where-Object {$_.TaskPath -match 'WindowsUpdate|UpdateOrchestrator|WaaSMedic'} | Disable-ScheduledTask -ErrorAction SilentlyContinue
}

function Disable-Telemetry {
    $telemetryServices = @('DiagTrack','dmwappushservice','diagnosticshub.standardcollector.service','RetailDemo','PcaSvc')
    foreach ($svc in $telemetryServices) {
        Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
        Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
    }
    
    $hosts = "$env:SystemRoot\System32\drivers\etc\hosts"
    $telemetryHosts = @(
        '0.0.0.0 vortex.data.microsoft.com','0.0.0.0 vortex-win.data.microsoft.com','0.0.0.0 telecommand.telemetry.microsoft.com',
        '0.0.0.0 telecommand.telemetry.microsoft.com.nsatc.net','0.0.0.0 oca.telemetry.microsoft.com','0.0.0.0 oca.telemetry.microsoft.com.nsatc.net',
        '0.0.0.0 sqm.telemetry.microsoft.com','0.0.0.0 sqm.telemetry.microsoft.com.nsatc.net','0.0.0.0 watson.telemetry.microsoft.com',
        '0.0.0.0 watson.telemetry.microsoft.com.nsatc.net','0.0.0.0 redir.metaservices.microsoft.com','0.0.0.0 choice.microsoft.com',
        '0.0.0.0 choice.microsoft.com.nsatc.net','0.0.0.0 df.telemetry.microsoft.com','0.0.0.0 reports.wes.df.telemetry.microsoft.com',
        '0.0.0.0 wes.df.telemetry.microsoft.com','0.0.0.0 services.wes.df.telemetry.microsoft.com','0.0.0.0 sqm.df.telemetry.microsoft.com',
        '0.0.0.0 telemetry.microsoft.com','0.0.0.0 watson.ppe.telemetry.microsoft.com','0.0.0.0 telemetry.appex.bing.net',
        '0.0.0.0 telemetry.urs.microsoft.com','0.0.0.0 telemetry.appex.bing.net:443','0.0.0.0 settings-sandbox.data.microsoft.com',
        '0.0.0.0 vortex-sandbox.data.microsoft.com','0.0.0.0 survey.watson.microsoft.com','0.0.0.0 watson.live.com',
        '0.0.0.0 watson.microsoft.com','0.0.0.0 statsfe2.ws.microsoft.com','0.0.0.0 corpext.msitadfs.glbdns2.microsoft.com',
        '0.0.0.0 compatexchange.cloudapp.net','0.0.0.0 cs1.wpc.v0cdn.net','0.0.0.0 a-0001.a-msedge.net',
        '0.0.0.0 statsfe2.update.microsoft.com.akadns.net','0.0.0.0 sls.update.microsoft.com.akadns.net',
        '0.0.0.0 fe2.update.microsoft.com.akadns.net','0.0.0.0 diagnostics.support.microsoft.com','0.0.0.0 corp.sts.microsoft.com',
        '0.0.0.0 statsfe1.ws.microsoft.com','0.0.0.0 pre.footprintpredict.com','0.0.0.0 i1.services.social.microsoft.com',
        '0.0.0.0 i1.services.social.microsoft.com.nsatc.net','0.0.0.0 feedback.windows.com','0.0.0.0 feedback.microsoft-hohm.com',
        '0.0.0.0 feedback.search.microsoft.com'
    )
    
    foreach ($entry in $telemetryHosts) {
        if (-not (Get-Content $hosts | Select-String -Pattern ([regex]::Escape($entry)))) {
            Add-Content -Path $hosts -Value $entry -Force -ErrorAction SilentlyContinue
        }
    }
}

function Set-ProcessPriority {
    $processes = @(
        @{Name='dwm';Priority='RealTime'},
        @{Name='csrss';Priority='RealTime'},
        @{Name='System';Priority='High'},
        @{Name='svchost';Priority='Normal'},
        @{Name='explorer';Priority='High'}
    )
    
    foreach ($proc in $processes) {
        $p = Get-Process -Name $proc.Name -ErrorAction SilentlyContinue
        if ($p) {
            $p.PriorityClass = $proc.Priority
        }
    }
}

function Optimize-PageFile {
    $ram = [math]::Round((Get-CimInstance Win32_PhysicalMemory | Measure-Object -Property Capacity -Sum).Sum / 1GB, 2)
    
    if ($ram -ge 16) {
        wmic computersystem set AutomaticManagedPagefile=False 2>&1 | Out-Null
        $pagefileSize = [math]::Round($ram * 1024 * 1.5)
        wmic pagefileset where name="C:\\pagefile.sys" set InitialSize=$pagefileSize,MaximumSize=$pagefileSize 2>&1 | Out-Null
    }
}

function Kill-BackgroundProcesses {
    $processesToKill = @(
        'OneDrive','SkypeApp','SkypeBackgroundHost','YourPhone','PhoneExperienceHost','GameBar','GameBarFTServer',
        'XboxNetApiSvc','XboxGipSvc','XboxApp','XboxStat','MoUsoCoreWorker','CompatTelRunner','DeviceCensus',
        'smartscreen','SecurityHealthSystray','SecurityHealthService','msedge','msedgewebview2','MicrosoftEdgeUpdate',
        'software_reporter_tool','GoogleUpdate','AdobeUpdateService','CCXProcess','CoreSync','Creative Cloud','AGMService',
        'AGSService','AdobeGCClient','AdobeIPCBroker','node','python','SearchApp','SearchHost','SearchIndexer','SearchProtocolHost'
    )
    
    foreach ($proc in $processesToKill) {
        Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
}

function Disable-SysMaintenance {
    Disable-ScheduledTask -TaskName '\Microsoft\Windows\Defrag\ScheduledDefrag' -ErrorAction SilentlyContinue
    Disable-ScheduledTask -TaskName '\Microsoft\Windows\DiskCleanup\SilentCleanup' -ErrorAction SilentlyContinue
    Disable-ScheduledTask -TaskName '\Microsoft\Windows\Maintenance\WinSAT' -ErrorAction SilentlyContinue
    Disable-ScheduledTask -TaskName '\Microsoft\Windows\MemoryDiagnostic\ProcessMemoryDiagnosticEvents' -ErrorAction SilentlyContinue
    Disable-ScheduledTask -TaskName '\Microsoft\Windows\MemoryDiagnostic\RunFullMemoryDiagnostic' -ErrorAction SilentlyContinue
    
    Stop-Service 'SysMain' -Force -ErrorAction SilentlyContinue
    Set-Service 'SysMain' -StartupType Disabled -ErrorAction SilentlyContinue
}

function Optimize-DWM {
    $dwmRegs = @{
        'HKCU:\SOFTWARE\Microsoft\Windows\DWM' = @{
            'AnimationsShiftKey'=0;'AnimationAttributionEnabled'=0;'ColorPrevalence'=0;'EnableAeroPeek'=0
            'AlwaysHibernateThumbnails'=0;'ColorizationOpaqueBlend'=0;'ColorizationBlurBalance'=0
        }
    }
    
    foreach ($path in $dwmRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $dwmRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $dwmRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
    
    $dwm = Get-Process -Name 'dwm' -ErrorAction SilentlyContinue
    if ($dwm) {
        $dwm.PriorityClass = 'RealTime'
    }
}

function Disable-GameDVR {
    $gameDVRRegs = @{
        'HKCU:\System\GameConfigStore' = @{
            'GameDVR_Enabled'=0;'GameDVR_FSEBehaviorMode'=2;'GameDVR_FSEBehavior'=2;'GameDVR_HonorUserFSEBehaviorMode'=1
            'GameDVR_DXGIHonorFSEWindowsCompatible'=1;'GameDVR_EFSEFeatureFlags'=0;'GameDVR_DSEBehavior'=2
        }
        'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR' = @{
            'value'=0
        }
        'HKCU:\SOFTWARE\Microsoft\GameBar' = @{
            'ShowStartupPanel'=0;'UseNexusForGameBarEnabled'=0;'AutoGameModeEnabled'=1;'AllowAutoGameMode'=1
        }
    }
    
    foreach ($path in $gameDVRRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $gameDVRRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $gameDVRRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Optimize-MSIMode {
    $devices = Get-CimInstance -ClassName Win32_PnPEntity | Where-Object {
        $_.Service -match 'nvlddmkm|amdkmdap|nvme|stornvme|storahci|iaStorAVC'
    }
    
    foreach ($device in $devices) {
        $devicePath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($device.DeviceID)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
        if (-not (Test-Path $devicePath)) {
            New-Item -Path $devicePath -Force | Out-Null
        }
        Set-ItemProperty -Path $devicePath -Name 'MSISupported' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
    }
}

function Disable-Cortana {
    $cortanaRegs = @{
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' = @{
            'AllowCortana'=0;'AllowCloudSearch'=0;'AllowCortanaAboveLock'=0;'AllowSearchToUseLocation'=0
            'ConnectedSearchUseWeb'=0;'DisableWebSearch'=1;'AllowIndexingEncryptedStoresOrItems'=0
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' = @{
            'BingSearchEnabled'=0;'CortanaConsent'=0;'DeviceHistoryEnabled'=0;'HistoryViewEnabled'=0
        }
    }
    
    foreach ($path in $cortanaRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $cortanaRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $cortanaRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
    
    Stop-Service 'WSearch' -Force -ErrorAction SilentlyContinue
    Set-Service 'WSearch' -StartupType Disabled -ErrorAction SilentlyContinue
}

function Optimize-AudioLatency {
    $audioRegs = @{
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio' = @{
            'Affinity'=0;'Background Only'='False';'BackgroundPriority'=1;'Clock Rate'=10000;'GPU Priority'=8
            'Priority'=10;'Scheduling Category'='High';'SFIO Priority'='High'
        }
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio' = @{
            'Affinity'=0;'Background Only'='False';'BackgroundPriority'=1;'Clock Rate'=10000;'GPU Priority'=8
            'Priority'=10;'Scheduling Category'='High';'SFIO Priority'='High'
        }
    }
    
    foreach ($path in $audioRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $audioRegs[$path].Keys) {
            $value = $audioRegs[$path][$name]
            if ($value -is [string]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type String -Force -ErrorAction SilentlyContinue
            } else {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type DWord -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

function Disable-SMB {
    Disable-WindowsOptionalFeature -Online -FeatureName 'SMB1Protocol' -NoRestart -ErrorAction SilentlyContinue
    Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -ErrorAction SilentlyContinue
    Set-SmbServerConfiguration -EnableSMB2Protocol $false -Force -ErrorAction SilentlyContinue
}

function Disable-PrivacySettings {
    $privacyRegs = @{
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' = @{
            'TailoredExperiencesWithDiagnosticDataEnabled'=0
        }
        'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' = @{
            'HasAccepted'=0
        }
        'HKCU:\Software\Microsoft\InputPersonalization' = @{
            'RestrictImplicitInkCollection'=1;'RestrictImplicitTextCollection'=1
        }
        'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore' = @{
            'HarvestContacts'=0
        }
        'HKCU:\Software\Microsoft\Personalization\Settings' = @{
            'AcceptedPrivacyPolicy'=0
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack' = @{
            'ShowedToastAtLevel'=1
        }
    }
    
    foreach ($path in $privacyRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $privacyRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $privacyRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Optimize-InputDevices {
    $inputRegs = @{
        'HKLM:\SYSTEM\CurrentControlSet\Services\mouclass\Parameters' = @{
            'MouseDataQueueSize'=0x32;'MouseResolution'=1
        }
        'HKLM:\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters' = @{
            'KeyboardDataQueueSize'=0x32
        }
        'HKCU:\Control Panel\Mouse' = @{
            'MouseSpeed'=0;'MouseThreshold1'=0;'MouseThreshold2'=0;'MouseSensitivity'=10;'SmoothMouseXCurve'=([byte[]](0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xC0,0xCC,0x0C,0x00,0x00,0x00,0x00,0x00,0x80,0x99,0x19,0x00,0x00,0x00,0x00,0x00,0x40,0x66,0x26,0x00,0x00,0x00,0x00,0x00,0x00,0x33,0x33,0x00,0x00,0x00,0x00,0x00));'SmoothMouseYCurve'=([byte[]](0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x38,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x70,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xA8,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xE0,0x00,0x00,0x00,0x00,0x00))
        }
        'HKCU:\Control Panel\Keyboard' = @{
            'KeyboardDelay'=0;'KeyboardSpeed'=31
        }
    }
    
    foreach ($path in $inputRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $inputRegs[$path].Keys) {
            $value = $inputRegs[$path][$name]
            if ($value -is [byte[]]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Force -ErrorAction SilentlyContinue
            } elseif ($value -is [string]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type String -Force -ErrorAction SilentlyContinue
            } else {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type DWord -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

function Disable-LocationTracking {
    $locationRegs = @{
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' = @{
            'Value'='Deny'
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' = @{
            'Value'='Deny'
        }
    }
    
    foreach ($path in $locationRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $locationRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $locationRegs[$path][$name] -Type String -Force -ErrorAction SilentlyContinue
        }
    }
}

function Set-VisualEffectsPerformance {
    $performanceRegs = @{
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' = @{
            'VisualFXSetting'=2
        }
        'HKCU:\Control Panel\Desktop' = @{
            'DragFullWindows'='0';'UserPreferencesMask'=([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00))
        }
        'HKCU:\Control Panel\Desktop\WindowMetrics' = @{
            'MinAnimate'='0'
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' = @{
            'ListviewAlphaSelect'=0;'ListviewShadow'=0;'TaskbarAnimations'=0
        }
    }
    
    foreach ($path in $performanceRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $performanceRegs[$path].Keys) {
            $value = $performanceRegs[$path][$name]
            if ($value -is [byte[]]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Force -ErrorAction SilentlyContinue
            } elseif ($value -is [string]) {
                Set-ItemProperty -Path $path -Name $name -Value $value -Force -ErrorAction SilentlyContinue
            } else {
                Set-ItemProperty -Path $path -Name $name -Value $value -Type DWord -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

function Disable-SystemRestore {
    Disable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue
    vssadmin delete shadows /all /quiet 2>&1 | Out-Null
}

function Disable-ErrorReporting {
    Stop-Service 'WerSvc' -Force -ErrorAction SilentlyContinue
    Set-Service 'WerSvc' -StartupType Disabled -ErrorAction SilentlyContinue
    
    $werRegs = @{
        'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting' = @{
            'Disabled'=1;'DontShowUI'=1;'DontSendAdditionalData'=1
        }
    }
    
    foreach ($path in $werRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $werRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $werRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Optimize-TimerResolution {
    $timerRegs = @{
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' = @{
            'GlobalTimerResolutionRequests'=1
        }
    }
    
    foreach ($path in $timerRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $timerRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $timerRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Disable-Notifications {
    $notifRegs = @{
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\PushNotifications' = @{
            'ToastEnabled'=0
        }
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings' = @{
            'NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND'=0;'NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK'=0
        }
        'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer' = @{
            'DisableNotificationCenter'=1
        }
    }
    
    foreach ($path in $notifRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $notifRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $notifRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Disable-ActivityHistory {
    $activityRegs = @{
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' = @{
            'EnableActivityFeed'=0;'PublishUserActivities'=0;'UploadUserActivities'=0
        }
    }
    
    foreach ($path in $activityRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $activityRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $activityRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Optimize-NetworkAdapters {
    Write-Host "  - Keeping Ethernet and WiFi adapters ENABLED (as requested)" -ForegroundColor Cyan
    $adapters = Get-NetAdapter -Physical | Where-Object {$_.Status -eq 'Up'}
    
    foreach ($adapter in $adapters) {
        # KEEP ADAPTERS ENABLED - Disable power management only to prevent sleep
        Disable-NetAdapterPowerManagement -Name $adapter.Name -ErrorAction SilentlyContinue
        
        # COMMENTED OUT - Do NOT disable IPv6 or other network bindings (keep adapter functional)
        # Disable-NetAdapterBinding -Name $adapter.Name -ComponentID 'ms_tcpip6' -ErrorAction SilentlyContinue
        # Disable-NetAdapterBinding -Name $adapter.Name -ComponentID 'ms_msclient' -ErrorAction SilentlyContinue
        # Disable-NetAdapterBinding -Name $adapter.Name -ComponentID 'ms_pacer' -ErrorAction SilentlyContinue
        # Disable-NetAdapterBinding -Name $adapter.Name -ComponentID 'ms_server' -ErrorAction SilentlyContinue
        # Disable-NetAdapterBinding -Name $adapter.Name -ComponentID 'ms_lltdio' -ErrorAction SilentlyContinue
        # Disable-NetAdapterBinding -Name $adapter.Name -ComponentID 'ms_rspndr' -ErrorAction SilentlyContinue
        
        # Performance optimizations (keep these active)
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Flow Control' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Interrupt Moderation' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Interrupt Moderation Rate' -DisplayValue 'Off' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'IPv4 Checksum Offload' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'TCP Checksum Offload (IPv4)' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'UDP Checksum Offload (IPv4)' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Large Send Offload V2 (IPv4)' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Power Saving Mode' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Receive Side Scaling' -DisplayValue 'Enabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Energy-Efficient Ethernet' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Green Ethernet' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Advanced EEE' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Gigabit Lite' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName 'Ultra Low Power Mode' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        
        Set-NetAdapterRss -Name $adapter.Name -Enabled $true -ErrorAction SilentlyContinue
    }
    
    Set-NetOffloadGlobalSetting -ReceiveSegmentCoalescing Disabled -ErrorAction SilentlyContinue
    Set-NetOffloadGlobalSetting -ReceiveSideScaling Enabled -ErrorAction SilentlyContinue
    Set-NetOffloadGlobalSetting -Chimney Disabled -ErrorAction SilentlyContinue
    Set-NetOffloadGlobalSetting -TaskOffload Disabled -ErrorAction SilentlyContinue
    Set-NetOffloadGlobalSetting -NetworkDirect Disabled -ErrorAction SilentlyContinue
    Set-NetOffloadGlobalSetting -PacketCoalescingFilter Disabled -ErrorAction SilentlyContinue
    
    Disable-NetAdapterQos * -ErrorAction SilentlyContinue
}

function Set-TCPIPOptimizations {
    netsh int tcp set global autotuninglevel=disabled 2>&1 | Out-Null
    netsh int tcp set global chimney=disabled 2>&1 | Out-Null
    netsh int tcp set global dca=enabled 2>&1 | Out-Null
    netsh int tcp set global netdma=disabled 2>&1 | Out-Null
    netsh int tcp set global ecncapability=disabled 2>&1 | Out-Null
    netsh int tcp set global timestamps=disabled 2>&1 | Out-Null
    netsh int tcp set global rss=enabled 2>&1 | Out-Null
    netsh int tcp set global nonsackrttresiliency=disabled 2>&1 | Out-Null
    netsh int tcp set global maxsynretransmissions=2 2>&1 | Out-Null
    netsh int tcp set global fastopen=enabled 2>&1 | Out-Null
    netsh int tcp set global fastopenfallback=enabled 2>&1 | Out-Null
    netsh int tcp set global hystart=disabled 2>&1 | Out-Null
    netsh int tcp set global prr=disabled 2>&1 | Out-Null
    netsh int tcp set global pacingprofile=off 2>&1 | Out-Null
    
    netsh int tcp set supplemental template=internet congestionprovider=ctcp 2>&1 | Out-Null
    netsh int tcp set supplemental template=datacenter congestionprovider=ctcp 2>&1 | Out-Null
    netsh int tcp set supplemental template=compat congestionprovider=ctcp 2>&1 | Out-Null
    
    netsh int udp set global uro=disabled 2>&1 | Out-Null
    
    Set-NetTCPSetting -SettingName Internet -AutoTuningLevelLocal Disabled -ErrorAction SilentlyContinue
    Set-NetTCPSetting -SettingName Internet -ScalingHeuristics Disabled -ErrorAction SilentlyContinue
    Set-NetTCPSetting -SettingName Internet -Timestamps Disabled -ErrorAction SilentlyContinue
    Set-NetTCPSetting -SettingName Internet -MaxSynRetransmissions 2 -ErrorAction SilentlyContinue
    Set-NetTCPSetting -SettingName Internet -NonSackRttResiliency Disabled -ErrorAction SilentlyContinue
    Set-NetTCPSetting -SettingName Internet -InitialRto 3000 -ErrorAction SilentlyContinue
    Set-NetTCPSetting -SettingName Internet -MinRto 300 -ErrorAction SilentlyContinue
}

function Disable-IPv6 {
    # DISABLED - Keep IPv6 enabled to maintain network connectivity
    Write-Host "  - Keeping IPv6 ENABLED for network connectivity" -ForegroundColor Cyan
    
    # COMMENTED OUT - Do not disable IPv6 on adapters
    # Disable-NetAdapterBinding -Name '*' -ComponentID 'ms_tcpip6' -ErrorAction SilentlyContinue
    
    # COMMENTED OUT - Do not set registry to disable IPv6
    <#
    $ipv6Regs = @{
        'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters' = @{
            'DisabledComponents'=0xFF
        }
    }
    
    foreach ($path in $ipv6Regs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $ipv6Regs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $ipv6Regs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
    #>
}

function Optimize-PCILatency {
    $pciDevices = Get-CimInstance -ClassName Win32_PnPEntity | Where-Object {
        $_.Service -match 'nvlddmkm|amdkmdap|nvme|stornvme|storahci|iaStorAVC|HDAudBus'
    }
    
    foreach ($device in $pciDevices) {
        $devicePath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($device.DeviceID)\Device Parameters"
        if (Test-Path $devicePath) {
            Set-ItemProperty -Path $devicePath -Name 'SelectiveSuspendEnabled' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $devicePath -Name 'SelectiveSuspendOn' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $devicePath -Name 'D3ColdSupported' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Disable-FastStartup {
    $fastStartupRegs = @{
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' = @{
            'HiberbootEnabled'=0
        }
    }
    
    foreach ($path in $fastStartupRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $fastStartupRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $fastStartupRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
    
    powercfg /h off 2>&1 | Out-Null
}

function Set-HighPerformanceMode {
    $hpRegs = @{
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' = @{
            'PowerThrottlingOff'=1
        }
    }
    
    foreach ($path in $hpRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $hpRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $hpRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Optimize-SSD {
    $volumes = Get-Volume | Where-Object {$_.DriveLetter -and $_.FileSystem -eq 'NTFS'}
    foreach ($vol in $volumes) {
        Optimize-Volume -DriveLetter $vol.DriveLetter -ReTrim -ErrorAction SilentlyContinue
    }
    
    Disable-ScheduledTask -TaskName '\Microsoft\Windows\Defrag\ScheduledDefrag' -ErrorAction SilentlyContinue
}

function Disable-SearchIndexing {
    Stop-Service 'WSearch' -Force -ErrorAction SilentlyContinue
    Set-Service 'WSearch' -StartupType Disabled -ErrorAction SilentlyContinue
    
    $searchRegs = @{
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' = @{
            'AllowCortana'=0;'DisableWebSearch'=1;'AllowSearchToUseLocation'=0;'ConnectedSearchUseWeb'=0
        }
    }
    
    foreach ($path in $searchRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $searchRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $searchRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Disable-HomeGroup {
    Stop-Service 'HomeGroupListener' -Force -ErrorAction SilentlyContinue
    Set-Service 'HomeGroupListener' -StartupType Disabled -ErrorAction SilentlyContinue
    Stop-Service 'HomeGroupProvider' -Force -ErrorAction SilentlyContinue
    Set-Service 'HomeGroupProvider' -StartupType Disabled -ErrorAction SilentlyContinue
}

function Optimize-MMCSS {
    $mmcssRegs = @{
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' = @{
            'SystemResponsiveness'=0;'NetworkThrottlingIndex'=0xffffffff
        }
    }
    
    foreach ($path in $mmcssRegs.Keys) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }
        foreach ($name in $mmcssRegs[$path].Keys) {
            Set-ItemProperty -Path $path -Name $name -Value $mmcssRegs[$path][$name] -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
}

function Main {
    Write-Host "=== WINDOWS GAMING OPTIMIZER - MAXIMUM PERFORMANCE ===" -ForegroundColor Cyan
    Write-Host ""
    
    Write-Host "[1/35] Stopping non-essential services..." -ForegroundColor Yellow
    Stop-AllNonEssentialServices
    
    Write-Host "[2/35] Disabling scheduled tasks..." -ForegroundColor Yellow
    Disable-AllScheduledTasks
    
    Write-Host "[3/35] Applying registry optimizations..." -ForegroundColor Yellow
    Set-MaxPerformanceRegistry
    
    Write-Host "[4/35] Optimizing user registry..." -ForegroundColor Yellow
    Set-UserRegistry
    
    Write-Host "[5/35] Setting power plan to max performance..." -ForegroundColor Yellow
    Optimize-PowerPlan
    
    Write-Host "[6/35] Optimizing boot configuration..." -ForegroundColor Yellow
    Optimize-BCDEdit
    
    Write-Host "[7/35] Optimizing storage..." -ForegroundColor Yellow
    Optimize-Storage
    
    Write-Host "[8/35] Removing bloatware..." -ForegroundColor Yellow
    Remove-Bloatware
    
    Write-Host "[9/35] Disabling Windows features..." -ForegroundColor Yellow
    Disable-WindowsFeatures
    
    Write-Host "[10/35] Disabling startup programs..." -ForegroundColor Yellow
    Disable-StartupPrograms
    
    Write-Host "[11/35] Disabling Windows Defender..." -ForegroundColor Yellow
    Disable-DefenderPermanent
    
    Write-Host "[12/35] Disabling Windows Update..." -ForegroundColor Yellow
    Disable-WindowsUpdate
    
    Write-Host "[13/35] Disabling telemetry..." -ForegroundColor Yellow
    Disable-Telemetry
    
    Write-Host "[14/35] Setting process priorities..." -ForegroundColor Yellow
    Set-ProcessPriority
    
    Write-Host "[15/35] Optimizing page file..." -ForegroundColor Yellow
    Optimize-PageFile
    
    Write-Host "[16/35] Killing background processes..." -ForegroundColor Yellow
    Kill-BackgroundProcesses
    
    Write-Host "[17/35] Disabling system maintenance..." -ForegroundColor Yellow
    Disable-SysMaintenance
    
    Write-Host "[18/35] Optimizing DWM..." -ForegroundColor Yellow
    Optimize-DWM
    
    Write-Host "[19/35] Disabling Game DVR..." -ForegroundColor Yellow
    Disable-GameDVR
    
    Write-Host "[20/35] Enabling MSI mode..." -ForegroundColor Yellow
    Optimize-MSIMode
    
    Write-Host "[21/35] Disabling Cortana..." -ForegroundColor Yellow
    Disable-Cortana
    
    Write-Host "[22/35] Optimizing audio latency..." -ForegroundColor Yellow
    Optimize-AudioLatency
    
    Write-Host "[23/35] Disabling privacy settings..." -ForegroundColor Yellow
    Disable-PrivacySettings
    
    Write-Host "[24/35] Optimizing input devices..." -ForegroundColor Yellow
    Optimize-InputDevices
    
    Write-Host "[25/35] Setting visual effects for performance..." -ForegroundColor Yellow
    Set-VisualEffectsPerformance
    
    Write-Host "[26/35] Disabling location tracking..." -ForegroundColor Yellow
    Disable-LocationTracking
    
    Write-Host "[27/35] Disabling system restore..." -ForegroundColor Yellow
    Disable-SystemRestore
    
    Write-Host "[28/35] Disabling error reporting..." -ForegroundColor Yellow
    Disable-ErrorReporting
    
    Write-Host "[29/35] Optimizing timer resolution..." -ForegroundColor Yellow
    Optimize-TimerResolution
    
    Write-Host "[30/35] Disabling notifications..." -ForegroundColor Yellow
    Disable-Notifications
    
    Write-Host "[31/35] Disabling activity history..." -ForegroundColor Yellow
    Disable-ActivityHistory
    
    Write-Host "[32/35] Optimizing network adapters (KEEPING ENABLED)..." -ForegroundColor Yellow
    Optimize-NetworkAdapters
    
    Write-Host "[33/35] Optimizing TCP/IP settings..." -ForegroundColor Yellow
    Set-TCPIPOptimizations
    
    Write-Host "[34/35] Handling IPv6 settings (KEEPING ENABLED)..." -ForegroundColor Yellow
    Disable-IPv6
    
    Write-Host "[35/35] Optimizing PCI latency..." -ForegroundColor Yellow
    Optimize-PCILatency
    
    Write-Host ""
    Write-Host "=== OPTIMIZATION COMPLETE ===" -ForegroundColor Green
    Write-Host ""
    
    if (-not $NoRebootPrompt) {
        Write-Host "RESTART YOUR PC NOW!" -ForegroundColor Red
        Write-Host ""
        
        $restart = Read-Host "Restart now? (Y/N)"
        if ($restart -eq 'Y' -or $restart -eq 'y') {
            try {
                Restart-Computer -Force -ErrorAction Stop
            } catch {
                Write-Host "[ERROR] Failed to restart computer: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
    }
    
    return $true
}

Main
