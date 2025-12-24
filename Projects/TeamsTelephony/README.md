# TeamsTelephony

## Overview
This project contains comprehensive scripts for extracting and documenting Microsoft Teams telephony configurations. It's designed for tenant documentation, auditing, and migration planning.

## Features
- **Complete Configuration Export**: Extracts all Teams telephony settings including:
  - Teams and channels
  - User assignments and policies
  - Phone numbers and assignments
  - Direct Routing configuration
  - Auto Attendants
  - Call Queues
  - Holiday schedules
  - Resource accounts
  - Emergency addresses
  - SIP devices

- **Multiple Output Formats**:
  - Individual CSV files for each configuration type
  - Consolidated Excel workbook with table of contents (if Excel is installed)
  - Timestamped filenames for version tracking

- **Intelligent Processing**:
  - Automatic connection handling
  - Error handling for missing permissions
  - Progress indicators
  - Configurable tenant settings

## Files
- **Einstellungen_Teams_Telephonie_Auslesen_2.ps1**: Main extraction script (v2.0) - comprehensive Teams configuration export
- **Einstellungen_Teams_Telephonie_Auslesen.ps1**: Simple module installer (legacy)

## Configuration
Edit the `$environmentSettings` hashtable at the beginning of the main script:
```powershell
$environmentSettings = @{
    TenantDomain = 'yourdomain.com'
    Username = 'admin@yourdomain.onmicrosoft.com'
    OutputPath = 'C:\TeamsReports'
}
```

## Usage
```powershell
.\Einstellungen_Teams_Telephonie_Auslesen_2.ps1
```

The script will:
1. Connect to Microsoft Teams
2. Extract all configuration data
3. Create CSV files in the output directory
4. Create an Excel workbook (if Excel is installed)

## Output
Files are saved with the format: `{TenantName}_{DataType}_{Timestamp}.csv`

Example:
- `contoso_Teams_20241130-143022.csv`
- `contoso_Benutzer_20241130-143022.csv`
- `contoso_TeamsData_20241130-143022.xlsx` (consolidated)

## Requirements
- MicrosoftTeams PowerShell module
- Teams Administrator rights
- Optional: Microsoft Excel (for consolidated workbook)
