<# ============================================
 Validate-WindowPositions.ps1
 Beschreibung:
   Vergleicht den IST-Zustand (windowinventory.json) mit dem SOLL-Zustand (windowconfig.json)
   und meldet Abweichungen. Kann optional auch automatisch korrigieren.
   
 Parameter:
   -EnvType: Umgebung (auto/home/office/mobile)
   -Tolerance: Toleranz in Pixeln für Positionsabweichungen (Standard: 5)
   -AutoCorrect: Korrigiert fehlerhafte Fenster automatisch
   
 Autor: SHU/Copilot
 Datum: 2025-12-10
============================================ #>

[CmdletBinding()]
param(
    [ValidateSet('auto', 'home', 'office', 'mobile', 'unknown')]
    [string]$EnvType = 'auto',
    
    [int]$Tolerance = 5,  # Pixel-Toleranz für Positionsabweichungen
    
    [switch]$AutoCorrect  # Automatische Korrektur bei Abweichungen
)

$ErrorActionPreference = 'Stop'

# --- Modul laden für Umgebungserkennung ---
$modulePath = Join-Path $PSScriptRoot '..\Modules\EnvDetection\EnvDetection.psm1'
if (-not (Test-Path $modulePath)) { throw "Modul nicht gefunden: $modulePath" }
Import-Module $modulePath -Force

if ($EnvType -eq 'auto') { $EnvType = Get-EnvironmentType }

# --- JSON-Helper ---
function ConvertTo-Hashtable {
    param([Parameter(Mandatory)][object]$InputObject)
    
    if ($null -eq $InputObject) { return $null }
    
    # Primitiv-Typen und Strings direkt zurückgeben
    if ($InputObject -is [string] -or $InputObject.GetType().IsPrimitive) {
        return $InputObject
    }
    
    # Hashtables/Dictionaries rekursiv verarbeiten
    if ($InputObject -is [System.Collections.IDictionary]) {
        $ht = @{}
        foreach ($k in $InputObject.Keys) {
            $ht[$k] = ConvertTo-Hashtable $InputObject[$k]
        }
        return $ht
    }
    
    # Listen/Arrays rekursiv verarbeiten
    if ($InputObject -is [System.Collections.IEnumerable]) {
        $arr = @()
        foreach ($i in $InputObject) {
            $arr += , (ConvertTo-Hashtable $i)
        }
        return $arr
    }
    
    # PSCustomObjects (von ConvertFrom-Json in PS 5.1) in Hashtables wandeln
    if ($InputObject -is [psobject]) {
        $ht = @{}
        foreach ($p in $InputObject.PSObject.Properties) {
            $ht[$p.Name] = ConvertTo-Hashtable $p.Value
        }
        return $ht
    }
    
    return $InputObject
}

# --- Konfigurationen laden ---
$configPath = Join-Path $PSScriptRoot '..\windowconfig.json'
$inventoryPath = Join-Path $PSScriptRoot '..\Logs\windowinventory.json'

if (-not (Test-Path $configPath)) { throw "windowconfig.json nicht gefunden: $configPath" }
if (-not (Test-Path $inventoryPath)) { throw "windowinventory.json nicht gefunden: $inventoryPath" }

$configJson = Get-Content $configPath -Raw
$inventoryJson = Get-Content $inventoryPath -Raw

try {
    $config = $configJson | ConvertFrom-Json -AsHashtable
    $inventory = $inventoryJson | ConvertFrom-Json -AsHashtable
}
catch {
    $config = ConvertTo-Hashtable -InputObject ($configJson | ConvertFrom-Json)
    $inventory = ConvertTo-Hashtable -InputObject ($inventoryJson | ConvertFrom-Json)
}

if (-not $config.ContainsKey($EnvType)) {
    throw "Keine Konfiguration für Umgebung '$EnvType' in windowconfig.json gefunden."
}
if (-not $inventory.ContainsKey($EnvType)) {
    throw "Kein Inventory für Umgebung '$EnvType' in windowinventory.json gefunden."
}

$sollState = $config[$EnvType]
$istWindows = $inventory[$EnvType].WindowsFlat

# --- Win32-Interop für AutoCorrect ---
if ($AutoCorrect -and -not ([System.Management.Automation.PSTypeName]'Win32').Type) {
    Add-Type -TypeDefinition @"
    using System;
    using System.Runtime.InteropServices;

    public class Win32 {
        [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
    }
"@
}

# --- Validierung ---
Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "   FENSTERPOSITIONS-VALIDIERUNG" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Umgebung: $EnvType" -ForegroundColor Gray
Write-Host "Toleranz: ±$Tolerance Pixel" -ForegroundColor Gray
Write-Host "AutoCorrect: $($AutoCorrect.IsPresent)" -ForegroundColor Gray
Write-Host ""

$correctWindows = @()
$incorrectWindows = @()
$missingWindows = @()

foreach ($key in $sollState.Keys) {
    $soll = $sollState[$key]
    
    # Suche entsprechendes Fenster im IST-Zustand
    $ist = $istWindows | Where-Object { $_.Friendly -eq $key } | Select-Object -First 1
    
    $isOptional = ($soll.ContainsKey('Optional') -and $soll.Optional -eq $true)

    if (-not $ist) {
        if ($isOptional) {
            Write-Host "( ) $key - NICHT VORHANDEN (OPTIONAL)" -ForegroundColor DarkGray
        }
        else {
            $missingWindows += [PSCustomObject]@{
                Name   = $key
                Reason = "Fenster nicht gefunden"
            }
            Write-Host "[X] $key - FEHLT" -ForegroundColor Red
        }
        continue
    }
    
    # Positionsvergleich (mit Toleranz)
    $xDiff = [Math]::Abs($ist.X - [int]$soll.X)
    $yDiff = [Math]::Abs($ist.Y - [int]$soll.Y)
    $wDiff = [Math]::Abs($ist.Width - [int]$soll.Width)
    $hDiff = [Math]::Abs($ist.Height - [int]$soll.Height)
    
    $isCorrect = ($xDiff -le $Tolerance) -and 
    ($yDiff -le $Tolerance) -and 
    ($wDiff -le $Tolerance) -and 
    ($hDiff -le $Tolerance)
    
    if ($isCorrect) {
        $correctWindows += $key
        Write-Host "[OK] $key - KORREKT" -ForegroundColor Green
    }
    else {
        $incorrectWindows += [PSCustomObject]@{
            Name = $key
            Soll = "X=$($soll.X) Y=$($soll.Y) W=$($soll.Width) H=$($soll.Height)"
            Ist  = "X=$($ist.X) Y=$($ist.Y) W=$($ist.Width) H=$($ist.Height)"
            Diff = "dX=$xDiff dY=$yDiff dW=$wDiff dH=$hDiff"
            Hwnd = $ist.Hwnd
        }
        Write-Host "[!] $key - ABWEICHUNG (dX=$xDiff dY=$yDiff dW=$wDiff dH=$hDiff)" -ForegroundColor Yellow
        
        # AutoCorrect
        if ($AutoCorrect) {
            try {
                $hwnd = [IntPtr][Convert]::ToInt64($ist.Hwnd, 16)
                [void][Win32]::MoveWindow($hwnd, [int]$soll.X, [int]$soll.Y, [int]$soll.Width, [int]$soll.Height, $true)
                Write-Host "   → Korrigiert!" -ForegroundColor Green
            }
            catch {
                Write-Warning "   → Korrektur fehlgeschlagen: $($_.Exception.Message)"
            }
        }
    }
}

# --- Zusammenfassung ---
Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "             ZUSAMMENFASSUNG" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

$total = $sollState.Keys.Count
$correctCount = $correctWindows.Count
$incorrectCount = $incorrectWindows.Count
$missingCount = $missingWindows.Count

Write-Host "Gesamt: $total Fenster" -ForegroundColor Gray
Write-Host "[OK] Korrekt: $correctCount" -ForegroundColor Green
Write-Host "[!] Abweichend: $incorrectCount" -ForegroundColor Yellow
Write-Host "[X] Fehlend: $missingCount" -ForegroundColor Red

if ($incorrectCount -gt 0) {
    Write-Host "`nAbweichende Fenster:" -ForegroundColor Yellow
    $incorrectWindows | Format-Table -AutoSize | Out-String | Write-Host
}

if ($missingCount -gt 0) {
    Write-Host "`nFehlende Fenster:" -ForegroundColor Red
    $missingWindows | Format-Table -AutoSize | Out-String | Write-Host
}

Write-Host "============================================`n" -ForegroundColor Cyan

# Exit Code für Automatisierung
if ($incorrectCount -gt 0 -or $missingCount -gt 0) {
    exit 1  # Fehler
}
else {
    exit 0  # Alles OK
}
