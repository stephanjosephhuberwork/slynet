# ServerConfiguration (MT-Installer)

## Overview
This project contains a comprehensive PowerShell script (`configure.ps1`) used for the automated deployment and configuration of Windows PCs and Servers. It is designed to be run from a USB stick ("MT-Support") or a network location during the provisioning process.

## Features
- **Automated Setup**: Configures Windows settings, creates users, and sets up the environment.
- **Customer Customization**: Applies specific configurations (domain join, software, wallpapers, shortcuts) based on a Customer ID (e.g., for "Elfab", "Proaxia", "Gemeinde Berikon").
- **Software Installation**: Installs standard software via Chocolatey (Adobe Reader, Notepad++, Teams) and custom installers (Office 365, HP Support Assistant).
- **System Debloating**: Removes unwanted Windows Store apps (Candy Crush, Xbox, etc.).
- **Asset Management**: Connects to a REST API (`office.mastertools.info`) to register the device and update asset information.
- **Hardware Logging**: Logs detailed hardware specs (CPU, GPU, RAM, Serial, BIOS) to a log file.
- **Windows Configuration**:
    - Sets Language and Timezone (Swiss German/English).
    - Configures Firewall and RDP access.
    - Adjusts Privacy settings and Explorer preferences.

## Files
- **configure.ps1**: The main configuration script.

## Usage
The script is typically executed as part of an unattended installation or manually by a technician on a new machine. It prompts for a Customer ID to trigger specific workflows.

