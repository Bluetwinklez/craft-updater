[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OutputZip,
    [string]$MsiLogDirectory = (Join-Path $env:TEMP 'CraftUpdaterTest\msi'),
    [string]$FilmCraftDataDirectory = $env:FILMCRAFT_DATA_DIR,
    [string[]]$AdditionalLogDirectory
)
$ErrorActionPreference = 'Stop'
$sources = [ordered]@{
    'manual-msi' = $MsiLogDirectory
    'filmcraft' = Join-Path $env:APPDATA 'FilmCraft\Logs'
}
if ($FilmCraftDataDirectory) { $sources['filmcraft-custom'] = Join-Path $FilmCraftDataDirectory 'Logs' }
foreach ($app in 'FilmCraft', 'FilmCraft Reels') {
    $data = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) $app
    $sources["$app-updater"] = Join-Path $data 'logs'
    $sources["$app-downloads"] = Join-Path $data 'downloads'
}
for ($i = 0; $i -lt $AdditionalLogDirectory.Count; $i++) { $sources["additional-$i"] = $AdditionalLogDirectory[$i] }
$zip = [IO.Path]::GetFullPath($OutputZip)
if ([IO.Path]::GetExtension($zip) -ine '.zip') { throw 'OutputZip must end in .zip.' }
New-Item -ItemType Directory -Path (Split-Path -Parent $zip) -Force | Out-Null
$temp = New-Item -ItemType Directory -Path (Join-Path $env:TEMP "CraftUpdaterLogs-$([guid]::NewGuid())")
try {
    $manifest = @(foreach ($source in $sources.GetEnumerator()) {
        if (-not $source.Value -or -not (Test-Path -LiteralPath $source.Value -PathType Container)) {
            "$($source.Key): directory missing"
            continue
        }
        $logs = @(Get-ChildItem -LiteralPath $source.Value -File |
            Where-Object { $_.Extension -ieq '.log' -or $_.Name -eq 'self-update-error.txt' })
        if (-not $logs.Count) { "$($source.Key): no logs"; continue }
        $dest = New-Item -ItemType Directory -Path (Join-Path $temp.FullName $source.Key)
        foreach ($log in $logs) {
            Copy-Item -LiteralPath $log.FullName -Destination $dest.FullName
            "$($source.Key)/$($log.Name)"
        }
    })
    $manifest | Set-Content -LiteralPath (Join-Path $temp.FullName 'manifest.txt') -Encoding UTF8
    $items = @(Get-ChildItem -LiteralPath $temp.FullName | Select-Object -ExpandProperty FullName)
    Compress-Archive -LiteralPath $items -DestinationPath $zip -Force
    Get-Item -LiteralPath $zip
} finally {
    $resolvedTemp = (Get-Item -LiteralPath $temp.FullName).FullName
    $root = (Get-Item -LiteralPath $env:TEMP).FullName.TrimEnd('\')
    if ($resolvedTemp.StartsWith("$root\CraftUpdaterLogs-", [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolvedTemp -Recurse -Force
    }
}
