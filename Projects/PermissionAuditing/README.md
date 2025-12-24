# PermissionAuditing

## Overview
This project contains a PowerShell tool to audit and verify effective access rights for users or groups on specific file system paths.

## Features
- **Effective Access Calculation**: Determines the actual rights a user has, considering both Allow and Deny rules.
- **ACL Inspection**: Lists explicitly defined Access Control List (ACL) entries for the target identity.
- **Troubleshooting**: Useful for diagnosing "Access Denied" issues or verifying security configurations.

## Files
- **Benutzerberechtigungscheck.ps1**: The main script. It takes a folder path and a user/group name as parameters.

## Usage
```powershell
.\Benutzerberechtigungscheck.ps1 -FolderPath "C:\Data\ProjectX" -UserOrGroup "DOMAIN\UserA"
```

