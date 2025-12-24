<#
.SYNOPSIS
    Adds a single holiday to Microsoft Teams schedules.

.DESCRIPTION
    This script creates a new holiday schedule in Microsoft Teams for use with Auto Attendants
    and Call Queues. It defines a single holiday with a name, start date, and end date.
    
    The script:
    - Installs the MicrosoftTeams module if needed
    - Connects to Microsoft Teams
    - Creates a new holiday schedule
    - Sets the schedule as a holiday type
    
.NOTES
    File Name      : Add new dates to Teams holidays.ps1
    Author         : SLYNET AG
    Prerequisite   : MicrosoftTeams PowerShell module, Teams admin rights
    Version        : 1.0
    
    Configuration:
    - Holiday Name: Testfeiertag (modify $holidayName variable)
    - Date: 2023-05-21 (modify $startDate and $endDate variables)
    
.EXAMPLE
    .\Add new dates to Teams holidays.ps1
    
    Creates a test holiday on May 21, 2023.

.LINK
    https://docs.microsoft.com/en-us/powershell/module/skype/new-csonlineschedule
#>

#Requires -Modules MicrosoftTeams

# Install MicrosoftTeams module if needed
Install-Module -Name MicrosoftTeams -Force -ErrorAction SilentlyContinue

# Configuration
$holidayName = "Testfeiertag"
$startDate = "2023-05-21T00:00:00"
$endDate = "2023-05-21T00:00:00"

# Connect to Microsoft Teams
Connect-MicrosoftTeams

# Create holiday schedule
$holiday = New-CsOnlineSchedule -Name $holidayName -HolidayOrCustom "Holiday" -StartDate $startDate -EndDate $endDate

# Set as holiday type
Set-CsOnlineSchedule -Identity $holiday.Identity -HolidayOrCustom "Holiday"