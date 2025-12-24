# NinjaUtils

## Overview
This project contains utility scripts for NinjaRMM (Remote Monitoring and Management). The primary script checks for installed versions of specific software packages using `winget`.

## Features
- **Software Version Audit**: Checks the installed version of a predefined list of applications (e.g., Adobe Reader, Teams, DeepL, Notepad++, etc.).
- **Winget Integration**: Uses the `winget` command-line tool to query package information.
- **Progress Tracking**: Displays a progress bar during the check.
- **Table Output**: Outputs a clean table showing the program name and its detected version (or "Nicht gefunden").

## Files
- **Versions_for_Ninja.ps1**: The main script that iterates through the list of software and queries winget.

## Usage
```powershell
.\Versions_for_Ninja.ps1
```
The script will output a table of software versions to the console.

