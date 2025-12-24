<#
.SYNOPSIS
    Resumes PRTG monitoring for the current device by canceling the pause status.

.DESCRIPTION
    This script connects to the PRTG Network Monitor API and resumes monitoring for the device
    it's running on. It's designed to be executed after maintenance tasks to re-enable monitoring.
    
    The script:
    - Configures TLS security protocols for API communication
    - Retrieves the device ID from PRTG based on the hostname
    - Resumes monitoring by canceling the pause status
    
.NOTES
    File Name      : CancelPausingPRTG.ps1
    Author         : SLYNET AG (shu)
    Prerequisite   : Network access to PRTG server (prtglup1.slynet.ch)
    Version        : 1.0
    Created        : 05.07.2024
    
.EXAMPLE
    .\CancelPausingPRTG.ps1
    
    Resumes PRTG monitoring for the current device.
    Typically called by PDQ Deploy or scheduled tasks after maintenance.

.LINK
    https://www.paessler.com/manuals/prtg/api_htm
#>

#Requires -Version 5.1

# Configure TLS security protocols (PowerShell defaults to TLS 1.0)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls, [Net.SecurityProtocolType]::Tls11, [Net.SecurityProtocolType]::Tls12, [Net.SecurityProtocolType]::Ssl3

# Variablen definieren
$hostname = $env:COMPUTERNAME
$prtgserver = 'https://prtglup1.slynet.ch'
$username = 'sa_prtg-maintenance'
$passhash = '1961580473'
[xml] $xdoc = Invoke-RestMethod -Uri "$prtgserver/api/table.xml?content=devices&output=xml&columns=objid,probe,group,device,host&count=2000&username=$username&passhash=$passhash"

# Sensor-Id extrahieren
foreach ($item in $xdoc.devices.item) {
    if ($item.device -eq $hostname) { 
        $deviceId = $item.objid 
    }
}

# PRTG API Request zum Aufheben des Pausenstatus zusammensetzen
$resumeUri = "$prtgserver/api/pause.htm?id=$deviceId&action=1&username=$username&passhash=$passhash"

# Try catch für detaillierten Errorcode in PDQ Deploy, falls ein Fehler im PRTG API Call aufgetreten ist
Try {
    # Pausenstatus aufheben
    Invoke-RestMethod -Uri $resumeUri
}
Catch {
    $_.Exception
    exit 555
}