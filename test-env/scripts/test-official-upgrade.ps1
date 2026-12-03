[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('User', 'Machine')][string]$Scope,
    [Parameter(Mandatory)][string]$ResultsDirectory,
    [string]$PackagesDirectory
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'guest.ps1')
Assert-CraftTestGuest

$results = (New-Item -ItemType Directory -Path $ResultsDirectory -Force).FullName
$logDir = Join-Path $results 'msi'
$report = Join-Path $results 'upgrade-report.txt'
if (Test-Path -LiteralPath $report) { throw 'Use a fresh results directory.' }
$packages = [ordered]@{
    '0.20.1' = '165c0f333d995ced16c0b0ebc0b29cc9b7ad358bc812c705659d78e59aa25449'
    '0.21.0' = '9e43ee0234aff8a0002077cfa96d56dee9c18e2b8546ba7fad0a3b28781c158f'
}
$officialFamily = '31E6FB14-9DBC-41DD-B24B-26B71FB31B62'
$snapshots = @{}
$ProgressPreference = 'SilentlyContinue'
try {
    $clean = & (Join-Path $PSScriptRoot 'snapshot-state.ps1') -OutputPath (Join-Path $results 'clean.json')
    if ($clean.Products.Count -or $clean.AddRemovePrograms.Count) { throw 'Restore a clean guest before running the official rehearsal.' }
    foreach ($version in $packages.Keys) {
        $name = "filmcraft-$version-windows-x64.msi"
        if ($PackagesDirectory) {
            $msi = Join-Path $PackagesDirectory $name
        } else {
            $msi = Join-Path $env:TEMP $name
            $url = "https://github.com/storytold/filmcraft/releases/download/v$version/$name"
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $msi -TimeoutSec 300
        }
        $hash = (Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash
        if ($hash -ine $packages[$version]) { throw "SHA-256 mismatch for $name." }
        $result = & (Join-Path $PSScriptRoot 'install-msi.ps1') -MsiPath $msi -Scope $Scope -LogDirectory $logDir
        $result | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $results "$version-install.json") -Encoding UTF8
        if (-not $result.Succeeded) { throw "MSI $version returned $($result.ExitCode) ($($result.Outcome))." }
        if ($result.RebootRequired) { throw "MSI $version requires a reboot. Preserve evidence and continue manually in the guest." }
        $snapshots[$version] = Join-Path $results "$version.json"
        & (Join-Path $PSScriptRoot 'snapshot-state.ps1') -OutputPath $snapshots[$version] | Out-Null
    }
    $expected = @{
        Before = $snapshots['0.20.1']; After = $snapshots['0.21.0']; ExpectUpgradeCode = $officialFamily
        FromVersion = '0.20.1'; ToVersion = '0.21.0'; ExpectScope = $Scope
    }
    & (Join-Path $PSScriptRoot 'compare-state.ps1') @expected | Tee-Object -FilePath $report | Out-Host
    if ([Environment]::UserInteractive) {
        try {
            Add-Type -AssemblyName System.Windows.Forms, System.Drawing
            $bounds = [Windows.Forms.Screen]::PrimaryScreen.Bounds
            $bitmap = [Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
            $graphics = [Drawing.Graphics]::FromImage($bitmap)
            try {
                $graphics.CopyFromScreen($bounds.Location, [Drawing.Point]::Empty, $bounds.Size)
                $bitmap.Save((Join-Path $results 'upgrade.png'), [Drawing.Imaging.ImageFormat]::Png)
            } finally { $graphics.Dispose(); $bitmap.Dispose() }
        } catch { Write-Warning "Capture the guest screen manually. $($_.Exception.Message)" }
    }
} catch {
    Add-Content -LiteralPath $report -Value "[FAIL] $($_.Exception.Message)"
    throw
} finally {
    & (Join-Path $PSScriptRoot 'collect-logs.ps1') -MsiLogDirectory $logDir -OutputZip (Join-Path $results 'logs.zip') | Out-Null
}
