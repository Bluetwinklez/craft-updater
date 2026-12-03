function Enter-CraftTestGuest {
    param([switch]$Sandbox)
    if ($Sandbox) {
        if (-not (Test-Path -LiteralPath 'C:\CraftUpdaterTest\source\scripts\guest.ps1' -PathType Leaf) -or
            -not (Test-Path -LiteralPath 'C:\CraftUpdaterTest\results' -PathType Container)) {
            throw 'Run the Sandbox bootstrap through its generated .wsb file.'
        }
    } else {
        $computer = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        if ($computer.Manufacturer -ne 'Microsoft Corporation' -or $computer.Model -ne 'Virtual Machine') {
            throw 'Use a checkpointed Hyper-V guest.'
        }
    }
    $env:CRAFT_TEST_GUEST_UUID = (Get-CimInstance Win32_ComputerSystemProduct -ErrorAction Stop).UUID
}

function Assert-CraftTestGuest {
    $uuid = (Get-CimInstance Win32_ComputerSystemProduct -ErrorAction Stop).UUID
    if (-not $uuid -or $env:CRAFT_TEST_GUEST_UUID -ne $uuid) {
        throw 'Run the Sandbox bootstrap or enter the checkpointed VM test shell first.'
    }
}
