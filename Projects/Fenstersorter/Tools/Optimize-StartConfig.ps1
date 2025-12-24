<# ============================================
 Optimize-StartConfig.ps1
 Beschreibung:
   Analysiert success_metrics.json und optimiert automatisch:
   - Startreihenfolge (basierend auf Ladezeiten)
   - Wartezeiten (PostLaunchWaitSec)
   - windowconfig.json wird automatisch angepasst
   
 Parameter:
   -DryRun: Nur analysieren, keine Änderungen vornehmen
   -Force: Optimierung auch bei guter Erfolgsrate durchführen
   
 Autor: SHU/Copilot
 Datum: 2025-12-10
============================================ #>

[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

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

Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "   AUTOMATISCHE CONFIG-OPTIMIERUNG" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# --- Lade Metriken ---
$metricsFile = Join-Path $PSScriptRoot '..\Logs\success_metrics.json'
if (-not (Test-Path $metricsFile)) {
    Write-Warning "Keine Metriken gefunden. Bitte erst StartMyDay.ps1 ausführen."
    return
}

$metricsRaw = Get-Content $metricsFile -Raw | ConvertFrom-Json
$metrics = ConvertTo-Hashtable -InputObject $metricsRaw

# --- Analyse ---
Write-Host "`n[ANALYSIS]" -ForegroundColor Cyan

$windowStats = $metrics.WindowStats
$totalRuns = 0
if ($metrics.History) {
    foreach ($date in $metrics.History.Keys) {
        $totalRuns += $metrics.History[$date].Count
    }
}

Write-Host "Gesamt-Starts: $totalRuns"

# Berechne Gesamt-Erfolgsrate
$allSuccessRates = @()
if ($metrics.History) {
    foreach ($date in $metrics.History.Keys) {
        foreach ($run in $metrics.History[$date]) {
            $allSuccessRates += $run.SuccessRate
        }
    }
}
$avgSuccessRate = if ($allSuccessRates.Count -gt 0) { ($allSuccessRates | Measure-Object -Average).Average } else { 0 }

Write-Host "Durchschnittliche Erfolgsrate: $([math]::Round($avgSuccessRate * 100, 1))%"

# Prüfe ob Optimierung nötig
if (-not $Force -and $avgSuccessRate -ge $metrics.Config.MinSuccessRate) {
    Write-Host "`n[OK] Erfolgsrate über $($metrics.Config.MinSuccessRate * 100)% - Keine Optimierung nötig!" -ForegroundColor Green
    Write-Host "   (Verwende -Force um trotzdem zu optimieren)" -ForegroundColor Gray
    return
}

Write-Host "`n[RECOMMENDATIONS]" -ForegroundColor Yellow

# --- Analysiere jedes Fenster ---
$recommendations = @()

foreach ($key in $windowStats.Keys) {
    $name = $key
    $stats = $windowStats[$key]
    
    if ($stats.TotalAttempts -eq 0) { continue }
    
    $successRate = $stats.SuccessCount / $stats.TotalAttempts
    $avgLoadTime = if ($stats.AvgLoadTime) { $stats.AvgLoadTime } else { 0 }
    
    Write-Host "`n  $name"
    Write-Host "    Erfolgsrate: $([math]::Round($successRate * 100, 0))% ($($stats.SuccessCount)/$($stats.TotalAttempts))"
    Write-Host "    Ø Ladezeit: $([math]::Round($avgLoadTime, 1))s"
    
    $recommendation = [PSCustomObject]@{
        Name          = $name
        SuccessRate   = $successRate
        AvgLoadTime   = $avgLoadTime
        Priority      = 0  # Je höher, desto früher in Startreihenfolge
        NeedsMoreTime = $false
    }
    
    # Wenn Erfolgsrate niedrig: Höhere Priorität (früher starten)
    if ($successRate -lt 0.8) {
        Write-Host "    [!] Niedrige Erfolgsrate -> Früher starten" -ForegroundColor Yellow
        $recommendation.Priority = 100 - ($successRate * 100)  # Je niedriger Rate, desto höher Priority
        $recommendation.NeedsMoreTime = $true
    }
    elseif ($avgLoadTime -gt 10) {
        Write-Host "    [S] Lange Ladezeit -> Früher starten" -ForegroundColor Yellow
        $recommendation.Priority = $avgLoadTime * 2
    }
    else {
        Write-Host "    [OK] OK" -ForegroundColor Green
        $recommendation.Priority = - $avgLoadTime  # Schnelle Apps später
    }
    
    $recommendations += $recommendation
}

# --- Optimierte Startreihenfolge ---
$sortedApps = $recommendations | Sort-Object -Property Priority -Descending

Write-Host "`n[OPTIMIZED START ORDER]" -ForegroundColor Cyan
$sortedApps | ForEach-Object {
    $icon = if ($_.NeedsMoreTime) { "(!!)" } elseif ($_.AvgLoadTime -gt 10) { "(! )" } else { "(OK)" }
    Write-Host "  $icon $($_.Name) (Priority: $([math]::Round($_.Priority, 1)), Ø $([math]::Round($_.AvgLoadTime, 1))s)"
}

# --- Empfohlene Wartezeit ---
$maxLoadTime = ($recommendations | Measure-Object -Property AvgLoadTime -Maximum).Maximum
$recommendedWaitSec = [math]::Max(10, [math]::Ceiling($maxLoadTime * 1.2))  # 20% Puffer

Write-Host "`n[TIME RECOMMENDATION]" -ForegroundColor Cyan
Write-Host "  PostLaunchWaitSec: $recommendedWaitSec Sekunden (bisher: Config-Wert)"

# --- Anwendung (wenn nicht DryRun) ---
if ($DryRun) {
    Write-Host "`n⚠️  DRY-RUN Modus - Keine Änderungen vorgenommen." -ForegroundColor Yellow
    Write-Host "   Entferne -DryRun um Optimierungen anzuwenden." -ForegroundColor Gray
    return
}

Write-Host "`n🔧 ANWENDE OPTIMIERUNGEN..." -ForegroundColor Cyan

# --- Lade windowconfig.json ---
$configFile = Join-Path $PSScriptRoot '..\windowconfig.json'
$config = Get-Content $configFile -Raw | ConvertFrom-Json

# Mapping: Friendly Name → Command
$commandMap = @{}
foreach ($app in $config.Apps) {
    $appStr = $app.ToString()
    # Extrahiere Namen aus Pfad oder Command
    if ($appStr -match '\\([^\\]+)\.exe') {
        $friendlyName = $matches[1]
        $commandMap[$friendlyName] = $appStr
    }
    elseif ($appStr -eq 'outlook') {
        $commandMap['Outlook'] = $appStr
    }
    elseif ($appStr -eq 'msteams:') {
        $commandMap['Microsoft Teams'] = $appStr
    }
    elseif ($appStr -eq 'msedge') {
        $commandMap['Edge'] = $appStr
    }
    elseif ($appStr -eq 'notepad++') {
        $commandMap['Notepad++'] = $appStr
    }
    elseif ($appStr -match 'shell:AppsFolder') {
        $commandMap['M365Copilot'] = $appStr
    }
}

# Erstelle optimierte App-Liste
$optimizedApps = @()
foreach ($app in $sortedApps) {
    foreach ($key in $commandMap.Keys) {
        if ($app.Name -match $key -or $key -match $app.Name) {
            $optimizedApps += $commandMap[$key]
            break
        }
    }
}

# Fallback: Übernehme Apps die nicht in Metrics sind
foreach ($app in $config.Apps) {
    if ($app -notin $optimizedApps) {
        $optimizedApps += $app
    }
}

# Update Config
$config.Apps = $optimizedApps

# Speichern
$config | ConvertTo-Json -Depth 10 | Set-Content $configFile -Encoding UTF8

Write-Host "  [OK] windowconfig.json aktualisiert (Startreihenfolge optimiert)" -ForegroundColor Green

# Update Metriken
$metrics.Config.LastOptimization = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$metrics.Config.OptimizationCount++

$metrics | ConvertTo-Json -Depth 10 | Set-Content $metricsFile -Encoding UTF8

Write-Host "  [OK] success_metrics.json aktualisiert" -ForegroundColor Green

# --- Backup erstellen ---
$backupFile = Join-Path $PSScriptRoot "..\Logs\windowconfig_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss').json"
$config | ConvertTo-Json -Depth 10 | Set-Content $backupFile -Encoding UTF8
Write-Host "  [OK] Backup erstellt: $backupFile" -ForegroundColor Green

Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "[OK] OPTIMIERUNG ABGESCHLOSSEN!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "`nNächster Start wird optimierte Config verwenden.`n" -ForegroundColor Gray
