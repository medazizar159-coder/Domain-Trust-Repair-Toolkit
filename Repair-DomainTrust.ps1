<#
.SYNOPSIS
  Diagnoses and repairs a broken computer-to-domain secure channel ("trust relationship failed").
.DESCRIPTION
  Runs diagnostics (DNS, DC discovery, clock skew, secure channel), then escalates through
  progressively more invasive repairs, re-testing after each step. Supports -WhatIf.
.EXAMPLE
  .\Repair-DomainTrust.ps1 -Domain contoso.local -Server AD-DC01 -Credential (Get-Credential) -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Domain,
    [Parameter(Mandatory)][string]$Server,
    [Parameter(Mandatory)][pscredential]$Credential,
    [string]$LogPath = "$env:TEMP\Repair-DomainTrust_$(Get-Date -Format yyyyMMdd_HHmm).log"
)

function Log([string]$m) { $l = "{0:s} {1}" -f (Get-Date), $m; Add-Content $LogPath $l; Write-Output $l }
function Test-Channel { try { Test-ComputerSecureChannel -ErrorAction Stop } catch { $false } }

function Get-Diagnostics {
    $r = [ordered]@{}
    try { $r.DnsResolvesDC = [bool](Resolve-DnsName $Server -ErrorAction Stop) } catch { $r.DnsResolvesDC = $false }
    $r.PortLdap  = (Test-NetConnection $Server -Port 389 -WarningAction SilentlyContinue).TcpTestSucceeded
    $r.PortKerb  = (Test-NetConnection $Server -Port 88  -WarningAction SilentlyContinue).TcpTestSucceeded
    $skew = (w32tm /stripchart /computer:$Server /samples:1 /dataonly 2>&1 | Select-String '[-+]\d+\.\d+s' | Select-Object -Last 1)
    $r.ClockSkew = if ($skew) { "$($skew.Matches[0].Value)" } else { "unknown" }
    $r.SecureChannelOK = Test-Channel
    [pscustomobject]$r
}

Log "=== Diagnostics ==="
$diag = Get-Diagnostics
$diag | Format-List | Out-String | ForEach-Object { Log $_ }
if ($diag.SecureChannelOK) { Log "Secure channel is healthy. Nothing to repair."; return }
if (-not $diag.DnsResolvesDC) { Log "ABORT: cannot resolve $Server. Fix client DNS (must point to the DC) first."; return }

$steps = @(
    @{ Name = "Test-ComputerSecureChannel -Repair"; Action = { Test-ComputerSecureChannel -Repair -Credential $Credential -Server $Server | Out-Null } },
    @{ Name = "Reset-ComputerMachinePassword";      Action = { Reset-ComputerMachinePassword -Server $Server -Credential $Credential } },
    @{ Name = "netdom resetpwd";                     Action = { netdom resetpwd /server:$Server /userd:$($Credential.UserName) /passwordd:$($Credential.GetNetworkCredential().Password) | Out-Null } },
    @{ Name = "nltest /sc_reset";                    Action = { nltest /sc_reset:$Domain | Out-Null } }
)

foreach ($s in $steps) {
    if ($PSCmdlet.ShouldProcess($env:COMPUTERNAME, $s.Name)) {
        Log "Trying: $($s.Name)"
        try { & $s.Action } catch { Log "  step error: $($_.Exception.Message)" }
        if (Test-Channel) { Log "SUCCESS after: $($s.Name)"; return }
        Log "  still broken, escalating"
    }
}
Log "All in-place repairs failed. Use offline domain join (docs/OFFLINE-JOIN.md) or unjoin/rejoin."
