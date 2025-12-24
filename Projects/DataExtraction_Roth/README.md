# DataExtraction_Roth

## Overview
This project contains a script to extract employee data from the Roth Gerüste website (`rothgerueste.ch`).

## Features
- **Web Scraping**: Fetches the "Geschäftsleitung" page.
- **Data Extraction**: Parses JavaScript data blocks to find employee information (JSON format).
- **Export**: Exports the extracted data (Name, Position, Phone, Mobile, Email availability) to a CSV file (`C:\Temp\RothGerueste_Team.csv`).
- **Console Output**: Displays the found employees in a table format.

## Files
- **Mitarbeiter_Roth_extrahieren.ps1**: The main script for extraction.

## Usage
Run the script in PowerShell. It will automatically fetch the data and save the CSV.
```powershell
.\Mitarbeiter_Roth_extrahieren.ps1
```

