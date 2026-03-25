#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Resume Workflow Script for Kuro Override
    
.DESCRIPTION
    This script is called by a scheduled task after system reboot
    to resume the game mode workflow at the appropriate step.
    
.NOTES
    Author: Kuro Override Team
    Version: 1.0.0
#>

# ==============================================================================
# INITIALIZATION
# ==============================================================================

$ErrorActionPreference = 'Continue'
$script:ScriptPath = $PSScriptRoot
$script:ModulesPath = Join-Path $script:ScriptPath "modules"

# Import modules
. (Join-Path $script:ModulesPath "StateManager.ps1")
. (Join-Path $script:ModulesPath "GameModeWorkflow.ps1")

# ==============================================================================
# MAIN EXECUTION
# ==============================================================================

function Main {
    try {
        # Check if we're running as administrator
        $isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        
        if (-not $isAdmin) {
            # Elevate and relaunch
            Start-Process PowerShell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
            exit
        }
        
        # Give system a moment to stabilize after boot
        Start-Sleep -Seconds 3
        
        # Resume the workflow
        $result = Resume-GameModeWorkflow
        
        if (-not $result.Success) {
            Write-Host ""
            Write-Host "  [ERROR] Failed to resume workflow: $($result.Message)" -ForegroundColor Red
            Write-Host ""
            Write-Host "  Press Enter to exit..." -ForegroundColor Gray
            Read-Host
            exit 1
        }
    }
    catch {
        Write-Host ""
        Write-Host "  [ERROR] Unexpected error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host ""
        Write-Host "  Press Enter to exit..." -ForegroundColor Gray
        Read-Host
        exit 1
    }
}

# Run main
Main
