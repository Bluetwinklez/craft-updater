#requires -Version 5.1
[CmdletBinding(DefaultParameterSetName = 'GitHub')]
param(
    [Parameter(ParameterSetName = 'GitHub')]
    [ValidatePattern('\A[A-Za-z0-9-]+/[A-Za-z0-9_][A-Za-z0-9_.-]*\z')]
    [string]$Repo = 'Bluetwinklez/filmcraft-releases',

    [Parameter(Mandatory, ParameterSetName = 'GitHub')]
    [Parameter(ParameterSetName = 'Local')]
    [string]$Tag,

    [Parameter(Mandatory, ParameterSetName = 'Local')]
    [string]$Path,

    [Parameter(ParameterSetName = 'GitHub')]
    [switch]$ExpectDraft,

    [ValidatePattern('\A[A-Za-z0-9][A-Za-z0-9-]*\z')]
    [string]$AppId = 'filmcraft',
    [guid]$UpgradeCode = 'C35F047B-E64A-4D1E-82B0-8679484A5457',
    [string]$ProductName = 'FilmCraft Reels',
    [string]$Manufacturer = 'Bluetwinklez',
    [string]$Publisher = 'Bluetwinklez',
    [switch]$AllowTestSignature
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'release-inspection.ps1')

$checks = [ordered]@{
    Source = 'Yayın kaynağı'
    Release = 'Yayın durumu'
    Assets = 'Dosya kümesi'
    Manifest = 'SHA256SUMS.txt'
    Digest = 'GitHub digest'
    Version = 'MSI ProductVersion'
    Architecture = 'MSI mimarisi'
    UpgradeCode = 'MSI UpgradeCode'
    ProductName = 'MSI ProductName'
    Manufacturer = 'MSI Manufacturer'
    Signature = 'Authenticode imzası'
    Publisher = 'İmza yayıncısı'
}
$results = @{}

function Set-Check($Key, [bool]$Passed, [string]$Detail) {
    $results[$Key] = [pscustomobject]@{ Passed = $Passed; Detail = $Detail }
}

$temporaryDirectory = $null
try {
    if ($env:OS -ne 'Windows_NT') { throw 'Windows gerekiyor.' }
    $fromGitHub = $PSCmdlet.ParameterSetName -eq 'GitHub'
    if ($fromGitHub) {
        $headers = Get-GitHubHeaders -RequireAuthentication:$ExpectDraft
        $release = Get-GitHubRelease -Repo $Repo -Tag $Tag -Headers $headers -FindDraft:$ExpectDraft
        if (-not $release -or -not $release.tag_name) { throw 'GitHub yanıtında yayın bilgisi bulunamadı.' }
        $files = @($release.assets | Where-Object { $_ })
        Set-Check Source $true "$Repo / $Tag"
        $releasePassed = $release.tag_name -ceq $Tag -and
            $release.draft -eq [bool]$ExpectDraft -and $release.prerelease -eq $false
        Set-Check Release $releasePassed "Draft=$($release.draft), prerelease=$($release.prerelease)"
    }
    else {
        $directory = Get-Item -LiteralPath $Path
        if ($directory -isnot [IO.DirectoryInfo]) { throw '-Path bir dosya sistemi klasörü olmalı.' }
        $files = @(Get-ChildItem -LiteralPath $directory.FullName -File -Force)
        Set-Check Source $true $directory.FullName
        Set-Check Release $true 'Yerel klasörde yayın durumu uygulanmaz.'
    }

    $versionPattern = '(?:0|[1-9][0-9]{0,2})\.(?:0|[1-9][0-9]{0,2})\.(?:0|[1-9][0-9]{0,4})'
    $msiPattern = '\A' + [regex]::Escape($AppId) + "-(?<version>$versionPattern)-windows-x64\.msi\z"
    $msis = @($files | Where-Object { $_.Name -cmatch $msiPattern })
    $manifests = @($files | Where-Object { $_.Name -ceq 'SHA256SUMS.txt' })
    $inventoryPassed = $files.Count -eq 2 -and $msis.Count -eq 1 -and $manifests.Count -eq 1
    Set-Check Assets $inventoryPassed "Beklenen: $AppId-<X.Y.Z>-windows-x64.msi ve SHA256SUMS.txt. Dosya sayısı: $($files.Count)."

    if ($msis.Count -eq 1) {
        $msi = $msis[0]
        $fileVersion = [regex]::Match($msi.Name, $msiPattern).Groups['version'].Value
        $expectedTag = if ($Tag) { $Tag } else { "v$fileVersion" }
        $version = [version]$fileVersion
        $versionAllowed = $expectedTag -ceq "v$fileVersion" -and
            $version.Major -le 255 -and $version.Minor -le 255 -and $version.Build -le 65535
        if (-not $versionAllowed) {
            Set-Check Version $false "Etiket, dosya adı ve MSI sürüm sınırları uyuşmuyor: $expectedTag / $($msi.Name)."
        }

        if ($fromGitHub) {
            $temporaryDirectory = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
            $null = New-Item -ItemType Directory -Path $temporaryDirectory
            $msiPath = Join-Path $temporaryDirectory $msi.Name
            Save-GitHubAsset -Repo $Repo -Asset $msi -Destination $msiPath -Headers $headers
        }
        else {
            $msiPath = $msi.FullName
            $msiGuard = [IO.File]::OpenRead($msiPath)
        }

        $msiHash = (Get-FileHash -LiteralPath $msiPath -Algorithm SHA256).Hash
        if ($manifests.Count -eq 1) {
            $manifest = $manifests[0]
            if ($fromGitHub) {
                $manifestPath = Join-Path $temporaryDirectory 'SHA256SUMS.txt'
                Save-GitHubAsset -Repo $Repo -Asset $manifest -Destination $manifestPath -Headers $headers
            }
            else {
                $manifestPath = $manifest.FullName
                $manifestGuard = [IO.File]::OpenRead($manifestPath)
            }
            $manifestPassed = Test-ChecksumManifest -Path $manifestPath -Name $msi.Name -Hash $msiHash
            Set-Check Manifest $manifestPassed "$($msi.Name) için tek ve eşleşen SHA-256 kaydı beklenir."
        }
        else {
            Set-Check Manifest $false 'Tam olarak bir SHA256SUMS.txt gerekli.'
        }

        if ($fromGitHub) {
            $msiDigestPassed = -not $msi.digest -or $msi.digest -ieq "sha256:${msiHash}"
            $manifestDigestPassed = $true
            if ($manifest -and $manifest.digest) {
                $manifestHash = (Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash
                $manifestDigestPassed = $manifest.digest -ieq "sha256:${manifestHash}"
            }
            Set-Check Digest ($msiDigestPassed -and $manifestDigestPassed) 'GitHub tarafından sağlanan SHA-256 değerleri denetlendi.'
        }
        else {
            Set-Check Digest $true 'Yerel klasörde GitHub digest uygulanmaz.'
        }

        try {
            $metadata = Get-MsiMetadata -Path $msiPath
            if ($versionAllowed) {
                Set-Check Version ($metadata.ProductVersion -ceq $fileVersion) "Beklenen: $fileVersion. Okunan: $($metadata.ProductVersion)."
            }
            Set-Check Architecture ($metadata.Platform -ceq 'x64') "Beklenen: x64. Okunan: $($metadata.Platform)."
            $actualUpgradeCode = [guid]::Empty
            $validUpgradeCode = [guid]::TryParse($metadata.UpgradeCode, [ref]$actualUpgradeCode)
            Set-Check UpgradeCode ($validUpgradeCode -and $actualUpgradeCode -eq $UpgradeCode) "Okunan: $($metadata.UpgradeCode)."
            Set-Check ProductName ($metadata.ProductName -ceq $ProductName) "Beklenen: $ProductName. Okunan: $($metadata.ProductName)."
            Set-Check Manufacturer ($metadata.Manufacturer -ceq $Manufacturer) "Beklenen: $Manufacturer. Okunan: $($metadata.Manufacturer)."
        }
        catch {
            foreach ($key in 'Version', 'Architecture', 'UpgradeCode', 'ProductName', 'Manufacturer') {
                if (-not $results.ContainsKey($key)) {
                    Set-Check $key $false "MSI veritabanı okunamadı: $($_.Exception.Message)"
                }
            }
        }

        $signature = Get-AuthenticodeSignature -LiteralPath $msiPath
        $signer = $signature.SignerCertificate
        $signaturePassed = $false
        $actualPublisher = ''
        if ($signer) {
            $actualPublisher = $signer.GetNameInfo([Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false)
            $selfIssued = [Convert]::ToBase64String($signer.SubjectName.RawData) -ceq
                [Convert]::ToBase64String($signer.IssuerName.RawData)
            if ($signature.SignatureType -eq 'Authenticode') {
                $signaturePassed = $signature.Status -eq 'Valid' -and (-not $selfIssued -or $AllowTestSignature)
                if (-not $signaturePassed -and $selfIssued -and $AllowTestSignature) {
                    $signaturePassed = Test-UntrustedTestSignature -Path $msiPath -Certificate $signer
                }
            }
        }
        Set-Check Signature $signaturePassed "Windows durumu: $($signature.Status). Test imzası izni: $([bool]$AllowTestSignature)."
        Set-Check Publisher ($actualPublisher -ceq $Publisher) "Beklenen: $Publisher. Okunan: $actualPublisher."
    }
}
catch {
    Set-Check Operation $false $_.Exception.Message
    $checks['Operation'] = 'Denetim işlemi'
}
finally {
    if ($manifestGuard) { $manifestGuard.Dispose() }
    if ($msiGuard) { $msiGuard.Dispose() }
    if ($temporaryDirectory -and (Test-Path -LiteralPath $temporaryDirectory)) {
        try {
            Get-ChildItem -LiteralPath $temporaryDirectory -File -Force | Remove-Item -Force
            [IO.Directory]::Delete($temporaryDirectory)
        }
        catch {
            $checks['Cleanup'] = 'Geçici dosyalar'
            Set-Check Cleanup $false $_.Exception.Message
        }
    }
}

$failed = $false
foreach ($key in $checks.Keys) {
    $result = $results[$key]
    $passed = $result -and $result.Passed
    $status = if ($passed) { 'GEÇTİ' } else { 'KALDI' }
    $detail = if ($result) { $result.Detail } else { 'Ön koşul sağlanamadı.' }
    $detail = $detail -replace '[\p{C}\p{Zl}\p{Zp}]', ' '
    Write-Output "$status | $($checks[$key]) | $detail"
    if (-not $passed) { $failed = $true }
}

if ($failed) { exit 1 }
exit 0
