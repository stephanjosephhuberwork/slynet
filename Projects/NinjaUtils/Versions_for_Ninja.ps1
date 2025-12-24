<#
.SYNOPSIS
    Checks installed software versions using Winget for NinjaRMM monitoring.

.DESCRIPTION
    This script queries a predefined list of software packages using the Winget package manager
    and displays their currently installed versions in a table format. It's designed to be used
    with NinjaRMM for software inventory and compliance monitoring.
    
    The script includes a progress bar and handles cases where software is not found.

.NOTES
    File Name      : Versions_for_Ninja.ps1
    Author         : SLYNET AG
    Prerequisite   : Windows Package Manager (winget) must be installed
    Version        : 1.0
    
.EXAMPLE
    .\Versions_for_Ninja.ps1
    
    Checks all predefined software packages and displays their versions in a table.

.LINK
    https://docs.microsoft.com/en-us/windows/package-manager/winget/
#>

# Liste der Programme mit ihren eindeutigen IDs
$programme = @(
    "Adobe.Acrobat.Reader.64-bit",
    "DeepL.DeepL",
    "Doist.Todoist",
    "Notepad++.Notepad++",
    "Garmin.Express",
    "Google.EarthPro",
    "JGraph.Draw",
    "Logitech.Options",
    "Logitech.UnifyingSoftware",
    "Microsoft.DotNet.Framework.DeveloperPack_4",
    "Microsoft.Office",
    "Microsoft.VCRedist.2015+.x64",
    "Microsoft.DotNet.DesktopRuntime.6",
    "Microsoft.VisualStudioCode",
    "Greenshot.Greenshot",
    "TuneIn.TuneIn",
    "Devolutions.RemoteDesktopManager",
    "7zip.7zip",
    "Microsoft.ODBCDriver.17.SQL",
    "Microsoft.Teams",
    "Paessler.PRTGDesktop",
    "PuTTY.PuTTY",
    "Tracker-Software.PDF-XChangeEditor"
)

# Tabelle initialisieren
$tabelle = @()

# Fortschritt initialisieren
$fortschritt = 0
$gesamtAnzahl = $programme.Count

foreach ($programm in $programme) {
    # Fortschrittsbalken aktualisieren
    $fortschritt++
    $prozent = [math]::Round(($fortschritt / $gesamtAnzahl) * 100)
    Write-Progress -Activity "Überprüfe Programme" -Status "$prozent% abgeschlossen" -PercentComplete $prozent

    $result = try {
        $output = & winget show $programm -s winget --accept-source-agreements | Out-String
        if ($output -match "Version:\s+(\S+)") {
            $matches[1]
        } else {
            "Nicht gefunden"
        }
    } catch {
        "Fehler aufgetreten"
    }
    
    $tabelle += [PSCustomObject]@{
        Programm = $programm
        Version  = $result
    }
}

# Fortschrittsbalken abschließen
Write-Progress -Activity "Überprüfe Programme" -Completed

# Tabelle anzeigen
$tabelle | Format-Table -AutoSize