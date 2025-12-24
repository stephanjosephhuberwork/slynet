# KrbtgtRotation

## Overview
This project contains a robust PowerShell script (`New-KrbtgtKeys.ps1`) designed to safely rotate the `krbtgt` account password and keys in an Active Directory environment. This is a critical security operation to prevent Golden Ticket attacks.

## Features
- **Three Operation Modes**:
    1.  **Informational Mode**: Analyzes the environment and checks for potential issues without making changes.
    2.  **Simulation Mode**: Performs analysis and triggers a single-object replication of the `krbtgt` object to estimate replication time and impact.
    3.  **Reset Mode**: Resets the `krbtgt` key on the PDC Emulator and triggers immediate replication to all writable Domain Controllers.
- **Pre-flight Checks**: Validates prerequisites such as AD/GroupPolicy modules, RPC connectivity (`rpcping`), and domain functional level.
- **Safety Mechanisms**:
    - Verifies password complexity.
    - Checks Kerberos policy (MaxTicketAge, MaxClockSkew) to warn about potential authentication issues if keys are rotated too frequently.
    - Validates synchronization of the new key across all DCs after reset.
- **Detailed Logging**: Generates a log file for every execution.

## Files
- **New-KrbtgtKeys.ps1**: The main script (v1.7).

## Usage
Run the script and follow the interactive menu to select the desired mode.
```powershell
.\New-KrbtgtKeys.ps1
```
**Recommendation**: Run Mode 1 first, then Mode 2, and finally Mode 3.

## Requirements
- Active Directory PowerShell module
- Group Policy PowerShell module
- `rpcping.exe` and `repadmin.exe` available in the system path
- Domain Admin privileges
