# DNSChecker

## Overview
DNS Security Audit Tool - Comprehensive analysis of domain configurations.

This PowerShell script performs a detailed security analysis of a domain. It checks DNS configuration, Email Security (SPF, DKIM, DMARC), TLS/SSL certificates, and HTTP Security Headers.

## Features
- **Domain Registration**: Checks WHOIS data and Nameservers.
- **DNS Configuration**: Analyzes A, AAAA, PTR, SOA, DNSSEC, and CAA records.
- **Email Security**: Validates MX, SPF, DKIM, and DMARC records.
- **Web Security**: Checks TLS/SSL certificates and HTTP Security Headers (HSTS, CSP, etc.).
- **SLYNET Integration**: Detects SLYNET nameservers.
- **Output**: Provides a clear, color-coded table output with symbols and a scoring system.

## Files
- **DNS-Checker_V2.ps1**: The latest version of the script (v2.0).
- **DNS-Checker.ps1**: Older version.

## Usage
```powershell
# Interactive mode
.\DNS-Checker_V2.ps1

# Direct mode
.\DNS-Checker_V2.ps1 -TargetDomain example.com
```

## Requirements
- PowerShell 5.1 or higher
- Internet access for DNS queries and WHOIS
- Port 443 access for TLS/SSL checks

