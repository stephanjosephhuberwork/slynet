cls

$domains = @("docuteam.ch", "slynet.ch")  # Füge hier weitere Domains hinzu
$selectors = @("default", "selector1", "selector2")  # Füge hier mögliche Selector-Namen hinzu

$results = @()

foreach ($domain in $domains) {
    # SPF-Eintrag abrufen
    $spf = (Resolve-DnsName -Name $domain -Type TXT | Where-Object { $_.Strings -match "v=spf1" }).Strings
    if (-not $spf) { $spf = "leer" }

    # DKIM-Eintrag abrufen
    $dkim = "nicht vorhanden"
    foreach ($selector in $selectors) {
        try {
            $dkimResult = (Resolve-DnsName -Name "$selector._domainkey.$domain" -Type TXT -ErrorAction SilentlyContinue | Where-Object { $_.Strings -match "v=DKIM1" }).Strings
            if ($dkimResult) {
                $dkim = "vorhanden"
                break
            }
        } catch {
            continue
        }
    }

    # DMARC-Eintrag abrufen
    $dmarc = (Resolve-DnsName -Name "_dmarc.$domain" -Type TXT | Where-Object { $_.Strings -match "v=DMARC1" }).Strings
    if (-not $dmarc) { $dmarc = "leer" }

    # Zusätzliche DNS-Einträge abrufen
    $ipAddresses = (Resolve-DnsName -Name $domain -Type A).IPAddress
    if (-not $ipAddresses) { $ipAddresses = "leer" }

    $mxRecords = (Resolve-DnsName -Name $domain -Type MX).Exchange
    if (-not $mxRecords) { $mxRecords = "leer" }

    $cnameRecords = (Resolve-DnsName -Name $domain -Type CNAME).CanonicalName
    if (-not $cnameRecords) { $cnameRecords = "leer" }

    $nsRecords = (Resolve-DnsName -Name $domain -Type NS).NameHost
    if (-not $nsRecords) { $nsRecords = "leer" }

    $soaRecord = (Resolve-DnsName -Name $domain -Type SOA).NameAdministrator
    if (-not $soaRecord) { $soaRecord = "leer" }

    $ptrRecords = (Resolve-DnsName -Name $domain -Type PTR).PtrDomainName
    if (-not $ptrRecords) { $ptrRecords = "leer" }

    # DNS-Host-Standort abrufen
    $dnsHost = (Resolve-DnsName -Name $domain -Type NS).NameHost
    if (-not $dnsHost) { $dnsHost = "leer" }

    $results += [PSCustomObject]@{
        Domain = $domain
        SPF = $spf -join ", "
        DKIM = $dkim
        DMARC = $dmarc -join ", "
        IPAddresses = $ipAddresses -join ", "
        MXRecords = $mxRecords -join ", "
        CNAMERecords = $cnameRecords -join ", "
        NSRecords = $nsRecords -join ", "
        SOARecord = $soaRecord
        PTRRecords = $ptrRecords -join ", "
        DNSHost = $dnsHost -join ", "
    }
}

# Ergebnisse untereinander und gruppiert anzeigen
foreach ($result in $results) {
    Write-Output "Domain: $($result.Domain)"
    Write-Output "  - SPF: $($result.SPF)"
    Write-Output "  - DKIM: $($result.DKIM)"
    Write-Output "  - DMARC: $($result.DMARC)"
    Write-Output "  - IP Addresses: $($result.IPAddresses)"
    Write-Output "  - MX Records: $($result.MXRecords)"
    Write-Output "  - CNAME Records: $($result.CNAMERecords)"
    Write-Output "  - NS Records: $($result.NSRecords)"
    Write-Output "  - SOA Record: $($result.SOARecord)"
    Write-Output "  - PTR Records: $($result.PTRRecords)"
    Write-Output "  - DNS Host: $($result.DNSHost)"
    Write-Output "-----------------------------"
}