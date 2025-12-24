# TeamsHolidays

## Overview
This project contains scripts for managing holiday schedules in Microsoft Teams. Holiday schedules are used by Auto Attendants and Call Queues to handle calls differently on holidays.

## Features
- **Single Holiday Creation**: Add individual holidays with specific dates
- **Bulk Import**: Import multiple holidays from a CSV file
- **Automatic Configuration**: Sets up holidays with proper time zones and busy status

## Files
- **Add new dates to Teams holidays.ps1**: Creates a single holiday schedule (useful for testing or one-off holidays)
- **Add new dates to Teams holidays from csv.ps1**: Bulk imports holidays from a CSV file

## CSV Format
For bulk import, create a CSV file with the following columns:
```csv
Name,Description,Start,End
New Year's Day,New Year Holiday,2024-01-01,2024-01-01
Christmas,Christmas Holiday,2024-12-25,2024-12-25
```

## Usage
```powershell
# Single holiday
.\Add new dates to Teams holidays.ps1

# Bulk import
.\Add new dates to Teams holidays from csv.ps1
```

## Requirements
- MicrosoftTeams PowerShell module
- Teams Administrator rights
- Active Microsoft 365 tenant
