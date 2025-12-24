Add-Type -AssemblyName System.Windows.Forms
$screens = [System.Windows.Forms.Screen]::AllScreens
Write-Host "Monitor Count: $($screens.Count)"
$screens | ForEach-Object {
    Write-Host "$($_.DeviceName): $($_.Bounds.Width)x$($_.Bounds.Height) at $($_.Bounds.X),$($_.Bounds.Y)"
}
