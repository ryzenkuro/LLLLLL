<#
.SYNOPSIS
    State Manager for Kuro Override Game Mode Workflow (PRODUCTION HARDENED)
    
.DESCRIPTION
    Manages workflow state persistence across system reboots with integrity validation,
    crash recovery, and tamper detection.
    
.NOTES
    Author: Kuro Override Team
    Version: 2.0.0 - Production Hardened
#>

#Requires -RunAsAdministrator

# ==============================================================================
# CONSTANTS
# ==============================================================================

$script:StateDirectory = "C:\KuroRestorePoint"
$script:StateFilePath = Join-Path $script:StateDirectory "CurrentState.json"
$script:StateBackupPath = Join-Path $script:StateDirectory "CurrentState.backup.json"
$script:StateHashPath = Join-Path $script:StateDirectory "CurrentState.hash"
$script:ErrorLogPath = Join-Path $script:StateDirectory "error.log"
$script:TaskName = "KuroGameModeResume"
$script:MaxStateAgeHours = 48
$script:MaxRetries = 3

# Workflow step constants
$script:WorkflowSteps = @{
    PreBackup = "PreBackup"
    PostBackup = "PostBackup"
    PostOptimization = "PostOptimization"
    InGame = "InGame"
    PostRestore = "PostRestore"
    Complete = "Complete"
    Failed = "Failed"
}

# ==============================================================================
# LOGGING
# ==============================================================================

function Write-StateLog {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,
        
        [ValidateSet("INFO", "WARNING", "ERROR", "CRITICAL")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    
    try {
        # Ensure directory exists
        if (-not (Test-Path $script:StateDirectory)) {
            New-Item -Path $script:StateDirectory -ItemType Directory -Force | Out-Null
        }
        Add-Content -Path $script:ErrorLogPath -Value $logMessage -ErrorAction SilentlyContinue
    } catch {}
    
    # Also write to Windows Event Log for critical errors
    if ($Level -eq "CRITICAL") {
        try {
            $eventSource = "KuroOverride"
            if (-not [System.Diagnostics.EventLog]::SourceExists($eventSource)) {
                New-EventLog -LogName Application -Source $eventSource -ErrorAction SilentlyContinue
            }
            Write-EventLog -LogName Application -Source $eventSource -EventId 9000 -Message $logMessage -ErrorAction SilentlyContinue
        } catch {}
    }
}

# ==============================================================================
# DIRECTORY & PERMISSION MANAGEMENT
# ==============================================================================

function Ensure-StateDirectory {
    <#
    .SYNOPSIS
        Ensure state directory exists with proper permissions
    #>
    try {
        if (-not (Test-Path $script:StateDirectory)) {
            $dir = New-Item -Path $script:StateDirectory -ItemType Directory -Force
            Write-StateLog "Created state directory: $script:StateDirectory"
        }
        
        # Verify directory is accessible
        $testFile = Join-Path $script:StateDirectory ".test"
        "test" | Out-File -FilePath $testFile -Force
        Remove-Item $testFile -Force -ErrorAction SilentlyContinue
        
        return $true
    } catch {
        Write-StateLog "Failed to create/verify state directory: $($_.Exception.Message)" -Level "ERROR"
        return $false
    }
}

function Test-DiskSpace {
    <#
    .SYNOPSIS
        Check if there's enough disk space for state operations
    .PARAMETER RequiredMB
        Required space in MB
    #>
    param([int]$RequiredMB = 100)
    
    try {
        $drive = Get-Item $script:StateDirectory | Select-Object -ExpandProperty PSDrive
        $freeSpaceMB = [math]::Floor($drive.Free / 1MB)
        
        if ($freeSpaceMB -lt $RequiredMB) {
            Write-StateLog "Insufficient disk space: $freeSpaceMB MB available, $RequiredMB MB required" -Level "ERROR"
            return $false
        }
        
        return $true
    } catch {
        Write-StateLog "Failed to check disk space: $($_.Exception.Message)" -Level "ERROR"
        return $false
    }
}

# ==============================================================================
# INTEGRITY & HASH FUNCTIONS
# ==============================================================================

function Get-StateHash {
    <#
    .SYNOPSIS
        Calculate SHA256 hash of state data
    .PARAMETER StateData
        State data to hash
    #>
    param([hashtable]$StateData)
    
    try {
        # Create canonical string representation
        $canonicalString = "Step=$($StateData.Step);RestorePoint=$($StateData.RestorePointPath);Timestamp=$($StateData.Timestamp);User=$($StateData.Username)"
        
        $sha256 = [System.Security.Cryptography.SHA256]::Create()
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($canonicalString)
        $hash = $sha256.ComputeHash($bytes)
        return [BitConverter]::ToString($hash).Replace("-", "")
    } catch {
        Write-StateLog "Failed to calculate state hash: $($_.Exception.Message)" -Level "ERROR"
        return $null
    }
}

function Save-StateHash {
    <#
    .SYNOPSIS
        Save hash file for integrity verification
    #>
    param([string]$Hash)
    
    try {
        $hashData = @{
            Hash = $Hash
            CreatedAt = (Get-Date).ToUniversalTime().ToString("o")
        }
        $hashData | ConvertTo-Json | Set-Content $script:StateHashPath -Force
        return $true
    } catch {
        Write-StateLog "Failed to save state hash: $($_.Exception.Message)" -Level "ERROR"
        return $false
    }
}

function Test-StateIntegrity {
    <#
    .SYNOPSIS
        Verify state file integrity using stored hash
    .OUTPUTS
        Boolean - True if integrity verified
    #>
    try {
        if (-not (Test-Path $script:StateHashPath)) {
            Write-StateLog "No hash file found for integrity check" -Level "WARNING"
            return $false
        }
        
        if (-not (Test-Path $script:StateFilePath)) {
            return $false
        }
        
        $hashData = Get-Content $script:StateHashPath -Raw | ConvertFrom-Json
        $state = Get-Content $script:StateFilePath -Raw | ConvertFrom-Json
        
        # Convert to hashtable for hashing
        $stateHash = @{
            Step = $state.Step
            RestorePointPath = $state.RestorePointPath
            Timestamp = $state.Timestamp
            Username = $state.Username
        }
        
        $currentHash = Get-StateHash -StateData $stateHash
        
        if ($currentHash -ne $hashData.Hash) {
            Write-StateLog "State integrity check FAILED" -Level "CRITICAL"
            Write-EventLog -LogName Application -Source "KuroOverride" -EventId 9001 -Message "KuroOverride: State file tampering detected!" -ErrorAction SilentlyContinue
            return $false
        }
        
        return $true
    } catch {
        Write-StateLog "Integrity check error: $($_.Exception.Message)" -Level "ERROR"
        return $false
    }
}

# ==============================================================================
# STATE MANAGEMENT FUNCTIONS
# ==============================================================================

function Save-WorkflowState {
    <#
    .SYNOPSIS
        Save current workflow state to JSON file with integrity protection
    
    .PARAMETER Step
        Current workflow step (PreBackup, PostBackup, etc.)
    
    .PARAMETER RestorePointPath
        Path to the restore point directory
    
    .PARAMETER UserSession
        User session data (username, userId, etc.)
    
    .PARAMETER RestoreScriptPath
        Path to the restore script
    
    .EXAMPLE
        Save-WorkflowState -Step "PostBackup" -RestorePointPath "C:\KuroRestorePoint\20260208_123456"
    #>
    
    param(
        [Parameter(Mandatory=$true)]
        [ValidateSet("PreBackup", "PostBackup", "PostOptimization", "InGame", "PostRestore", "Complete", "Failed")]
        [string]$Step,
        
        [Parameter(Mandatory=$false)]
        [string]$RestorePointPath = "",
        
        [Parameter(Mandatory=$false)]
        [hashtable]$UserSession = @{},
        
        [Parameter(Mandatory=$false)]
        [string]$RestoreScriptPath = ""
    )
    
    # Pre-checks
    if (-not (Ensure-StateDirectory)) {
        return @{
            Success = $false
            Message = "Failed to ensure state directory"
        }
    }
    
    if (-not (Test-DiskSpace -RequiredMB 10)) {
        return @{
            Success = $false
            Message = "Insufficient disk space"
        }
    }
    
    $retryCount = 0
    $lastError = $null
    
    while ($retryCount -lt $script:MaxRetries) {
        try {
            # Backup existing state if it exists
            if (Test-Path $script:StateFilePath) {
                Copy-Item -Path $script:StateFilePath -Destination $script:StateBackupPath -Force
                Write-StateLog "Backed up existing state file"
            }
            
            # Create state object
            $state = @{
                Step = $Step
                RestorePointPath = $RestorePointPath
                Timestamp = (Get-Date).ToUniversalTime().ToString("o")
                UserSession = $UserSession
                RestoreScriptPath = $RestoreScriptPath
                ComputerName = $env:COMPUTERNAME
                Username = $env:USERNAME
                ProcessId = $PID
                PowerShellVersion = $PSVersionTable.PSVersion.ToString()
            }
            
            # Calculate and store integrity hash
            $stateHash = Get-StateHash -StateData $state
            if ($stateHash) {
                Save-StateHash -Hash $stateHash
            }
            
            # Save to JSON
            $state | ConvertTo-Json -Depth 10 | Out-File -FilePath $script:StateFilePath -Encoding UTF8 -Force
            
            # Verify the save was successful
            if (-not (Test-Path $script:StateFilePath)) {
                throw "State file was not created"
            }
            
            $savedContent = Get-Content $script:StateFilePath -Raw | ConvertFrom-Json
            if ($savedContent.Step -ne $Step) {
                throw "State verification failed"
            }
            
            Write-StateLog "Saved workflow state: Step=$Step, RestorePoint=$RestorePointPath"
            
            return @{
                Success = $true
                Message = "State saved successfully"
                StateFile = $script:StateFilePath
            }
        }
        catch {
            $lastError = $_.Exception.Message
            Write-StateLog "Failed to save state (attempt $($retryCount + 1)): $lastError" -Level "ERROR"
            $retryCount++
            Start-Sleep -Milliseconds 100
        }
    }
    
    Write-StateLog "Failed to save state after $script:MaxRetries attempts" -Level "CRITICAL"
    
    return @{
        Success = $false
        Message = "Failed to save state after $script:MaxRetries attempts: $lastError"
        Error = $lastError
    }
}

function Get-WorkflowState {
    <#
    .SYNOPSIS
        Read current workflow state from JSON file with validation
    
    .OUTPUTS
        Hashtable containing workflow state or $null if no state exists
    
    .EXAMPLE
        $state = Get-WorkflowState
        if ($state) {
            Write-Host "Current step: $($state.Step)"
        }
    #>
    
    try {
        if (-not (Test-Path $script:StateFilePath)) {
            Write-StateLog "No state file found"
            return $null
        }
        
        # Check state age
        $stateInfo = Get-Item $script:StateFilePath
        $stateAge = (Get-Date) - $stateInfo.LastWriteTime
        
        if ($stateAge.TotalHours -gt $script:MaxStateAgeHours) {
            Write-StateLog "State file too old ($([math]::Round($stateAge.TotalHours, 1)) hours), ignoring" -Level "WARNING"
            Clear-WorkflowState | Out-Null
            return $null
        }
        
        # Verify integrity
        if (-not (Test-StateIntegrity)) {
            Write-StateLog "State integrity check failed, attempting backup restore" -Level "WARNING"
            
            # Try to restore from backup
            if (Test-Path $script:StateBackupPath) {
                try {
                    Copy-Item -Path $script:StateBackupPath -Destination $script:StateFilePath -Force
                    
                    if (Test-StateIntegrity) {
                        Write-StateLog "Successfully restored state from backup"
                    } else {
                        Write-StateLog "Backup also failed integrity check" -Level "ERROR"
                        Clear-WorkflowState | Out-Null
                        return $null
                    }
                }
                catch {
                    Write-StateLog "Failed to restore from backup: $($_.Exception.Message)" -Level "ERROR"
                    Clear-WorkflowState | Out-Null
                    return $null
                }
            } else {
                Write-StateLog "No backup available for restore" -Level "ERROR"
                Clear-WorkflowState | Out-Null
                return $null
            }
        }
        
        $stateJson = Get-Content -Path $script:StateFilePath -Raw -ErrorAction Stop
        $state = $stateJson | ConvertFrom-Json
        
        # Validate required fields
        if (-not $state.Step) {
            Write-StateLog "Invalid state: missing Step field" -Level "ERROR"
            return $null
        }
        
        # Convert to hashtable
        $stateHash = @{
            Step = $state.Step
            RestorePointPath = $state.RestorePointPath
            Timestamp = $state.Timestamp
            UserSession = @{}
            RestoreScriptPath = $state.RestoreScriptPath
            ComputerName = $state.ComputerName
            Username = $state.Username
            ProcessId = if ($state.ProcessId) { $state.ProcessId } else { 0 }
        }
        
        # Convert UserSession properties
        if ($state.UserSession) {
            foreach ($prop in $state.UserSession.PSObject.Properties) {
                $stateHash.UserSession[$prop.Name] = $prop.Value
            }
        }
        
        Write-StateLog "Retrieved workflow state: Step=$($stateHash.Step), Age=$([math]::Round($stateAge.TotalHours, 1)) hours"
        
        return $stateHash
    }
    catch {
        Write-StateLog "Failed to read state: $($_.Exception.Message)" -Level "ERROR"
        return $null
    }
}

function Clear-WorkflowState {
    <#
    .SYNOPSIS
        Remove workflow state file and cleanup
    
    .EXAMPLE
        Clear-WorkflowState
    #>
    
    $results = @()
    
    try {
        # Remove state files
        if (Test-Path $script:StateFilePath) {
            Remove-Item -Path $script:StateFilePath -Force -ErrorAction SilentlyContinue
            $results += "State file removed"
        }
        
        if (Test-Path $script:StateBackupPath) {
            Remove-Item -Path $script:StateBackupPath -Force -ErrorAction SilentlyContinue
            $results += "Backup state file removed"
        }
        
        if (Test-Path $script:StateHashPath) {
            Remove-Item -Path $script:StateHashPath -Force -ErrorAction SilentlyContinue
            $results += "Hash file removed"
        }
        
        Write-StateLog "State cleared: $($results -join ', ')"
        
        return @{
            Success = $true
            Message = "State cleared successfully"
            Actions = $results
        }
    }
    catch {
        Write-StateLog "Failed to clear state: $($_.Exception.Message)" -Level "ERROR"
        
        return @{
            Success = $false
            Message = "Failed to clear state: $($_.Exception.Message)"
            Error = $_
        }
    }
}

function Test-ValidWorkflowState {
    <#
    .SYNOPSIS
        Validate if current workflow state is valid for resumption
    .OUTPUTS
        Boolean - True if state is valid for resumption
    #>
    
    $state = Get-WorkflowState
    
    if (-not $state) {
        return $false
    }
    
    # Check if restore point still exists
    if ($state.RestorePointPath -and -not (Test-Path $state.RestorePointPath)) {
        Write-StateLog "Restore point no longer exists: $($state.RestorePointPath)" -Level "ERROR"
        Clear-WorkflowState | Out-Null
        return $false
    }
    
    # Check if restore script exists
    if ($state.RestoreScriptPath -and -not (Test-Path $state.RestoreScriptPath)) {
        Write-StateLog "Restore script no longer exists: $($state.RestoreScriptPath)" -Level "ERROR"
        Clear-WorkflowState | Out-Null
        return $false
    }
    
    # Validate step is resumable
    $resumableSteps = @("PostOptimization", "InGame", "PostRestore")
    if ($state.Step -notin $resumableSteps) {
        Write-StateLog "Step '$($state.Step)' is not resumable" -Level "WARNING"
        return $false
    }
    
    return $true
}

# ==============================================================================
# SCHEDULED TASK FUNCTIONS
# ==============================================================================

function Register-ResumeTask {
    <#
    .SYNOPSIS
        Create scheduled task to resume workflow after reboot
    
    .PARAMETER ScriptPath
        Path to the ResumeWorkflow.ps1 script
    
    .EXAMPLE
        Register-ResumeTask -ScriptPath "C:\Kuro\TESTI\ResumeWorkflow.ps1"
    #>
    
    param(
        [Parameter(Mandatory=$true)]
        [string]$ScriptPath
    )
    
    try {
        # Validate script path
        if (-not (Test-Path $ScriptPath)) {
            return @{
                Success = $false
                Message = "Script not found: $ScriptPath"
            }
        }
        
        # Remove existing task if present
        Unregister-ResumeTask | Out-Null
        
        # Create action
        $action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
            -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""
        
        # Create trigger (at logon with 30 second delay)
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $trigger.Delay = "PT30S"
        
        # Create principal (run as SYSTEM with highest privileges)
        $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        
        # Create settings
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
            -StartWhenAvailable -RunOnlyIfNetworkAvailable:$false -DontStopOnIdleEnd `
            -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
        
        # Register task
        $task = Register-ScheduledTask -TaskName $script:TaskName `
            -Action $action `
            -Trigger $trigger `
            -Principal $principal `
            -Settings $settings `
            -Description "Kuro Override Game Mode Workflow Resume" `
            -Force
        
        Write-StateLog "Registered resume scheduled task: $script:TaskName"
        
        return @{
            Success = $true
            Message = "Resume task registered successfully"
            TaskName = $script:TaskName
        }
    }
    catch {
        Write-StateLog "Failed to register resume task: $($_.Exception.Message)" -Level "ERROR"
        
        return @{
            Success = $false
            Message = "Failed to register resume task: $($_.Exception.Message)"
            Error = $_
        }
    }
}

function Unregister-ResumeTask {
    <#
    .SYNOPSIS
        Remove scheduled task for workflow resumption
    
    .EXAMPLE
        Unregister-ResumeTask
    #>
    
    try {
        $task = Get-ScheduledTask -TaskName $script:TaskName -ErrorAction SilentlyContinue
        
        if ($task) {
            Unregister-ScheduledTask -TaskName $script:TaskName -Confirm:$false -ErrorAction Stop
            Write-StateLog "Unregistered resume scheduled task: $script:TaskName"
        }
        
        return @{
            Success = $true
            Message = "Resume task unregistered successfully"
        }
    }
    catch {
        Write-StateLog "Failed to unregister resume task: $($_.Exception.Message)" -Level "ERROR"
        
        return @{
            Success = $false
            Message = "Failed to unregister resume task: $($_.Exception.Message)"
            Error = $_
        }
    }
}

function Test-ResumeTaskExists {
    <#
    .SYNOPSIS
        Check if resume task exists
    
    .OUTPUTS
        Boolean - True if task exists
    
    .EXAMPLE
        if (Test-ResumeTaskExists) {
            Write-Host "Resume task is registered"
        }
    #>
    
    try {
        $task = Get-ScheduledTask -TaskName $script:TaskName -ErrorAction SilentlyContinue
        return ($null -ne $task)
    }
    catch {
        return $false
    }
}

# ==============================================================================
# CRASH RECOVERY
# ==============================================================================

function Test-CrashRecoveryNeeded {
    <#
    .SYNOPSIS
        Check if system crashed during workflow and recovery is needed
    .OUTPUTS
        Boolean - True if crash recovery needed
    #>
    
    $state = Get-WorkflowState
    
    if (-not $state) {
        return $false
    }
    
    # If state exists and step is not Complete or Failed, recovery may be needed
    if ($state.Step -notin @("Complete", "Failed", "")) {
        Write-StateLog "Potential crash detected - State: $($state.Step)" -Level "WARNING"
        return $true
    }
    
    return $false
}

function Invoke-CrashRecovery {
    <#
    .SYNOPSIS
        Attempt to recover from crash state
    .OUTPUTS
        Hashtable with recovery result
    #>
    
    $state = Get-WorkflowState
    
    if (-not $state) {
        return @{
            Success = $false
            Message = "No state found for recovery"
        }
    }
    
    Write-StateLog "Initiating crash recovery for step: $($state.Step)" -Level "WARNING"
    
    switch ($state.Step) {
        "PreBackup" {
            # Safe to restart workflow
            Clear-WorkflowState | Out-Null
            return @{
                Success = $true
                Message = "Recovery complete - workflow can be restarted"
                Action = "RESTART"
            }
        }
        "PostBackup" {
            # Restore point exists, safe to restart
            Clear-WorkflowState | Out-Null
            return @{
                Success = $true
                Message = "Recovery complete - restore point preserved"
                Action = "RESTART"
                RestorePoint = $state.RestorePointPath
            }
        }
        "PostOptimization" {
            # System was optimized but not rebooted - needs restore
            return @{
                Success = $true
                Message = "System optimized but not rebooted - restore recommended"
                Action = "RESTORE"
                RestoreScript = $state.RestoreScriptPath
            }
        }
        "InGame" {
            # User was gaming - offer to restore
            return @{
                Success = $true
                Message = "Previous gaming session interrupted"
                Action = "RESUME_OR_RESTORE"
                RestoreScript = $state.RestoreScriptPath
            }
        }
        default {
            Clear-WorkflowState | Out-Null
            return @{
                Success = $true
                Message = "Unknown state cleared"
                Action = "RESTART"
            }
        }
    }
}

# ==============================================================================
# FUNCTIONS AVAILABLE WHEN DOT-SOURCED
# ==============================================================================
# Available: Save-WorkflowState, Get-WorkflowState, Clear-WorkflowState,
#            Register-ResumeTask, Unregister-ResumeTask, Test-ResumeTaskExists,
#            Test-ValidWorkflowState, Test-CrashRecoveryNeeded,
#            Invoke-CrashRecovery, Write-StateLog
