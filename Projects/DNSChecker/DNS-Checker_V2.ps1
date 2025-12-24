<#
.SYNOPSIS
    DNS Security Audit Tool - Umfassende Analyse von Domain-Konfigurationen

.DESCRIPTION
    Dieses PowerShell-Skript führt eine detaillierte Sicherheitsanalyse einer Domain durch.
    Es prüft DNS-Konfiguration, E-Mail-Security (SPF, DKIM, DMARC), TLS/SSL-Zertifikate 
    und HTTP-Security-Header.

.PARAMETER TargetDomain
    Die zu prüfende Domain (z.B. "example.com")
    Wenn nicht angegeben, wird interaktiv nach der Domain gefragt.

.EXAMPLE
    .\DNS-Checker_V2.ps1 zompec.com
    Führt eine vollständige Sicherheitsanalyse für zompec.com durch

.EXAMPLE
    .\DNS-Checker_V2.ps1
    Startet das Skript im interaktiven Modus und fragt nach der Domain

.NOTES
    Dateiname:   DNS-Checker_V2.ps1
    Author:      SLYNET AG
    Erstellt:    2025-11-24
    Version:     2.0
    
    FEATURES:
    ✓ Domain-Registrierung (WHOIS, Nameserver)
    ✓ DNS-Konfiguration (A, AAAA, PTR, SOA, DNSSEC, CAA)
    ✓ E-Mail Security (MX, SPF, DKIM, DMARC)
    ✓ Web Security (TLS/SSL, HTTP Security Headers)
    ✓ SLYNET Nameserver-Erkennung
    ✓ Übersichtliche Tabellenausgabe mit Symbolen
    ✓ TTL-Werte in Minuten
    
    REQUIREMENTS:
    - PowerShell 5.1 oder höher
    - Internetzugang für DNS-Abfragen und WHOIS
    - Port 443 Zugriff für TLS/SSL-Prüfung

.LINK
    https://www.slynet.ch
#>

param(
    [Parameter(Mandatory = $false, Position = 0)]
    [string]$TargetDomain,

    [Parameter(Mandatory = $false)]
    [string]$DkimSelector,

    [Parameter(Mandatory = $false)]
    [string]$ExportPath
)

# ---------------------------
# Konfiguration
# ---------------------------
if ([string]::IsNullOrWhiteSpace($TargetDomain)) {
    $TargetDomain = Read-Host "Bitte Domain eingeben"
}

if ([string]::IsNullOrWhiteSpace($TargetDomain)) {
    Write-Host "Keine Domain angegeben. Das Skript wird beendet." -ForegroundColor Red
    exit
}

# Falls der User z.B. "/domain.com" eingibt, entfernen wir führende Slashes
$TargetDomain = $TargetDomain -replace '^/', '' -replace '^\\', ''

# ---------------------------
# Existenz-Check
# ---------------------------
Write-Host "Prüfe Existenz von '$TargetDomain'..." -ForegroundColor Gray
try {
    $null = Resolve-DnsName -Name $TargetDomain -Type A -ErrorAction Stop
    Write-Host "Domain gefunden." -ForegroundColor Green
}
catch {
    Write-Host "Fehler: Die Domain '$TargetDomain' konnte nicht aufgelöst werden (Existiert sie?)." -ForegroundColor Red
    exit
}

$domains = @($TargetDomain)
# Erweiterte Liste gängiger Selektoren oder benutzerdefiniert
$defaultSelectors = @("selector1", "selector2", "default", "google", "k1", "s1", "mail", "mesmtp", "ms365")
$selectors = if ($DkimSelector) { @($DkimSelector) } else { $defaultSelectors }

# ---------------------------
# Hilfsfunktionen
# ---------------------------

function TryResolve {
    param([string]$Name, [string]$Type, [string]$Server = $null, [ref]$ErrorMsg)
    try {
        if ($Server) { Resolve-DnsName -Name $Name -Type $Type -Server $Server -ErrorAction Stop }
        else { Resolve-DnsName -Name $Name -Type $Type -ErrorAction Stop }
    }
    catch {
        if ($ErrorMsg) { $ErrorMsg.Value = $_.Exception.Message }
        $null
    }
}

function GetReverseZoneIPv4 {
    param([string]$IPv4)
    if ($IPv4 -match '^\d+\.\d+\.\d+\.\d+$') {
        $parts = $IPv4.Split('.')
        [array]::Reverse($parts)
        "$($parts -join '.').in-addr.arpa"
    }
    else { $null }
}

# Simplified IPv6 reverse builder (nibble format)
function GetReverseZoneIPv6 {
    param([string]$IPv6)
    try {
        $ip = [System.Net.IPAddress]::Parse($IPv6)
        if ($ip.AddressFamily -ne 'InterNetworkV6') { return $null }
        
        $bytes = $ip.GetAddressBytes()
        $nibbles = @()
        foreach ($b in $bytes) {
            # Get high and low nibbles
            $nibbles += "{0:x}" -f (($b -shr 4) -band 0xF)
            $nibbles += "{0:x}" -f ($b -band 0xF)
        }
        [array]::Reverse($nibbles)
        ($nibbles -join '.') + ".ip6.arpa"
    }
    catch { $null }
}

function Get-SpfLookupCount {
    param([string]$Domain, [int]$Depth = 0, [System.Collections.ArrayList]$History)
    
    if ($Depth -gt 10) { return 0 } # Loop protection
    if (-not $History) { $History = New-Object System.Collections.ArrayList }
    if ($History.Contains($Domain)) { return 0 } # Loop detection
    $History.Add($Domain) | Out-Null
    
    $count = 0
    $txt = TryResolve -Name $Domain -Type TXT
    $spf = if ($txt) { ($txt | Where-Object { ($_.Strings -join '') -match 'v=spf1' }).Strings -join '' } else { $null }
    
    if (-not $spf) { return 0 }
    
    # Mechanismen parsen
    $parts = $spf -split ' '
    foreach ($part in $parts) {
        if ($part -match '^(include|redirect):([^$]+)') {
            $count++ # 1 Lookup für das Ziel
            $target = $Matches[2]
            # Rekursiv zählen
            $count += Get-SpfLookupCount -Domain $target -Depth ($Depth + 1) -History $History
        }
        elseif ($part -match '^(a|mx|ptr|exists)(\:|$)') {
            $count++ # 1 Lookup
        }
    }
    return $count
}

function Test-RblListing {
    param([string]$IP)
    if (-not ($IP -match '^\d+\.\d+\.\d+\.\d+$')) { return @() } # Nur IPv4 support für RBL
    
    $rbls = @("zen.spamhaus.org", "bl.spamcop.net", "dnsbl.manitu.net")
    $listed = @()
    
    $parts = $IP.Split('.')
    [array]::Reverse($parts)
    $revIp = $parts -join '.'
    
    foreach ($rbl in $rbls) {
        $query = "$revIp.$rbl"
        $res = TryResolve -Name $query -Type A
        if ($res) { $listed += $rbl }
    }
    return $listed
}

function GetWhois {
    param([string]$Domain)
    # 1) Hole Referral vom IANA-Server für TLD
    $tld = ($Domain -split '\.')[-1]
    $ianaServer = "whois.iana.org"
    $refServer = $null
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient($ianaServer, 43)
        $stream = $tcp.GetStream()
        $writer = New-Object System.IO.StreamWriter($stream); $writer.AutoFlush = $true
        $reader = New-Object System.IO.StreamReader($stream)
        $writer.WriteLine($tld)
        $reply = $reader.ReadToEnd()
        $tcp.Close()
        if ($reply -match 'whois:\s*(.+)') { $refServer = $Matches[1].Trim() }
    }
    catch { }

    if (-not $refServer) { $refServer = "whois.verisign-grs.com" } # Fallback für .com/.net

    # 2) Anfrage an Referral-Server für Domain
    $registrar = $null; $created = $null; $expires = $null
    try {
        $tcp2 = New-Object System.Net.Sockets.TcpClient($refServer, 43)
        $stream2 = $tcp2.GetStream()
        $writer2 = New-Object System.IO.StreamWriter($stream2); $writer2.AutoFlush = $true
        $reader2 = New-Object System.IO.StreamReader($stream2)
        $writer2.WriteLine($Domain)
        $ans = $reader2.ReadToEnd()
        $tcp2.Close()

        if ($ans -match '(Registrar|Sponsoring Registrar):\s*(.+)') { $registrar = $Matches[2].Trim() }
        if ($ans -match '(Creation Date|Registered on):\s*(.+)') { $created = $Matches[2].Trim() }
        if ($ans -match '(Expiry Date|Expiration Date|Registry Expiry Date|Renewal date):\s*(.+)') { $expires = $Matches[2].Trim() }
    }
    catch { }

    if (-not $expires -and ($tld -in "ch", "li")) {
        $expires = "nicht öffentlich (Registry-Limit)"
    }

    [PSCustomObject]@{
        Registrar = $registrar
        Created   = $created
        Expires   = $expires
        Explain   = "WHOIS zeigt Registrar und Laufzeiten; kann durch Privacy/Firewall eingeschränkt sein."
    }
}

function GetTlsInfo {
    param([string]$TargetHost)
    $result = [PSCustomObject]@{
        SubjectCN  = $null
        Issuer     = $null
        NotBefore  = $null
        NotAfter   = $null
        TlsVersion = $null
        Cipher     = $null
        San        = $null
        Explain    = "Direkte TLS-Verbindung auf Port 443. Zeigt aktives Zertifikat, Laufzeit und Protokoll."
    }
    try {
        $client = New-Object System.Net.Sockets.TcpClient($TargetHost, 443)
        $ssl = New-Object System.Net.Security.SslStream($client.GetStream(), $false, ({ $true }))
        $ssl.AuthenticateAsClient($TargetHost)
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($ssl.RemoteCertificate)
        $result.SubjectCN = ($cert.Subject -replace 'CN=', '').Split(',')[0]
        $result.Issuer = ($cert.Issuer -replace 'CN=', '').Split(',')[0]
        $result.NotBefore = $cert.NotBefore
        $result.NotAfter = $cert.NotAfter
        $result.TlsVersion = $ssl.SslProtocol.ToString()
        # CipherAlgorithm kann je nach .NET/OS verfügbar sein
        if ($ssl.CipherAlgorithm) { $result.Cipher = $ssl.CipherAlgorithm.ToString() }
        # Subject Alternative Names
        $sanExt = $cert.Extensions | Where-Object { $_.Oid.FriendlyName -eq "Subject Alternative Name" }
        if ($sanExt) { $result.San = $sanExt.Format($false) }
        $client.Close()
    }
    catch { $result.Explain += " (Verbindung fehlgeschlagen oder TLS von Proxy/CDN beeinflusst.)" }
    $result
}

function ParseDmarcDetails {
    param([string]$dmarcTxt)
    $policy = "unbekannt"; $rua = $null; $ruf = $null
    if ($dmarcTxt -match 'p=(none|quarantine|reject)') { $policy = $Matches[1] }
    if ($dmarcTxt -match 'rua=mailto:([^;]+)') { $rua = $Matches[1] }
    if ($dmarcTxt -match 'ruf=mailto:([^;]+)') { $ruf = $Matches[1] }
    [PSCustomObject]@{ Policy = $policy; RUA = $rua; RUF = $ruf }
}

function Get-IpDetails {
    param([string]$IP)
    if ([string]::IsNullOrWhiteSpace($IP)) { return $null }

    # Helper function for formatting logic
    $FormatIpInfo = {
        param($isp, $org, $cc)
        $desc = "$isp"
        if ($org -and $org -ne $isp) { $desc += " / $org" }
        $desc += " [$cc]"
        return $desc
    }

    try {
        # 1. Versuch: ip-api.com via HTTP (oft zuverlässig, aber evtl. DNS/Block-Probleme)
        $info = Invoke-RestMethod -Uri "http://ip-api.com/json/$IP" -UserAgent "DNSChecker/2.0" -ErrorAction Stop -TimeoutSec 3
        if ($info.status -eq 'fail') { throw "API Fail" }
        
        return (& $FormatIpInfo $info.isp $info.org $info.countryCode)
    }
    catch {
        # 2. Versuch: ipwho.is (Fallback, kein HTTPS nötig, free)
        try {
            # ipwho.is liefert bei Erfolg success=$true
            $info = Invoke-RestMethod -Uri "http://ipwho.is/$IP" -UserAgent "DNSChecker/2.0" -ErrorAction Stop -TimeoutSec 5
            if (-not $info.success) { return $null }
            
            return (& $FormatIpInfo $info.connection.isp $info.connection.org $info.country_code)
        }
        catch {
            return $null
        }
    }
}

# ---------------------------
# Audit pro Domain
# ---------------------------
$results = @()

foreach ($domain in $domains) {

    # Autoritative NS
    $nsErr = $null
    $nsResp = TryResolve -Name $domain -Type NS -ErrorMsg ([ref]$nsErr)
    $nsHosts = if ($nsResp) { $nsResp } else { @() }

    # A / AAAA inkl. TTL
    $aErr = $null; $aaaaErr = $null
    $aResp = TryResolve -Name $domain -Type A -ErrorMsg ([ref]$aErr)
    $aaaaResp = TryResolve -Name $domain -Type AAAA -ErrorMsg ([ref]$aaaaErr)

    # Web Hoster ermitteln (via A-Record IP)
    $webHoster = "unbekannt"
    if ($aResp -and $aResp.IPAddress) {
        $webHoster = Get-IpDetails -IP $aResp.IPAddress[0]
        if (-not $webHoster) { $webHoster = "Konnte nicht ermittelt werden" }
    }

    # MX inkl. TTL
    $mxErr = $null
    $mxResp = TryResolve -Name $domain -Type MX -ErrorMsg ([ref]$mxErr)

    # Mail Hoster ermitteln (via MX IP)
    $mailHoster = "unbekannt"
    if ($mxResp) {
        $topMx = $mxResp | Sort-Object Preference | Select-Object -First 1
        if ($topMx.Exchange) {
            # IP des Mailservers auflösen
            $mxIpRes = TryResolve -Name $topMx.Exchange -Type A
            if ($mxIpRes -and $mxIpRes.IPAddress) {
                $mailHoster = Get-IpDetails -IP $mxIpRes.IPAddress[0]
            }
        }
        if (-not $mailHoster -or $mailHoster -eq "unbekannt") { $mailHoster = "Konnte nicht ermittelt werden" }
    }

    # TXT: SPF + DMARC
    $txtErr = $null; $dmarcErr = $null
    $txtResp = TryResolve -Name $domain -Type TXT -ErrorMsg ([ref]$txtErr)
    $spf = if ($txtResp) { ($txtResp | Where-Object { ($_.Strings -join '') -match 'v=spf1' }).Strings -join '' } else { @() }
    
    # SPF Lookup-Count Check
    $spfCount = 0
    if ($spf) {
        $spfCount = Get-SpfLookupCount -Domain $domain
    }
    $dmarcResp = TryResolve -Name ("_dmarc." + $domain) -Type TXT -ErrorMsg ([ref]$dmarcErr)
    $dmarc = if ($dmarcResp) { ($dmarcResp | Where-Object { ($_.Strings -join '') -match 'v=DMARC1' }).Strings -join '' } else { @() }
    $dmarcInfo = if ($dmarc) { ParseDmarcDetails -dmarcTxt $dmarc } else { [PSCustomObject]@{Policy = "leer"; RUA = $null; RUF = $null } }

    # MTA-STS (TXT)
    $mtaStsErr = $null
    $mtaStsResp = TryResolve -Name ("_mta-sts." + $domain) -Type TXT -ErrorMsg ([ref]$mtaStsErr)
    $mtaSts = if ($mtaStsResp) { ($mtaStsResp | Where-Object { ($_.Strings -join '') -match 'v=STSv1' }).Strings -join '' } else { "nicht vorhanden" }

    # SMTP-TLS Reporting (TXT)
    $tlsRptErr = $null
    $tlsRptResp = TryResolve -Name ("_smtp._tls." + $domain) -Type TXT -ErrorMsg ([ref]$tlsRptErr)
    $tlsRpt = if ($tlsRptResp) { ($tlsRptResp | Where-Object { ($_.Strings -join '') -match 'v=TLSRPTv1' }).Strings -join '' } else { "nicht vorhanden" }

    # BIMI (TXT)
    $bimiErr = $null
    $bimiResp = TryResolve -Name ("default._bimi." + $domain) -Type TXT -ErrorMsg ([ref]$bimiErr)
    $bimi = if ($bimiResp) { ($bimiResp | Where-Object { ($_.Strings -join '') -match 'v=BIMI1' }).Strings -join '' } else { "nicht vorhanden" }

    # DKIM: Selector prüfen
    $dkimStatus = "nicht vorhanden"; $dkimSelectorsFound = @()
    foreach ($sel in $selectors) {
        $dkimErr = $null
        $d = TryResolve -Name "$sel._domainkey.$domain" -Type TXT -ErrorMsg ([ref]$dkimErr)
        if ($d -and ($d | Where-Object { $_.Strings -match '^v=DKIM1' })) { $dkimStatus = "vorhanden"; $dkimSelectorsFound += $sel }
    }

    # CAA (nur wenn unterstützt)
    $caaErr = $null
    $caaResp = $null
    try {
        $caaResp = TryResolve -Name $domain -Type CAA -ErrorMsg ([ref]$caaErr)
    }
    catch {
        $caaErr = "CAA-Abfrage nicht unterstützt (PowerShell-Version zu alt)"
    }

    # DNSSEC (DS)
    $dsErr = $null
    $dsResp = TryResolve -Name $domain -Type DS -ErrorMsg ([ref]$dsErr)
    $dnssecEnabled = if ($dsResp) { "aktiv (DS vorhanden)" } else { "nicht aktiv/kein DS" }

    # RBL Check (Mailserver IP)
    $blacklistResult = "nicht geprüft"
    if ($mxResp -and $mxIpRes -and $mxIpRes.IPAddress) {
        $mxIp = $mxIpRes.IPAddress[0]
        Write-Host "  Prüfe Blacklists für Mailserver ($mxIp)..." -ForegroundColor DarkGray
        $listed = Test-RblListing -IP $mxIp
        if ($listed.Count -eq 0) { $blacklistResult = "sauber (IP: $mxIp)" }
        else { $blacklistResult = "GELISTET auf: " + ($listed -join ", ") }
    }

    # SOA
    $soaErr = $null
    $soaResp = TryResolve -Name $domain -Type SOA -ErrorMsg ([ref]$soaErr)
    $soaInfo = if ($soaResp) {
        $r = $soaResp[0]
        # TimeSpan-Werte korrekt auslesen
        $refresh = if ($r.RefreshInterval) { 
            $sec = [int]$r.RefreshInterval.TotalSeconds
            if ($sec -gt 0) { "$($sec)s" } else { "—" }
        }
        else { "—" }
        $retry = if ($r.RetryDelay) { 
            $sec = [int]$r.RetryDelay.TotalSeconds
            if ($sec -gt 0) { "$($sec)s" } else { "—" }
        }
        else { "—" }
        $expire = if ($r.ExpireLimit) { 
            $sec = [int]$r.ExpireLimit.TotalSeconds
            if ($sec -gt 0) { "$($sec)s" } else { "—" }
        }
        else { "—" }
        $minTtl = if ($r.MinimumTtl) { 
            $sec = [int]$r.MinimumTtl.TotalSeconds
            if ($sec -gt 0) { "$($sec)s" } else { "—" }
        }
        else { "—" }
        "Primary=$($r.PrimaryServer); Serial=$($r.SerialNumber); Admin=$($r.NameAdministrator); Refresh=$refresh; Retry=$retry; Expire=$expire; MinTTL=$minTtl"
    }
    else { "leer" }

    # PTR (für jede IP)
    $ptrList = @()
    if ($aResp -and $aResp.IPAddress) {
        foreach ($a in $aResp.IPAddress) {
            $rev = GetReverseZoneIPv4 -IPv4 $a
            if ($rev) { 
                $ptr = TryResolve -Name $rev -Type PTR
                if ($ptr) { $ptrList += $ptr.PtrDomainName }
            }
        }
    }
    if ($aaaaResp -and $aaaaResp.IPAddress) {
        foreach ($aaaa in $aaaaResp.IPAddress) {
            $rev6 = GetReverseZoneIPv6 -IPv6 $aaaa
            if ($rev6) { 
                $ptr6 = TryResolve -Name $rev6 -Type PTR
                if ($ptr6) { $ptrList += $ptr6.PtrDomainName }
            }
        }
    }
    if ($ptrList.Count -eq 0) { $ptrList = @("leer") }

    # WHOIS
    $whois = GetWhois -Domain $domain

    # TLS / Zertifikat
    $tls = GetTlsInfo -TargetHost $domain

    # HTTP-Security-Header (HEAD)
    $secHeaders = [PSCustomObject]@{
        HSTS = $null; CSP = $null; XFrame = $null; XCTO = $null; Referrer = $null; Permissions = $null
        Explain = "HTTP-Header erhöhen Browser-Sicherheit (HSTS, CSP usw.)."
    }
    try {
        $resp = Invoke-WebRequest -Uri ("https://" + $domain) -Method Head -UseBasicParsing -TimeoutSec 20
        $h = $resp.Headers
        $secHeaders.HSTS = $h["Strict-Transport-Security"]
        $secHeaders.CSP = $h["Content-Security-Policy"]
        $secHeaders.XFrame = $h["X-Frame-Options"]
        $secHeaders.XCTO = $h["X-Content-Type-Options"]
        $secHeaders.Referrer = $h["Referrer-Policy"]
        $secHeaders.Permissions = $h["Permissions-Policy"]
    }
    catch { $secHeaders.Explain += " (HEAD fehlgeschlagen: $($_.Exception.Message))" }

    # Zusammenstellen
    $obj = [PSCustomObject]@{
        Domain                 = $domain

        WHOIS_Registrar        = $whois.Registrar
        WHOIS_Expires          = $whois.Expires
        Explain_WHOIS          = $whois.Explain

        NS_Records             = if ($nsResp) { ($nsResp.NameHost -join ", ") } else { "Fehler: $nsErr" }
        Explain_NS             = "Autoritative Nameserver, welche die Zone ausliefern."

        A_Addresses            = if ($aResp) { ($aResp.IPAddress -join ", ") } else { "leer oder Fehler: $aErr" }
        A_TTL                  = if ($aResp) { ($aResp[0].TTL) } else { $null }
        Explain_A              = "IPv4-Ziel des Hostings (TTL = Caching-Dauer)."
        Web_Hoster             = $webHoster

        AAAA_Addresses         = if ($aaaaResp -and $aaaaResp.IPAddress) { ($aaaaResp.IPAddress -join ", ") } else { "leer" }
        AAAA_TTL               = if ($aaaaResp -and $aaaaResp.IPAddress) { ($aaaaResp[0].TTL) } else { $null }
        Explain_AAAA           = "IPv6-Ziel des Hostings (falls vorhanden)."

        MX_Records             = if ($mxResp) { ($mxResp | Sort-Object Preference | ForEach-Object { if ($_.Exchange) { "$($_.Preference) $($_.Exchange)" } } | Where-Object { $_ }) -join ", " } else { "leer oder Fehler: $mxErr" }
        MX_TTL                 = if ($mxResp) { ($mxResp[0].TTL) } else { $null }
        Explain_MX             = "Mail-Empfangsserver inkl. Priorität (tiefer = bevorzugt)."
        Mail_Hoster            = $mailHoster
        Blacklist_Status       = $blacklistResult

        SPF                    = if ($spf) { $spf } else { "leer (oder Fehler: $txtErr)" }
        SPF_Lookups            = if ($spf) { "$spfCount / 10" } else { "—" }
        Explain_SPF            = "Lookups: Anzahl DNS-Abfragen im SPF (Limit: 10). Zu viele machen SPF ungültig."

        DKIM_Status            = $dkimStatus
        DKIM_Selectors         = if ($dkimSelectorsFound.Count -gt 0) { ($dkimSelectorsFound -join ", ") } else { "—" }
        Explain_DKIM           = "Digitale Signatur von ausgehenden Mails; Selector benennt den verwendeten Schlüssel."

        DMARC                  = if ($dmarc) { $dmarc } else { "leer (oder Fehler: $dmarcErr)" }
        DMARC_Policy           = $dmarcInfo.Policy
        DMARC_RUA              = $dmarcInfo.RUA
        DMARC_RUF              = $dmarcInfo.RUF
        Explain_DMARC          = "Empfänger‑Policy (none/quarantine/reject) und Reporting‑Adressen für Auswertungen."

        MTA_STS                = $mtaSts
        Explain_MTA_STS        = "Erzwingt TLS-Verschlüsselung für eingehende E-Mails (modern Standard)."

        TLS_RPT                = $tlsRpt
        Explain_TLS_RPT        = "Reporting-Adresse für TLS-Verbindungsfehler bei E-Mails."

        BIMI                   = $bimi
        Explain_BIMI           = "Brand Indicators: Zeigt Firmenlogo in E-Mail-Clients an (benötigt DMARC reject/quarantine)."

        CAA                    = if ($caaResp) { ($caaResp | ForEach-Object { "$($_.Flags) $($_.Tag) $($_.Value)" }) -join ", " } else { if ($caaErr -match "nicht unterstützt") { "nicht verfügbar (PowerShell zu alt)" } else { "leer" } }
        Explain_CAA            = "Legt fest, welche Zertifizierungsstellen Zertifikate ausstellen dürfen."

        DNSSEC                 = $dnssecEnabled
        Explain_DNSSEC         = "Schützt DNS mittels Signaturen; DS‑Record am Parent zeigt aktivierte Signierung."

        SOA                    = $soaInfo
        Explain_SOA            = "Zonen‑Stammdatensatz (Serial + Timings für Transfer/Cache)."

        PTR                    = if ($ptrList.Count -eq 0 -or $ptrList[0] -eq "leer") { "leer" } else { ($ptrList -join ", ") }
        Explain_PTR            = "Reverse DNS für IPs (wichtig für Mail‑Reputation)."

        TLS_SubjectCN          = $tls.SubjectCN
        TLS_Issuer             = $tls.Issuer
        TLS_ValidTo            = $tls.NotAfter
        TLS_Version            = $tls.TlsVersion
        TLS_Cipher             = $tls.Cipher
        TLS_SAN                = $tls.San
        Explain_TLS            = $tls.Explain

        SecHeaders_HSTS        = if ($secHeaders.HSTS) { $secHeaders.HSTS } else { "nicht vorhanden" }
        SecHeaders_CSP         = if ($secHeaders.CSP) { $secHeaders.CSP } else { "nicht vorhanden" }
        SecHeaders_XFrame      = if ($secHeaders.XFrame) { $secHeaders.XFrame } else { "nicht vorhanden" }
        SecHeaders_XCTO        = if ($secHeaders.XCTO) { $secHeaders.XCTO } else { "nicht vorhanden" }
        SecHeaders_Referrer    = if ($secHeaders.Referrer) { $secHeaders.Referrer } else { "nicht vorhanden" }
        SecHeaders_Permissions = if ($secHeaders.Permissions) { $secHeaders.Permissions } else { "nicht vorhanden" }
        Explain_SecHeaders     = $secHeaders.Explain

        CheckedAtUtc           = (Get-Date).ToUniversalTime().ToString("yyyy-MM-dd HH:mm:ss 'UTC'")
    }

    if ($nsResp -and ($nsResp.NameHost | Where-Object { $_ -match "ch-inter\.net" -or $_ -match "dns\.sui-inter\.net" -or $_ -match "metanet\.ch" })) {
        $obj.Explain_NS += " (Wahrscheinlich durch SLYNET verwaltet)"
    }

    $results += $obj
}

# ---------------------------
# Ausgabe (Tabellenformat - Enhanced)
# ---------------------------
# Helper function for row creation with enhanced formatting
function New-CheckRow {
    param($Check, $Value, $Explain, $Category, $Priority = "Normal")
    
    $status = "OK"
    $symbol = "✓"
    $outVal = $Value
    
    # Enhanced status detection with symbols
    if ($outVal -match "Fehler: (.+)" -or $outVal -match "GELISTET" -or ($Check -eq "SPF Lookups" -and [int]($outVal.Split('/')[0].Trim()) -gt 10)) {
        $status = "ERROR"
        $symbol = "✗"
    }
    elseif ($outVal -match "leer" -or $outVal -match "MISSING" -or $outVal -eq "—" -or $outVal -match "Policy: leer" -or $outVal -match "Konnte nicht ermittelt werden" -or $outVal -match "nicht öffentlich" -or $outVal -match "nicht geprüft") {
        $status = "EMPTY"
        $symbol = "○"
    }
    elseif ($outVal -match "nicht aktiv" -or $outVal -match "nicht vorhanden" -or $outVal -match "nicht konfiguriert") {
        $status = "INACTIVE"
        $symbol = "⚠"
    }
    elseif ($outVal -match "vorhanden" -or $outVal -match "aktiv") {
        $status = "OK"
        $symbol = "✓"
    }
    
    [PSCustomObject]@{
        Category   = $Category
        Check      = $Check
        Value      = $outVal
        Status     = $symbol
        StatusText = $status
        Priority   = $Priority
        Info       = $Explain
    }
}

function Write-SectionHeader {
    param($Title)
    Write-Host ""
    Write-Host "╔═══════════════════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host ("║  " + $Title.PadRight(77) + "║") -ForegroundColor Cyan
    Write-Host "╚═══════════════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

function Write-ColoredValue {
    param(
        [string]$Value,
        [string]$Status
    )
    
    # Handle null or empty values
    if ([string]::IsNullOrWhiteSpace($Value)) {
        Write-Host "leer" -ForegroundColor DarkYellow
        return
    }
    
    # Teile den Wert in Komponenten auf und färbe sie intelligent
    $parts = $Value -split '\|'
    
    $isFirst = $true
    foreach ($part in $parts) {
        if (-not $isFirst) {
            Write-Host " | " -ForegroundColor DarkGray -NoNewline
        }
        $isFirst = $false
        
        $part = $part.Trim()
        
        # IP-Adressen in Cyan
        if ($part -match '^\d+\.\d+\.\d+\.\d+$') {
            Write-Host $part -ForegroundColor Cyan -NoNewline
        }
        # IPv6 in Cyan
        elseif ($part -match '^[0-9a-fA-F:]+$' -and $part.Contains(':')) {
            Write-Host $part -ForegroundColor Cyan -NoNewline
        }
        # TTL-Werte hervorheben
        elseif ($part -match 'TTL:\s*(.+)') {
            $ttlValue = $Matches[1]
            Write-Host "TTL: " -NoNewline
            # Niedrige TTL warnen
            if ($ttlValue -match '(\d+\.?\d*)min' -and [double]$Matches[1] -lt 5) {
                Write-Host $ttlValue -ForegroundColor Yellow -NoNewline
            }
            else {
                Write-Host $ttlValue -ForegroundColor Green -NoNewline
            }
        }
        # Datum-Werte
        elseif ($part -match '^\d{4}-\d{2}-\d{2}' -or $part -match 'Läuft ab:') {
            if ($part -match 'Läuft ab:\s*(.+)') {
                Write-Host "Läuft ab: " -NoNewline
                Write-Host $Matches[1] -ForegroundColor Magenta -NoNewline
            }
            else {
                Write-Host $part -ForegroundColor Magenta -NoNewline
            }
        }
        # Registrar
        elseif ($part -match 'Registrar:\s*(.+)') {
            Write-Host "Registrar: " -NoNewline
            Write-Host $Matches[1] -ForegroundColor Yellow -NoNewline
        }
        # Domain-Namen (enthalten .com, .net, etc.)
        elseif ($part -match '([a-z0-9-]+\.[a-z]{2,})') {
            Write-Host $part -ForegroundColor Cyan -NoNewline
        }
        # "leer", "nicht vorhanden", etc.
        elseif ($part -match '^(leer|nicht vorhanden|nicht konfiguriert)$') {
            Write-Host $part -ForegroundColor DarkYellow -NoNewline
        }
        # "aktiv"
        elseif ($part -match 'aktiv') {
            Write-Host $part -ForegroundColor Green -NoNewline
        }
        # SPF/DKIM/DMARC Records
        elseif ($part -match '^v=(spf1|DKIM1|DMARC1)') {
            Write-Host $part -ForegroundColor Green -NoNewline
        }
        # Fehler
        elseif ($part -match '^Fehler:') {
            Write-Host $part -ForegroundColor Red -NoNewline
        }
        # Default basierend auf Status
        else {
            $color = switch ($Status) {
                "OK" { "White" }
                "ERROR" { "Red" }
                "EMPTY" { "DarkYellow" }
                "INACTIVE" { "Yellow" }
                default { "White" }
            }
            Write-Host $part -ForegroundColor $color -NoNewline
        }
    } # End of Write-ColoredValue logic (if/else block)
}

function Show-SecurityAssessment {
    param($r)

    Write-Host "╔═══════════════════════════════════════════════════════════════════════════════╗" -ForegroundColor Magenta
    Write-Host "║  SICHERHEITSBEWERTUNG & EMPFEHLUNGEN                                          ║" -ForegroundColor Magenta
    Write-Host "╚═══════════════════════════════════════════════════════════════════════════════╝" -ForegroundColor Magenta
    Write-Host ""

    # Score berechnen (max 100 Punkte)
    $score = 0
    $maxScore = 100
    $positive = @()
    $warnings = @()
    $critical = @()
    $recommendations = @()

    # DNSSEC (15 Punkte)
    if ($r.DNSSEC -match "aktiv") {
        $score += 15
        $positive += "DNSSEC aktiv → Domain geschützt gegen DNS-Manipulation"
    }
    else {
        $critical += "DNSSEC fehlt → Domain anfällig für DNS-Spoofing"
        $recommendations += @{Priority = "KRITISCH"; Text = "DNSSEC bei Ihrem DNS-Provider aktivieren" }
    }

    # SPF (15 Punkte)
    if ($r.SPF -notmatch "leer" -and $r.SPF -match "v=spf1") {
        # SPF Exists Score
        $score += 10
        $positive += "SPF konfiguriert → Schutz gegen einfaches E-Mail-Spoofing"
    
        # SPF Lookups
        $lookups = [int]($r.SPF_Lookups.Split('/')[0].Trim())
        if ($lookups -le 10) {
            $score += 5
            $positive += "SPF Lookups im Limit ($lookups/10) → Regelkonforme Konfiguration"
        }
        else {
            $critical += "SPF Lookups überschritten ($lookups/10) → Record ist UNGÜLTIG und wird ignoriert!"
            $recommendations += @{Priority = "KRITISCH"; Text = "SPF aufräumen/flattening: Zu viele DNS-Lookups ($lookups > 10)" }
        }

        # Zusätzliche SPF-Analyse
        if ($r.SPF -match "-all") {
            $score += 5
            $positive += "SPF mit hardfail (-all) → Strenge Absender-Validierung"
        }
        elseif ($r.SPF -match "~all") {
            $warnings += "SPF mit softfail (~all) → Schwächere Policy, -all empfohlen"
            $recommendations += @{Priority = "MITTEL"; Text = "SPF auf hardfail (-all) umstellen für besseren Schutz" }
        }
    }
    else {
        $critical += "SPF fehlt → Keine Absender-Validierung für E-Mails"
        $recommendations += @{Priority = "HOCH"; Text = "SPF-Record einrichten (mindestens: v=spf1 mx -all)" }
    }

    # DKIM (15 Punkte)
    if ($r.DKIM_Status -eq "vorhanden") {
        $score += 15
        $positive += "DKIM konfiguriert → E-Mail-Authentifizierung mit digitaler Signatur"
    }
    else {
        $warnings += "DKIM fehlt → E-Mails können leichter gefälscht werden"
        $recommendations += @{Priority = "HOCH"; Text = "DKIM aktivieren für E-Mail-Signierung" }
    }

    # DMARC (20 Punkte)
    if ($r.DMARC_Policy -and $r.DMARC_Policy -ne "leer" -and $r.DMARC_Policy -ne "unbekannt") {
        if ($r.DMARC_Policy -eq "reject") {
            $score += 20
            $positive += "DMARC mit reject-Policy → Maximaler Schutz gegen E-Mail-Spoofing"
        }
        elseif ($r.DMARC_Policy -eq "quarantine") {
            $score += 15
            $positive += "DMARC mit quarantine-Policy → Guter Schutz gegen E-Mail-Spoofing"
            $recommendations += @{Priority = "NIEDRIG"; Text = "DMARC auf 'reject' erhöhen für maximalen Schutz" }
        }
        elseif ($r.DMARC_Policy -eq "none") {
            $score += 5
            $warnings += "DMARC nur im Monitoring-Modus (none) → Keine aktive Abwehr"
            $recommendations += @{Priority = "MITTEL"; Text = "DMARC auf 'quarantine' oder 'reject' umstellen" }
        }
    }
    else {
        $critical += "DMARC fehlt → Keine Policy für gefälschte E-Mails"
        $recommendations += @{Priority = "HOCH"; Text = "DMARC konfigurieren (empfohlen: p=quarantine mit RUA-Reporting)" }
    }

    # TLS/SSL (10 Punkte)
    if ($r.TLS_SubjectCN) {
        $score += 10
        $positive += "TLS/SSL aktiv → Verschlüsselte Verbindungen"
    
        # Zertifikats-Ablauf prüfen
        if ($r.TLS_ValidTo) {
            $daysUntilExpiry = ([DateTime]$r.TLS_ValidTo - (Get-Date)).Days
            if ($daysUntilExpiry -lt 30) {
                $warnings += "TLS-Zertifikat läuft in $daysUntilExpiry Tagen ab"
                $recommendations += @{Priority = "HOCH"; Text = "TLS-Zertifikat erneuern (läuft bald ab)" }
            }
        }

        # TLS Version prüfen
        if ($r.TLS_Version -match "Tls12|Tls13") {
            # OK
        }
        else {
            $warnings += "Veraltetes TLS-Protokoll ($($r.TLS_Version)) → Unsicher"
            $recommendations += @{Priority = "KRITISCH"; Text = "Webserver auf TLS 1.2 oder 1.3 aktualisieren" }
        }
    }
    else {
        $warnings += "TLS/SSL-Verbindung fehlgeschlagen → Prüfen Sie die Webserver-Konfiguration"
        $recommendations += @{Priority = "MITTEL"; Text = "TLS/SSL-Zertifikat überprüfen und aktivieren" }
    }

    # Security Headers (10 Punkte)
    $headerScore = 0
    if ($r.SecHeaders_HSTS -and $r.SecHeaders_HSTS -ne "nicht vorhanden") { $headerScore += 3 }
    if ($r.SecHeaders_CSP -and $r.SecHeaders_CSP -ne "nicht vorhanden") { $headerScore += 3 }
    if ($r.SecHeaders_XFrame -and $r.SecHeaders_XFrame -ne "nicht vorhanden") { $headerScore += 2 }
    if ($r.SecHeaders_XCTO -and $r.SecHeaders_XCTO -ne "nicht vorhanden") { $headerScore += 2 }

    $score += $headerScore

    if ($headerScore -eq 10) {
        $positive += "Alle wichtigen Security Headers konfiguriert → Optimale Browser-Sicherheit"
    }
    elseif ($headerScore -gt 5) {
        $positive += "Einige Security Headers konfiguriert → Basis-Browser-Sicherheit vorhanden"
        $warnings += "Nicht alle Security Headers gesetzt → Browser-Sicherheit verbesserungswürdig"
        $recommendations += @{Priority = "MITTEL"; Text = "Fehlende Security Headers hinzufügen (HSTS, CSP, X-Frame-Options)" }
    }
    else {
        $warnings += "Security Headers fehlen größtenteils → Browser-Sicherheit nicht optimiert"
        $recommendations += @{Priority = "MITTEL"; Text = "Security Headers konfigurieren (mindestens: HSTS, X-Frame-Options, X-Content-Type-Options)" }
    }

    # RBL / Blacklist (20 Punkte Abzug bei Listing)
    if ($r.Blacklist_Status -match "GELISTET") {
        $score -= 20
        $critical += "Mailserver Blacklisted! ($r.Blacklist_Status) → Emails werden blockiert"
        $recommendations += @{Priority = "KRITISCH"; Text = "Delisting bei den betroffenen Blacklists beantragen (Check IP Reputation)" }
    }
    elseif ($r.Blacklist_Status -match "sauber") {
        $score += 5
        $positive += "Mailserver IP clean (nicht auf Spam-Listen)"
    }

    # PTR Records (5 Punkte)
    if ($r.PTR -and $r.PTR -ne "leer") {
        $score += 5
        $positive += "PTR Records vorhanden → Verbessert E-Mail-Reputation"
    }
    else {
        $warnings += "PTR Records fehlen → Kann E-Mail-Zustellung beeinträchtigen"
        $recommendations += @{Priority = "NIEDRIG"; Text = "PTR Records (Reverse DNS) für Mail-Server konfigurieren" }
    }

    # CAA (5 Punkte)
    if ($r.CAA -and $r.CAA -ne "leer" -and $r.CAA -notmatch "nicht verfügbar") {
        $score += 5
        $positive += "CAA Records konfiguriert → Kontrolle über Zertifikatsaussteller"
    }
    else {
        $warnings += "CAA Records fehlen → Jede CA kann Zertifikate ausstellen"
        $recommendations += @{Priority = "NIEDRIG"; Text = "CAA Records hinzufügen zur Kontrolle der Zertifikatsaussteller" }
    }

    # MTA-STS (5 Punkte)
    if ($r.MTA_STS -ne "nicht vorhanden") {
        $score += 5
        $positive += "MTA-STS konfiguriert → Sicherer Mail-Transport erzwungen"
    }
    else {
        $recommendations += @{Priority = "NIEDRIG"; Text = "MTA-STS und TLS-RPT für bessere Mail-Security einrichten" }
    }

    # BIMI (Bonus)
    if ($r.BIMI -ne "nicht vorhanden") {
        $positive += "BIMI konfiguriert → Markenlogo wird in E-Mails angezeigt"
    }

    # TTL-Warnung (A-TTL prüfen)
    $aTtlMin = $null
    if ($r.A_TTL) {
        if ($r.A_TTL -is [timespan]) { $min = $r.A_TTL.TotalMinutes } 
        else { $min = [int]$r.A_TTL / 60 } # Fallback falls Sek
        $aTtlMin = $min
        
        if ($min -lt 5) {
            $warnings += "Sehr niedrige TTL ($($min)min) → Erhöhte DNS-Last und potenzielle Performance-Probleme"
            $recommendations += @{Priority = "NIEDRIG"; Text = "TTL auf mindestens 5 Minuten (300s) erhöhen" }
        }
    }

    # Score-Bewertung
    $scorePercent = [math]::Round(($score / $maxScore) * 100, 0)
    $rating = if ($scorePercent -ge 90) { "Ausgezeichnet" }
    elseif ($scorePercent -ge 75) { "Gut" }
    elseif ($scorePercent -ge 60) { "Befriedigend" }
    elseif ($scorePercent -ge 40) { "Verbesserungswürdig" }
    else { "Kritisch" }

    $ratingColor = if ($scorePercent -ge 75) { "Green" }
    elseif ($scorePercent -ge 60) { "Yellow" }
    else { "Red" }

    # Ausgabe
    Write-Host "  Sicherheits-Score: " -NoNewline
    Write-Host "$scorePercent/100" -ForegroundColor $ratingColor -NoNewline
    Write-Host " ($rating)" -ForegroundColor $ratingColor
    Write-Host ""

    if ($positive.Count -gt 0) {
        Write-Host "  ✓ POSITIV:" -ForegroundColor Green
        foreach ($item in $positive) {
            Write-Host "    • $item" -ForegroundColor White
        }
        Write-Host ""
    }

    if ($warnings.Count -gt 0) {
        Write-Host "  ⚠ WARNUNGEN:" -ForegroundColor Yellow
        foreach ($item in $warnings) {
            Write-Host "    • $item" -ForegroundColor White
        }
        Write-Host ""
    }

    if ($critical.Count -gt 0) {
        Write-Host "  ✗ KRITISCH:" -ForegroundColor Red
        foreach ($item in $critical) {
            Write-Host "    • $item" -ForegroundColor White
        }
        Write-Host ""
    }

    if ($recommendations.Count -gt 0) {
        Write-Host "  💡 EMPFEHLUNGEN (nach Priorität):" -ForegroundColor Cyan
    
        # Nach Priorität sortieren: KRITISCH -> HOCH -> MITTEL -> NIEDRIG
        $prioOrder = @{ "KRITISCH" = 0; "HOCH" = 1; "MITTEL" = 2; "NIEDRIG" = 3 }
        $sortedRecs = $recommendations | Sort-Object { $prioOrder[$_.Priority] }
    
        foreach ($rec in $sortedRecs) {
            $prioColor = switch ($rec.Priority) {
                "KRITISCH" { "Red" }
                "HOCH" { "Yellow" }
                "MITTEL" { "Cyan" }
                "NIEDRIG" { "Gray" }
            }
            Write-Host "    [" -NoNewline
            Write-Host $rec.Priority -ForegroundColor $prioColor -NoNewline
            Write-Host "] $($rec.Text)" -ForegroundColor White
        }
        Write-Host ""
    }

    Write-Host ("═" * 90) -ForegroundColor Magenta
    Write-Host ""
}

# ---------------------------
# HAUPTAUSFÜHRUNG (Anzeige)
# ---------------------------

foreach ($r in $results) {
    Write-Host "============================" -ForegroundColor Cyan
    Write-Host " REPORT FÜR: $($r.Domain)" -ForegroundColor Cyan
    Write-Host "============================" -ForegroundColor Cyan
    Write-Host ""

    # --- Sektionen definieren ---
    $sections = [ordered]@{
        "DOMAIN REGISTRIERUNG & WHOIS" = @(
            @{ Check = "Registrar"; Val = $r.WHOIS_Registrar; Expl = $r.Explain_WHOIS },
            @{ Check = "Läuft ab"; Val = $r.WHOIS_Expires; Expl = "Ablaufdatum der Domain" }
        )
        "DNS INFRASTRUKTUR"            = @(
            @{ Check = "Nameserver"; Val = $r.NS_Records; Expl = $r.Explain_NS },
            @{ Check = "Hosting IPv4 (A)"; Val = "$($r.A_Addresses) | TTL: $($r.A_TTL)"; Expl = $r.Explain_A },
            @{ Check = "Web Hoster (ISP)"; Val = $r.Web_Hoster; Expl = "Provider hinter der Web-IP" },
            @{ Check = "Hosting IPv6 (AAAA)"; Val = $(if ($r.AAAA_Addresses -ne "leer") { "$($r.AAAA_Addresses) | TTL: $($r.AAAA_TTL)" } else { "leer" }); Expl = $r.Explain_AAAA },
            @{ Check = "SOA Record"; Val = $r.SOA; Expl = $r.Explain_SOA },
            @{ Check = "DNSSEC"; Val = $r.DNSSEC; Expl = $r.Explain_DNSSEC }
        )
        "E-MAIL SECURITY"              = @(
            @{ Check = "Mailserver (MX)"; Val = "$($r.MX_Records) | TTL: $($r.MX_TTL)"; Expl = $r.Explain_MX },
            @{ Check = "Mail Hoster (ISP)"; Val = $r.Mail_Hoster; Expl = "Provider hinter dem primären MX-Record" },
            @{ Check = "Blacklist Check"; Val = $r.Blacklist_Status; Expl = "Steht die Mailserver-IP auf Spam-Listen (RBL)?" },
            @{ Check = "SPF Record"; Val = $r.SPF; Expl = "Definiert erlaubte Mail-Versender" },
            @{ Check = "SPF Lookups"; Val = $r.SPF_Lookups; Expl = $r.Explain_SPF },
            @{ Check = "DKIM Status"; Val = "$($r.DKIM_Status) | Selectors: $($r.DKIM_Selectors)"; Expl = $r.Explain_DKIM },
            @{ Check = "DMARC Record"; Val = $r.DMARC; Expl = $r.Explain_DMARC },
            @{ Check = "DMARC Policy"; Val = "Policy: $($r.DMARC_Policy) | RUA: $($r.DMARC_RUA)"; Expl = "Durchsetzung und Reporting" },
            @{ Check = "MTA-STS"; Val = $r.MTA_STS; Expl = $r.Explain_MTA_STS },
            @{ Check = "TLS Reporting"; Val = $r.TLS_RPT; Expl = $r.Explain_TLS_RPT },
            @{ Check = "BIMI Record"; Val = $r.BIMI; Expl = $r.Explain_BIMI },
            @{ Check = "PTR (Reverse DNS)"; Val = $r.PTR; Expl = $r.Explain_PTR }
        )
        "WEB & ZERTIFIKATE"            = @(
            @{ Check = "TLS Zertifikat für"; Val = $r.TLS_SubjectCN; Expl = $r.Explain_TLS },
            @{ Check = "Aussteller (Issuer)"; Val = $r.TLS_Issuer; Expl = "Zertifizierungsstelle" },
            @{ Check = "Gültig bis"; Val = $r.TLS_ValidTo; Expl = "Ablaufdatum des Zertifikats" },
            @{ Check = "TLS Version"; Val = "$($r.TLS_Version) | Cipher: $($r.TLS_Cipher)"; Expl = "Verschlüsselungsprotokoll" },
            @{ Check = "CAA Record"; Val = $r.CAA; Expl = $r.Explain_CAA },
            @{ Check = "HSTS"; Val = $r.SecHeaders_HSTS; Expl = "Erzwingt HTTPS Verbindungen" },
            @{ Check = "Security Headers"; Val = "CSP: $($r.SecHeaders_CSP) | XFrame: $($r.SecHeaders_XFrame) | XCTO: $($r.SecHeaders_XCTO)"; Expl = "Zusätzliche Browser-Schutzmechanismen" }
        )
    }

    # --- Tabelle ausgeben ---
    foreach ($secTitle in $sections.Keys) {
        Write-SectionHeader $secTitle
        
        $rows = $sections[$secTitle]
        foreach ($item in $rows) {
            # CheckRow-Objekt erstellen für Status-Ermittlung
            $rowObj = New-CheckRow -Check $item.Check -Value $item.Val -Explain $item.Expl -Category $secTitle
            
            # Ausgabe formatieren
            # Spalte 1: Check (Breite 25)
            # Spalte 2: Symbol (Breite 3)
            # Spalte 3: Wert (Rest)
            
            $checkCol = $rowObj.Check.PadRight(25)
            
            Write-Host "$checkCol " -NoNewline
            
            # Symbol färben
            $symColor = switch ($rowObj.StatusText) {
                "OK" { "Green" }
                "ERROR" { "Red" }
                "INACTIVE" { "Yellow" }
                "EMPTY" { "DarkGray" }
                default { "White" }
            }
            Write-Host "$($rowObj.Status) " -ForegroundColor $symColor -NoNewline
            
            # Wert färben
            Write-ColoredValue -Value $item.Val -Status $rowObj.StatusText
            
            Write-Host ""
        }
    }

    # --- Sicherheitsbewertung ---
    Show-SecurityAssessment -r $r
}

# ---------------------------
# EXPORT (HTML/JSON)
# ---------------------------
if ($ExportPath) {
    if ($ExportPath -match '\.json$') {
        $results | ConvertTo-Json -Depth 5 | Set-Content -Path $ExportPath -Encoding UTF8
        Write-Host "Export als JSON gespeichert: $ExportPath" -ForegroundColor Green
    }
    elseif ($ExportPath -match '\.html?$') {
        $style = @"
<style>
    body { font-family: Segoe UI, sans-serif; background: #1e1e1e; color: #f0f0f0; padding: 20px; }
    h1 { color: #00ffff; border-bottom: 2px solid #00ffff; padding-bottom: 10px; }
    .section { background: #252526; margin-bottom: 20px; padding: 15px; border-radius: 5px; border-left: 5px solid #007acc; }
    .section h2 { margin-top: 0; color: #dcdcdc; font-size: 1.2em; border-bottom: 1px solid #3e3e42; padding-bottom: 5px; }
    table { width: 100%; border-collapse: collapse; margin-top: 10px; }
    th, td { text-align: left; padding: 8px; border-bottom: 1px solid #3e3e42; }
    th { color: #808080; }
    .ok { color: #4ec9b0; font-weight: bold; }
    .error { color: #f14c4c; font-weight: bold; }
    .warn { color: #dcdcaa; font-weight: bold; }
    .empty { color: #6a9955; }
    .explain { font-size: 0.85em; color: #858585; display: block; margin-top: 2px; }
</style>
"@
        $html = @"
<!DOCTYPE html>
<html>
<head><title>DNS Security Report: $($TargetDomain)</title>$style</head>
<body>
    <h1>DNS Security Audit: $($TargetDomain)</h1>
    <p>Generiert am: $((Get-Date).ToString())</p>
"@
        foreach ($r in $results) {
            # Simple HTML generation based on the data
            $html += "<div class='section'><h2>Security Score</h2>"
            $html += "<p><strong>Bewertung:</strong> $($r.Explain_SecHeaders) (Siehe Konsole für Details)</p>" # Placeholder for Score logic
            $html += "</div>"
             
            $html += "<div class='section'><h2>Details</h2><table>"
            $html += "<tr><th>Check</th><th>Wert</th><th>Info</th></tr>"
             
            $props = $r.PSObject.Properties | Where-Object { $_.Name -notmatch "Explain_" -and $_.Name -ne "Domain" }
            foreach ($p in $props) {
                # Find matching explanation
                $explName = "Explain_" + ($p.Name -replace "_Record", "" -replace "WHOIS_", "" -replace "A_Addresses", "A" -replace "AAAA_Addresses", "AAAA")
                # Fallback matching is tricky in simple loop, simplified here:
                $expl = if ($r.PSObject.Properties[$explName]) { $r.$explName } else { "" }
                
                $html += "<tr><td>$($p.Name)</td><td>$($p.Value)</td><td><span class='explain'>$expl</span></td></tr>"
            }
            $html += "</table></div>"
        }
        $html += "</body></html>"
        $html | Set-Content -Path $ExportPath -Encoding UTF8
        Write-Host "Export als HTML gespeichert: $ExportPath" -ForegroundColor Green
    }
    else {
        # Default CSV
        $results | Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8
        Write-Host "Export als CSV gespeichert: $ExportPath" -ForegroundColor Green
    }
}

Write-Host "Scan abgeschlossen." -ForegroundColor Gray


