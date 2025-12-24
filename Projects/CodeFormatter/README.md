# CodeFormatter (File Downloader)

## Overview
Despite the name, this project currently contains a utility script for downloading files from a web server or file share to a local repository. The script name `ToBeautify.ps1` suggests it may be a candidate for code refactoring or formatting in the future.

## Files
- **ToBeautify.ps1**: A PowerShell script that accepts a web server path, an installer filename, and a local repository path. It recursively downloads files from the source to the destination.
- **ToBeautify.ps1.20230607_164857.pspp**: Likely a PowerShell Studio Project file associated with the script.

## Usage
The script takes three mandatory parameters:
- `$a_WebServerPath`: The source URL or path.
- `$b_InstallerFileName`: The name of the installer file (usage in script to be verified).
- `$c_LocalRepositoryPath`: The local destination directory.

