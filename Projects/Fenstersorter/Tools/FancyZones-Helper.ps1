# FancyZones-Helper.ps1
# Hilfsfunktionen zum temporären Deaktivieren/Aktivieren von PowerToys FancyZones

<#
.SYNOPSIS
    Deaktiviert FancyZones temporär, um Fensterpositionierung ohne Interferenz zu ermöglichen.

.DESCRIPTION
    PowerToys FancyZones kann mit manueller Fensterpositionierung kollidieren.
    Diese Funktionen ermöglichen es, FancyZones während der Fensterpositionierung
    zu deaktivieren und danach wieder zu aktivieren.

.NOTES
    Autor: SHU/Antigravity
    Datum: 2025-12-11
    Version: 1.0
#>

# Registry-Pfad für PowerToys FancyZones
$script:FancyZonesRegPath = "HKCU:\Software\Microsoft\PowerToys\FancyZones"
$script:FancyZonesEnabledKey = "fancyzones_fancyzones-enabled"

<#
.SYNOPSIS
    Prüft ob PowerToys FancyZones installiert und aktiviert ist.
#>
function Test-FancyZonesEnabled {
    try {
        if (-not (Test-Path $script:FancyZonesRegPath)) {
            Write-Verbose "FancyZones Registry-Pfad nicht gefunden. FancyZones nicht installiert."
            return $false
        }
        
        $enabled = Get-ItemProperty -Path $script:FancyZonesRegPath -Name $script:FancyZonesEnabledKey -ErrorAction SilentlyContinue
        if ($null -eq $enabled) {
            Write-Verbose "FancyZones Enabled-Key nicht gefunden."
            return $false
        }
        
        return ($enabled.$script:FancyZonesEnabledKey -eq 1)
    }
    catch {
        Write-Warning "Fehler beim Prüfen von FancyZones: $($_.Exception.Message)"
        return $false
    }
}

<#
.SYNOPSIS
    Deaktiviert FancyZones temporär und gibt den vorherigen Zustand zurück.

.OUTPUTS
    PSCustomObject mit BackupState für spätere Wiederherstellung
#>
function Disable-FancyZones {
    [CmdletBinding()]
    param()
    
    try {
        if (-not (Test-Path $script:FancyZonesRegPath)) {
            Write-Warning "FancyZones nicht installiert. Überspringe Deaktivierung."
            return [PSCustomObject]@{
                WasEnabled = $false
                Modified   = $false
            }
        }
        
        # Aktuellen Zustand sichern
        $currentValue = Get-ItemProperty -Path $script:FancyZonesRegPath -Name $script:FancyZonesEnabledKey -ErrorAction SilentlyContinue
        $wasEnabled = ($null -ne $currentValue -and $currentValue.$script:FancyZonesEnabledKey -eq 1)
        
        if ($wasEnabled) {
            Write-Host "  [FancyZones] Deaktiviere FancyZones temporär..." -ForegroundColor Yellow
            Set-ItemProperty -Path $script:FancyZonesRegPath -Name $script:FancyZonesEnabledKey -Value 0 -Type DWord
            
            # Kurze Pause damit Registry-Änderung wirksam wird
            Start-Sleep -Milliseconds 500
            
            return [PSCustomObject]@{
                WasEnabled = $true
                Modified   = $true
            }
        }
        else {
            Write-Verbose "FancyZones war bereits deaktiviert."
            return [PSCustomObject]@{
                WasEnabled = $false
                Modified   = $false
            }
        }
    }
    catch {
        Write-Warning "Fehler beim Deaktivieren von FancyZones: $($_.Exception.Message)"
        return [PSCustomObject]@{
            WasEnabled = $false
            Modified   = $false
            Error      = $_.Exception.Message
        }
    }
}

<#
.SYNOPSIS
    Aktiviert FancyZones wieder, basierend auf dem Backup-Zustand.

.PARAMETER BackupState
    Der von Disable-FancyZones zurückgegebene Backup-Zustand
#>
function Enable-FancyZones {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$BackupState
    )
    
    try {
        if (-not $BackupState.Modified) {
            Write-Verbose "FancyZones wurde nicht modifiziert. Keine Wiederherstellung nötig."
            return
        }
        
        if ($BackupState.WasEnabled) {
            Write-Host "  [OK] Aktiviere FancyZones wieder..." -ForegroundColor Green
            Set-ItemProperty -Path $script:FancyZonesRegPath -Name $script:FancyZonesEnabledKey -Value 1 -Type DWord
            
            # Kurze Pause damit Registry-Änderung wirksam wird
            Start-Sleep -Milliseconds 500
        }
    }
    catch {
        Write-Warning "Fehler beim Aktivieren von FancyZones: $($_.Exception.Message)"
    }
}

<#
.SYNOPSIS
    Führt eine Aktion aus, während FancyZones temporär deaktiviert ist.

.PARAMETER ScriptBlock
    Der Code-Block, der ohne FancyZones-Interferenz ausgeführt werden soll

.EXAMPLE
    Invoke-WithoutFancyZones {
        # Positioniere Fenster
        Set-WindowPosition -Handle $hwnd -X 100 -Y 100 -Width 800 -Height 600
    }
#>
function Invoke-WithoutFancyZones {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ScriptBlock]$ScriptBlock
    )
    
    $backup = Disable-FancyZones
    
    try {
        & $ScriptBlock
    }
    finally {
        Enable-FancyZones -BackupState $backup
    }
}

# Exportiere Funktionen
# Export-ModuleMember -Function @(
#     'Test-FancyZonesEnabled',
#     'Disable-FancyZones',
#     'Enable-FancyZones',
#     'Invoke-WithoutFancyZones'
# )
