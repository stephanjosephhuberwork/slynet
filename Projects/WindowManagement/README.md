# WindowManagement

## Overview
This project contains tools for analyzing and managing window positions in Windows. It's useful for multi-monitor setups and window layout documentation.

## Features
- **Window Enumeration**: Lists all visible windows on the system
- **Position Tracking**: Records exact coordinates (Left, Top, Right, Bottom)
- **Size Calculation**: Computes width and height for each window
- **Monitor Detection**: Identifies which monitor each window is displayed on
- **Win32 API Integration**: Uses P/Invoke for direct Windows API access

## Files
- **Fensterpositionen.ps1**: Window position enumeration and display script

## Technical Details
The script uses the following Win32 API functions:
- `EnumWindows`: Enumerates all top-level windows
- `GetWindowRect`: Retrieves window dimensions
- `GetWindowText`: Gets window title
- `IsWindowVisible`: Filters to visible windows only

## Usage
```powershell
.\Fensterpositionen.ps1
```

## Output Example
```
Fenstertitel: Visual Studio Code
Koordinaten: Links=100, Oben=50, Rechts=1820, Unten=1030
Größe: Breite=1720, Höhe=980
Monitor: \\.\DISPLAY1
------------------------
```

## Use Cases
- **Layout Documentation**: Record current window arrangements
- **Multi-Monitor Setup**: Verify window placement across monitors
- **Automation Planning**: Gather data for window management scripts
- **Troubleshooting**: Diagnose window positioning issues

## Related Projects
- **Fenstersorter**: Automated window positioning and management

## Requirements
- PowerShell 5.1+
- Windows OS
- System.Windows.Forms assembly

## Notes
- Only visible windows are enumerated
- Minimized windows may not be included
- Window handles are transient and change between sessions
