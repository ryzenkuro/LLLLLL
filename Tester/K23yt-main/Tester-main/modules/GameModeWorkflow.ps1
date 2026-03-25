<#
.SYNOPSIS
    Game Mode Workflow Orchestrator for Kuro Override (PRODUCTION HARDENED)
    
.DESCRIPTION
    Orchestrates the complete game mode workflow including:
    - Restore point creation with validation
    - Game mode optimization execution
    - Post-reboot resumption
    - System restoration
    - Crash recovery
    - Timeout protection
    
.NOTES
    Author: Kuro Override Team
    Version: 2.0.0 - Production Hardened
#>

#Requires -RunAsAdministrator

# Import required modules
$script:ModulesPath = Split-Path $PSScriptRoot -Parent
$script:ModulesPath = Join-Path $script:ModulesPath "modules"

. (Join-Path $script:ModulesPath "StateManager.ps1")
. (Join-Path $script:ModulesPath "Notification.ps1")

# ==============================================================================
# CONSTANTS
# ==============================================================================

$script:ScriptPath = Split-Path $PSScriptRoot -Parent
$script:RestorePointScript = Join-Path $script:ScriptPath "RESTORE_POINT_SYSTEM.ps1"
$script:GameModeScript = Join-Path $script:ScriptPath "GameMode_ULTRA_MAXPERF_FINAL.ps1"
$script:ResumeScript = Join-Path $script:ScriptPath "ResumeWorkflow.ps1"

# Timeout constants (in seconds)
$script:Timeout = @{
    RestorePointCreation = 600      # 10 minutes
    GameModeOptimization = 300      # 5 minutes
    UserInput = 3600                # 1 hour
    RebootDelay = 10
    PostRebootStabilization = 30
}

# Retry constants
$script:MaxRetries = 3

# ==============================================================================
# LOGGING
# ==============================================================================

function Write-WorkflowLog {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,
        
        [ValidateSet("INFO", "WARNING", "ERROR", "CRITICAL")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [WORKFLOW] [$Level] $Message"
    
    try {
        $logDir = "C:\KuroRestorePoint"
        if (-not (Test-Path $logDir)) {
            New-Item -Path $logDir -ItemType Directory -Force | Out-Null
        }
        Add-Content -Path (Join-Path $logDir "workflow.log") -Value $logMessage -ErrorAction SilentlyContinue
    } catch {}
    
    # Also write to state log
    Write-StateLog -Message $Message -Level $Level
}

# ==============================================================================
# NOTIFICATION FUNCTIONS
# ==============================================================================

function Show-WorkflowNotification {
    <#
    .SYNOPSIS
        Display step-specific notifications for the workflow
    
    .PARAMETER Step
        Current workflow step
    
    .PARAMETER AdditionalInfo
        Optional additional information to display
    #>
    
    param(
        [Parameter(Mandatory=$true)]
        [ValidateSet("PreBackup", "PostBackup", "PostOptimization", "InGame", "PostRestore", "Complete", "Error")]
        [string]$Step,
        
        [Parameter(Mandatory=$false)]
        [string]$AdditionalInfo = ""
    )
    
    Clear-Host
    Write-Host ""
    Write-Host "  #================================================================#" -ForegroundColor Cyan
    Write-Host "  |                                                                |" -ForegroundColor Cyan
    Write-Host "  |              KURO OVERRIDE - POWERFULL GAMEE                   |" -ForegroundColor Cyan
    Write-Host "  |                                                                |" -ForegroundColor Cyan
    Write-Host "  #================================================================#" -ForegroundColor Cyan
    Write-Host ""
    
    switch ($Step) {
        "PreBackup" {
            Write-Host "  [*] Mempersiapkan restore point..." -ForegroundColor Yellow
            Write-Host "  [*] Mohon tunggu, proses ini mungkin memakan beberapa menit" -ForegroundColor Gray
        }
        "PostBackup" {
            Write-Host "  [[OK]] Restore point ready, siap untuk menjalankan powerfull game" -ForegroundColor Green
            Write-Host ""
            Write-Host "  [*] Restore point telah dibuat di:" -ForegroundColor Cyan
            if ($AdditionalInfo) {
                Write-Host "      $AdditionalInfo" -ForegroundColor White
            }
        }
        "PostOptimization" {
            Write-Host "  [[OK]] Gamemode ready, system reboot" -ForegroundColor Green
            Write-Host ""
            Write-Host "  [*] Optimisasi selesai!" -ForegroundColor Cyan
            Write-Host "  [*] System akan reboot dalam $($script:Timeout.RebootDelay) detik..." -ForegroundColor Yellow
            Write-Host ""
            Write-Host "  [!] Jangan matikan komputer!" -ForegroundColor Red
        }
        "InGame" {
            Write-Host "  [[OK]] Ready for game!" -ForegroundColor Green
            Write-Host ""
            Write-Host "  #================================================================#" -ForegroundColor Green
            Write-Host "  |                                                                |" -ForegroundColor Green
            Write-Host "  |  Sistem telah dioptimasi untuk performa gaming maksimal!      |" -ForegroundColor Green
            Write-Host "  |                                                                |" -ForegroundColor Green
            Write-Host "  |  INSTRUKSI:                                                    |" -ForegroundColor Green
            Write-Host "  |  - Silahkan MINIMIZE window ini (jangan di-close!)            |" -ForegroundColor Yellow
            Write-Host "  |  - Jalankan game Anda seperti biasa                           |" -ForegroundColor White
            Write-Host "  |  - Jika sudah selesai gaming, kembali ke window ini           |" -ForegroundColor White
            Write-Host "  |  - Ketik angka 1 untuk kembali ke normal                      |" -ForegroundColor White
            Write-Host "  |                                                                |" -ForegroundColor Green
            Write-Host "  #================================================================#" -ForegroundColor Green
        }
        "PostRestore" {
            Write-Host "  [[OK]] Restore point sudah selesai, system akan restart" -ForegroundColor Green
            Write-Host ""
            Write-Host "  [*] Sistem sedang dikembalikan ke kondisi normal..." -ForegroundColor Cyan
            Write-Host "  [*] System akan restart dalam $($script:Timeout.RebootDelay) detik..." -ForegroundColor Yellow
            Write-Host ""
            Write-Host "  [!] Jangan matikan komputer!" -ForegroundColor Red
        }
        "Complete" {
            Write-Host "  [[OK]] Selesai restore point" -ForegroundColor Green
            Write-Host ""
            Write-Host "  #================================================================#" -ForegroundColor Green
            Write-Host "  |                                                                |" -ForegroundColor Green
            Write-Host "  |  Sistem telah dikembalikan ke kondisi normal!                 |" -ForegroundColor Green
            Write-Host "  |                                                                |" -ForegroundColor Green
            Write-Host "  |  Terima kasih telah menggunakan POWERFULL GAMEE mode!         |" -ForegroundColor Cyan
            Write-Host "  |                                                                |" -ForegroundColor Green
            Write-Host "  #================================================================#" -ForegroundColor Green
            Write-Host ""
            Write-Host "  Tekan Enter untuk kembali ke menu utama..." -ForegroundColor Gray
        }
        "Error" {
            Write-Host "  [X] Terjadi kesalahan!" -ForegroundColor Red
            Write-Host ""
            if ($AdditionalInfo) {
                Write-Host "  Error: $AdditionalInfo" -ForegroundColor Red
            }
            Write-Host ""
            Write-Host "  Tekan Enter untuk kembali ke menu..." -ForegroundColor Gray
        }
    }
    
    Write-Host ""
}

# ==============================================================================
# RESTORE POINT VALIDATION
# ==============================================================================

function Test-RestorePointValid {
    <#
    .SYNOPSIS
        Validate that restore point was created successfully
    .PARAMETER RestorePointPath
        Path to restore point directory
    .OUTPUTS
        Boolean - True if valid
    #>
    param([string]$RestorePointPath)
    
    if (-not $RestorePointPath) {
        Write-WorkflowLog "Restore point path is null or empty" -Level "ERROR"
        return $false
    }
    
    if (-not (Test-Path $RestorePointPath)) {
        Write-WorkflowLog "Restore point directory not found: $RestorePointPath" -Level "ERROR"
        return $false
    }
    
    # Check for required files
    $requiredFiles = @(
        "Services_Backup.json",
        "Registry_Backup.json",
        "RESTORE_SYSTEM.ps1"
    )
    
    foreach ($file in $requiredFiles) {
        $filePath = Join-Path $RestorePointPath $file
        if (-not (Test-Path $filePath)) {
            Write-WorkflowLog "Required file missing: $file" -Level "ERROR"
            return $false
        }
    }
    
    # Validate JSON files
    try {
        $servicesFile = Join-Path $RestorePointPath "Services_Backup.json"
        $servicesData = Get-Content $servicesFile -Raw | ConvertFrom-Json
        if (-not $servicesData -or $servicesData.Count -eq 0) {
            Write-WorkflowLog "Services backup is empty" -Level "ERROR"
            return $false
        }
    } catch {
        Write-WorkflowLog "Failed to validate services backup: $($_.Exception.Message)" -Level "ERROR"
        return $false
    }
    
    Write-WorkflowLog "Restore point validation passed: $RestorePointPath"
    return $true
}

# ==============================================================================
# WORKFLOW FUNCTIONS
# ==============================================================================

function Start-GameModeWorkflow {
    <#
    .SYNOPSIS
        Start the complete game mode workflow with full error handling
    
    .PARAMETER HardwareInfo
        Hardware information from hardware check
    
    .PARAMETER OptimizationProfile
        Optimization profile determined for this hardware
    
    .PARAMETER UserSession
        User session data
    
    .OUTPUTS
        Hashtable with Success and Message
    #>
    
    param(
        [Parameter(Mandatory=$false)]
        [hashtable]$HardwareInfo = @{},
        
        [Parameter(Mandatory=$false)]
        [hashtable]$OptimizationProfile = @{},
        
        [Parameter(Mandatory=$false)]
        [hashtable]$UserSession = @{}
    )
    
    $workflowStartTime = Get-Date
    Write-WorkflowLog "Starting game mode workflow for user: $($UserSession.Username)"
    
    try {
        # Pre-check: Verify we can write state
        $stateCheck = Save-WorkflowState -Step "PreBackup" -UserSession $UserSession
        if (-not $stateCheck.Success) {
            throw "State management check failed: $($stateCheck.Message)"
        }
        
        # STEP 1: Create Restore Point
        Show-WorkflowNotification -Step "PreBackup"
        Write-WorkflowLog "Creating restore point..."
        
        $restorePointPath = $null
        $restoreScriptPath = $null
        $retryCount = 0
        $restoreSuccess = $false
        
        while ($retryCount -lt $script:MaxRetries -and -not $restoreSuccess) {
            try {
                # Execute restore point creation with timeout
                $job = Start-Job -ScriptBlock {
                    param($scriptPath)
                    & $scriptPath -NonInteractive
                } -ArgumentList $script:RestorePointScript
                
                $jobResult = $job | Wait-Job -Timeout $script:Timeout.RestorePointCreation
                
                if (-not $jobResult) {
                    Stop-Job $job -ErrorAction SilentlyContinue
                    Remove-Job $job -ErrorAction SilentlyContinue
                    throw "Restore point creation timed out after $($script:Timeout.RestorePointCreation) seconds"
                }
                
                $jobOutput = Receive-Job $job
                Remove-Job $job
                
                # Find the restore point path
                $latestRestorePoint = Get-ChildItem "C:\KuroRestorePoint" -Directory | 
                    Where-Object { $_.Name -match "^\d{8}_\d{6}_RestorePoint$" } |
                    Sort-Object LastWriteTime -Descending | 
                    Select-Object -First 1
                
                if (-not $latestRestorePoint) {
                    throw "Restore point directory not found"
                }
                
                $restorePointPath = $latestRestorePoint.FullName
                $restoreScriptPath = Join-Path $restorePointPath "RESTORE_SYSTEM.ps1"
                
                # Validate restore point
                if (-not (Test-RestorePointValid -RestorePointPath $restorePointPath)) {
                    throw "Restore point validation failed"
                }
                
                $restoreSuccess = $true
                Write-WorkflowLog "Restore point created successfully: $restorePointPath"
                
            } catch {
                $retryCount++
                Write-WorkflowLog "Restore point attempt $retryCount failed: $($_.Exception.Message)" -Level "ERROR"
                
                if ($retryCount -ge $script:MaxRetries) {
                    throw "Failed to create restore point after $script:MaxRetries attempts"
                }
                
                Start-Sleep -Seconds 5
            }
        }
        
        # Save state after backup
        $stateResult = Save-WorkflowState -Step "PostBackup" `
            -RestorePointPath $restorePointPath `
            -RestoreScriptPath $restoreScriptPath `
            -UserSession $UserSession
        
        if (-not $stateResult.Success) {
            throw "Failed to save workflow state: $($stateResult.Message)"
        }
        
        # Show success notification
        Show-WorkflowNotification -Step "PostBackup" -AdditionalInfo $restorePointPath
        Start-Sleep -Seconds 3
        
        # STEP 2: Execute Game Mode Optimization
        Write-WorkflowLog "Starting game mode optimization..."
        Write-Host "  [*] Menjalankan optimisasi sistem..." -ForegroundColor Yellow
        Write-Host ""
        
        $optimizationSuccess = $false
        $retryCount = 0
        
        while ($retryCount -lt $script:MaxRetries -and -not $optimizationSuccess) {
            try {
                # Execute game mode script
                & $script:GameModeScript -NoRebootPrompt
                
                $optimizationSuccess = $true
                Write-WorkflowLog "Game mode optimization completed"
                
            } catch {
                $retryCount++
                Write-WorkflowLog "Optimization attempt $retryCount failed: $($_.Exception.Message)" -Level "ERROR"
                
                if ($retryCount -ge $script:MaxRetries) {
                    # Optimization failed - restore system
                    Write-WorkflowLog "Optimization failed, initiating restore..." -Level "ERROR"
                    
                    if ($restoreScriptPath -and (Test-Path $restoreScriptPath)) {
                        & $restoreScriptPath
                    }
                    
                    throw "Game mode optimization failed after $script:MaxRetries attempts"
                }
                
                Start-Sleep -Seconds 5
            }
        }
        
        # Save state after optimization
        $stateResult = Save-WorkflowState -Step "PostOptimization" `
            -RestorePointPath $restorePointPath `
            -RestoreScriptPath $restoreScriptPath `
            -UserSession $UserSession
        
        if (-not $stateResult.Success) {
            throw "Failed to save post-optimization state: $($stateResult.Message)"
        }
        
        # Register resume task for post-reboot
        $taskResult = Register-ResumeTask -ScriptPath $script:ResumeScript
        
        if (-not $taskResult.Success) {
            Write-WorkflowLog "Failed to register resume task: $($taskResult.Message)" -Level "WARNING"
            # Non-critical - continue
        }
        
        # Show reboot notification
        Show-WorkflowNotification -Step "PostOptimization"
        
        # Countdown before reboot
        for ($i = $script:Timeout.RebootDelay; $i -gt 0; $i--) {
            Write-Host "`r  Rebooting in $i seconds... (Ctrl+C to cancel)" -NoNewline -ForegroundColor Yellow
            Start-Sleep -Seconds 1
        }
        Write-Host ""
        
        Write-WorkflowLog "Initiating system reboot"
        
        # Reboot system
        try {
            Restart-Computer -Force -ErrorAction Stop
        } catch {
            Write-WorkflowLog "Failed to restart computer: $($_.Exception.Message)" -Level "ERROR"
            return @{
                Success = $false
                Message = "Failed to restart computer: $($_.Exception.Message)"
            }
        }
        
        return @{
            Success = $true
            Message = "Workflow started successfully, rebooting..."
        }
        
    } catch {
        $errorMessage = $_.Exception.Message
        Write-WorkflowLog "Workflow failed: $errorMessage" -Level "CRITICAL"
        
        # Save failed state
        Save-WorkflowState -Step "Failed" -UserSession $UserSession | Out-Null
        
        Write-Host ""
        Write-Host "  [ERROR] Workflow failed: $errorMessage" -ForegroundColor Red
        Write-Host ""
        
        Show-WorkflowNotification -Step "Error" -AdditionalInfo $errorMessage
        Read-Host
        
        return @{
            Success = $false
            Message = "Workflow failed: $errorMessage"
            Error = $_
        }
    }
}

function Resume-GameModeWorkflow {
    <#
    .SYNOPSIS
        Resume workflow after system reboot with validation
    
    .OUTPUTS
        Hashtable with Success and Message
    #>
    
    Write-WorkflowLog "Resuming workflow after reboot"
    
    try {
        # Check if we need crash recovery
        if (Test-CrashRecoveryNeeded) {
            Write-WorkflowLog "Crash recovery needed" -Level "WARNING"
            $recoveryResult = Invoke-CrashRecovery
            
            if ($recoveryResult.Action -eq "RESTART") {
                Write-WorkflowLog "Workflow can be restarted"
                Clear-WorkflowState | Out-Null
                return @{
                    Success = $true
                    Message = "Please restart the workflow"
                    Action = "RESTART"
                }
            }
        }
        
        # Validate state before resuming
        if (-not (Test-ValidWorkflowState)) {
            Write-WorkflowLog "Invalid workflow state for resumption" -Level "ERROR"
            Clear-WorkflowState | Out-Null
            Unregister-ResumeTask | Out-Null
            
            return @{
                Success = $false
                Message = "Invalid workflow state"
            }
        }
        
        # Get current state
        $state = Get-WorkflowState
        
        if (-not $state) {
            throw "No workflow state found"
        }
        
        Write-WorkflowLog "Resuming from step: $($state.Step)"
        
        switch ($state.Step) {
            "PostOptimization" {
                # We just rebooted after optimization
                # Now we're in game mode, wait for user
                
                $saveResult = Save-WorkflowState -Step "InGame" `
                    -RestorePointPath $state.RestorePointPath `
                    -RestoreScriptPath $state.RestoreScriptPath `
                    -UserSession $state.UserSession
                
                if (-not $saveResult.Success) {
                    throw "Failed to save InGame state: $($saveResult.Message)"
                }
                
                Wait-ForGameCompletion -State $state
            }
            
            "InGame" {
                # Previous session was interrupted, resume waiting
                Wait-ForGameCompletion -State $state
            }
            
            "PostRestore" {
                # We just rebooted after restoration
                # Show completion and return to menu
                
                Show-WorkflowNotification -Step "Complete"
                Read-Host
                
                # Cleanup
                Clear-WorkflowState | Out-Null
                Unregister-ResumeTask | Out-Null
                
                return @{
                    Success = $true
                    Message = "Workflow completed successfully"
                    Action = "COMPLETE"
                }
            }
            
            default {
                throw "Invalid workflow state for resumption: $($state.Step)"
            }
        }
        
        return @{
            Success = $true
            Message = "Workflow resumed successfully"
        }
        
    } catch {
        $errorMessage = $_.Exception.Message
        Write-WorkflowLog "Resume failed: $errorMessage" -Level "ERROR"
        
        Write-Host ""
        Write-Host "  [ERROR] Resume failed: $errorMessage" -ForegroundColor Red
        Write-Host ""
        
        # Cleanup on error
        Clear-WorkflowState | Out-Null
        Unregister-ResumeTask | Out-Null
        
        Show-WorkflowNotification -Step "Error" -AdditionalInfo $errorMessage
        Read-Host
        
        return @{
            Success = $false
            Message = "Resume failed: $errorMessage"
            Error = $_
        }
    }
}

function Wait-ForGameCompletion {
    <#
    .SYNOPSIS
        Wait for user to finish gaming and request restoration with timeout
    
    .PARAMETER State
        Current workflow state
    #>
    
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$State
    )
    
    Show-WorkflowNotification -Step "InGame"
    
    Write-Host ""
    Write-Host "  --------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  Mode gaming aktif. Pilih opsi:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] Restore system ke normal" -ForegroundColor Yellow
    Write-Host "  [2] Lihat status sistem" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  Pilihan: " -ForegroundColor White -NoNewline
    
    $inputReceived = $false
    $startTime = Get-Date
    
    while (-not $inputReceived) {
        # Check for timeout (1 hour)
        $elapsed = (Get-Date) - $startTime
        if ($elapsed.TotalSeconds -gt $script:Timeout.UserInput) {
            Write-Host ""
            Write-Host "  [!] Timeout - mengembalikan sistem ke normal..." -ForegroundColor Yellow
            Start-Sleep -Seconds 2
            $input = "1"
            $inputReceived = $true
            break
        }
        
        if ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true)
            $input = $key.KeyChar.ToString()
            $inputReceived = $true
        }
        
        Start-Sleep -Milliseconds 100
    }
    
    switch ($input) {
        "1" {
            # User wants to restore
            Write-Host ""
            Write-Host "  [*] Memulai proses restore..." -ForegroundColor Cyan
            Start-Sleep -Seconds 2
            
            # Validate restore script exists
            if (-not $State.RestoreScriptPath -or -not (Test-Path $State.RestoreScriptPath)) {
                Write-WorkflowLog "Restore script not found: $($State.RestoreScriptPath)" -Level "CRITICAL"
                Write-Host "  [ERROR] File restore tidak ditemukan!" -ForegroundColor Red
                Start-Sleep -Seconds 3
                return
            }
            
            # Save state before restore
            $saveResult = Save-WorkflowState -Step "PostRestore" `
                -RestorePointPath $State.RestorePointPath `
                -RestoreScriptPath $State.RestoreScriptPath `
                -UserSession $State.UserSession
            
            if (-not $saveResult.Success) {
                Write-WorkflowLog "Failed to save PostRestore state: $($saveResult.Message)" -Level "ERROR"
            }
            
            # Execute restore script
            try {
                & $State.RestoreScriptPath
                Write-WorkflowLog "Restore script executed successfully"
            } catch {
                Write-WorkflowLog "Restore script failed: $($_.Exception.Message)" -Level "CRITICAL"
                Write-Host "  [ERROR] Restore gagal: $($_.Exception.Message)" -ForegroundColor Red
                Start-Sleep -Seconds 3
                return
            }
            
            # Show reboot notification
            Show-WorkflowNotification -Step "PostRestore"
            Start-Sleep -Seconds $script:Timeout.RebootDelay
            
            # Reboot system
            Write-WorkflowLog "Initiating post-restore reboot"
            try {
                Restart-Computer -Force -ErrorAction Stop
            } catch {
                Write-WorkflowLog "Failed to restart computer: $($_.Exception.Message)" -Level "ERROR"
                Write-Host "  [ERROR] Gagal merestart komputer: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
        
        "2" {
            # Show system status
            Write-Host ""
            Write-Host "  Status Sistem:" -ForegroundColor Cyan
            Write-Host "  - Mode: POWERFULL GAMEE" -ForegroundColor Green
            Write-Host "  - Restore Point: $($State.RestorePointPath)" -ForegroundColor Gray
            Write-Host "  - Waktu aktif: $([math]::Round($elapsed.TotalMinutes, 1)) menit" -ForegroundColor Gray
            Write-Host ""
            Write-Host "  Tekan Enter untuk kembali..." -ForegroundColor Gray
            Read-Host
            
            # Recursively call to continue waiting
            Wait-ForGameCompletion -State $State
        }
        
        default {
            # Invalid input, ask again
            Write-Host ""
            Write-Host "  [!] Input tidak valid. Silahkan pilih 1 atau 2." -ForegroundColor Red
            Start-Sleep -Seconds 2
            Wait-ForGameCompletion -State $State
        }
    }
}

# ==============================================================================
# FUNCTIONS AVAILABLE WHEN DOT-SOURCED
# ==============================================================================
# Available: Start-GameModeWorkflow, Resume-GameModeWorkflow,
#            Show-WorkflowNotification, Wait-ForGameCompletion,
#            Test-RestorePointValid
