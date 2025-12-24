# PortaArchive

## Overview
This project contains a sophisticated automation script for archiving project data. It is designed to analyze project folders, identify inactive projects, and move them to an archive location.

## Features
- **Inactivity Detection**: Identifies projects where the most recent file is older than a configurable cutoff (default: 3 years).
- **Structure Awareness**: Understands the "Community Folder" -> "Project Folder" hierarchy.
- **Simulation Mode**: Can run in a "Dry Run" mode to report what *would* be archived without moving any files.
- **Safety Checks**:
    - **Path Length**: Skips projects that would exceed the Windows 260-character path limit in the archive.
    - **Empty Folders**: Ignores empty project folders.
- **Robust Archiving**: Uses `Robocopy` for reliable file transfer with attribute preservation.
- **Logging**: Detailed logging of all actions and decisions to a log file.

## Files
- **Archivierungsscript Porta Kopie.ps1**: The main script (v3.4b).

## Usage
The script has several configuration variables at the top (Source, Target, Cutoff Years).
```powershell
# Run in simulation mode (default)
.\Archivierungsscript Porta Kopie.ps1

# To run effectively, change $simulationMode to $false in the script.
```
