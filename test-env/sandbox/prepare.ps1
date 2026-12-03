[CmdletBinding()]
param([switch]$SmokeTest)
$ErrorActionPreference = 'Stop'
$global:CraftTestRoot = (Get-Item -LiteralPath (Join-Path $PSScriptRoot '..')).FullName
$global:CraftTestResults = 'C:\CraftUpdaterTest\results'
. (Join-Path $CraftTestRoot 'scripts\guest.ps1')
Enter-CraftTestGuest -Sandbox
Set-Location -LiteralPath $CraftTestRoot
if ($SmokeTest) {
    & (Join-Path $CraftTestRoot 'scripts\test-official-upgrade.ps1') -Scope User -ResultsDirectory $CraftTestResults
} else {
    Write-Host "Test tools: $CraftTestRoot"
    Write-Host "Save evidence under $CraftTestResults before closing Windows Sandbox."
}
