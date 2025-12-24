<# ============================================
 Track-StartMetrics.ps1
 Beschreibung:
   Erfasst Erfolgsmetriken für jeden Start und speichert diese in success_metrics.json
   Wird automatisch von StartMyDay.ps1 aufgerufen.
   
 Parameter:
   -WindowResults: Array mit Ergebnissen (Erfolgreich/Fehlgeschlagen)
   -EnvType: Umgebung (home/office/mobile)
   -TotalStartTime: Gesamte Startzeit in Sekunden
   
 Autor: SHU/Copilot
 Datum: 2025-12-10
============================================ #>

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [array]$WindowResults,  # Array von PSCustomObjects mit Name, Success, LoadTime
    
    [Parameter(Mandatory)]
    [string]$EnvType,
    
    [int]$TotalStartTime = 0
)

$ErrorActionPreference = 'Continue'

# --- JSON-Helper ---
function ConvertTo-Hashtable {
    param([Parameter(Mandatory)][object]$InputObject)
    if ($null -eq $InputObject) { return $null }
    if ($InputObject -is [string] -or $InputObject.GetType().IsPrimitive) { return $InputObject }
    if ($InputObject -is [System.Collections.IDictionary]) {
        $ht = @{}
        foreach ($k in $InputObject.Keys) { $ht[$k] = ConvertTo-Hashtable $InputObject[$k] }
        return $ht
    }
    if ($InputObject -is [System.Collections.IEnumerable]) {
        $arr = @()
        foreach ($i in $InputObject) { $arr += , (ConvertTo-Hashtable $i) }
        return $arr
    }
    if ($InputObject -is [psobject]) {
        $ht = @{}
        foreach ($p in $InputObject.PSObject.Properties) { $ht[$p.Name] = ConvertTo-Hashtable $p.Value }
        return $ht
    }
    return $InputObject
}

$metricsFile = Join-Path $PSScriptRoot '..\Logs\success_metrics.json'
$timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$dateKey = Get-Date -Format 'yyyy-MM-dd'

# --- Lade existierende Metriken ---
if (Test-Path $metricsFile) {
    try {
        $metricsRaw = Get-Content $metricsFile -Raw | ConvertFrom-Json
        $metrics = ConvertTo-Hashtable -InputObject $metricsRaw
    }
    catch {
        $metrics = @{}
    }
}
else {
    $metrics = @{}
}

# --- Initialisiere Struktur wenn nötig ---
if (-not $metrics.ContainsKey('History')) {
    $metrics['History'] = @{}
}
if (-not $metrics.ContainsKey('WindowStats')) {
    $metrics['WindowStats'] = @{}
}
if (-not $metrics.ContainsKey('Config')) {
    $metrics['Config'] = @{
        LastOptimization          = $null
        OptimizationCount         = 0
        MinSuccessRate            = 0.90  # 90% Erfolgsrate angestrebt
        MinRunsBeforeOptimization = 3  # Mindestens 3 Starts vor Optimierung
    }
}

# --- Erfasse heutigen Start ---
if (-not $metrics.History.ContainsKey($dateKey)) {
    $metrics.History[$dateKey] = @()
}

$runEntry = @{
    Timestamp      = $timestamp
    EnvType        = $EnvType
    TotalStartTime = $TotalStartTime
    Windows        = @()
    SuccessRate    = 0
}

$successCount = 0
$totalCount = $WindowResults.Count

foreach ($result in $WindowResults) {
    $windowName = $result.Name
    $success = $result.Success
    $loadTime = if ($result.PSObject.Properties['LoadTime']) { $result.LoadTime } else { 0 }
    
    # Update RunEntry
    $runEntry.Windows += @{
        Name     = $windowName
        Success  = $success
        LoadTime = $loadTime
    }
    
    if ($success) { $successCount++ }
    
    # Update Fenster-Statistiken
    if (-not $metrics.WindowStats.ContainsKey($windowName)) {
        $metrics.WindowStats[$windowName] = @{
            TotalAttempts = 0
            SuccessCount  = 0
            FailCount     = 0
            AvgLoadTime   = 0
            LoadTimes     = @()
            LastSuccess   = $null
            LastFail      = $null
        }
    }
    
    $stats = $metrics.WindowStats[$windowName]
    $stats.TotalAttempts++
    
    if ($success) {
        $stats.SuccessCount++
        $stats.LastSuccess = $timestamp
    }
    else {
        $stats.FailCount++
        $stats.LastFail = $timestamp
    }
    
    # LoadTime (nur die letzten 10 speichern für gleitenden Durchschnitt)
    if ($loadTime -gt 0) {
        $stats.LoadTimes += $loadTime
        if ($stats.LoadTimes.Count -gt 10) {
            $stats.LoadTimes = $stats.LoadTimes[-10..-1]  # Nur letzte 10
        }
        $stats.AvgLoadTime = ($stats.LoadTimes | Measure-Object -Average).Average
    }
}

$runEntry.SuccessRate = if ($totalCount -gt 0) { [math]::Round($successCount / $totalCount, 2) } else { 0 }

# History-Entry speichern (nur letzte 30 Tage)
$metrics.History[$dateKey] += $runEntry
if ($metrics.History.Keys.Count -gt 30) {
    $oldestKeys = $metrics.History.Keys | Sort-Object | Select-Object -First ($metrics.History.Keys.Count - 30)
    foreach ($key in $oldestKeys) {
        $metrics.History.Remove($key)
    }
}

# --- Speichern ---
try {
    $metrics | ConvertTo-Json -Depth 10 | Set-Content $metricsFile -Encoding UTF8
    Write-Host "[OK] Metriken gespeichert: $successCount/$totalCount erfolgreich ($([math]::Round($runEntry.SuccessRate * 100, 0))%)" -ForegroundColor Green
}
catch {
    Write-Warning "Fehler beim Speichern der Metriken: $($_.Exception.Message)"
}

# --- Prüfe ob Optimierung nötig ---
$totalRuns = ($metrics.History.Values | ForEach-Object { $_.Count } | Measure-Object -Sum).Sum
$shouldOptimize = $false

if ($totalRuns -ge $metrics.Config.MinRunsBeforeOptimization) {
    if ($runEntry.SuccessRate -lt $metrics.Config.MinSuccessRate) {
        $shouldOptimize = $true
        Write-Host "`n[!] Erfolgsrate unter $($metrics.Config.MinSuccessRate * 100)% - Optimierung empfohlen!" -ForegroundColor Yellow
    }
}

# Return Info für aufrufendes Script
return @{
    SuccessRate    = $runEntry.SuccessRate
    TotalRuns      = $totalRuns
    ShouldOptimize = $shouldOptimize
}
