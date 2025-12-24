# Funktion zur Berechnung der CPU-Auslastung
function Get-CPUUsage {
    $cpu = Get-WmiObject -Class Win32_Processor | Measure-Object -Property LoadPercentage -Average
    return $cpu.Average
}

# Funktion zur Berechnung der RAM-Auslastung
function Get-RAMUsage {
    $os = Get-WmiObject -Class Win32_OperatingSystem
    $totalRAM = [math]::round($os.TotalVisibleMemorySize / 1MB, 2)
    $usedRAM = [math]::round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 2)
    $availableRAM = [math]::round($os.FreePhysicalMemory / 1MB, 2)
    return @{
        TotalRAM = $totalRAM
        UsedRAM = $usedRAM
        AvailableRAM = $availableRAM
        RAMPercentage = [math]::round(($usedRAM / $totalRAM) * 100, 2)
    }
}

# Funktion zur Berechnung der Commit-Auslastung (virtueller Speicher)
function Get-CommitUsage {
    $os = Get-CimInstance Win32_OperatingSystem
    $commitTotal = [math]::round($os.TotalVirtualMemorySize / 1MB, 2)
    $commitUsed = [math]::round(($os.TotalVirtualMemorySize - $os.FreeVirtualMemory) / 1MB, 2)
    return @{
        CommitTotal = $commitTotal
        CommitUsed = $commitUsed
        CommitPercentage = [math]::round(($commitUsed / $commitTotal) * 100, 2)
    }
}

# Funktion zur qualitativen Bewertung basierend auf den Metriken
function Evaluate-SystemPerformance {
    # CPU-Auslastung berechnen
    $cpuUsage = Get-CPUUsage
    
    # RAM-Auslastung berechnen
    $ramUsage = Get-RAMUsage
    
    # Commit-Auslastung berechnen (virtueller Speicher)
    $commitUsage = Get-CommitUsage

    # Gesamtauswertung basierend auf den Metriken
    Write-Host "System Performance Report:"
    
    Write-Host "----------------------------"
    
    Write-Host "CPU Usage: $cpuUsage %"
    
    Write-Host "RAM Usage: ${ramUsage.UsedRAM} GB / ${ramUsage.TotalRAM} GB (${ramUsage.RAMPercentage}%)"
    
    Write-Host "Commit Usage: ${commitUsage.CommitUsed} GB / ${commitUsage.CommitTotal} GB (${commitUsage.CommitPercentage}%)"
    
    Write-Host "Available RAM: ${ramUsage.AvailableRAM} GB"

    
    # Klassifikation der CPU-Auslastung
    if ($cpuUsage -lt 30) {
        Write-Host "CPU Status: Unterdurchschnittliche Auslastung"
        $cpuScore = 1
    } elseif ($cpuUsage -lt 60) {
        Write-Host "CPU Status: Durchschnittliche Auslastung"
        $cpuScore = 2
    } elseif ($cpuUsage -lt 80) {
        Write-Host "CPU Status: Hohe Auslastung"
        $cpuScore = 3
    } else {
        Write-Host "CPU Status: Extrem hohe Auslastung oder Überlastet"
        $cpuScore = 4
    }
    
    # Klassifikation der RAM-Auslastung
    if ($ramUsage.RAMPercentage -lt 30) {
        Write-Host "RAM Status: Unterdurchschnittliche Auslastung"
        $ramScore = 1
    } elseif ($ramUsage.RAMPercentage -lt 60) {
        Write-Host "RAM Status: Durchschnittliche Auslastung"
        $ramScore = 2
    } elseif ($ramUsage.RAMPercentage -lt 80) {
        Write-Host "RAM Status: Hohe Auslastung"
        $ramScore = 3
    } else {
        Write-Host "RAM Status: Extrem hohe Auslastung oder Überlastet"
        $ramScore = 4
    }
    
    # Klassifikation der Commit-Auslastung (virtueller Speicher)
    if ($commitUsage.CommitPercentage -lt 30) {
        Write-Host "Commit Status: Unterdurchschnittliche Auslastung"
        $commitScore = 1
    } elseif ($commitUsage.CommitPercentage -lt 60) {
        Write-Host "Commit Status: Durchschnittliche Auslastung"
        $commitScore = 2
    } elseif ($commitUsage.CommitPercentage -lt 80) {
        Write-Host "Commit Status: Hohe Auslastung"
        $commitScore = 3
    } else {
        Write-Host "Commit Status: Extrem hohe Auslastung oder Überlastet"
        $commitScore = 4
    }

    # Berechnung des Gesamtscores basierend auf den einzelnen Scores (CPU, RAM, Commit)
    # Der Gesamtscore ist der Durchschnitt der drei Scores.
    
    $overallScore = ($cpuScore + $ramScore + $commitScore) / 3

    # Über Alles Bewertung basierend auf dem Gesamtscore:
    
    if ($overallScore -lt 1.5) {
        Write-Host "`nÜber Alles Bewertung: Unterdurchschnittliche Auslastung – Der Server läuft effizient."
    } elseif ($overallScore -lt 2.5) {
        Write-Host "`nÜber Alles Bewertung: Durchschnittliche Auslastung – Der Server hat noch ausreichende Ressourcen."
    } elseif ($overallScore -lt 3.5) {
        Write-Host "`nÜber Alles Bewertung: Hohe Auslastung – Der Server könnte bei zusätzlicher Last überfordert werden."
    } else {
        Write-Host "`nÜber Alles Bewertung: Extrem hohe Auslastung oder Überlastet – Leistungseinbußen sind wahrscheinlich."
    }
}

# Hauptfunktion zur Durchführung der Analyse und Ausgabe des Berichts
Evaluate-SystemPerformance
