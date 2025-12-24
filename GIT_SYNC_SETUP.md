# Git Synchronization Setup

This folder is synchronized with GitHub: https://github.com/stephanjosephhuberwork/slynet

## Configuration Details

### 1. Git Repository
- **Remote Origin**: `https://github.com/stephanjosephhuberwork/slynet`
- **Branch**: `main`
- **Ignored Files**: `Archive/` folder is excluded via `.gitignore` due to large file sizes.

### 2. Automatic Synchronization
- **Script**: `AutoSync.ps1` (located in this folder).
    - Checks for changes every time it runs.
    - Automatically stages, commits, and pushes changes.
- **Schedule**: A Windows Scheduled Task named **"SlynetGitAutoSync"** runs this script **every 10 minutes**.
    - It runs in the background (hidden window).
    - Logs are written to `AutoSync.log`.

### 3. Manual Synchronization
You can manually sync at any time by:
1. Right-clicking `AutoSync.ps1` and selecting "Run with PowerShell".
2. Or opening a terminal and running `git add .`, `git commit -m "msg"`, `git push`.

## Troubleshooting
- If sync fails, check `AutoSync.log` in this folder.
- Large files (>100MB) can block GitHub uploads. Ensure they are added to `.gitignore`.
