<#
.SYNOPSIS
    Continuous network connectivity logger with timestamped ping results.

.DESCRIPTION
    This script continuously pings a target host every second and logs the results
    to both the console and a log file. It's useful for monitoring network stability
    and troubleshooting intermittent connectivity issues.
    
    The script logs:
    - Timestamp for each ping attempt
    - Response time in milliseconds (if successful)
    - Timeout or unreachable status (if failed)
    
.NOTES
    File Name      : SimplePingPlotter.ps1
    Author         : SLYNET AG
    Prerequisite   : PowerShell 5.1+, network access to target
    Version        : 1.0
    
    Configuration:
    - Target: sly-db001 (hardcoded, modify $target variable if needed)
    - Log File: C:\logs\ping_log_with_timestamp.txt
    
.EXAMPLE
    .\SimplePingPlotter.ps1
    
    Starts continuous ping monitoring of sly-db001 with 1-second intervals.
    Press Ctrl+C to stop.

.LINK
    https://docs.microsoft.com/en-us/powershell/module/microsoft.powershell.management/test-connection
#>

# Configuration
$target = "sly-db001"
$logFile = "c:\logs\ping_log_with_timestamp.txt"

# Überschrift schreiben
Add-Content -Path $logFile -Value "`n=== Ping-Log gestartet am $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
Add-Content -Path $logFile -Value "Ziel: $target`n"

# Endlosschleife mit ping + Zeitstempel
while ($true) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $pingResult = Test-Connection -ComputerName $target -Count 1 -ErrorAction SilentlyContinue

    if ($pingResult) {
        $status = "Antwort von $($pingResult.Address) - Zeit=$($pingResult.ResponseTime)ms"
    }
    else {
        $status = "Zeitüberschreitung oder Ziel nicht erreichbar"
    }

    $logEntry = "$timestamp - $status"
    Write-Host $logEntry
    Add-Content -Path $logFile -Value $logEntry

    Start-Sleep -Seconds 1
}
