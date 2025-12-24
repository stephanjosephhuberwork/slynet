# Fenstersorter

## 📋 Overview
Fenstersorter is a powerful window management automation tool that sets up your perfect workspace automatically. It detects your environment (home/office/mobile), launches your essential applications, and positions all windows exactly where you want them.

## ✨ Features
- **🎯 Environment Detection**: Automatically detects if you are at home, in the office, or mobile based on monitor count
- **🚀 Prioritized App Launch**: Starts configured applications in a specific order (e.g. slowest first)
- **📐 Window Positioning**: Moves and resizes windows to exact coordinates across multiple monitors
- **🔄 Robustness**: Process-based window search with retries for reliability
- **⚡ Autostart**: Optional Windows Task Scheduler integration for automatic startup at login
- **💾 Easy Configuration**: Capture your current setup and save it as a configuration
- **🛡️ Strict Validation Loop (V3.5)**: Continuously checks window positions until perfection (max 5 min)
- **🔎 Secondary Window Support (V3.5)**: Accurately finds and positions sub-windows like Outlook Reminders
- **🧠 Self-Learning (V3.0)**: Machine learning that improves over time
- **📊 Metrics Tracking (V3.0)**: Tracks success rates and load times
- **🤖 Auto-Optimization (V3.0)**: Automatically adjusts configuration for best performance

## 📁 Files

### Main Scripts
- **`StartMyDay.ps1`**: Main script that launches apps and positions windows
- **`Setup-Autostart.ps1`**: Configures Windows Task Scheduler for automatic startup at login

### Configuration Tools
- **`Export-WindowInventory-Simple.ps1`**: Captures current window positions (simplified, robust version)
- **`Update-StartupConfig.ps1`**: Transfers captured windows to the productive configuration
- **`Validate-WindowPositions.ps1`** **(V3.0)**: Validates window positions and auto-corrects deviations
- **`Track-StartMetrics.ps1`** **(V3.0)**: Records success metrics for machine learning
- **`Interactive-Config-Update.ps1`**: **(NEW)** Interactively compares current windows with config and lets you choose changes individually.
- **`Optimize-StartConfig.ps1`** **(V3.0)**: Analyzes metrics and automatically optimizes configuration

### Configuration Files
- **`windowconfig.json`**: Productive configuration with apps and window positions for each environment
- **`windowinventory.json`**: Temporary snapshot of current window positions
- **`success_metrics.json`** **(V3.0)**: Historical metrics for machine learning (auto-generated)

### Modules
- **`Modules/EnvDetection/EnvDetection.psm1`**: Environment detection module (4 monitors = office, 2 = home, 1 = mobile)

## 🚀 Quick Start

### 1️⃣ First Time Setup - Capture Your Ideal Workspace

1. **Arrange your windows** exactly as you want them at startup
2. **Close apps** you don't want to auto-start (e.g., Antigravity, system tools)
3. **Capture the configuration**:
   ```powershell
   .\Export-WindowInventory-Simple.ps1
   ```
4. **Transfer to productive config**:
   ```powershell
   .\Update-StartupConfig.ps1
   ```

### 2️⃣ Test the Configuration

```powershell
# Close all apps, then test the startup
.\StartMyDay.ps1
```

### 3️⃣ Enable Autostart (Optional)

```powershell
# Run as Administrator
.\Setup-Autostart.ps1
```

This creates a Windows Task Scheduler task that runs automatically at login.

## 📖 Detailed Usage

### StartMyDay.ps1 - Main Script

```powershell
# Automatic environment detection
.\StartMyDay.ps1

# Force specific environment
.\StartMyDay.ps1 -EnvType office

# Skip app launch, only re-position existing windows
.\StartMyDay.ps1 -SkipAppLaunch
```

**Note on Validation:** The script enters a "Strict Mode" at the end (Phase 3). It will repeatedly check (looping for up to 5 minutes) until **every** mandatory window is in its correct position. If a window is missing or misplaced, it waits and retries.

### Export-WindowInventory-Simple.ps1 - Capture Current Setup

```powershell
# Capture current windows for the detected environment
.\Export-WindowInventory-Simple.ps1

# Capture for specific environment
.\Export-WindowInventory-Simple.ps1 -EnvType home

# Include windows without titles
.\Export-WindowInventory-Simple.ps1 -IncludeUntitled
```

### Update-StartupConfig.ps1 - Update Configuration

```powershell
# Transfer captured windows to config
.\Update-StartupConfig.ps1

# For different environment
.\Update-StartupConfig.ps1 -EnvType home
```

### Setup-Autostart.ps1 - Autostart Management

```powershell
# Enable autostart (requires Administrator)
.\Setup-Autostart.ps1

# Disable/Remove autostart
.\Setup-Autostart.ps1 -Uninstall

# Test the scheduled task
Get-ScheduledTask "Fenstersorter - StartMyDay" | Start-ScheduledTask
```

## ⚙️ Configuration

### windowconfig.json Structure

```json
{
  "Apps": [
    "outlook /select outlook:calendar", // Priority 1
    "C:\\Program Files (x86)\\SelectLineSQL\\AuftragCHSQL.exe", // Priority 2
    "msteams:",
    "msedge"
  ],
  "office": {
    "Outlook": {
      "X": 100, "Y": 100, "Width": 1200, "Height": 900, "MonitorIndex": 0
    },
    "OutlookReminder": {
        "X": 500, "Y": 500, "Width": 800, "Height": 300,
        "TitleMatch": "*Erinnerung*",  // Matches by title pattern
        "Optional": true  // Won't block validation if missing
    }
  },
  "home": {},
  "mobile": {}
}
```

### Key Configuration Options

*   **Priority Launch Order**: The order of apps in the `Apps` list matters. Put heavy apps or apps that spawn secondary windows (like Outlook) first.
*   **Optional Windows**: Add `"Optional": true` to a window definition. If this window is missing, the script will **not** wait for it (no timeout) and simply ignore it.
*   **Title Matching**: Use `TitleMatch` with wildcards (e.g. `*Reminder*`) to target specific windows of a process that might not be the main window.

### Environment Detection

Based on monitor count:
- **4 monitors** → `office`
- **2 monitors** → `home`
- **1 monitor** → `mobile`

You can customize this in `Modules/EnvDetection/EnvDetection.psm1`.

## 🔧 Customization

### Add New Application

1. Add to the `Apps` array in `windowconfig.json`:
   ```json
   "Apps": [
     "outlook", 
     "mynewapp",
     "explorer shell:AppsFolder\\AppID!App" // For Store/UWP apps
   ]
   ```
   
   *Example for M365 Copilot:*
   `"explorer shell:AppsFolder\Microsoft.MicrosoftOfficeHub_8wekyb3d8bbwe!Microsoft.MicrosoftOfficeHub"`

2. If needed, add to the process mapping in `StartMyDay.ps1`:
   ```powershell
   $processMap = @{
       "MyNewApp" = "actualprocesname"
   }
   ```

### Adjust Startup Timing

Edit parameters in `StartMyDay.ps1`:
- `InitialDelaySec`: Startup delay (default: 10)
- `AppReadyTimeout`: Max wait time for apps (default: 120s)
- `TargetReadyPercent`: Percentage of ready apps to trigger positioning (default: 0.8)
- `FindWindowMaxAttempts`: How many times to search for a window (default: 3)

## 🛠️ Troubleshooting

### Apps not starting?
- Check if the command in `windowconfig.json` is correct
- Try starting the app manually first
- Check the error messages in the console

### Script loops forever / Timeout?
- The validation loop runs for max 5 minutes.
- If it times out, one of your non-optional windows is likely missing or stuck.
- Check `Logs\StartMyDay_ErrorLog.txt` for details.
- Mark less critical windows as `"Optional": true` in `windowconfig.json`.

### Windows not positioned correctly?
- Increase `PostLaunchWaitSec` to give apps more time to fully load
- Some apps need to be started before positions can be applied
- Use `-SkipAppLaunch` to test positioning on already-running apps

### Autostart not working?
- Make sure you ran `Setup-Autostart.ps1` as Administrator
- Check Task Scheduler: `taskschd.msc`
- Look for task "Fenstersorter - StartMyDay"

## 📝 Workflow Example

**Daily workflow:**
1. Login to Windows → Task Scheduler automatically runs `StartMyDay.ps1`
2. Apps launch in defined priority order (Outlook -> SelectLine -> Teams...)
3. Script monitors applications and begins positioning once they are ready.
4. **Strict Control Phase**: The script continuously checks for up to 5 minutes until all windows are perfect.
5. Your workspace is ready! ✨

**Updating configuration:**
1. Arrange windows as desired
2. Run `.\Export-WindowInventory-Simple.ps1`
3. Run `.\Update-StartupConfig.ps1`
4. Next login will use the new configuration

## 🤝 Contributing

Created by: SHU/Antigravity  
Date: 2025-12-18

Feel free to customize and extend for your needs!

