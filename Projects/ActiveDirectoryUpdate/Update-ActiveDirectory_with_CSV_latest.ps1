# update AD with CSV-file
# 26.11.21 / Sven Ott / v1.0: initial version
# 13.12.21 / Sven Ott / v1.1: integrated Userphoto management
# 17.12.21 / Sven Ott / v1.2: update Office attribute (now mandatory); exception for securitygroup rapperswil_jona_sgrp
# 7.1.22 / Sven Ott / v1.3: added Displayname as mandatory attribute; cleanup archive-folder, cleanup master-folder, find disabled users and dump groupmemberships to CSV
# 11.1.22 / Sven Ott / v1.4: simplyfied script (workdir) and archiving, cleanup work-directories, included group-dumps in archive
# 17.1.22 / Sven Ott / v1.5: remove MS365 licenses when decomissioning user, fixed otherHomePhone
# 18.1.22 / Sven Ott / 1.6: exception for Abteilung Kraftwerke; groupmembership BP-users ahead_user; _sgrp groupmembership ONLY for BP-users; *distr groupmembership for BP-users; fixed license removal for disabled accounts;
# 18.1.22 / Sven Ott / 1.7: create private folders for new BP-users;
# 20.1.22 / Sven Ott / 1.7: groupmembership Duo_users for BP-accounts (not active); delete users disabled longer than 90 days: AD-account, userprofile, private data
# 21.1.22 / Sven Ott / 1.8: adjusted some log-entries, fixed issues with regular AD-users, mailmessage to HR? when new user created; fixed: SAM-accountname maximum lenght is 20 characters
# 24.1.22 / Sven Ott / 1.9: fixed archiving with no content
# 31.1.22 / Sven Ott / 2.0: introduced new target-OU'
# 4.2.22 / Sven Ott / 2.1: additional mailaddresses (rothechafaudages.ch for de-users, rothgerueste.ch for fr-users); ALL users should be member of "ahead_user", generate strong random password for each new user
# 7.2.22 / Sven Ott / 2.2: license definition: no license => 0 (not " "); write PObox to ExtensionAttribute11
# 14.2.22 / Sven Ott / 2.4: new fields for Hierarchiestufe and manager; renamed fields for extensionattributes in CSV
# 18.2.22 / Sven Ott / 2.5: bug fixes (ExtensionAttributes)
# 3.3.22 / Sven Ott / 2.6: option to clear OfficePhone and MobilePhone
# 25.4.22 / Sven Ott / 2.7: Bugfixing: delete tombstoned users and private data
# 28.4.22 / Sven Ott / 2.8: disabled users: clear mail-property, disable mailbox, add primary smtp-address to shared-mailbox alumni@rothgerueste.ch (auto-responder); new ADconnect host
# 3.5.22 / Sven Ott / 2.9: added AD-Export to Reporting-Mail for faster troubleshooting; compare UPN and emailaddress => no transaction for user when values are not the same; Mailreport when CSV contains wrong data; bugfixing
# 6.5.22 / Sven Ott / 3.0: Reporting to Slynet only in case of error/warning
# 30.5.22 / Sven Ott / 3.1: Bugfixing (BP Manager)
# 21.6.22 / Sven Ott / 3.2: updated for renamed distribution-groups, simplified by functions
# 26.07.22 / Salomon Häseli / 3.3: Add Mailbox-User and Full Desktop NavCsvUser automatically to DUO_Users, Remove Mailto+= support@slynet.ch from "# parse logfile for errors"
# 29.07.22 / Salomon Häseli / 3.4: New optional custom field KeyUser (extensionAttribute15) to add key users to specific group. Refactoring group names to variables so they can be defined at the beginning of the script
# 19.10.22 / Salomon Häseli / 3.5: Reformat code for better readability, Added update functionality to KeyUser (extensionAttribute15) so that a user can also be removed from the group, alias from Alumni will be also deleted after 90 days
# 09.11.22 / Salomon Häseli / 3.6: Send "NavCsvUser created" mails also to hr@rothgerueste.ch (updated variable $MailToNewMa)
# 09.12.22 / Salomon Häseli / 3.7: Updated "Connect-ExchangeOnline to cert based authentication. Documented in Confluence https://slynet.atlassian.net/wiki/spaces/KUN/pages/411861053/ROTH+Benutzerverwaltung+automatisiert+ber+Navision.
# 12.12.22 / Salomon Häseli / 3.8: Updated "Connect-MsolService" to "Connect-MgGraph" with cert based authentication. Documented in Confluence https://slynet.atlassian.net/wiki/spaces/KUN/pages/411861053/ROTH+Benutzerverwaltung+automatisiert+ber+Navision;Removed MSOL user and keys as replaced through Certificates;Prepared licensing Switch to MS365 BusinessPremium (each line with comment #PrepareLicenseSwitch)
# 30.12.22 / Salomon Häseli / 3.9: Add French as a preferred Language for new users with an @rothechafaudages.ch primary domain
# 12.01.23 / Salomon Häseli / 3.10: Switched to MS365 Business Premium licensing instead of BP. Used prepared code from V3.8
# 24.02.23 / Salomon Häseli / 3.11: SH-32688, Changed logic, so users get disabled / deleted at the end
# 01.03.23 / Salomon Häseli / 3.12: NEW: Adding a user to alumni@... is being logged
# 26.04.23 / Salomon Häseli / 3.13: NEW: Retired users will be added as @alumni.rothgeruste.ch / @alumni.rothechafaudages.ch. See https://slynet.atlassian.net/wiki/spaces/KUN/pages/411861053/ROTH+Benutzerverwaltung+automatisiert+ber+Navision (Table Globale Richtlinien für die Konfiguration von Benutzerkonten). FIX: Set user language to french on a french user in the AD-Account only routine FIX: $NUSAM for Alumni-Users is appended with "alumni_" FIX: Comparison if NavCsvUser should be updated or created is now set to UPN and not to SAM.
# 28.04.23 / Salomon Häseli / 3.14: NEW: Adding BP Users to $EloUserGroupName
# 26.05.23 / Salomon Häseli / 3.15: CHANGE: Removed adding Users to DUO security-Group due to switch from DUO to AzureAD Auth.
# 29.07.24 / Salomon Häseli / 4.0: CHANGE: Complete refactoring of the script. Remove code duplicates, create functions, new function "User Upgrade"
# 06.08.24 / Salomon Häseli / 4.1: CHANGE: Updated all catch-routinges which throw an error. Now execute New-ErrorLogFileParsing before throwing error so E-Mail error report is surely sent, updated user creation routinge so middle name won't be used for RRAddress
# 08.08.24 / Salomon Häseli / 4.2: CHANGE: Added Studen as an office
# 16.08.24 / Salomon Häseli / 4.3: FIX: Fixed group dump export before user gets deletes. Was empty
# 29.08.24 / Salomon Häseli / 4.4: FIX: Fixed issue in updating user manager routine (https://slynet.atlassian.net/browse/SH-79192?focusedCommentId=66337), Ergänzen LongOfficeId mit technisches Büro
# 10.09.24 / Salomon Häseli / 4.5: CHANGE: mobile, otherHomePhone und ggf. Weitere wieder löschen, wenn in CSV leer, ExtensionAttribute 14 auch in Feld “department” schreiben https://slynet.atlassian.net/browse/SH-79192?focusedCommentId=66374
# 20.09.24 / Salomon Häseli / 4.6: FIX: Fixed dateTime conversion on check for user creation so no users with expiration date in the past will be created. FIX: 
# 09.01.25 / Salomon Häseli / 4.7: CHANGE: Updated script, so the UpdateUser-Routing supports removing content from extensionAttribute13 and 11 (basically emptying the values). So far it was only supported to change content.
# 16.01.25 / Salomon Häseli / 4.8: CHANGE: Change email subject name. Write most crisitcal error state (Info, Warning, Error) in the subject line.
# 06.03.25 / Salomon Häseli / 4.9:  CHANGE: extensionAttribute10 wieder löschen, wenn in CSV leer, https://slynet.atlassian.net/browse/SH-89677
# 25.03.25 / Salomon Häseli / 5.0:  FIX: New-MailReport changed quotation of $Severity
# 14.04.25 / Salomon Häseli / 5.1: FIX: Group membership dump replace $User.memberOf with Get-ADPrincipalGroupMembership
# 01.05.25 / Salomon Häseli / 5.2: FIX: Upgraded users weren't added to ahead_user and potentially other groups (SH-91819). Added Sync after the user gets removed from the groups before readded.

## custom AD-properties mapping
# CSV                    AD
#------------------------------
# SpezialFunktion10      extensionAttribute10
# PoBox                  postOfficeBox
# PoBox (in addition)    extensionAttribute11
# Hierarchiestufe12      extensionAttribute12
# Präsenzzeit13          extensionAttribute13
# Standort-ID (Script)   extensionAttribute14
# KeyUser15				 extensionAttribute15



## load modules
Add-PSSnapin Microsoft.Exchange.Management.PowerShell.SnapIn
Import-Module ActiveDirectory



## variables
$MGraphClientId = "49f0134a-a37a-4bb9-98ad-a788a6e4dd89"
$TenandId = "f26133c4-70d0-4137-8459-bc56654f4208"
$CertificateThumbprint = "9F68B08A99B4B17302DEB7616AB4C30BCACB8F10"
$Organization = "rothgerueste.onmicrosoft.com"
$ExoAppId = "931c6ff1-85d6-470a-aa57-47a2ef0a447d"
$AdSyncSrv = "ROTH-TOOL0301.rgnet.local"
$TargetOUUsr = "OU=0_UserOnly,OU=rothgerueste.ch,OU=RothGerueste,DC=RGNet,DC=local"
$TargetOuMbx = "OU=1_MailboxOnly,OU=rothgerueste.ch,OU=RothGerueste,DC=RGNet,DC=local"
$TargetOuBP = "OU=2_FullDesktop,OU=rothgerueste.ch,OU=RothGerueste,DC=RGNet,DC=local"
$DisabledOU = "OU=deaktiviert,OU=rothgerueste.ch,OU=RothGerueste,DC=RGNet,DC=local"
$DisabledSG = "Mitarbeiter_ausgetreten"
$ExpiredUserBP = @()
$ExpiredUserEXO = @()
$ExpiredUserAD = @()
$ExpiredUsers = @()
$DisabledUserBP = @()
$DisabledUserEXO = @()
$DisabledUserAD = @()
$DisabledUsers = @()
$AlumniBox = Get-RemoteMailbox alumni@rothgerueste.ch
$Users2del = @()
$OPDomainController = "roth-dc0301.rgnet.local"
$RRsuffix = "@rothgerueste.mail.onmicrosoft.com"
$MailDomainDE = "@rothgerueste.ch"
$MailDomainFR = "@rothechafaudages.ch"
$Global:RndDefaultPW = $null
$PrivFileSharePath = "\\ROTH-FILE0301\Privat\"
$Global:AdOriginalData = @()
$AdOriginalDataComplemented = @()
$WorkDir = "C:\_root\Scripts\__Operation__\UserProvisioning\Navision2AD\workdir"
$CSVchangePath = "C:\_root\Scripts\__Operation__\UserProvisioning\CSV-import"
$PicFolder = "C:\_root\Scripts\__Operation__\UserProvisioning\UserPhoto\"
$Global:UsersWithFailedValidation = @()
$Global:Users2add = @()
$Global:Users2CheckModify = @()
$ReportPath = "C:\_root\Scripts\__Operation__\UserProvisioning\Navision2AD\Reporting"
$LogPath = "C:\_root\Scripts\__Operation__\UserProvisioning\Navision2AD\Log\"
$ArchivePath = "C:\_root\Scripts\__Operation__\UserProvisioning\Navision2AD\_Archive\"            
$AgeInDays = 90
$Date = Get-Date -Format o | ForEach-Object { $_ -replace ":", "." }
$DateS = Get-Date -Format "yyy-MM-dd_HH-mm"
$DateDelete = (Get-Date).AddDays(-$AgeInDays)
$MailServer = "localhost"
$MailToIct = @("ict@rothgerueste.ch")
$MailToNewMa = @("ict@rothgerueste.ch", "hr@rothgerueste.ch")
$MailFrom = "UserManager@rothgerueste.ch"
$MailSubject = "AD-Update differences $($DateS)"
$CodeTwoGroupName = "CodeTwo_Signature-User"
$AheadGroupName = "ahead_user"
$EloUserGroupName = "G_ELO_Users"
$RothGroupName = "rothgerueste.ch"
$KeyUserGroupName = "G_KeyUser"
$RothFrSecGrp = "ROTH_FR"
$M365_Lic_BusinessPremium = "M365_Lic_BusinessPremium"
$M365_Lic_EOP1 = "M365_Lic_EOP1"
$M365_Lic_UserOnly = "M365_Lic_UserOnly"
$AdAdminGroupName = "Administratoren"
$UserProperties = "Company", "UserPrincipalName", "GivenName", "Surname", "displayName", "EmployeeNumber", "Title", "Manager", "extensionAttribute10", "extensionAttribute12", "extensionAttribute13", "extensionAttribute15", "Office", "StreetAddress", "POBox", "PostalCode", "City", "State", "co", "EmailAddress", "OfficePhone", "MobilePhone", "homePhone", @{n = "otherHomePhone"; e = { $_.otherHomePhone[0] } }, "AccountExpirationDate", "Enabled"
$NavCsvDateFormats = "dd.MM.yyyy HH:mm:ss"


#Creates a Logfile
function Add-LogFile {
    [CmdletBinding()]
    param (
        #Path of the logfile
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$LogPath,
        [string]$Date #Date is passed formatted (Get-Date Format) which returns a string
    )

    $LogFileName = "$LogPath\AD-Update-Log_$Date.txt"

    try {
        # create file            
        $LogFile = (New-Item $LogFileName -ItemType File -Force).FullName
                            
        # LogFile header            
        Add-Content $LogFile ("Logfile AD-update created $(get-date -Format "dddd dd. MMMM yyyy HH:mm:ss") Uhr`n").ToUpper()            
                
        # carriage returns            
        Add-Content $LogFile "`n`n"            
                
        # create log-headers           
        $LogContent = "{0,-25}{1,-12}{2}" -f "TimeStamp", "Severity", "Details"            
                    
        # add log-headers to file           
        Add-Content $LogFile $LogContent

        Write-LogRecord -Logfile $LogFile -Type INFO -Text "Logfile $LogFile successfully created"
    }
    catch {
        Write-Host "Error creating Logfile $LogFileName. Error: $error[0]"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }   

    return $LogFile
}

# Write log record            
function Write-LogRecord {           
    param            
    (    
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [String]$Logfile,
        [String]$Text,     
    
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]        
        [ValidateSet("INFO", "WARNING", "ERROR", "DEBUG")]            
        [String]$Type 
    )            
                    
    # generate timestamp for log-records            
    $TimeStamp = Get-Date -Format "[dd.MM.yyyy HH:mm:ss]"            
                    
    # format and merge content            
    $LogContent = "{0,-25}{1,-12}{2}" -f $TimeStamp, $Type, $Text            
            
    # add to file            
    Add-Content $Logfile $LogContent            
}

# Replace special characters
function Remove-DiacriticsAndSpaces {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [String]$inputString
    )

    # replace diacritics
    $sb = [Text.Encoding]::ASCII.GetString([Text.Encoding]::GetEncoding("Cyrillic").GetBytes($inputString))
 
    # remove spaces and anything the above function may have missed
    return ($sb -replace '[^a-zA-Z0-9]', '')
}

# Generate strong random passwords. Check complexity and rerun if requirements not met.
function New-Password {
    Add-Type -AssemblyName 'System.Web'
    do {
        $Password = [System.Web.Security.Membership]::GeneratePassword(8, 2)
        $Complexity = 0
        if ( $Password -cmatch "\d") { $Complexity++ }
        if ( $Password -cmatch "\W") { $Complexity++ }
        if ( $Password -cmatch "[A-Z]") { $Complexity++ }
        if ( $Password -cmatch "[a-z]") { $Complexity++ }
    } while ( $Complexity -lt 3 )
    return $Password
}

# Shorten Office-ID
function Get-ShortedOfficeId {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [String]$LongOfficeId
    )

    $ShortOfficeId = $null
    $ShortOfficeId = switch ($LongOfficeId) {
        "Aarau" { "AG" }
        "Bern" { "BE" }
        "Basel" { "BS" }
        "Chur" { "CH" }
        "Frauenfeld" { "FF" }
        "Fribourg" { "FR" }
        "Genève" { "GE" }
        "Hauptsitz" { "HQ" }
        "Delémont" { "JU" }
        "Abteilung Kraftwerke" { "KW" }
        "Technisches Büro" {"TB"}
        "Luzern" { "LU" }
        "Lyss" { "LY" }
        "Studen" { "LY" }
        "Neuchâtel" { "NE" }
        "Rapperswil-Jona" { "RJ" }
        "St. Gallen" { "SG" }
        "Solothurn" { "SO" }
        "Lausanne" { "VD" }
        "Collombey" { "VS" }
        "Visp" { "VI" }
        "Winterthur" { "WT" }
        "Zürich" { "ZH" }
        "Zuoz" { "ZZ" }
    }

    return $ShortOfficeId
}

# Get Office-related securitygroup (SGRP)
function Get-SGRP {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [String]$LongOfficeId
    )

    $SGRP = $null
    $SGRP = switch ($LongOfficeId) {
        "Aarau" { "Aarau_sgrp" }
        "Bern" { "Bern_sgrp" }
        "Basel" { "Basel_sgrp" }
        "Chur" { "Chur_sgrp" }
        "Frauenfeld" { "Frauenfeld_sgrp" }
        "Fribourg" { "Fribourg_sgrp" }
        "Genève" { "Geneve_sgrp" }
        "Hauptsitz" { "Hauptsitz_sgrp" }
        "Delémont" { "Delemont_sgrp" }
        "Abteilung Kraftwerke" { "Abteilung_Kraftwerke_sgrp" }
        "Luzern" { "Luzern_sgrp" }
        "Lyss" { "Lyss_sgrp" }
        "Studen" { "Lyss_sgrp" }
        "Neuchâtel" { "Neuchatel_sgrp" }
        "Rapperswil-Jona" { "Rapperswil_Jona_sgrp" }
        "St. Gallen" { "St_Gallen_sgrp" }
        "Solothurn" { "Solothurn_sgrp" }
        "Lausanne" { "Lausanne_sgrp" }
        "Collombey" { "Collombey_sgrp" }
        "Visp" { "Visp_sgrp" }
        "Winterthur" { "Winterthur_sgrp" }
        "Zürich" { "Zuerich_sgrp" }
        "Zuoz" { "La_Punt_Chamues_sgrp" }
    }

    return $SGRP
}

# Remove old files or directories
function Remove-OldItems {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Path, # Path to items
        [datetime]$Date, # Date for accepted age of items
        [string]$ItemType # Type of items to remove
    )

    $Items = @()
    switch ($ItemType) {
        "Logs" {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Searching for old $($ItemType.ToLower()) to delete in $($Path) older than $Date."
            $Items = Get-ChildItem -Recurse -Path $Path | Where-Object { ($null -ne $_.Directory) -and ($_.CreationTime -lt $Date) }
        }
        "Archives" {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Searching for old $($ItemType.ToLower()) to delete in $($Path) older than $Date."
            $Items = Get-ChildItem -Recurse -Path "$($Path)*" -Include *.zip | Where-Object { ($null -ne $_.Directory) -and ($_.CreationTime -lt $Date) }
        }
        "WorkDir" {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Searching for old $($ItemType.ToLower()) to delete in $($Path)."
            $Items = Get-ChildItem -Recurse -Path $Path
        }
        "Reports" {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Searching for old $($ItemType.ToLower()) to delete in $($Path) older than $Date."
            $Items = Get-ChildItem -Recurse -Path $Path | Where-Object { ($null -ne $_.Directory) -and ($_.CreationTime -lt $Date) }
        }
        default {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Invalid log item type specified."
            return
        }
    }

    if ($Items) {
        $Items | ForEach-Object {
            Remove-Item $_.FullName
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Deleted $($ItemType.ToLower()) $($_.Name)"
        }
    }
    else {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "No $($ItemType.ToLower()) to delete found."
    }
}
# Import Navision exported CSV-File if avilable and remove trailing spaces from CSV values
function Import-NavCsvExportFile {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$CsvPath
    )

    $NavCsvExportFile = Get-ChildItem -Path $CsvPath | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Importing Navision exported CSV-file in $($CsvPath) to update userdata."

    try { 
        $NavCsvData = Import-Csv $NavCsvExportFile.FullName -Encoding UTF8
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "Navision exported CSV-file $($NavCsvExportFile.Name) successfully imported."
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type WARNING -Text "No Navision exported CSV-file found to update userdata. Error $($error[0])"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    # remove trailing spaces from CSV-values
    $NavCsvData | Foreach-Object {
        $_.PSObject.Properties | Foreach-Object { $_.Value = $_.Value.Trim() }  
    }

    return $NavCsvData
}

function Test-MandatoryAttributes {
    param (
        [Parameter(Mandatory = $false)]
        [object]$ADUser,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [object]$NavCsvUser
    )

    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName): Testing mandatory attributes for current user."

    # check mandatory attributes
    # check if user is disabled
    if ($ADUser) {
        if ($ADUser.Enabled -eq $false) {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName): Won't process current user any further (Account disabled)."
            return $false
        }
    }

    if ($NavCsvUser.EmailAddress -ne "" -and $NavCsvUser.EmailAddress -ne $NavCsvUser.UserPrincipalName) {
        Write-LogRecord -Logfile $Logfile -Type WARNING -Text "$($NavCsvUser.UserPrincipalName): Won't process current user any further (UPN does not match emailaddress)."
        return $false
    }

    $mandatoryAttributes = @("Company", "UserPrincipalName", "GivenName", "Surname", "DisplayName", "EmployeeNumber", "Title", "Office", "Mailbox")
    $missingAttributes = $mandatoryAttributes | Where-Object { -not $NavCsvUser.$_ }
    if ($missingAttributes) {
        Write-LogRecord -Logfile $Logfile -Type WARNING -Text "$($NavCsvUser.UserPrincipalName): Won't process current user any further (Missing attributes: $($missingAttributes -join ', '))"
        return $false
    }

    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName): Current user passed the test and will be processed."
    return $true
}

# Compares the users found in the Navision exported CSV-File (NavCsvUser) with the data in Active Directory (ADUser) 
function New-NavCsvDataWithAdComparison {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [object]$NavCsvData
    )
     
    foreach ($NavCsvUser in $NavCsvData) {
        $ADUser = Get-ADUser -Filter "UserPrincipalName -eq '$($NavCsvUser.UserPrincipalName)'" -Properties * -Server $OPDomainController -ErrorAction SilentlyContinue | Select-Object $UserProperties
        
        # List user for update if it is already existing
        if ($ADUser) {
            if (Test-MandatoryAttributes -ADUser $ADUser -NavCsvUser $NavCsvUser) {
                $Global:Users2CheckModify += $NavCsvUser
                $Global:AdOriginalData += $ADUser
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($ADUser.UserPrincipalName): User added to list and will be compared for possible update."
            }
            else {
                Write-LogRecord -Logfile $Logfile -Type WARNING -Text "$($ADUser.UserPrincipalName): User did not pass the test."
                $Global:UsersWithFailedValidation += $NavCsvUser
            }
        }
        # List user for creation if it is not existing and Expiration date not in the past
        else {
            if ((Test-MandatoryAttributes -NavCsvUser $NavCsvUser) -and ($NavCsvUser.AccountExpirationDate -eq "" -or [datetime]::ParseExact($NavCsvUser.AccountExpirationDate,$NavCsvDateFormats,$null) -gt (Get-Date))) {
                $Global:Users2add += $NavCsvUser
                switch ($NavCsvUser.Mailbox) {
                    "0" { Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName) will be created as regular AD-account without mailbox" }
                    $null { Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName) will be created as regular AD-account without mailbox" }
                    "1" { Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName) will be licensed with Exchange-Standard" }
                    "2" { Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($NavCsvUser.UserPrincipalName) will be licensed with Business Premium" }
                }
            }
            else {
                Write-LogRecord -Logfile $Logfile -Type WARNING -Text "$($NavCsvUser.UserPrincipalName) did not pass the test or user expiration date in the past."
                $Global:UsersWithFailedValidation += $NavCsvUser
            }
        }
    }
}

function Connect-MicrosoftGraph {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$MGraphClientId,
        [string]$TenandId,
        [string]$CertificateThumbprint
    )

    Connect-MgGraph -ClientID $MGraphClientId -TenantId $TenandId -CertificateThumbprint $CertificateThumbprint
    Select-MgProfile -Name "beta"
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Connected to Microsoft Graph"
}

function New-UserAttributeTable {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [array]$UserList,

        [Parameter(Mandatory)]
        [ValidateSet("AdData", "NavData")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSource
    )
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Transforming attributes to standardized format."
    try {
        $ComplementedUserData = @()
        foreach ($User in $UserList) {
            $UserGroupMembership = Get-ADPrincipalGroupMembership (Get-SamAccountName -User $User) | Select-Object Name

            #Only run if data source is AdData as Mailbox Parameter is missing. Resolve the manager id of user as reference file uses manager id. For Nav Data this parameter exists
            if ($DataSource -eq "AdData") {
                $User | Add-Member -MemberType NoteProperty -Name "Mailbox" -Value $null
                $UserMgrNr = Get-ADUser -Filter * -SearchBase $User.Manager -Properties EmployeeNumber | Select-Object EmployeeNumber
            }

            #Check user license type
            $LicenseMatch = 0
            foreach ($Group in $UserGroupMembership) {
                if ($Group.Name -eq "M365_Lic_UserOnly") {
                    $User.Mailbox = 0 
                    $LicenseMatch ++
                }
                elseif ($Group.Name -eq "M365_Lic_EOP1") { 
                    $User.Mailbox = 1
                    $LicenseMatch ++
                }
                elseif ($Group.Name -eq "M365_Lic_BusinessPremium") {
                    $User.Mailbox = 2
                    $LicenseMatch ++
                }
                else { }
            }

            if ($LicenseMatch -ne 1) {
                Write-LogRecord -Logfile $Logfile -Type WARNING -Text "User $($User.UserPrincipalName) could not match security group to user license."
                throw "could not match security group to user license. License match count is $LicenseMatch" 
            }
            
            #Only run when input is Nav Data. Set $UserMgrNumber so it is not overwritten in the following parameter-set build
            #if ($DataSource -eq "NavData") { $UserMgrNr.Manager }

            $UserData = [ordered]@{
                Company               = $User.Company
                UserPrincipalName     = $User.UserPrincipalName
                GivenName             = $User.GivenName
                Surname               = $User.Surname
                DisplayName           = $User.DisplayName
                EmployeeNumber        = $User.EmployeeNumber
                Title                 = $User.Title
                Manager               = $UserMgrNr.EmployeeNumber
                SpezialFunktion10     = $User.extensionAttribute10
                Hierarchiestufe12     = $User.extensionAttribute12
                Präsenzzeit13        = $User.extensionAttribute13
                KeyUser15             = $User.extensionAttribute15
                Office                = $User.Office
                StreetAddress         = $User.StreetAddress
                POBox                 = $User.POBox
                PostalCode            = $User.PostalCode
                City                  = $User.City
                State                 = $User.State
                co                    = $User.co
                EmailAddress          = $User.EmailAddress
                OfficePhone           = $User.OfficePhone
                MobilePhone           = $User.MobilePhone
                homePhone             = $User.homePhone
                otherHomePhone        = $User.otherHomePhone
                AccountExpirationDate = $User.AccountExpirationDate
                Mailbox               = $User.Mailbox
            }
            $ComplementedUserData += New-Object -TypeName PSObject -Property $UserData
        }
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully built user attributes"
        return $ComplementedUserData
    } 
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Could not build user attributes. Error: $error[0]"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}

function New-UserAttributeEnrichment {
    param (
        [Parameter(Mandatory)]
        [Object]$UserList,

        [Parameter(Mandatory)]
        [ValidateSet("AdData", "NavData")]
        [ValidateNotNullOrEmpty()]
        [string]$Type
    )

    # If AD data transform AD fields into same format as nav data (field names)
    if ($Type -eq "AdData") { $UserList = New-UserAttributeTable -UserList $UserList -DataSource "AdData" }

    $EnrichedUsers = @()

    foreach ($User in $UserList) {

        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Starting to enrich user data"

        # Set User SAM
        $UserSAM = Get-SamAccountName -User $User
        $User | Add-Member -MemberType NoteProperty -Name "UserSAM" -Value $UserSAM

        # Clean User Surname
        #$User.Surname = (Remove-DiacriticsAndSpaces -inputString $User.SurName).ToLower()
        
        # Clean User Given Name
        #$User.GivenName = (Remove-DiacriticsAndSpaces -inputString $User.GivenName).ToLower()
        
        # Check User Email Address
        if ($User.Mailbox -in 1, 2 -and !$User.EmailAddress) {
            Write-LogRecord -Logfile $Logfile -Type WARNING -Text "$($User.UserPrincipalName): No email-address found for user. Entering UPN as primary smtp-address."
            $User.EmailAddress = "$($User.UserPrincipalName)"
        }

        # Set ManagerObject
        if ($User.manager) {
            $User | Add-Member -MemberType NoteProperty -Name "ManagerObject" -Value (Get-UserManager -User $User)
        }
        
        # Set office ID
        $User | Add-Member -MemberType NoteProperty -Name "ShortOfficeId" -Value (Get-ShortedOfficeId -LongOfficeId $User.Office)
    
        # Set office sgrp
        $User | Add-Member -MemberType NoteProperty -Name "SecurityGroup" -Value (Get-SGRP -LongOfficeId $User.Office)

        # Determine users security groups
        try {
            #Group baseline
            $SecurityGroups = @(
                "$RothGroupName",
                "$AheadGroupName"
            )
    
            # update baseline based on user type and properties
            if ( $User.UserPrincipalName -like "*rothechafaudages.ch") { $SecurityGroups += $RothFrSecGrp }
            if ( $User.KeyUser15 -eq 1) { $SecurityGroups += $KeyUserGroupName }
    
            switch ($User.Mailbox) {
                0 {
                    $SecurityGroups += $M365_Lic_UserOnly
                    $User | Add-Member -MemberType NoteProperty -Name "TargetOU" -Value $TargetOUUsr
                }
                1 {
                    $SecurityGroups += "$M365_Lic_EOP1", "$CodeTwoGroupName", "$($User.ShortOfficeId)-distr"
                    $User | Add-Member -MemberType NoteProperty -Name "TargetOU" -Value $TargetOuMbx
                }
                2 {
                    $SecurityGroups += "$M365_Lic_BusinessPremium", "$EloUserGroupName", "$CodeTwoGroupName", "$($User.ShortOfficeId)-distr", "$($User.SecurityGroup)"
                    $User | Add-Member -MemberType NoteProperty -Name "TargetOU" -Value $TargetOuBP
                }
            }
            $User | Add-Member -MemberType NoteProperty -Name "SecurityGroups" -Value $SecurityGroups
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "No security groups defined for user type $($User.Mailbox)"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }

        # Depending on AD or Navision datasource, empty properties are treates as "" or $null. Bringing them into the same format:
        $User | Get-Member -MemberType NoteProperty | ForEach-Object {
            $property = $_.Name
            # excluding the value 0 as otherwise 0 fulfills -eq "". Background: In PowerShell, "0" (a string with a single character being 0) is considered to be empty or $false when evaluated in a boolean context, and "" -eq "0" would be $true
            if ($User.$property -eq "" -and $User.$property -ne "0") {
                $User.$property = $null
            }
        }

        $EnrichedUsers += $User
    }

    return $EnrichedUsers
}
function Find-UserUpdatedAttributes {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [Object]$ReferenceUserList,
        [Object]$DifferenceUserList,
        [string]$WorkDir,
        [string]$Date,
        [string]$ReportPath,
        [string]$FileNamePrefix,
        [bool]$IncludeDifferenceReport
    )
    
    # Export to CSV
    try {
        $ReferenceUserList | Select-Object *,@{Name='SecurityGroups'; Expression={($_.SecurityGroups -join ',')}} -ExcludeProperty SecurityGroups | Export-Csv -Path "$($WorkDir)\$($FileNamePrefix)_$($DateS).csv" -NoTypeInformation -Encoding UTF8
        $ReferenceUserList | Select-Object *,@{Name='SecurityGroups'; Expression={($_.SecurityGroups -join ',')}} -ExcludeProperty SecurityGroups | Export-Csv -Path "$($ReportPath)\$($FileNamePrefix)_$($DateS).csv" -NoTypeInformation -Encoding UTF8

        Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully exported $($FileNamePrefix) to CSV."
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error exporting $($FileNamePrefix) to CSV. Error: $($error[0])"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    # Compare objects
    try {
        # Get User properties
        $UserPropsReference = $ReferenceUserList | Get-Member -MemberType NoteProperty | Where-Object { $_.Name -ne "SideIndicator" } | Select-Object -expand Name | Sort-Object | ForEach-Object { "$_" }
        $UserPropsDifference = $DifferenceUserList | Get-Member -MemberType NoteProperty | Where-Object { $_.Name -ne "SideIndicator" } | Select-Object -expand Name | Sort-Object | ForEach-Object { "$_" }

        $Differences = New-CsvComparison -ReferenceObject $ReferenceUserList -DifferenceObject $DifferenceUserList -ReferenceHeader $UserPropsReference -DifferenceHeader $UserPropsDifference -SideIndicator "=>"
        
        # verify if user must be upgraded. Compare every NavUser to AdUser and add UpgradeProperty if upgrade is necessary.
        foreach ($DiffUser in $Differences) {
            $ComparingUser = $ReferenceUserList | Where-Object { $_.UserPrincipalName -eq $DiffUser.UserPrincipalName }
            if ($ComparingUser) {
                if ($ComparingUser.Mailbox -lt $DiffUser.Mailbox) {
                    $DiffUser | Add-Member -Type NoteProperty -Name "isUpgrade" -Value $true
                }
            }
        }

        Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully compared AD Data with Navision Data."  
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error comparing AD Data with Navision Data. Error: $($error[0])"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    } 

    if ($IncludeDifferenceReport -eq $rue) {
        try {
            $Differences | Export-Csv -Path ("$ReportPath\Difference-Report_" + "$Date" + ".txt") -NoTypeInformation -Encoding UTF8
            $Differences | Export-Csv -Path ("$WorkDir\Difference-Report_" + "$Date" + ".txt") -NoTypeInformation -Encoding UTF8
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Difference-report successfully created."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error creating difference-report file"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
    }
    return $Differences
}
function New-CsvComparison {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [Object]$ReferenceObject,
        [Object]$DifferenceObject,
        [Object]$ReferenceHeader,
        [Object]$DifferenceHeader,
        [String]$SideIndicator
    )

    try {

        # first check that CSV headers match
        if (Compare-Object $ReferenceHeader $DifferenceHeader) {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "CSV-Headers do not match! [$ReferenceHeader] [$DifferenceHeader]"
            throw "CSV-Headers do not match! [$ReferenceHeader] [$DifferenceHeader]"
        }

        # compare Object and use csv header
        else {
            $ComparisonResult = Compare-Object -ReferenceObject $ReferenceObject -DifferenceObject $DifferenceObject -Property $ReferenceHeader | Where-Object { $_.SideIndicator -eq $SideIndicator }
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "CSV-content successfully compared..."
            return $ComparisonResult
        } 
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "CSV-Headers do not match! [$ReferenceHeader] [$DifferenceHeader] or could not compare data, exiting."
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}                                                   

function New-Cleanup {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [Object]$File,
        [string]$WorkDir,
        [string]$ArchivePath,
        [string]$Date,
        [string]$LogPath
    )
    # archive input-file
    try {
        $ZIPcontent = @{
            Path             = $File.FullName, $WorkDir
            CompressionLevel = "Fastest"
            DestinationPath  = "$ArchivePath" + "AD-Update_" + "$Date" + ".zip"
        }
        
        Compress-Archive @ZIPcontent
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully archived input-file $($File.FullName)"
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Failed to archive input-file $($File.FullName). Error $error[0]"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    # remove original input-files if archiving was successful
    if (Test-Path("$ArchivePath" + "AD-Update_" + "$Date" + ".zip")) {
        try {
            Remove-Item $File.FullName -Force
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully deleted input-file $($File.FullName)."
            if ($AdOriginalDataComplemented) {
                Remove-Item $AdOriginalDataComplemented -Force
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully deleted input-file $($AdOriginalDataComplemented)."
            }
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Failed to delete input-file $($File.FullName). Error $error[0]"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
    }
    New-LogFileErrorParsing -LogPath $LogPath

}
function New-LogFileErrorParsing {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$LogPath
    )
    # parse logfile for errors
    $CurrentLogFile = Get-ChildItem -Path $LogPath | Where-Object { $_.Name -match "AD-Update-Log_" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $CurrentLogContent = Get-Content $CurrentLogFile.FullName
    if ($CurrentLogContent -match "Error" -or $CurrentLogContent -match "Warning") {
        if ($CurrentLogContent -match "Error") {$Severity = "Error"}
        elseif ($CurrentLogContent -match "Warning") {$Severity = "Warning"}
        New-MailReport -MailTo $MailToIct -Attachement $CurrentLogFile.FullName -MailSubject "$Severity UserCreation found Error when parsing Logfile" -Body "Hello Admin<br/><br/>It seems that something went wrong. Please check the attached files to see if manual investigation is necessary.<br><br><br>" -ReportType "LogErrorReport"
        Write-LogRecord -Logfile $Logfile -Type WARNING -Text "Errors or warnings found in current logfile. Mailreport scheduled ..."
    }
}
function New-MailReport {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Attachement,
        [string]$MailSubject,
        [string]$Body,
        [Object]$MailTo,
        
        [Parameter(Mandatory)]
        [ValidateSet("NewUser", "LogErrorReport")]
        [string]$ReportType
    )

    # pack attachments
    $MailAttachment = @()
    $MailAttachment += $Attachement
                                                                                                                                        
    # send email-report
    $MailMessage = @{
        From       = $MailFrom
        To         = $MailTo
        SmtpServer = $MailServer
        Port       = "25"
        Subject    = $MailSubject
        Body       = $Body
    }
    $MailMessage.Add('Attachments', $MailAttachment)
    try {
        Send-MailMessage @MailMessage -BodyAsHtml
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "Report Type $($ReportType): Sent Report to $($MailTo)"
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Report Type: $($ReportType): Error sending Report to $($MailTo). Error: $error[0]"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}
function Get-UserManager {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [Object]$User
    )

    $UserMgr = Get-ADUser -Filter "EmployeeNumber -eq '$($User.Manager)'"
    if ($UserMgr) {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Manager for existing user is $($User.Manager) ($($UserMgr.UserPrincipalName))"
    }
    else {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Manager for existing user not found."
    }

    return $UserMgr
}
#SHA add update user routine for licenses
function Update-AdUser {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$DomainController,
        [Object]$UsersToUpdate,
        [string]$KeyUserGroupName
    )
    
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Starting user updates ..."
    foreach ($User in $UsersToUpdate) {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Processing user update"
        $XError = $false

        # check if user exists
        if (@(Get-ADUser -Server $DomainController -Filter * | Where-Object { $_.UserPrincipalName -eq "$($User.UserPrincipalName)" }).Count -eq 1) {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): User exists in AD."

            # create valid parameter set. Input data is in format of Nav Export. Transform it to AD field names
            $UserParam = @()
            $UserParam = @{
                Company                    = $User.Company
                GivenName                  = $User.GivenName
                sn                         = $User.Surname
                displayName                = $User.DisplayName
                EmployeeNumber             = $User.EmployeeNumber
                Title                      = $User.Title
                physicalDeliveryOfficeName = $User.Office
            }

            if ($User.StreetAddress) { $UserParam.Add('StreetAddress', $User.StreetAddress) }
            if ($User.PostalCode) { $UserParam.Add('PostalCode', $User.PostalCode) }
            if ($User.City) { $UserParam.Add('l', $User.City) }
            if ($User.State) { $UserParam.Add('st', $User.State) }
            if ($User.co) { $UserParam.Add('Co', $User.co) }
            if ($User.OfficePhone) { $UserParam.Add('telephoneNumber', $User.OfficePhone) }
            if ($User.MobilePhone) { $UserParam.Add('mobile', $User.MobilePhone) }
            if ($User.homePhone) { $UserParam.Add('homePhone', $User.homePhone) }
            if ($User.otherHomePhone) { $UserParam.Add('otherHomePhone', $User.otherHomePhone) }
            if ($User.ManagerObject.DistinguishedName) { $UserParam.Add('manager', $User.ManagerObject.DistinguishedName) }
            if ($User.Präsenzzeit13 -and $User.Präsenzzeit13.Length -lt 65) { $UserParam.Add('extensionAttribute13', $User.Präsenzzeit13) }
            elseif ($null -eq $User.Präsenzzeit13) { $UserParam.Add('extensionAttribute13', "") }
            elseif ($User.Präsenzzeit13) { Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName) String in 'Präsenzzeit13' is longer than 64 characters" }
            if ($User.POBox) { $UserParam.Add('extensionAttribute11', $User.POBox) }
            elseif ($null -eq $User.POBox) { $UserParam.Add('extensionAttribute11', "") }
            if ($User.POBox) { $UserParam.Add('postOfficeBox', $User.POBox) }
            elseif ($null -eq $User.POBox) { $UserParam.Add('postOfficeBox', "") }
            if ($User.SpezialFunktion10) { $UserParam.Add('extensionAttribute10', $User.SpezialFunktion10) }
            elseif ($null -eq $User.SpezialFunktion10) { $UserParam.Add('extensionAttribute10', "") }
            if ($User.Hierarchiestufe12) { $UserParam.Add('extensionAttribute12', $User.Hierarchiestufe12) }
            if ($User.KeyUser15) { $UserParam.Add('extensionAttribute15', $User.KeyUser15) }

            # Clear user attributes that should only be refilled when present in csv
            try {
                Set-ADUser -Identity $User.UserSAM -Clear telephoneNumber,mobile,homePhone,otherHomePhone
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully cleared attributes that should only be refilled when present in Navision Export"
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error clearing attributes that should only be refilled when present in Navision Export. Error: $($error[0])"
                $Xerror = $true
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_ 
            }
            
            # Clear null values (attributes that had content but are now empty). Needed, as Set-ADUser -Replace does ignore empty and $null values.
            try {
                $KeysToRemove = @()
                foreach ($Attribute in $UserParam.Keys) {
                    if ($UserParam[$Attribute] -eq "") {
                        Set-ADUser -Identity $User.UserSAM -Clear $Attribute
                        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully cleared $Attribute as it was empty."
                        $KeysToRemove += $Attribute
                    }
                }
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error clearing Attribute. Error: $($error[0])"
                $Xerror = $true
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_ 
            }

            #Remove empty attributes from $UserParam as it can't contain empty values
            foreach ($Key in $KeysToRemove) {
                $UserParam.Remove($Key)
            }

            # Update user           
            try {
                Set-ADUser -Identity $User.UserSAM -Replace $UserParam -Server $DomainController
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully set new user attributes"
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error setting new user attributes. Error: $($error[0])"
                $Xerror = $true
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }

            # clear AccountExpirationDate and check if should be refilled
            try {
                Set-ADAccountExpiration -Identity $User.UserSAM -Server $DomainController -DateTime $null   
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully cleared account expiration date"             
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error clearing account expiration date. Error: $($error[0])"
                $Xerror = $true
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }

            if ([bool]$User.AccountExpirationDate -and $User.AccountExpirationDate -ne " ") {
                try {
                    Set-ADAccountExpiration -Identity $User.UserSAM -Server $DomainController -DateTime $User.AccountExpirationDate -ErrorAction Stop
                    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully set account expiration date"             
                }
                catch {
                    Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error setting. Error: $($error[0])"             
                    $XError = $true
                    New-LogFileErrorParsing -LogPath $LogPath
                    throw $_
                }
            }

            # fix group membership based on extensionattribute15 (KeyUser15)
            $GroupMembers = Get-ADGroupMember -Server $DomainController -Identity $KeyUserGroupName | Select-Object -ExpandProperty SamAccountName
            $IsMember = $GroupMembers -contains $User.UserSAM
            
            # Remove from group when member but value is 0
            if ($IsMember -and $User.KeyUser15 -eq '0') {
                try {
                    Remove-ADGroupMember -Server $DomainController -Identity "$KeyUserGroupName" -Members "$($User.UserSAM)" -Confirm:$false -ErrorAction Stop
                    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully removed user from key user group"
                }
                catch {
                    Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error removing user from Key User group. Error: $($error[0])"
                    $XError = $true
                    New-LogFileErrorParsing -LogPath $LogPath
                    throw $_
                }
            }
            elseif (!$IsMember -and $User.KeyUser15 -eq '1') {
                # Add to group when not member but value is 1
                try {
                    Add-ADGroupMember -Server $DomainController -Identity "$KeyUserGroupName" -Members "$($User.UserSAM)" -ErrorAction Stop
                    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully added user from key user group"
                }
                catch {
                    Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error adding user from Key User group. Error: $($error[0])"
                    $XError = $true
                    New-LogFileErrorParsing -LogPath $LogPath
                    throw $_
                }
            }
            if (!$Xerror) { 
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully updated user attributes. No error was found."
            }
            else {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error updating some attributes, please check attributes in ActiveDirectory"
            }

            # Upgrade User
            if ($User.isUpgrade -eq $true) {
                switch ($User.Mailbox) {
                    0 { New-UserCreation -User $User -DomainController $OPDomainController -MailDomainDE $MailDomainDE -MailDomainFR $MailDomainFR -RothFrSecGrp $RothFrSecGrp -WorkDir $WorkDir -RRSuffix $RRSuffix -CreationType "UpgradeUser" }
                    1 { New-UserCreation -User $User -DomainController $OPDomainController -MailDomainDE $MailDomainDE -MailDomainFR $MailDomainFR -RothFrSecGrp $RothFrSecGrp -WorkDir $WorkDir -RRSuffix $RRSuffix -CreationType "UpgradeUser" }
                    2 { New-UserCreation -User $User -DomainController $OPDomainController -MailDomainDE $MailDomainDE -MailDomainFR $MailDomainFR -RothFrSecGrp $RothFrSecGrp -WorkDir $WorkDir -RRSuffix $RRSuffix -CreationType "UpgradeUser" }
                    default {
                        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Couldn't determine UserType for $($User.UserPrincipalName)."
                        continue
                    }
                }                
                # Remove property as not needed anymore and creates errors in NavCsvComparison if present
                $User.psobject.properties.remove('isUpgrade')
            }
        }
        else {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error updating user. Account not found in ActiveDirectory."
            continue
        } 
    }
}
function Get-SamAccountName {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [object]$User
    )
    try {
        $Sam = $User.UserPrincipalName.Substring(0, $User.UserPrincipalName.IndexOf('@'))
        if ($User.Hierarchiestufe12 -eq "ALUMNI" -or $User.extensionAttribute12 -eq "ALUMNI"){
            $Sam = "alumni_"+"$Sam"
        }
        if ($Sam.Length -gt 20) {
            $Sam = $Sam.Substring(0, 20)
        }
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Calculated SAM-AccountName $Sam"
        return $Sam
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Error calculating SAM-AccountName"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}
function New-UserCreation {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [object]$User,
        [string]$DomainController,
        [string]$MailDomainDE,
        [string]$MailDomainFR,
        [string]$RothFrSecGrp,
        [string]$WorkDir,
        [string]$RRSuffix,

        [Parameter(Mandatory)]
        [ValidateSet("NewUser", "UpgradeUser")]
        [ValidateNotNullOrEmpty()]
        [string]$CreationType
    )

    switch ($CreationType) {
        ("NewUser") { Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Starting user creation." }
        ("UpgradeUser") { Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Starting user upgrade." }
    }
    
    $ErrorEncountered = "0"

    #CreateUser
    try {
        $Password = New-Password
        if ($User.Mailbox -eq 0) {
            # Pack Get-ADUser in try-catch as returns stopping error when User is not found
            try {
                $UserExists = Get-ADUser -Identity $User.UserSAM -Server $DomainController -ErrorAction Stop
            }
            catch {
                Write-Host "User does not exist"
            }
            # Only run if AD User is not existing (in case of an upgrade it is existing)
            if ($null -eq $UserExists) {
                New-ADUser -Server $DomainController -Company $User.Company -UserPrincipalName "$($User.UserPrincipalName)" -GivenName $User.GivenName -Surname $User.Surname -EmployeeNumber $User.EmployeeNumber -Title $User.Title -Name $User.UserSAM -DisplayName $User.DisplayName -AccountPassword (ConvertTo-SecureString "$Password" -AsPlainText -Force) -Path $User.TargetOU -Enabled:$true
                if ($User.UserPrincipalName -like "*rothechafaudages*") {
                    Get-ADUser $User.UserSAM -Server $DomainController -Properties PreferredLanguage | Set-ADUser -Replace @{PreferredLanguage = "fr-CH" }
                }
            }
        }
        else {
            # Pack Get-ADUser in try-catch as returns stopping error when User is not found
            try { $RemoteMailboxExists = Get-RemoteMailbox $User.UserSAM -ErrorAction Stop }
            catch { Write-Host "RemoteMailbox or user do not exist" }
            try { $UserExists = Get-ADUser -Identity $User.UserSAM -Server $DomainController -ErrorAction Stop}
            catch { Write-Host "RemoteMailbox or user do not exist" }
            if ($null -eq $RemoteMailboxExists) {
                try {
                    # If user does not exist yet create the remote mailbox
                    if ($null -eq $UserExists) {
                        New-RemoteMailbox -DomainController $DomainController -FirstName $User.GivenName -LastName $User.Surname -Name $User.UserSAM -DisplayName $User.DisplayName -UserPrincipalName "$($User.UserPrincipalName)" -Password (ConvertTo-SecureString "$Password" -AsPlainText -Force) -PrimarySmtpAddress "$($User.UserPrincipalName)" -RemoteRoutingAddress "$($User.UserPrincipalName.Substring(0, $User.UserPrincipalName.IndexOf('@')))$($RRSuffix)" -OnPremisesOrganizationalUnit $User.TargetOU
                        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully created new remotemailbox."
                    }
                    # If the user exists we need to enable the remote mailbox of the existing user
                    else {
                        Enable-RemoteMailbox "$($User.UserSAM)" -RemoteRoutingAddress "$($User.UserPrincipalName.Substring(0, $User.UserPrincipalName.IndexOf('@')))$($RRSuffix)" 
                        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully enabled remote mailbox for existing user."
                    }
                }
                catch {
                    Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error creating / enabling remote mailbox. Error: $($error[0])"
                    New-LogFileErrorParsing -LogPath $LogPath
                    throw $_
                }

                Start-Sleep 5

                switch ($User.UserPrincipalName) {
                    { $_ -like "*rothechafaudages.ch" } {
                        $UserMail2 = "$($User.UserSAM)$($MailDomainDE)"
                        Set-RemoteMailbox -DomainController $DomainController -Identity $User.UserSAM -EmailAddresses @{add = "$($UserMail2)" }
                        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Set rothechafaudages.ch ad mailaddress"
                    }
                    { $_ -like "*rothgerueste.ch" } {
                        $UserMail2 = "$($User.UserSAM)$($MailDomainFR)"
                        Set-RemoteMailbox -DomainController $DomainController -Identity $User.UserSAM -EmailAddresses @{add = "$($UserMail2)" }
                        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Set rothgerueste.ch ad mailaddress"
                    }
                    default {
                        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName):Couldn't determine UserPrincipalName. No additional mail address set"
                    }
                }
            }
        }
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserSAM): Error creating New-RemoteMailbox. Error: $($error[0])"
        $ErrorEncountered = "1"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    # For new users
    if ($CreationType -eq "NewUser") {
        # create valid parameter set. Input data is in format of Nav Export. Transform it to AD field names
        $UserParam = @{
            Company                    = $User.Company
            EmployeeNumber             = $User.EmployeeNumber
            Title                      = $User.Title
            physicalDeliveryOfficeName = $User.Office
        }

        $UserProps = @(
            @{Attribute = 'Manager'; Value = $User.ManagerObject.DistinguishedName },
            @{Attribute = 'extensionAttribute10'; Value = $User.SpezialFunktion10 },
            @{Attribute = 'extensionAttribute12'; Value = $User.Hierarchiestufe12 },
            @{Attribute = 'extensionAttribute13'; Value = $User.Präsenzzeit13 },
            @{Attribute = 'extensionAttribute15'; Value = $User.KeyUser15 },
            @{Attribute = 'StreetAddress'; Value = $User.StreetAddress },
            @{Attribute = 'postOfficeBox'; Value = $User.POBox },
            @{Attribute = 'extensionAttribute11'; Value = $User.POBox },
            @{Attribute = 'PostalCode'; Value = $User.PostalCode },
            @{Attribute = 'l'; Value = $User.City },
            @{Attribute = 'st'; Value = $User.State },
            @{Attribute = 'Co'; Value = $User.co },
            @{Attribute = 'telephoneNumber'; Value = $User.OfficePhone },
            @{Attribute = 'mobile'; Value = $User.MobilePhone },
            @{Attribute = 'homePhone'; Value = $User.homePhone },
            @{Attribute = 'OtherHomePhone'; Value = $User.OtherHomePhone },
            @{Attribute = 'extensionAttribute14'; Value = $ShortOfficeId },
            @{Attribute = 'department'; Value = $ShortOfficeId }
        )

        foreach ($param in $UserProps) {
            if ($param.Value -eq "$User.Präsenzzeit13") {
                if ($User.Präsenzzeit13.Length -lt 65) {
                    $UserParam.Add($param.Attribute, $param.Value)
                    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Added $($param.Attribute) to current user"
                }
                else {
                    Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): String in 'Präsenzzeit13' is longer than 64 characters for current user"
                }
            }
            elseif ($param.Value) {
                $UserParam.Add($param.Attribute, $param.Value)
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Added $($param.Attribute) to current user"
            }
            else {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): No value for $($param.Attribute) found for current user"
            }
        }
        # set attributes
        try {
            Set-ADUser -Identity $User.UserSAM -Replace $UserParam -Server $DomainController
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): User updated successfully using -replace parameter."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error updating user using -replace parameter. Error: $error[0]"
            $ErrorEncountered = "1"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
    }

    # for users who get an upgrade
    if ($CreationType -eq "UpgradeUser") {

        # for user upgrades remove user from all possible security groups first
        $AllSecurityGroups = @(
            "$RothGroupName",
            "$AheadGroupName",
            "$RothFrSecGrp",
            "$KeyUserGroupName",
            "$M365_Lic_UserOnly",
            "$M365_Lic_EOP1",
            "$CodeTwoGroupName",
            "$M365_Lic_BusinessPremium",
            "$EloUserGroupName",
            "$($User.ShortOfficeId)-distr"
        )
    
        # get office sgrp
        if ($User.Mailbox -eq 2) { $AllSecurityGroups += $User.SecurityGroup }
    
        foreach ($group in $AllSecurityGroups) {
            try {
                if (Get-ADGroupMember -Identity $group | Where-Object { $_.SamAccountName -eq $User.UserSAM }) {
                    Remove-ADGroupMember -Identity $group -Members $User.UserSAM -Confirm:$false
                    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully removed from group $($group)"
                }  
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Error removing from group $($group). Error: $($error[0])"
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }
        }
    
        # move User to correct OU
        try {
            Get-ADUser -Identity $User.UserSAM | Move-ADObject -TargetPath $User.TargetOU 
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully moved user to new OU $($User.TargetOU)"
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error moving user to new OU $($User.TargetOU)"
        }

        #Replicate directory so we don't have sync issues with the upcoming Add-ADGroupMember
        New-DirectoryReplication -DomainController $OPDomainController -AdSyncSrv $AdSyncSrv
    }

    # Manage user add to security groups
    # add user to security groups
    foreach ($param in $User.SecurityGroups) {
        try {
            Add-ADGroupMember -Server $DomainController -Identity $param -Members $User.UserSAM -ErrorAction Stop
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Added to security group $($param)"
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error adding to security group $($param). Error: $($error[0]). Please check group membership."
            $ErrorEncountered = "1"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
    }

    # additional steps for user type BusinessPremium
    if ($User.Mailbox -eq 2) {
        # create private user-folder
        New-PrivateFolders -User $User -PrivFileSharePath $PrivFileSharePath
    }

    # not needed for user who get an upgrade
    if ($CreationType -eq "NewUser") {
        # Additional check if user creation was successful. If successful create respective files.
        #Intermediate variable for following command (otherwise not supported: https://stackoverflow.com/questions/20075502/get-aduser-filter-will-not-accept-a-variable)
        $Filter = $User.UserPrincipalName
        $CreatedUserCount = @(Get-ADUser -Server $DomainController -Filter 'UserPrincipalName -eq $Filter').Count
        if (($CreatedUserCount -eq 0) -or ($ErrorEncountered -eq "1")) {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error creating user. Please check manually."
        }
        elseif (($CreatedUserCount -eq 1) -and ($ErrorEncountered -eq "0")) {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Additional Check passed. User created successfully."
            # create file with userdata
            "Benutzerdaten für $($User.GivenName) $($User.Surname) (Benutzer-Typ $($User.Mailbox)" | Out-File -FilePath "$($WorkDir)\New_$($User.Mailbox)_$($User.UserSAM).txt"
            $User | Out-File -FilePath "$($WorkDir)\New_$($User.Mailbox)_$($User.UserSAM).txt" -Append
            "Initialpasswort: $Password" | Out-File -FilePath "$($WorkDir)\New_$($User.Mailbox)_$($User.UserSAM).txt" -Append

            New-MailReport -MailTo $MailToNewMa -Attachement "$($WorkDir)\New_$($User.Mailbox)_$($User.UserSAM).txt" -MailSubject "New User $($User.UserPrincipalName) created successfully" -Body "Hello Admin<br/><br/>User $($User.UserPrincipalName) was created successfully. Please find attached the user data and initial password.<br><br><br>" -ReportType "NewUser"
        }
        else {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Could not verify if user creation was successful. Please check manually."
        }
    }
    
}
function New-PrivateFolders {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [object]$User,
        [String]$PrivFileSharePath
    )
    # create private user-folder
    try {
        $PrivFolderPath = "$($PrivFileSharePath)$($User.UserSAM)"
        $PrivShare = New-Item -Path $PrivFolderPath -ItemType Directory -Force
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Created private user-folder $($PrivFolderPath)."
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error creating private user-folder $($PrivFolderPath). Error: $($error[0])."
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    # set permissions on private user-folder
    # initial pause so AD can replicate the user and ACL can be set
    Start-Sleep -Seconds 5
    try {
        $PrivACL = Get-Acl -Path $PrivShare
        $PrivACL.SetAccessRuleProtection($true, $false)
        $PrivACL.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule("$($AdAdminGroupName)", "FullControl", "ContainerInherit, ObjectInherit", "None", "Allow")))
        $PrivACL.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule("$($User.UserSAM)", "Modify", "ContainerInherit, ObjectInherit", "None", "Allow")))
        Set-Acl -Path $PrivShare -AclObject $PrivACL
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Set permissions on private user-folder $($PrivFolderPath)."
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error setting permissions on private user-folder $($PrivFolderPath). Error: $($error[0])."
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    # create default folders in private user-folder
    try {
        $PrivFolders = @("Desktop", "Dokumente", "Downloads", "Favoriten", "fototransfer")
        foreach ($Folder in $PrivFolders) {
            New-Item -Path "$($PrivFolderPath)\$($Folder)" -ItemType Directory -Force
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Created default folder $($Folder) in private user-folder $($PrivFolderPath)."
        }
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error creating default folders in private user-folder $($PrivFolderPath). Error: $($error[0])."
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}
function New-DirectoryReplication {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$DomainController,
        [string]$AdSyncSrv
    )

    try {
        Invoke-Command -ComputerName $DomainController -ScriptBlock {
            repadmin /syncall
        }
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "ActiveDirectory successfully replicated"
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error replicating ActiveDirectory"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    try {
        Invoke-Command -ComputerName $AdSyncSrv -ScriptBlock {
            Import-Module ADSync
            Start-ADSyncSyncCycle -policytype delta
        }
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "AD-connect delta replication initiated"
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error replicating AD-connect"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }

    Start-Sleep 120
}
function Set-UserProfilePicture {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$CertificateThumbprint,
        [string]$ExoAppId,
        [string]$Organization,
        [string]$NewUsers,
        [string]$UpdatedUsers
    )

    $PicUpdate = $NewUsers + $UpdatedUsers
    Connect-ExchangeOnline -CertificateThumbPrint $CertificateThumbprint -AppID $ExoAppId -Organization $Organization
    foreach ($Xpic in $PicUpdate) {
        $PSAM = $null
        $PSAM = $Xpic.UserPrincipalName.Substring(0, $Xpic.UserPrincipalName.IndexOf('@'))
        if (Test-Path "$PicFolder$PSAM.jpg") {
            Set-UserPhoto $Xpic.UserPrincipalName -PictureData ([System.IO.File]::ReadAllBytes("$PicFolder$PSAM.jpg")) -Confirm:$false
            if ($?) {
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "Updated UserPhoto for $($Xpic.UserPrincipalName)"
            }
            else {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error updating UserPhoto for $($Xpic.UserPrincipalName)"
                continue
            }
        }
    }
}
function Update-Directories {
    Get-GlobalAddressList | Update-GlobalAddressList
    Get-AddressList | Update-AddressList
    Get-OfflineAddressBook | Update-OfflineAddressBook
}
function New-AdReplication {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$DomainController
    )

    try {
        Invoke-Command -ComputerName $DomainController -ScriptBlock {
            repadmin /syncall
        }
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "ActiveDirectory successfully replicated"
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error replicating ActiveDirectory"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}
function New-AzAdReplication {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$AdSyncSrv
    )

    try {
        Invoke-Command -ComputerName $AdSyncSrv -ScriptBlock {
            Import-Module ADSync
            Start-ADSyncSyncCycle -policytype delta
        }
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "AD-connect delta replication initiated"
    }
    catch {
        Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Error replicating AD-connect"
        New-LogFileErrorParsing -LogPath $LogPath
        throw $_
    }
}
function Disable-ExpiredUsers {
    Param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$DomainController,
        [string]$TargetOuBP,
        [string]$TargetOuMbx,
        [string]$TargetOuUserOnly
    )

    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Starting to disable user accounts with ExpirationDate in the past."

    #Intermediate variable for following command (otherwise not supported: https://stackoverflow.com/questions/75411605/get-aduser-filter-accountexpirationdate)
    $FilterDate = Get-Date
    $ExpiredUserBP = @(Get-ADUser -Server $DomainController -Filter { Enabled -eq $true -and AccountExpirationDate -lt $FilterDate } -SearchBase $TargetOuBP -SearchScope OneLevel -Properties *)
    $ExpiredUserEXO = @(Get-ADUser -Server $DomainController -Filter { Enabled -eq $true -and AccountExpirationDate -lt $FilterDate } -SearchBase $TargetOuMbx -SearchScope OneLevel -Properties *)
    $ExpiredUserAD = @(Get-ADUser -Server $DomainController -Filter { Enabled -eq $true -and AccountExpirationDate -lt $FilterDate } -SearchBase $TargetOuUserOnly -SearchScope OneLevel -Properties *)
    $ExpiredUsers = @($ExpiredUserBP + $ExpiredUserEXO + $ExpiredUserAD)

    foreach ($ExpUsr in $ExpiredUsers) {
        if ((get-date $ExpUsr.AccountExpirationDate) -lt (Get-Date)) {
            try {
                Disable-ADAccount -Identity $ExpUsr.DistinguishedName -Confirm:$false
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($ExpUsr.UserPrincipalName): Account has expired on $($ExpUsr.AccountExpirationDate) an has been disabled."
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($ExpUsr.UserPrincipalName): Error disabling expired account $($ExpUsr.UserPrincipalName). Error: $($error[0])"
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }
            
        }
    }

    if (!$ExpiredUsers) {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "No users with AccountExpirationDate in the past have been found."
    }

    New-AdReplication -DomainController $DomainController

    Start-Sleep -Seconds 20
}
function Revoke-DisabledAccounts {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$TargetOuBP,
        [string]$TargetOuMbx,
        [string]$TargetOuUserOnly,
        [string]$DisabledSG,
        [string]$WorkDir,
        [string]$DisabledOU,
        [string]$DomainController,
        [Object]$AlumniBox,
        [string]$AdSyncSrv
    )

    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Starting to handle disabled user accounts."

    # find and manage disabled accounts
    $DisabledUserBP = @(Get-ADUser -Filter { (Enabled -eq $False) } -SearchBase $TargetOuBP -SearchScope OneLevel -Properties *)
    $DisabledUserEXO = @(Get-ADUser -Filter { (Enabled -eq $False) } -SearchBase $TargetOuMbx -SearchScope OneLevel -Properties *)
    $DisabledUserAD = @(Get-ADUser -Filter { (Enabled -eq $False) } -SearchBase $TargetOuUserOnly -SearchScope OneLevel -Properties *)
    $DisabledUsers = @($DisabledUserBP + $DisabledUserEXO + $DisabledUserAD)

    foreach ($User in $DisabledUsers) {
        # dump GroupMemberships to CSV (without Domänen-Benutzer)
        try {
            $Groups = Get-ADPrincipalGroupMembership $User.SamAccountName | Select-Object Name
            $Groups | Export-Csv -Path "$WorkDir\$($User.SamAccountName)-GroupDump.csv" -NoTypeInformation -Encoding UTF8
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Exportet group memberships to $WorkDir\$($User.SamAccountName)-GroupDump."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error exporting group memberships to $WorkDir\$($User.SamAccountName)-GroupDump. Error: $($error[0])"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }

        # remove user from all securitygroups
        if ($null -ne $User.MemberOf) {
            foreach ($Grp in $User.MemberOf) {
                try {
                    Remove-ADPrincipalGroupMembership -Identity $User.DistinguishedName -MemberOf $Grp -Server $DomainController -Confirm:$false -ErrorAction Continue
                    Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Removed from securitygroup $($Grp)."
                }
                catch {
                    Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error removing from security group $($Grp), please check membership. Error: $($error[0])"
                    New-LogFileErrorParsing -LogPath $LogPath
                    throw $_
                }
            }
        }

        # add user to securitygroup "Mitarbeiter_ausgetreten"
        try {
            Add-ADGroupMember -Server $DomainController -Identity $DisabledSG -Members $User.DistinguishedName
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Added to SecurityGroup $DisabledSG."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error adding to SecurityGroup $DisabledSG, please check membership. Error: $($error[0])"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
                                                
        # list mailaddress for autoresponder-mailbox and clear on user
        if ($null -ne $User.mail) {
            try {
                $AlumniBox.EmailAddresses += $User.mail
                Disable-RemoteMailbox -Identity $User.SamAccountName -Confirm:$false
                Set-ADUser -Server $DomainController -Identity $User.SamAccountName -Clear Mail, proxyAddresses -ErrorVariable err
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Successfully added $($User.mail) to the AlumniBox list for later update."
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error adding $($User.mail) to AlumniBox list. Error: $($error[0])"
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }
        }

        # clear manager
        try {
            Set-ADUser -Server $DomainController -Identity $User.SamAccountName -Clear "Manager"
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): Cleared Manager."
        } 
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error clearing Manager. Error: $($error[0])"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
                                  
        # move user to OU "deaktiviert"
        try {
            Move-ADObject -Identity $User.DistinguishedName -TargetPath $DisabledOU -ErrorAction Continue
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($User.UserPrincipalName): User moved to $($DisabledOU)."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($User.UserPrincipalName): Error moving User to $($DisabledOU). Error: $($error[0])"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
    }
    
    # replicate directories
    New-AdReplication -DomainController $DomainController
    New-AzAdReplication -AdSyncSrv $AdSyncSrv
    Start-Sleep 180

    # add retired email-addresses to autoresponder-mailbox
    if ($DisabledUsers) {
        try {
            Set-RemoteMailbox -Identity $AlumniBox -EmailAddresses $AlumniBox.EmailAddresses -ErrorVariable errs
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "Successfully updated the Alumni Box."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Failed updating the Alumni Box. $($Error[0])"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
    }
    if (!$DisabledUsers) {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "No disabled UserAccounts found."
    }
}
function Remove-ExpiredAccounts {
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$DomainController,
        [string]$DisabledUsersOU,
        [string]$AlumniBox,
        [string]$PrivFileSharePath,
        [string]$DaysInArchiveUntilDeleted
    )

    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Starting to remove accounts that have been disabled for longer than $DaysInArchiveUntilDeleted."

    # manage accounts disabled longer than 90 days
    # lookup disabled accounts
    $Users2del = Get-ADUser -Server $DomainController -SearchBase $DisabledUsersOU -Filter * -Properties * | Where-Object { (Get-Date($_.whenChanged)) -lt $DaysInArchiveUntilDeleted }

    foreach ($U2D in $Users2del) {  
        # remove primary smtp alias from alumni mailbox
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.UserPrincipalName): UserAccount has reached tombstone and will be deleted. Last change on account: $($U2D.whenChanged)"
        try {
            $UPNTemp = $U2D.UserPrincipalName
            Set-RemoteMailbox -Identity $AlumniBox -EmailAddresses @{Remove = "$UPNTemp" }
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.UserPrincipalName): Removed account from alumni Aliases."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($U2D.UserPrincipalName): Error removing account from alumni Aliases. Error $($Error[0])"
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }
        
        # delete useraccount
        try {
            Get-ADUser -Identity $U2D | Remove-ADObject -Recursive -Confirm:$false
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.UserPrincipalName): Deleted disabled account."
        }
        catch {
            Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($U2D.UserPrincipalName): Error deleting disabled account. Error: $($error[0])."
            New-LogFileErrorParsing -LogPath $LogPath
            throw $_
        }

        # delete userprofile if existing
        if (Test-Path "\\roth-tsweb0301\RD_Userprofiles\$($U2D.SID)_$($U2D.SamAccountName)") {
            try {
                Remove-Item -Recurse -Force "\\roth-tsweb0301\RD_Userprofiles\$($U2D.SID)_$($U2D.SamAccountName)"
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.UserPrincipalName): Deleted userprofile."
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($U2D.UserPrincipalName): Could not delete userprofile. Error: $($Error[0])."
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }
        }
        else {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.UserPrincipalName): No Profile-Folder $($U2D.SamAccountName) found for deleted user."
        }

        # delete private data if existing
        if (Test-Path "$($PrivFileSharePath)$($U2D.SamAccountName)") {
            try {
                takeown /F "$($PrivFileSharePath)$($U2D.SamAccountName)" /R /D J
                icacls "$($PrivFileSharePath)$($U2D.SamAccountName)" /T /C /GRANT administratoren:f
                Remove-Item -Recurse -Force "$($PrivFileSharePath)$($U2D.SamAccountName)"
                Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.UserPrincipalName): Deleted private data."
            }
            catch {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "$($U2D.UserPrincipalName): Could not delete private data. Error $($Error[0])"
                New-LogFileErrorParsing -LogPath $LogPath
                throw $_
            }
        }
        else {
            Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($U2D.SamAccountName): No private data found for deleted user."
        }
    }

    if (!$Users2del) {
        Write-LogRecord -Logfile $Logfile -Type INFO -Text "No useraccounts with changedate older than $($DaysInArchiveUntilDeleted) found."
    }
}

# RUN
## Preparation
### Logs and data prep
$LogFile = Add-LogFile -LogPath $LogPath -Date $Date
Write-LogRecord -Logfile $Logfile -Type INFO -Text "Starting User-Management-Script. Beginning with preparation."

Remove-OldItems -Path $LogPath -Date $DateDelete -ItemType "Logs"
Remove-OldItems -Path $ArchivePath -Date $DateDelete -ItemType "Archives"
Remove-OldItems -Path $WorkDir -Date (Get-Date) -ItemType "WorkDir"
Remove-OldItems -Path $ReportPath -Date $DateDelete -ItemType "Reports"

### Import Navision data and triage between new and existing users 
New-NavCsvDataWithAdComparison -NavCsvData ((Import-NavCsvExportFile -CsvPath $CSVchangePath))

### Bring all data to the same format and add attributes which are needed further down the road
if ($Global:Users2add) { $Global:Users2add = New-UserAttributeEnrichment -UserList $Global:Users2add -Type "NavData" }
if ($Global:Users2CheckModify) { $Global:Users2CheckModify = New-UserAttributeEnrichment -UserList $Global:Users2CheckModify -Type "NavData" }
if ($Global:AdOriginalData) { $Global:AdOriginalData = New-UserAttributeEnrichment -UserList $Global:AdOriginalData -Type "AdData" }

Connect-MicrosoftGraph -MGraphClientId $MGraphClientId -TenandId $TenandId -CertificateThumbprint $CertificateThumbprint

### Find users with updates
if ($Global:Users2CheckModify) {
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Finding all users with an update."
    $UsersWithUpdates = Find-UserUpdatedAttributes -ReferenceUserList $Global:AdOriginalData -DifferenceUserList $Global:Users2CheckModify -WorkDir $WorkDir -Date $DateS -ReportPath $ReportPath -FileNamePrefix "ADuser-ExportUserAdDataBeforeUpdates" -IncludeDifferenceReport $false
}
else {
    Write-LogRecord -Logfile $Logfile -Type WARNING -Text "No updated users found. Skip step to prepare updated AD User data."
}

Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($Global:Users2add.Count) users found to add"
Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($UsersWithUpdates.Count) user(s) verified for update"
Write-LogRecord -Logfile $Logfile -Type INFO -Text "$($Global:UsersWithFailedValidation.Count) user(s) failed validation / preparation checks"

## Execution
Write-LogRecord -Logfile $Logfile -Type INFO -Text "Preparation done. Starting with execution."

### Update Users
if ($UsersWithUpdates) {
    Update-AdUser -DomainController $OPDomainController -UsersToUpdate $UsersWithUpdates -KeyUserGroupName $KeyUserGroupName
}

### Add Users
if ($Global:Users2add) {
    foreach ($User in $Global:Users2add) {
        switch ($User.Mailbox) {
            0 { New-UserCreation -User $User -DomainController $OPDomainController -MailDomainDE $MailDomainDE -MailDomainFR $MailDomainFR -RothFrSecGrp $RothFrSecGrp -WorkDir $WorkDir -RRSuffix $RRSuffix -CreationType "NewUser" }
            1 { New-UserCreation -User $User -DomainController $OPDomainController -MailDomainDE $MailDomainDE -MailDomainFR $MailDomainFR -RothFrSecGrp $RothFrSecGrp -WorkDir $WorkDir -RRSuffix $RRSuffix -CreationType "NewUser" }
            2 { New-UserCreation -User $User -DomainController $OPDomainController -MailDomainDE $MailDomainDE -MailDomainFR $MailDomainFR -RothFrSecGrp $RothFrSecGrp -WorkDir $WorkDir -RRSuffix $RRSuffix -CreationType "NewUser" }
            default {
                Write-LogRecord -Logfile $Logfile -Type ERROR -Text "Couldn't determine UserType for $($User.UserPrincipalName)."
                continue
            }
        }
    }
}

New-DirectoryReplication -DomainController $OPDomainController -AdSyncSrv $AdSyncSrv
Update-Directories

### Disable Users
Disable-ExpiredUsers -DomainController $OPDomainController -TargetOuBP $TargetOuBP -TargetOuMbx $TargetOuMbx -TargetOuUserOnly $TargetOu
Revoke-DisabledAccounts -TargetOuBP $TargetOuBP -TargetOuMbx $TargetOuMbx -TargetOuUserOnly $TargetOUUsr -DisabledSG $DisabledSG -WorkDir $WorkDir -DisabledOU $DisabledOU -DomainController $OPDomainController -AlumniBox $AlumniBox -AdSyncSrv $AdSyncSrv
Remove-ExpiredAccounts -DomainController $OPDomainController -DisabledUsersOU $DisabledOU -AlumniBox $AlumniBox -PrivFileSharePath $PrivFileSharePath -DaysInArchiveUntilDeleted $DateDelete 

## Final Tasks
Write-LogRecord -Logfile $Logfile -Type INFO -Text "User manipulations done. Starting post-manipulation tasks."
$AddedOrUpdatedAdUsers = $Global:Users2add + $UsersWithUpdates | Where-Object { $_ -ne $null }
$AdUserData = foreach ($User in $AddedOrUpdatedAdUsers) { Get-ADUser -Filter {UserPrincipalName -eq '$($User.UserPrincipalName)' -and Enabled -eq $true} -Properties * -Server $OPDomainController -ErrorAction SilentlyContinue | Select-Object $UserProperties }

if ($AddedOrUpdatedAdUsers -and $AdUserData) {
    $AdUserData = New-UserAttributeEnrichment -UserList $AdUserData "AdData" 
    ### Write difference report
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "Exporting Ad User data. Create difference report if differences found"
    Find-UserUpdatedAttributes -ReferenceUserList $AdUserData -DifferenceUserList $AddedOrUpdatedAdUsers -WorkDir $WorkDir -Date $DateS -ReportPath $ReportPath -FileNamePrefix "ADuser-ExportUserAdDataAfterUpdates" -IncludeDifferenceReport $true
}
else {
    Write-LogRecord -Logfile $Logfile -Type INFO -Text "No added or updates users or all updated users were disabled. Skipping data export and difference report."
}

### Cleanup directories
Write-LogRecord -Logfile $Logfile -Type INFO -Text "Cleaning up temporary working data."
New-Cleanup -File (Get-ChildItem -Path $CSVchangePath | Sort-Object LastWriteTime -Descending | Select-Object -First 1) -WorkDir $WorkDir -ArchivePath $ArchivePath -Date $DateS -LogPath $LogPath
Remove-OldItems -Path $WorkDir -Date (Get-Date) -ItemType "WorkDir"