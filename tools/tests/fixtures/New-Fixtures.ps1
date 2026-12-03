#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$OutputPath,
    [string]$WixCommand = 'wix',
    [string[]]$WixPrefixArguments = @()
)

$ErrorActionPreference = 'Stop'
$wix = Get-Command $WixCommand -CommandType Application -ErrorAction Stop
$wixVersion = & $wix.Source @WixPrefixArguments --version
if ($LASTEXITCODE -ne 0 -or $wixVersion -notmatch '^5\.') { throw 'WiX 5 is required.' }

$assetName = 'filmcraft-0.21.1-windows-x64.msi'
$upgradeCode = 'C35F047B-E64A-4D1E-82B0-8679484A5457'
$source = Join-Path $PSScriptRoot 'fixture.wxs'

function New-Package($Case, $Version, $Code) {
    $folder = Join-Path $OutputPath $Case
    $null = New-Item -ItemType Directory -Path $folder -Force
    $msi = Join-Path $folder $assetName
    & $wix.Source @WixPrefixArguments build -arch x64 -d "FixtureVersion=$Version" -d "FixtureUpgradeCode=$Code" -out $msi $source | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "WiX failed to build $Case." }
    Get-ChildItem -LiteralPath $folder -Filter '*.wixpdb' | Remove-Item
    return $msi
}

function Write-Checksum([string]$PackagePath) {
    $hash = (Get-FileHash -LiteralPath $PackagePath -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath (Join-Path (Split-Path -Parent $PackagePath) 'SHA256SUMS.txt') -Encoding Ascii -Value "$hash  $assetName"
}

$unsigned = New-Package 'unsigned' '0.21.1' $upgradeCode
Write-Checksum $unsigned
$validDirectory = Join-Path $OutputPath 'valid'
$null = New-Item -ItemType Directory -Path $validDirectory -Force
$valid = Join-Path $validDirectory $assetName
Copy-Item -LiteralPath $unsigned -Destination $valid
$wrongVersion = New-Package 'wrong-version' '0.21.2' $upgradeCode
$wrongUpgrade = New-Package 'wrong-upgrade-code' '0.21.1' ([guid]::NewGuid().ToString())

$certificate = New-SelfSignedCertificate -Type CodeSigningCert -Subject 'CN=Bluetwinklez' `
    -CertStoreLocation 'Cert:\CurrentUser\My' -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddDays(2)
try {
    foreach ($msi in $valid, $wrongVersion, $wrongUpgrade) {
        $signature = Set-AuthenticodeSignature -LiteralPath $msi -Certificate $certificate -HashAlgorithm SHA256
        if ($signature.SignerCertificate.Thumbprint -ne $certificate.Thumbprint) {
            throw "Fixture signing failed: $($signature.StatusMessage)"
        }
        Write-Checksum $msi
    }
}
finally {
    Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($certificate.Thumbprint)" -DeleteKey
}

foreach ($case in 'bad-sha', 'missing-sums', 'extra-file') {
    Copy-Item -LiteralPath $validDirectory -Destination (Join-Path $OutputPath $case) -Recurse
}
Set-Content -LiteralPath (Join-Path $OutputPath 'bad-sha/SHA256SUMS.txt') -Encoding Ascii -Value "$('0' * 64)  $assetName"
Remove-Item -LiteralPath (Join-Path $OutputPath 'missing-sums/SHA256SUMS.txt')
Set-Content -LiteralPath (Join-Path $OutputPath 'extra-file/extra.exe') -Encoding Ascii -Value 'Fixture only'
