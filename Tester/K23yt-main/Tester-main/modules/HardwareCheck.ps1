#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Kuro Override - Hardware Check Module
.DESCRIPTION
    Detects system hardware and determines optimization profile
.NOTES
    Part of Kuro Override Gaming Optimization Suite
#>

function Get-SystemHardware {
    <#
    .SYNOPSIS
        Detect and return system hardware information
    .OUTPUTS
        Hashtable containing CPU, GPU, RAM, and Storage info
    #>
    
    Write-Host "  [*] Mendeteksi hardware sistem..." -ForegroundColor Cyan
    
    # CPU Information
    $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
    $cpuInfo = @{
        Name = $cpu.Name.Trim()
        Cores = $cpu.NumberOfCores
        Threads = $cpu.NumberOfLogicalProcessors
        MaxClockSpeed = $cpu.MaxClockSpeed
        Architecture = $cpu.AddressWidth
    }
    
    # RAM Information
    $ram = Get-CimInstance -ClassName Win32_PhysicalMemory
    $totalRAM = [math]::Round(($ram | Measure-Object -Property Capacity -Sum).Sum / 1GB, 2)
    $ramInfo = @{
        TotalGB = $totalRAM
        Modules = $ram.Count
        Speed = ($ram | Select-Object -First 1).Speed
    }
    
    # GPU Information
    $gpus = Get-CimInstance -ClassName Win32_VideoController
    $gpuInfo = @()
    foreach ($gpu in $gpus) {
        $vramGB = [math]::Round($gpu.AdapterRAM / 1GB, 2)
        if ($vramGB -lt 0) { $vramGB = 0 } # Handle overflow for large VRAM
        
        $gpuInfo += @{
            Name = $gpu.Name
            VRAM_GB = $vramGB
            DriverVersion = $gpu.DriverVersion
            Status = $gpu.Status
        }
    }
    
    # Storage Information
    $drives = Get-CimInstance -ClassName Win32_DiskDrive
    $storageInfo = @()
    foreach ($drive in $drives) {
        $sizeGB = [math]::Round($drive.Size / 1GB, 2)
        $isSSD = $drive.MediaType -match 'SSD' -or $drive.Model -match 'SSD|NVMe|NVME'
        
        $storageInfo += @{
            Model = $drive.Model
            SizeGB = $sizeGB
            IsSSD = $isSSD
            MediaType = $drive.MediaType
        }
    }
    
    # OS Information
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $osInfo = @{
        Name = $os.Caption
        Version = $os.Version
        Build = $os.BuildNumber
        Architecture = $os.OSArchitecture
    }
    
    return @{
        CPU = $cpuInfo
        RAM = $ramInfo
        GPU = $gpuInfo
        Storage = $storageInfo
        OS = $osInfo
        DetectedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    }
}

function Test-HardwareCompatibility {
    <#
    .SYNOPSIS
        Validate minimum hardware requirements
    .PARAMETER HardwareInfo
        Hardware information from Get-SystemHardware
    .OUTPUTS
        Hashtable with compatibility status and issues
    #>
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$HardwareInfo
    )
    
    $issues = @()
    $warnings = @()
    $compatible = $true
    
    # Check RAM (minimum 4GB, recommended 8GB+)
    if ($HardwareInfo.RAM.TotalGB -lt 4) {
        $compatible = $false
        $issues += "RAM kurang dari 4GB (terdeteksi: $($HardwareInfo.RAM.TotalGB)GB)"
    }
    elseif ($HardwareInfo.RAM.TotalGB -lt 8) {
        $warnings += "RAM di bawah 8GB, beberapa optimisasi mungkin terbatas"
    }
    
    # Check CPU cores (minimum 2, recommended 4+)
    if ($HardwareInfo.CPU.Cores -lt 2) {
        $compatible = $false
        $issues += "CPU kurang dari 2 core"
    }
    elseif ($HardwareInfo.CPU.Cores -lt 4) {
        $warnings += "CPU di bawah 4 core, performa mungkin tidak optimal"
    }
    
    # Check OS Architecture (64-bit required)
    if ($HardwareInfo.OS.Architecture -notmatch "64") {
        $compatible = $false
        $issues += "Sistem operasi harus 64-bit"
    }
    
    # Check Windows version (Windows 10+ required)
    $buildNumber = [int]$HardwareInfo.OS.Build
    if ($buildNumber -lt 10240) {
        $compatible = $false
        $issues += "Windows 10 atau lebih baru diperlukan"
    }
    
    # Check for dedicated GPU
    $hasDiscreteGPU = $false
    foreach ($gpu in $HardwareInfo.GPU) {
        if ($gpu.Name -match 'NVIDIA|GeForce|RTX|GTX|AMD|Radeon|RX') {
            $hasDiscreteGPU = $true
            break
        }
    }
    if (-not $hasDiscreteGPU) {
        $warnings += "Tidak terdeteksi GPU dedicated, menggunakan integrated graphics"
    }
    
    return @{
        IsCompatible = $compatible
        Issues = $issues
        Warnings = $warnings
    }
}

function Get-OptimizationProfile {
    <#
    .SYNOPSIS
        Determine optimization profile based on hardware
    .PARAMETER HardwareInfo
        Hardware information from Get-SystemHardware
    .OUTPUTS
        String: "Ultra", "High", "Medium", or "Low"
    #>
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$HardwareInfo
    )
    
    $score = 0
    
    # RAM Score (max 30 points)
    if ($HardwareInfo.RAM.TotalGB -ge 32) { $score += 30 }
    elseif ($HardwareInfo.RAM.TotalGB -ge 16) { $score += 25 }
    elseif ($HardwareInfo.RAM.TotalGB -ge 8) { $score += 15 }
    else { $score += 5 }
    
    # CPU Score (max 30 points)
    if ($HardwareInfo.CPU.Threads -ge 16) { $score += 30 }
    elseif ($HardwareInfo.CPU.Threads -ge 8) { $score += 25 }
    elseif ($HardwareInfo.CPU.Threads -ge 4) { $score += 15 }
    else { $score += 5 }
    
    # GPU Score (max 40 points)
    $gpuScore = 0
    foreach ($gpu in $HardwareInfo.GPU) {
        $gpuName = $gpu.Name.ToUpper()
        
        # NVIDIA RTX 40/30 series or AMD RX 7000/6000
        if ($gpuName -match 'RTX\s*(40|30)|RX\s*(7[0-9]{3}|6[0-9]{3})') {
            $gpuScore = [math]::Max($gpuScore, 40)
        }
        # NVIDIA RTX 20 series or GTX 16/10 series high-end
        elseif ($gpuName -match 'RTX\s*20|GTX\s*(1080|1070|1660)|RX\s*(5[0-9]{3})') {
            $gpuScore = [math]::Max($gpuScore, 30)
        }
        # Mid-range GPUs
        elseif ($gpuName -match 'GTX\s*(1060|1650|1050)|RX\s*(5[0-6][0-9]|4[0-9]{2})') {
            $gpuScore = [math]::Max($gpuScore, 20)
        }
        # Any dedicated GPU
        elseif ($gpuName -match 'NVIDIA|GEFORCE|AMD|RADEON') {
            $gpuScore = [math]::Max($gpuScore, 10)
        }
    }
    $score += $gpuScore
    
    # Determine profile
    if ($score -ge 80) {
        return @{
            Profile = "Ultra"
            Score = $score
            Description = "High-end system - Optimisasi maksimal"
            Color = "Magenta"
        }
    }
    elseif ($score -ge 55) {
        return @{
            Profile = "High"
            Score = $score
            Description = "Mid-to-high system - Optimisasi tinggi"
            Color = "Green"
        }
    }
    elseif ($score -ge 30) {
        return @{
            Profile = "Medium"
            Score = $score
            Description = "Mid-range system - Optimisasi seimbang"
            Color = "Yellow"
        }
    }
    else {
        return @{
            Profile = "Low"
            Score = $score
            Description = "Entry-level system - Optimisasi ringan"
            Color = "Gray"
        }
    }
}

function Show-HardwareReport {
    <#
    .SYNOPSIS
        Display hardware detection results in CLI
    .PARAMETER HardwareInfo
        Hardware information hashtable
    .PARAMETER Profile
        Optimization profile hashtable
    #>
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$HardwareInfo,
        
        [Parameter(Mandatory=$true)]
        [hashtable]$Profile
    )
    
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host "                      HARDWARE DETECTION                              " -ForegroundColor Cyan
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host ""
    
    # CPU
    Write-Host "  [CPU] " -ForegroundColor White -NoNewline
    Write-Host "$($HardwareInfo.CPU.Name)" -ForegroundColor Cyan
    Write-Host "        $($HardwareInfo.CPU.Cores) Cores / $($HardwareInfo.CPU.Threads) Threads @ $($HardwareInfo.CPU.MaxClockSpeed)MHz" -ForegroundColor Gray
    
    # RAM
    Write-Host "  [RAM] " -ForegroundColor White -NoNewline
    Write-Host "$($HardwareInfo.RAM.TotalGB) GB" -ForegroundColor Cyan
    Write-Host "        $($HardwareInfo.RAM.Modules) Module(s) @ $($HardwareInfo.RAM.Speed)MHz" -ForegroundColor Gray
    
    # GPU
    Write-Host "  [GPU] " -ForegroundColor White
    foreach ($gpu in $HardwareInfo.GPU) {
        Write-Host "        $($gpu.Name)" -ForegroundColor Cyan
    }
    
    # Storage
    Write-Host "  [Storage] " -ForegroundColor White
    foreach ($storage in $HardwareInfo.Storage) {
        $type = if ($storage.IsSSD) { "SSD" } else { "HDD" }
        Write-Host "        $($storage.Model) ($($storage.SizeGB) GB - $type)" -ForegroundColor Gray
    }
    
    # OS
    Write-Host "  [OS] " -ForegroundColor White -NoNewline
    Write-Host "$($HardwareInfo.OS.Name) [Build $($HardwareInfo.OS.Build)]" -ForegroundColor Gray
    
    Write-Host ""
    Write-Host "  +-------------------------------------------------------------------+" -ForegroundColor $Profile.Color
    Write-Host "  |  OPTIMIZATION PROFILE: $($Profile.Profile.PadRight(40))|" -ForegroundColor $Profile.Color
    Write-Host "  |  Score: $($Profile.Score)/100 - $($Profile.Description.PadRight(33))|" -ForegroundColor $Profile.Color
    Write-Host "  +-------------------------------------------------------------------+" -ForegroundColor $Profile.Color
    Write-Host ""
}

# Functions are available when dot-sourced
# Available: Get-SystemHardware, Test-HardwareCompatibility, 
#            Get-OptimizationProfile, Show-HardwareReport
