# PRTG Maintenance

## Overview
This project contains scripts to manage maintenance windows in PRTG Network Monitor. It is primarily used to pause monitoring on a device during automated tasks like Windows Updates to prevent false alarms.

## Features
- **Automated Pausing**: Pauses the PRTG sensor for the current device (identified by hostname) for a specified duration (default 60 minutes).
- **API Integration**: Uses the PRTG REST API to find the device ID and trigger the pause.
- **Security**: Configures TLS settings to ensure successful API connection.
- **Error Handling**: Includes try-catch blocks to report errors (e.g., to PDQ Deploy).

## Files
- **PausePRTG.ps1**: Pauses the device in PRTG.
- **CancelPausingPRTG.ps1**: Resumes monitoring (cancels the pause) for the device.

## Usage
These scripts are typically called by deployment tools (like PDQ Deploy) or scheduled tasks before and after maintenance.
```powershell
# Pause monitoring for 60 minutes
.\PausePRTG.ps1
```
