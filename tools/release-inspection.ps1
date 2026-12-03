#requires -Version 5.1

function Get-GitHubHeaders {
    param([switch]$RequireAuthentication)

    $headers = @{
        Accept = 'application/vnd.github+json'
        'X-GitHub-Api-Version' = '2022-11-28'
        'User-Agent' = 'craft-updater-release-check'
    }
    if ($RequireAuthentication) {
        $token = $env:GH_TOKEN
        if (-not $token) { $token = $env:GITHUB_TOKEN }
        if (-not $token -and (Get-Command gh -CommandType Application -ErrorAction SilentlyContinue)) {
            $token = gh auth token --hostname github.com 2>$null
            if ($LASTEXITCODE -ne 0) { $token = $null }
        }
        if (-not $token) { throw 'Taslak denetimi için ilgili depoya push erişimi olan GitHub oturumu gerekiyor.' }
        $headers['Authorization'] = "Bearer $token"
    }
    return $headers
}

function Get-GitHubRelease {
    param([string]$Repo, [string]$Tag, [hashtable]$Headers, [switch]$FindDraft)

    $url = "https://api.github.com/repos/$Repo/releases"
    if (-not $FindDraft) {
        return Invoke-RestMethod -Uri "$url/tags/$([uri]::EscapeDataString($Tag))" -Headers $Headers -TimeoutSec 30
    }

    # The tag endpoint only finds published releases. List with authentication to see drafts.
    for ($page = 1; ; $page++) {
        $response = Invoke-RestMethod -Uri "${url}?per_page=100&page=$page" -Headers $Headers -TimeoutSec 30
        $releases = @($response | Where-Object { $_ })
        $draft = $releases | Where-Object { $_.tag_name -ceq $Tag -and $_.draft } | Select-Object -First 1
        if ($draft) { return $draft }
        if ($releases.Count -lt 100) { break }
    }
    throw "$Repo deposunda $Tag etiketli taslak bulunamadı."
}

function Save-GitHubAsset {
    param([string]$Repo, $Asset, [string]$Destination, [hashtable]$Headers)

    if ($Asset.state -ne 'uploaded' -or "$($Asset.id)" -notmatch '\A[1-9][0-9]*\z') {
        throw "GitHub dosyası indirilebilir durumda değil: $($Asset.name)."
    }
    $downloadHeaders = $Headers.Clone()
    $downloadHeaders['Accept'] = 'application/octet-stream'
    $uri = "https://api.github.com/repos/$Repo/releases/assets/$($Asset.id)"
    Invoke-WebRequest -Uri $uri -Headers $downloadHeaders -OutFile $Destination -UseBasicParsing -TimeoutSec 600
    if ((Get-Item -LiteralPath $Destination).Length -ne $Asset.size) {
        throw "İndirilen dosyanın boyutu GitHub verisiyle uyuşmuyor: $($Asset.name)."
    }
}

function Test-ChecksumManifest {
    param([string]$Path, [string]$Name, [string]$Hash)

    if ((Get-Item -LiteralPath $Path).Length -gt 4096) { return $false }
    $content = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes($Path))
    if ($content -match '[^\x00-\x7f]') { return $false }
    $lines = @($content -split '\r?\n' | Where-Object { $_.Trim() })
    if ($lines.Count -ne 1) { return $false }
    $pattern = '\A(?<sha>[0-9a-fA-F]{64})[ \t]+\*?' + [regex]::Escape($Name) + '\z'
    $entry = [regex]::Match($lines[0], $pattern)
    return $entry.Success -and $entry.Groups['sha'].Value -ieq $Hash
}

function Get-MsiMetadata {
    param([string]$Path)

    $installer = New-Object -ComObject WindowsInstaller.Installer
    try {
        $database = $installer.GetType().InvokeMember('OpenDatabase', 'InvokeMethod', $null, $installer, @($Path, 0))
        $summary = $database.GetType().InvokeMember('SummaryInformation', 'GetProperty', $null, $database, @(0))
        $template = $summary.GetType().InvokeMember('Property', 'GetProperty', $null, $summary, @(7))
        $metadata = @{ Platform = ($template -split ';', 2)[0] }
        foreach ($property in 'ProductVersion', 'UpgradeCode', 'ProductName', 'Manufacturer') {
            $query = 'SELECT `Value` FROM `Property` WHERE `Property` = ''{0}''' -f $property
            $view = $database.GetType().InvokeMember('OpenView', 'InvokeMethod', $null, $database, @($query))
            try {
                $null = $view.GetType().InvokeMember('Execute', 'InvokeMethod', $null, $view, $null)
                $record = $view.GetType().InvokeMember('Fetch', 'InvokeMethod', $null, $view, $null)
                if ($record) {
                    $metadata[$property] = $record.GetType().InvokeMember('StringData', 'GetProperty', $null, $record, @(1))
                }
            }
            finally {
                if ($record) {
                    $null = [Runtime.InteropServices.Marshal]::ReleaseComObject($record)
                    $record = $null
                }
                $null = [Runtime.InteropServices.Marshal]::ReleaseComObject($view)
            }
        }
        return $metadata
    }
    finally {
        foreach ($comObject in $summary, $database, $installer) {
            if ($comObject) { $null = [Runtime.InteropServices.Marshal]::ReleaseComObject($comObject) }
        }
    }
}

function Test-UntrustedTestSignature {
    param([string]$Path, [Security.Cryptography.X509Certificates.X509Certificate2]$Certificate)

    # Verify the one-certificate chain and allow only the missing root trust decision.
    $chain = New-Object Security.Cryptography.X509Certificates.X509Chain
    try {
        $chain.ChainPolicy.RevocationMode = 'NoCheck'
        $chain.ChainPolicy.VerificationFlags = 'AllowUnknownCertificateAuthority'
        $null = $chain.ChainPolicy.ApplicationPolicy.Add([Security.Cryptography.Oid]::new('1.3.6.1.5.5.7.3.3'))
        if (-not $chain.Build($Certificate) -or $chain.ChainElements.Count -ne 1) { return $false }
    }
    finally {
        $chain.Dispose()
    }

    # PowerShell's signature status groups several Windows errors together. Match only
    # CERT_E_UNTRUSTEDROOT so a bad digest, expired or distrusted certificate still fails.
    if (-not ('CraftReleaseTrust' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot 'CraftReleaseTrust.cs')
    }
    return [CraftReleaseTrust]::HasUntrustedRoot($Path)
}
