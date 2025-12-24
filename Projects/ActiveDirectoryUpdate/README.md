# ActiveDirectoryUpdate

## Overview
This project provides a comprehensive solution for synchronizing Active Directory users with data exported from Navision (via CSV). It handles the entire lifecycle of user provisioning, updates, and decommissioning.

## Features
- **User Synchronization**: Creates and updates AD users based on Navision CSV exports.
- **Licensing Management**: Automatically assigns Microsoft 365 licenses (Business Premium, EOP1, UserOnly) based on group memberships.
- **Group Management**: Manages memberships for security and distribution groups based on office location and user role.
- **User Decommissioning**: Handles disabled users, removes licenses, and archives user data after a retention period (90 days).
- **Reporting**: Generates detailed logs and difference reports (CSV) to track changes and potential issues.
- **Safety Checks**: Includes validation for mandatory attributes and prevents accidental mass deletions or incorrect updates.

## Key Script
- **Update-ActiveDirectory_with_CSV_latest.ps1**: The main script that performs the synchronization. It connects to Active Directory, Exchange Online, and Microsoft Graph to manage users and licenses.

## Usage
The script is designed to be run as a scheduled task or manually by an administrator. It requires:
- A CSV export from Navision in a specific format.
- Active Directory module.
- Exchange Online Management module.
- Microsoft Graph module.
- Appropriate permissions to read/write to AD and M365.

## Configuration
Key variables such as `WorkDir`, `CSVchangePath`, and target OUs are defined at the beginning of the script. Ensure these match your environment before running.

