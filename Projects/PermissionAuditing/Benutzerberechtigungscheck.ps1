<#
.SYNOPSIS
    Checks effective access rights for a user or group on a specified folder path.

.DESCRIPTION
    This script determines the effective access rights a user or group has on a folder,
    considering both Allow and Deny ACL rules. It's useful for troubleshooting "Access Denied"
    issues and verifying security configurations.
    
    The script:
    - Calculates effective rights by combining Allow and Deny rules
    - Displays explicit ACL entries for the specified identity
    - Handles SID translation and error cases
    
.PARAMETER FolderPath
    The path to the folder to check permissions on.
    Default: "C:\JET\ZZZ_DUMP"

.PARAMETER UserOrGroup
    The user or group name to check permissions for.
    Default: "NAVJETTASK"
    
.NOTES
    File Name      : Benutzerberechtigungscheck.ps1
    Author         : SLYNET AG
    Prerequisite   : PowerShell 5.1+, appropriate permissions to read ACLs
    Version        : 1.0
    
.EXAMPLE
    .\Benutzerberechtigungscheck.ps1
    
    Checks permissions for NAVJETTASK on C:\JET\ZZZ_DUMP (default values).

.EXAMPLE
    .\Benutzerberechtigungscheck.ps1 -FolderPath "C:\Data" -UserOrGroup "DOMAIN\UserA"
    
    Checks permissions for DOMAIN\UserA on C:\Data.
#>

param (
    [string]$FolderPath = "C:\JET\ZZZ_DUMP",
    [string]$UserOrGroup = "NAVJETTASK"
)

# Funktion zur Ermittlung der effektiven Zugriffsrechte
function Get-EffectiveAccess {
    param (
        [string]$Path,
        [string]$Identity
    )

    $ntAccount = New-Object System.Security.Principal.NTAccount($Identity)
    try {
        $sid = $ntAccount.Translate([System.Security.Principal.SecurityIdentifier])
    }
    catch {
        Write-Output "Fehler: Konnte die SID für $Identity nicht ermitteln."
        return $null
    }

    $file = Get-Item -Path $Path
    $acl = $file.GetAccessControl([System.Security.AccessControl.AccessControlSections]::All)
    $rules = $acl.GetAccessRules($true, $true, [System.Security.Principal.SecurityIdentifier])

    $effectiveRights = [System.Security.AccessControl.FileSystemRights]::None

    foreach ($rule in $rules) {
        if ($rule.IdentityReference -eq $sid) {
            if ($rule.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow) {
                $effectiveRights = $effectiveRights -bor $rule.FileSystemRights
            }
            elseif ($rule.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Deny) {
                $effectiveRights = $effectiveRights -band (-bnot $rule.FileSystemRights)
            }
        }
    }

    return $effectiveRights
}

# Hauptteil des Skripts
if (Test-Path -Path $FolderPath) {
    try {
        $effectiveRights = Get-EffectiveAccess -Path $FolderPath -Identity $UserOrGroup

        if ($null -ne $effectiveRights) {
            Write-Output "Effektive Zugriffsrechte für $UserOrGroup auf $FolderPath"
            Write-Output $effectiveRights
        }
        else {
            Write-Output "Keine effektiven Zugriffsrechte für $UserOrGroup gefunden."
        }

        # Zusätzlich die ursprüngliche ACL-Überprüfung beibehalten
        $acl = Get-Acl -Path $FolderPath -ErrorAction Stop
        $result = $acl.Access | Where-Object { $_.IdentityReference -eq $UserOrGroup } | 
        Select-Object IdentityReference, FileSystemRights, AccessControlType

        if ($result) {
            Write-Output "`nExplizit definierte ACL-Einträge:"
            Write-Output $result
        }
        else {
            Write-Output "`nKeine expliziten ACL-Einträge für $UserOrGroup gefunden."
        }
    }
    catch {
        Write-Output "Fehler beim Abrufen der Zugriffsrechte: $_"
    }
}
else {
    Write-Output "Der angegebene Pfad existiert nicht oder ist nicht zugänglich: $FolderPath"
}
