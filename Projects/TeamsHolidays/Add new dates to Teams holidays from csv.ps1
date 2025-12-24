<#
.SYNOPSIS
    Bulk imports holidays to Microsoft Teams from a CSV file.

.DESCRIPTION
    This script reads holiday data from a CSV file and creates multiple holiday schedules
    in Microsoft Teams for use with Auto Attendants and Call Queues. It's designed for
    bulk holiday management.
    
    CSV Format Required:
    - Name: Holiday name
    - Description: Holiday description
    - Start: Start date (any parseable date format)
    - End: End date (any parseable date format)
    
    The script:
    - Connects to Microsoft Teams
    - Reads holidays from CSV
    - Creates a schedule for each holiday
    - Sets busy status for each schedule
    
.NOTES
    File Name      : Add new dates to Teams holidays from csv.ps1
    Author         : SLYNET AG
    Prerequisite   : MicrosoftTeams PowerShell module, Teams admin rights
    Version        : 1.0
    
    Configuration:
    - CSV Path: C:\Users\shu.SLYOFFICE\Cloud\OneDrive - SLYNET AG\Dokumente\Holidays.csv
      (modify $holiday import path as needed)
    - Time Zone: Central Standard Time
    
.EXAMPLE
    .\Add new dates to Teams holidays from csv.ps1
    
    Imports all holidays from the configured CSV file.

.LINK
    https://docs.microsoft.com/en-us/powershell/module/skype/new-csonlineschedule
#>

#Requires -Modules MicrosoftTeams

# Uncomment to install module if needed
# Install-Module -Name MicrosoftTeams -Force

# Connect to Microsoft Teams
Connect-MicrosoftTeams

# Uncomment to retrieve existing schedules
# $HolidayID = Get-CsOnlineSchedule

# Import holidays from CSV
$holiday = Import-Csv -Path "C:\Users\shu.SLYOFFICE\Cloud\OneDrive - SLYNET AG\Dokumente\Holidays.csv"

# Process each holiday
$holiday | ForEach-Object {
    $start = Get-Date $_.Start -Format yyyy-MM-dd
    $end = Get-Date $_.End -Format yyyy-MM-dd
    $name = $_.Name
    $description = $_.Description

    # Create holiday schedule
    $holiday = New-CsOnlineSchedule -Name $name -Description $description -TimeZone "Central Standard Time" -HolidayOrCustom "Holiday" -StartDate $start -EndDate $end

    # Set busy status
    Set-CsOnlineSchedule -Identity $holiday.Identity -BusyStatus "Busy"
}
