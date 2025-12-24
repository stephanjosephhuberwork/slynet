# WindowsUpdateHelpers

## Overview
This project contains utilities to assist with Windows Update processes, particularly for upgrading to Windows 11 on hardware that doesn't meet official requirements.

## Features
- **TPM Bypass**: Skips TPM 2.0 requirement check
- **CPU Compatibility Bypass**: Allows installation on unsupported CPUs
- **Dynamic Update Support**: Works with Windows Update and mounted ISOs
- **Toggle Installation**: Single script to install or remove the bypass
- **No Media Patching**: Doesn't modify installation media
- **Auto-Elevation**: Automatically requests administrator rights

## Files
- **Skip_TPM_Check_on_Dynamic_Update.cmd**: Hybrid CMD/PowerShell script for bypassing Windows 11 hardware checks (v10)

## How It Works
The script uses **Image File Execution Options (IFEO)** to intercept the Windows Setup process:

1. Creates a debugger entry for `SetupHost.exe`
2. Copies itself to `%Public%\get11.cmd`
3. When Windows Update runs, the script intercepts setup
4. Injects compatibility bypass parameters:
   - `/Product Server` (bypasses client checks)
   - `/Compat IgnoreWarning`
   - Registry keys for TPM/CPU bypass

## Usage

### Install the Bypass
```cmd
Skip_TPM_Check_on_Dynamic_Update.cmd install
```
Or simply double-click the script (toggles install/remove).

### Remove the Bypass
```cmd
Skip_TPM_Check_on_Dynamic_Update.cmd remove
```
Or double-click again to toggle off.

### Check Status
Double-click without arguments to see current status and toggle.

## Visual Feedback
The script provides color-coded output:
- **Green "INSTALLED"**: Bypass is active
- **Red "REMOVED"**: Bypass is inactive

## Requirements
- Windows 10 (for upgrading to Windows 11)
- Administrator rights (script auto-elevates)

## Important Warnings

⚠️ **Use at Your Own Risk**
- Bypassing hardware requirements may lead to unsupported configurations
- Microsoft may not provide support for systems that don't meet requirements
- Some Windows 11 features may not work properly on unsupported hardware
- Security features like Secure Boot and TPM-based encryption may be unavailable

## Registry Modifications
The script modifies:
```
HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\SetupHost.exe
HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate
HKLM\SYSTEM\Setup\MoSetup
```

## Troubleshooting

**Windows Update Stuck?**
- Use `windows_update_refresh.bat` (if available)
- Restart Windows Update service

**Beta/Dev Channel?**
- May require `OfflineInsiderEnroll` tool

**Already Patched Media?**
- Script automatically detects and skips patching

## Credits
- Original Author: **AveYo**
- Source: [MediaCreationTool.bat](https://github.com/AveYo/MediaCreationTool.bat)
- Adapted by: SLYNET AG

## Version History
- **v10** (2022.10.02): Rebased on CMD due to Windows Defender issues
- **v9**: Previous PowerShell-based version
- **v1-v8**: Earlier iterations

## Technical Details
- Hybrid CMD/PowerShell script
- Uses IFEO (Image File Execution Options) for process interception
- Includes native shell elevation by AveYo
- XP+ compatible color macros
