<#
.SYNOPSIS
    Retrieves Microsoft Teams resource accounts (application instances).

.DESCRIPTION
    This script connects to Microsoft Teams and retrieves information about resource accounts.
    Resource accounts are used for Auto Attendants and Call Queues in Teams.
    
    Note: The command 'get-cson' appears to be incomplete or a typo. The correct command
    should likely be 'Get-CsOnlineApplicationInstance' or 'Get-CsOnlineUser -AccountType ResourceAccount'.
    
.NOTES
    File Name      : Ressourcenkonten.ps1
    Author         : SLYNET AG
    Prerequisite   : MicrosoftTeams PowerShell module v1.0.2 or higher
    Version        : 1.0
    
    TODO: Verify and correct the command 'get-cson' to the appropriate cmdlet.
    
.EXAMPLE
    .\Ressourcenkonten.ps1
    
    Connects to Microsoft Teams and retrieves resource accounts.

.LINK
    https://docs.microsoft.com/en-us/powershell/module/skype/get-csonlineapplicationinstance
#>

#Requires -Modules MicrosoftTeams

# Install MicrosoftTeams module if needed (commented out - uncomment if required)
# Install-Module -Name MicrosoftTeams -RequiredVersion 1.0.2 -Force

# Connect to Microsoft Teams
Connect-MicrosoftTeams

# Retrieve resource accounts
# TODO: Replace 'get-cson' with the correct cmdlet
# Suggested alternatives:
# Get-CsOnlineApplicationInstance
# Get-CsOnlineUser -AccountType ResourceAccount
get-cson
