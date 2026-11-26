# Domain-Trust-Repair-Toolkit

![CI](https://github.com/medazizar159-coder/Domain-Trust-Repair-Toolkit/actions/workflows/ci.yml/badge.svg)

PowerShell tool that **diagnoses and repairs "The trust relationship between this workstation and the primary domain failed"**, escalating from the least to the most invasive fix and re-testing after each step.

```mermaid
flowchart TD
    A[Secure channel broken?] --> B[Diagnostics: DNS, ports 88/389, clock skew]
    B -->|DNS fails| X[Fix client DNS first]
    B --> C[Test-ComputerSecureChannel -Repair]
    C -->|still broken| D[Reset-ComputerMachinePassword]
    D -->|still broken| E[netdom resetpwd]
    E -->|still broken| F[nltest /sc_reset]
    F -->|still broken| G[Offline domain join / unjoin-rejoin]
    C -->|ok| Z[Done]
    D -->|ok| Z
    E -->|ok| Z
    F -->|ok| Z
```

## Usage
```powershell
# Dry run first
.\Repair-DomainTrust.ps1 -Domain contoso.local -Server AD-DC01 -Credential (Get-Credential) -WhatIf
# Real run (local admin session on the broken machine)
.\Repair-DomainTrust.ps1 -Domain contoso.local -Server AD-DC01 -Credential (Get-Credential)
```

## Features
- Pre-flight diagnostics (DNS, LDAP/Kerberos ports, clock skew)
- Escalating repairs with verification after each step
- `-WhatIf` support and a timestamped log
- Docs: [offline join and rejoin](docs/OFFLINE-JOIN.md), [root causes and prevention](docs/ROOT-CAUSES.md)

## Real-world origin
Built from a real incident on a Windows Server 2012 R2 machine where Safe Mode networking was unavailable, which is why the offline join path is documented.

## Security notes
The `netdom` step passes the password on the command line. Use it only on a trusted admin session; consider removing it if your policy forbids this.

## License
MIT
