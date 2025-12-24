[CmdletBinding()]
param()

# Definiere Ausgabepfad
$ExportPath = "C:\SystemAnalysis"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$serverName = $env:COMPUTERNAME
$csvPath = "$ExportPath\SystemAnalysis_${serverName}.csv"

function Write-Log {
    param($Message)
    Write-Verbose "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'): $Message"
}

function Get-LargestFiles {
    param (
        [string]$Path,
        [int]$Count = 5
    )
    Write-Log "Suche größte Dateien in $Path"
    try {
        Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue |
            Sort-Object -Property Length -Descending |
            Select-Object -First $Count |
            ForEach-Object {
                [PSCustomObject]@{
                    Name = $_.Name
                    Path = $_.FullName
                    SizeGB = [math]::Round($_.Length / 1GB, 2)
                }
            }
    } catch {
        Write-Log "Fehler beim Suchen der größten Dateien: $_"
        return $null
    }
}

function Get-UserProfileSize {
    param([string]$ProfilePath = "$env:SystemDrive\Users")
    Write-Log "Berechne Profilgrößen in $ProfilePath"
    try {
        Get-ChildItem -Path $ProfilePath -Directory -ErrorAction Stop |
            ForEach-Object {
                $size = (Get-ChildItem -Path $_.FullName -Recurse -File -ErrorAction SilentlyContinue |
                    Measure-Object -Property Length -Sum).Sum
                [PSCustomObject]@{
                    Name = $_.Name
                    SizeGB = [math]::Round($size / 1GB, 2)
                }
            } |
            Sort-Object SizeGB -Descending |
            Select-Object -First 5
    } catch {
        Write-Log "Fehler beim Berechnen der Profilgrößen: $_"
        return $null
    }
}

try {
    Write-Log "Starte erweiterte Systemanalyse auf $serverName"
    
    # Erstelle Export-Verzeichnis wenn nicht vorhanden
    if (-not (Test-Path $ExportPath)) {
        New-Item -ItemType Directory -Path $ExportPath -Force | Out-Null
    }
    
    # RAM-Analyse
    Write-Log "Erfasse Speicherinformationen"
    $memory = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    $memoryTotal = [math]::Round($memory.TotalVisibleMemorySize / 1024 / 1024, 2)
    $memoryFree = [math]::Round($memory.FreePhysicalMemory / 1024 / 1024, 2)
    $memoryUsed = [math]::Round(($memory.TotalVisibleMemorySize - $memory.FreePhysicalMemory) / 1024 / 1024, 2)
    $memoryCommit = [math]::Round($memory.TotalVirtualMemorySize / 1024 / 1024, 2)

    # Prozesse
    Write-Log "Erfasse Prozessinformationen"
    $processes = Get-Process | 
        Where-Object {$_.WorkingSet64 -gt 104857600} | 
        ForEach-Object {
            # Basis-Prozessname ohne Zahlen oder Sonderzeichen am Ende
            $baseName = $_.ProcessName -replace '\d+$' -replace '\W+$'
            [PSCustomObject]@{
                Name = $baseName
                Memory = $_.WorkingSet64
            }
        } | 
        Group-Object Name | 
        ForEach-Object {
            [PSCustomObject]@{
                ProcessName = $_.Name
                TotalMemoryGB = [math]::Round(($_.Group | Measure-Object Memory -Sum).Sum / 1GB, 2)
                InstanceCount = $_.Count
            }
        } |
        Sort-Object TotalMemoryGB -Descending |
        Select-Object -First 5

    $processList = ($processes | 
        ForEach-Object { "$($_.ProcessName) ($($_.TotalMemoryGB) GB, $($_.InstanceCount) Instanzen)" }) -join ', '
    # Laufwerksanalyse
    Write-Log "Analysiere Laufwerke"
    $drives = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType = 3"

    # Erstelle eine formatierte Liste der Laufwerksinformationen
    $drivesList = foreach($drive in $drives) {
        [PSCustomObject]@{
            Laufwerk = $drive.DeviceID
            GesamtGB = [math]::Round($drive.Size / 1GB, 2)
            FreiGB = [math]::Round($drive.FreeSpace / 1GB, 2)
            BelegtGB = [math]::Round(($drive.Size - $drive.FreeSpace) / 1GB, 2)
            ProzentFrei = [math]::Round(($drive.FreeSpace / $drive.Size) * 100, 2)
        }
    }

    # Summiere die Gesamtwerte aller Laufwerke
    $totalDiskSize = [math]::Round(($drives | Measure-Object -Property Size -Sum).Sum / 1GB, 2)
    $freeDiskSize = [math]::Round(($drives | Measure-Object -Property FreeSpace -Sum).Sum / 1GB, 2)
    $usedDiskSize = [math]::Round($totalDiskSize - $freeDiskSize, 2)

    # Erstelle formatierte Ausgabe für die Laufwerke
    $drivesOutput = ($drivesList | ForEach-Object {
        "$($_.Laufwerk) (Gesamt: $($_.GesamtGB) GB, Frei: $($_.FreiGB) GB, $($_.ProzentFrei)% frei)"
    }) -join ', '

    # Größte Dateien
    Write-Log "Suche größte Dateien"
    $largestFiles = @()
    foreach($drive in $drives) {
        $largestFiles += Get-LargestFiles -Path "$($drive.DeviceID)\" -Count 5
    }
    $topFiles = ($largestFiles | 
        Sort-Object SizeGB -Descending | 
        Select-Object -First 5 | 
        ForEach-Object { "$($_.Name) ($($_.SizeGB) GB)" }) -join ', '

    # Benutzerprofile
    Write-Log "Analysiere Benutzerprofile"
    $profiles = Get-UserProfileSize
    $profileList = ($profiles | 
        ForEach-Object { "$($_.Name) ($($_.SizeGB) GB)" }) -join ', '

    # CSV-Daten erstellen
    $csvData = [PSCustomObject]@{
        'Server' = $serverName
        'Zeitstempel' = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        'RAM_Gesamt_GB' = $memoryTotal
        'RAM_Verwendet_GB' = $memoryUsed
        'RAM_Frei_GB' = $memoryFree
        'RAM_Commit_GB' = $memoryCommit
        'RAM_Auslastung_Prozent' = [math]::Round(($memoryUsed / $memoryTotal) * 100, 2)
        'RAM_Commit_Prozent' = [math]::Round(($memoryCommit / $memoryTotal) * 100, 2)
        'Laufwerke_Info' = $drivesOutput
        'Laufwerke_Gesamt_GB' = $totalDiskSize
        'Laufwerke_Verwendet_GB' = $usedDiskSize
        'Laufwerke_Frei_GB' = $freeDiskSize
        'Laufwerke_Auslastung_Prozent' = [math]::Round(($usedDiskSize / $totalDiskSize) * 100, 2)
        'Top_5_Prozesse' = $processList
        'Top_5_Profile' = $profileList
        'Top_5_Dateien' = $topFiles
    }

    # CSV Export - immer neue Datei erstellen
    $csvData | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8

    # Erstelle zusätzlich eine Zusammenfassungsdatei
    $summary = @"
========================================================
Systemanalyse Zusammenfassung für $serverName
========================================================
Erstellt am: $(Get-Date)

Arbeitsspeicher:
---------------
Gesamt: $memoryTotal GB
Verwendet: $memoryUsed GB
Frei: $memoryFree GB
Zugesichert: $memoryCommit GB
Auslastung: $([math]::Round(($memoryUsed / $memoryTotal) * 100, 2))%
Commit-Auslastung: $([math]::Round(($memoryCommit / $memoryTotal) * 100, 2))%

Top 5 Prozesse nach Speicherverbrauch:
---------------------------------
$processList

Laufwerke:
----------
$($drivesList | ForEach-Object {
"$($_.Laufwerk)
  Gesamt........: $($_.GesamtGB) GB
  Verwendet.....: $($_.BelegtGB) GB
  Frei..........: $($_.FreiGB) GB
  Auslastung....: $([math]::Round(100 - $_.ProzentFrei, 2))%"
})

Gesamtübersicht aller Laufwerke:
-----------------------------
Gesamt: $totalDiskSize GB
Verwendet: $usedDiskSize GB
Frei: $freeDiskSize GB
Auslastung: $([math]::Round(($usedDiskSize / $totalDiskSize) * 100, 2))%

Top 5 Benutzerprofile und deren Speicherbedarf:
----------------------------------------
$profileList

Top 5 größte Dateien:
--------------------
$topFiles

Export-Datei wurde gespeichert in:
$csvPath
========================================================
"@

    # Speichere Zusammenfassung
    $summary | Out-File -FilePath "$ExportPath\SystemAnalysis_${serverName}_${timestamp}_Summary.txt" -Encoding UTF8
    Write-Output $summary

} catch {
    $errorMessage = "Ein Fehler ist aufgetreten: $_"
    Write-Error $errorMessage
    Write-Log $errorMessage
    exit 1
} finally {
    Write-Log "Systemanalyse abgeschlossen"
}
