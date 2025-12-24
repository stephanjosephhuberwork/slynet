<#
.SYNOPSIS
    Sets the regional configuration for all Exchange Online user mailboxes to German (Switzerland).

.DESCRIPTION
    This script connects to Exchange Online and configures all user mailboxes to use the 
    de-CH (German - Switzerland) regional settings. This affects language, date/time format,
    and other locale-specific settings in Outlook and OWA.

.NOTES
    File Name      : Mailboxen umstellen auf de-ch.ps1
    Author         : SLYNET AG
    Prerequisite   : ExchangeOnlineManagement PowerShell module
    Version        : 1.0
    
.EXAMPLE
    .\Mailboxen umstellen auf de-ch.ps1
    
    Connects to Exchange Online (prompts for credentials) and sets all user mailboxes 
    to de-CH regional configuration.

.LINK
    https://docs.microsoft.com/en-us/powershell/module/exchange/set-mailboxregionalconfiguration
#>

# Install Exchange Online Management module if not already installed
Install-Module ExchangeOnlineManagement -Scope CurrentUser -Force -AllowClobber -ErrorAction SilentlyContinue

# Connect to Exchange Online
Connect-ExchangeOnline

# Set regional configuration for all user mailboxes to de-CH
Get-Mailbox -ResultSize Unlimited | Where-Object {$_.RecipientType -eq "UserMailbox"} | Set-MailboxRegionalConfiguration -Language de-CH

# Display current configuration for verification
Get-Mailbox -ResultSize Unlimited | Get-MailboxRegionalConfiguration