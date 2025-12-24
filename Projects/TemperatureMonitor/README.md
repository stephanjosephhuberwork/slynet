# TemperatureMonitor

## Overview
This project contains scripts for monitoring system temperatures via WMI. It's useful for alerting when CPU temperatures exceed safe thresholds.

## Features
- **WMI Temperature Monitoring**: Queries thermal zones via MSAcpi_ThermalZoneTemperature
- **Temperature Conversion**: Converts from Kelvin to Celsius
- **Threshold Alerting**: Outputs alert when temperature exceeds configured limit
- **Multiple Versions**: Three iterations showing script evolution

## Files
- **Temperatur_abfragen_3.ps1**: Latest version (v3.0) - includes function-based approach
- **Temperatur_abfragen_2.ps1**: Version 2
- **Temperatur_abfragen.ps1**: Original version

## Configuration
Default threshold: 30°C

To modify, edit the comparison in the script:
```powershell
if ($Temperature -gt "30") {  # Change "30" to desired threshold
```

## Usage
```powershell
.\Temperatur_abfragen_3.ps1
```

Output:
- No output if temperature is below threshold
- `max_cpu_temp_exceeded` if any thermal zone exceeds 30°C

## Use Cases
- Server monitoring scripts
- Automated health checks
- Integration with monitoring systems (PRTG, Zabbix, etc.)
- Pre-deployment hardware validation

## Requirements
- PowerShell 5.1+
- WMI access to `root/wmi` namespace
- System with ACPI thermal zone support

## Notes
- Not all systems expose thermal data via WMI
- Temperature readings may vary by hardware manufacturer
- Some systems may report multiple thermal zones
