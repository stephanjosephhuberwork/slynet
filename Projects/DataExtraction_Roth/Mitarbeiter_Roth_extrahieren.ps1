<#
.SYNOPSIS
    Extracts employee data from the Roth Gerüste website.

.DESCRIPTION
    This script performs web scraping on the Roth Gerüste "Geschäftsleitung" page to extract
    employee contact information. It parses JavaScript data embedded in the page and exports
    the results to a CSV file.
    
    The script extracts:
    - Employee names
    - Positions
    - Phone numbers
    - Mobile numbers
    - Email availability status
    
.NOTES
    File Name      : Mitarbeiter_Roth_extrahieren.ps1
    Author         : SLYNET AG
    Prerequisite   : PowerShell 5.1+, Internet connection
    Version        : 1.0
    
    Output:
    - CSV File: C:\Temp\RothGerueste_Team.csv
    - Console: Table display of extracted data
    
.EXAMPLE
    .\Mitarbeiter_Roth_extrahieren.ps1
    
    Scrapes employee data from rothgerueste.ch and saves to C:\Temp\RothGerueste_Team.csv.

.LINK
    https://www.rothgerueste.ch/roth-gerueste/kontakte/geschaeftsleitung/
#>

# Target URL
$url = 'https://www.rothgerueste.ch/roth-gerueste/kontakte/geschaeftsleitung/'
$response = Invoke-WebRequest -Uri $url

# Extrahieren des JavaScript-Codes, der die Mitarbeiterdaten enthält
$jsData = $response.Content -match '(?s)var data = (\[.*?\]);'
if ($matches) {
    $jsonData = $matches[1]
    
    # Konvertieren des JSON-Strings in ein PowerShell-Objekt
    $employees = $jsonData | ConvertFrom-Json

    # Erstellen einer Liste von Mitarbeiterobjekten
    $employeeList = $employees | ForEach-Object {
        [PSCustomObject]@{
            Name     = $_.name
            Position = $_.position
            Telefon  = $_.phone
            Mobil    = $_.mobile
            Email    = if ($_.email) { "Verfügbar" } else { "Nicht verfügbar" }
        }
    }

    # Ausgabe der Anzahl der gefundenen Mitarbeiter
    Write-Host "Anzahl der gefundenen Mitarbeiter: $($employeeList.Count)"

    # Daten in CSV exportieren
    $csvPath = "C:\Temp\RothGerueste_Team.csv"
    $employeeList | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8

    Write-Host "Daten wurden in $csvPath exportiert."

    # Anzeigen der Daten in der Konsole
    $employeeList | Format-Table -AutoSize
}
else {
    Write-Host "Keine Mitarbeiterdaten im JavaScript-Code gefunden."
}