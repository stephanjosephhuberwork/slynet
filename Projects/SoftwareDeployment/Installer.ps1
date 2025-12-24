<#
.SYNOPSIS
    PowerShell module providing standardized functions for silent software installation.

.DESCRIPTION
    This module contains helper functions to simplify the deployment of software packages
    in enterprise environments. It provides wrappers for MSI and EXE installers with
    consistent error handling and logging.
    
    Functions included:
    - Install-Msi: Installs MSI packages silently
    - Install-Exe: Installs EXE packages silently
    
.NOTES
    File Name      : Installer.ps1
    Author         : SLYNET AG
    Prerequisite   : PowerShell 5.1+, Administrator rights for most installations
    Version        : 1.0
    
    Usage:
    Import this module or dot-source it to use the installation functions.
    
.EXAMPLE
    . .\Installer.ps1
    Install-Msi -Path "C:\Installers\App.msi"
    
.EXAMPLE
    . .\Installer.ps1
    Install-Exe -Path "C:\Installers\Setup.exe" -Arguments "/VERYSILENT /NORESTART"
#>

<#
.SYNOPSIS
    Installs an MSI package silently.

.DESCRIPTION
    Executes msiexec.exe to install an MSI package with customizable arguments.
    Default behavior is a basic UI installation (/qb).

.PARAMETER Path
    Full path to the MSI package file. Must exist.

.PARAMETER Arguments
    Additional msiexec arguments. Default: "/qb" (basic UI)
    Common options:
    - /qn: No UI
    - /qb: Basic UI
    - /qr: Reduced UI
    - /norestart: Suppress reboot

.EXAMPLE
    Install-Msi -Path "C:\Temp\app.msi"
    
.EXAMPLE
    Install-Msi -Path "C:\Temp\app.msi" -Arguments "/qn /norestart"
#>
function Install-Msi {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path,
        [string]$Arguments = "/qb"
    )
    
    try {
        # Check if the MSI package file exists
        if (!(Test-Path $Path -PathType Leaf)) {
            throw "The specified MSI package file does not exist"
        }
        
        # Install the MSI package
        $msiexec = "$env:SystemRoot\system32\msiexec.exe"
        $args = "/i `"$Path`" $Arguments"
        Start-Process -FilePath $msiexec -ArgumentList $args -Wait -NoNewWindow

        Write-Output "Installation of MSI package completed successfully"
    }
    catch {
        # Log the error
        Write-Error $_.Exception.Message
    }
}

function Install-Exe {
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path,
        [string]$Arguments = "/S"
    )
    
    try {
        # Check if the EXE-file exists
        if (!(Test-Path $Path -PathType Leaf)) {
            throw "The specified EXE-file does not exist"
        }
        
        # Install the EXE-file
        $args = "/i `"$Path`" $Arguments"
        Start-Process -FilePath $FilePath -ArgumentList $args -Wait
        
        Write-Output "Installation of EXE-File completed successfully"
    }
    catch {
        # Log the error
        Write-Error $_.Exception.Message
    }
}