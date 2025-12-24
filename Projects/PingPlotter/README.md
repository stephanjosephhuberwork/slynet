# PingPlotter

## Overview
A simple, continuous network connectivity logger.

## Features
- **Continuous Monitoring**: Pings a target host every second.
- **Logging**: Writes timestamped results (Success/Failure, Response Time) to a log file (`C:\logs\ping_log_with_timestamp.txt`) and the console.
- **Simple**: Minimalist implementation for quick network troubleshooting.

## Files
- **SimplePingPlotter.ps1**: The script. Currently hardcoded to ping `sly-db001`.

## Usage
Edit the `$target` variable in the script if needed, then run:
```powershell
.\SimplePingPlotter.ps1
```

