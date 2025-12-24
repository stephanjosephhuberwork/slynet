<#
.SYNOPSIS
    Dieses Skript extrahiert Teams-Einstellungen aus einem Microsoft 365 Tenant.

.DESCRIPTION
    Version: 2.0.0
    Autor: [Ihr Name]
    Erstellungsdatum: [Aktuelles Datum]
    Letzte Änderung: [Aktuelles Datum]

    Dieses PowerShell-Skript verbindet sich mit einem Microsoft 365 Tenant und extrahiert
    detaillierte Informationen über Teams-Einstellungen. Es generiert mehrere CSV-Dateien
    mit Daten zu verschiedenen Aspekten von Microsoft Teams.

    Funktionen:
    - Automatische Verbindung mit Microsoft Teams
    - Extraktion von Informationen zu Teams, Telefonie, Geräten, und mehr
    - Export der Daten in CSV-Dateien

    Voraussetzungen:
    - PowerShell 5.1 oder höher
    - Microsoft Teams PowerShell-Modul
    - Entsprechende Administratorrechte im Microsoft 365 Tenant

.NOTES
    Änderungsprotokoll:
    - 2.0.0 (2024-10-12): Erweiterung um zusätzliche Teams-Funktionen
      * Hinzufügung von Funktionen für Teams, Telefone, SIP-Geräte, etc.
    - 1.0.0 (2024-10-12): Initiale Version

    Geplante Erweiterungen:
    - Unterstützung für detailliertere Richtlinieninformationen
    - Verbesserung der Fehlerbehandlung und Protokollierung
    - Implementierung von Fortschrittsanzeigen für lange Prozesse

.EXAMPLE
    .\Teams_Einstellungen_Auslesen.ps1

    Führt das Skript aus und exportiert die Daten in das konfigurierte Ausgabeverzeichnis.
#>

# Block für Eingabe von Tenant- und Anmeldeinformationen
$environmentSettings = @{
    TenantDomain = 'internationalhrs.com'  # Bitte hier die tatsächliche Tenant-Domain eingeben
    Username = 'admin@internationalhrs.onmicrosoft.com'  # Bitte hier den tatsächlichen Benutzernamen eingeben
    OutputPath = 'C:\TeamsReports'  # Bitte hier den gewünschten Ausgabepfad eingeben
}

# Funktion zum Anzeigen der aktuellen Einstellungen
function Show-EnvironmentSettings {
    Write-Host "Aktuelle Einstellungen:"
    Write-Host "Tenant-Domain: $($environmentSettings.TenantDomain)"
    Write-Host "Benutzername: $($environmentSettings.Username)"
    Write-Host "Ausgabepfad: $($environmentSettings.OutputPath)"
}

# Funktion zur Verbindungshandhabung
function Check-Connection {
    if (-not (Get-Module -Name MicrosoftTeams)) {
        Import-Module MicrosoftTeams
        Write-Host "MicrosoftTeams-Modul wurde importiert."
    } else {
        Write-Host "MicrosoftTeams-Modul bereits geladen."
    }

    try {
        $null = Get-CsOnlineUser -ResultSize 1 -ErrorAction Stop
        Write-Host "Bereits verbunden mit Microsoft Teams."
    } catch {
        Write-Host "Keine Verbindung zu Microsoft Teams. Stelle Verbindung her..."
        Connect-MicrosoftTeams -AccountId $environmentSettings.Username
    }
}

# Funktion zum Abrufen der Teams-Daten
function Get-TeamsData {
    $teams = Get-Team
    $teamsTable = @()

    foreach ($team in $teams) {
        $channels = Get-TeamChannel -GroupId $team.GroupId
        $standardChannels = ($channels | Where-Object {$_.MembershipType -eq "Standard"}).Count
        $privateChannels = ($channels | Where-Object {$_.MembershipType -eq "Private"}).Count
        $sharedChannels = ($channels | Where-Object {$_.MembershipType -eq "Shared"}).Count

        $teamsTable += [PSCustomObject]@{
            Name = $team.DisplayName
            Standardkanäle = $standardChannels
            PrivateKanäle = $privateChannels
            FreigegebeneKanäle = $sharedChannels
            Datenschutz = $team.Visibility
            Status = if ($team.Archived) { "Archiviert" } else { "Aktiv" }
            Beschreibung = $team.Description
            Klassifizierung = $team.Classification
            GruppenID = $team.GroupId
            GültigBis = $team.ExpirationTime
        }
    }
    return $teamsTable
}

# Funktion zum Abrufen der Benutzer-Daten
function Get-TeamsUserData {
    $users = Get-CsOnlineUser | Where-Object { $_.InterpretedUserType -ne "Guest" -and $_.UserType -ne "Resource" }
    $userTable = @()

    foreach ($user in $users) {
        try {
            $policies = Get-CsUserPolicyAssignment -Identity $user.UserPrincipalName -ErrorAction Stop
            $abweichendeRichtlinien = ($policies | Where-Object {$_.PolicySource.AssignmentType -ne "Global"} | ForEach-Object {"$($_.PolicyType): $($_.PolicyName)"}) -join "; "
        } catch {
            Write-Host "Warnung: Konnte Richtlinien für Benutzer $($user.UserPrincipalName) nicht abrufen. Möglicherweise ein Ressourcenkonto."
            $abweichendeRichtlinien = "Nicht verfügbar"
        }

        $userTable += [PSCustomObject]@{
            Anzeigename = $user.DisplayName
            Benutzername = $user.UserPrincipalName
            Telefonnummer = $user.LineUri
            Nutzungsstandort = $user.UsageLocation
            Ort = $user.City
            Kanton = $user.StateOrProvince
            AbweichendeRichtlinien = $abweichendeRichtlinien
            Verzeichnisstatus = $user.HideFromAddressLists
            Audiokonferenz = $user.AudioConferencingProvider
            Telefonsystem = $user.EnterpriseVoiceEnabled
            Anrufplan = $user.DialPlan
        }
    }
    return $userTable
}

# Funktion zum Abrufen der Telefon-Daten
function Get-PhonesData {
    $phones = Get-CsPhoneNumberAssignment
    $phonesTable = @()

    foreach ($phone in $phones) {
        $phonesTable += [PSCustomObject]@{
            Telefonnummer = $phone.TelephoneNumber
            Typ = $phone.NumberType
            Zugewiesen = $phone.AssignedPstnTargetId
            Aktivierungsstatus = $phone.ActivationState
            Stadt = $phone.City
            Bundesland = $phone.StateOrProvince
        }
    }
    return $phonesTable
}

# Funktion zum Abrufen der SIP-Geräte-Daten
function Get-SIPDevicesData {
    try {
        $sipDevices = Get-CsIPPhone -ErrorAction Stop
        $sipDevicesTable = @()

        foreach ($device in $sipDevices) {
            $sipDevicesTable += [PSCustomObject]@{
                MACAdresse = $device.MacAddress
                Hersteller = $device.Manufacturer
                Modell = $device.Model
                Firmware = $device.FirmwareVersion
                BenutzerAgent = $device.UserAgent
                IPAdresse = $device.IpAddress
            }
        }
        return $sipDevicesTable
    }
    catch {
        Write-Host "Warnung: Get-CsIPPhone-Cmdlet nicht verfügbar oder Fehler beim Abrufen der SIP-Geräte-Daten."
        return $null
    }
}

# Funktion zum Abrufen der Direct Routing-Daten
function Get-DirectRoutingData {
    $voiceRoutes = Get-CsOnlineVoiceRoute
    $directRoutingTable = @()

    foreach ($route in $voiceRoutes) {
        $directRoutingTable += [PSCustomObject]@{
            Name = $route.Identity
            Beschreibung = $route.Description
            Nummernmuster = $route.NumberPattern
            OnlinePstnGateways = $route.OnlinePstnGateways -join ", "
            Priorität = $route.Priority
        }
    }
    return $directRoutingTable
}

# Funktion zum Abrufen der Auto Attendant-Daten
function Get-AutoAttendantData {
    $autoAttendants = Get-CsAutoAttendant
    $autoAttendantTable = @()

    foreach ($aa in $autoAttendants) {
        $autoAttendantTable += [PSCustomObject]@{
            Name = $aa.Name
            Sprache = $aa.LanguageId
            Zeitzone = $aa.TimeZoneId
            RessourceKonten = $aa.ApplicationInstances -join ", "
            Begrüßungstext = $aa.DefaultCallFlow.Greetings.TextToSpeechPrompt
        }
    }
    return $autoAttendantTable
}

# Funktion zum Abrufen der Anrufwarteschleifen-Daten
function Get-CallQueueData {
    $callQueues = Get-CsCallQueue
    $callQueueTable = @()

    foreach ($queue in $callQueues) {
        $callQueueTable += [PSCustomObject]@{
            Name = $queue.Name
            BegrüßungAktiv = $queue.WelcomeMusicEnabled
            Warteschleifenmusik = $queue.MusicOnHoldEnabled
            MaxWartezeit = $queue.TimeoutThreshold
            ÜberlaufAktion = $queue.TimeoutAction
            MaxAnrufe = $queue.RoutingMethod
            AgentsVorhanden = if ($queue.Agents) { "Ja" } else { "Nein" }
        }
    }
    return $callQueueTable
}

# Funktion zum Abrufen der Urlaubs-Daten
function Get-HolidayData {
    $schedules = Get-CsOnlineSchedule | Where-Object {$_.Type -eq "Fixed"}
    $holidayTable = @()

    foreach ($schedule in $schedules) {
        $holidayTable += [PSCustomObject]@{
            Name = $schedule.Name
            Typ = $schedule.Type
            FixedSchedule = $schedule.FixedSchedule.DateTimeRanges -join ", "
        }
    }
    return $holidayTable
}

# Funktion zum Abrufen der Ressourcenkonten-Daten
function Get-ResourceAccountData {
    $resourceAccounts = Get-CsOnlineApplicationInstance
    $resourceAccountTable = @()

    foreach ($account in $resourceAccounts) {
        $resourceAccountTable += [PSCustomObject]@{
            Anzeigename = $account.DisplayName
            UserPrincipalName = $account.UserPrincipalName
            Anwendungstyp = $account.ApplicationId
            TelefonnummerZugewiesen = $account.PhoneNumber
        }
    }
    return $resourceAccountTable
}

# Funktion zum Abrufen der Notfalladressen-Daten
function Get-EmergencyAddressData {
    $emergencyAddresses = Get-CsOnlineLisLocation
    $emergencyAddressTable = @()

    foreach ($address in $emergencyAddresses) {
        $emergencyAddressTable += [PSCustomObject]@{
            Bezeichnung = $address.Description
            Straße = $address.CivicAddressId
            Stadt = $address.City
            Bundesland = $address.StateOrProvince
            Postleitzahl = $address.PostalCode
            Land = $address.CountryOrRegion
        }
    }
    return $emergencyAddressTable
}

# Funktion zum Abrufen der Telefonnummern-Daten
function Get-TeamsPhoneNumberData {
    $phoneNumbers = Get-CsPhoneNumberAssignment
    $phoneNumberTable = @()

    foreach ($number in $phoneNumbers) {
        $phoneNumberTable += [PSCustomObject]@{
            Telefonnummer = $number.TelephoneNumber
            Nummernanbieter = $number.NumberType
            Ort = $number.City
            Notfalladresse = $number.ActivationState
            ZugewiesenAn = $number.AssignedPstnTargetId
            VerfügbareNutzungen = $number.CapabilitiesRaw
            LizenzierteNutzungen = $number.PstnAssignmentStatus
            Nummerntyp = $number.NumberType
            Nummernfeatures = $number.NumberFeatures -join ", "
            ZusätzlicheInformationen = $number.AdditionalInformation
            Zuweisungsstatus = $number.AssignmentCategory
        }
    }
    return $phoneNumberTable
}

function Check-ExcelInstalled {
    try {
        $excel = New-Object -ComObject Excel.Application -ErrorAction Stop
        $excel.Quit()
        [System.Runtime.Interopservices.Marshal]::ReleaseComObject($excel) | Out-Null
        return $true
    }
    catch {
        return $false
    }
    finally {
        [System.GC]::Collect()
        [System.GC]::WaitForPendingFinalizers()
    }
}

function Main {
    Show-EnvironmentSettings
    Check-Connection

    $outputPath = $environmentSettings.OutputPath
    $tenantName = $environmentSettings.TenantDomain.Split('.')[0]
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

    # Erstellen des Ausgabeverzeichnisses, falls es nicht existiert
    if (-not (Test-Path -Path $outputPath)) {
        New-Item -ItemType Directory -Path $outputPath | Out-Null
        Write-Host "Ausgabeverzeichnis wurde erstellt: $outputPath"
    }

    $functions = @(
        @{Name = "Teams-Daten"; Function = "Get-TeamsData"; FileName = "Teams"},
        @{Name = "Benutzer-Daten"; Function = "Get-TeamsUserData"; FileName = "Benutzer"},
        @{Name = "Telefon-Daten"; Function = "Get-PhonesData"; FileName = "Telefone"},
        @{Name = "Direct Routing-Daten"; Function = "Get-DirectRoutingData"; FileName = "Direct-Routing"},
        @{Name = "Auto Attendant-Daten"; Function = "Get-AutoAttendantData"; FileName = "Auto-Attendant"},
        @{Name = "Anrufwarteschleifen-Daten"; Function = "Get-CallQueueData"; FileName = "Anrufwarteschleifen"},
        @{Name = "Urlaubs-Daten"; Function = "Get-HolidayData"; FileName = "Urlaube"},
        @{Name = "Ressourcenkonten-Daten"; Function = "Get-ResourceAccountData"; FileName = "Ressourcenkonten"},
        @{Name = "Notfalladressen-Daten"; Function = "Get-EmergencyAddressData"; FileName = "Notfalladressen"},
        @{Name = "Telefonnummern-Daten"; Function = "Get-TeamsPhoneNumberData"; FileName = "Telefonnummern"}
    )

    $excelInstalled = Check-ExcelInstalled

    foreach ($func in $functions) {
        Write-Host "Verarbeite $($func.Name)..."
        $data = & $func.Function

        if ($data) {
            # CSV-Datei erstellen
            $csvPath = Join-Path $outputPath ("{0}_{1}_{2}.csv" -f $tenantName, $func.FileName, $timestamp)
            $data | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8
            Write-Host "$($func.Name) wurden in '$csvPath' gespeichert."

            # Daten für Excel-Erstellung speichern
            $func.Data = $data
        } else {
            Write-Host "Keine $($func.Name) gefunden oder ein Fehler ist aufgetreten."
        }
    }

    if ($excelInstalled) {
        try {
            $excel = New-Object -ComObject Excel.Application
            $excel.Visible = $false
            $workbook = $excel.Workbooks.Add()

            # Erstelle Inhaltsverzeichnis
            $tocWorksheet = $workbook.Worksheets.Item(1)
            $tocWorksheet.Name = "Inhaltsverzeichnis"
            $tocWorksheet.Cells.Item(1, 1) = "Inhaltsverzeichnis"
            $tocWorksheet.Cells.Item(1, 1).Font.Bold = $true
            $tocWorksheet.Cells.Item(1, 1).Font.Size = 14

            $tocWorksheet.Cells.Item(2, 1) = "Tab-Name"
            $tocWorksheet.Cells.Item(2, 2) = "Anzahl Einträge"
            $tocWorksheet.Cells.Item(2, 1).Font.Bold = $true
            $tocWorksheet.Cells.Item(2, 2).Font.Bold = $true

            $row = 3

            # Füge Arbeitsblätter in der korrekten Reihenfolge hinzu
            for ($i = $functions.Count - 1; $i -ge 0; $i--) {
                $func = $functions[$i]
                if ($func.Data) {
                    $worksheet = $workbook.Worksheets.Add([System.Reflection.Missing]::Value, $workbook.Worksheets($workbook.Worksheets.Count))
                    $worksheet.Name = $func.FileName

                    # Füge Überschriften hinzu
                    $headers = $func.Data[0].PSObject.Properties.Name
                    for ($col = 1; $col -le $headers.Count; $col++) {
                        $worksheet.Cells.Item(1, $col) = $headers[$col - 1]
                    }

                    # Füge Daten hinzu
                    for ($dataRow = 2; $dataRow -le $func.Data.Count + 1; $dataRow++) {
                        for ($col = 1; $col -le $headers.Count; $col++) {
                            $worksheet.Cells.Item($dataRow, $col) = $func.Data[$dataRow - 2].($headers[$col - 1])
                        }
                    }

                    # Formatiere als Tabelle
                    $range = $worksheet.Range($worksheet.Cells.Item(1, 1), $worksheet.Cells.Item($func.Data.Count + 1, $headers.Count))
                    $table = $worksheet.ListObjects.Add([Microsoft.Office.Interop.Excel.XlListObjectSourceType]::xlSrcRange, $range, $null, [Microsoft.Office.Interop.Excel.XlYesNoGuess]::xlYes)
                    $table.Name = "Tabelle_$($func.FileName)"

                    # Passe Spaltenbreite an
                    $worksheet.Columns.AutoFit() | Out-Null

                    # Füge Eintrag zum Inhaltsverzeichnis hinzu
                    $tocWorksheet.Hyperlinks.Add($tocWorksheet.Cells.Item($row, 1), "", "'$($func.FileName)'!A1", "", $func.FileName)
                    $tocWorksheet.Cells.Item($row, 2) = $func.Data.Count
                    $row++

                    Write-Host "$($func.Name) wurden in die Excel-Datei eingefügt."
                }
            }

            # Formatiere Inhaltsverzeichnis
            $tocRange = $tocWorksheet.Range($tocWorksheet.Cells.Item(2, 1), $tocWorksheet.Cells.Item($row - 1, 2))
            $tocTable = $tocWorksheet.ListObjects.Add([Microsoft.Office.Interop.Excel.XlListObjectSourceType]::xlSrcRange, $tocRange, $null, [Microsoft.Office.Interop.Excel.XlYesNoGuess]::xlYes)
            $tocTable.Name = "Inhaltsverzeichnis"
            $tocWorksheet.Columns.AutoFit() | Out-Null

            # Speichere und schließe Excel
            $excelFilePath = Join-Path $outputPath ("{0}_TeamsData_{1}.xlsx" -f $tenantName, $timestamp)
            $workbook.SaveAs($excelFilePath)
            $workbook.Close($true)
            $excel.Quit()
            [System.Runtime.Interopservices.Marshal]::ReleaseComObject($excel) | Out-Null

            Write-Host "Excel-Datei wurde erstellt: $excelFilePath"
        }
        catch {
            Write-Host "Fehler beim Erstellen der Excel-Datei: $_"
        }
        finally {
            # Stelle sicher, dass Excel-Prozesse beendet werden
            Get-Process excel -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -eq '' } | Stop-Process -Force
        }
    } else {
        Write-Host "Excel ist nicht auf dem System installiert. Es wurden nur CSV-Dateien erstellt."
    }

    Write-Host "Programm abgeschlossen."
}

Main