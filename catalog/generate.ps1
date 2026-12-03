param(
    [ValidateSet('stable', 'test')] [string] $Channel = 'stable',
    [Parameter(Mandatory)] [string] $Source,
    [Parameter(Mandatory)] [string] $SourceSignature,
    [Parameter(Mandatory)] [string] $SourceKey,
    [string] $Extra
)
$extraArgs = if ($Extra) { @('--extra', $Extra) } else { @() }
& python (Join-Path $PSScriptRoot 'catalog_tool.py') generate --channel $Channel --source $Source --source-signature $SourceSignature --source-key $SourceKey @extraArgs
exit $LASTEXITCODE
