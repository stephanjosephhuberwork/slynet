<# ============================================
 Promote-FromInventory.ps1
 Beschreibung:
   Übernimmt ausgewählte Fenster aus der Diagnose-JSON (windowinventory.json)
   in die produktive windowconfig.json für die gewählte Umgebung.
   Neu: Filter nach MonitorIndex / MonitorDeviceName und optional Monitor-Metadaten in der Ziel-Config.
 Voraussetzungen:
   - Windows
   - PowerShell 5.1 oder 7+
   - Diagnose via Export-WindowInventory.ps1 vorhanden
   - Modules/EnvDetection/EnvDetection.psm1 vorhanden (für auto-Umgebung)
 Autor: SHU/Copilot
 Datum: 2025-11-06
============================================ #>

[CmdletBinding()]
param(
    [ValidateSet('auto', 'home', 'office', 'mobile', 'unknown')]
    [string]$EnvType = 'auto',

    [string]$InventoryPath = $(Join-Path $PSScriptRoot 'windowinventory.json'),
    [string]$ConfigPath = $(Join-Path $PSScriptRoot 'windowconfig.json'),

    # Auswahlkriterien (ODER-verknüpft)
    [string[]]$Process,
    [string[]]$TitleContains,
    [string]$TitleRegex,

    # Monitor-Filter (UND-verknüpft mit obigen Kriterien, wenn gesetzt)
    [int[]]$MonitorIndex,
    [string[]]$MonitorDeviceName,

    # Optional: Prozess -> Friendly Mapping erzwingen
    [hashtable]$FriendlyByProcess,

    # Optional: Monitor-Metadaten zusätzlich in der produktiven JSON mitspeichern
    [switch]$IncludeMonitorMeta
)

$ErrorActionPreference = 'Stop'

# --- Modul laden ---
$modulePath = Join-Path $PSScriptRoot 'Modules/EnvDetection/EnvDetection.psm1'
if (-not (Test-Path $modulePath)) { throw "Modul nicht gefunden: $modulePath" }
Import-Module $modulePath -Force

# --- Umgebung bestimmen ---
if ($EnvType -eq 'auto') { $EnvType = Get-EnvironmentType }
Write-Host "Ziel-Umgebung: $EnvType"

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

# --- Diagnose laden ---
if (-not (Test-Path $InventoryPath)) { throw "Diagnose-Datei nicht gefunden: $InventoryPath" }
$invText = Get-Content $InventoryPath -Raw
try { $inventory = $invText | ConvertFrom-Json -AsHashtable } catch { $inventory = ConvertTo-Hashtable ($invText | ConvertFrom-Json) }

if (-not $inventory.ContainsKey($EnvType)) {
    throw "Keine Diagnose für Umgebung '$EnvType' gefunden in $InventoryPath"
}

# Fenster aus Diagnose extrahieren (bevorzugt gruppiert)
$envBlock = $inventory[$EnvType]
$windows = @()

if ($envBlock.ContainsKey('Monitors')) {
    foreach ($m in $envBlock['Monitors']) {
        foreach ($w in $m['Windows']) { $windows += $w }
    }
}
elseif ($envBlock.ContainsKey('WindowsFlat')) {
    $windows = $envBlock['WindowsFlat']
}
else {
    throw "Diagnose-Struktur unbekannt: weder 'Monitors' noch 'WindowsFlat' gefunden."
}

if (-not $windows -or $windows.Count -eq 0) { throw "Diagnose enthält keine Fenster für '$EnvType'." }

# --- Auswahl anwenden ---
$selected = @()

foreach ($w in $windows) {
    $match = $false

    # OR-Kriterien: Prozess / Titel-Teilstring / Regex
    if ($Process -and $w.Process) {
        if ($Process -contains $w.Process) { $match = $true }
    }

    if (-not $match -and $TitleContains) {
        foreach ($frag in $TitleContains) {
            if ($w.Title -and $w.Title.IndexOf($frag, [System.StringComparison]::InvariantCultureIgnoreCase) -ge 0) {
                $match = $true; break
            }
        }
    }

    if (-not $match -and $TitleRegex) {
        if ($w.Title -and ($w.Title -match $TitleRegex)) { $match = $true }
    }

    if (-not $match) { continue }

    # UND-Kriterien: Monitor-Filter (falls gesetzt)
    if ($MonitorIndex) {
        if ($null -eq $w.MonitorIndex -or ($MonitorIndex -notcontains [int]$w.MonitorIndex)) { continue }
    }
    if ($MonitorDeviceName) {
        if (-not $w.MonitorDeviceName -or ($MonitorDeviceName -notcontains [string]$w.MonitorDeviceName)) { continue }
    }

    $selected += $w
}

if ($selected.Count -eq 0) {
    Write-Warning "Keine Fenster gemäss Kriterien gefunden."
    return
}

# --- Produktive Config laden/aufbauen ---
if (Test-Path $ConfigPath) {
    $cfgText = Get-Content $ConfigPath -Raw
    try { $cfg = $cfgText | ConvertFrom-Json -AsHashtable } catch { $cfg = ConvertTo-Hashtable ($cfgText | ConvertFrom-Json) }
}
else {
    $cfg = @{}
}

if (-not $cfg.ContainsKey($EnvType)) { $cfg[$EnvType] = @{} }

# --- Friendly-Namen bestimmen und übernehmen ---
$added = 0
foreach ($w in $selected) {
    $friendly =
    if ($FriendlyByProcess -and $w.Process -and $FriendlyByProcess.ContainsKey($w.Process)) {
        $FriendlyByProcess[$w.Process]
    }
    elseif ($w.Friendly) {
        $w.Friendly
    }
    elseif ($w.Process) {
        $w.Process
    }
    else {
        $w.Title
    }

    if (-not $friendly) { continue }

    $entry = @{
        X      = [int]$w.X
        Y      = [int]$w.Y
        Width  = [int]$w.Width
        Height = [int]$w.Height
    }

    if ($IncludeMonitorMeta) {
        $entry['MonitorIndex'] = $w.MonitorIndex
        $entry['MonitorDeviceName'] = $w.MonitorDeviceName
    }

    $cfg[$EnvType][$friendly] = $entry
    $added++
}

# --- Speichern ---
$cfg | ConvertTo-Json -Depth 12 | Set-Content -Path $ConfigPath -Encoding UTF8
Write-Host ("Übernommen: {0} Fenster → {1} [{2}]" -f $added, $ConfigPath, $EnvType)