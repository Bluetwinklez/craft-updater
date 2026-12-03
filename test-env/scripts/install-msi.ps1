[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$MsiPath,
    [Parameter(Mandatory)][ValidateSet('User', 'Machine')][string]$Scope,
    [string]$InstallFolder,
    [string]$LogDirectory = (Join-Path $env:TEMP 'CraftUpdaterTest\msi')
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'guest.ps1')
Assert-CraftTestGuest

$msi = Get-Item -LiteralPath $MsiPath
if ($msi.PSIsContainer -or $msi.Extension -ine '.msi') {
    throw 'MsiPath must point to an MSI file.'
}
$logRoot = New-Item -ItemType Directory -Path $LogDirectory -Force
$log = Join-Path $logRoot.FullName ("{0}-{1}-{2}.log" -f $msi.BaseName, $Scope, [guid]::NewGuid())
$arguments = @('/i', ('"{0}"' -f $msi.FullName), '/qn', '/norestart', '/l*v', ('"{0}"' -f $log))
if ($Scope -eq 'User') {
    $arguments += 'ALLUSERS=2', 'MSIINSTALLPERUSER=1'
} else {
    $arguments += 'ALLUSERS=1'
}
if ($InstallFolder) {
    if ($InstallFolder -match '["\r\n]' -or $InstallFolder -notmatch '^[A-Za-z]:\\') {
        throw 'InstallFolder must be an absolute local Windows path.'
    }
    $folder = [IO.Path]::GetFullPath($InstallFolder)
    # Double trailing backslashes so native argument parsing preserves the closing quote.
    $arguments += ('INSTALLFOLDER="{0}"' -f ($folder -replace '(\\+)$', '$1$1'))
}
$process = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\msiexec.exe') -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
$outcome = switch ($process.ExitCode) {
    0 { 'Installed' }
    1602 { 'Cancelled' }
    1603 { 'FatalError' }
    1618 { 'InstallInProgress' }
    3010 { 'InstalledRebootRequired' }
    default { 'UnexpectedExitCode' }
}
[pscustomobject]@{
    Scope = $Scope
    ExitCode = $process.ExitCode
    Outcome = $outcome
    Succeeded = $process.ExitCode -in 0, 3010
    RebootRequired = $process.ExitCode -eq 3010
    Log = $log
}
