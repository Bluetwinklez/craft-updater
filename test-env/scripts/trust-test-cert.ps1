#Requires -RunAsAdministrator
[CmdletBinding()]
param([Parameter(Mandatory)][string]$CertificatePath, [switch]$Remove)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'guest.ps1')
Assert-CraftTestGuest

$file = Get-Item -LiteralPath $CertificatePath
if ($file.PSIsContainer -or $file.Extension -ine '.cer') { throw 'Provide the public .cer file.' }
if ([Security.Cryptography.X509Certificates.X509Certificate2]::GetCertContentType($file.FullName) -ne 'Cert') {
    throw 'Expected a single public X.509 certificate.'
}
$certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new($file.FullName)
try {
    $changedStores = @()
    foreach ($name in 'Root', 'TrustedPublisher') {
        $store = [Security.Cryptography.X509Certificates.X509Store]::new($name, 'LocalMachine')
        try {
            $store.Open('ReadWrite')
            $present = $store.Certificates.Find('FindByThumbprint', $certificate.Thumbprint, $false).Count -gt 0
            if ($Remove -and $present) { $store.Remove($certificate) }
            elseif (-not $Remove -and -not $present) { $store.Add($certificate) }
            else { continue }
            $changedStores += $name
        } catch {
            if (-not $Remove) {
                foreach ($changed in $changedStores) {
                    Remove-Item -LiteralPath "Cert:\LocalMachine\$changed\$($certificate.Thumbprint)"
                }
            }
            throw
        } finally { $store.Dispose() }
    }
    [pscustomobject]@{ Thumbprint = $certificate.Thumbprint; Removed = $Remove.IsPresent; ChangedStores = $changedStores }
} finally { $certificate.Dispose() }
