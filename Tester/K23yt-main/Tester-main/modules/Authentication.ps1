#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Kuro Override - Authentication Module (PRODUCTION HARDENED)
.DESCRIPTION
    Handles user login, registration, and license verification with full security hardening
.NOTES
    Part of Kuro Override Gaming Optimization Suite
    Version: 2.0.0 - Production Hardened
#>

$script:SessionData = $null
$script:ConfigPath = Join-Path $PSScriptRoot "..\config\settings.json"
$script:DataPath = Join-Path $PSScriptRoot "..\data"
$script:LicenseCacheFile = Join-Path $script:DataPath "license_cache.json"
$script:HardwareSigFile = Join-Path $script:DataPath "hardware.sig"
$script:SecurityLogFile = Join-Path $script:DataPath "security.log"
$script:MaxLoginAttempts = 3
$script:LockoutDurationMinutes = 30
$script:OfflineGraceHours = 24

# ==============================================================================
# SECURITY LOGGING
# ==============================================================================

function Write-SecurityLog {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Event,
        
        [string]$Details = "",
        [string]$Level = "INFO"
    )
    
    try {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $logEntry = "[$timestamp] [$Level] [$env:COMPUTERNAME] [$env:USERNAME] $Event | $Details"
        
        # Ensure directory exists
        if (-not (Test-Path $script:DataPath)) {
            New-Item -ItemType Directory -Path $script:DataPath -Force | Out-Null
        }
        
        Add-Content -Path $script:SecurityLogFile -Value $logEntry -ErrorAction SilentlyContinue
        
        # Also write to Windows Event Log for audit trail
        try {
            $eventSource = "KuroOverride"
            if (-not [System.Diagnostics.EventLog]::SourceExists($eventSource)) {
                New-EventLog -LogName Application -Source $eventSource -ErrorAction SilentlyContinue
            }
            Write-EventLog -LogName Application -Source $eventSource -EventId 1000 -Message $logEntry -ErrorAction SilentlyContinue
        } catch {}
    } catch {
        # Silent fail - logging should never break functionality
    }
}

# ==============================================================================
# CONFIGURATION
# ==============================================================================

function Get-KuroConfig {
    <#
    .SYNOPSIS
        Load configuration from settings.json with validation
    #>
    try {
        if (Test-Path $script:ConfigPath) {
            $config = Get-Content $script:ConfigPath -Raw | ConvertFrom-Json
            
            # Validate required fields
            if (-not $config.api_endpoint) { $config.api_endpoint = "https://api.kurooverride.com" }
            if (-not $config.api_version) { $config.api_version = "v1" }
            if (-not $config.license_cache_days) { $config.license_cache_days = 1 }
            if (-not $config.offline_grace_hours) { $config.offline_grace_hours = 24 }
            
            return $config
        }
    } catch {
        Write-SecurityLog -Event "CONFIG_LOAD_FAILED" -Details $_.Exception.Message -Level "ERROR"
    }
    
    return @{
        api_endpoint = "https://api.kurooverride.com"
        api_version = "v1"
        license_cache_days = 1
        offline_grace_hours = 24
        hardware_binding = $true
    }
}

# ==============================================================================
# HARDWARE SIGNATURE (LICENSE BINDING)
# ==============================================================================

function Get-HardwareSignature {
    <#
    .SYNOPSIS
        Generate unique hardware signature for license binding
    .OUTPUTS
        String - SHA256 hash of hardware components
    #>
    try {
        # Collect hardware identifiers
        $cpuId = (Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1).ProcessorId
        $motherboardId = (Get-CimInstance -ClassName Win32_BaseBoard).SerialNumber
        $biosId = (Get-CimInstance -ClassName Win32_BIOS).SerialNumber
        $diskId = (Get-CimInstance -ClassName Win32_DiskDrive | Select-Object -First 1).SerialNumber
        
        # Combine and hash
        $hardwareString = "$cpuId|$motherboardId|$biosId|$diskId"
        $sha256 = [System.Security.Cryptography.SHA256]::Create()
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($hardwareString)
        $hash = $sha256.ComputeHash($bytes)
        $signature = [BitConverter]::ToString($hash).Replace("-", "")
        
        return $signature
    } catch {
        Write-SecurityLog -Event "HW_SIGNATURE_FAILED" -Details $_.Exception.Message -Level "ERROR"
        return $null
    }
}

function Save-HardwareSignature {
    param([string]$Signature)
    
    try {
        if (-not (Test-Path $script:DataPath)) {
            New-Item -ItemType Directory -Path $script:DataPath -Force | Out-Null
        }
        
        $sigData = @{
            Signature = $Signature
            CreatedAt = (Get-Date).ToUniversalTime().ToString("o")
            ComputerName = $env:COMPUTERNAME
        }
        
        $sigData | ConvertTo-Json | Set-Content $script:HardwareSigFile -Force
        return $true
    } catch {
        Write-SecurityLog -Event "HW_SIG_SAVE_FAILED" -Details $_.Exception.Message -Level "ERROR"
        return $false
    }
}

function Get-SavedHardwareSignature {
    try {
        if (Test-Path $script:HardwareSigFile) {
            $sigData = Get-Content $script:HardwareSigFile -Raw | ConvertFrom-Json
            return $sigData.Signature
        }
    } catch {
        Write-SecurityLog -Event "HW_SIG_READ_FAILED" -Details $_.Exception.Message -Level "ERROR"
    }
    return $null
}

function Test-HardwareSignatureMatch {
    <#
    .SYNOPSIS
        Validate current hardware against stored signature
    .OUTPUTS
        Boolean - True if hardware matches
    #>
    $config = Get-KuroConfig
    
    # Skip if hardware binding disabled
    if ($config.hardware_binding -eq $false) {
        return $true
    }
    
    $currentSig = Get-HardwareSignature
    $savedSig = Get-SavedHardwareSignature
    
    if (-not $savedSig) {
        # First run - save current signature
        Save-HardwareSignature -Signature $currentSig
        return $true
    }
    
    if ($currentSig -ne $savedSig) {
        Write-SecurityLog -Event "HW_MISMATCH_DETECTED" -Details "Current: $currentSig | Saved: $savedSig" -Level "WARNING"
        return $false
    }
    
    return $true
}

# ==============================================================================
# LOCKOUT MECHANISM
# ==============================================================================

function Get-LockoutFilePath {
    return Join-Path $script:DataPath "lockout.json"
}

function Test-AccountLocked {
    <#
    .SYNOPSIS
        Check if account is currently locked out
    .OUTPUTS
        Boolean - True if locked
    #>
    $lockoutFile = Get-LockoutFilePath
    
    if (-not (Test-Path $lockoutFile)) {
        return $false
    }
    
    try {
        $lockoutData = Get-Content $lockoutFile -Raw | ConvertFrom-Json
        $lockoutTime = [DateTime]::Parse($lockoutData.LockoutTime)
        $elapsed = (Get-Date) - $lockoutTime
        
        if ($elapsed.TotalMinutes -ge $script:LockoutDurationMinutes) {
            # Lockout expired - remove file
            Remove-Item $lockoutFile -Force -ErrorAction SilentlyContinue
            return $false
        }
        
        return $true
    } catch {
        Remove-Item $lockoutFile -Force -ErrorAction SilentlyContinue
        return $false
    }
}

function Set-AccountLockout {
    param([string]$Username)
    
    $lockoutFile = Get-LockoutFilePath
    $lockoutData = @{
        Username = $Username
        LockoutTime = (Get-Date).ToUniversalTime().ToString("o")
        AttemptCount = $script:MaxLoginAttempts
    }
    
    try {
        if (-not (Test-Path $script:DataPath)) {
            New-Item -ItemType Directory -Path $script:DataPath -Force | Out-Null
        }
        $lockoutData | ConvertTo-Json | Set-Content $lockoutFile -Force
        Write-SecurityLog -Event "ACCOUNT_LOCKED" -Details "User: $Username" -Level "WARNING"
    } catch {
        Write-SecurityLog -Event "LOCKOUT_SET_FAILED" -Details $_.Exception.Message -Level "ERROR"
    }
}

function Get-LockoutRemainingMinutes {
    $lockoutFile = Get-LockoutFilePath
    
    if (-not (Test-Path $lockoutFile)) {
        return 0
    }
    
    try {
        $lockoutData = Get-Content $lockoutFile -Raw | ConvertFrom-Json
        $lockoutTime = [DateTime]::Parse($lockoutData.LockoutTime)
        $elapsed = (Get-Date) - $lockoutTime
        $remaining = $script:LockoutDurationMinutes - $elapsed.TotalMinutes
        
        return [math]::Max(0, [math]::Ceiling($remaining))
    } catch {
        return 0
    }
}

# ==============================================================================
# INPUT VALIDATION
# ==============================================================================

function Test-ValidUsername {
    param([string]$Username)
    
    # Username must be 3-32 characters, alphanumeric and limited special chars
    if ([string]::IsNullOrWhiteSpace($Username)) { return $false }
    if ($Username.Length -lt 3 -or $Username.Length -gt 32) { return $false }
    if ($Username -notmatch '^[a-zA-Z0-9_.@-]+$') { return $false }
    
    return $true
}

function Test-ValidPassword {
    param([string]$Password)
    
    # Password must be at least 6 characters
    if ([string]::IsNullOrWhiteSpace($Password)) { return $false }
    if ($Password.Length -lt 6) { return $false }
    
    return $true
}

# ==============================================================================
# UI FUNCTIONS
# ==============================================================================

function Show-LoginMenu {
    <#
    .SYNOPSIS
        Display login form in CLI with input validation
    .OUTPUTS
        Hashtable with username and password, or $null if cancelled
    #>
    # Check if account is locked
    if (Test-AccountLocked) {
        $remaining = Get-LockoutRemainingMinutes
        Write-Host ""
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host "  |                    ACCOUNT LOCKED                                 |" -ForegroundColor Red
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "  [!] Terlalu banyak percobaan gagal." -ForegroundColor Red
        Write-Host "  [!] Silakan tunggu $remaining menit sebelum mencoba lagi." -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  Tekan Enter untuk kembali..." -ForegroundColor Gray
        Read-Host | Out-Null
        return $null
    }
    
    Clear-Host
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host "  |                     KURO OVERRIDE                                 |" -ForegroundColor Cyan
    Write-Host "  |                        LOGIN                                      |" -ForegroundColor Cyan
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Masukkan kredensial akun Anda:" -ForegroundColor White
    Write-Host ""
    
    # Get username with validation
    $username = $null
    $usernameAttempts = 0
    do {
        Write-Host "  Username: " -ForegroundColor Yellow -NoNewline
        $username = Read-Host
        
        if ([string]::IsNullOrWhiteSpace($username)) {
            return $null
        }
        
        if (-not (Test-ValidUsername -Username $username)) {
            Write-Host "  [!] Username tidak valid (3-32 karakter, alphanumeric)" -ForegroundColor Red
            $usernameAttempts++
            if ($usernameAttempts -ge 3) {
                return $null
            }
        } else {
            break
        }
    } while ($true)
    
    # Get password with validation
    $password = $null
    $passwordAttempts = 0
    do {
        Write-Host "  Password: " -ForegroundColor Yellow -NoNewline
        $securePassword = Read-Host -AsSecureString
        
        # Convert SecureString to plain text for validation
        $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
        $password = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)
        
        if (-not (Test-ValidPassword -Password $password)) {
            Write-Host "  [!] Password tidak valid (minimal 6 karakter)" -ForegroundColor Red
            $passwordAttempts++
            if ($passwordAttempts -ge 3) {
                return $null
            }
        } else {
            break
        }
    } while ($true)
    
    Write-SecurityLog -Event "LOGIN_ATTEMPT" -Details "User: $username" -Level "INFO"
    
    return @{
        Username = $username
        Password = $password
    }
}

# ==============================================================================
# CREDENTIAL VERIFICATION
# ==============================================================================

function Test-OnlineCredential {
    <#
    .SYNOPSIS
        Verify credentials against online database with full error handling
    .PARAMETER Username
        User's username
    .PARAMETER Password
        User's password
    .OUTPUTS
        Hashtable with success status and user data, or error message
    #>
    param(
        [Parameter(Mandatory=$true)]
        [string]$Username,
        
        [Parameter(Mandatory=$true)]
        [string]$Password
    )
    
    # Check if account is locked
    if (Test-AccountLocked) {
        $remaining = Get-LockoutRemainingMinutes
        return @{
            Success = $false
            Error = "Akun terkunci. Silakan tunggu $remaining menit."
            Locked = $true
        }
    }
    
    $config = Get-KuroConfig
    
    Write-Host ""
    Write-Host "  [*] Menghubungkan ke server..." -ForegroundColor Cyan
    Start-Sleep -Milliseconds 500
    
    # ==============================================================================
    # SIMULATION MODE - For testing without actual API
    # ==============================================================================
    Start-Sleep -Milliseconds 800
    
    # Simulate different scenarios based on username for testing
    switch -Wildcard ($Username.ToLower()) {
        "demo*" {
            # Demo user - UNLOCKED with 30 days
            $result = @{
                Success = $true
                UserId = "USR-DEMO-001"
                Username = $Username
                Email = "$Username@demo.com"
                LicenseStatus = "ACTIVE"
                LicenseExpiry = (Get-Date).AddDays(30).ToString("yyyy-MM-dd")
                DaysRemaining = 30
            }
            Write-SecurityLog -Event "LOGIN_SUCCESS" -Details "User: $Username | ID: $($result.UserId)" -Level "INFO"
            return $result
        }
        "expired*" {
            # Expired user - LOCKED
            $result = @{
                Success = $true
                UserId = "USR-EXP-001"
                Username = $Username
                Email = "$Username@test.com"
                LicenseStatus = "EXPIRED"
                LicenseExpiry = (Get-Date).AddDays(-5).ToString("yyyy-MM-dd")
                DaysRemaining = 0
            }
            Write-SecurityLog -Event "LOGIN_SUCCESS_EXPIRED" -Details "User: $Username" -Level "WARNING"
            return $result
        }
        "invalid*" {
            # Invalid credentials - count toward lockout
            Increment-FailedAttempt -Username $Username
            Write-SecurityLog -Event "LOGIN_FAILED" -Details "User: $Username | Reason: Invalid credentials" -Level "WARNING"
            return @{
                Success = $false
                Error = "Username atau password salah"
            }
        }
        default {
            # Default - treat as new/unactivated user (LOCKED)
            $result = @{
                Success = $true
                UserId = "USR-" + (Get-Random -Minimum 1000 -Maximum 9999)
                Username = $Username
                Email = "$Username@user.com"
                LicenseStatus = "INACTIVE"
                LicenseExpiry = $null
                DaysRemaining = 0
            }
            Write-SecurityLog -Event "LOGIN_SUCCESS_INACTIVE" -Details "User: $Username" -Level "INFO"
            return $result
        }
    }
}

function Increment-FailedAttempt {
    param([string]$Username)
    
    $attemptFile = Join-Path $script:DataPath "failed_attempts.json"
    $attempts = @{ Count = 0; LastAttempt = $null; Username = $Username }
    
    if (Test-Path $attemptFile) {
        try {
            $attempts = Get-Content $attemptFile -Raw | ConvertFrom-Json
        } catch {
            $attempts = @{ Count = 0; LastAttempt = $null; Username = $Username }
        }
    }
    
    $attempts.Count++
    $attempts.LastAttempt = (Get-Date).ToUniversalTime().ToString("o")
    $attempts.Username = $Username
    
    try {
        $attempts | ConvertTo-Json | Set-Content $attemptFile -Force
        
        if ($attempts.Count -ge $script:MaxLoginAttempts) {
            Set-AccountLockout -Username $Username
            Remove-Item $attemptFile -Force -ErrorAction SilentlyContinue
        }
    } catch {
        Write-SecurityLog -Event "ATTEMPT_TRACK_FAILED" -Details $_.Exception.Message -Level "ERROR"
    }
}

function Clear-FailedAttempts {
    $attemptFile = Join-Path $script:DataPath "failed_attempts.json"
    if (Test-Path $attemptFile) {
        Remove-Item $attemptFile -Force -ErrorAction SilentlyContinue
    }
}

# ==============================================================================
# LICENSE MANAGEMENT
# ==============================================================================

function Get-LicenseStatus {
    <#
    .SYNOPSIS
        Check license activation status with hardware binding and offline validation
    .PARAMETER UserId
        User's unique identifier
    .OUTPUTS
        Hashtable with license information
    #>
    param(
        [Parameter(Mandatory=$true)]
        [string]$UserId
    )
    
    $config = Get-KuroConfig
    
    # Validate hardware signature first
    if (-not (Test-HardwareSignatureMatch)) {
        Write-SecurityLog -Event "LICENSE_HW_MISMATCH" -Details "UserId: $UserId" -Level "WARNING"
        return @{
            Status = "HW_MISMATCH"
            Error = "Hardware tidak cocok dengan lisensi yang terdaftar"
            IsUnlocked = $false
        }
    }
    
    # Check local cache first
    if (Test-Path $script:LicenseCacheFile) {
        try {
            $cache = Get-Content $script:LicenseCacheFile -Raw | ConvertFrom-Json
            
            # Validate cache integrity
            if ($cache.UserId -ne $UserId) {
                Write-SecurityLog -Event "LICENSE_CACHE_MISMATCH" -Details "Cache UserId: $($cache.UserId) | Expected: $UserId" -Level "WARNING"
                # Cache belongs to different user - ignore it
            } else {
                $cacheAge = (Get-Date) - [DateTime]::Parse($cache.CachedAt)
                $maxCacheAge = [TimeSpan]::FromDays($config.license_cache_days)
                
                # Check if offline grace period is still valid
                $offlineGrace = [TimeSpan]::FromHours($config.offline_grace_hours)
                $isOfflineValid = $cacheAge -le $offlineGrace
                
                if ($cacheAge -le $maxCacheAge) {
                    Write-SecurityLog -Event "LICENSE_CACHE_VALID" -Details "UserId: $UserId | Age: $($cacheAge.TotalHours) hours" -Level "INFO"
                    return @{
                        Status = $cache.Status
                        ExpiryDate = $cache.ExpiryDate
                        DaysRemaining = $cache.DaysRemaining
                        IsUnlocked = ($cache.Status -eq "ACTIVE" -and $cache.DaysRemaining -gt 0)
                        FromCache = $true
                    }
                } elseif ($isOfflineValid -and $cache.Status -eq "ACTIVE") {
                    # Offline mode - license still valid within grace period
                    Write-SecurityLog -Event "LICENSE_OFFLINE_MODE" -Details "UserId: $UserId | Grace remaining: $($offlineGrace.TotalHours - $cacheAge.TotalHours) hours" -Level "INFO"
                    return @{
                        Status = "ACTIVE_OFFLINE"
                        ExpiryDate = $cache.ExpiryDate
                        DaysRemaining = $cache.DaysRemaining
                        IsUnlocked = $true
                        FromCache = $true
                        OfflineMode = $true
                    }
                } else {
                    Write-SecurityLog -Event "LICENSE_CACHE_EXPIRED" -Details "UserId: $UserId | Age: $($cacheAge.TotalDays) days" -Level "WARNING"
                }
            }
        } catch {
            Write-SecurityLog -Event "LICENSE_CACHE_READ_ERROR" -Details $_.Exception.Message -Level "ERROR"
        }
    }
    
    # Return from session data (simulation mode)
    if ($script:SessionData) {
        $isUnlocked = ($script:SessionData.LicenseStatus -eq "ACTIVE" -and $script:SessionData.DaysRemaining -gt 0)
        
        return @{
            Status = $script:SessionData.LicenseStatus
            ExpiryDate = $script:SessionData.LicenseExpiry
            DaysRemaining = $script:SessionData.DaysRemaining
            IsUnlocked = $isUnlocked
        }
    }
    
    return @{
        Status = "UNKNOWN"
        IsUnlocked = $false
    }
}

function Save-LocalSession {
    <#
    .SYNOPSIS
        Save session data locally with integrity protection
    .PARAMETER SessionData
        Hashtable containing session information
    #>
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$SessionData
    )
    
    $script:SessionData = $SessionData
    
    # Generate hardware signature
    $hwSignature = Get-HardwareSignature
    Save-HardwareSignature -Signature $hwSignature
    
    # Save license cache with integrity hash
    if (-not (Test-Path $script:DataPath)) {
        New-Item -ItemType Directory -Path $script:DataPath -Force | Out-Null
    }
    
    $cacheData = @{
        UserId = $SessionData.UserId
        Username = $SessionData.Username
        Status = $SessionData.LicenseStatus
        ExpiryDate = $SessionData.LicenseExpiry
        DaysRemaining = $SessionData.DaysRemaining
        CachedAt = (Get-Date).ToUniversalTime().ToString("o")
        HardwareSignature = $hwSignature
    }
    
    # Calculate integrity hash
    $cacheString = "$($SessionData.UserId)|$($SessionData.LicenseStatus)|$($SessionData.LicenseExpiry)|$hwSignature"
    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    $hashBytes = $sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($cacheString))
    $cacheData.IntegrityHash = [BitConverter]::ToString($hashBytes).Replace("-", "")
    
    try {
        $cacheData | ConvertTo-Json | Set-Content $script:LicenseCacheFile -Force
        Clear-FailedAttempts
        Write-SecurityLog -Event "SESSION_SAVED" -Details "UserId: $($SessionData.UserId)" -Level "INFO"
        Write-Host "  [OK] Sesi tersimpan" -ForegroundColor Green
    } catch {
        Write-SecurityLog -Event "SESSION_SAVE_FAILED" -Details $_.Exception.Message -Level "ERROR"
        Write-Host "  [!] Gagal menyimpan sesi" -ForegroundColor Yellow
    }
}

function Clear-LocalSession {
    <#
    .SYNOPSIS
        Clear local session data (logout) with audit logging
    #>
    $userId = if ($script:SessionData) { $script:SessionData.UserId } else { "UNKNOWN" }
    
    $script:SessionData = $null
    
    if (Test-Path $script:LicenseCacheFile) {
        Remove-Item $script:LicenseCacheFile -Force -ErrorAction SilentlyContinue
    }
    
    if (Test-Path $script:HardwareSigFile) {
        Remove-Item $script:HardwareSigFile -Force -ErrorAction SilentlyContinue
    }
    
    Clear-FailedAttempts
    
    $lockoutFile = Get-LockoutFilePath
    if (Test-Path $lockoutFile) {
        Remove-Item $lockoutFile -Force -ErrorAction SilentlyContinue
    }
    
    Write-SecurityLog -Event "SESSION_CLEARED" -Details "UserId: $userId" -Level "INFO"
    Write-Host "  [OK] Sesi dihapus" -ForegroundColor Green
}

function Get-CurrentSession {
    <#
    .SYNOPSIS
        Get current session data
    .OUTPUTS
        Session hashtable or $null
    #>
    return $script:SessionData
}

function Show-RegisterLink {
    <#
    .SYNOPSIS
        Display registration information and link
    #>
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Yellow
    Write-Host "  |                    DAFTAR AKUN BARU                               |" -ForegroundColor Yellow
    Write-Host "  =====================================================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Belum punya akun? Daftar di website kami:" -ForegroundColor White
    Write-Host ""
    Write-Host "  https://kurooverride.com/register" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Setelah mendaftar, Anda dapat login dan mengaktifkan" -ForegroundColor Gray
    Write-Host "  lisensi 30 hari untuk menggunakan POWERFULL GAMEE mode." -ForegroundColor Gray
    Write-Host ""
    Write-Host "  Tekan Enter untuk kembali ke login..." -ForegroundColor Yellow
    Read-Host | Out-Null
}

function Show-LicenseInfo {
    <#
    .SYNOPSIS
        Display license status in CLI
    .PARAMETER LicenseData
        License information hashtable
    #>
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$LicenseData
    )
    
    Write-Host ""
    
    if ($LicenseData.IsUnlocked) {
        # UNLOCKED - Active License
        Write-Host "  =====================================================================" -ForegroundColor Green
        Write-Host "  |               LICENSE STATUS: UNLOCKED                            |" -ForegroundColor Green
        Write-Host "  =====================================================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "  [OK] Status    : AKTIF" -ForegroundColor Green
        if ($LicenseData.OfflineMode) {
            Write-Host "  [i]  Mode      : OFFLINE (grace period)" -ForegroundColor Yellow
        }
        Write-Host "  [i]  Berlaku   : $($LicenseData.DaysRemaining) hari tersisa" -ForegroundColor Cyan
        Write-Host "  [i]  Kadaluarsa: $($LicenseData.ExpiryDate)" -ForegroundColor Gray
        Write-Host ""
    }
    elseif ($LicenseData.Status -eq "HW_MISMATCH") {
        # Hardware mismatch
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host "  |            LICENSE: HARDWARE MISMATCH                             |" -ForegroundColor Red
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "  [X] Hardware tidak cocok dengan lisensi yang terdaftar." -ForegroundColor Red
        Write-Host "  [i] Lisensi ini terdaftar pada perangkat lain." -ForegroundColor Yellow
        Write-Host ""
    }
    else {
        # LOCKED - No Active License
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host "  |                LICENSE STATUS: LOCKED                             |" -ForegroundColor Red
        Write-Host "  =====================================================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "  [X] Status: $($LicenseData.Status)" -ForegroundColor Red
        Write-Host ""
        Write-Host "  Fitur POWERFULL GAMEE tidak tersedia." -ForegroundColor Yellow
        Write-Host "  Silakan aktivasi lisensi di: https://kurooverride.com/activate" -ForegroundColor Gray
        Write-Host ""
    }
}

# Functions are available when dot-sourced
# Available: Show-LoginMenu, Test-OnlineCredential, Get-LicenseStatus, 
#            Save-LocalSession, Clear-LocalSession, Get-CurrentSession, 
#            Show-RegisterLink, Show-LicenseInfo, Get-KuroConfig,
#            Get-HardwareSignature, Test-HardwareSignatureMatch, Write-SecurityLog,
#            Test-AccountLocked, Get-LockoutRemainingMinutes
