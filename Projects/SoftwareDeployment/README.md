# SoftwareDeployment

## Overview
This project contains helper scripts and functions to standardize the silent installation of software packages (MSI and EXE).

## Features
- **Standardized Wrappers**: Provides `Install-Msi` and `Install-Exe` functions to handle common installation arguments (e.g., `/qb`, `/S`).
- **Error Handling**: Includes try-catch blocks to log installation failures.
- **Validation**: Checks for the existence of the installer file before attempting execution.

## Files
- **Installer.ps1**: The main script library containing the installation functions.
- **Install_Adobe_Reader.ps1**: (Likely) A usage example or specific script for Adobe Reader.
- **StartMSIX.ps1**: (Likely) A helper for MSIX packages.

## Usage
Import the functions and call them with the path to the installer:
```powershell
. .\Installer.ps1
Install-Msi -Path "C:\Installers\App.msi"
Install-Exe -Path "C:\Installers\App.exe" -Arguments "/Silent"
```
