<#
.SYNOPSIS
    Überprüft das Datum des letzten HPIA-Reports und triggert bei Bedarf eine neue Analyse.

.DESCRIPTION
    Dieses Script prüft im lokalen Verzeichnis 'C:\_root\SLYNET\HPIA\Reports' nach dem aktuellsten Report.
    Ist dieser älter als 28 Tage oder existiert kein Report, wird der HP Image Assistant (HPIA)
    ausgeführt. Zudem wird das Datum mit einem benutzerdefinierten Feld in NinjaOne synchronisiert.

.NOTES
    Datei-Name  : HPIAReportDate.ps1
    Autor       : SLYNET AG
    Datum       : 2025-12-23
    Version     : 1.0.0

.LINK
    https://slynet.atlassian.net/wiki/spaces/SLY/pages/HPIA+Automatisierung
#>

# --- Konfiguration ---
$ReportPath = "C:\_root\SLYNET\HPIA\Reports"
$HPIAPath = "C:\_root\SLYNET\HPIA\HPImageAssistant.exe"
$SoftpaqDir = "C:\_root\SLYNET\HPIA\Softpaqs"
$MaxAgeDays = 28
$NinjaFieldName = "lastHpiaUpdate"

# --- Globale Helper ---
function Set-NinjaField {
    param([string]$Name, [string]$Value)
    try {
        if (Get-Command "Ninja-Property-Set" -ErrorAction SilentlyContinue) {
            Ninja-Property-Set $Name $Value -ErrorAction SilentlyContinue
            Write-Host "NinjaOne Feld '$Name' auf '$Value' gesetzt." -ForegroundColor Cyan
        }
        else {
            Write-Host "[MOCK] NinjaOne Feld '$Name' würde auf '$Value' gesetzt." -ForegroundColor Gray
        }
    }
    catch {
        Write-Host "NinjaOne CLI nicht verfügbar." -ForegroundColor Gray
    }
}

function Get-NinjaField {
    param([string]$Name)
    $val = $null
    try {
        if (Get-Command "Ninja-Property-Get" -ErrorAction SilentlyContinue) {
            $val = Ninja-Property-Get $Name -ErrorAction SilentlyContinue
        }
        elseif (Test-Path "Env:Ninja_Property_$Name") {
            $val = (Get-Item "Env:Ninja_Property_$Name").Value
        }
    }
    catch { }
    return $val
}

# --- 1. Lokales Report-Datum ermitteln ---
Write-Host "Prüfe lokale Reports in $ReportPath..." -ForegroundColor White
if (Test-Path $ReportPath) {
    # Wir suchen nach HTML oder JSON (HPIA erstellt oft beides)
    $latestReport = Get-ChildItem $ReportPath -Include *.html, *.json -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $localLastUpdate = if ($latestReport) { $latestReport.LastWriteTime } else { [datetime]0 }
}
else {
    Write-Host "Pfad $ReportPath existiert nicht. Erstelle Verzeichnis..." -ForegroundColor Gray
    New-Item -Path $ReportPath -ItemType Directory -Force | Out-Null
    $localLastUpdate = [datetime]0
}

# --- 2. NinjaOne Feld abrufen ---
$ninjaLastUpdateRaw = Get-NinjaField -Name $NinjaFieldName
$ninjaLastUpdate = if ($ninjaLastUpdateRaw -as [datetime]) { [datetime]$ninjaLastUpdateRaw } else { [datetime]0 }

Write-Host "Lokales Update: $($localLastUpdate.ToString('yyyy-MM-dd HH:mm:ss'))"
Write-Host "Ninja Update:   $($ninjaLastUpdate.ToString('yyyy-MM-dd HH:mm:ss'))"

# --- 3. Vergleich & Entscheidung ---
$needsUpdate = $false
$updateReason = ""

if ($localLastUpdate -gt $ninjaLastUpdate) {
    Write-Host "Lokaler Report ist neuer als Ninja-Feld. Synchronisiere..." -ForegroundColor Green
    Set-NinjaField -Name $NinjaFieldName -Value ($localLastUpdate.ToString("yyyy-MM-dd HH:mm:ss"))
    # Wir prüfen trotzdem, ob der lokale Report zu alt ist
}

$age = (Get-Date) - $localLastUpdate
if ($localLastUpdate -eq [datetime]0) {
    $needsUpdate = $true
    $updateReason = "Kein lokaler Report gefunden."
}
elseif ($age.Days -ge $MaxAgeDays) {
    $needsUpdate = $true
    $updateReason = "Letzter Report ist $($age.Days) Tage alt (Limit: $MaxAgeDays)."
}

# --- 4. Ausführung HPIA ---
if ($needsUpdate) {
    Write-Host "Update/Analyse fällig: $updateReason" -ForegroundColor Yellow
    
    if (Test-Path $HPIAPath) {
        if (-not (Test-Path $SoftpaqDir)) { New-Item -Path $SoftpaqDir -ItemType Directory -Force | Out-Null }
        
        # In Version 5.x ist /Action:List die korrekte Methode für einen Report
        $params = @(
            "/Operation:Analyze",
            "/Action:List", 
            "/SoftpaqDownloadFolder:$SoftpaqDir",
            "/ReportFolder:$ReportPath",
            "/NonInteractive"
        )
        
        Write-Host "Starte HPIA: $HPIAPath $( $params -join ' ' )" -ForegroundColor Gray
        $process = Start-Process -FilePath $HPIAPath -ArgumentList $params -Wait -PassThru -NoNewWindow
        
        if ($process.ExitCode -eq 0) {
            Write-Host "HPIA erfolgreich beendet." -ForegroundColor Green
            # Datum im NinjaOne aktualisieren
            Set-NinjaField -Name $NinjaFieldName -Value (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        }
        else {
            Write-Error "HPIA fehlgeschlagen mit ExitCode: $($process.ExitCode)"
        }
    }
    else {
        Write-Error "HPIA nicht gefunden unter: $HPIAPath"
    }
}
else {
    Write-Host "Kein Update nötig. Letztes Update war vor $($age.Days) Tagen." -ForegroundColor Green
}

Write-Host "Script beendet." -ForegroundColor White