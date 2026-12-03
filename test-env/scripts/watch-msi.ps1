[CmdletBinding()]
param([Parameter(Mandatory)][string]$OutputPath, [ValidateRange(1, 3600)][int]$Seconds = 180)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'guest.ps1')
Assert-CraftTestGuest

$source = "CraftUpdaterTest-MSI-$([guid]::NewGuid())"
$until = [DateTime]::UtcNow.AddSeconds($Seconds)
$parent = Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))
New-Item -Path $parent -ItemType Directory -Force | Out-Null
if (Test-Path -LiteralPath $OutputPath) { throw 'Use a new file for each trace.' }
Register-CimIndicationEvent -Query "SELECT * FROM Win32_ProcessStartTrace WHERE ProcessName = 'msiexec.exe'" -SourceIdentifier $source | Out-Null
try {
    "utc,event,pid,parentId,sessionId" | Set-Content -LiteralPath $OutputPath -Encoding UTF8
    "$([DateTime]::UtcNow.ToString('o')),start,,," | Add-Content -LiteralPath $OutputPath
    Write-Host "MSI process trace active for $Seconds seconds."
    while ([DateTime]::UtcNow -lt $until) {
        $event = Wait-Event -SourceIdentifier $source -Timeout 1
        if (-not $event) { continue }
        $data = $event.SourceEventArgs.NewEvent
        $time = [DateTime]::FromFileTimeUtc([long]$data.TIME_CREATED).ToString('o')
        "$time,msiexec,$($data.ProcessID),$($data.ParentProcessID),$($data.SessionID)" | Add-Content -LiteralPath $OutputPath
        Remove-Event -EventIdentifier $event.EventIdentifier
    }
    "$([DateTime]::UtcNow.ToString('o')),end,,," | Add-Content -LiteralPath $OutputPath
} finally {
    Unregister-Event -SourceIdentifier $source
    Get-Event -SourceIdentifier $source -ErrorAction SilentlyContinue | Remove-Event
}
