[CmdletBinding()]
param([Parameter(Mandatory)][switch]$Checkpointed)
$ErrorActionPreference = 'Stop'
if (-not $Checkpointed) { throw 'Create or restore the clean checkpoint before enabling test commands.' }
. (Join-Path $PSScriptRoot '..\scripts\guest.ps1')
Enter-CraftTestGuest
