[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Before,
    [Parameter(Mandatory)][string]$After,
    [guid]$ExpectUpgradeCode,
    [string]$FromVersion,
    [string]$ToVersion,
    [ValidateSet('User', 'Machine')][string]$ExpectScope
)
$ErrorActionPreference = 'Stop'
$beforeState = Get-Content -LiteralPath $Before -Raw | ConvertFrom-Json
$afterState = Get-Content -LiteralPath $After -Raw | ConvertFrom-Json
if ($beforeState.SchemaVersion -ne 1 -or $afterState.SchemaVersion -ne 1) { throw 'Unsupported snapshot version.' }
if ($beforeState.ObserverSid -ne $afterState.ObserverSid) { throw 'Take both snapshots from the same account.' }

function Show-Delta([string]$Title, $BeforeItems, $AfterItems, [scriptblock]$Describe) {
    $old = @($BeforeItems | ForEach-Object $Describe | Sort-Object -Unique)
    $new = @($AfterItems | ForEach-Object $Describe | Sort-Object -Unique)
    if ($old.Count -eq 0 -and $new.Count -eq 0) { return }
    "$Title"
    foreach ($item in $old) { if ($item -notin $new) { "  - $item" } }
    foreach ($item in $new) { if ($item -notin $old) { "  + $item" } }
    if (($old -join [Environment]::NewLine) -ceq ($new -join [Environment]::NewLine)) { '  unchanged' }
}

$unknown = @(@($beforeState.Products) + @($afterState.Products) | Where-Object { -not $_.UpgradeCode })
foreach ($product in $unknown) { "[UNKNOWN FAMILY] $($product.Name) $($product.ProductCode)" }
$families = @(@($beforeState.Products) + @($afterState.Products) |
    Where-Object UpgradeCode | ForEach-Object { ([guid]$_.UpgradeCode).ToString() } | Sort-Object -Unique)
foreach ($family in $families) {
    $old = @($beforeState.Products | Where-Object { $_.UpgradeCode -and ([guid]$_.UpgradeCode).ToString() -eq $family })
    $new = @($afterState.Products | Where-Object { $_.UpgradeCode -and ([guid]$_.UpgradeCode).ToString() -eq $family })
    "Family $family ($($old.Count) -> $($new.Count) copies)"
    if ($new.Count -gt 1 -and $new.Count -gt $old.Count) { '  [DUPLICATE CREATED] A second copy of the same product family appeared.' }
    elseif ($new.Count -gt 1) { '  [DUPLICATE PRESENT] Multiple copies of the same product family remain.' }
    elseif ($new.Count -eq 1) { '  One registered copy remains.' }
    $oldScopes = @($old | ForEach-Object Scope | Sort-Object -Unique)
    $newScopes = @($new | ForEach-Object Scope | Sort-Object -Unique)
    if ($old.Count -and $new.Count -and ($oldScopes -join ',') -ne ($newScopes -join ',')) {
        "  [SCOPE CHANGED] $($oldScopes -join ', ') -> $($newScopes -join ', ')"
    }
    if ($old.Count -eq 1 -and $new.Count -eq 1) {
        if ($old[0].Version -ne $new[0].Version) { "  Version $($old[0].Version) -> $($new[0].Version)" }
        if ($old[0].Folder -ne $new[0].Folder) { "  Folder $($old[0].Folder) -> $($new[0].Folder)" }
    }
    Show-Delta '  MSI products' $old $new { "$($_.Name) $($_.Version) $($_.Scope) $($_.ProductCode) $($_.Folder)" }
}
Show-Delta 'Add/Remove Programs' $beforeState.AddRemovePrograms $afterState.AddRemovePrograms {
    "$($_.DisplayName) $($_.DisplayVersion) $($_.Publisher) [$($_.Hive)/$($_.View)/$($_.Key)]"
}
Show-Delta 'Executables' $beforeState.Executables $afterState.Executables {
    "$($_.Path) $($_.FileVersion) $($_.SignatureStatus) $($_.SignerThumbprint)"
}
Show-Delta 'Processes' $beforeState.Processes $afterState.Processes {
    "$($_.Name) pid=$($_.Id) owner=$($_.OwnerSid) path=$($_.Path)"
}
foreach ($warning in @($beforeState.Warnings) + @($afterState.Warnings) | Sort-Object -Unique) {
    "[SNAPSHOT WARNING] $warning"
}

if ($PSBoundParameters.ContainsKey('ExpectUpgradeCode')) {
    if (-not $FromVersion -or -not $ToVersion -or -not $ExpectScope) {
        throw 'An expected upgrade requires FromVersion, ToVersion and ExpectScope.'
    }
    $initial = @($beforeState.Products | Where-Object { $_.UpgradeCode -and [guid]$_.UpgradeCode -eq $ExpectUpgradeCode })
    $final = @($afterState.Products | Where-Object { $_.UpgradeCode -and [guid]$_.UpgradeCode -eq $ExpectUpgradeCode })
    if ($unknown.Count -or $initial.Count -ne 1 -or $final.Count -ne 1 -or
        $initial[0].Version -ne $FromVersion -or $final[0].Version -ne $ToVersion -or
        $initial[0].Scope -ne $ExpectScope -or $final[0].Scope -ne $ExpectScope -or
        -not $initial[0].Folder -or $initial[0].Folder -ne $final[0].Folder -or
        -not $initial[0].AddRemovePrograms -or -not $final[0].AddRemovePrograms -or
        $initial[0].ExePath -notin $beforeState.Executables.Path -or $final[0].ExePath -notin $afterState.Executables.Path) {
        throw "Upgrade evidence did not match $FromVersion -> $ToVersion in $ExpectScope scope at the original location."
    }
    "[PASS] $FromVersion -> $ToVersion, $ExpectScope, original folder, one copy."
}
