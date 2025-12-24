# ManicTime Export

## Overview
This project automates the export of tracking data from ManicTime to CSV files. It is designed to run daily to archive computer usage, application usage, and document history.

## Features
- **Automated Export**: Uses the ManicTime CLI (`Mtc.exe`) to export data.
- **Data Types**: Exports three categories of data:
    - Computer Usage (`ManicTime/ComputerUsage`)
    - Applications (`ManicTime/Applications`)
    - Documents (`ManicTime/Documents`)
- **Date-Based Filenames**: Exports data for the current day with filenames containing the date (YYYY-MM-DD).
- **OneDrive Integration**: Saves the exported CSV files directly to a OneDrive folder (`C:\Users\shu\OneDrive - SLYNET AG\ManicTimeExport`).

## Files
- **Export_Manic_Time.bat**: The main batch script that calculates the date and executes the export commands.
- **Export_Manic_Time.vbs**: A VBScript wrapper (likely to run the batch file silently or with specific context).

## Usage
The script is typically scheduled to run automatically (e.g., via Task Scheduler) but can be run manually:
```cmd
Export_Manic_Time.bat
```
