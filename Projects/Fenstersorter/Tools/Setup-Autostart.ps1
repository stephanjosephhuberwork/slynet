<# ============================================
 Setup-Autostart.ps1
 Beschreibung:
   Richtet den Windows Task Scheduler ein, um StartMyDay.ps1
   automatisch beim Login zu starten
 Autor: SHU/Copilot
 Datum: 2025-12-04
============================================ #>

[CmdletBinding()]
param(
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'

$TaskName = "Fenstersorter - StartMyDay"
$ScriptPath = Join-Path $PSScriptRoot "..\StartMyDay.ps1"
$UserName = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name

if ($Uninstall) {
    Write-Host "Entferne Task '$TaskName'..." -ForegroundColor Yellow
    try {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction Stop
        Write-Host "[OK] Task erfolgreich entfernt" -ForegroundColor Green
    }
    catch {
        Write-Warning "Task nicht gefunden oder konnte nicht entfernt werden"
    }
    return
}

Write-Host "`n=== AUTOSTART EINRICHTEN ===" -ForegroundColor Cyan

# Prüfen ob StartMyDay.ps1 existiert
if (-not (Test-Path $ScriptPath)) {
    throw "StartMyDay.ps1 nicht gefunden: $ScriptPath"
}

Write-Host "Script-Pfad: $ScriptPath" -ForegroundColor Yellow

# Task Action: PowerShell mit StartMyDay.ps1
$Action = New-ScheduledTaskAction `
    -Execute "pwsh.exe" `
    -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""

# Trigger: Bei Benutzer-Login
$Trigger = New-ScheduledTaskTrigger -AtLogOn -User $UserName

# Settings: Wichtige Einstellungen
$Settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 10) `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1)

# Principal: Als aktueller Benutzer mit höchsten Rechten
$Principal = New-ScheduledTaskPrincipal `
    -UserId $UserName `
    -LogonType Interactive `
    -RunLevel Highest

# Task erstellen/aktualisieren
try {
    # Erst versuchen zu entfernen, falls bereits vorhanden
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    
    # Neu registrieren
    Register-ScheduledTask `
        -TaskName $TaskName `
        -Action $Action `
        -Trigger $Trigger `
        -Settings $Settings `
        -Principal $Principal `
        -Description "Startet automatisch die konfigurierten Programme und positioniert Fenster beim Windows-Login" | Out-Null
    
    Write-Host "`n[OK] Autostart erfolgreich eingerichtet!" -ForegroundColor Green
    Write-Host "  Task-Name: $TaskName" -ForegroundColor White
    Write-Host "  Trigger: Bei Login von $UserName" -ForegroundColor White
    Write-Host "  Script: $ScriptPath" -ForegroundColor White
    
    Write-Host "`n[INFO] Hinweise:" -ForegroundColor Cyan
    Write-Host "  - Der Task startet automatisch beim nächsten Login" -ForegroundColor White
    Write-Host "  - Apps werden mit 500ms Verzögerung gestartet" -ForegroundColor White
    Write-Host "  - Nach 5 Sekunden werden Fenster positioniert" -ForegroundColor White
    Write-Host "`n[TIP] Task verwalten:" -ForegroundColor Cyan
    Write-Host "  - Task testen: Get-ScheduledTask '$TaskName' | Start-ScheduledTask" -ForegroundColor White
    Write-Host "  - Task deaktivieren: Disable-ScheduledTask '$TaskName'" -ForegroundColor White
    Write-Host "  - Task entfernen: .\Setup-Autostart.ps1 -Uninstall" -ForegroundColor White
    
}
catch {
    Write-Error "Fehler beim Erstellen des Tasks: $_"
    Write-Host "`n[!] Möglicherweise benötigst du Administrator-Rechte" -ForegroundColor Yellow
    Write-Host "   Führe das Skript als Administrator aus." -ForegroundColor Yellow
}
