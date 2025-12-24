$LogFile = "$PSScriptRoot\AutoSync.log"
$RepoPath = "$PSScriptRoot"
$GitPath = "C:\Users\shu\AppData\Local\Programs\Git\cmd\git.exe"

Function Write-Log {
    Param ([string]$Message)
    $TimeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $LogFile -Value "$TimeStamp - $Message"
}

Write-Log "Starting Auto-Sync..."

Set-Location -Path $RepoPath

# Check if there are changes
$Status = & $GitPath status --porcelain
if ($Status) {
    Write-Log "Changes detected. Syncing..."
    
    & $GitPath add . 2>&1 | Out-String | ForEach-Object { Write-Log $_ }
    & $GitPath commit -m "Auto-sync $(Get-Date -Format 'yyyy-MM-dd HH:mm')" 2>&1 | Out-String | ForEach-Object { Write-Log $_ }
    & $GitPath push origin main 2>&1 | Out-String | ForEach-Object { Write-Log $_ }
    
    Write-Log "Sync completed."
} else {
    Write-Log "No changes detected."
}
