<# 
.SYNOPSIS
  Offline-Hilfsscript: Fragt alle wesentlichen Angaben ab, validiert sie
  und erzeugt eine individuelle, fallbezogene GUI-Anleitung (Markdown)
  sowie einen XML-Schnipsel für die geplante Hardware-Anpassung.

.REFERENCE
  Das Script orientiert sich an der offiziellen Anleitung:
  https://slynet.atlassian.net/wiki/x/dIDTGQ

.NOTES
  - Keine Systemzugriffe erforderlich; reine Dateierzeugung (offline).
  - Ausgabe: .\out\Anleitung_<VM>.md
  - Schweizer Schreibweise; Inhalte laut interner Vorgabe.
#>

[CmdletBinding()]
param(
    # Optional: Link zur Anleitung überschreiben (z. B. Stage/Prod)
    [string]$GuideUrl = "https://slynet.atlassian.net/wiki/x/dIDTGQ",

    # Optional: Nachtfenster (Default 00:00–05:00)
    [string]$NightWindowStart = "00:00",
    [string]$NightWindowEnd = "05:00"
)

# ---- Startausgabe / Bezug zur Original-Anleitung ----
Write-Host "====================================================================" -ForegroundColor DarkCyan
Write-Host " !!! WICHTIG: Anpassung erfolgt auf HV (PROD-HV0301), NICHT auf VM !!!" -ForegroundColor Red
Write-Host "====================================================================" -ForegroundColor DarkCyan
Write-Host " Dieses Hilfsscript orientiert sich an der offiziellen Anleitung:"    -ForegroundColor Cyan
Write-Host (" {0}" -f $GuideUrl)                                               -ForegroundColor Yellow
Write-Host " Bitte ziehe die Anleitung bei Unklarheiten hinzu und halte dich"    -ForegroundColor Cyan
Write-Host " an die dort beschriebenen Schritte und Vorgaben."                   -ForegroundColor Cyan
Write-Host "====================================================================" -ForegroundColor DarkCyan

function Ask([string]$prompt, [string]$default = "", [switch]$mandatory = $false, [switch]$numeric = $false) {
    do {
        $displayPrompt = if ($default) { "$prompt [$default]" } else { $prompt }
        $v = Read-Host $displayPrompt
        if ([string]::IsNullOrWhiteSpace($v) -and $default) { $v = $default }
        
        $isValid = $true
        if ($mandatory -and [string]::IsNullOrWhiteSpace($v)) {
            Write-Host "  [X] Bitte ausfüllen." -ForegroundColor Yellow
            $isValid = $false
        }
        elseif ($numeric -and -not [string]::IsNullOrWhiteSpace($v)) {
            if ($v -match '^\d+$') {
                if ([int]$v -lt 0) {
                    Write-Host "  [X] Nur positive Zahlen erlaubt." -ForegroundColor Yellow
                    $isValid = $false
                }
            }
            else {
                Write-Host "  [X] Ungültige Eingabe. Bitte nur ganze Zahlen eingeben." -ForegroundColor Yellow
                $isValid = $false
            }
        }
    } while (-not $isValid)
    return $v
}

# --- Eingaben ---
$ticket = Ask "Ticket-Nummer (z.B. SH-123456 oder PG-1234)" -mandatory
$isSHCorrect = $ticket -match '^SH-\d{6}$'
$isPGCorrect = $ticket -match '^PG-\d{4}$'

if (-not $isSHCorrect -and -not $isPGCorrect) {
    Write-Warning "Ticket-Format entspricht nicht dem aktuellen Standard (SH = 6 Ziffern, PG = 4 Ziffern)."
}

$customer = Ask "Kundenname (für Mailvorlage)" -mandatory
$vm = Ask "VM-Name (Clustername)" -mandatory

# --- VM-Namenskonvention Prüfung ---
$isOldConcept = $vm -match '^[a-zA-Z0-9]+(\d0)$'
$isNewConcept = $vm -match '^[A-Z0-9]+-[A-Z0-9]+\d{4}(_.*)?$'

if (-not $isOldConcept -and -not $isNewConcept) {
    Write-Host "`n⚠️  HINWEIS: Der VM-Name '$vm' entspricht keiner Standard-Konvention:" -ForegroundColor Yellow
    Write-Host "  - Alt: Bezeichnung + Zahl in 10er Schritten (z.B. geodatbau20)" -ForegroundColor Gray
    Write-Host "  - Neu: Kürzel-TypStandortNummer (z.B. GEO-DB0301)" -ForegroundColor Gray
    $confirmVm = Ask "`nIst der Name '$vm' trotzdem korrekt? (j/n)"
    if ($confirmVm -ne "j") {
        Write-Host "Vorgang abgebrochen." -ForegroundColor Red
        exit 1
    }
}

$calcMode = (Ask "Möchtest du die Werte manuell eingeben (m) oder berechnen lassen (b)? [m/b]" -default "m") -eq "b"

if ($calcMode) {
    $uInput = Ask "Anzahl User" -mandatory -numeric
    $userCount = [int]$uInput
    if ($userCount -lt 1) { 
        Write-Host "  -> Hinweis: Es gibt immer mindestens 1 User. Setze auf 1." -ForegroundColor Gray
        $userCount = 1 
    }
    $wvRam = [int](Ask "Zusatz RAM bezahlt (WV) [GB]" -default "0" -numeric)
    $wvCpu = [int](Ask "Zusatz CPU bezahlt (WV) [Cores]" -default "0" -numeric)
    
    # RAM Berechnung: Base 2GB + 1GB/User + WV
    $ramOldStr = Ask "RAM aktuell [GB]" -mandatory -numeric
    $ramOld = [int]$ramOldStr
    $ramNew = 2 + (1 * $userCount) + $wvRam
    $ramNewStr = [string]$ramNew
    Write-Host "  -> Berechneter RAM: $ramNew GB (Basis 2 + User $userCount + WV $wvRam)" -ForegroundColor Cyan
    
    # CPU Berechnung: Base 2 Cores + Ceil(0.5/User) + WV
    $cpuOldStr = Ask "CPU aktuell [Anzahl]" -mandatory -numeric
    $cpuOld = [int]$cpuOldStr
    $userCpu = [math]::Ceiling(0.5 * $userCount)
    $cpuNew = 2 + $userCpu + $wvCpu
    $cpuNewStr = [string]$cpuNew
    Write-Host "  -> Berechnete CPU: $cpuNew Cores (Basis 2 + User $userCpu + WV $wvCpu)" -ForegroundColor Cyan
}
else {
    $ramOldStr = Ask "RAM aktuell [GB] (leer lassen, wenn keine RAM-Anpassung)" -numeric
    $ramNewStr = if ($ramOldStr) { Ask "RAM neu [GB]" -mandatory -numeric } else { "" }
    $cpuOldStr = Ask "CPU aktuell [Anzahl] (leer lassen, wenn keine CPU-Anpassung)" -numeric
    $cpuNewStr = if ($cpuOldStr) { Ask "CPU neu [Anzahl]" -mandatory -numeric } else { "" }
}

$defaultDate = (Get-Date).AddDays(1).ToString("yyyy-MM-dd")
$startDate = Ask "Startdatum (yyyy-MM-dd)" -default $defaultDate -mandatory
$startTime = Ask "Startzeit (HH:mm)" -default "02:02" -mandatory

$account = Ask "Ausführungskonto (Default: SLYPROD1\sha_adm)"; if ([string]::IsNullOrWhiteSpace($account)) { $account = "SLYPROD1\sha_adm" }
$repeatHStr = Ask "Wiederholung alle X Stunden (leer = keine Wiederholung)"
$repeatCnt = Ask "Anzahl Wiederholungen (leer = offen)"
$author = Ask "Autor (für Selectline, z. B. Stephan Huber)"
$titleShort = Ask "Kurztitel (2–3 Wörter, z. B. Hardware-Anpassung)"

# --- Validierung ---
[int]$ramOld = 0; [int]$ramNew = 0; [int]$cpuOld = 0; [int]$cpuNew = 0; [int]$repeatH = 0

if ($ramOldStr) {
    if (-not [int]::TryParse($ramOldStr, [ref]$ramOld) -or -not [int]::TryParse($ramNewStr, [ref]$ramNew) -or $ramNew -le 0) {
        Write-Error "RAM-Werte müssen positive Zahlen sein."
        exit 1
    }
}
if ($cpuOldStr) {
    if (-not [int]::TryParse($cpuOldStr, [ref]$cpuOld) -or -not [int]::TryParse($cpuNewStr, [ref]$cpuNew) -or $cpuNew -le 0) {
        Write-Error "CPU-Werte müssen positive Zahlen sein."
        exit 1
    }
}

if (-not $ramNew -and -not $cpuNew) {
    Write-Error "Mindestens RAM oder CPU muss angegeben werden."
    exit 1
}

# --- Plausibilitäts-Checks (Fehler-Prävention) ---
$warnings = @()
if ($ramNew -gt 0) {
    if ($ramNew -ge 1024) { $warnings += "RAM ist >= 1024 GB (Eventuell MB statt GB eingegeben?)" }
    if ($ramNew -lt 1) { $warnings += "RAM ist unter 1 GB (Eventuell zu niedrig?)" }
    if ($ramOld -gt 0 -and $ramNew -lt $ramOld) { $warnings += "RAM wird REDUZIERT ($ramOld -> $ramNew GB)" }
    if ($ramOld -gt 0 -and $ramNew -gt ($ramOld * 5)) { $warnings += "RAM-Sprung ist extrem (mehr als 5-fache Erhöhung)" }
}
if ($cpuNew -gt 0) {
    if ($cpuNew -gt 20) { $warnings += "CPU-Anzahl ist > 20 (Sehr ungewöhnlich für eine Standard-VM)" }
    if ($cpuOld -gt 0 -and $cpuNew -lt $cpuOld) { $warnings += "CPU-Anzahl wird REDUZIERT ($cpuOld -> $cpuNew)" }
    if ($cpuOld -gt 0 -and $cpuNew -gt ($cpuOld * 4)) { $warnings += "CPU-Sprung ist extrem (mehr als 4-fache Erhöhung)" }
}

if ($warnings.Count -gt 0) {
    Write-Host "`n⚠️  PLAUSIBILITÄTS-PRÜFUNG FEHLGESCHLAGEN:" -ForegroundColor Yellow
    foreach ($w in $warnings) { Write-Host "  - $w" -ForegroundColor Yellow }
    $confirm = Ask "`nSind diese Werte wirklich korrekt? (j/n)"
    if ($confirm -ne "j") {
        Write-Host "Vorgang abgebrochen. Bitte Werte korrigieren." -ForegroundColor Red
        exit 1
    }
    Write-Host "Werte bestätigt. Fahre fort...`n" -ForegroundColor Gray
}

if ($repeatHStr) {
    if (-not [int]::TryParse($repeatHStr, [ref]$repeatH) -or $repeatH -le 0) {
        Write-Error "Wiederholungsintervall muss eine positive Zahl sein."
        exit 1
    }
}

try {
    $start = [datetime]::ParseExact("$startDate $startTime", "yyyy-MM-dd HH:mm", $null)
}
catch {
    Write-Error "Datum/Zeit ungültig (erwartet yyyy-MM-dd HH:mm)."
    exit 1
}
if ($start -le (Get-Date)) {
    Write-Error "Startzeit liegt nicht in der Zukunft."
    exit 1
}

# Warnungen für ungewöhnliches Datum
if ($start -gt (Get-Date).AddDays(31)) {
    Write-Host "⚠️  HINWEIS: Termin liegt mehr als 31 Tage in der Zukunft." -ForegroundColor Yellow
}
if ($start.DayOfWeek -eq "Saturday" -or $start.DayOfWeek -eq "Sunday") {
    Write-Host "⚠️  HINWEIS: Termin liegt an einem Wochenende ($($start.DayOfWeek))." -ForegroundColor Yellow
}

# Nachtfenster prüfen
try {
    $nwStart = [TimeSpan]::Parse($NightWindowStart)
    $nwEnd = [TimeSpan]::Parse($NightWindowEnd)
}
catch {
    Write-Warning "Nachtfenster konnte nicht geparst werden. Verwende Default 00:00–05:00."
    $nwStart = [TimeSpan]::FromHours(0)
    $nwEnd = [TimeSpan]::FromHours(5)
}
if ($start.TimeOfDay -lt $nwStart -or $start.TimeOfDay -gt $nwEnd) {
    Write-Warning ("Startzeit liegt ausserhalb des Nachtfensters ({0}–{1})." -f $NightWindowStart, $NightWindowEnd)
}

# --- Ausgabe vorbereiten ---
$OutDir = Join-Path $PSScriptRoot "out"
if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir | Out-Null
}
$mdPath = Join-Path $OutDir ("Anleitung_{0}.md" -f $vm)

# Argumentzeile gemäss Vorgabe (Actions → Add Arguments)
$argLine = "-File C:\_Root\_Scripts\server_hardware_anpassen.ps1 -vmname $vm"
if ($ramNew -gt 0) { $argLine += " -RAM $ramNew" }
if ($cpuNew -gt 0) { $argLine += " -CPU $cpuNew" }

# Zusammenfassung der Änderungen für die Doku
$hwSummary = @()
if ($ramNew -gt 0) { $hwSummary += "RAM: $ramOld GB -> $ramNew GB" }
if ($cpuNew -gt 0) { $hwSummary += "CPU: $cpuOld -> $cpuNew Cores" }
$hwText = $hwSummary -join " | "

# Wiederholungstext
$repeatText = if ($repeatH -gt 0) { "Wiederholung: alle $repeatH Stunden (Anzahl: $repeatCnt)" } else { "Keine Wiederholung (einmaliger Termin)" }

# Selectline-Zeile (eine Zeile, keine Umbrüche; Schätzung 0.5h als Default)
$selectline = "{0}: {1}; {2}; Korrespondenz, Planung, Einpflege Scheduled Task, Funktionskontrolle [0.50h]" -f $ticket, $author, $titleShort

# --- Planning History Log ---
$LogFile = Join-Path $PSScriptRoot "Logs\Planning_History.csv"
$logEntry = [PSCustomObject]@{
    Timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    Author    = $author
    Ticket    = $ticket
    VM        = $vm
    Hardware  = $hwText
    Termin    = $start.ToString("yyyy-MM-dd HH:mm")
}
$logEntry | Export-Csv -Path $LogFile -Append -NoTypeInformation -Delimiter ";" -Encoding UTF8


# --- XML Export Snippet ---
$xmlSnippet = @"
    <Exec>
      <Command>powershell.exe</Command>
      <Arguments>$argLine</Arguments>
    </Exec>
"@

# --- Markdown-Inhalt erzeugen ---
$md = @"
# GUI-Anleitung: Geplante Hardware-Anpassung (per Scheduled Task) – $vm

> [!CAUTION]
> **Ziel-System:** Diese Anpassung muss zwingend auf dem Hypervisor **PROD-HV0301** durchgeführt werden!
> **Führe diese Schritte NIEMALS auf der VM ($vm) selbst aus**, da die Hardware-Zuweisung nur über den Host gesteuert werden kann.

**Hinweis:** Diese Anleitung basiert auf der offiziellen Dokumentation: $GuideUrl

**Ticket:** $ticket  
**Kunde:** $customer  
**VM:** $vm  
**Anpassung:** $hwText  
**Zeitfenster:** $($start.ToString("yyyy-MM-dd HH:mm")) (Nacht) – $repeatText  
**Ausführungskonto:** $account

---

## Voraussetzungen
- Login auf **PROD-HV0301**.
- Kunde ist über Unterbruch/Neustart informiert.
- **Host-Ressourcen:** Prüfe vorab den freien Arbeitsspeicher auf dem HV:
  `Get-VMHost | select Name, @{N='FreeRAM_GB';E={[math]::Round($_.MemoryFree/1GB,2)}}`
- **Checkpoints:** Prüfen, ob die VM **$vm** Checkpoints besitzt. Falls ja, diese wenn möglich vorher löschen/mergen.
- Hardwarewerte gemäss Berechnungsliste:  
  `X:\SLYOFFICE\Intern\03_Operation\05_Tools\Berechnungstool Cloud-Service.xlsx`

## Schritt 1: Trigger prüfen
1. Auf **PROD-HV0301** verbinden, **Task Scheduler** öffnen.
2. Paket **Update VM Hardware …** öffnen, Register **Triggers** prüfen:
   - Ist bereits ein Termin in der Zukunft geplant? **Jeder Task nur 1×** schedulen.
   - Falls bereits in Gebrauch: **Task exportieren**, neu **importieren**, **neuen Namen** vergeben und mit Schritt 2 fortfahren.

## Schritt 2: Action (PowerShell) konfigurieren
1. Register **Actions** → **Start a Program: powershell.exe**.
2. **Add Arguments** setzen:
   `$argLine`

**XML-Export Hinweis:**  
Falls du den Task per XML bearbeitest, hier ist der passende Block für die `<Actions>` Sektion:
```xml
$xmlSnippet
```

## Schritt 3: Neuen Zeitplan erstellen
1. Register **Triggers** → **New…** → gewünschtes Datum/Uhrzeit: $($start.ToString("yyyy-MM-dd HH:mm")).
   - *Tipp: Falls mehrere VMs angepasst werden, die Zeiten um jeweils 10-15 Min. versetzen.*
2. Einstellungen gemäss interner Screenshots/Vorgaben anpassen.
3. Optional **Wiederholung** konfigurieren: $repeatText.

## Schritt 4: Aktivierung / Kennwort
- Das Kennwort zur Aktivierung kann unter **SLYPROD1** im Benutzer **sa_automation** ausgelesen und kopiert werden.
- Task unter **$account** ausführen (LeastPrivilege empfohlen).

## Kontrolle
- Nach Ausführung am Morgen: Funktionsprüfung der VM **$vm** (Dienststatus, Performance, Logs).
- Bei Abweichungen: Task/Logs prüfen und Argumente verifizieren.

## Kundeninformation (Vorlage)
Guten Tag Herr/Frau $customer

Wir führen in der Nacht vom $($start.ToString("dd.MM.yyyy")) geplante Hardware-Anpassungen (RAM/CPU) Ihres Cloudservers **$vm** durch. Damit die Änderungen wirksam werden, wird der Server einmalig neu gestartet. Es kommt daher im Zeitfenster von $NightWindowStart–$NightWindowEnd zu einem kurzen Unterbruch von ca. 10–15 Minuten.

Freundliche Grüsse
$author

## Selectline – Zeiterfassung (Vorschlag)
`$selectline`

---
**Anmerkungen**
- VMName ist der im **Failovercluster-Manager** festgelegte Name.
- Mehrere VMs? Du kannst im Scheduled Task einfach mehrere **Actions** (pro VM eine) anlegen.
"@

# --- Datei schreiben ---
$md | Set-Content -Path $mdPath -Encoding UTF8

Write-Host ("Anleitung erstellt: {0}" -f $mdPath) -ForegroundColor Green
Write-Host "Fertig." -ForegroundColor Green
