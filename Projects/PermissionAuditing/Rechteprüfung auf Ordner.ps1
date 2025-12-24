$Benutzer = "rgnet\felix.isler"
$NetzPfad = "\\ROTH-FILE0301\HQ"
$MaxTiefe = 3  # <-- HIER KONSTANTE ANPASSEN (0 = Root, 1 = 1 Unterebene usw.)
$Results = @()

# Fortschrittsinitialisierung
$OrdnerListe = @(Get-ChildItem -Path $NetzPfad -Directory -Depth $MaxTiefe -ErrorAction SilentlyContinue)
$GesamtOrdner = $OrdnerListe.Count
$AktuellerFortschritt = 0

try {
    Import-Module ActiveDirectory -ErrorAction Stop
    $ADUser = Get-ADUser $Benutzer.Split('\')[1] -Properties MemberOf,PrimaryGroup
    $Gruppen = $ADUser.MemberOf | ForEach-Object { (Get-ADGroup $_).Name }
    $Gruppen += (Get-ADGroup $ADUser.PrimaryGroup).Name
    $Gruppen += $Benutzer
}
catch {
    Write-Host "Info: AD-Modul nicht verfügbar - prüfe nur explizite Rechte" -ForegroundColor Yellow
    $Gruppen = @($Benutzer)
}

if (-not (Test-Path $NetzPfad)) {
    Write-Host "Fehler: Netzlaufwerk nicht gefunden!" -ForegroundColor Red
    exit
}

$OrdnerListe | ForEach-Object {
    $AktuellerFortschritt++
    $Prozent = [math]::Round(($AktuellerFortschritt / $GesamtOrdner * 100), 2)
    
    Write-Progress -Activity "Überprüfe Berechtigungen (Tiefe $MaxTiefe)" `
                   -Status "$Prozent% | Ordner $AktuellerFortschritt/$GesamtOrdner" `
                   -PercentComplete $Prozent `
                   -CurrentOperation "$($_.FullName.Replace($NetzPfad, 'M:\'))"

    try {
        $ACL = Get-Acl -Path $_.FullName -ErrorAction Stop
        $ACL.Access | Where-Object {
            $_.IdentityReference -in $Gruppen -and
            $_.FileSystemRights -notmatch "0x"
        } | ForEach-Object {
            $relativerPfad = $_.PSParentPath.Split('::')[-1].Replace($NetzPfad, 'M:\')
            $Results += [PSCustomObject]@{
                Pfadstiefe = ($relativerPfad.Split('\').Count - 3)  # M:\ = Tiefe 0
                Ordner     = $relativerPfad
                Name       = $_.PSChildName
                Berechtigung = $_.FileSystemRights
                Vererbt    = if($_.IsInherited){"Ja"}else{"Nein"}
                Identität  = $_.IdentityReference
            }
        }
    }
    catch {
        Write-Verbose "Zugriff verweigert: $($_.FullName)"
    }
}

Write-Progress -Completed -Activity "Berechtigungsprüfung"

if ($Results.Count -gt 0) {
    $Results | Sort-Object Pfadstiefe | Format-Table -AutoSize -Wrap `
        -Property Pfadstiefe, Ordner, Name, Berechtigung, Vererbt, Identität
}
else {
    Write-Host "Keine Berechtigungen in $MaxTiefe Ebenen für $Benutzer gefunden." -ForegroundColor Cyan
}
