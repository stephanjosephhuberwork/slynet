<#
.SYNOPSIS
    Creates a SipCall voice route for Microsoft Teams Direct Routing.

.DESCRIPTION
    This script configures a new Online Voice Route for SipCall VoIP services in Microsoft Teams.
    It sets up routing for all phone numbers (.*) through the SipCall PSTN gateway.
    
    Configuration:
    - Route Name: sipcall
    - Number Pattern: .* (matches all numbers)
    - Gateway: cu26443.msteams1.sipcall.ch
    - Priority: 1 (highest)
    - PSTN Usage: sipcall
    
.NOTES
    File Name      : SipCall.ps1
    Author         : SLYNET AG
    Prerequisite   : MicrosoftTeams PowerShell module, Teams admin rights
    Version        : 1.0
    
    Important: This script must be run in a PowerShell session that is already
    connected to Microsoft Teams (Connect-MicrosoftTeams).
    
.EXAMPLE
    Connect-MicrosoftTeams
    .\SipCall.ps1
    
    Connects to Teams and creates the SipCall voice route.

.LINK
    https://docs.microsoft.com/en-us/powershell/module/skype/new-csonlinevoiceroute
#>

#Requires -Modules MicrosoftTeams

# Create SipCall voice route
New-CsOnlineVoiceRoute -Identity "sipcall" -NumberPattern ".*" -OnlinePstnGatewayList "cu26443.msteams1.sipcall.ch" -Priority 1 -OnlinePstnUsages "sipcall"