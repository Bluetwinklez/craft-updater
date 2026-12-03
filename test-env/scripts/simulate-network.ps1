#Requires -RunAsAdministrator
[CmdletBinding(DefaultParameterSetName = 'Change')]
param(
    [Parameter(Mandatory)][ValidateScript({
        [Uri]::CheckHostName($_) -eq 'Dns' -and $_ -match '^[a-z0-9][a-z0-9.-]*[a-z0-9]$'
    })][string]$HostName,
    [Parameter(ParameterSetName = 'Change')][switch]$Remove,
    [Parameter(Mandatory, ParameterSetName = 'Probe')][switch]$Probe
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'guest.ps1')
Assert-CraftTestGuest

$ruleName = 'CraftUpdaterTest-' + $HostName.ToLowerInvariant()
if ($Probe) {
    Test-NetConnection -ComputerName $HostName -Port 443
    return
}
if ($Remove) {
    Get-NetFirewallRule -PolicyStore PersistentStore -Name $ruleName -ErrorAction SilentlyContinue |
        Remove-NetFirewallRule
    return
}

$addresses = @(
    foreach ($type in 'A', 'AAAA') {
        Resolve-DnsName -Name $HostName -Type $type -DnsOnly -ErrorAction SilentlyContinue |
            Where-Object IPAddress | Select-Object -ExpandProperty IPAddress
    }
) | Sort-Object -Unique
if (-not $addresses) { throw "No A or AAAA records were resolved for $HostName." }
$existing = Get-NetFirewallRule -PolicyStore PersistentStore -Name $ruleName -ErrorAction SilentlyContinue
if ($existing) {
    Set-NetFirewallRule -InputObject $existing -RemoteAddress $addresses
} else {
    New-NetFirewallRule -PolicyStore PersistentStore -Name $ruleName -DisplayName $ruleName -Direction Outbound -Action Block -Enabled True -Profile Any -RemoteAddress $addresses | Out-Null
}
[pscustomobject]@{ Name = $ruleName; HostName = $HostName; RemoteAddress = @($addresses) }
