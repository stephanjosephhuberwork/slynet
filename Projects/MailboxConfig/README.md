# MailboxConfig

## Overview
This project contains a utility script to standardize the regional configuration of Exchange Online mailboxes.

## Features
- **Language/Locale Standardization**: Sets the regional configuration for all `UserMailbox` recipients to `de-ch` (German - Switzerland).
- **Bulk Operation**: Retrieves all user mailboxes and applies the setting in one go.

## Files
- **Mailboxen umstellen auf de-ch.ps1**: The script that connects to Exchange Online and applies the configuration.

## Usage
The script requires the `ExchangeOnlineManagement` module.
```powershell
.\Mailboxen umstellen auf de-ch.ps1
```
It will connect to Exchange Online (prompting for credentials if needed) and update the settings.

