# ServerAssessment

## Overview
This project contains tools for evaluating server performance and resource utilization.

## Features
- **Performance Scoring**: Calculates a performance score (1-4) for CPU, RAM, and Commit (Virtual Memory) usage.
- **Qualitative Assessment**: Provides a human-readable rating of the server's health (e.g., "Underutilized", "Average", "High Load", "Overloaded").
- **Detailed Metrics**: Reports exact usage percentages and available resources.

## Files
- **Auslastungsbewertung_Server.ps1**: The main script that gathers WMI/CIM data and generates the report.
- **Speicherbedarf Server.ps1**: (Likely) A related script for analyzing storage or memory requirements.

## Usage
```powershell
.\Auslastungsbewertung_Server.ps1
```
The script outputs a text-based report to the console.
```
