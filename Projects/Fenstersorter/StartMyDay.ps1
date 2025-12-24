<# ============================================
 StartMyDay.ps1
 Beschreibung:
   Erkennt die Umgebung (home/office/mobile) via EnvDetection,
   startet definierte Programme parallel und 
   positioniert deren Fenster gemäss windowconfig.json.
   
   Features:
   - Initiale Startverzögerung (10s) für Windows-Dienste
   - Automatische Umgebungserkennung
   - Paralleler App-Start (alle Apps gleichzeitig)
   - Intelligentes Warten (prüft wann Apps bereit sind, statt blind zu warten)
   - 4-Phasen-Positionierung (Smart Wait + Phase 1 + Retry + Validierung + ML)
   - Unterstützung für Fenstertitel-Matching (z.B. für Outlook Reminder)
   - Selbstlernendes System mit Metriken-Tracking
   - Automatische Optimierung basierend auf Erfolgsrate
   - FancyZones-Kompatibilität (temporäre Deaktivierung während Positionierung)
   - Fehler-Log und Zusammenfassung

 Voraussetzungen:
   - Windows
   - PowerShell 5.1 oder 7+
   - windowconfig.json im selben Verzeichnis
   - Modules/EnvDetection/EnvDetection.psm1
   - FancyZones-Helper.ps1 (optional, für PowerToys Kompatibilität)
 Autor: SHU/Antigravity
 Datum: 2025-12-24
 Version: 3.5
 Update Notes:
   - Fix: ASCII-only Status-Symbole für stabilen Parser in PS 5.1
   - Fix: Robuste JSON-Hashtable Konvertierung (ContainsKey Fix)
   - Fix: Outlook-Reminder Erkennung via EnumWindows im Inventory-Tool
   - Fix: SelectLine / AuftragCHSQL Prozess-Mapping stabilisiert
============================================ #>

[CmdletBinding()]
param(
    # 'auto' = Erkennung via Modul; ansonsten explizit 'home' | 'office' | 'mobile' | 'unknown'
    [ValidateSet('auto', 'home', 'office', 'mobile', 'unknown')]
    [string]$EnvType = 'auto',

    # Startup-Verhalten
    [int]$InitialDelaySec = 10,         # Wartezeit nach Script-Start (gibt Windows Zeit für Dienste etc.)
    [switch]$SkipAppLaunch,             # Wenn gesetzt, werden keine Apps gestartet; nur Re-Layout
    [int]$LaunchDelayMs = 100,          # Wartezeit zwischen Starts einzelner Apps (kurz, da parallel)
    
    # Intelligentes Warten auf App-Bereitschaft
    [int]$AppReadyTimeout = 120,        # Max. Wartezeit bis Apps bereit sind (Sekunden)
    [double]$TargetReadyPercent = 0.8,  # Starte Positionierung wenn X% der Apps bereit (0.0-1.0)
    [int]$ReadyCheckInterval = 5,       # Prüfe alle X Sekunden ob Apps bereit sind

    # Layout-Anwendung
    [int]$FindWindowMaxAttempts = 3,    # Versuche für Fenstersuche (weniger, da Apps länger Zeit hatten)
    [int]$FindWindowDelayMs = 300,      # Pause zwischen Versuchen

    # Fallback: Wenn kein Fenster gefunden wird, zentriere auf dem in der Config angegebenen Monitor
    [switch]$CenterOnConfiguredMonitorIfMissing
)

$ErrorActionPreference = 'Stop'

# --- Module laden ---
$modulePath = Join-Path $PSScriptRoot 'Modules/EnvDetection/EnvDetection.psm1'
if (-not (Test-Path $modulePath)) { throw "Modul nicht gefunden: $modulePath" }
Import-Module $modulePath -Force

# FancyZones-Helper laden (für temporäre Deaktivierung während Positionierung)
$fzHelperPath = Join-Path $PSScriptRoot 'Tools\FancyZones-Helper.ps1'
if (Test-Path $fzHelperPath) {
    . $fzHelperPath
    Write-Verbose "FancyZones-Helper geladen."
}
else {
    Write-Warning "FancyZones-Helper.ps1 nicht gefunden. FancyZones könnte Fensterpositionierung stören."
}

# --- Umgebung bestimmen und Monitore einlesen ---
if ($EnvType -eq 'auto') { $EnvType = Get-EnvironmentType }

Add-Type -AssemblyName System.Windows.Forms
$screens = [System.Windows.Forms.Screen]::AllScreens
$monitorCount = $screens.Count
Write-Host "Erkannte Umgebung: $EnvType ($monitorCount Monitore)"

# Log detection for debugging
$logDir = Join-Path $PSScriptRoot "Logs"
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
$detectLog = Join-Path $logDir "DetectionLog.txt"
"[$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))] Env: $EnvType | Monitors: $monitorCount" | Out-File $detectLog -Append -Encoding utf8

# --- Notification-Helper ---
function Show-Notification {
    param([string]$Title, [string]$Message)
    try {
        $null = Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        $notify = New-Object System.Windows.Forms.NotifyIcon
        $notify.Icon = [System.Drawing.SystemIcons]::Information
        $notify.BalloonTipTitle = $Title
        $notify.BalloonTipText = $Message
        $notify.Visible = $true
        $notify.ShowBalloonTip(5000)
        # Prevent immediate garbage collection
        if (-not $global:NotificationBucket) { $global:NotificationBucket = @() }
        $global:NotificationBucket += $notify
    }
    catch {
        Write-Warning "Konnte Benachrichtigung nicht anzeigen: $_"
    }
}

Show-Notification -Title "Fenstersorter gestartet" -Message "Umgebung: $EnvType | Monitore: $monitorCount"

# === INITIALE STARTVERZÖGERUNG ===
# Gibt Windows Zeit für Dienste-Start, Netzwerk-Initialisierung etc. nach dem Login
if ($InitialDelaySec -gt 0) {
    Write-Host "`n[Warte] Warte $InitialDelaySec Sekunden, damit Windows Dienste starten kann..." -ForegroundColor Yellow
    
    # Visueller Countdown
    for ($i = $InitialDelaySec; $i -gt 0; $i--) {
        if ($i % 10 -eq 0 -or $i -le 5) {
            Write-Host "  $i Sekunden verbleiben..." -ForegroundColor DarkGray
        }
        Start-Sleep -Seconds 1
    }
    
    Write-Host "[OK] Startverzögerung abgeschlossen. Starte nun Fenstersorter...`n" -ForegroundColor Green
}

# === TRACKING FÜR SELBSTLERNENDES SYSTEM ===
$scriptStartTime = Get-Date
$windowResults = @()  # Array für Tracking: Name, Success, LoadTime


# --- JSON-Helper ---
# Konvertiert JSON-Objekte rekursiv in Hashtables für einfachere Handhabung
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

# --- windowconfig.json laden ---
function Get-WindowConfig {
    $configPath = Join-Path $PSScriptRoot 'windowconfig.json'
    if (-not (Test-Path $configPath)) {
        throw "Konfigurationsdatei nicht gefunden: $configPath"
    }
    $jsonText = Get-Content $configPath -Raw
    try { return ($jsonText | ConvertFrom-Json -AsHashtable) }
    catch { return (ConvertTo-Hashtable -InputObject ($jsonText | ConvertFrom-Json)) }
}

# --- Win32-Interop ---
# Importiert native Windows-Funktionen zum Verschieben und Auslesen von Fenstern
# --- Win32-Interop ---
# Importiert native Windows-Funktionen zum Verschieben und Auslesen von Fenstern
if (-not ([System.Management.Automation.PSTypeName]'Win32WindowOps').Type) {
    Add-Type -TypeDefinition @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    using System.Collections.Generic;

    public class Win32WindowOps {
        [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
        
        public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc enumProc, IntPtr lParam);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder strText, int maxCount);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

        public static List<IntPtr> FindWindows(string titlePattern, int[] pids) {
            var windows = new List<IntPtr>();
            EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
                if (!IsWindowVisible(hWnd)) return true;

                uint pid;
                GetWindowThreadProcessId(hWnd, out pid);

                bool pidMatch = false;
                if (pids == null || pids.Length == 0) pidMatch = true;
                else {
                    foreach(int p in pids) {
                        if (p == pid) { pidMatch = true; break; }
                    }
                }

                if (pidMatch) {
                    windows.Add(hWnd);
                }

                return true;
            }, IntPtr.Zero);
            return windows;
        }
    }
"@
}

# --- Fenster finden (Robust) ---
# Sucht nach einem Fenster. Priorisiert Titel-Matching über alle Fenster.
# Wenn TitlePattern angegeben ist: Sucht alle sichtbaren Fenster, filtert nach Prozess (optional) und Titel.
# Wenn kein TitlePattern: Sucht nach Hauptfenster des Prozesses.
function Get-WindowHandle {
    param(
        [Parameter(Mandatory)][string]$Name, # Prozessname oder Identifier
        [string]$TitlePattern = "*",
        [int]$MaxAttempts = 3,
        [int]$DelayMs = 300
    )
    
    $targetPids = @()
    if (-not [string]::IsNullOrWhiteSpace($Name)) {
        try {
            $procs = Get-Process -Name $Name -ErrorAction SilentlyContinue
            if ($procs) { $targetPids = $procs.Id }
        }
        catch {}
    }

    for ($i = 0; $i -lt $MaxAttempts; $i++) {
        # Strategie A: Spezifisches Titel-Matching via EnumWindows (für Popups wie Reminder)
        if ($TitlePattern -ne "*" -and $TitlePattern -ne "") {
            # Suche alle Fenster der Ziel-Prozesse
            $foundHandles = [Win32WindowOps]::FindWindows($TitlePattern, [int[]]$targetPids)
            
            foreach ($hWnd in $foundHandles) {
                $sb = [System.Text.StringBuilder]::new(1024)
                [void][Win32WindowOps]::GetWindowText($hWnd, $sb, 1024)
                $txt = $sb.ToString()
                
                if ($txt -like $TitlePattern) {
                    return $hWnd
                }
            }
        }
        
        # Strategie B: Klassisches Hauptfenster (Fallback oder wenn kein spezieller Titel)
        if ($targetPids.Count -gt 0) {
            $p = Get-Process -Id $targetPids -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
            if ($p) {
                # Wenn Titel-Pattern "*", nimm einfach das Hauptfenster
                if ($TitlePattern -eq "*" -or $p.MainWindowTitle -like $TitlePattern) {
                    return $p.MainWindowHandle
                }
            }
        }

        Start-Sleep -Milliseconds $DelayMs
        
        # Aktualisiere PIDs (falls App erst jetzt gestartet ist)
        if (-not [string]::IsNullOrWhiteSpace($Name)) {
            try { $targetPids = (Get-Process -Name $Name -ErrorAction SilentlyContinue).Id } catch {}
        }
    }
    return [IntPtr]::Zero
}

# --- Intelligente App-Bereitschafts-Prüfung ---
# Prüft wie viele der konfigurierten Fenster bereits verfügbar sind.
function Test-WindowReadiness {
    param(
        [Parameter(Mandatory)][hashtable]$WindowConfig,
        [Parameter(Mandatory)][hashtable]$ProcessMapping
    )
    
    # Filtere den 'Apps' Key aus der Zählung
    $keysToCheck = $WindowConfig.Keys | Where-Object { $_ -ne 'Apps' }
    $totalWindows = ($keysToCheck | Measure-Object).Count
    $readyWindows = 0
    
    foreach ($key in $keysToCheck) {
        $procName = if ($ProcessMapping.ContainsKey($key)) { $ProcessMapping[$key] } else { $key }
        $win = $WindowConfig[$key]
        $titleMatch = if ($win.ContainsKey('TitleMatch')) { $win.TitleMatch } else { "*" }
        
        # Schneller Check (1 Versuch, 0ms Delay)
        $hWnd = Get-WindowHandle -Name $procName -TitlePattern $titleMatch -MaxAttempts 1 -DelayMs 0
        if ($hWnd -ne [IntPtr]::Zero) {
            $readyWindows++
        }
    }
    
    return @{
        Total   = $totalWindows
        Ready   = $readyWindows
        Percent = if ($totalWindows -gt 0) { $readyWindows / $totalWindows } else { 0 }
    }
}

# --- Fenster verschieben ---
function Set-WindowPosition {
    param(
        [Parameter(Mandatory)][IntPtr]$Handle,
        [Parameter(Mandatory)][int]$X,
        [Parameter(Mandatory)][int]$Y,
        [Parameter(Mandatory)][int]$Width,
        [Parameter(Mandatory)][int]$Height
    )
    [void][Win32WindowOps]::MoveWindow($Handle, $X, $Y, $Width, $Height, $true)
}

# --- Monitor-Funktionen ---
function Get-MonitorBoundsByIndex {
    param([int]$Index)
    if ($Index -lt 0 -or $Index -ge $screens.Count) { return $null }
    return @{
        X      = $screens[$Index].Bounds.X
        Y      = $screens[$Index].Bounds.Y
        Width  = $screens[$Index].Bounds.Width
        Height = $screens[$Index].Bounds.Height
    }
}

function CenterRectOnBounds {
    param(
        [int]$W, [int]$H,
        [hashtable]$Bounds
    )
    $cx = $Bounds.X + [math]::Floor(($Bounds.Width - $W) / 2)
    $cy = $Bounds.Y + [math]::Floor(($Bounds.Height - $H) / 2)
    return @{ X = $cx; Y = $cy; Width = $W; Height = $H }
}

# --- Konfiguration laden ---
$config = Get-WindowConfig
if ($config) {
    Write-Verbose "Config geladen. Gefundene Top-Level Keys: $($config.Keys -join ', ')"
}
else {
    Write-Warning "Config ist NULL!"
}

# Mapping Friendly -> Prozessname (für Fenstersuche).
# Dient der Übersetzung von Config-Namen zu echten Prozessnamen.
$processMap = @{
    "Notepad++"              = "notepad++"
    "Outlook"                = "OUTLOOK"
    "Microsoft Teams"        = "ms-teams"
    "Visual Studio Code"     = "Code"
    "Edge"                   = "msedge"
    "Remote Desktop Manager" = "RemoteDesktopManager"
    "SelectLine"             = "SelectLine"
    "MightyText"             = "MightyText"
    "OneNote"                = "ONENOTE"
    "P-Touch Editor"         = "Ptedit51"
    "WinMerge"               = "WinMergeU"
    "WinSCP"                 = "WinSCP"
    "Agent Ransack"          = "AgentRansack"
    "Explorer"               = "explorer"
    "Microsoft To Do"        = "Microsoft.Todos"
    "PRTG Desktop"           = "PRTGDesktop"
    "Everything"             = "Everything"
    "ksnip"                  = "ksnip"
    "AuftragCHSQL"           = "AuftragCHSQL"
    "M365Copilot"            = "M365Copilot"
    "OutlookReminder"        = "OUTLOOK"
}

# --- Config für Umgebung laden ---
if (-not $config.ContainsKey($EnvType)) {
    Write-Warning "Keine Konfiguration für Umgebung '$EnvType' gefunden."
    return
}
$entries = $config[$EnvType]


# --- Programme starten ---
# Startet die in der Config definierten Apps für die aktuelle Umgebung.
if (-not $SkipAppLaunch -and $entries.Apps) {
    Write-Host "`n--- Starte Anwendungen für '$EnvType' (Parallel-Loading) ---" -ForegroundColor Cyan
    
    $appsToStart = $entries['Apps']
    $startedCount = 0
    
    foreach ($appEntry in $appsToStart) {
        if ([string]::IsNullOrWhiteSpace($appEntry)) { continue }
        
        # Einfaches Parsen: "Command Argumente..."
        $cmd = $appEntry
        $argList = $null
        
        if ($appEntry -match '^"([^"]+)"\s*(.*)$') {
            $cmd = $matches[1]
            $argList = $matches[2]
        }
        elseif (-not (Test-Path $cmd -PathType Leaf) -and $appEntry -match '^(\S+)\s+(.*)$') {
            $cmd = $matches[1]
            $argList = $matches[2]
        }
        
        Write-Host "  ->  $cmd $(if($argList){$argList})" -ForegroundColor DarkGray
        try {
            if ($argList) {
                Start-Process -FilePath $cmd -ArgumentList $argList -ErrorAction Stop
            }
            else {
                Start-Process -FilePath $cmd -ErrorAction Stop
            }
            $startedCount++
        }
        catch {
            Write-Warning "    [X] Fehler beim Starten von '$cmd': $($_.Exception.Message)"
        }
        
        Start-Sleep -Milliseconds $LaunchDelayMs
    }
    
    Write-Host "  [OK] $startedCount Apps gestartet (laden parallel im Hintergrund)`n" -ForegroundColor Green
}

# === INTELLIGENTES WARTEN AUF APP-BEREITSCHAFT ===
# Wir warten nicht blind, sondern prüfen regelmäßig ob die Apps bereit sind.
if (-not $SkipAppLaunch -and $entries.Apps -and $entries.Apps.Count -gt 0) {
    
    Write-Host "--- Intelligentes Warten auf App-Bereitschaft ---" -ForegroundColor Cyan
    Write-Host "  Ziel: $([math]::Round($TargetReadyPercent * 100))% der Fenster bereit" -ForegroundColor Gray
    Write-Host "  Timeout: $AppReadyTimeout Sekunden`n" -ForegroundColor Gray
    
    $waitStartTime = Get-Date
    $lastCheckTime = $waitStartTime
    $checkCount = 0
    
    while (((Get-Date) - $waitStartTime).TotalSeconds -lt $AppReadyTimeout) {
        # Prüfe nur alle $ReadyCheckInterval Sekunden
        if (((Get-Date) - $lastCheckTime).TotalSeconds -ge $ReadyCheckInterval) {
            $checkCount++
            $readiness = Test-WindowReadiness -WindowConfig $entries -ProcessMapping $processMap
            
            $elapsed = [math]::Round(((Get-Date) - $waitStartTime).TotalSeconds, 1)
            $percentReady = [math]::Round($readiness.Percent * 100, 1)
            
            Write-Host ("  [{0:000}s] {1}/{2} Fenster bereit ({3}%)" -f $elapsed, $readiness.Ready, $readiness.Total, $percentReady) -ForegroundColor DarkGray
            
            # Ziel erreicht?
            if ($readiness.Percent -ge $TargetReadyPercent) {
                Write-Host "`n  [OK] Ziel erreicht! $($readiness.Ready)/$($readiness.Total) Fenster sind bereit." -ForegroundColor Green
                Write-Host "  [Zeit]  Gewartet: $elapsed Sekunden`n" -ForegroundColor Green
                break
            }
            
            $lastCheckTime = Get-Date
        }
        
        # Kurze Pause bevor nächster Check-Zyklus
        Start-Sleep -Milliseconds 500
    }
    
    # Timeout erreicht?
    if (((Get-Date) - $waitStartTime).TotalSeconds -ge $AppReadyTimeout) {
        $finalReadiness = Test-WindowReadiness -WindowConfig $entries -ProcessMapping $processMap
        Write-Host "`n  [!]  Timeout erreicht nach $AppReadyTimeout Sekunden." -ForegroundColor Yellow
        $percentReady = [math]::Round($finalReadiness.Percent * 100, 1)
        Write-Host "  Finale Bereitschaft: $($finalReadiness.Ready)/$($finalReadiness.Total) ($percentReady%)" -ForegroundColor Yellow
        Write-Host ""
    }
}


$retryQueue = @()
$missingWindows = @()

# === FANCYZONES TEMPORÄR DEAKTIVIEREN ===
# PowerToys FancyZones kann während des Startvorgangs mit unserer Positionierung kollidieren.
# Wir deaktivieren es temporär, positionieren alle Fenster, und aktivieren es dann wieder.
$fancyZonesBackup = $null
if (Get-Command 'Disable-FancyZones' -ErrorAction SilentlyContinue) {
    if (Test-FancyZonesEnabled) {
        Write-Host "`n[FancyZones] PowerToys FancyZones erkannt - Deaktiviere temporär für saubere Positionierung..." -ForegroundColor Yellow
        $fancyZonesBackup = Disable-FancyZones
    }
    else {
        Write-Verbose "FancyZones ist nicht aktiv. Keine Deaktivierung nötig."
    }
}

# === PHASE 1: Sofortige Positionierung ===
# Apps hatten Zeit zu laden (Smart Wait). Die meisten sollten jetzt bereit sein.
Write-Host "`n--- Phase 1: Fenster-Positionierung ---" -ForegroundColor Cyan

foreach ($key in ($entries.Keys | Where-Object { $_ -ne 'Apps' })) {
    $win = $entries[$key]
    $x = [int]$win.X; $y = [int]$win.Y
    $w = [int]$win.Width; $h = [int]$win.Height

    $procName = if ($processMap.ContainsKey($key)) { $processMap[$key] } else { $key }
    $titleMatch = if ($win.ContainsKey('TitleMatch')) { $win.TitleMatch } else { "*" }
    
    # Tracking: Start-Zeit für dieses Fenster
    $windowStartTime = Get-Date
    
    
    # Check mit konfigurierten Attempts (Standard: 3)
    $hWnd = Get-WindowHandle -Name $procName -TitlePattern $titleMatch -MaxAttempts $FindWindowMaxAttempts -DelayMs $FindWindowDelayMs

    if ($hWnd -ne [IntPtr]::Zero) {
        try {
            Set-WindowPosition -Handle $hWnd -X $x -Y $y -Width $w -Height $h
            Write-Host ("  [OK] {0} -> X={1} Y={2} W={3} H={4}" -f $key, $x, $y, $w, $h) -ForegroundColor Green
            
            # Tracking: Erfolg
            $loadTime = (Get-Date) - $windowStartTime
            $windowResults += @{ Name = $key; Success = $true; LoadTime = $loadTime.TotalSeconds }
        }
        catch {
            Write-Warning "  [X] Verschieben fehlgeschlagen für '$key': $($_.Exception.Message)"
            $windowResults += @{ Name = $key; Success = $false; LoadTime = 0 }
        }
    }
    else {
        Write-Host "  [Wait] '$key' noch nicht bereit -> Warteschlange." -ForegroundColor DarkGray
        $retryQueue += $key
        # Tracking: Initial als Fehler markieren (wird in Phase 2 überschrieben falls erfolgreich)
        $windowResults += @{ Name = $key; Success = $false; LoadTime = 0 }
    }
}

# === PHASE 2: Retry für verzögerte Fenster ===
# Wenn trotz Smart Wait noch Fenster fehlen, warten wir noch etwas länger.
if ($retryQueue.Count -gt 0) {
    $retryWaitSec = 30  # Kürzer als vorher, da Apps schon Initial-Wait hatten
    Write-Host "`n--- Phase 2: Retry für verzögerte Fenster ($($retryQueue.Count)) ---" -ForegroundColor Yellow
    Write-Host "  Warte weitere $retryWaitSec Sekunden...`n" -ForegroundColor Gray
    Start-Sleep -Seconds $retryWaitSec
    
    foreach ($key in $retryQueue) {
        $win = $entries[$key]
        $x = [int]$win.X; $y = [int]$win.Y
        $w = [int]$win.Width; $h = [int]$win.Height

        $procName = if ($processMap.ContainsKey($key)) { $processMap[$key] } else { $key }
        $titleMatch = if ($win.ContainsKey('TitleMatch')) { $win.TitleMatch } else { "*" }
        
        # Tracking: Start-Zeit
        $windowStartTime = Get-Date
        
        # Geduldigerer Versuch (5 Versuche)
        $hWnd = Get-WindowHandle -Name $procName -TitlePattern $titleMatch -MaxAttempts 5 -DelayMs 500

        if ($hWnd -ne [IntPtr]::Zero) {
            try {
                Set-WindowPosition -Handle $hWnd -X $x -Y $y -Width $w -Height $h
                Write-Host ("  [OK] {0} -> X={1} Y={2} W={3} H={4}" -f $key, $x, $y, $w, $h) -ForegroundColor Green
                
                # Tracking: Erfolg (nur tatsächliche Ladezeit)
                $loadTime = (Get-Date) - $windowStartTime
                
                # Update bestehenden Entry aus Phase 1
                $existingEntry = $windowResults | Where-Object { $_.Name -eq $key } | Select-Object -First 1
                if ($existingEntry) {
                    $existingEntry.Success = $true
                    $existingEntry.LoadTime = $loadTime.TotalSeconds + $retryWaitSec  # +Retry-Wartezeit
                }
                else {
                    # Fallback: Neuer Entry (sollte nicht vorkommen)
                    $windowResults += @{ Name = $key; Success = $true; LoadTime = $loadTime.TotalSeconds + $retryWaitSec }
                }
            }
            catch {
                Write-Warning "  [X] Verschieben fehlgeschlagen für '$key': $($_.Exception.Message)"
                $missingWindows += [PSCustomObject]@{ Name = $key; Reason = "MoveFailed" }
                # Entry bleibt Success=$false aus Phase 1
            }
        }
        else {
            # Fallback: Fenster immer noch nicht gefunden
            # Optional: Zentrieren auf dem konfigurierten Monitor, falls gewünscht (nur Info, da kein Handle)
            if ($CenterOnConfiguredMonitorIfMissing -and $win.ContainsKey('MonitorIndex')) {
                $mb = Get-MonitorBoundsByIndex -Index ([int]$win.MonitorIndex)
                if ($mb) {
                    $centered = CenterRectOnBounds -W $w -H $h -Bounds $mb
                    Write-Host ("Hinweis: Kein Fenster für '{0}' gefunden. Zentriere Position auf Monitor {1} -> X={2} Y={3} W={4} H={5}" `
                            -f $key, $win.MonitorIndex, $centered.X, $centered.Y, $centered.Width, $centered.Height)
                }
            }
            
            if ($win.ContainsKey('Optional') -and $win.Optional) {
                Write-Host "  [Info] Optionales Fenster '$key' nicht gefunden. Ignoriere." -ForegroundColor DarkGray
            }
            else {
                $missingWindows += [PSCustomObject]@{ Name = $key; Reason = "NotFound" }
            }
            # Entry bleibt Success=$false aus Phase 1
        }
    }
}

# === FANCYZONES WIEDER AKTIVIEREN ===
# Alle Fenster sind nun positioniert. FancyZones kann wieder aktiviert werden.
if ($null -ne $fancyZonesBackup -and (Get-Command 'Enable-FancyZones' -ErrorAction SilentlyContinue)) {
    Enable-FancyZones -BackupState $fancyZonesBackup
    Write-Verbose "FancyZones wurde wieder aktiviert."
}

# --- Zusammenfassung / Log ---
Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "             ZUSAMMENFASSUNG" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

if ($missingWindows.Count -eq 0) {
    Write-Host "Alle Fenster wurden erfolgreich gefunden und positioniert. [OK]" -ForegroundColor Green
}
else {
    Write-Host "Folgende Fenster konnten auch nach Wartezeit NICHT positioniert werden:" -ForegroundColor Red
    foreach ($item in $missingWindows) {
        Write-Host "  - $($item.Name) ($($item.Reason))" -ForegroundColor Red
    }
    
    # Log-Datei schreiben für spätere Analyse
    $logContent = $missingWindows | Format-Table -AutoSize | Out-String
    $logFile = Join-Path $PSScriptRoot "Logs\StartMyDay_ErrorLog.txt"
    "[$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))] Fehlende Fenster:`n$logContent" | Out-File -FilePath $logFile -Append -Encoding utf8
    Write-Host "`nDetails wurden in '$logFile' gespeichert." -ForegroundColor Gray
}
Write-Host "============================================" -ForegroundColor Cyan

# === PHASE 3: VALIDIERUNG und FINALE KONTROLLE ===
# Wiederholt die Prüfung bis JEDES Fenster korrekt positioniert ist (Strict Mode).
Write-Host "`n--- Phase 3: Validierung und Finale Kontrolle ---" -ForegroundColor Cyan

$exportScript = Join-Path $PSScriptRoot 'Tools\Export-WindowInventory-Simple.ps1'
$validateScript = Join-Path $PSScriptRoot 'Tools\Validate-WindowPositions.ps1'

if ((Test-Path $exportScript) -and (Test-Path $validateScript)) {
    $validationAttempt = 0
    $allCorrect = $false
    
    # Timeout-Konfiguration (5 Minuten = 300 Sekunden)
    $validationStartTime = Get-Date
    $maxValidationSeconds = 300

    while (-not $allCorrect) {
        # Timeout prüfen
        $elapsedValidation = ((Get-Date) - $validationStartTime).TotalSeconds
        if ($elapsedValidation -ge $maxValidationSeconds) {
            Write-Host "`n[!] Timeout für Validierung erreicht ($maxValidationSeconds Sekunden)." -ForegroundColor Red
            Write-Host "    Das Programm wird beendet, obwohl nicht alle Fenster korrekt sind." -ForegroundColor Red
            
            # Loggen des Timeouts
            $logFile = Join-Path $PSScriptRoot "Logs\StartMyDay_ErrorLog.txt"
            $logMsg = "[$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))] TIMEOUT: Validierung nach $([math]::Round($elapsedValidation)) Sekunden abgebrochen. Fenster-Layout nicht vollständig korrekt."
            $logMsg | Out-File -FilePath $logFile -Append -Encoding utf8
            Write-Host "    Timeout wurde protokolliert in: $logFile" -ForegroundColor Gray
            break
        }

        $validationAttempt++
        Write-Host "`n[Prüfung #$validationAttempt] Kontrolliere Fensterpositionen... (Zeit: $([math]::Round($elapsedValidation))s / ${maxValidationSeconds}s)" -ForegroundColor Cyan
        
        # 1. IST-Zustand erfassen (jedes Mal neu, da sich Fenster bewegt haben könnten)
        try {
            & $exportScript -ErrorAction Stop | Out-Null
        }
        catch {
            Write-Warning "  Export-WindowInventory fehlgeschlagen: $($_.Exception.Message)"
        }
        
        # 2. Validieren und Korrigieren
        # Der Exit-Code ist 0 wenn alles korrekt ist, 1 wenn Fehler/Abweichungen gefunden wurden
        try {
            & $validateScript -EnvType $EnvType -Tolerance 10 -AutoCorrect -ErrorAction Continue
            
            if ($LASTEXITCODE -eq 0) {
                Write-Host "`n[OK] ALLE FENSTER KORREKT POSITIONIERT! (Erfolgreich nach $validationAttempt Prüfungen)" -ForegroundColor Green
                $allCorrect = $true
            }
            else {
                Write-Host "`n[!] Noch nicht alle Fenster korrekt. Warte und prüfe erneut..." -ForegroundColor Yellow
                
                # Kurze Pause, damit Fenster-Movements abgeschlossen werden können
                Start-Sleep -Seconds 3
            }
        }
        catch {
            Write-Warning "  Validierung fehlgeschlagen: $($_.Exception.Message)"
            Start-Sleep -Seconds 3
        }
    }
}
else {
    Write-Warning "Validierungstools fehlen (Export-WindowInventory-Simple.ps1 oder Validate-WindowPositions.ps1). Überspringe Phase 3."
}

# === PHASE 4: METRIKEN SPEICHERN und SELBSTOPTIMIERUNG ===
Write-Host "`n--- Phase 4: Maschinelles Lernen und Optimierung ---" -ForegroundColor Cyan

# Berechne Gesamtzeit
$totalRunTime = ((Get-Date) - $scriptStartTime).TotalSeconds

# Speichere Metriken
$trackScript = Join-Path $PSScriptRoot 'Tools\Track-StartMetrics.ps1'
if (Test-Path $trackScript) {
    Write-Host "  Speichere Erfolgsmetriken..." -ForegroundColor Gray
    try {
        $trackResult = & $trackScript -WindowResults $windowResults -EnvType $EnvType -TotalStartTime $totalRunTime -ErrorAction Continue
        
        # Prüfe ob Optimierung empfohlen wird
        if ($trackResult.ShouldOptimize) {
            Write-Host "`n  [AUTO] Automatische Optimierung wird empfohlen..." -ForegroundColor Yellow
            
            $optimizeScript = Join-Path $PSScriptRoot 'Tools\Optimize-StartConfig.ps1'
            if (Test-Path $optimizeScript) {
                Write-Host "  [ML] Führe Selbstoptimierung durch..." -ForegroundColor Yellow
                & $optimizeScript -ErrorAction Continue
            }
        }
        elseif ($trackResult.SuccessRate -eq 1.0) {
            Write-Host "`n  [TOP] Perfekte Erfolgsrate! System läuft optimal." -ForegroundColor Green
        }
    }
    catch {
        Write-Warning "  Metriken-Tracking fehlgeschlagen: $($_.Exception.Message)"
    }
}
else {
    Write-Host "  Track-StartMetrics.ps1 nicht gefunden. Überspringe Tracking..." -ForegroundColor DarkGray
}

Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "  FENSTERSORTER ABGESCHLOSSEN" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
$runtimeSeconds = [math]::Round($totalRunTime, 1)
Write-Host "Gesamtlaufzeit: ${runtimeSeconds}s" -ForegroundColor Gray
Show-Notification -Title "Fenstersorter fertig" -Message "Laufzeit: ${runtimeSeconds}s | Fenster sortiert."
Write-Host ""
