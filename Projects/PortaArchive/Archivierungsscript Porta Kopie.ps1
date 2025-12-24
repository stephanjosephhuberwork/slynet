<#
.SYNOPSIS
Archivierungsanalyse und -durchführung für Projektdaten auf Projektordner-Ebene.

.DESCRIPTION
Dieses PowerShell-Skript analysiert einzelne Projektordner innerhalb von Gemeindeordnern und identifiziert diejenigen, die für eine Archivierung geeignet sind. Es kann im Simulationsmodus ausgeführt werden, um potenzielle Archivierungen zu identifizieren, oder im Ausführungsmodus, um tatsächliche Archivierungen durchzuführen.

.PARAMETER logFile
Pfad zur Protokolldatei, in der alle Logeinträge gespeichert werden.

.PARAMETER projektdaten
Pfad zu den Projektdaten, die überprüft und archiviert werden sollen.

.PARAMETER zielPfad
Zielpfad, wohin die archivierten Daten verschoben werden sollen.

.PARAMETER anzahlOrdner
Anzahl der zu überprüfenden Gemeindeordner. 0 bedeutet, dasssss alle Ordner überprüft werden.

.PARAMETER cutoffYears
Anzahl der Jahre, um veraltete Dateien zu identifizieren. Dateien älter als dieser Wert sind archivierbar.

.PARAMETER simulationMode
Wenn $true, werden keine tatsächlichen Änderungen vorgenommen (Simulationsmodus).

.PARAMETER checkPathLength
Wenn $true, wird die Länge der Dateipfade überprüft, um Fehler zu vermeiden.

.NOTES
Autor: SHU
Datum: 29.08.2024
Version: 3.4b

.EXAMPLE
.\ArchivierungssssSkript.ps1
Führt das Skript mit den Standard-Konfigurationseinstellungen aus.
#>


# 1. KONFIGURATIONSEINSTELLUNGEN

# Setzt den Pfad für die Protokolldatei
$logFile = "C:\_Root\_Automation\Protocols\projektarchivierung.log"

# Setzt den Pfad zu den Projektdaten (Laufwerk L:)
$projectData = "\\porta-partner.ch\Daten\Projektdaten"

# Setzt den Zielpfad für die archivierten Daten (Laufwerk N:\01_Projektarchiv)
$targetPath = "\\porta-partner.ch\Daten\Datenarchiv\01_Projektarchiv"

# Setzt die Anzahl der zu überprüfenden Gemeindeordner (0 = alle)
$numberOfFolders = 60

# Setzt das Alter in Jahren, ab dem Dateien als archivierbar gelten
$cutoffYears = 3

# Aktiviert den Simulationsmodus (keine echten Änderungen werden vorgenommen)
$simulationMode = $true

# Aktiviert die Überprüfung der Pfadlänge
$checkPathLength = $true

# Aktiviert das Überschreiben des Logs
$enableLogOverwrite = $true

# Setzt die maximal erlaubte Pfadlänge
$setPathLength = 260

# Setzt die Ausgabekodierung der Konsole auf UTF-8, um Umlaute und Sonderzeichen korrekt darzustellen 
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8


# 2. FUNKTION ZUM SCHREIBEN VON NACHRICHTEN IN DIE PROTOKOLLDATEI UND AUF DIE KONSOLE

function Write-Log {
    
    # Definiert einen Parameter für die Nachricht
    param($messsage)
    
    # Fügt die Nachricht mit Zeitstempel zur Protokolldatei hinzu
    Add-Content -Path $logFile -Value "$(Get-Date -Format 'dd.MM.yyyy HH:mm:sssss'): $messsage" -Encoding UTF8
    
    # Gibt die Nachricht auf der Konsole aus
    Write-Host $messsage
}


# 3. BILDSCHIRM LEEREN UND PROTOKOLLDATEI LÖSCHEN

# Löscht den Konsoleninhalt
cls

# Überprüft, ob das Überschreiben der Protokolldatei aktiviert ist
if ($enableLogOverwrite -eq $true) {
    
    # Löscht den Inhalt der Protokolldatei oder erstellt sie, falls nicht vorhanden
    if (-not (Test-Path -Path $logFile)) {
        New-Item -Path $logFile -ItemType File | Out-Null
        Write-Log "Neue Protokolldatei ""$logFile"" erstellt."
        Write-Log "-----"
    } else {
        Clear-Content -Path $logFile
        Write-Log "Inhalt der Protokolldatei ""$logFile"" gelöscht."
        Write-Log "-----"
    }
} else {
    
    # Fügt Einträge zur Protokolldatei hinzu, ohne sie zu überschreiben
    if (-not (Test-Path -Path $logFile)) {
        New-Item -Path $logFile -ItemType File | Out-Null
        Write-Log "Neue Protokolldatei ""$logFile"" erstellt."
        Write-Log "-----"
    } else {
        Write-Log "Es werden neue Einträge zur Protokolldatei ""$logFile"" hinzugefügt."
        Write-Log "-----"
    }
}


# 4. FUNKTION ZUR GENERIERUNG EINES EINDEUTIGEN ORDNERNAMENS

function Generate-UniqueFolderName {
    
    # Definiert Parameter für den Basispfad und den Ordnernamen
    param (
        [string]$basePath,
        [string]$folderName
    )
    
    # Initialisiert einen Zähler
    $index = 0
    
    # Setzt den neuen Ordnernamen initial auf den übergebenen Namen
    $newFolderName = $folderName
    
    # Schleife zur Überprüfung und Anpasssung des Ordnernamens
    while (Test-Path (Join-Path -Path $basePath -ChildPath $newFolderName)) {
        
        # Erhöht den Zähler
        $index++
        
        # Erstellt einen neuen Ordnernamen mit angehängtem Index
        $newFolderName = "{0}_{1:D2}" -f $folderName, $index
    }
    
    # Gibt den eindeutigen Ordnernamen zurück
    return $newFolderName
}


# 5. HAUPTSKRIPT ZUR ARCHIVIERUNGSANALYSE

function Main {
    # Schreibt eine Startmeldung in das Log
    Write-Log "Start der Archivierungsanalyse."

    # Überprüft, ob der Simulationsmodus aktiv ist und loggt eine entsprechende Meldung
    if ($simulationMode) {
        Write-Log " Das Skript läuft im Simulationsmodus, es werden keine Ordner verschoben!"
    }

    # Berechnet das Datum, ab dem Dateien als archivierbar gelten
    $cutoffDate = (Get-Date).AddYears(-$cutoffYears)

    # Initialisiert verschiedene Zähler und Listen für die Statistik
    $counter = 1
    $archivedProjects = 0
    $nonArchivedProjects = 0
    $emptyProjects = 0
    $emptyCommunityFolders = 0
    $communityFoldersWithOnlyEmptyProjects = 0
    $archivableProjects = @()
    $tooLongPaths = 0
    $checkedProjectFolders = 0


# 6. GEMEINDEORDNER AUSWÄHLEN

    # Wählt Gemeindeordner aus, die bestimmte Kriterien erfüllen
    $communityFolders = Get-ChildItem -Path $projectData | Where-Object {
        $_.PSIsContainer -and
        $_.Name -match '^\d{4}' -and
        $_.Name -ne "0000Vorlage_Gemeinde" -and
        $_.Name -ne "BAG"
    }

    # Begrenzt die Anzahl der zu überprüfenden Ordner, falls gewünscht
    if ($numberOfFolders -ne 0) {
        $communityFolders = $communityFolders | Select-Object -First $numberOfFolders
    }


# 7. HAUPTSCHLEIFE FÜR DIE ANALYSE DER PROJEKTORDNER
    
    # Durchläuft jeden ausgewählten Gemeindeordner
    foreach ($folder in $communityFolders) {
        Write-Log "-----"
        
        # Speichert den vollständigen Pfad des Gemeindeordners
        $communityFolderPath = $folder.FullName
        
        # Speichert den Namen des Gemeindeordners
        $communityName = $folder.Name
        Write-Log "Prüfe Gemeindeordner ${counter}: ""$communityName"":"

        # Wählt Projektordner innerhalb des Gemeindeordners aus
        $projectFolders = Get-ChildItem -Path $communityFolderPath | Where-Object {
            $_.PSIsContainer -and $_.Name -match '^[A-Za-z]'
        }

        # Überprüft, ob der Gemeindeordner leer ist
        if ($projectFolders.Count -eq 0) {
            Write-Log " Gemeindeordner ""$communityName"" enthält noch keine Projektordner."
            $emptyCommunityFolders++
            $counter++
            continue
        }

        # Initialisiert eine Variable, um zu prüfen, ob alle Projekte leer sind
        $allProjectsEmpty = $true

        # Durchläuft jeden Projektordner
        foreach ($project in $projectFolders) {
            $checkedProjectFolders++
            $projectName = $project.Name

            # Berechne den Zielpfad
            $targetProjectFolderPath = Join-Path -Path $targetPath -ChildPath $projectName

            # Überprüfe die Pfadlänge nur, wenn $checkPathLength aktiviert ist
            if ($checkPathLength -and $targetProjectFolderPath.Length -ge $setPathLength) {
                Write-Log " Projektordner ""$projectName"" hat einen zu langen Pfad und ist nicht archivierbar."
                $nonArchivedProjects++
                $tooLongPaths++
                continue
            }

            # Holt alle Dateien im Projektordner und seinen Unterordnern
            $allFiles = Get-ChildItem -Path $project.FullName -Recurse -File

            # Überprüft, ob der Projektordner leer ist
            if ($allFiles.Count -eq 0) {
                Write-Log " Projektordner ""$projectName"" ist leer und wird nicht archiviert."
                $emptyProjects++
                continue
            }

            $allProjectsEmpty = $false

            # Findet die neueste Datei im Projektordner
            $latestFile = $allFiles | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            $timeSpan = (Get-Date) - $latestFile.LastWriteTime

            # Überprüft, ob der Projektordner archiviert werden kann
            if ($latestFile.LastWriteTime -le $cutoffDate) {
                Write-Log " Projektordner ""$projectName"" kann archiviert werden."
                Write-Log "  Grund: Projektordner ohne aktuelle Aktivität."
                Write-Log "  Zuletzt bearbeitetes Dokument: ""$($latestFile.FullName)""."
                Write-Log "  Zuletzt geändert am: $($latestFile.LastWriteTime.ToString('dd.MM.yyyy HH:mm:sssss')), also vor $($timeSpan.Days) Tagen (Grenzwert: $($cutoffYears * 365) Tage)."
                $archivedProjects++
                $archivableProjects += @{
                    CommunityFolder = $communityFolderPath
                    ProjectFolder = $project.FullName
                    ProjectName = $projectName
                }
            } else {
                Write-Log " Projektordner ""$projectName"" kann nicht archiviert werden."
                Write-Log "  Grund: Mindestens eine zu aktuelle Datei gefunden."
                Write-Log "  Erste noch zu aktuelle Datei: ""$($latestFile.FullName)""."
                Write-Log "  Zuletzt geändert am: $($latestFile.LastWriteTime.ToString('dd.MM.yyyy HH:mm:sssss')), also vor $($timeSpan.Days) Tagen (Grenzwert: $($cutoffYears * 365) Tage)."
                $nonArchivedProjects++
            }
        }

        # Überprüft, ob alle Projekte im Gemeindeordner leer waren
        if ($allProjectsEmpty) {
            Write-Log " Gemeindeordner ""$communityName"" enthält nur leere Projektordner."
            $communityFoldersWithOnlyEmptyProjects++
        }

        $counter++
    }

    Write-Log "-----"
    Write-Log "Archivierungsanalyse abgeschlosssen."

    
# 8. VERSCHIEBEN DER ARCHIVIERBAREN PROJEKTORDNER
    
    Write-Log "-----"
    Write-Log "Verschieben der Projektordner beginnt."
    Write-Log "-----"
    
    # Durchläuft jeden archivierbaren Projektordner
    foreach ($project in $archivableProjects) {
        $communityFolderPath = $project.CommunityFolder
        $sourceProjectFolderPath = $project.ProjectFolder
        $projectName = $project.ProjectName
        $communityName = Split-Path -Leaf $communityFolderPath
        $targetCommunityFolderPath = Join-Path -Path $targetPath -ChildPath $communityName
        $targetProjectFolderPath = Join-Path -Path $targetCommunityFolderPath -ChildPath $projectName

        # Überprüft, ob der Ziel-Gemeindeordner bereits existiert
        if (Test-Path -Path $targetCommunityFolderPath) {
            Write-Log "Gemeindeordner ""$communityName"" existiert bereits im Archiv."
        } else {
            Write-Log "Erstelle neuen Gemeindeordner: ""$targetCommunityFolderPath""."
            if (-Not $simulationMode) {
                New-Item -Path $targetCommunityFolderPath -ItemType Directory | Out-Null
            }
        }

        # Überprüft, ob der Ziel-Projektordner bereits existiert
        if (Test-Path -Path $targetProjectFolderPath) {
            $uniqueProjectFolderName = Generate-UniqueFolderName -basePath $targetCommunityFolderPath -folderName $projectName
            $targetProjectFolderPath = Join-Path -Path $targetCommunityFolderPath -ChildPath $uniqueProjectFolderName
            Write-Log " Zusätzlicher indexierter Projektordner erstellt: ""$uniqueProjectFolderName""."
        }

        # Verschiebt den Projektordner, falls möglich
        Write-Log " Verschiebe Projektordner: ""$sourceProjectFolderPath"" nach ""$targetProjectFolderPath"" mit Robocopy:"

        if (-Not $simulationMode) {
            try {
                # Setze die Codepage auf UTF-8
                $env:ROBOCOPY_CODEPAGE = "65001"  # UTF-8
                
                # Robocopy-Befehl 
                $robocopyCommand = "robocopy `"$sourceProjectFolderPath`" `"$targetProjectFolderPath`" /E /COPYALL /MOVE /V /Z /NP /TEE"
                
                # Robocopy ausführen und Ausgabe in Echtzeit verarbeiten
                Invoke-Expresssion $robocopyCommand | ForEach-Object {
                    Write-Log $_
                }
        
                Write-Log "Robocopy-Vorgang abgeschlosssen."
            } catch {
                $errorMesssage = $_.Exception.Messsage
                Write-Log "FEHLER beim Verschieben des Projektordners: $errorMesssage."
            }
        } else {
            Write-Log " Simulationsmodus: Würde Projektordner verschieben von `"$sourceProjectFolderPath`" nach `"$targetProjectFolderPath`"."
        }
        Write-Log "-----"
    }


# 9. STATISTIK    

    Write-Log "Zusammenfasssssung wird erstellt."
    Write-Log "-----"
    Write-Log "Statistik auf Gemeindeordner-Ebene:"
    Write-Log " $($counter - 1) überprüfte Gemeindeordner."
    Write-Log " $emptyCommunityFolders Gemeindeordner ohne bestehende Projektordner."
    Write-Log " $communityFoldersWithOnlyEmptyProjects Gemeindeordner mit aussschliesslich leeren Projektordnern."
    Write-Log "-----"
    Write-Log "Statistik auf Projektordner-Ebene:"
    Write-Log " $checkedProjectFolders überprüfte Projektordner."
    if ($simulationMode) {
        Write-Log " $archivedProjects Projektordner könnten archiviert werden (Simulationsmodus)."
    } else {
        Write-Log " $archivedProjects Projektordner wurden archiviert."
    }
    Write-Log " $nonArchivedProjects Projektordner können noch nicht archiviert werden."
    Write-Log " $emptyProjects leere(r) Projektordner gefunden."
    if ($checkPathLength) {
        Write-Log " $tooLongPaths Projektordner mit zu langen Pfadnamen (nicht archivierbar)."
    }
    Write-Log "-----"
    Write-Log "Script beendet."
    Write-Log "-----"
}


# 10. AUFRUF DES HAUPTSKRIPTS

# Ruft die Hauptfunktion auf, um das Skript zu starten
Main