<#
.SYNOPSIS
    Enumerates all visible windows and displays their positions and dimensions.

.DESCRIPTION
    This script uses Windows API calls to enumerate all visible windows on the system
    and retrieve their position, size, and monitor assignment. It's useful for:
    - Documenting window layouts
    - Troubleshooting multi-monitor setups
    - Creating window management automation
    - Debugging display issues
    
    The script:
    - Uses P/Invoke to call Win32 API functions
    - Enumerates all visible windows
    - Retrieves window rectangles (position and size)
    - Determines which monitor each window is on
    - Displays formatted output
    
.NOTES
    File Name      : Fensterpositionen.ps1
    Author         : SLYNET AG
    Prerequisite   : PowerShell 5.1+, Windows OS
    Version        : 1.0
    
    Related: See also the "Fenstersorter" project for automated window positioning.
    
.EXAMPLE
    .\Fensterpositionen.ps1
    
    Lists all visible windows with their coordinates, dimensions, and monitor assignments.

.OUTPUTS
    Console output showing:
    - Window title
    - Coordinates (Left, Top, Right, Bottom)
    - Size (Width, Height)
    - Monitor device name

.LINK
    https://docs.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-enumwindows
#>

# Define Win32 API functions via P/Invoke
Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    public class Win32 {
        [DllImport("user32.dll")]
        public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
        [DllImport("user32.dll")]
        public static extern bool EnumWindows(EnumWindowsProc enumProc, IntPtr lParam);
        [DllImport("user32.dll")]
        public static extern int GetWindowText(IntPtr hWnd, System.Text.StringBuilder lpString, int nMaxCount);
        [DllImport("user32.dll")]
        public static extern bool IsWindowVisible(IntPtr hWnd);
        public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    }
    public struct RECT {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }
"@

Add-Type -AssemblyName System.Windows.Forms

function Get-WindowInfo {
    <#
    .SYNOPSIS
        Retrieves information about all visible windows.
    
    .DESCRIPTION
        Enumerates windows using Win32 API and collects position/size data.
    
    .OUTPUTS
        Array of PSCustomObjects with window information
    #>
    $windows = @()
    
    $enumWindows = [Win32+EnumWindowsProc] {
        param($hWnd, $lParam)
        
        $isVisible = [Win32]::IsWindowVisible($hWnd)
        if ($isVisible) {
            $rect = New-Object RECT
            if ([Win32]::GetWindowRect($hWnd, [ref]$rect)) {
                $title = New-Object System.Text.StringBuilder 256
                [Win32]::GetWindowText($hWnd, $title, 256)
                
                $window = [PSCustomObject]@{
                    Handle = $hWnd
                    Title  = $title.ToString()
                    Left   = $rect.Left
                    Top    = $rect.Top
                    Right  = $rect.Right
                    Bottom = $rect.Bottom
                    Width  = $rect.Right - $rect.Left
                    Height = $rect.Bottom - $rect.Top
                }
                
                $script:windows += $window
            }
            else {
                Write-Host "Fehler beim Abrufen des Fensterrands für Handle: $hWnd"
            }
        }
        
        return $true
    }
    
    [void][Win32]::EnumWindows($enumWindows, [IntPtr]::Zero)
    
    return $windows
}

function Main {
    <#
    .SYNOPSIS
        Main entry point - retrieves and displays window information.
    #>
    $allWindows = Get-WindowInfo

    foreach ($window in $allWindows) {
        $monitor = [System.Windows.Forms.Screen]::FromHandle($window.Handle)
        
        Write-Host "Fenstertitel: $($window.Title)"
        Write-Host "Koordinaten: Links=$($window.Left), Oben=$($window.Top), Rechts=$($window.Right), Unten=$($window.Bottom)"
        Write-Host "Größe: Breite=$($window.Width), Höhe=$($window.Height)"
        Write-Host "Monitor: $($monitor.DeviceName)"
        Write-Host "------------------------"
    }
}

# Execute main function
Main
