#Requires -Modules Hyper-V
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)][string]$VMName,
    [Parameter(Mandatory)][ValidateSet('Create', 'Restore')][string]$Action,
    [string]$Name = 'temiz'
)
$ErrorActionPreference = 'Stop'
$vm = @(Get-VM -Name $VMName | Where-Object Name -eq $VMName)
if ($vm.Count -ne 1) { throw 'Specify one exact VM name.' }
$snapshots = @(Get-VMCheckpoint -VM $vm[0] | Where-Object Name -eq $Name)
if ($Action -eq 'Create') {
    if ($vm[0].State -ne 'Off') { throw 'Shut down the guest before creating the clean checkpoint.' }
    if ($snapshots.Count) { throw "A checkpoint named '$Name' already exists." }
    if ($PSCmdlet.ShouldProcess($VMName, "Create checkpoint '$Name'")) {
        Checkpoint-VM -VM $vm[0] -SnapshotName $Name -PassThru
    }
} else {
    if ($snapshots.Count -ne 1) { throw "Expected one checkpoint named '$Name'." }
    if ($PSCmdlet.ShouldProcess($VMName, "Restore checkpoint '$Name' and discard current guest changes")) {
        Restore-VMCheckpoint -VMSnapshot $snapshots[0] -Confirm:$false
    }
}
