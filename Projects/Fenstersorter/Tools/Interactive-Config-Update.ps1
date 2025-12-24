<# ============================================
 Interactive-Config-Update.ps1
 Beschreibung:
   Interaktives Skript zum Aktualisieren der windowconfig.json.
   Vergleicht laufende Fenster (Live) mit der gespeicherten Konfiguration (Config).
   Fragt den Benutzer bei Abweichungen (Neu, Fehlend, Geändert), was zu tun ist.

 Autor: SHU/Copilot
 Datum: 2025-12-16
============================================ #>

param(
    [ValidateSet('auto', 'home', 'office', 'mobile')]
    [string]$EnvType = 'office', # Standard auf 'office' wenn nicht anders angegeben
    [int]$Tolerance = 10         # Pixel-Toleranz
)

$ErrorActionPreference = 'Stop'
$script:inventoryScript = Join-Path $PSScriptRoot 'Export-WindowInventory-Simple.ps1'
$script:configFile = Join-Path $PSScriptRoot 'windowconfig.json'
$script:inventoryFile = Join-Path $PSScriptRoot 'windowinventory.json'

# --- 1. Aktuellen Status erfassen ---
Write-Host "Erfasse aktuelle Fenster..." -ForegroundColor Cyan
& $script:inventoryScript -EnvType $EnvType -OutputPath $script:inventoryFile
if ($LASTEXITCODE -ne 0) { throw "Fehler beim Erfassen der Fenster." }

# --- 2. Dateien laden ---
if (-not (Test-Path $script:configFile)) {
    $config = @{ Apps = @(); $EnvType = @{} }
}
else {
    $json = Get-Content $script:configFile -Raw
    $config = $json | ConvertFrom-Json -AsHashtable
}

# Sicherstellen, dass die Umgebung existiert
if (-not $config.ContainsKey($EnvType)) { $config[$EnvType] = @{} }
if (-not $config.ContainsKey("Apps")) { $config["Apps"] = @() }

$jsonInv = Get-Content $script:inventoryFile -Raw
$inventory = $jsonInv | ConvertFrom-Json
# Behandle den Fall, dass Inventory ein Array oder anderes Format hat
if ($inventory -is [psobject] -and $inventory.PSObject.Properties.Match('WindowsFlat').Count) {
    # expected format
}
else {
    # fallback: versuchen wir es als Hashtable zu behandeln
    $inventory = $jsonInv | ConvertFrom-Json -AsHashtable
}

if (-not $inventory.$EnvType) { throw "Keine Inventar-Daten für $EnvType gefunden." }
$liveWindows = $inventory.$EnvType.WindowsFlat

# --- 3. Matching Live vs Config ---
$configEntries = $config[$EnvType] # Hashtable: Name -> { X, Y, W, H ... }
$mappedLiveIndices = [System.Collections.Generic.HashSet[int]]::new()
$actionsLog = @()

# Helper für Benutzer-Prompt
function Invoke-UserChoice {
    param($Title, $Message, $Choices, $DefaultIndex)
    $host.UI.PromptForChoice($Title, $Message, $Choices, $DefaultIndex)
}

# A. Bestehende Config-Einträge prüfen (Matching Check)
$configKeys = $configEntries.Keys | Sort-Object

foreach ($key in $configKeys) {
    $cfgWin = $configEntries[$key]
    
    # Suche passendes Fenster in Live-Daten
    # Strategie: Gleicher FriendlyName. Wenn mehrere, nimm das, das am nächsten liegt oder noch nicht gemappt ist.
    
    # Filtere Kandidaten: Gleicher Name UND noch nicht gemappt
    $candidates = @()
    for ($i = 0; $i -lt $liveWindows.Count; $i++) {
        if (-not $mappedLiveIndices.Contains($i)) {
            $w = $liveWindows[$i]
            # Friendly Name match?
            # Achtung: Config Key kann "Outlook 2" sein, während Live Friendly "Outlook" ist.
            # Wir nehmen an, dass der Basis-Name im Config-Key enthalten ist.
            
            # Simple Heuristik: Check ob Config-Key mit Live-Friendly beginnt
            if ($key -eq $w.Friendly -or $key -like "$($w.Friendly) *") {
                $candidates += @{ Index = $i; Win = $w }
            }
        }
    }
    
    if ($candidates.Count -eq 0) {
        # --> FEHLENDES FENSTER (in Config, aber nicht Live)
        $msg = "Fenster '$key' ist in der Konfiguration, aber NICHT aktiv."
        $choices = @(
            [System.Management.Automation.Host.ChoiceDescription]::new("&Behalten", "Eintrag in der Config lassen (Ignorieren)"),
            [System.Management.Automation.Host.ChoiceDescription]::new("&Löschen", "Aus der Config entfernen")
        )
        $result = Invoke-UserChoice -Title "Fehlendes Fenster" -Message $msg -Choices $choices -DefaultIndex 0
        
        if ($result -eq 1) {
            $configEntries.Remove($key)
            $actionsLog += "Gelöscht: $key"
        }
    }
    else {
        # Finde besten Kandidaten (nächste Position)
        $bestCand = $null
        $bestDist = [double]::MaxValue
        
        foreach ($c in $candidates) {
            $w = $c.Win
            $dx = $w.X - $cfgWin.X
            $dy = $w.Y - $cfgWin.Y
            $dist = [Math]::Sqrt($dx * $dx + $dy * $dy)
            if ($dist -lt $bestDist) {
                $bestDist = $dist
                $bestCand = $c
            }
        }
        
        $match = $bestCand.Win
        $mappedLiveIndices.Add($bestCand.Index) | Out-Null
        
        # Check auf Änderungen
        $diffX = [Math]::Abs($match.X - $cfgWin.X)
        $diffY = [Math]::Abs($match.Y - $cfgWin.Y)
        $diffW = [Math]::Abs($match.Width - $cfgWin.Width)
        $diffH = [Math]::Abs($match.Height - $cfgWin.Height)
        
        if ($diffX -gt $Tolerance -or $diffY -gt $Tolerance -or $diffW -gt $Tolerance -or $diffH -gt $Tolerance) {
            # --> GEÄNDERT
            $msg = "Fenster '$key' hat sich geändert.`nConfig: X=$($cfgWin.X), Y=$($cfgWin.Y), W=$($cfgWin.Width), H=$($cfgWin.Height)`nLive:   X=$($match.X), Y=$($match.Y), W=$($match.Width), H=$($match.Height)"
            $choices = @(
                [System.Management.Automation.Host.ChoiceDescription]::new("&Aktualisieren", "Neue Position/Größe übernehmen"),
                [System.Management.Automation.Host.ChoiceDescription]::new("&Ignorieren", "Alte Config behalten")
            )
            $result = Invoke-UserChoice -Title "Fenster geändert: $key" -Message $msg -Choices $choices -DefaultIndex 0
            
            if ($result -eq 0) {
                $cfgWin.X = $match.X
                $cfgWin.Y = $match.Y
                $cfgWin.Width = $match.Width
                $cfgWin.Height = $match.Height
                $cfgWin.MonitorIndex = $match.MonitorIndex # Monitor Update nicht vergessen
                $actionsLog += "Aktualisiert: $key"
            }
        }
    }
}

# B. Neue Fenster prüfen (Live, aber nicht gemappt)
for ($i = 0; $i -lt $liveWindows.Count; $i++) {
    if (-not $mappedLiveIndices.Contains($i)) {
        $w = $liveWindows[$i]
        $name = $w.Friendly
        
        # System-Prozesse filtern (optional, analog zu Update-StartupConfig)
        if ($w.Process -in 'Antigravity', 'SystemSettings', 'ApplicationFrameHost') { continue }
        
        # --> NEUES FENSTER
        $msg = "Neues Fenster gefunden: '$name' (Process: $($w.Process))`nPosition: X=$($w.X) Y=$($w.Y)"
        $choices = @(
            [System.Management.Automation.Host.ChoiceDescription]::new("&Hinzufügen", "Zur Config hinzufügen"),
            [System.Management.Automation.Host.ChoiceDescription]::new("&Ignorieren", "Nicht aufnehmen")
        )
        $result = Invoke-UserChoice -Title "Neues Fenster: $name" -Message $msg -Choices $choices -DefaultIndex 0
        
        if ($result -eq 0) {
            # Key generieren (Unique)
            $newKey = $name
            $c = 2
            while ($configEntries.ContainsKey($newKey)) {
                $newKey = "$name $c"
                $c++
            }
            
            $configEntries[$newKey] = @{
                X            = $w.X
                Y            = $w.Y
                Width        = $w.Width
                Height       = $w.Height
                MonitorIndex = $w.MonitorIndex
            }
            $actionsLog += "Hinzugefügt: $newKey"
            
            # App Command hinzufügen (Basic logic)
            # Prüfen ob App schon in App-Liste
            # Hier vereinfacht: Wir fügen den Prozessnamen hinzu, wenn nicht existiert
            # Ideal wäre das Mapping aus Update-StartupConfig zu nutzen, aber das ist dort hardcoded.
            # Wir nehmen den Prozessnamen als Best Effort.
            
            $appCmd = $w.Process
            # Versuch Mapping nachzubilden (Quick & Dirty)
            switch ($w.Process) {
                'ms-teams' { $appCmd = 'msteams:' }
                'OUTLOOK' { $appCmd = 'outlook' }
                'msedge' { $appCmd = 'msedge' }
                'Code' { $appCmd = 'code' }
            }
            
            if (-not ($config.Apps -contains $appCmd)) {
                $addApp = Invoke-UserChoice -Title "App Start" -Message "Soll '$appCmd' auch zur Autostart-Liste 'Apps' hinzugefügt werden?" -Choices @(
                    [System.Management.Automation.Host.ChoiceDescription]::new("&Ja", "Hinzufügen"),
                    [System.Management.Automation.Host.ChoiceDescription]::new("&Nein", "Nur Fensterposition speichern")
                ) -DefaultIndex 0
                
                if ($addApp -eq 0) {
                    $config.Apps += $appCmd
                    $actionsLog += "App Start hinzugefügt: $appCmd"
                }
            }
        }
    }
}

# --- 4. Speichern ---
if ($actionsLog.Count -gt 0) {
    Write-Host "`nGeplante Änderungen:" -ForegroundColor Yellow
    $actionsLog | ForEach-Object { Write-Host " - $_" }
    
    $save = Invoke-UserChoice -Title "Speichern" -Message "Änderungen in windowconfig.json speichern?" -Choices @(
        [System.Management.Automation.Host.ChoiceDescription]::new("&Ja", "Speichern"),
        [System.Management.Automation.Host.ChoiceDescription]::new("&Nein", "Verwerfen")
    ) -DefaultIndex 0
    
    if ($save -eq 0) {
        $config | ConvertTo-Json -Depth 10 | Set-Content -Path $script:configFile -Encoding UTF8
        Write-Host "Gespeichert!" -ForegroundColor Green
    }
    else {
        Write-Host "Abgebrochen." -ForegroundColor Red
    }
}
else {
    Write-Host "`nKeine Änderungen vorgenommen." -ForegroundColor Green
}
