# **********
# * Info's *
# **********

# Version: siehe Bezeichnung Dummy-Verzeichnis

# ***************
# * Entwicklung *
# *************** 

# Scriptausführung erlauben
# Set-ExecutionPolicy Unrestricted

# Variabeln manuell setzen
# $env:InstallDrive = "D:\"
# $env:InstallDrive = "E:\"
# $SWPfadUSB = "D:\MT-Support"
# $SWPfadUSB = "E:\MT-Support"

# Serie-Nummer des PCs. Testwert => 122543ab; Realer PC => PC18VNJV (Test)
# $SerialNr = "PC18VNJV"  

# Programmabbruch zu Testzwecken
# $Meldung = "Programmabbruch zu Testzwecken"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# [console]::beep(500,2000)
# Exit 

# ************************
# * Variabeln definieren *
# ************************ 

# Pfad zum Ablegen der LogDateien            
$LogPfad = "C:\Users\LocalAdmin\MT-Support\LogFiles"

# Pfad zum Ordner MT-Support auf dem USB-Stick
$SWPfadUSB = "$($env:InstallDrive)MT-Support"

# Pfad zum Ordner MT-Support auf Laufwerk C
$SWPfadLWC = "C:\Users\LocalAdmin\MT-Support"

# Kundennummer --> muss ein Integer-Wert sein! (bitte nicht ändern!)
$Customer = "000000"

# Namensschema: _ wird durch eine fortlaufende Zahl ersetzt. Die _ müssen zusammenhängend sein. => Grundschema: PC01; PC02 ... (bitte nicht ändern!)
$Schema = "PC__"

# Default-Passwort für LocalAdmin: wird wenn möglich weiter unten durch Firmen-Passwort ersetzt
$UserPassword = "Install-2020"

# Kundenname (bitte nicht ändern!)
$CustomerName = ""

# Url zur Datenbankabfrage (bitte nicht ändern!)
$APIUri = "https://office.mastertools.info/zAPI/api/ObjMan"

# User zur Datenbankabfrage (bitte nicht ändern!).
$User = "zAPIUser"

# Passwort zur Datenbankabfrage (bitte nicht ändern!)
$Pass = convertto-securestring "4fc297eb01!000-000d1c%c4f3*81f4f7a4ba6Hb822a05720ed3" -asplaintext -force

# Credentials für die Datenbankabfrage erstellen (bitte nicht ändern!)
$Credentials = new-object -typename System.Management.Automation.PSCredential -argumentlist $User,$pass

# Unerwünschte Apps entfernen
$unerwünschteApps = "Mixed","Mobilfunk","Netflix","Spotify","xbox","Xbox","3d","Asphalt8Airborne","CandyCrushSaga","DrawboardPDF","getstarted","Facebook","WindowsFeedbackHub","zunevideo","Finance","zunemusic","communicationsapps","People","News","messaging","Music","officehub","Skype","solitairecollection","Sport","sway","commsphone","windowsphone","Twitter","Weather","HolographicFirstRun","xboxapp","xboxIdentityprovider","Bubble","Candy","Witch","Saga","Crush","Disney","Xing","Spotify","Disney+","Xbox","Prime","TikTok","Instagram","Messenger"
$remove = $true 
            
# Datum generieren für Logfile        
$Datum = get-date -Format "dd.MM.yyyy" 

# **************
# * Funktionen *
# **************

# LogFile prüfen und erstellen falls nicht vorhanden            
if (!(Test-Path ("$LogPfad\LogFile_Installationen.txt")))            
    {            
    # Erstellen des LogFiles            
    $Logfile = (New-Item ("$LogPfad\LogFile_Installationen.txt") -ItemType File -Force).FullName            
                   
    # Überschrift für das LogFile            
    Add-Content $Logfile ("Die LogDatei fuer die MT-Installation wurde erstellt am $(get-date -Format "dddd dd. MMMM yyyy HH:mm:ss") Uhr`n").ToUpper()                   
            
    # Spaltenüberschrift generieren            
    $LogInhalt = "{0,-25}{1,-12}{2}" -f "Zeitstempel","Typ","Logtext"            
                   
    # Überschrift dem Logfile hinzufügen            
    Add-Content $Logfile $LogInhalt            
    }            
else            
    {            
    # Falls Logfile schon vorhanden, Datei in die Variabel $Logfile aufnehmen            
    $Logfile = (Get-Item ("$LogPfad\LogFile_Installationen.txt")).FullName            
            
    }            
            
# Funktion zum Erzeugen der einzelnen LogEinträge            
function write-LogRecord            
    {            
    param            
        (            
            [ValidateSet("INFO","WARNING","ERROR","DEBUG")]            
            [String]$Typ="INFO",            
            [ValidateNotNullOrEmpty()]            
            [String]$Text            
        )            
                    
    # Generieren des Zeitstempels für die einzelnen LogZeilen            
    $TimeStamp = get-date -Format "[dd.MM.yyyy HH:mm:ss]"            
                    
    # Inhalt entsprechend Formatieren und zusammensetzen            
    $LogInhalt = "{0,-25}{1,-12}{2}" -f $TimeStamp,$Typ,$Text            
            
    # Hinzufügen zum LogFile            
    Add-Content $Logfile $LogInhalt            
    }    
            
# Beispiel für Logeinträge mit allen Diensten als Info            
# Get-Service | % {write-LogRecord -Typ INFO -Text "Dienst $($_.Name) ist im Status $($_.Status)"}            
            
# Manuelles Beispiel für einen Logeintrag            
# write-LogRecord -Typ DEBUG "Hier wird ein Debug Aufruf protokolliert"            
            
# Weiteres Beispiel            
# write-LogRecord -Typ WARNING "Das ist eine sauber formatierte Warnung"

# Funktion zum Installieren von Schriftarten
Function Install-Font {
    <#
        .Synopsis
        Installs one or more fonts.
        .Parameter FontPath
        The path to the font to be installed or a directory containing fonts to install.
        .Parameter Recurse
        Searches for fonts to install recursively when a path to a directory is provided.
        .Notes
        There's no checking if a given font is already installed. This is problematic as an existing
        installation will trigger a GUI dialogue requesting confirmation to overwrite the installed
        font, breaking unattended and CLI-only scenarios.
    #>

    [CmdletBinding()]
    Param(
        [Parameter(Mandatory=$true)]
        [String]$FontPath,

        [Switch]$Recurse
    )

    $ErrorActionPreference = 'Stop'
    $ShellAppFontNamespace = 0x14

    if (Test-Path -Path $FontPath) {
        $FontItem = Get-Item -Path $FontPath
        if ($FontItem -is [IO.DirectoryInfo]) {
            if ($Recurse) {
                $Fonts = Get-ChildItem -Path $FontItem -Include ('*.fon','*.otf','*.ttc','*.ttf') -Recurse
            } else {
                $Fonts = Get-ChildItem -Path "$FontItem\*" -Include ('*.fon','*.otf','*.ttc','*.ttf')
            }

            if (!$Fonts) {
                throw ('Unable to locate any fonts in provided directory: {0}' -f $FontItem.FullName)
            }
        } elseif ($FontItem -is [IO.FileInfo]) {
            if ($FontItem.Extension -notin ('.fon','.otf','.ttc','.ttf')) {
                throw ('Provided file does not appear to be a valid font: {0}' -f $FontItem.FullName)
            }

            $Fonts = $FontItem
        } else {
            throw ('Expected directory or file but received: {0}' -f $FontItem.GetType().Name)
        }
    } else {
        throw ('Provided font path does not appear to be valid: {0}' -f $FontPath)
    }

    $ShellApp = New-Object -ComObject Shell.Application
    $FontsFolder = $ShellApp.NameSpace($ShellAppFontNamespace)
    foreach ($Font in $Fonts) {
        Write-Verbose -Message ('Installing font: {0}' -f $Font.BaseName)
        $FontsFolder.CopyHere($Font.FullName)
    }
}

# Funktion zum fixen Setzen des CD-ROM Laufwerksbuchstabens
function Set-CDROMDriveLetter {            
[cmdletbinding()]            
param(            
    [parameter(ValueFromPipeline=$true,ValueFromPipelineByPropertyName=$true)]            
    [string[]]$ComputerName = $env:COMPUTERNAME,            
    [parameter(Mandatory=$true)]            
    [string]$NewDriveLetter            
)            

begin {}            
process {            
    foreach($Computer in $COmputerName) {            
    $object = New-Object –TypeName PSObject –Prop(@{            
                'ComputerName'=$Computer.ToUpper();            
                'OldDriveLetter'= $null;            
                'NewDriveLetter'=$null;            
                'Status' = $null;            
               })            
    if(!(Test-Connection -ComputerName $Computer -Count 1 -ErrorAction 0)) {            
        Write-Verbose "$Computer is OFFLINE"            
        $object.Status = "OFFLINE"            
        $Object            
        Continue            
    }            
    try {            
        $cd = Get-WMIObject -Class Win32_CDROMDrive -ComputerName $Computer -ErrorAction Stop            
        $OldDriveLetter = $cd.drive            
        $cdvolume = Get-WmiObject -Class Win32_Volume -ComputerName $Computer -Filter "DriveLetter='$oldDriveLetter'" -ErrorAction Stop            
        Set-WmiInstance -InputObject $cdvolume -Arguments @{DriveLetter=$NewDriveLetter} -ErrorAction Stop | Out-Null            
        $Object.OldDriveLetter = $oldDriveLetter            
        $object.NewDriveLetter = $NewDriveLetter            
        $Object.Status = "Successful"            

    } catch {            
        Write-Verbose "Failed to Query WMI Class. $_"            
        $Object.Status = "Failed"            
        $Object            
        Continue;            
    }            

    $Object               

    }            
}            

end {}            

}  

# Funktion zum Downloaden von Sprachpaketen (-> https://serverfault.com/questions/1018220/how-do-i-install-an-app-from-windows-store-using-powershell)
# Benutzung (Beispiel): Download-AppxPackage "https://www.microsoft.com/p/dynamic-theme/9p6ct0slw589" "$ENV:USERPROFILE\MT-Support\Allgemein\appx"
# Code siehe App-Store Teil-URL, Suchbegriff "Deutsch Local Experience Pack", Aufruf im Browser "https://www.microsoft.com/en-in/store/apps/windows"
# Passendes Paket austesten (hohe Nummer zuerst) => add-appxpackage -path "C:\Users\LocalAdmin\MT-Support\Allgemein\appx\Microsoft.LanguageExperiencePackde-DE_xxxxx.xx.xx.0_neutral__8wekyb3d8bbwe.appx"
function Download-AppxPackage {
[CmdletBinding()]
param (
  [string]$Uri,
  [string]$Path = "."
)
   
  process {
    $Path = (Resolve-Path $Path).Path
    #Get Urls to download
    $WebResponse = Invoke-WebRequest -UseBasicParsing -Method 'POST' -Uri 'https://store.rg-adguard.net/api/GetFiles' -Body "type=url&url=$Uri&ring=Retail" -ContentType 'application/x-www-form-urlencoded'
    $LinksMatch = $WebResponse.Links | where {$_ -like '*.appx*'} | where {$_ -like '*_neutral_*' -or $_ -like "*_"+$env:PROCESSOR_ARCHITECTURE.Replace("AMD","X").Replace("IA","X")+"_*"} | Select-String -Pattern '(?<=a href=").+(?=" r)'
    $DownloadLinks = $LinksMatch.matches.value 

    function Resolve-NameConflict{
    #Accepts Path to a FILE and changes it so there are no name conflicts
    param(
    [string]$Path
    )
        $newPath = $Path
        if(Test-Path $Path){
            $i = 0;
            $item = (Get-Item $Path)
            while(Test-Path $newPath){
                $i += 1;
                $newPath = Join-Path $item.DirectoryName ($item.BaseName+"($i)"+$item.Extension)
            }
        }
        return $newPath
    }
    #Download Urls
    foreach($url in $DownloadLinks){
        $FileRequest = Invoke-WebRequest -Uri $url -UseBasicParsing #-Method Head
        $FileName = ($FileRequest.Headers["Content-Disposition"] | Select-String -Pattern  '(?<=filename=).+').matches.value
        $FilePath = Join-Path $Path $FileName; $FilePath = Resolve-NameConflict($FilePath)
        [System.IO.File]::WriteAllBytes($FilePath, $FileRequest.content)
        echo $FilePath
    }
  }
}

### in Entwicklung ###

# Ans Startmenü angepinnte Apps entfernen
function Pin-App {    param(
        [string]$appname,
        [switch]$unpin
    )
    try{
        if ($unpin.IsPresent){
            ((New-Object -Com Shell.Application).NameSpace('shell:::{4234d49b-0245-4df3-b780-3893943456e1}').Items() | ?{$_.Name -eq $appname}).Verbs() | ?{$_.Name.replace('&','') -match 'Von "Start" lösen|Unpin from Start'} | %{$_.DoIt()}
            return "App '$appname' unpinned from Start"
        }else{
            ((New-Object -Com Shell.Application).NameSpace('shell:::{4234d49b-0245-4df3-b780-3893943456e1}').Items() | ?{$_.Name -eq $appname}).Verbs() | ?{$_.Name.replace('&','') -match 'An "Start" anheften|Pin to Start'} | %{$_.DoIt()}
            return "App '$appname' pinned to Start"
        }
    }catch{
        Write-Error "Error Pinning/Unpinning App! (App-Name correct?)"
    }
}

# Pin-App "Tiktok" -unpin

### Ende in Entwicklung ###

# Toast Notification ausgeben
function toast($Meldung) 
{
    $ErrorActionPreference = "Stop"
    $notificationTitle = $Meldung
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > $null
    $template = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText01)
    $toastXml = [xml] $template.GetXml()
    $toastXml.GetElementsByTagName("text").AppendChild($toastXml.CreateTextNode($notificationTitle)) > $null
    $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
    $xml.LoadXml($toastXml.OuterXml)
    $toast = [Windows.UI.Notifications.ToastNotification]::new($xml)
    $toast.Tag = "Test1"
    $toast.Group = "Test2"
    $toast.ExpirationTime = [DateTimeOffset]::Now.AddSeconds(5)
    $notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("MT-Installer")
    $notifier.Show($toast);
}

# *********
# * Start *
# *********  

# Start der Protokollierung
$Meldung = "--> Start MT-Install <--"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Timeout vor dem Schliessen des Startmenüs
$Meldung = "1. Timeout: 5 Minuten"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 300

# Programmabbruch zu Testzwecken
$Meldung = "Programmabbruch zu Testzwecken"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
[console]::beep(500,2000)
Exit 

# Audio Mute
& "$SWPfadUSB\Allgemein\NirCmd\nircmdc.exe" mutesysvolume 1
$Meldung = "Audio mute"; toast($Meldung); Start-Sleep -Seconds 10

# Don't Sleep aktivieren
$Meldung = "Don't Sleep aktivieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& "$SWPfadUSB\Allgemein\Dont_Sleep\DontSleep_x64_p.exe" -bg -enable=1 -please_sleep_mode=0 

# Startmenü und Neuheiten-Fenster schliessen
$Meldung = "Startmenü und Neuheiten-Fenster schliessen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
taskkill /im StartMenuExperienceHost.exe /f
taskkill /im WhatsNew.Store.exe /f

# Kundennummer abfragen
& "$SWPfadUSB\Allgemein\NirCmd\nircmdc.exe" mutesysvolume 0
Start-Sleep -Seconds 2
[console]::beep(349.228,500)
[console]::beep(415.305,500)
[console]::beep(466.164,1000)
Start-Sleep -Seconds 2
& "$SWPfadUSB\Allgemein\NirCmd\nircmdc.exe" mutesysvolume 1
[void][System.Reflection.Assembly]::LoadWithPartialName('Microsoft.VisualBasic')
$Customer = [Microsoft.VisualBasic.Interaction]::InputBox("Bei vorhandenem EPM-Vertag Kundennummer eingeben, ansonsten gewünschten PC-Namen eintragen oder leer lassen (Default PC-Name wird belassen).", "Kundennummer")
$Meldung = "Abfrage Kundennummer"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10 

# Sprachausgabe Bestätigung
# $Meldung = "Sprachausgabe Bestätigung"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# Add-Type -AssemblyName System.speech
# $speak = New-Object System.Speech.Synthesis.SpeechSynthesizer
# $speak.Speak("Thank you for using the M T Installer. In 3 minutes the second part of the installation will start.")

# Verbindung zum WLAN herstellen
$Meldung = "WLAN verbinden"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
netsh wlan add profile filename="$($env:InstallDrive)WLAN-MT-Setup.xml"

# ***********************
# * Module installieren *
# ***********************

# NuGet Installieren
# $Meldung = "Installation Package Provider"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force

# Module installieren
# $Meldung = "Installation Module"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# install-module -Name BurntToast –Force
# Start-Sleep -Seconds 10
# Install-module -Name PSWindowsUpdate –Force

# ************
# * Diverses *
# ************

# Unterordner MT-Support/Allgemein kopieren
$Meldung = "Unterordner MT-Support/Allgemein kopieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Copy-Item -Path $SWPfadUSB\Allgemein -Destination "C:\Users\LocalAdmin\MT-Support" -Recurse -force 

# Benachrichtigungscenter offen halten
# $Meldung = "Benachrichtigungscenter offen halten"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# Set-ItemProperty -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell\Launcher" -Name "DisableLightDismiss" -Type DWord -Value 1# 

# Korrektur Uhrzeit
$Meldung = "Uhrzeit korrigieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& "$SWPfadLWC\Allgemein\Allzeit_Atomzeit\Atomzeit.exe" /leise

# Dateierweiterungen einblenden
$Meldung = "Dateierweiterungen einblenden"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "HideFileExt" -Type DWord -Value 0

# Features nicht über WSUS auf EPM verteilen
$Meldung = "Features nicht über WSUS auf EPM verteilen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
$RegKey ="HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\Servicing"
Set-ItemProperty -path $RegKey -name RepairContentServerSource -Type DWord -value 2

# ****************************
# * Zugriffsvorbereitung RDP *
# ****************************

# Windows Netzwerkprofil auf "privat" festlegen
$Meldung = "Netzwerkprofil setzen: privat"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Set-NetConnectionProfile -NetworkCategory Private

# Firewall-Regeln für Remote Desktop setzen
$Meldung = "Setzen Firewall-Regeln"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Enable-NetFirewallRule -DisplayGroup "Remote Desktop"

# Remote Desktop einschalten
$Meldung = "Freischalten Remote Desktop"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
(Get-WmiObject Win32_TerminalServiceSetting -Namespace root\cimv2\TerminalServices).SetAllowTsConnections(1,1)
(Get-WmiObject -Class "Win32_TSGeneralSetting" -Namespace root\cimv2\TerminalServices -Filter "TerminalName='RDP-tcp'").SetUserAuthenticationRequired(0)
Start-Sleep -Seconds 30

# BgInfo starten (!)
$Meldung = "BgInfo starten"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& "$SWPfadLWC\Allgemein\BgInfo\Bginfo.exe" "$SWPfadLWC\Allgemein\BgInfo\config.bgi" /timer:0 /nolicprompt

# BG-Info in Autostart kopieren
$Meldung = "BG-Info in Autostart kopieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Copy-Item -Path "$SWPfadLWC\Allgemein\BgInfo\start.bat" -Destination "C:\Users\LocalAdmin\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup" -Recurse -force

# ***************
# * Sprachpaket *
# ***************

# Deutsches Sprachpaket installieren
$Meldung = "Deutsches Sprachpaket installieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
add-appxpackage -path "C:\Users\LocalAdmin\MT-Support\Allgemein\appx\Microsoft.LanguageExperiencePackde-DE_22000.9.14.0_neutral__8wekyb3d8bbwe.Appx" 

# Sprache und Zeitzone umstellen für Schweiz
$Meldung = "Sprache und Zeitzone umstellen für Schweiz"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& C:\Windows\System32\control.exe "intl.cpl,,/f:`"C:\Users\LocalAdmin\MT-Support\Allgemein\appx\CHRegion.xml`""
Set-WinSystemLocale -SystemLocale de-CH
Set-WinHomeLocation -GeoId 223
Set-WinUserLanguageList -LanguageList (New-WinUserLanguageList -Language de-CH) -Force
& tzutil /s "W. Europe Standard Time"
Set-Culture de-CH

# ******************
# * Windows-Update *
# ******************

# Windows Update Service ausschalten
# $Meldung = "Windows Update Service ausschalten"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# sc.exe stop wuauserv

# Installation MSU-Pakete
# $Meldung = "Installation MSU-Pakete"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# 
# Start-Process -FilePath "C:\Windows\System32\wusa.exe" -ArgumentList "$SWPfadLWC\Allgemein\Funktionsupdates\windows10.0-kb4562830-x64_816fd030691161bfc9f892f0e9e1259e23a56c82.msu /quiet /norestart" -Wait
# Start-Sleep -Seconds 120

# WSUS Offline Update aktualisieren
# $Meldung = "WSUS Offline Update aktualisieren (bitte Geduld!)"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# 
# & "$SWPfadLWC\Allgemein\wsusoffline\cmd\DownloadUpdates.cmd" w100-x64 glb /includedotnet /verify /exitonerror

# WSUS Offline Updates installieren
# $Meldung = "WSUS Offline Update installieren (bitte Geduld!)"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# 
# & "$SWPfadLWC\Allgemein\wsusoffline\client\cmd\DoUpdate.cmd" /verify /updatercerts /updatecpp /updatedx /instmssl /updatetsc /instdotnet4

# ********************************
# * Protokollierung Rechnerdaten *
# ********************************

# Automatisch generierten Computernamen protokollieren
$ComputerName = $env:computername
$Meldung = "Initialcomputername: $ComputerName"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Automatisch zugewiesene IP-Adresse protokollieren
$PrivateIP = (gwmi Win32_NetworkAdapterConfiguration | ? { $_.IPAddress -ne $null }).ipaddress
$Meldung = "IP-Adressen: $PrivateIP"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Hersteller des PC protokollieren
$System = Get-CimInstance CIM_ComputerSystem
$Meldung = "Hersteller: $($System.Manufacturer)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Modell des PC protokollieren
$System = Get-CimInstance CIM_ComputerSystem
$Meldung = "Modell: $($System.Model)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# CPU des PC protokollieren
$CPU = Get-CimInstance CIM_Processor
$Meldung = "CPU: $($CPU.Name)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# GPU des PC protokollieren
$GPU = Get-CimInstance CIM_VideoController
$Meldung = "GPU: $($GPU.Name)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Harddisk des PC protokollieren
$HDD1 = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID = 'C:'"
$Meldung = "HDD1 Grösse: "  + "{0:N2}" -f ($hdd1.Size/1GB) + " GB - " + "{0:P2}" -f ($hdd1.FreeSpace/$hdd1.Size) + " Frei (" + "{0:N2}" -f ($hdd1.FreeSpace/1GB) + " GB)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# RAM des PC protokollieren
$Meldung = "RAM: " + "{0:N2}" -f ($system.TotalPhysicalMemory/1GB) + " GB"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Seriennummer des PC protokollieren (CIM)
$BIOS = Get-CimInstance CIM_BIOSElement
$Meldung = "Seriennummer (CIM): $($BIOS.SerialNumber)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Seriennummer des PC protokollieren (WMI)
$SerialNr = $(Get-WmiObject -Class Win32_BIOS).SerialNumber
$Meldung = "Seriennummer (WMI): $SerialNr"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# BIOS-Version des PC protokollieren
$BiosVer = $(Get-WmiObject -Class Win32_BIOS).SMBIOSBIOSVersion
$Meldung = "BIOS-Version: $BiosVer"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# BIOS-Key des PC protokollieren
$BiosKey = $(Get-WmiObject -query 'select * from SoftwareLicensingService').OA3xOriginalProductKey
$Meldung = "BIOS-Key: $BiosKey"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# *************************************
# * Allgemeine Programme installieren *
# *************************************

# Chocolatery installieren
$Meldung = "Installation: Chocolatery"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Set-ExecutionPolicy Bypass -Scope Process -Force; iex ((New-Object System.Net.WebClient).DownloadString('https://chocolatey.org/install.ps1'))
Start-Sleep -Seconds 50

# Adobe Reader installieren
$Meldung = "Installation: Adobe Reader"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
choco install adobereader -y
Start-Sleep -Seconds 50

# Notepad++ installieren
$Meldung = "Installation: Notepad++"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
choco install notepadplusplus.install -y
Start-Sleep -Seconds 50

# Office 365 Teams installieren
$Meldung = "Installation: Office 365 Teams"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
choco install microsoft-teams -y
Start-Sleep -Seconds 50	

# Office 365 Business installieren
$Meldung = "Installation: Office 365 Business"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& "$SWPfadLWC\Allgemein\Office_365\setup.exe" /configure "$SWPfadLWC\Allgemein\Office_365\konfiguration.xml"
choco install office365business -y
Start-Sleep -Seconds 50

# Office 365 Business Fenster wird geschlossen
# $Meldung = "Fenster Office 365 schliessen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# taskkill /f /im OfficeC2RClient.exe /T

# HP Support Assistant bei Bedarf installieren
$System = Get-CimInstance CIM_ComputerSystem
$Hersteller = $System.Manufacturer
if ($Hersteller -eq "HP" -or $Hersteller -eq "Hewlett-Packard") 
	{ 
	# HP-Rechner
	$Meldung = "HP-Rechner: Support Assistant wird installiert"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	# & "$SWPfadLWC\Allgemein\HP_Support_Assistent\sp142943.exe" /s /a /v /qn
    choco install hpsupportassistant -y
    Start-Sleep -Seconds 30    
    # HP Support Assistant Fenster wird geschlossen
    # $Meldung = "Fenster HP Support Assistant schliessen"
    # write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    # 
    # Start-Sleep -Seconds 10
    # taskkill /f /im InstallHPSA.exe /T
    }
else 
	{
	# Kein HP-Rechner
	$Meldung = "kein HP-Rechner: Support Assistant wird nicht installiert";	write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	}

# *********************************
# * Individualisierung nach Firma *
# *********************************

# Namensschema und Passwort, wenn möglich, anpassen
if ($customer -eq "" -or $customer -eq $null) 
	{ 
	# Es wurde im Eingabefeld keine Eingabe getätigt
	$Meldung = "Keine Eingabe getätigt"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    $CustomerName = "unbekannt"	 
	}
else 
	{
	# Es wurde im Eingabefeld eine Eingabe getätigt
	$Meldung = "Installation mit Eingabe $customer"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
		switch ($customer)
		{
		"test" {$CustomerName = "Testfirma"; Rename-Computer -NewName "Testrechner";$UserPassword = "Install-2020"}
        "101484" {$CustomerName = "Elfab";$Schema = "PC___";$UserPassword = "Sil1konChip"}
        "101484pc" {$CustomerName = "Elfab";$Schema = "PC___";$UserPassword = "Sil1konChip";$customer="101484"}
        "101484nb" {$CustomerName = "Elfab";$Schema = "NB__";$UserPassword = "Sil1konChip";$customer="101484"}
		"101285" {$CustomerName = "Gemeinde_Berikon";$Schema = "V-NB__";$UserPassword = "Schreib2020Block!"}
		"101956" {$CustomerName = "Proaxia";$Schema = "PC__";$UserPassword = "Sonnen2018Schein"}
		"101961" {$CustomerName = "Privatschule_Mutschellen";$Schema = "Tab__";$UserPassword = "Rad1erGummi&"}		
		default {$CustomerName = "unbekannt"; Rename-Computer -NewName $customer;$UserPassword = "Install-2020"}
		}
	$Meldung = "Eingabe-Auflösung: $customerName"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	}

# Registrierten Benutzer und registrierte Firma ändern
$Meldung = "Benutzer und Firma ändern"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
$RegKey ="HKLM:\Software\Microsoft\Windows NT\CurrentVersion\"
Set-ItemProperty -path $RegKey -name RegisteredOwner -value $CustomerName
Set-ItemProperty -path $RegKey -name RegisteredOrganization -value $CustomerName

# Objektabfrage in Mastertool-Datenbank / Mutation falls Auflösung möglich
if ($customer -eq "" -or $customer -eq $null -or $customer -eq "proaxia") 
    {
    # Installation ohne Eintrag in die Zeiterfassung
    $Meldung = "Installation ohne Datenbank-Eintrag"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10     
    }
        else 
        {    
     
        # Einzelnes Wartungsobjekt lesen
        $Meldung = "Wartungsobjekt aus Datenbank abrufen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
        $WartungsObjekt = Invoke-RestMethod -Uri "$APIUri/$Customer/$Schema/$SerialNr" -Credential $Credentials

        if ($wartungsobjekt.ID -eq $null)
            {
            # Wartungsobjekt gibt den Wert Null zurück
            $Meldung = "Wartungsobjekt nicht aufgelöst"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10            
            }
		else
			{
			# PC Name anhand der Seriennummer finden
			$Meldung = "PC-Name eruieren aus Seriennummer $SerialNr"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10			
			$PCName = $WartungsObjekt.Name

			# Neues Wartungsobjekt speichern oder bestehendes updaten
			$Meldung = "Wartungsobjekt speichern/updaten"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10			
			Invoke-RestMethod -Method 'Post' -Uri $APIUri -Body ($WartungsObjekt|ConvertTo-Json) -ContentType "application/json" -Credential $Credentials

			# Neuen PC-Namen setzen gem. Datenbank
			$Meldung = "Computername neu gem. Datenbank: $PCName"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10			
			Rename-Computer -NewName $PCName
			Start-Sleep -Seconds 10
			}
		}

if ($customerName -eq "Testfirma") 
{ 
	
    # Sprache und Zeitzone umstellen für Englisch-Schweiz
	$Meldung = "Sprache umstellen auf Englisch"
	write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	
    Set-WinUserLanguageList -LanguageList (New-WinUserLanguageList -Language "en-CH,en-GB,de-CH,fr-CH") -Force
	& C:\Windows\System32\control.exe "intl.cpl,,/f:`"C:\Users\LocalAdmin\MT-Support\Allgemein\appx\EN-CH-Region.xml`""	
}

if ($customerName -eq "Elfab") 
{
    # Unterordner MT-Support/Elfab kopieren
    $Meldung = "Unterordner MT-Support/Elfab kopieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    Copy-Item -Path $SWPfadUSB\Elfab -Destination "C:\Users\LocalAdmin\MT-Support" -Recurse -force    

	# Beitritt zur Domäne
	$Meldung = "Beitritt zur Domäne"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	$user = "mastertools" 
	$pass = ConvertTo-SecureString "Be%delphin8901-" -AsPlainText -Force 
	$DomainCred = New-Object System.Management.Automation.PSCredential $user, $pass 
	Add-Computer -domainname elfab.local -credential $DomainCred
	Start-Sleep -Seconds 30
    
    # Java Runtime installieren
	$Meldung = "Installation: Java Runtime"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	choco install javaruntime -y
	Start-Sleep -Seconds 60    
    
    # Elfab8 installieren
    $Meldung = "Elfab8 installieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10    
    $PATH = "c:\Access2"
    if (!(Test-Path $PATH)) {New-Item -Path $PATH -ItemType Directory}
    $PATH = "c:\Access2\Elfab"
    if (!(Test-Path $PATH)) {New-Item -Path $PATH -ItemType Directory}
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\elfab8.accdb" -Destination "c:\Access2\Elfab"
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\elfab8.ico" -Destination "c:\Access2\Elfab"
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\USERDEF.accdb" -Destination "c:\Access2\Elfab"
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\ProgCopy8.cmd" -Destination "c:\Access2\Elfab"
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\Elfab8-Security-Issue.reg" -Destination "c:\Access2\Elfab"
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\elfab8.lnk" -Destination "C:\Users\Public\Desktop"
    Copy-Item -Path "$SWPfadLWC\Elfab\Elfab8\ProgCopy8.lnk" -Destination "C:\Users\Public\Desktop"
    Start-Process -FilePath "reg.exe" -ArgumentList "IMPORT c:\Access2\Elfab\Elfab8-Security-Issue.reg" -NoNewWindow -PassThru -Wait 
    Remove-Item -Path "c:\Access2\Elfab\Elfab8-Security-Issue.reg" -force
    Start-Sleep -Seconds 10

    # Fonts installieren
    $Meldung = "Installation: Fonts (Amelia etc.)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    Install-Font -FontPath $SWPfadLWC\Elfab\Truefont -Recurse
    Start-Sleep -Seconds 60

    # TBarcode installieren
    $Meldung = "Installation: TBarcode"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    & "$SWPfadLWC\Elfab\TBarCode\TBarCode_x64_Setup.msi" /passive
    Start-Sleep -Seconds 60

    # Shortcuts vom Desktop löschen
    $Meldung = "Shortcuts vom Desktop löschen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    Remove-Item "C:\Users\Public\Desktop\TBarCode 11.1 - Quick Start.lnk"
    Start-Sleep -Seconds 10

    # Shortcuts auf den Desktop legen
	$Meldung = "Shortcuts auf Desktop legen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	Copy-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Word.lnk" -Destination "C:\Users\Public\Desktop"
	Copy-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Excel.lnk" -Destination "C:\Users\Public\Desktop"
	Copy-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Outlook.lnk" -Destination "C:\Users\Public\Desktop"
	Start-Sleep -Seconds 10
}

if ($customerName -eq "Proaxia") 
	{ 
	
    # Unterordner MT-Support/Proaxia kopieren
    $Meldung = "Unterordner MT-Support/Proaxia kopieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    Copy-Item -Path $SWPfadUSB\Proaxia -Destination "C:\Users\LocalAdmin\MT-Support" -Recurse -force     
	
    # Neuen PC-Namen setzen (Seriennummer)
	$PCName = 'PC-' + $SerialNr.substring($SerialNr.length - 7, 7)
    $Meldung = "Computername neu: $PCName"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	Rename-Computer -NewName $PCName
	Start-Sleep -Seconds 10

    # Sprache und Zeitzone umstellen für Englisch-Schweiz
	$Meldung = "Sprache umstellen auf Englisch"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	Set-WinUserLanguageList -LanguageList (New-WinUserLanguageList -Language "en-CH,en-GB,de-CH,fr-CH") -Force
	& C:\Windows\System32\control.exe "intl.cpl,,/f:`"C:\Users\LocalAdmin\MT-Support\Allgemein\appx\EN-CH-Region.xml`""	

    # Hintergrundbild kopieren in Public User
    $Meldung = "Hintergrundbild kopieren in Public User"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10    
    Copy-Item -Path "C:\Users\LocalAdmin\MT-Support\Proaxia\Hintergrundbild" -Destination "C:\Users\Public\Pictures" -Recurse -force     

    # Shortcuts auf den Desktop legen
	$Meldung = "Shortcuts auf Desktop legen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	Copy-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Word.lnk" -Destination "C:\Users\Public\Desktop"
	Copy-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Excel.lnk" -Destination "C:\Users\Public\Desktop"
	Copy-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Outlook.lnk" -Destination "C:\Users\Public\Desktop"
	Start-Sleep -Seconds 10	
    }

if ($customerName -eq "Gemeinde_Berikon") 
	{
	
    # Unterordner MT-Support/Gemeinde_Berikon kopieren
    $Meldung = "Unterordner MT-Support/Gemeinde_Berikon kopieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    Copy-Item -Path $SWPfadUSB\Gemeinde_Berikon -Destination "C:\Users\LocalAdmin\MT-Support" -Recurse -force     

	# Device Manager installieren
	# Meldung = "Device Manager installieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
    # cscript.exe $SWPfadLWC\Allgemein\Scripts\DmSilentMode.vbs	
    # & "$SWPfadLWC\Gemeinde_Berikon\EPM\SetupDM.exe -y"
	# Start-Sleep -Seconds 10

	# Business Communication installieren
	$Meldung = "Business Communication installieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	& "$SWPfadLWC\Gemeinde_Berikon\BusinessCommunication\btbc-win.msi" /passive /noreboot
	Start-Sleep -Seconds 10

	# Benutzer User erstellen
	$Meldung = "neuer Benutzer 'user' erstellen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	New-LocalUser -FullName "Benutzer Gemeinde Berikon" -Name "User" -NoPassword 
    Set-LocalUser -Name "User" -PasswordNeverExpires $true
	Add-LocalGroupMember -Group "Administratoren" -Member "User"
	Start-Sleep -Seconds 10
	
	# Default User Profil anpassen
	$Meldung = "Default Profil anpassen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	Copy-Item -Path "$SWPfadLWC\Gemeinde_Berikon\Bilder\" -Destination "C:\Users\Public\Pictures\Hintergrundbilder\" -Recurse -Force   
	Copy-Item "$SWPfadLWC\Gemeinde_Berikon\RDP\*.rdp" -Destination "C:\Users\Public\Documents\Hi Cloud\" -Recurse -Force   
	Copy-Item "$SWPfadLWC\Gemeinde_Berikon\RDP\HI Cloud.lnk" -Destination "C:\Users\Default\Desktop\HI Cloud.lnk" -Force   
    New-Item -Path "C:\Users\Default\AppData\Local\Microsoft\Windows\Themes" -ItemType Directory
	Copy-Item "$SWPfadLWC\Gemeinde_Berikon\Themes\Berikon.theme" -Destination "C:\Users\Default\AppData\Local\Microsoft\Windows\Themes\"
	Copy-Item "$SWPfadLWC\Gemeinde_Berikon\Reg\NTUSER.DAT" -Destination "C:\Users\Default\NTUSER.DAT" -Force
	Copy-Item "$SWPfadLWC\Gemeinde_Berikon\Start\StartLayout.xml" -Destination "C:\Users\Default\AppData\Local\Microsoft\Windows\Shell\DefaultLaouyts.xml" -Force
	Start-Sleep -Seconds 10
	
	# WLAN Profil hinzufügen
	$Meldung = "WLAN Profil 'WLAN-BERIKON' hinzufügen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
	netsh wlan add profile filename="$($env:InstallDrive)WLAN-WLAN_BERIKON.xml" user=all
	Start-Sleep -Seconds 10
	}

if ($customerName -eq "Privatschule_Mutschellen") 
	{	
    # Unterordner MT-Support/Privatschule_Mutschellen kopieren
    $Meldung = "Unterordner MT-Support/Privatschule_Mutschellen kopieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    Copy-Item -Path $SWPfadUSB\Privatschule_Mutschellen -Destination "C:\Users\LocalAdmin\MT-Support" -Recurse -force     

	# Surface Go Treiber installieren
	# $Meldung = "Surface Go Treiber installieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
    # & "$SWPfadLWC\Privatschule_Mutschellen\Surface_Driver\SurfaceGo_Win10_18362_20.085.33990_WiFi_0.msi" /quiet /norestart
    # Start-Sleep -Seconds 180
	
	# WLAN Profil hinzufügen
	$Meldung = "WLAN Profil 'WLAN-Privatschule' hinzufügen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
    netsh wlan add profile filename="$($env:InstallDrive)Wi-Fi-Privatschule.xml"
	Start-Sleep -Seconds 10
	
	# Edge-Einstellungen
    $Meldung = "Edge-Einstellungen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10    	
	New-Item -Path HKLM:\Software\Policies\Microsoft -Name Edge -Force | Out-Null
	New-ItemProperty -Path HKLM:\Software\Policies\Microsoft\Edge -Name PasswordManagerEnabled -Value 0 -PropertyType "DWord" -Force | Out-Null   
	
    # Device Manager installieren
    # $Meldung = "Device Manager installieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
    # cscript.exe $SWPfadLWC\Allgemein\Scripts\DmSilentMode.vbs	
    # cd $SWPfadLWC\Privatschule_Mutschellen\EPM
    # & .\SetupDM.exe -y
    # Start-Sleep -Seconds 180

	# Benutzer User erstellen
	$Meldung = "neuen Benutzer 'schueler' erstellen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10	
	New-LocalUser -FullName "Schüler" -Name "Schueler" -NoPassword 
    Set-LocalUser -Name "Schueler" -PasswordNeverExpires $true
	Add-LocalGroupMember -Group "Administratoren" -Member "Schueler"
	Start-Sleep -Seconds 10
	}

# ***************
# * Bereinigung *
# ***************

# Alle installierten Apps auslesen (Test)
# Get-AppxPackage | where { $_.SignatureKind -eq "Store" -and $_.isframework -eq $false } | Format-Table

# Unerwünschte Apps deinstallieren
$Meldung = "Deinstallation: Unerwünschte Apps"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
foreach($a in $unerwünschteApps)
	{
	Write-Host "Installierte Apps mit $a im Titel:" -ForegroundColor Yellow
	$menge = Get-AppxPackage | where name -like "*$a*" # Get-AppxProvisionedPackage -Online / DisplayName
	$menge | ft
	if ($menge.length -eq 0) { Write-Host "Keine :-)" -ForegroundColor green }
		else { if ($remove) {
			"Entferne $($menge.length) Apps.."
			$menge | Remove-AppxPackage # Remove-AppxProvisionedPackage -online
			
			$menge = Get-AppxPackage | where name -like "*$a*"  
			if ($menge.length -gt 0)
			{
			 Write-Host "folgende Apps wurden NICHT entfernt:" -ForegroundColor red
			 $menge | ft
			}
		 }
	  }
	}

# Unerwünschte App-Pakete deinstallieren
$Meldung = "Deinstallation: Unerwünschte App-Pakete"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
foreach($a in $unerwünschteApps)
{
Write-Host "App-Pakete mit $a im Titel:" -ForegroundColor Yellow
$menge = Get-AppxProvisionedPackage -Online | where DisplayName -like "*$a*" 
$menge | ft
if ($menge.length -eq 0) { Write-Host "Keine :-)" -ForegroundColor green }
    else { if ($remove) {
         "Entferne $($menge.length) App_Pakete.."
        $menge | Remove-AppxProvisionedPackage -online
       
        $menge = Get-AppxProvisionedPackage -Online | where DisplayName -like "*$a*"  
        if ($menge.length -gt 0)
        {
         Write-Host "folgende Apps wurden NICHT entfernt:" -ForegroundColor red
                 $menge | ft
                 }
    }
  }
}

# Timeout zur Beendung der Installationen
$Meldung = "Timeout 2 Minuten"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 120

# *********************
# * Abschlussarbeiten *
# *********************

# USB-Stick auswerfen
$Meldung = "USB-Stick wird ausgeworfen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& "$SWPfadLWC\Allgemein\RemoveDrive\x64\RemoveDrive.exe" $env:InstallDrive -f
Start-Sleep -Seconds 10

# Mitteilungs-Popup, dass der USB-Stick entfernt werden kann
$Job = Start-Job -ScriptBlock {   
    $popup = New-Object -ComObject wscript.shell
    $popup.popup("Der USB-Stick kann jetzt ausgezogen werden.",0,"Info",48)
}

# CD-Rom auf Laufwerk D legen, falls möglich
$Meldung = "CD-Rom auf Laufwerk D legen"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Set-CDROMDriveLetter -ComputerName $ComputerName -NewDriveLetter D:
Start-Sleep -Seconds 10

# Passwort LocalAdmin ändern
$Meldung = "Passwort LocalAdmin ändern"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
$UserPassword = ConvertTo-SecureString $UserPassword -AsPlainText -Force
Set-LocalUser -Name 'LocalAdmin' -Password $UserPassword –Verbose -AccountNeverExpires

# Passwort läuft nie ab setzen (alle User)
$Meldung = "Passwort läuft nie ab setzen (alle User)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
wmic UserAccount set PasswordExpires=False

# Alle verfügbaren Windows-Updates installieren (bitte Geduld!)
$Meldung = "Windows-Updates installieren (bitte Geduld!)"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Install-WindowsUpdate -MicrosoftUpdate -AcceptAll -IgnoreReboot
Start-Sleep -Seconds 60

# Windows Update Service wieder einschalten
# $Meldung = "Windows Update Service einschalten"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# sc.exe start wuauserv

# Don't Sleep deaktivieren
$Meldung = "Don't Sleep deaktivieren"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
& "$SWPfadLWC\Allgemein\Dont_Sleep\DontSleep_x64_p.exe" -exit

# Benachrichtigungscenter wieder automatisch schliessen (nach Neustart)
# $Meldung = "Benachrichtigungscenter wieder automatisch schliessen"
# write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
# Set-ItemProperty -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell\Launcher" -Name "DisableLightDismiss" -Type DWord -Value 0

# Neustart
$Meldung = "Neustart des Systems wird demnächst ausgelöst"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10
Start-Sleep -Seconds 10

# Ende der Protokollierung / Installation
$Meldung = "--> Ende MT-Install <--"; write-LogRecord -Typ INFO -Text $Meldung; toast($Meldung); Start-Sleep -Seconds 10

# Sound einschalten
& "$SWPfadLWC\Allgemein\NirCmd\nircmdc.exe" mutesysvolume 0

# End-Sound
Start-Sleep -Seconds 2
Start-Sleep -Seconds 0.75
[console]::beep(349.228,500)
Start-Sleep -Seconds 0.75
[console]::beep(329.628,500)
Start-Sleep -Seconds 0.75
[console]::beep(293.665,500)
Start-Sleep -Seconds 0.75
[console]::beep(261.626,500)
Start-Sleep -Seconds 0.75
[console]::beep(293.665,500)
Start-Sleep -Seconds 0.25
[console]::beep(293.665,500)
Start-Sleep -Seconds 2

#Neustart auslösen
Restart-Computer -Force
Start-Sleep -Seconds 10
Restart-Computer -Force