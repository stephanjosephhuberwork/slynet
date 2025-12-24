<#
.SYNOPSIS
    Monitors CPU temperature and alerts if threshold is exceeded.

.DESCRIPTION
    This script queries the system's thermal zones via WMI and converts the temperature
    from Kelvin to Celsius. It checks if any temperature exceeds a configured threshold
    (30°C by default) and outputs an alert message.
    
    The script:
    - Queries MSAcpi_ThermalZoneTemperature via WMI
    - Converts temperature from Kelvin to Celsius
    - Checks against threshold (30°C)
    - Outputs alert if threshold exceeded
    
.NOTES
    File Name      : Temperatur_abfragen_3.ps1
    Author         : SLYNET AG
    Prerequisite   : PowerShell 5.1+, WMI access to thermal zones
    Version        : 3.0
    
    Note: The switch statement at the end appears to be leftover code from another script
    (Chrome installation) and should be removed.
    
.EXAMPLE
    .\Temperatur_abfragen_3.ps1
    
    Checks CPU temperature and outputs "max_cpu_temp_exceeded" if any zone exceeds 30°C.

.LINK
    https://docs.microsoft.com/en-us/windows/win32/cimwin32prov/msacpi-thermalzonetemperature
#>

function Get-Temperature {
    <#
    .SYNOPSIS
        Retrieves system temperature from WMI thermal zones.
    
    .DESCRIPTION
        Queries MSAcpi_ThermalZoneTemperature and converts from Kelvin to Celsius.
    
    .OUTPUTS
        Array of temperatures in Celsius
    #>
    $t = Get-WmiObject MSAcpi_ThermalZoneTemperature -Namespace "root/wmi"
    $returntemp = @()

    foreach ($temp in $t.CurrentTemperature) {
        $currentTempKelvin = $temp / 10
        $currentTempCelsius = $currentTempKelvin - 273.15
        $returntemp += $currentTempCelsius
    }
    return $returntemp
}

# Get temperatures
$Temperatures = Get-Temperature

# Check against threshold
foreach ($temperature in $Temperatures) {
    if ($Temperature -gt "30") {
        Write-Host "max_cpu_temp_exceeded"
        break
    }
}

# TODO: Remove this leftover code from Chrome installation script
<#
switch ($returnCode) {
    0 { $host.UI.WriteLine("Chrome installation completed successfully.") }
    default {
        $host.UI.WriteErrorLine([string]::Format("Chrome Installation exited with return code {0}.", $returnCode))
        $host.UI.WriteErrorLine([string]::Format("Check the {0} for more details.", $installer.InstallLog))
    }
}
#>