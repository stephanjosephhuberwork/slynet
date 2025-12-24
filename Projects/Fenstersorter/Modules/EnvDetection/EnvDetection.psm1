# EnvDetection.psm1
# Gemeinsame Standort-Erkennung (home/office/mobile) für mehrere Scripts
# Autor: SHU/Copilot
# Datum: 2025-11-06

# Monitoranzahl ermitteln
function Get-MonitorCount {
    [CmdletBinding()]
    param()
    Add-Type -AssemblyName System.Windows.Forms
    return [System.Windows.Forms.Screen]::AllScreens.Count
}

# Umgebungstyp ermitteln anhand Monitoranzahl (Default-Mapping wie StartMyDay)
function Get-EnvironmentType {
    [CmdletBinding()]
    param(
        # Optional: eigenes Mapping übergeben, z. B. @{ '3'='office'; '2'='home'; '1'='mobile' }
        [hashtable]$Map
    )

    $defaultMap = @{
        '4' = 'office'
        '2' = 'home'
        '1' = 'mobile'
    }

    $mapToUse = if ($Map) { $Map } else { $defaultMap }

    $count = Get-MonitorCount
    $key = [string]$count

    if ($mapToUse.ContainsKey($key)) {
        return $mapToUse[$key]
    } else {
        return 'unknown'
    }
}

Export-ModuleMember -Function Get-MonitorCount, Get-EnvironmentType