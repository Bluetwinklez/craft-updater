[CmdletBinding()]
param(
    [switch]$SmokeTest,
    [switch]$GenerateOnly,
    [string]$ResultsDirectory = (Join-Path $env:TEMP "CraftUpdaterTest-$([guid]::NewGuid())")
)
$ErrorActionPreference = 'Stop'
if (-not $GenerateOnly) {
    $feature = Get-CimInstance Win32_OptionalFeature -Filter "Name='Containers-DisposableClientVM'"
    if ($feature.InstallState -ne 1) { throw 'Windows Sandbox is not enabled. See sandbox/README.md.' }
}
$source = (Get-Item -LiteralPath (Join-Path $PSScriptRoot '..')).FullName
$results = [IO.Path]::GetFullPath($ResultsDirectory)
if ($results -eq $source -or $results.StartsWith("$source\", [StringComparison]::OrdinalIgnoreCase) -or
    $source.StartsWith("$results\", [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Use a dedicated results folder outside the test-env tree.'
}
$resultFolder = New-Item -ItemType Directory -Path $results -Force
if (Get-ChildItem -LiteralPath $resultFolder.FullName -Force | Select-Object -First 1) {
    throw 'Use an empty results folder for each Sandbox run.'
}
$wsbPath = Join-Path $resultFolder.FullName 'craft-updater.generated.wsb'
[xml]$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'craft-updater.wsb') -Raw
$config.SelectSingleNode('/Configuration/MappedFolders/MappedFolder[1]/HostFolder').InnerText = $source
$config.SelectSingleNode('/Configuration/MappedFolders/MappedFolder[2]/HostFolder').InnerText = $resultFolder.FullName
if ($SmokeTest) { $config.SelectSingleNode('/Configuration/LogonCommand/Command').InnerText += ' -SmokeTest' }
$config.Save($wsbPath)
if (-not $GenerateOnly) { Start-Process -FilePath $wsbPath }
[pscustomobject]@{ Config = $wsbPath; Results = $resultFolder.FullName }
