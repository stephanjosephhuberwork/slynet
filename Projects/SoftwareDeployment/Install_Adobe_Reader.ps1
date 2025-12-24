$msi = "AcroRead.msi"
$msp = "AcroRead.msp"
$msiexec = "msiexec.exe"
$adobe = "Adobe Reader DC"
$adobekey = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | Where-Object {$_.DisplayName -like "$adobe*"} | Select-Object -First 1
$adobepath = $adobekey.InstallLocation

Start-Process -FilePath $msiexec -ArgumentList "/i", "`"$adobepath\$msi`"", "/qn" -Wait
Start-Process -FilePath $msiexec -ArgumentList "/p", "`"$adobepath\$msp`"", "/qn" -Wait