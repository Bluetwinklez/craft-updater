#Requires -Modules Hyper-V
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$VMName,
    [Parameter(Mandatory)][string]$SourcePath,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z]:\\')][string]$Destination
)
$ErrorActionPreference = 'Stop'
$vm = @(Get-VM -Name $VMName | Where-Object Name -eq $VMName)
if ($vm.Count -ne 1 -or $vm[0].State -ne 'Running') { throw 'Specify one exact running VM name.' }
$source = Get-Item -LiteralPath $SourcePath
if ($source.PSIsContainer) { throw 'Provide a file. Zip a directory before copying.' }
Copy-VMFile -VM $vm[0] -SourcePath $source.FullName -DestinationPath $Destination -FileSource Host -CreateFullPath
