param([ValidateSet('stable', 'test')] [string] $Channel = 'stable')
& python (Join-Path $PSScriptRoot 'catalog_tool.py') sign --channel $Channel
exit $LASTEXITCODE
