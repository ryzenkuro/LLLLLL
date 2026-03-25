#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Kuro Override - Gaming Optimization Suite (PRODUCTION HARDENED v2.0.0)
.DESCRIPTION
    Main entry point for Kuro Override gaming optimization system.
    Provides CLI interface for login, license verification, hardware detection,
    and POWERFULL GAMEE mode activation.
    
    PRODUCTION HARDENING:
    - Full error handling on all operations
    - State integrity validation
    - Crash recovery mechanism
    - Hardware signature validation
    - License tamper detection
    - Timeout protection
    - Audit logging
.NOTES
    Author: Kuro Override Team
    Version: 2.0.0 - Production Hardened
    Requires: Windows 10/11, Administrator privileges
#>

# ==============================================================================
# INITIALIZATION
# ==============================================================================

$ErrorActionPreference = 'Stop'
$WarningPreference = 'Continue'
$script:Version = "2.0.0"
$script:ScriptPath = $PSScriptRoot
$script:ModulesPath = Join-Path $script:ScriptPath "modules"
$script:LogPath = "C:\KuroRestorePoint\KuroOverride.log"

# Import required modules with error handling
try {
    . (Join-Path $script:ModulesPath "Authentication.ps1")
    . (Join-Path $script:ModulesPath "HardwareCheck.ps1")
    . (Join-Path $script:ModulesPath "Notification.ps1")
    . (Join-Path $script:ModulesPath "StateManager.ps1")
    . (Join-Path $script:ModulesPath "GameModeWorkflow.ps1")
} catch {
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host "  |              FAILED TO LOAD MODULES                               |" -ForegroundColor Red
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Tekan Enter untuk keluar..." -ForegroundColor Gray
    Read-Host | Out-Null
    exit 1
}

# Session variables
$script:CurrentUser = $null
$script:LicenseInfo = $null
$script:HardwareInfo = $null
$script:OptimizationProfile = $null
$script:RestorePointCreated = $false

# ==============================================================================
# LOGGING
# ==============================================================================

function Write-KuroLog {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,
        
        [ValidateSet("INFO", "WARNING", "ERROR", "CRITICAL")]
        [string]$Level = "INFO"
    )
    
    try {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $logMessage = "[$timestamp] [$Level] $Message"
        
        $logDir = Split-Path $script:LogPath -Parent
        if (-not (Test-Path $logDir)) {
            New-Item -Path $logDir -ItemType Directory -Force | Out-Null
        }
        
        Add-Content -Path $script:LogPath -Value $logMessage -ErrorAction SilentlyContinue
    } catch {}
}

# ==============================================================================
# PRECHECK VALIDATION
# ==============================================================================

function Test-SystemRequirements {
    <#
    .SYNOPSIS
        Perform precheck validation before starting application
    .OUTPUTS
        Hashtable with Success and any error messages
    #>
    
    Write-KuroLog "Running system precheck validation"
    
    $checks = @()
    $allPassed = $true
    
    # Check 1: Administrator privileges
    $isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        $checks += @{ Name = "Administrator Privileges"; Status = "FAIL"; Message = "Script must run as Administrator" }
        $allPassed = $false
    } else {
        $checks += @{ Name = "Administrator Privileges"; Status = "PASS" }
    }
    
    # Check 2: PowerShell version
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        $checks += @{ Name = "PowerShell Version"; Status = "FAIL"; Message = "PowerShell 5.0 or higher required" }
        $allPassed = $false
    } else {
        $checks += @{ Name = "PowerShell Version"; Status = "PASS"; Message = "v$($PSVersionTable.PSVersion)" }
    }
    
    # Check 3: Windows version
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $buildNumber = [int]$os.BuildNumber
    if ($buildNumber -lt 10240) {
        $checks += @{ Name = "Windows Version"; Status = "FAIL"; Message = "Windows 10 or higher required" }
        $allPassed = $false
    } else {
        $checks += @{ Name = "Windows Version"; Status = "PASS"; Message = "Build $buildNumber" }
    }
    
    # Check 4: Disk space
    $systemDrive = Get-Item env:SystemDrive | Select-Object -ExpandProperty Value
    $drive = Get-PSDrive -Name $systemDrive.TrimEnd(':')
    $freeSpaceGB = [math]::Floor($drive.Free / 1GB)
    if ($freeSpaceGB -lt 1) {
        $checks += @{ Name = "Disk Space"; Status = "FAIL"; Message = "Less than 1GB free space" }
        $allPassed = $false
    } else {
        $checks += @{ Name = "Disk Space"; Status = "PASS"; Message = "$freeSpaceGB GB free" }
    }
    
    # Check 5: Module files exist
    $requiredModules = @("Authentication.ps1", "HardwareCheck.ps1", "Notification.ps1", "StateManager.ps1", "GameModeWorkflow.ps1")
    $allModulesExist = $true
    foreach ($module in $requiredModules) {
        $modulePath = Join-Path $script:ModulesPath $module
        if (-not (Test-Path $modulePath)) {
            $allModulesExist = $false
            break
        }
    }
    if (-not $allModulesExist) {
        $checks += @{ Name = "Module Files"; Status = "FAIL"; Message = "One or more module files missing" }
        $allPassed = $false
    } else {
        $checks += @{ Name = "Module Files"; Status = "PASS" }
    }
    
    # Check 6: Script files exist
    $requiredScripts = @("RESTORE_POINT_SYSTEM.ps1", "GameMode_ULTRA_MAXPERF_FINAL.ps1", "ResumeWorkflow.ps1")
    $allScriptsExist = $true
    foreach ($script in $requiredScripts) {
        $scriptFile = Join-Path $script:ScriptPath $script
        if (-not (Test-Path $scriptFile)) {
            $allScriptsExist = $false
            break
        }
    }
    if (-not $allScriptsExist) {
        $checks += @{ Name = "Script Files"; Status = "FAIL"; Message = "One or more script files missing" }
        $allPassed = $false
    } else {
        $checks += @{ Name = "Script Files"; Status = "PASS" }
    }
    
    return @{
        Success = $allPassed
        Checks = $checks
    }
}

function Show-PrecheckResults {
    param([hashtable]$Results)
    
    Clear-Host
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host "  |              SYSTEM PRECHECK VALIDATION                           |" -ForegroundColor Cyan
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host ""
    
    foreach ($check in $Results.Checks) {
        $statusColor = if ($check.Status -eq "PASS") { "Green" } else { "Red" }
        $statusSymbol = if ($check.Status -eq "PASS") { "[OK]" } else { "[X]" }
        
        Write-Host "  [$statusSymbol] $($check.Name): " -NoNewline
        Write-Host $check.Status -ForegroundColor $statusColor -NoNewline
        if ($check.Message) {
            Write-Host " - $($check.Message)" -ForegroundColor Gray
        } else {
            Write-Host ""
        }
    }
    
    Write-Host ""
    
    if (-not $Results.Success) {
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host "  |              PRECHECK FAILED - CANNOT CONTINUE                    |" -ForegroundColor Red
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "  Tekan Enter untuk keluar..." -ForegroundColor Gray
        Read-Host | Out-Null
        return $false
    }
    
    Write-Host "  [OK] All checks passed!" -ForegroundColor Green
    Start-Sleep -Seconds 1
    return $true
}

# ==============================================================================
# UI FUNCTIONS
# ==============================================================================

function Show-Banner {
    Clear-Host
    Write-Host ""
    Write-Host "  ##  ## ##   ## ####    ####  " -ForegroundColor Blue
    Write-Host "  ## ##  ##   ## ## ##  ##  ## " -ForegroundColor Blue
    Write-Host "  ####   ##   ## ####   ##  ## " -ForegroundColor Blue
    Write-Host "  ## ##  ##   ## ## ##  ##  ## " -ForegroundColor Blue
    Write-Host "  ##  ## ####### ## ##   ####  " -ForegroundColor Blue
    Write-Host ""
    Write-Host "    ####  ##   ## ###### ####  ####  ## ####  ###### " -ForegroundColor DarkCyan
    Write-Host "   ## ##  ##   ## ##     ## ## ## ## ## ## ## ##     " -ForegroundColor DarkCyan
    Write-Host "   ## ##  ##   ## ####   ####  ####  ## ## ## ####   " -ForegroundColor DarkCyan
    Write-Host "   ## ##   ## ##  ##     ## ## ## ## ## ## ## ##     " -ForegroundColor DarkCyan
    Write-Host "    ####    ###   ###### ## ## ## ## ## ####  ###### " -ForegroundColor DarkCyan
    Write-Host ""
    Write-Host "  ====================================================================" -ForegroundColor DarkGray
    Write-Host "               Gaming Optimization Suite v$($script:Version)" -ForegroundColor Gray
    Write-Host "  ====================================================================" -ForegroundColor DarkGray
    Write-Host ""
}

function Show-MainMenu-Locked {
    <#
    .SYNOPSIS
        Display menu for users with LOCKED license
    #>
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host "  |               LICENSE STATUS: LOCKED                              |" -ForegroundColor Red
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "  [X] Fitur POWERFULL GAMEE tidak tersedia." -ForegroundColor Red
    Write-Host ""
    Write-Host "  Untuk mengaktifkan lisensi, kunjungi:" -ForegroundColor Yellow
    Write-Host "  https://kurooverride.com/activate" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  -------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  [1] Back to Login" -ForegroundColor Yellow
    Write-Host "  [2] Close" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Pilihan: " -ForegroundColor White -NoNewline
    
    $choice = Read-Host
    return $choice
}

function Show-MainMenu-Unlocked {
    <#
    .SYNOPSIS
        Display menu for users with UNLOCKED license
    #>
    param(
        [int]$DaysRemaining = 30,
        [string]$ExpiryDate = "",
        [switch]$OfflineMode = $false
    )
    
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Green
    Write-Host "  |              LICENSE STATUS: UNLOCKED                             |" -ForegroundColor Green
    Write-Host "  =====================================================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "  [OK] Status    : AKTIF" -ForegroundColor Green
    if ($OfflineMode) {
        Write-Host "  [i]  Mode      : OFFLINE (grace period)" -ForegroundColor Yellow
    }
    Write-Host "  [i]  Durasi    : $DaysRemaining hari tersisa" -ForegroundColor Cyan
    Write-Host "  [i]  Kadaluarsa: $ExpiryDate" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  -------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  [1] POWERFULL GAMEE" -ForegroundColor Green
    Write-Host "  [2] Back to Login" -ForegroundColor Yellow
    Write-Host "  [3] Close" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Pilihan: " -ForegroundColor White -NoNewline
    
    $choice = Read-Host
    return $choice
}

# ==============================================================================
# WORKFLOW FUNCTIONS
# ==============================================================================

function Start-LoginFlow {
    <#
    .SYNOPSIS
        Handle the login process with full error handling
    .OUTPUTS
        Boolean - True if login successful
    #>
    
    Write-KuroLog "Starting login flow"
    
    # Check if account is locked
    if (Test-AccountLocked) {
        $remaining = Get-LockoutRemainingMinutes
        Write-Host ""
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host "  |                    ACCOUNT LOCKED                                 |" -ForegroundColor Red
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "  [!] Akun terkunci. Silakan tunggu $remaining menit." -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  Tekan Enter untuk kembali..." -ForegroundColor Gray
        Read-Host | Out-Null
        return $false
    }
    
    $maxAttempts = 3
    $attempts = 0
    
    while ($attempts -lt $maxAttempts) {
        try {
            $credentials = Show-LoginMenu
            
            if ($null -eq $credentials) {
                # User cancelled
                Write-KuroLog "Login cancelled by user"
                return $false
            }
            
            $result = Test-OnlineCredential -Username $credentials.Username -Password $credentials.Password
            
            if ($result.Success) {
                Write-Host "  [OK] Login berhasil!" -ForegroundColor Green
                Write-KuroLog "Login successful for user: $($result.Username)"
                
                # Save session
                $script:CurrentUser = $result
                Save-LocalSession -SessionData $result
                
                Start-Sleep -Seconds 1
                return $true
            }
            else {
                $attempts++
                Write-Host ""
                Write-Host "  [FAIL] $($result.Error)" -ForegroundColor Red
                Write-Host ""
                Write-KuroLog "Login failed (attempt $attempts): $($result.Error)" -Level "WARNING"
                
                if ($result.Locked) {
                    return $false
                }
                
                if ($attempts -lt $maxAttempts) {
                    Write-Host "  Sisa percobaan: $($maxAttempts - $attempts)" -ForegroundColor Yellow
                    Write-Host ""
                    Write-Host "  [1] Coba lagi" -ForegroundColor White
                    Write-Host "  [2] Daftar akun baru" -ForegroundColor White
                    Write-Host ""
                    Write-Host "  Pilihan: " -ForegroundColor White -NoNewline
                    
                    $choice = Read-Host
                    if ($choice -eq "2") {
                        Show-RegisterLink
                    }
                }
            }
        } catch {
            Write-Host ""
            Write-Host "  [ERROR] $($_.Exception.Message)" -ForegroundColor Red
            Write-Host ""
            Write-KuroLog "Login error: $($_.Exception.Message)" -Level "ERROR"
            Start-Sleep -Seconds 2
            return $false
        }
    }
    
    Write-Host ""
    Write-Host "  [!] Terlalu banyak percobaan gagal." -ForegroundColor Red
    Write-KuroLog "Too many failed login attempts" -Level "WARNING"
    Start-Sleep -Seconds 2
    return $false
}

function Start-LicenseCheck {
    <#
    .SYNOPSIS
        Check license status and return unlock status
    .OUTPUTS
        Hashtable with IsUnlocked and license details
    #>
    
    Write-Host "  [*] Memeriksa status lisensi..." -ForegroundColor Cyan
    Write-KuroLog "Checking license status"
    
    try {
        if (-not $script:CurrentUser -or -not $script:CurrentUser.UserId) {
            Write-KuroLog "No current user for license check" -Level "ERROR"
            return @{
                Status = "ERROR"
                Error = "No user session"
                IsUnlocked = $false
            }
        }
        
        $licenseInfo = Get-LicenseStatus -UserId $script:CurrentUser.UserId
        $script:LicenseInfo = $licenseInfo
        
        Write-KuroLog "License status: $($licenseInfo.Status), Unlocked: $($licenseInfo.IsUnlocked)"
        
        Start-Sleep -Milliseconds 500
        
        return $licenseInfo
    } catch {
        Write-KuroLog "License check error: $($_.Exception.Message)" -Level "ERROR"
        return @{
            Status = "ERROR"
            Error = $_.Exception.Message
            IsUnlocked = $false
        }
    }
}

function Start-HardwareCheckFlow {
    <#
    .SYNOPSIS
        Perform hardware detection and determine optimization profile
    #>
    
    Write-KuroLog "Starting hardware check flow"
    
    try {
        Clear-Host
        Show-Banner
        
        Write-Host "  ==================================================================" -ForegroundColor Cyan
        Write-Host "                    HARDWARE DETECTION" -ForegroundColor Cyan
        Write-Host "  ==================================================================" -ForegroundColor Cyan
        Write-Host ""
        
        # Detect hardware
        $script:HardwareInfo = Get-SystemHardware
        
        # Check compatibility
        $compatibility = Test-HardwareCompatibility -HardwareInfo $script:HardwareInfo
        
        if (-not $compatibility.IsCompatible) {
            Write-Host ""
            Write-Host "  =====================================================================" -ForegroundColor Red
            Write-Host "  |              HARDWARE TIDAK KOMPATIBEL                            |" -ForegroundColor Red
            Write-Host "  =====================================================================" -ForegroundColor Red
            Write-Host ""
            foreach ($issue in $compatibility.Issues) {
                Write-Host "  [X] $issue" -ForegroundColor Red
            }
            Write-Host ""
            Write-Host "  Tekan Enter untuk kembali..." -ForegroundColor Yellow
            Read-Host | Out-Null
            Write-KuroLog "Hardware incompatible: $($compatibility.Issues -join ', ')" -Level "ERROR"
            return $false
        }
        
        # Show warnings if any
        if ($compatibility.Warnings.Count -gt 0) {
            foreach ($warning in $compatibility.Warnings) {
                Write-Host "  [!] $warning" -ForegroundColor Yellow
            }
            Write-Host ""
        }
        
        # Get optimization profile
        $script:OptimizationProfile = Get-OptimizationProfile -HardwareInfo $script:HardwareInfo
        
        # Show hardware report
        Show-HardwareReport -HardwareInfo $script:HardwareInfo -Profile $script:OptimizationProfile
        
        Write-Host "  Tekan Enter untuk melanjutkan..." -ForegroundColor Gray
        Read-Host | Out-Null
        
        Write-KuroLog "Hardware check passed, profile: $($script:OptimizationProfile.Profile)"
        return $true
        
    } catch {
        Write-Host ""
        Write-Host "  [ERROR] Hardware check failed: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host ""
        Write-KuroLog "Hardware check error: $($_.Exception.Message)" -Level "ERROR"
        Start-Sleep -Seconds 2
        return $false
    }
}

# ==============================================================================
# MAIN ENTRY POINT
# ==============================================================================

function Main {
    <#
    .SYNOPSIS
        Main application loop with full error handling
    #>
    
    Write-KuroLog "Kuro Override v$script:Version started"
    
    # Run precheck validation
    $precheck = Test-SystemRequirements
    if (-not (Show-PrecheckResults -Results $precheck)) {
        exit 1
    }
    
    # Check for crash recovery
    if (Test-CrashRecoveryNeeded) {
        Write-KuroLog "Crash recovery needed" -Level "WARNING"
        
        Clear-Host
        Write-Host ""
        Write-Host "  =====================================================================" -ForegroundColor Yellow
        Write-Host "  |              CRASH RECOVERY DETECTED                              |" -ForegroundColor Yellow
        Write-Host "  =====================================================================" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  [!] Sistem sebelumnya mengalami gangguan." -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  [1] Lanjutkan ke menu utama" -ForegroundColor White
        Write-Host "  [2] Bersihkan state dan mulai baru" -ForegroundColor White
        Write-Host ""
        Write-Host "  Pilihan: " -ForegroundColor White -NoNewline
        
        $choice = Read-Host
        if ($choice -eq "2") {
            Clear-WorkflowState | Out-Null
            Unregister-ResumeTask | Out-Null
            Write-KuroLog "State cleared by user"
        }
    }
    
    # Check for workflow resume
    $workflowState = Get-WorkflowState
    if ($workflowState) {
        Write-KuroLog "Resuming workflow from state: $($workflowState.Step)"
        
        Write-Host ""
        Write-Host "  [*] Mendeteksi workflow yang harus dilanjutkan..." -ForegroundColor Cyan
        Write-Host ""
        Start-Sleep -Seconds 2
        
        # Resume the workflow
        $resumeResult = Resume-GameModeWorkflow
        
        # Exit after resume completes (workflow handles returning to menu)
        exit 0
    }
    
    # Main application loop
    while ($true) {
        try {
            # === STEP 1: Show Banner and Login
            Show-Banner
            
            $loginSuccess = Start-LoginFlow
            
            if (-not $loginSuccess) {
                # User cancelled or failed login
                continue
            }
            
            # === STEP 2: Check License
            Show-Banner
            $licenseInfo = Start-LicenseCheck
            
            # === STEP 3: Show Menu based on License Status
            if ($licenseInfo.IsUnlocked) {
                # === UNLOCKED FLOW
                :unlockedMenu while ($true) {
                    Show-Banner
                    $menuChoice = Show-MainMenu-Unlocked -DaysRemaining $licenseInfo.DaysRemaining -ExpiryDate $licenseInfo.ExpiryDate -OfflineMode:$licenseInfo.OfflineMode
                    
                    switch ($menuChoice) {
                        "1" {
                            # POWERFULL GAMEE
                            Write-KuroLog "User selected POWERFULL GAMEE"
                            
                            # Hardware Check
                            $hwCheckPassed = Start-HardwareCheckFlow
                            if (-not $hwCheckPassed) { continue }
                            
                            # Start Complete Workflow
                            $workflowResult = Start-GameModeWorkflow -HardwareInfo $script:HardwareInfo `
                                -OptimizationProfile $script:OptimizationProfile `
                                -UserSession @{
                                    Username = $script:CurrentUser.Username
                                    UserId = $script:CurrentUser.UserId
                                }
                            
                            # If workflow fails, continue to menu
                            if (-not $workflowResult.Success) {
                                Write-Host "" 
                                Write-Host "  [ERROR] $($workflowResult.Message)" -ForegroundColor Red
                                Write-Host ""
                                Write-Host "  Tekan Enter untuk kembali ke menu..." -ForegroundColor Gray
                                Read-Host
                                continue
                            }
                        }
                        "2" {
                            # Back to Login
                            Write-KuroLog "User logged out"
                            Clear-LocalSession
                            break unlockedMenu
                        }
                        "3" {
                            # Close
                            Write-KuroLog "Application closed by user"
                            Clear-Host
                            Write-Host ""
                            Write-Host "  Terima kasih telah menggunakan Kuro Override!" -ForegroundColor Cyan
                            Write-Host ""
                            exit 0
                        }
                        default {
                            Write-Host "  [!] Pilihan tidak valid" -ForegroundColor Yellow
                            Start-Sleep -Seconds 1
                        }
                    }
                }
            }
            else {
                # === LOCKED FLOW
                :lockedMenu while ($true) {
                    Show-Banner
                    $menuChoice = Show-MainMenu-Locked
                    
                    switch ($menuChoice) {
                        "1" {
                            # Back to Login
                            Write-KuroLog "User returned to login from locked menu"
                            Clear-LocalSession
                            break lockedMenu
                        }
                        "2" {
                            # Close
                            Write-KuroLog "Application closed from locked menu"
                            Clear-Host
                            Write-Host ""
                            Write-Host "  Terima kasih telah menggunakan Kuro Override!" -ForegroundColor Cyan
                            Write-Host "  Jangan lupa aktivasi lisensi Anda!" -ForegroundColor Yellow
                            Write-Host ""
                            exit 0
                        }
                        default {
                            Write-Host "  [!] Pilihan tidak valid" -ForegroundColor Yellow
                            Start-Sleep -Seconds 1
                        }
                    }
                }
            }
        } catch {
            Write-KuroLog "Main loop error: $($_.Exception.Message)" -Level "CRITICAL"
            
            Write-Host ""
            Write-Host "  [CRITICAL ERROR] $($_.Exception.Message)" -ForegroundColor Red
            Write-Host ""
            Write-Host "  Aplikasi akan melanjutkan dalam 3 detik..." -ForegroundColor Yellow
            Start-Sleep -Seconds 3
        }
    }
}

# ==============================================================================
# START APPLICATION
# ==============================================================================

# Check if running as Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host "  |                   ADMINISTRATOR REQUIRED                          |" -ForegroundColor Red
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Script ini memerlukan hak Administrator." -ForegroundColor Yellow
    Write-Host "  Klik kanan dan pilih 'Run as Administrator'" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Tekan Enter untuk keluar..." -ForegroundColor Gray
    Read-Host | Out-Null
    exit 1
}

# Run main application
try {
    Main
} catch {
    Write-Host ""
    Write-Host "  [FATAL ERROR] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Stack Trace:" -ForegroundColor Gray
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  Tekan Enter untuk keluar..." -ForegroundColor Gray
    Read-Host | Out-Null
    exit 1
}
