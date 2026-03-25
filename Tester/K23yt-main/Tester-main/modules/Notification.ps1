#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Kuro Override - Notification Module
.DESCRIPTION
    Handles toast notifications and CLI messages for gaming mode
.NOTES
    Part of Kuro Override Gaming Optimization Suite
#>

function Show-GamingNotification {
    <#
    .SYNOPSIS
        Display notification that POWERFULL GAMEE mode is active
    #>
    
    # CLI Banner
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Magenta
    Write-Host "  |                                                                   |" -ForegroundColor Magenta
    Write-Host "  |         [GAME] POWERFULL GAMEE MODE ACTIVATED! [GAME]             |" -ForegroundColor Magenta
    Write-Host "  |                                                                   |" -ForegroundColor Magenta
    Write-Host "  =====================================================================" -ForegroundColor Magenta
    Write-Host ""
    Write-Host "  The system is now in POWERFULL GAMEE mode." -ForegroundColor Green
    Write-Host ""
    
    # Try Windows Toast Notification
    try {
        $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
        
        $template = @"
<toast>
    <visual>
        <binding template="ToastGeneric">
            <text>KURO OVERRIDE</text>
            <text>POWERFULL GAMEE mode telah diaktifkan!</text>
            <text>Sistem telah dioptimalkan untuk gaming.</text>
        </binding>
    </visual>
    <audio silent="true"/>
</toast>
"@
        
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml($template)
        
        $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
        $notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("Kuro Override")
        $notifier.Show($toast)
    }
    catch {
        # Toast notification not available, CLI message is sufficient
    }
}

function Show-MinimizeWarning {
    <#
    .SYNOPSIS
        Display warning about minimizing instead of closing
    #>
    
    Write-Host ""
    Write-Host "  +-------------------------------------------------------------------+" -ForegroundColor Yellow
    Write-Host "  |                    [!] IMPORTANT NOTICE [!]                       |" -ForegroundColor Yellow
    Write-Host "  +-------------------------------------------------------------------+" -ForegroundColor Yellow
    Write-Host "  |                                                                   |" -ForegroundColor Yellow
    Write-Host "  |  DONT CLOSE this window. JUST MINIMIZE it!                        |" -ForegroundColor Yellow
    Write-Host "  |                                                                   |" -ForegroundColor Yellow
    Write-Host "  |  Jangan tutup jendela ini. Minimize saja!                         |" -ForegroundColor Yellow
    Write-Host "  |                                                                   |" -ForegroundColor Yellow
    Write-Host "  |  Untuk keluar dari mode ini:                                      |" -ForegroundColor Yellow
    Write-Host "  |  0. Exit Mode POWERFULL GAMEE                                     |" -ForegroundColor Yellow
    Write-Host "  |                                                                   |" -ForegroundColor Yellow
    Write-Host "  |  Ini akan me-restore sistem dan reboot.                           |" -ForegroundColor Yellow
    Write-Host "  |                                                                   |" -ForegroundColor Yellow
    Write-Host "  +-------------------------------------------------------------------+" -ForegroundColor Yellow
    Write-Host ""
}

function Show-ExitNotification {
    <#
    .SYNOPSIS
        Display notification when exiting POWERFULL GAMEE mode
    #>
    
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host "  |                                                                   |" -ForegroundColor Cyan
    Write-Host "  |          EXITING POWERFULL GAMEE MODE...                          |" -ForegroundColor Cyan
    Write-Host "  |                                                                   |" -ForegroundColor Cyan
    Write-Host "  =====================================================================" -ForegroundColor Cyan
    Write-Host ""
    
    # Try Windows Toast Notification
    try {
        $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
        
        $template = @"
<toast>
    <visual>
        <binding template="ToastGeneric">
            <text>KURO OVERRIDE</text>
            <text>Keluar dari POWERFULL GAMEE mode...</text>
            <text>Sistem akan di-restore dan reboot.</text>
        </binding>
    </visual>
</toast>
"@
        
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml($template)
        
        $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
        $notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("Kuro Override")
        $notifier.Show($toast)
    }
    catch {
        # Toast notification not available
    }
}

function Show-RebootPrompt {
    <#
    .SYNOPSIS
        Display reboot prompt with countdown
    .PARAMETER Seconds
        Countdown seconds before auto-reboot
    .OUTPUTS
        Boolean - True if user chose to reboot, False if cancelled
    #>
    param(
        [int]$Seconds = 30
    )
    
    Write-Host ""
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host "  |                    SYSTEM REBOOT REQUIRED                         |" -ForegroundColor Red
    Write-Host "  =====================================================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Sistem perlu di-restart untuk mengembalikan settings." -ForegroundColor White
    Write-Host ""
    Write-Host "  [R] Restart Sekarang" -ForegroundColor Green
    Write-Host "  [L] Restart Nanti (Manual)" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Pilihan (R/L): " -ForegroundColor Cyan -NoNewline
    
    $choice = Read-Host
    
    if ($choice -eq 'R' -or $choice -eq 'r') {
        Write-Host ""
        Write-Host "  [*] Sistem akan restart dalam 5 detik..." -ForegroundColor Yellow
        Start-Sleep -Seconds 5
        return $true
    }
    else {
        Write-Host ""
        Write-Host "  [!] Harap restart sistem secara manual untuk menyelesaikan proses." -ForegroundColor Yellow
        return $false
    }
}

function Show-ProgressBar {
    <#
    .SYNOPSIS
        Display a progress bar for operations
    .PARAMETER Activity
        Activity description
    .PARAMETER Status
        Current status
    .PARAMETER PercentComplete
        Completion percentage (0-100)
    #>
    param(
        [string]$Activity,
        [string]$Status,
        [int]$PercentComplete
    )
    
    $width = 40
    $complete = [math]::Floor($width * $PercentComplete / 100)
    $remaining = $width - $complete
    
    $bar = ("#" * $complete) + ("-" * $remaining)
    
    Write-Host "`r  [$bar] $PercentComplete% - $Status" -NoNewline -ForegroundColor Cyan
    
    if ($PercentComplete -eq 100) {
        Write-Host ""
    }
}

function Show-Countdown {
    <#
    .SYNOPSIS
        Display countdown timer
    .PARAMETER Seconds
        Number of seconds to count down
    .PARAMETER Message
        Message to display
    #>
    param(
        [int]$Seconds = 5,
        [string]$Message = "Memulai dalam"
    )
    
    for ($i = $Seconds; $i -gt 0; $i--) {
        Write-Host "`r  $Message $i detik...  " -NoNewline -ForegroundColor Yellow
        Start-Sleep -Seconds 1
    }
    Write-Host "`r  $Message Sekarang!     " -ForegroundColor Green
}

# Functions are available when dot-sourced
# Available: Show-GamingNotification, Show-MinimizeWarning, 
#            Show-ExitNotification, Show-RebootPrompt, Show-ProgressBar, Show-Countdown
