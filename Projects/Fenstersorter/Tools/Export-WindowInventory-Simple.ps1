<# ============================================
 Export-WindowInventory-Simple.ps1
 Beschreibung:
   Vereinfachte Version: Inventarisiert alle sichtbaren Fenster via Get-Process
 Autor: SHU/Copilot
 Datum: 2025-12-19
============================================ #>

[CmdletBinding()]
param(
    [ValidateSet('auto', 'home', 'office', 'mobile', 'unknown')]
    [string]$EnvType = 'auto',
    [string]$OutputPath = $(Join-Path $PSScriptRoot '..\Logs\windowinventory.json'),
    [switch]$IncludeUntitled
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

# --- Modul laden ---
$modulePath = Join-Path $PSScriptRoot '..\Modules\EnvDetection\EnvDetection.psm1'
if (-not (Test-Path $modulePath)) { throw "Modul nicht gefunden: $modulePath" }
Import-Module $modulePath -Force

# --- Umgebung & Monitore ---
if ($EnvType -eq 'auto') { $EnvType = Get-EnvironmentType }

Add-Type -AssemblyName System.Windows.Forms
$screens = [System.Windows.Forms.Screen]::AllScreens
$monitorCount = $screens.Count
Write-Host "Erkannte Umgebung: $EnvType ($monitorCount Monitore)" -ForegroundColor Cyan

$monitorInfos = @()
for ($i = 0; $i -lt $monitorCount; $i++) {
    $s = $screens[$i]
    $monitorInfos += [pscustomobject]@{
        Index       = $i
        DeviceName  = $s.DeviceName
        Bounds      = @{ X = $s.Bounds.X; Y = $s.Bounds.Y; Width = $s.Bounds.Width; Height = $s.Bounds.Height }
        WorkingArea = @{ X = $s.WorkingArea.X; Y = $s.WorkingArea.Y; Width = $s.WorkingArea.Width; Height = $s.WorkingArea.Height }
    }
}

# --- Win32-Interop ---
if (-not ([System.Management.Automation.PSTypeName]'Win32Simple').Type) {
    Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    using System.Collections.Generic;

    public struct Win32Rect { public int Left; public int Top; public int Right; public int Bottom; }
    
    public class Win32Simple {
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out Win32Rect lpRect);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder strText, int maxCount);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc enumProc, IntPtr lParam);

        // Sammelt alle sichtbaren Fenster-Handles
        public static List<IntPtr> GetTopLevelWindows() {
            var windows = new List<IntPtr>();
            EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
                if (IsWindowVisible(hWnd)) {
                    windows.Add(hWnd);
                }
                return true;
            }, IntPtr.Zero);
            return windows;
        }
    }
"@
}

$friendlyByProcess = @{
    'msedge'               = 'Edge'
    'OUTLOOK'              = 'Outlook'
    'ms-teams'             = 'Microsoft Teams'
    'Code'                 = 'Visual Studio Code'
    'notepad++'            = 'Notepad++'
    'explorer'             = 'Explorer'
    'WinMergeU'            = 'WinMerge'
    'WinSCP'               = 'WinSCP'
    'AgentRansack'         = 'Agent Ransack'
    'Everything'           = 'Everything'
    'Microsoft.Todos'      = 'Microsoft To Do'
    'ONENOTE'              = 'OneNote'
    'PRTGDesktop'          = 'PRTG Desktop'
    'RemoteDesktopManager' = 'Remote Desktop Manager'
    'SelectLine'           = 'SelectLine'
    'MightyText'           = 'MightyText'
    'ksnip'                = 'ksnip'
}

function Get-MonitorAssignment {
    param([int]$X, [int]$Y, [int]$W, [int]$H)
    $bestIndex = 0
    $bestArea = -1
    $Ax2 = $X + $W; $Ay2 = $Y + $H
    
    foreach ($mi in $monitorInfos) {
        $b = $mi.Bounds
        $Bx2 = $b.X + $b.Width; $By2 = $b.Y + $b.Height
        $overlapW = [Math]::Max(0, [Math]::Min($Ax2, $Bx2) - [Math]::Max($X, $b.X))
        $overlapH = [Math]::Max(0, [Math]::Min($Ay2, $By2) - [Math]::Max($Y, $b.Y))
        $area = $overlapW * $overlapH
        if ($area -gt $bestArea) { $bestArea = $area; $bestIndex = $mi.Index }
    }
    return $bestIndex
}

# --- Fenster sammeln (Robust via EnumWindows) ---
$windowsFlat = New-Object System.Collections.Generic.List[object]

Write-Host "Sammle alle sichtbaren Fenster..." -ForegroundColor Cyan

# Wir nutzen EnumWindows statt Get-Process, um auch Popups (z.B. Outlook Reminder) zu finden
$allHandles = [Win32Simple]::GetTopLevelWindows()

foreach ($h in $allHandles) {
    # Hole Prozess-ID zum Fenster
    $procID = 0
    [void][Win32Simple]::GetWindowThreadProcessId($h, [ref]$procID)
    if ($procID -eq 0) { continue }
    
    $p = Get-Process -Id $procID -ErrorAction SilentlyContinue
    if (-not $p) { continue }

    # Hole Fenster-Titel
    $sb = New-Object System.Text.StringBuilder(1024)
    [void][Win32Simple]::GetWindowText($h, $sb, 1024)
    $title = $sb.ToString()

    # Filter: Nur Fenster mit Titel (außer explizit gewünscht)
    if ($IncludeUntitled -or -not [string]::IsNullOrWhiteSpace($title)) {
        
        $rect = New-Object Win32Rect
        if ([Win32Simple]::GetWindowRect($h, [ref]$rect)) {
            $x = $rect.Left
            $y = $rect.Top
            $w = $rect.Right - $rect.Left
            $hgt = $rect.Bottom - $rect.Top
            
            # Mindestgröße filtern (ignoriere 0x0 oder Mini-Fenster)
            if ($w -lt 10 -or $hgt -lt 10) { continue }

            $monIdx = Get-MonitorAssignment -X $x -Y $y -W $w -H $hgt

            # Friendly Name bestimmen
            $procName = $p.ProcessName
            $friendly = $procName
            if ($friendlyByProcess.ContainsKey($procName)) { 
                $friendly = $friendlyByProcess[$procName] 
            }
            
            # Spezialfall Outlook: Wenn Titel "Erinnerung" enthält, nenne es OutlookReminder
            if ($procName -eq "OUTLOOK" -and $title -like "*Erinnerung*") {
                $friendly = "OutlookReminder"
            }
            elseif ($title -and -not $friendlyByProcess.ContainsKey($procName)) { 
                $friendly = $title 
            }

            $windowsFlat.Add([pscustomobject]@{
                    Friendly     = $friendly
                    Title        = $title
                    Process      = $procName
                    PID          = $procID
                    Hwnd         = "0x{0:x}" -f $h.ToInt64()
                    X            = $x
                    Y            = $y
                    Width        = $w
                    Height       = $hgt
                    MonitorIndex = $monIdx
                })
            Write-Host "  [OK] $friendly (PID: $procID)" -ForegroundColor Green
        }
    }
}

# --- Konfiguration laden und aktualisieren ---
$invPath = $OutputPath
if (Test-Path $invPath) {
    try {
        $invRaw = Get-Content $invPath -Raw | ConvertFrom-Json
        $inventory = ConvertTo-Hashtable -InputObject $invRaw
    }
    catch { $inventory = @{} }
}
else { $inventory = @{} }

if ($null -eq $inventory) { $inventory = @{} }

$inventory[$EnvType] = [ordered]@{
    Captured    = (Get-Date).ToString('s')
    WindowsFlat = @($windowsFlat)
}

$inventory | ConvertTo-Json -Depth 10 | Set-Content -Path $invPath -Encoding UTF8
Write-Host "[OK] Gespeichert nach $invPath" -ForegroundColor Green
