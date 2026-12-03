param([ValidateSet('stable', 'test')] [string] $Channel = 'stable', [switch] $Online)
[string[]] $onlineArgs = @(if ($Online) { '--online' })
& python (Join-Path $PSScriptRoot 'catalog_tool.py') validate --channel $Channel @onlineArgs
exit $LASTEXITCODE
