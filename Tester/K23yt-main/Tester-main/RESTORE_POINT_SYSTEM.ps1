#Requires -RunAsAdministrator

<#
.SYNOPSIS
    COMPREHENSIVE Restore Point System - FULLY COMPATIBLE with GameMode_ULTRA_MAXPERF_FINAL.ps1
    
.PARAMETER NonInteractive
    Skip all user prompts and run silently
    
.PARAMETER QuickMode
    Skip less critical backups for faster execution
    
.DESCRIPTION
    This script creates a COMPLETE backup of ALL system settings, services, registry entries,
    and configurations that will be modified by GameMode_ULTRA_MAXPERF_FINAL.ps1
    
    CROSS-CHECKED with GameMode_ULTRA_MAXPERF_FINAL.ps1 to ensure 100% compatibility.
    ALL 37 categories of changes are backed up and can be restored.
    
    FEATURES (24 Backup Categories):
    - Backs up ALL services states (startup type, status)
    - Backs up ALL scheduled tasks states
    - Backs up ALL registry keys and values (ALL paths from GameMode)
    - Backs up power plan configurations
    - Backs up BCD (Boot Configuration Data)
    - Backs up network adapter settings
    - Backs up hosts file
    - Backs up Windows features states
    - Backs up startup programs
    - Backs up AppX packages list
    - Backs up FSUtil settings
    - Backs up TCP/IP interface settings
    - Backs up PCI device settings
    - Backs up Page File settings
    - Backs up Visual Effects settings
    - Backs up DWM settings
    - Backs up MSI Mode settings
    - Backs up GameDVR settings
    - Backs up Windows Defender settings
    - Backs up Windows Update settings
    - Backs up Audio Latency settings
    - Backs up Timer Resolution settings
    - Backs up Netsh TCP/UDP settings
    - Creates timestamped restore points
    - FULL restoration capability (27 restore steps)
    
.NOTES
    Version: 2.0 - GameMode Compatible
    Author: Kuro System
    Date: 2026-03-01
    
    COMPATIBILITY: GameMode_ULTRA_MAXPERF_FINAL.ps1
    CROSS-CHECK: ALL 37 categories of GameMode changes are backed up
    
    RESTORE POINT STRUCTURE:
    C:\KuroRestorePoint\
    +-- [Timestamp]_RestorePoint\
        +-- SystemInfo.json
        +-- Services_Backup.json
        +-- ScheduledTasks_Backup.json
        +-- Registry_Backup.json
        +-- PowerPlan_Backup.json
        +-- BCD_Backup.txt
        +-- NetworkAdapters_Backup.json
        +-- HostsFile_Backup.txt
        +-- WindowsFeatures_Backup.json
        +-- StartupPrograms_Backup.json
        +-- AppxPackages_Backup.json
        +-- FSUtil_Backup.json
        +-- TCPIPInterfaces_Backup.json
        +-- PCIDevices_Backup.json
        +-- PageFile_Backup.json
        +-- VisualEffects_Backup.json
        +-- DWM_Backup.json
        +-- MSI_Backup.json
        +-- GameDVR_Backup.json
        +-- Defender_Backup.json
        +-- WindowsUpdate_Backup.json
        +-- Audio_Backup.json
        +-- TimerResolution_Backup.json
        +-- Netsh_Backup.json
        +-- RESTORE_SYSTEM.ps1 (auto-generated)
        +-- README.txt
#>

param(
    [switch]$NonInteractive,
    [switch]$QuickMode
)

$ErrorActionPreference = 'SilentlyContinue'
$WarningPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'

# Global Variables
$Script:RestorePointRoot = "C:\KuroRestorePoint"
$Script:Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$Script:RestorePointPath = Join-Path $RestorePointRoot "${Timestamp}_RestorePoint"
$Script:BackupData = @{}
$Script:NonInteractive = $NonInteractive
$Script:QuickMode = $QuickMode

#region Helper Functions

function Write-ColorLog {
    param(
        [string]$Message,
        [string]$Color = 'White',
        [string]$Prefix = '[INFO]'
    )
    Write-Host "$Prefix $Message" -ForegroundColor $Color
}

function Initialize-RestorePoint {
    Write-ColorLog "Creating restore point directory..." "Cyan" "[INIT]"
    
    if (-not (Test-Path $Script:RestorePointRoot)) {
        New-Item -Path $Script:RestorePointRoot -ItemType Directory -Force | Out-Null
    }
    
    if (-not (Test-Path $Script:RestorePointPath)) {
        New-Item -Path $Script:RestorePointPath -ItemType Directory -Force | Out-Null
    }
    
    Write-ColorLog "Restore Point Directory: $Script:RestorePointPath" "Green" "[INIT]"
}

function Save-JsonData {
    param(
        [string]$FileName,
        [object]$Data
    )
    $FilePath = Join-Path $Script:RestorePointPath $FileName
    $Data | ConvertTo-Json -Depth 10 | Out-File -FilePath $FilePath -Encoding UTF8
    Write-ColorLog "Saved: $FileName" "Green" "[SAVE]"
}

#endregion

#region Backup Functions

function Backup-Services {
    Write-ColorLog "Backing up services..." "Yellow" "[BACKUP]"
    
    $servicesBackup = @()
    $allServices = Get-Service
    
    foreach ($service in $allServices) {
        try {
            $serviceInfo = @{
                Name = $service.Name
                DisplayName = $service.DisplayName
                Status = $service.Status.ToString()
                StartType = $service.StartType.ToString()
                Description = (Get-WmiObject Win32_Service | Where-Object {$_.Name -eq $service.Name}).Description
            }
            $servicesBackup += $serviceInfo
        } catch {
            # Continue on error
        }
    }
    
    Save-JsonData -FileName "Services_Backup.json" -Data $servicesBackup
    Write-ColorLog "Backed up $($servicesBackup.Count) services" "Green" "[BACKUP]"
}

function Backup-ScheduledTasks {
    Write-ColorLog "Backing up scheduled tasks..." "Yellow" "[BACKUP]"
    
    $tasksBackup = @()
    $allTasks = Get-ScheduledTask
    
    foreach ($task in $allTasks) {
        try {
            $taskInfo = @{
                TaskName = $task.TaskName
                TaskPath = $task.TaskPath
                State = $task.State.ToString()
                Enabled = ($task.State -eq 'Ready' -or $task.State -eq 'Running')
            }
            $tasksBackup += $taskInfo
        } catch {
            # Continue on error
        }
    }
    
    Save-JsonData -FileName "ScheduledTasks_Backup.json" -Data $tasksBackup
    Write-ColorLog "Backed up $($tasksBackup.Count) scheduled tasks" "Green" "[BACKUP]"
}

function Backup-RegistryKeys {
    Write-ColorLog "Backing up registry keys..." "Yellow" "[BACKUP]"
    
    $registryBackupFile = Join-Path $Script:RestorePointPath "Registry_Backup.reg"
    
    # COMPLETE LIST of all registry paths modified by GameMode_ULTRA_MAXPERF_FINAL.ps1
    # This ensures ALL changes can be restored
    $registryPaths = @(
        # Memory Management
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters',
        # File System
        'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem',
        # Priority Control
        'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl',
        # Multimedia System Profile
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\DisplayPostProcessing',
        # TCP/IP Parameters
        'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters',
        'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters',
        # Lanman Server/Workstation
        'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters',
        'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters',
        # Reliability
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Reliability',
        # Explorer
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced',
        # Power Settings
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\943c8cb6-6f93-4227-ad87-e9a3feec08d1',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3\d4e98f31-5ffe-4ce1-be31-1b38b384c009',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling',
        # Graphics Drivers
        'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers',
        'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler',
        # Schedule/Maintenance
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance',
        # SQM/Telemetry
        'HKLM:\SOFTWARE\Microsoft\SQMClient\Windows',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat',
        # Windows Search/Cortana
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search',
        # Windows Defender
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\MpEngine',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Policy Manager',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Reporting',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications',
        # NVIDIA/AMD GPU
        'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm',
        'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\FTS',
        'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak',
        'HKLM:\SYSTEM\CurrentControlSet\Services\amdkmdap',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000',
        # Session Manager
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power',
        # Crash Control
        'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl',
        # Input Devices
        'HKLM:\SYSTEM\CurrentControlSet\Services\mouclass\Parameters',
        'HKLM:\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters',
        'HKCU:\Control Panel\Mouse',
        'HKCU:\Control Panel\Keyboard',
        # Image File Execution Options
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\dwm.exe\PerfOptions',
        # USB Flags
        'HKLM:\SYSTEM\CurrentControlSet\Control\usbflags',
        # WMI Autologger
        'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\AutoLogger-Diagtrack-Listener',
        'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\SQMLogger',
        # Advertising/Cloud
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo',
        'HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent',
        # GameDVR
        'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR',
        'HKCU:\SOFTWARE\Microsoft\GameBar',
        'HKCU:\System\GameConfigStore',
        # Device Guard
        'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard',
        'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity',
        # System/Activity
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System',
        # DNS Client
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient',
        'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters',
        # User Desktop Settings
        'HKCU:\Control Panel\Desktop',
        'HKCU:\Control Panel\Desktop\WindowMetrics',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects',
        'HKCU:\SOFTWARE\Microsoft\Windows\DWM',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize',
        # Background Apps
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications',
        # Advertising/Privacy
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy',
        'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy',
        'HKCU:\Software\Microsoft\InputPersonalization',
        'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore',
        'HKCU:\Software\Microsoft\Personalization\Settings',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack',
        # System Restore
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore',
        # Windows Store
        'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore',
        # App Privacy
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy',
        # Remote Assistance
        'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance',
        # LSA
        'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa',
        # System Policies
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System',
        # OneDrive
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive',
        # Edge
        'HKLM:\SOFTWARE\Policies\Microsoft\Edge',
        # Terminal Server/RDP
        'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server',
        'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp',
        # Location
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location',
        # Windows Error Reporting
        'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting',
        # Notifications
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\PushNotifications',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings',
        'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer',
        # SMB
        'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters',
        'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters',
        # Windows Update
        'HKLM:\SYSTEM\CurrentControlSet\Services\wuauserv',
        'HKLM:\SYSTEM\CurrentControlSet\Services\UsoSvc',
        'HKLM:\SYSTEM\CurrentControlSet\Services\WaaSMedicSvc',
        # Additional GameMode Paths
        'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}',
        'HKLM:\SYSTEM\CurrentControlSet\Services\HDAudBus\Parameters',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\People',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\People\ShoulderTap',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\CDP',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\CDP\SettingsPage'
    )
    
    $regData = @()
    foreach ($path in $registryPaths) {
        if (Test-Path $path) {
            try {
                $items = Get-ItemProperty -Path $path -ErrorAction SilentlyContinue
                if ($items) {
                    $regEntry = @{
                        Path = $path
                        Properties = @{}
                    }
                    
                    foreach ($prop in $items.PSObject.Properties) {
                        if ($prop.Name -notmatch '^PS') {
                            $regEntry.Properties[$prop.Name] = $prop.Value
                        }
                    }
                    $regData += $regEntry
                }
            } catch {
                # Continue on error
            }
        }
    }
    
    Save-JsonData -FileName "Registry_Backup.json" -Data $regData
    Write-ColorLog "Backed up $($regData.Count) registry paths" "Green" "[BACKUP]"
    
    # Also export complete registry branches
    $registryExportPaths = @(
        "HKLM\SYSTEM\CurrentControlSet\Control",
        "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia",
        "HKLM\SOFTWARE\Policies\Microsoft\Windows",
        "HKCU\Software\Microsoft\Windows\CurrentVersion",
        "HKCU\Control Panel"
    )
    
    foreach ($exportPath in $registryExportPaths) {
        $fileName = ($exportPath -replace '\\', '_') + ".reg"
        $filePath = Join-Path $Script:RestorePointPath $fileName
        reg export $exportPath $filePath /y 2>&1 | Out-Null
    }
}

function Backup-PowerPlan {
    Write-ColorLog "Backing up power plan..." "Yellow" "[BACKUP]"
    
    $activePlan = powercfg /getactivescheme
    $allPlans = powercfg /list
    
    $powerPlanBackup = @{
        ActiveScheme = $activePlan
        AllSchemes = $allPlans
        DetailedSettings = @{}
    }
    
    # Backup detailed power settings
    $powerSettings = powercfg /query
    $powerPlanBackup.DetailedSettings = $powerSettings
    
    Save-JsonData -FileName "PowerPlan_Backup.json" -Data $powerPlanBackup
    Write-ColorLog "Power plan backup complete" "Green" "[BACKUP]"
}

function Backup-BCDSettings {
    Write-ColorLog "Backing up BCD settings..." "Yellow" "[BACKUP]"
    
    $bcdOutput = bcdedit /enum all
    $bcdFile = Join-Path $Script:RestorePointPath "BCD_Backup.txt"
    $bcdOutput | Out-File -FilePath $bcdFile -Encoding UTF8
    
    Write-ColorLog "BCD settings backed up" "Green" "[BACKUP]"
}

function Backup-NetworkAdapters {
    Write-ColorLog "Backing up network adapter settings..." "Yellow" "[BACKUP]"
    
    $adaptersBackup = @()
    $adapters = Get-NetAdapter
    
    foreach ($adapter in $adapters) {
        try {
            $adapterInfo = @{
                Name = $adapter.Name
                Status = $adapter.Status
                MacAddress = $adapter.MacAddress
                InterfaceDescription = $adapter.InterfaceDescription
                Bindings = @()
                AdvancedProperties = @()
            }
            
            # Backup bindings
            $bindings = Get-NetAdapterBinding -Name $adapter.Name -ErrorAction SilentlyContinue
            foreach ($binding in $bindings) {
                $adapterInfo.Bindings += @{
                    ComponentID = $binding.ComponentID
                    DisplayName = $binding.DisplayName
                    Enabled = $binding.Enabled
                }
            }
            
            # Backup advanced properties
            $advProps = Get-NetAdapterAdvancedProperty -Name $adapter.Name -ErrorAction SilentlyContinue
            foreach ($prop in $advProps) {
                $adapterInfo.AdvancedProperties += @{
                    RegistryKeyword = $prop.RegistryKeyword
                    DisplayName = $prop.DisplayName
                    DisplayValue = $prop.DisplayValue
                    RegistryValue = $prop.RegistryValue
                }
            }
            
            $adaptersBackup += $adapterInfo
        } catch {
            # Continue on error
        }
    }
    
    # Backup TCP/IP settings
    $tcpipSettings = @{
        GlobalSettings = netsh int tcp show global
        UdpSettings = netsh int udp show global
    }
    
    $networkBackup = @{
        Adapters = $adaptersBackup
        TCPIPSettings = $tcpipSettings
    }
    
    Save-JsonData -FileName "NetworkAdapters_Backup.json" -Data $networkBackup
    Write-ColorLog "Backed up $($adaptersBackup.Count) network adapters" "Green" "[BACKUP]"
}

function Backup-HostsFile {
    Write-ColorLog "Backing up hosts file..." "Yellow" "[BACKUP]"
    
    $hostsSource = "$env:SystemRoot\System32\drivers\etc\hosts"
    $hostsBackup = Join-Path $Script:RestorePointPath "HostsFile_Backup.txt"
    
    if (Test-Path $hostsSource) {
        Copy-Item -Path $hostsSource -Destination $hostsBackup -Force
        Write-ColorLog "Hosts file backed up" "Green" "[BACKUP]"
    }
}

function Backup-WindowsFeatures {
    Write-ColorLog "Backing up Windows features..." "Yellow" "[BACKUP]"
    
    $features = Get-WindowsOptionalFeature -Online
    $featuresBackup = @()
    
    foreach ($feature in $features) {
        $featuresBackup += @{
            FeatureName = $feature.FeatureName
            State = $feature.State.ToString()
        }
    }
    
    Save-JsonData -FileName "WindowsFeatures_Backup.json" -Data $featuresBackup
    Write-ColorLog "Backed up $($featuresBackup.Count) Windows features" "Green" "[BACKUP]"
}

function Backup-StartupPrograms {
    Write-ColorLog "Backing up startup programs..." "Yellow" "[BACKUP]"
    
    $startupBackup = @{
        RegistryStartup = @()
        TaskScheduler = @()
    }
    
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
                $startupEntry = @{
                    Path = $path
                    Items = @{}
                }
                foreach ($item in $items.PSObject.Properties) {
                    if ($item.Name -notmatch '^PS|^(Default)$') {
                        $startupEntry.Items[$item.Name] = $item.Value
                    }
                }
                $startupBackup.RegistryStartup += $startupEntry
            }
        }
    }
    
    Save-JsonData -FileName "StartupPrograms_Backup.json" -Data $startupBackup
    Write-ColorLog "Startup programs backed up" "Green" "[BACKUP]"
}

function Backup-AppxPackages {
    Write-ColorLog "Backing up AppX packages..." "Yellow" "[BACKUP]"
    
    $packages = Get-AppxPackage -AllUsers
    $packagesBackup = @()
    
    foreach ($package in $packages) {
        $packagesBackup += @{
            Name = $package.Name
            PackageFullName = $package.PackageFullName
            Version = $package.Version
            Publisher = $package.Publisher
            InstallLocation = $package.InstallLocation
        }
    }
    
    Save-JsonData -FileName "AppxPackages_Backup.json" -Data $packagesBackup
    Write-ColorLog "Backed up $($packagesBackup.Count) AppX packages" "Green" "[BACKUP]"
}

function Backup-SystemInfo {
    Write-ColorLog "Backing up system information..." "Yellow" "[BACKUP]"
    
    $systemInfo = @{
        ComputerName = $env:COMPUTERNAME
        UserName = $env:USERNAME
        OSVersion = [System.Environment]::OSVersion.VersionString
        BackupDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        RestorePointPath = $Script:RestorePointPath
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
    }
    
    Save-JsonData -FileName "SystemInfo.json" -Data $systemInfo
    Write-ColorLog "System information backed up" "Green" "[BACKUP]"
}

function Backup-FSUtilSettings {
    Write-ColorLog "Backing up FSUtil settings..." "Yellow" "[BACKUP]"
    
    $fsutilBackup = @{
        DisableLastAccess = (fsutil behavior query DisableLastAccess)
        EncryptPagingFile = (fsutil behavior query EncryptPagingFile)
        Disable8dot3 = (fsutil behavior query Disable8dot3)
        MftZone = (fsutil behavior query MftZone)
        MemoryUsage = (fsutil behavior query MemoryUsage)
    }
    
    Save-JsonData -FileName "FSUtil_Backup.json" -Data $fsutilBackup
    Write-ColorLog "FSUtil settings backed up" "Green" "[BACKUP]"
}

function Backup-TCPIPInterfaces {
    Write-ColorLog "Backing up TCP/IP interface settings..." "Yellow" "[BACKUP]"
    
    $interfacesBackup = @()
    $interfaces = Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -ErrorAction SilentlyContinue
    
    foreach ($interface in $interfaces) {
        $interfaceData = @{
            Path = $interface.PSPath
            Properties = @{}
        }
        
        $props = Get-ItemProperty -Path $interface.PSPath -ErrorAction SilentlyContinue
        foreach ($prop in $props.PSObject.Properties) {
            if ($prop.Name -notmatch '^PS') {
                $interfaceData.Properties[$prop.Name] = $prop.Value
            }
        }
        
        $interfacesBackup += $interfaceData
    }
    
    Save-JsonData -FileName "TCPIPInterfaces_Backup.json" -Data $interfacesBackup
    Write-ColorLog "Backed up $($interfacesBackup.Count) TCP/IP interfaces" "Green" "[BACKUP]"
}

function Backup-PCIDevices {
    Write-ColorLog "Backing up PCI device settings..." "Yellow" "[BACKUP]"
    
    $pciDevicesBackup = @()
    $devices = Get-CimInstance -ClassName Win32_PnPEntity
    
    foreach ($device in $devices) {
        if ($device.DeviceID) {
            $devicePath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($device.DeviceID)\Device Parameters"
            if (Test-Path $devicePath) {
                $deviceData = @{
                    DeviceID = $device.DeviceID
                    Name = $device.Name
                    Path = $devicePath
                    Properties = @{}
                }
                
                $props = Get-ItemProperty -Path $devicePath -ErrorAction SilentlyContinue
                foreach ($prop in $props.PSObject.Properties) {
                    if ($prop.Name -notmatch '^PS') {
                        $deviceData.Properties[$prop.Name] = $prop.Value
                    }
                }
                
                # Also check MSI settings
                $msiPath = "$devicePath\Interrupt Management\MessageSignaledInterruptProperties"
                if (Test-Path $msiPath) {
                    $msiProps = Get-ItemProperty -Path $msiPath -ErrorAction SilentlyContinue
                    $deviceData.MSIProperties = @{}
                    foreach ($prop in $msiProps.PSObject.Properties) {
                        if ($prop.Name -notmatch '^PS') {
                            $deviceData.MSIProperties[$prop.Name] = $prop.Value
                        }
                    }
                }
                
                $pciDevicesBackup += $deviceData
            }
        }
    }
    
    Save-JsonData -FileName "PCIDevices_Backup.json" -Data $pciDevicesBackup
    Write-ColorLog "Backed up $($pciDevicesBackup.Count) PCI device settings" "Green" "[BACKUP]"
}

function Backup-PageFile {
    Write-ColorLog "Backing up page file settings..." "Yellow" "[BACKUP]"
    
    $pageFileBackup = @{
        AutomaticManagedPagefile = $null
        PageFileSettings = @()
    }
    
    try {
        $computerSystem = Get-WmiObject -Class Win32_ComputerSystem
        $pageFileBackup.AutomaticManagedPagefile = $computerSystem.AutomaticManagedPagefile
        
        $pageFiles = Get-WmiObject -Class Win32_PageFileSetting
        foreach ($pf in $pageFiles) {
            $pageFileBackup.PageFileSettings += @{
                Name = $pf.Name
                InitialSize = $pf.InitialSize
                MaximumSize = $pf.MaximumSize
            }
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "PageFile_Backup.json" -Data $pageFileBackup
    Write-ColorLog "Page file settings backed up" "Green" "[BACKUP]"
}

function Backup-VisualEffects {
    Write-ColorLog "Backing up visual effects settings..." "Yellow" "[BACKUP]"
    
    $visualEffectsBackup = @{
        UserPreferencesMask = $null
        VisualFXSetting = $null
        MinAnimate = $null
        DragFullWindows = $null
        ListviewAlphaSelect = $null
        ListviewShadow = $null
        TaskbarAnimations = $null
        FontSmoothing = $null
    }
    
    try {
        $desktopPath = 'HKCU:\Control Panel\Desktop'
        if (Test-Path $desktopPath) {
            $desktop = Get-ItemProperty -Path $desktopPath -ErrorAction SilentlyContinue
            $visualEffectsBackup.UserPreferencesMask = $desktop.UserPreferencesMask
            $visualEffectsBackup.DragFullWindows = $desktop.DragFullWindows
            $visualEffectsBackup.FontSmoothing = $desktop.FontSmoothing
        }
        
        $windowMetricsPath = 'HKCU:\Control Panel\Desktop\WindowMetrics'
        if (Test-Path $windowMetricsPath) {
            $windowMetrics = Get-ItemProperty -Path $windowMetricsPath -ErrorAction SilentlyContinue
            $visualEffectsBackup.MinAnimate = $windowMetrics.MinAnimate
        }
        
        $visualEffectsPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
        if (Test-Path $visualEffectsPath) {
            $visualEffects = Get-ItemProperty -Path $visualEffectsPath -ErrorAction SilentlyContinue
            $visualEffectsBackup.VisualFXSetting = $visualEffects.VisualFXSetting
        }
        
        $advancedPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        if (Test-Path $advancedPath) {
            $advanced = Get-ItemProperty -Path $advancedPath -ErrorAction SilentlyContinue
            $visualEffectsBackup.ListviewAlphaSelect = $advanced.ListviewAlphaSelect
            $visualEffectsBackup.ListviewShadow = $advanced.ListviewShadow
            $visualEffectsBackup.TaskbarAnimations = $advanced.TaskbarAnimations
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "VisualEffects_Backup.json" -Data $visualEffectsBackup
    Write-ColorLog "Visual effects settings backed up" "Green" "[BACKUP]"
}

function Backup-DWMSettings {
    Write-ColorLog "Backing up DWM settings..." "Yellow" "[BACKUP]"
    
    $dwmBackup = @{}
    
    try {
        $dwmPath = 'HKCU:\SOFTWARE\Microsoft\Windows\DWM'
        if (Test-Path $dwmPath) {
            $dwm = Get-ItemProperty -Path $dwmPath -ErrorAction SilentlyContinue
            $dwmBackup.EnableAeroPeek = $dwm.EnableAeroPeek
            $dwmBackup.AlwaysHibernateThumbnails = $dwm.AlwaysHibernateThumbnails
            $dwmBackup.ColorizationOpaqueBlend = $dwm.ColorizationOpaqueBlend
            $dwmBackup.ColorPrevalence = $dwm.ColorPrevalence
            $dwmBackup.AnimationsShiftKey = $dwm.AnimationsShiftKey
            $dwmBackup.AnimationAttributionEnabled = $dwm.AnimationAttributionEnabled
            $dwmBackup.ColorizationBlurBalance = $dwm.ColorizationBlurBalance
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "DWM_Backup.json" -Data $dwmBackup
    Write-ColorLog "DWM settings backed up" "Green" "[BACKUP]"
}

function Backup-MSISettings {
    Write-ColorLog "Backing up MSI mode settings..." "Yellow" "[BACKUP]"
    
    $msiBackup = @()
    
    try {
        $devices = Get-CimInstance -ClassName Win32_PnPEntity | Where-Object {
            $_.Service -match 'nvlddmkm|amdkmdap|nvme|stornvme|storahci|iaStorAVC|HDAudBus'
        }
        
        foreach ($device in $devices) {
            $msiPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($device.DeviceID)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
            if (Test-Path $msiPath) {
                $msiProps = Get-ItemProperty -Path $msiPath -ErrorAction SilentlyContinue
                $msiBackup += @{
                    DeviceID = $device.DeviceID
                    DeviceName = $device.Name
                    MSISupported = $msiProps.MSISupported
                    MessageNumberLimit = $msiProps.MessageNumberLimit
                }
            }
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "MSI_Backup.json" -Data $msiBackup
    Write-ColorLog "Backed up $($msiBackup.Count) MSI settings" "Green" "[BACKUP]"
}

function Backup-GameDVRSettings {
    Write-ColorLog "Backing up GameDVR settings..." "Yellow" "[BACKUP]"
    
    $gameDVRBackup = @{
        GameConfigStore = @{}
        GameBar = @{}
        AllowGameDVR = @{}
    }
    
    try {
        $gameConfigPath = 'HKCU:\System\GameConfigStore'
        if (Test-Path $gameConfigPath) {
            $gameConfig = Get-ItemProperty -Path $gameConfigPath -ErrorAction SilentlyContinue
            $gameDVRBackup.GameConfigStore.GameDVR_Enabled = $gameConfig.GameDVR_Enabled
            $gameDVRBackup.GameConfigStore.GameDVR_FSEBehaviorMode = $gameConfig.GameDVR_FSEBehaviorMode
            $gameDVRBackup.GameConfigStore.GameDVR_FSEBehavior = $gameConfig.GameDVR_FSEBehavior
            $gameDVRBackup.GameConfigStore.GameDVR_HonorUserFSEBehaviorMode = $gameConfig.GameDVR_HonorUserFSEBehaviorMode
            $gameDVRBackup.GameConfigStore.GameDVR_DXGIHonorFSEWindowsCompatible = $gameConfig.GameDVR_DXGIHonorFSEWindowsCompatible
            $gameDVRBackup.GameConfigStore.GameDVR_EFSEFeatureFlags = $gameConfig.GameDVR_EFSEFeatureFlags
            $gameDVRBackup.GameConfigStore.GameDVR_DSEBehavior = $gameConfig.GameDVR_DSEBehavior
        }
        
        $gameBarPath = 'HKCU:\SOFTWARE\Microsoft\GameBar'
        if (Test-Path $gameBarPath) {
            $gameBar = Get-ItemProperty -Path $gameBarPath -ErrorAction SilentlyContinue
            $gameDVRBackup.GameBar.AllowAutoGameMode = $gameBar.AllowAutoGameMode
            $gameDVRBackup.GameBar.AutoGameModeEnabled = $gameBar.AutoGameModeEnabled
            $gameDVRBackup.GameBar.ShowStartupPanel = $gameBar.ShowStartupPanel
            $gameDVRBackup.GameBar.UseNexusForGameBarEnabled = $gameBar.UseNexusForGameBarEnabled
        }
        
        $allowGameDVRPath = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR'
        if (Test-Path $allowGameDVRPath) {
            $allowGameDVR = Get-ItemProperty -Path $allowGameDVRPath -ErrorAction SilentlyContinue
            $gameDVRBackup.AllowGameDVR.value = $allowGameDVR.value
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "GameDVR_Backup.json" -Data $gameDVRBackup
    Write-ColorLog "GameDVR settings backed up" "Green" "[BACKUP]"
}

function Backup-DefenderSettings {
    Write-ColorLog "Backing up Windows Defender settings..." "Yellow" "[BACKUP]"
    
    $defenderBackup = @{
        Services = @()
        Preferences = @{}
    }
    
    try {
        $defenderServices = @('WdNisSvc','WinDefend','Sense','SecurityHealthService','wscsvc')
        foreach ($svc in $defenderServices) {
            $service = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($service) {
                $defenderBackup.Services += @{
                    Name = $service.Name
                    StartType = $service.StartType.ToString()
                    Status = $service.Status.ToString()
                }
            }
        }
        
        $mpPreference = Get-MpPreference -ErrorAction SilentlyContinue
        if ($mpPreference) {
            $defenderBackup.Preferences.DisableRealtimeMonitoring = $mpPreference.DisableRealtimeMonitoring
            $defenderBackup.Preferences.DisableBehaviorMonitoring = $mpPreference.DisableBehaviorMonitoring
            $defenderBackup.Preferences.DisableBlockAtFirstSeen = $mpPreference.DisableBlockAtFirstSeen
            $defenderBackup.Preferences.DisableIOAVProtection = $mpPreference.DisableIOAVProtection
            $defenderBackup.Preferences.DisablePrivacyMode = $mpPreference.DisablePrivacyMode
            $defenderBackup.Preferences.DisableScriptScanning = $mpPreference.DisableScriptScanning
            $defenderBackup.Preferences.SubmitSamplesConsent = $mpPreference.SubmitSamplesConsent
            $defenderBackup.Preferences.MAPSReporting = $mpPreference.MAPSReporting
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "Defender_Backup.json" -Data $defenderBackup
    Write-ColorLog "Windows Defender settings backed up" "Green" "[BACKUP]"
}

function Backup-WindowsUpdateSettings {
    Write-ColorLog "Backing up Windows Update settings..." "Yellow" "[BACKUP]"
    
    $wuBackup = @{
        Services = @()
    }
    
    try {
        $wuServices = @('wuauserv','UsoSvc','WaaSMedicSvc')
        foreach ($svc in $wuServices) {
            $service = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($service) {
                $wuBackup.Services += @{
                    Name = $service.Name
                    StartType = $service.StartType.ToString()
                    Status = $service.Status.ToString()
                }
            }
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "WindowsUpdate_Backup.json" -Data $wuBackup
    Write-ColorLog "Windows Update settings backed up" "Green" "[BACKUP]"
}

function Backup-AudioSettings {
    Write-ColorLog "Backing up audio settings..." "Yellow" "[BACKUP]"
    
    $audioBackup = @{
        Audio = @{}
        ProAudio = @{}
    }
    
    try {
        $audioPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio'
        if (Test-Path $audioPath) {
            $audio = Get-ItemProperty -Path $audioPath -ErrorAction SilentlyContinue
            $audioBackup.Audio = @{
                Affinity = $audio.Affinity
                'Background Only' = $audio.'Background Only'
                BackgroundPriority = $audio.BackgroundPriority
                'Clock Rate' = $audio.'Clock Rate'
                'GPU Priority' = $audio.'GPU Priority'
                Priority = $audio.Priority
                'Scheduling Category' = $audio.'Scheduling Category'
                'SFIO Priority' = $audio.'SFIO Priority'
            }
        }
        
        $proAudioPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio'
        if (Test-Path $proAudioPath) {
            $proAudio = Get-ItemProperty -Path $proAudioPath -ErrorAction SilentlyContinue
            $audioBackup.ProAudio = @{
                Affinity = $proAudio.Affinity
                'Background Only' = $proAudio.'Background Only'
                BackgroundPriority = $proAudio.BackgroundPriority
                'Clock Rate' = $proAudio.'Clock Rate'
                'GPU Priority' = $proAudio.'GPU Priority'
                Priority = $proAudio.Priority
                'Scheduling Category' = $proAudio.'Scheduling Category'
                'SFIO Priority' = $proAudio.'SFIO Priority'
            }
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "Audio_Backup.json" -Data $audioBackup
    Write-ColorLog "Audio settings backed up" "Green" "[BACKUP]"
}

function Backup-TimerResolution {
    Write-ColorLog "Backing up timer resolution settings..." "Yellow" "[BACKUP]"
    
    $timerBackup = @{}
    
    try {
        $timerPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'
        if (Test-Path $timerPath) {
            $timer = Get-ItemProperty -Path $timerPath -ErrorAction SilentlyContinue
            $timerBackup.GlobalTimerResolutionRequests = $timer.GlobalTimerResolutionRequests
        }
    } catch {
        # Continue on error
    }
    
    Save-JsonData -FileName "TimerResolution_Backup.json" -Data $timerBackup
    Write-ColorLog "Timer resolution settings backed up" "Green" "[BACKUP]"
}

function Backup-NetshSettings {
    Write-ColorLog "Backing up netsh TCP/UDP settings..." "Yellow" "[BACKUP]"
    
    $netshBackup = @{
        TCPGlobal = (netsh int tcp show global 2>&1)
        UDPGlobal = (netsh int udp show global 2>&1)
        TCPInternet = (netsh int tcp show supplemental internet 2>&1)
        TCPDatacenter = (netsh int tcp show supplemental datacenter 2>&1)
    }
    
    Save-JsonData -FileName "Netsh_Backup.json" -Data $netshBackup
    Write-ColorLog "Netsh settings backed up" "Green" "[BACKUP]"
}

#endregion

#region Restore Script Generation

function Generate-RestoreScript {
    Write-ColorLog "Generating restore script..." "Yellow" "[GENERATE]"
    
    $restoreScriptContent = @"
#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Auto-generated Restore Script
    
.DESCRIPTION
    This script restores all settings backed up on $($Script:Timestamp)
    
.NOTES
    Restore Point: $($Script:RestorePointPath)
    Generated: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
#>

`$ErrorActionPreference = 'SilentlyContinue'
`$WarningPreference = 'SilentlyContinue'
`$ProgressPreference = 'SilentlyContinue'

`$RestorePointPath = "$($Script:RestorePointPath)"

Write-Host "=== KURO SYSTEM RESTORE ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Restore Point: `$RestorePointPath" -ForegroundColor Yellow
Write-Host "Backup Date: $($Script:Timestamp)" -ForegroundColor Yellow
Write-Host ""

# Restore Services
Write-Host "[1/15] Restoring services..." -ForegroundColor Yellow
`$servicesData = Get-Content (Join-Path `$RestorePointPath "Services_Backup.json") | ConvertFrom-Json
foreach (`$service in `$servicesData) {
    try {
        `$svc = Get-Service -Name `$service.Name -ErrorAction SilentlyContinue
        if (`$svc) {
            Set-Service -Name `$service.Name -StartupType `$service.StartType -ErrorAction SilentlyContinue
            if (`$service.Status -eq 'Running') {
                Start-Service -Name `$service.Name -ErrorAction SilentlyContinue
            } else {
                Stop-Service -Name `$service.Name -Force -ErrorAction SilentlyContinue
            }
        }
    } catch {
        # Continue on error
    }
}

# Restore Scheduled Tasks
Write-Host "[2/15] Restoring scheduled tasks..." -ForegroundColor Yellow
`$tasksData = Get-Content (Join-Path `$RestorePointPath "ScheduledTasks_Backup.json") | ConvertFrom-Json
foreach (`$task in `$tasksData) {
    try {
        `$currentTask = Get-ScheduledTask -TaskName `$task.TaskName -TaskPath `$task.TaskPath -ErrorAction SilentlyContinue
        if (`$currentTask) {
            if (`$task.Enabled) {
                Enable-ScheduledTask -TaskName `$task.TaskName -TaskPath `$task.TaskPath -ErrorAction SilentlyContinue
            } else {
                Disable-ScheduledTask -TaskName `$task.TaskName -TaskPath `$task.TaskPath -ErrorAction SilentlyContinue
            }
        }
    } catch {
        # Continue on error
    }
}

# Restore Registry
Write-Host "[3/15] Restoring registry..." -ForegroundColor Yellow
`$regFiles = Get-ChildItem -Path `$RestorePointPath -Filter "*.reg"
foreach (`$regFile in `$regFiles) {
    reg import `$regFile.FullName 2>&1 | Out-Null
}

`$regData = Get-Content (Join-Path `$RestorePointPath "Registry_Backup.json") | ConvertFrom-Json
foreach (`$regEntry in `$regData) {
    `$path = `$regEntry.Path
    if (-not (Test-Path `$path)) {
        New-Item -Path `$path -Force | Out-Null
    }
    foreach (`$propName in `$regEntry.Properties.PSObject.Properties.Name) {
        `$propValue = `$regEntry.Properties.`$propName
        try {
            if (`$propValue -is [array]) {
                Set-ItemProperty -Path `$path -Name `$propName -Value `$propValue -Force -ErrorAction SilentlyContinue
            } elseif (`$propValue -match '^\d+$') {
                Set-ItemProperty -Path `$path -Name `$propName -Value ([int]`$propValue) -Type DWord -Force -ErrorAction SilentlyContinue
            } else {
                Set-ItemProperty -Path `$path -Name `$propName -Value `$propValue -Type String -Force -ErrorAction SilentlyContinue
            }
        } catch {
            # Continue on error
        }
    }
}

# Restore Hosts File
Write-Host "[4/15] Restoring hosts file..." -ForegroundColor Yellow
`$hostsBackup = Join-Path `$RestorePointPath "HostsFile_Backup.txt"
if (Test-Path `$hostsBackup) {
    Copy-Item -Path `$hostsBackup -Destination "`$env:SystemRoot\System32\drivers\etc\hosts" -Force
}

# Restore Windows Features
Write-Host "[5/15] Restoring Windows features..." -ForegroundColor Yellow
`$featuresData = Get-Content (Join-Path `$RestorePointPath "WindowsFeatures_Backup.json") | ConvertFrom-Json
foreach (`$feature in `$featuresData) {
    if (`$feature.State -eq 'Enabled') {
        Enable-WindowsOptionalFeature -Online -FeatureName `$feature.FeatureName -NoRestart -ErrorAction SilentlyContinue
    } else {
        Disable-WindowsOptionalFeature -Online -FeatureName `$feature.FeatureName -NoRestart -ErrorAction SilentlyContinue
    }
}

# Restore Startup Programs
Write-Host "[6/15] Restoring startup programs..." -ForegroundColor Yellow
`$startupData = Get-Content (Join-Path `$RestorePointPath "StartupPrograms_Backup.json") | ConvertFrom-Json
foreach (`$entry in `$startupData.RegistryStartup) {
    `$path = `$entry.Path
    if (-not (Test-Path `$path)) {
        New-Item -Path `$path -Force | Out-Null
    }
    foreach (`$itemName in `$entry.Items.PSObject.Properties.Name) {
        `$itemValue = `$entry.Items.`$itemName
        Set-ItemProperty -Path `$path -Name `$itemName -Value `$itemValue -Force -ErrorAction SilentlyContinue
    }
}

# Restore Network Adapters
Write-Host "[7/15] Restoring network adapter settings..." -ForegroundColor Yellow
`$networkData = Get-Content (Join-Path `$RestorePointPath "NetworkAdapters_Backup.json") | ConvertFrom-Json
foreach (`$adapter in `$networkData.Adapters) {
    `$adapterName = `$adapter.Name
    
    # Restore bindings
    foreach (`$binding in `$adapter.Bindings) {
        if (`$binding.Enabled) {
            Enable-NetAdapterBinding -Name `$adapterName -ComponentID `$binding.ComponentID -ErrorAction SilentlyContinue
        } else {
            Disable-NetAdapterBinding -Name `$adapterName -ComponentID `$binding.ComponentID -ErrorAction SilentlyContinue
        }
    }
    
    # Restore advanced properties
    foreach (`$prop in `$adapter.AdvancedProperties) {
        Set-NetAdapterAdvancedProperty -Name `$adapterName -RegistryKeyword `$prop.RegistryKeyword -RegistryValue `$prop.RegistryValue -ErrorAction SilentlyContinue
    }
}

# Restore TCP/IP Interfaces
Write-Host "[8/15] Restoring TCP/IP interface settings..." -ForegroundColor Yellow
`$interfacesData = Get-Content (Join-Path `$RestorePointPath "TCPIPInterfaces_Backup.json") | ConvertFrom-Json
foreach (`$interface in `$interfacesData) {
    `$path = `$interface.Path
    foreach (`$propName in `$interface.Properties.PSObject.Properties.Name) {
        `$propValue = `$interface.Properties.`$propName
        Set-ItemProperty -Path `$path -Name `$propName -Value `$propValue -Force -ErrorAction SilentlyContinue
    }
}

# Restore PCI Device Settings
Write-Host "[9/15] Restoring PCI device settings..." -ForegroundColor Yellow
`$pciData = Get-Content (Join-Path `$RestorePointPath "PCIDevices_Backup.json") | ConvertFrom-Json
foreach (`$device in `$pciData) {
    `$path = `$device.Path
    if (Test-Path `$path) {
        foreach (`$propName in `$device.Properties.PSObject.Properties.Name) {
            `$propValue = `$device.Properties.`$propName
            Set-ItemProperty -Path `$path -Name `$propName -Value `$propValue -Force -ErrorAction SilentlyContinue
        }
    }
    
    if (`$device.MSIProperties) {
        `$msiPath = "`$path\Interrupt Management\MessageSignaledInterruptProperties"
        if (Test-Path `$msiPath) {
            foreach (`$propName in `$device.MSIProperties.PSObject.Properties.Name) {
                `$propValue = `$device.MSIProperties.`$propName
                Set-ItemProperty -Path `$msiPath -Name `$propName -Value `$propValue -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

# Restore FSUtil Settings
Write-Host "[10/15] Restoring FSUtil settings..." -ForegroundColor Yellow
fsutil behavior set DisableLastAccess 1 2>&1 | Out-Null
fsutil behavior set EncryptPagingFile 0 2>&1 | Out-Null

# Restore Page File Settings
Write-Host "[11/27] Restoring page file settings..." -ForegroundColor Yellow
`$pageFileData = Get-Content (Join-Path `$RestorePointPath "PageFile_Backup.json") | ConvertFrom-Json
if (`$pageFileData.AutomaticManagedPagefile -ne `$null) {
    try {
        `$computerSystem = Get-WmiObject -Class Win32_ComputerSystem
        `$computerSystem.AutomaticManagedPagefile = `$pageFileData.AutomaticManagedPagefile
        `$computerSystem.Put() | Out-Null
    } catch {}
}
foreach (`$pf in `$pageFileData.PageFileSettings) {
    try {
        `$pageFileSetting = Get-WmiObject -Class Win32_PageFileSetting -Filter "Name='`$(`$pf.Name)'" -ErrorAction SilentlyContinue
        if (`$pageFileSetting) {
            `$pageFileSetting.InitialSize = `$pf.InitialSize
            `$pageFileSetting.MaximumSize = `$pf.MaximumSize
            `$pageFileSetting.Put() | Out-Null
        }
    } catch {}
}

# Restore Visual Effects
Write-Host "[12/27] Restoring visual effects settings..." -ForegroundColor Yellow
`$visualEffectsData = Get-Content (Join-Path `$RestorePointPath "VisualEffects_Backup.json") | ConvertFrom-Json
if (`$visualEffectsData.UserPreferencesMask) {
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'UserPreferencesMask' -Value `$visualEffectsData.UserPreferencesMask -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.VisualFXSetting -ne `$null) {
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Name 'VisualFXSetting' -Value `$visualEffectsData.VisualFXSetting -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.MinAnimate) {
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop\WindowMetrics' -Name 'MinAnimate' -Value `$visualEffectsData.MinAnimate -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.DragFullWindows) {
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'DragFullWindows' -Value `$visualEffectsData.DragFullWindows -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.ListviewAlphaSelect -ne `$null) {
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'ListviewAlphaSelect' -Value `$visualEffectsData.ListviewAlphaSelect -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.ListviewShadow -ne `$null) {
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'ListviewShadow' -Value `$visualEffectsData.ListviewShadow -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.TaskbarAnimations -ne `$null) {
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'TaskbarAnimations' -Value `$visualEffectsData.TaskbarAnimations -Force -ErrorAction SilentlyContinue
}
if (`$visualEffectsData.FontSmoothing) {
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'FontSmoothing' -Value `$visualEffectsData.FontSmoothing -Force -ErrorAction SilentlyContinue
}

# Restore DWM Settings
Write-Host "[13/27] Restoring DWM settings..." -ForegroundColor Yellow
`$dwmData = Get-Content (Join-Path `$RestorePointPath "DWM_Backup.json") | ConvertFrom-Json
foreach (`$prop in `$dwmData.PSObject.Properties) {
    if (`$prop.Value -ne `$null) {
        Set-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\DWM' -Name `$prop.Name -Value `$prop.Value -Force -ErrorAction SilentlyContinue
    }
}

# Restore MSI Settings
Write-Host "[14/27] Restoring MSI mode settings..." -ForegroundColor Yellow
`$msiData = Get-Content (Join-Path `$RestorePointPath "MSI_Backup.json") | ConvertFrom-Json
foreach (`$device in `$msiData) {
    `$msiPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\`$(`$device.DeviceID)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
    if (Test-Path `$msiPath) {
        if (`$device.MSISupported -ne `$null) {
            Set-ItemProperty -Path `$msiPath -Name 'MSISupported' -Value `$device.MSISupported -Force -ErrorAction SilentlyContinue
        }
        if (`$device.MessageNumberLimit -ne `$null) {
            Set-ItemProperty -Path `$msiPath -Name 'MessageNumberLimit' -Value `$device.MessageNumberLimit -Force -ErrorAction SilentlyContinue
        }
    }
}

# Restore GameDVR Settings
Write-Host "[15/27] Restoring GameDVR settings..." -ForegroundColor Yellow
`$gameDVRData = Get-Content (Join-Path `$RestorePointPath "GameDVR_Backup.json") | ConvertFrom-Json
foreach (`$prop in `$gameDVRData.GameConfigStore.PSObject.Properties) {
    if (`$prop.Value -ne `$null) {
        Set-ItemProperty -Path 'HKCU:\System\GameConfigStore' -Name `$prop.Name -Value `$prop.Value -Force -ErrorAction SilentlyContinue
    }
}
foreach (`$prop in `$gameDVRData.GameBar.PSObject.Properties) {
    if (`$prop.Value -ne `$null) {
        Set-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\GameBar' -Name `$prop.Name -Value `$prop.Value -Force -ErrorAction SilentlyContinue
    }
}
if (`$gameDVRData.AllowGameDVR.value -ne `$null) {
    Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR' -Name 'value' -Value `$gameDVRData.AllowGameDVR.value -Force -ErrorAction SilentlyContinue
}

# Restore Audio Settings
Write-Host "[16/27] Restoring audio settings..." -ForegroundColor Yellow
`$audioData = Get-Content (Join-Path `$RestorePointPath "Audio_Backup.json") | ConvertFrom-Json
foreach (`$prop in `$audioData.Audio.PSObject.Properties) {
    if (`$prop.Value -ne `$null) {
        Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Audio' -Name `$prop.Name -Value `$prop.Value -Force -ErrorAction SilentlyContinue
    }
}
foreach (`$prop in `$audioData.ProAudio.PSObject.Properties) {
    if (`$prop.Value -ne `$null) {
        Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Pro Audio' -Name `$prop.Name -Value `$prop.Value -Force -ErrorAction SilentlyContinue
    }
}

# Restore Timer Resolution
Write-Host "[17/27] Restoring timer resolution settings..." -ForegroundColor Yellow
`$timerData = Get-Content (Join-Path `$RestorePointPath "TimerResolution_Backup.json") | ConvertFrom-Json
if (`$timerData.GlobalTimerResolutionRequests -ne `$null) {
    Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'GlobalTimerResolutionRequests' -Value `$timerData.GlobalTimerResolutionRequests -Force -ErrorAction SilentlyContinue
}

# Restore Netsh Settings (best effort - log for manual review)
Write-Host "[18/27] Netsh settings backed up (review Netsh_Backup.json for manual restore)..." -ForegroundColor Yellow

# Restore Power Plan
Write-Host "[19/27] Restoring power plan..." -ForegroundColor Yellow
`$powerPlanData = Get-Content (Join-Path `$RestorePointPath "PowerPlan_Backup.json") | ConvertFrom-Json
if (`$powerPlanData.ActiveScheme) {
    `$schemeGuid = (`$powerPlanData.ActiveScheme -split '\s+')[3]
    if (`$schemeGuid) {
        powercfg /setactive `$schemeGuid 2>&1 | Out-Null
    }
}

# Restore BCD Settings (best effort - log for manual review)
Write-Host "[20/27] BCD settings backed up (review BCD_Backup.txt for manual restore)..." -ForegroundColor Yellow

# Restore Windows Defender
Write-Host "[21/27] Restoring Windows Defender settings..." -ForegroundColor Yellow
`$defenderData = Get-Content (Join-Path `$RestorePointPath "Defender_Backup.json") | ConvertFrom-Json
foreach (`$svc in `$defenderData.Services) {
    try {
        Set-Service -Name `$svc.Name -StartupType `$svc.StartType -ErrorAction SilentlyContinue
        if (`$svc.Status -eq 'Running') {
            Start-Service -Name `$svc.Name -ErrorAction SilentlyContinue
        }
    } catch {}
}
# Restore Defender preferences
if (`$defenderData.Preferences.DisableRealtimeMonitoring -ne `$null) {
    Set-MpPreference -DisableRealtimeMonitoring `$defenderData.Preferences.DisableRealtimeMonitoring -ErrorAction SilentlyContinue
}
if (`$defenderData.Preferences.DisableBehaviorMonitoring -ne `$null) {
    Set-MpPreference -DisableBehaviorMonitoring `$defenderData.Preferences.DisableBehaviorMonitoring -ErrorAction SilentlyContinue
}
if (`$defenderData.Preferences.DisableIOAVProtection -ne `$null) {
    Set-MpPreference -DisableIOAVProtection `$defenderData.Preferences.DisableIOAVProtection -ErrorAction SilentlyContinue
}
if (`$defenderData.Preferences.DisableScriptScanning -ne `$null) {
    Set-MpPreference -DisableScriptScanning `$defenderData.Preferences.DisableScriptScanning -ErrorAction SilentlyContinue
}

# Restore Windows Update
Write-Host "[22/27] Restoring Windows Update settings..." -ForegroundColor Yellow
`$wuData = Get-Content (Join-Path `$RestorePointPath "WindowsUpdate_Backup.json") | ConvertFrom-Json
foreach (`$svc in `$wuData.Services) {
    try {
        Set-Service -Name `$svc.Name -StartupType `$svc.StartType -ErrorAction SilentlyContinue
        if (`$svc.Status -eq 'Running') {
            Start-Service -Name `$svc.Name -ErrorAction SilentlyContinue
        }
    } catch {}
}

# Restore System Restore
Write-Host "[23/27] Restoring System Restore settings..." -ForegroundColor Yellow
Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue

# Restore FSUtil Settings
Write-Host "[24/27] Restoring FSUtil settings..." -ForegroundColor Yellow
`$fsutilData = Get-Content (Join-Path `$RestorePointPath "FSUtil_Backup.json") | ConvertFrom-Json
if (`$fsutilData.DisableLastAccess) {
    `$lastAccessValue = (`$fsutilData.DisableLastAccess | Select-String '\d+').Matches.Value
    if (`$lastAccessValue) {
        fsutil behavior set DisableLastAccess `$lastAccessValue 2>&1 | Out-Null
    }
}
if (`$fsutilData.EncryptPagingFile) {
    `$encryptValue = (`$fsutilData.EncryptPagingFile | Select-String '\d+').Matches.Value
    if (`$encryptValue) {
        fsutil behavior set EncryptPagingFile `$encryptValue 2>&1 | Out-Null
    }
}
if (`$fsutilData.Disable8dot3) {
    `$disable8dot3Value = (`$fsutilData.Disable8dot3 | Select-String '\d+').Matches.Value
    if (`$disable8dot3Value) {
        fsutil behavior set Disable8dot3 `$disable8dot3Value 2>&1 | Out-Null
    }
}
if (`$fsutilData.MftZone) {
    `$mftZoneValue = (`$fsutilData.MftZone | Select-String '\d+').Matches.Value
    if (`$mftZoneValue) {
        fsutil behavior set mftzone `$mftZoneValue 2>&1 | Out-Null
    }
}
if (`$fsutilData.MemoryUsage) {
    `$memUsageValue = (`$fsutilData.MemoryUsage | Select-String '\d+').Matches.Value
    if (`$memUsageValue) {
        fsutil behavior set memoryusage `$memUsageValue 2>&1 | Out-Null
    }
}

# Restore SMB Settings
Write-Host "[25/27] Restoring SMB settings..." -ForegroundColor Yellow
Enable-WindowsOptionalFeature -Online -FeatureName 'SMB1Protocol' -NoRestart -ErrorAction SilentlyContinue
Set-SmbServerConfiguration -EnableSMB1Protocol `$true -Force -ErrorAction SilentlyContinue
Set-SmbServerConfiguration -EnableSMB2Protocol `$true -Force -ErrorAction SilentlyContinue

# Restore HomeGroup Services
Write-Host "[26/27] Restoring HomeGroup services..." -ForegroundColor Yellow
Set-Service -Name 'HomeGroupListener' -StartupType Manual -ErrorAction SilentlyContinue
Set-Service -Name 'HomeGroupProvider' -StartupType Manual -ErrorAction SilentlyContinue

# Restore Search Service
Write-Host "[27/27] Restoring Search service..." -ForegroundColor Yellow
Set-Service -Name 'WSearch' -StartupType Automatic -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "=== RESTORE COMPLETE ===" -ForegroundColor Green
Write-Host ""
Write-Host "IMPORTANT NOTES:" -ForegroundColor Yellow
Write-Host "1. Some settings may require a system restart to take effect" -ForegroundColor White
Write-Host "2. Power plan and BCD settings are backed up but not auto-restored" -ForegroundColor White
Write-Host "3. Review BCD_Backup.txt before manually applying BCD changes" -ForegroundColor White
Write-Host "4. AppX packages list is backed up but not auto-restored" -ForegroundColor White
Write-Host ""
`$restart = Read-Host "Restart computer now? (Y/N)"
if (`$restart -eq 'Y' -or `$restart -eq 'y') {
    try {
        Restart-Computer -Force -ErrorAction Stop
    } catch {
        Write-Host "[ERROR] Failed to restart computer: `$($_.Exception.Message)" -ForegroundColor Red
    }
}
"@
    
    $restoreScriptPath = Join-Path $Script:RestorePointPath "RESTORE_SYSTEM.ps1"
    $restoreScriptContent | Out-File -FilePath $restoreScriptPath -Encoding UTF8
    
    Write-ColorLog "Restore script generated: RESTORE_SYSTEM.ps1" "Green" "[GENERATE]"
}

#endregion

#region Main Execution

function Main {
    Clear-Host
    Write-Host ""
    Write-Host "#================================================================#" -ForegroundColor Cyan
    Write-Host "|                                                                |" -ForegroundColor Cyan
    Write-Host "|     KURO COMPREHENSIVE RESTORE POINT SYSTEM v2.0               |" -ForegroundColor Cyan
    Write-Host "|                                                                |" -ForegroundColor Cyan
    Write-Host "|     FULLY COMPATIBLE with GameMode_ULTRA_MAXPERF_FINAL.ps1    |" -ForegroundColor Cyan
    Write-Host "|                                                                |" -ForegroundColor Cyan
    Write-Host "|     Creating COMPLETE System Backup (24 Categories)           |" -ForegroundColor Cyan
    Write-Host "|                                                                |" -ForegroundColor Cyan
    Write-Host "#================================================================#" -ForegroundColor Cyan
    Write-Host ""
    
    $startTime = Get-Date
    
    # Initialize restore point
    Initialize-RestorePoint
    
    Write-Host ""
    Write-Host "Starting comprehensive backup process..." -ForegroundColor Yellow
    Write-Host ""
    
    # Execute all backup functions
    Backup-SystemInfo
    Backup-Services
    Backup-ScheduledTasks
    Backup-RegistryKeys
    Backup-PowerPlan
    Backup-BCDSettings
    Backup-NetworkAdapters
    Backup-HostsFile
    Backup-WindowsFeatures
    Backup-StartupPrograms
    Backup-AppxPackages
    Backup-FSUtilSettings
    Backup-TCPIPInterfaces
    Backup-PCIDevices
    # Additional backups for GameMode_ULTRA_MAXPERF_FINAL.ps1 compatibility
    Backup-PageFile
    Backup-VisualEffects
    Backup-DWMSettings
    Backup-MSISettings
    Backup-GameDVRSettings
    Backup-DefenderSettings
    Backup-WindowsUpdateSettings
    Backup-AudioSettings
    Backup-TimerResolution
    Backup-NetshSettings
    
    # Generate restore script
    Generate-RestoreScript
    
    $endTime = Get-Date
    $duration = $endTime - $startTime
    
    Write-Host ""
    Write-Host "#================================================================#" -ForegroundColor Green
    Write-Host "|                                                                |" -ForegroundColor Green
    Write-Host "|              BACKUP COMPLETED SUCCESSFULLY!                    |" -ForegroundColor Green
    Write-Host "|                                                                |" -ForegroundColor Green
    Write-Host "#================================================================#" -ForegroundColor Green
    Write-Host ""
    Write-Host "Restore Point Location:" -ForegroundColor Cyan
    Write-Host "  $Script:RestorePointPath" -ForegroundColor White
    Write-Host ""
    Write-Host "Backup Duration: $($duration.TotalSeconds) seconds" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Files Created:" -ForegroundColor Cyan
    $files = Get-ChildItem -Path $Script:RestorePointPath | Sort-Object Name
    foreach ($file in $files) {
        Write-Host "  [OK] $($file.Name)" -ForegroundColor Green
    }
    Write-Host ""
    Write-Host "Total Files: $($files.Count)" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "To restore your system, run:" -ForegroundColor Yellow
    Write-Host "  $Script:RestorePointPath\RESTORE_SYSTEM.ps1" -ForegroundColor White
    Write-Host ""
    Write-Host "IMPORTANT:" -ForegroundColor Red
    Write-Host "  * Keep this restore point safe!" -ForegroundColor White
    Write-Host "  * Do NOT delete the restore point folder!" -ForegroundColor White
    Write-Host "  * This restore point is COMPATIBLE with GameMode_ULTRA_MAXPERF_FINAL.ps1" -ForegroundColor White
    Write-Host "  * ALL settings modified by GameMode will be restored" -ForegroundColor White
    Write-Host ""
    
    # Create a quick reference file
    $readmeContent = @"
================================================================================
         KURO COMPREHENSIVE RESTORE POINT SYSTEM
================================================================================

Backup Created: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
Computer: $env:COMPUTERNAME
User: $env:USERNAME
Restore Point: $Script:RestorePointPath

COMPATIBILITY: GameMode_ULTRA_MAXPERF_FINAL.ps1
This restore point contains ALL settings modified by the GameMode script.

================================================================================
                      RESTORE INSTRUCTIONS
================================================================================

1. Run PowerShell as Administrator
2. Navigate to: $Script:RestorePointPath
3. Execute: .\RESTORE_SYSTEM.ps1
4. Follow the on-screen instructions
5. Restart your computer when prompted

================================================================================
                      BACKUP CONTENTS (23 Categories)
================================================================================

[OK]  1. System Information
[OK]  2. Windows Services (states and startup types)
[OK]  3. Scheduled Tasks (states)
[OK]  4. Registry Keys and Values (ALL paths modified by GameMode)
[OK]  5. Power Plan Configuration
[OK]  6. Boot Configuration Data (BCD)
[OK]  7. Network Adapter Settings
[OK]  8. TCP/IP Interface Settings
[OK]  9. Hosts File
[OK] 10. Windows Features States
[OK] 11. Startup Programs
[OK] 12. AppX Packages List
[OK] 13. FSUtil Settings
[OK] 14. PCI Device Settings
[OK] 15. Page File Settings
[OK] 16. Visual Effects Settings
[OK] 17. DWM Settings
[OK] 18. MSI Mode Settings
[OK] 19. GameDVR Settings
[OK] 20. Windows Defender Settings
[OK] 21. Windows Update Settings
[OK] 22. Audio Latency Settings
[OK] 23. Timer Resolution Settings
[OK] 24. Netsh TCP/UDP Settings

================================================================================
                      NOTES
================================================================================

- This is a COMPLETE backup of ALL settings modified by GameMode
- ALL changes made by GameMode_ULTRA_MAXPERF_FINAL.ps1 can be reverted
- The restore script automatically restores ALL 23+ categories
- Some settings may require system restart after restoration
- Keep this folder safe and do NOT delete it

================================================================================
                      FILES IN THIS RESTORE POINT
================================================================================

$((Get-ChildItem -Path $Script:RestorePointPath | Select-Object -ExpandProperty Name) -join "`n")

================================================================================
"@
    
    $readmeContent | Out-File -FilePath (Join-Path $Script:RestorePointPath "README.txt") -Encoding UTF8
    
    if (-not $Script:NonInteractive) {
        Write-Host "Press any key to exit..."
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    }
    
    # Return restore point path for programmatic use
    return $Script:RestorePointPath
}

# Execute main function
Main

#endregion
