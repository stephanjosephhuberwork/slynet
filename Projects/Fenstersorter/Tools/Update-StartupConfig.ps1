<# ============================================
 Update-StartupConfig.ps1
 Beschreibung:
   Überträgt die erfassten Fenster aus windowinventory.json
   in die produktive windowconfig.json für die Startkonfiguration
 Autor: SHU/Copilot
 Datum: 2025-12-04
============================================ #>

param(
    [string]$EnvType = 'office',
    [string]$InventoryPath = $(Join-Path $PSScriptRoot 'windowinventory.json'),
    [string]$ConfigPath = $(Join-Path $PSScriptRoot 'windowconfig.json')
)

$ErrorActionPreference = 'Stop'

Write-Host "`n=== UPDATE STARTKONFIGURATION ===" -ForegroundColor Cyan

# --- Inventory laden ---
if (-not (Test-Path $InventoryPath)) {
    throw "Inventory nicht gefunden: $InventoryPath"
}

$invText = Get-Content $InventoryPath -Raw
$inventory = $invText | ConvertFrom-Json

if (-not $inventory.$EnvType) {
    throw "Keine Daten für Umgebung '$EnvType' im Inventory gefunden"
}

$windows = $inventory.$EnvType.WindowsFlat

Write-Host "Gefundene Fenster: $($windows.Count)" -ForegroundColor Yellow

# --- App-Liste erstellen ---
# Mapping von Prozessnamen zu Start-Kommandos
$processToCommand = @{
    'ms-teams'             = 'msteams:'
    'OUTLOOK'              = 'outlook'
    'msedge'               = 'msedge'
    'Code'                 = 'code'
    'notepad++'            = 'notepad++'
    'RemoteDesktopManager' = 'RemoteDesktopManager'
    'prtgdesktop'          = 'PRTGDesktop'
    'AuftragCHSQL'         = 'C:\Program Files (x86)\SelectLineSQL\AuftragCHSQL.exe'
    'M365Copilot'          = 'M365Copilot' # TODO: Prüfen ob das startet, evtl. shell:AppsFolder\... nötig
    'explorer'             = 'explorer'
}

# Eindeutige Prozesse sammeln (ohne System-Tools)
$excludeProcesses = @('Antigravity', 'SystemSettings', 'TextInputHost', 'Microsoft.CmdPal.UI', 'ApplicationFrameHost')
$uniqueProcesses = $windows | 
Where-Object { $excludeProcesses -notcontains $_.Process } |
Select-Object -Unique Process |
ForEach-Object { $_.Process }

$appList = @()
foreach ($proc in $uniqueProcesses) {
    if ($processToCommand.ContainsKey($proc)) {
        $appList += $processToCommand[$proc]
    }
    else {
        $appList += $proc
    }
}

Write-Host "`nApps zum Start:" -ForegroundColor Green
$appList | ForEach-Object { Write-Host "  - $_" -ForegroundColor White }

# --- Fenster-Positionen erstellen ---
$windowPositions = @{}

foreach ($win in $windows) {
    # Überspringe System-Fenster
    if ($excludeProcesses -contains $win.Process) {
        continue
    }
    
    $key = $win.Friendly
    
    # Stelle sicher, dass der Key eindeutig ist
    $counter = 2
    $originalKey = $key
    while ($windowPositions.ContainsKey($key)) {
        $key = "$originalKey $counter"
        $counter++
    }
    
    $windowPositions[$key] = @{
        X            = [int]$win.X
        Y            = [int]$win.Y
        Width        = [int]$win.Width
        Height       = [int]$win.Height
        MonitorIndex = [int]$win.MonitorIndex
    }
}

Write-Host "`nFenster-Positionen: $($windowPositions.Count)" -ForegroundColor Green

# --- JSON-Helper ---
function ConvertTo-Hashtable {
    param([Parameter(Mandatory)][object]$InputObject)
    if ($null -eq $InputObject) { return $null }
    if ($InputObject -is [string] -or $InputObject.GetType().IsPrimitive) { return $InputObject }
    if ($InputObject -is [System.Collections.IDictionary]) {
        $ht = @{}; foreach ($k in $InputObject.Keys) { $ht[$k] = ConvertTo-Hashtable $InputObject[$k] }; return $ht
    }
    if ($InputObject -is [System.Collections.IEnumerable]) {
        $arr = @(); foreach ($i in $InputObject) { $arr += , (ConvertTo-Hashtable $i) }; return $arr
    }
    if ($InputObject -is [psobject]) {
        $ht = @{}; foreach ($p in $InputObject.PSObject.Properties) { $ht[$p.Name] = ConvertTo-Hashtable $p.Value }; return $ht
    }
    return $InputObject
}

# --- Config laden oder erstellen ---
if (Test-Path $ConfigPath) {
    $cfgText = Get-Content $ConfigPath -Raw
    try {
        $config = $cfgText | ConvertFrom-Json -AsHashtable
    }
    catch {
        $config = ConvertTo-Hashtable -InputObject ($cfgText | ConvertFrom-Json)
    }
}
else {
    $config = @{}
}

# --- Config aktualisieren ---
$config['Apps'] = $appList
$config[$EnvType] = $windowPositions

# Andere Umgebungen beibehalten oder als leer initialisieren
foreach ($env in @('home', 'mobile')) {
    if (-not $config.ContainsKey($env)) {
        $config[$env] = @{}
    }
}

# --- Speichern ---
$config | ConvertTo-Json -Depth 10 | Set-Content -Path $ConfigPath -Encoding UTF8

Write-Host "`n[OK] Konfiguration gespeichert: $ConfigPath" -ForegroundColor Green
Write-Host "  - $($appList.Count) Apps in der Startliste" -ForegroundColor White
Write-Host "  - $($windowPositions.Count) Fenster-Positionen für '$EnvType'" -ForegroundColor White
