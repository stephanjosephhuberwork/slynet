
<#
.SYNOPSIS
    Pauses PRTG monitoring for the current device for 60 minutes.

.DESCRIPTION
    This script connects to the PRTG Network Monitor API and pauses monitoring for the device
    it's running on. It's designed to be executed before maintenance tasks (e.g., Windows Updates)
    to prevent false alarms in the monitoring system.
    
    The script:
    - Configures TLS security protocols for API communication
    - Retrieves the device ID from PRTG based on the hostname
    - Pauses the device for 60 minutes with a maintenance message
    
.NOTES
    File Name      : PausePRTG.ps1
    Author         : SLYNET AG (sha, shu, skl)
    Prerequisite   : Network access to PRTG server (prtglup1.slynet.ch)
    Version        : 1.1
    Created        : 29.02.2024
    Last Modified  : 13.06.2024
    
    Version History:
    - 1.0 (29.02.2024): Initial version - 5 hour pause
    - 1.1 (13.06.2024): Changed to 1 hour pause duration
    
.EXAMPLE
    .\PausePRTG.ps1
    
    Pauses PRTG monitoring for the current device for 60 minutes.
    Typically called by PDQ Deploy or scheduled tasks before maintenance.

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
$pauseDuration = 60
[xml] $xdoc = Invoke-RestMethod -Uri "$prtgserver/api/table.xml?content=devices&output=xml&columns=objid,probe,group,device,host&count=2000&username=$username&passhash=$passhash"


#Sensor-Id extrahieren
foreach ($item in $xdoc.devices.item) {
    if ($item.device -eq $hostname) { $deviceId = $item.objid }
}


#PRTG API Request zusammensetzen
$uri = "$prtgserver/api/pauseobjectfor.htm?id=$deviceId&duration=$pauseDuration&pausemsg=auto_paused_for_windows_updates&username=$username&passhash=$passhash"

#Try catch für detaillierten Errorcode in PDQ Deploy, falls ein Fehler im PRTG API Call aufgetreten ist
Try {
    #Sensor pausieren auslösen
    #[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    #[Net.ServicePointManager]::SecurityProtocol = "Tls12"
    Invoke-RestMethod -Uri $uri
}
Catch {
    $_.Exception
    exit 555
}