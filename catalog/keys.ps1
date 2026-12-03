param([Parameter(Mandatory)] [string] $Launcher)
$ErrorActionPreference = 'Stop'
$directory = Join-Path $env:USERPROFILE '.craft-hub'
$user = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value

function Protect-KeyPath([string] $Path, [switch] $Directory) {
    if ((Get-Item -LiteralPath $Path).Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'The signing key and its directory must not be junctions or symlinks.'
    }
    $permission = if ($Directory) { '(OI)(CI)F' } else { 'F' }
    & icacls $Path /inheritance:r /grant:r ('*{0}:{1}' -f $user,$permission) | Out-Null
    if ($LASTEXITCODE) { throw 'Could not restrict the signing-key ACL.' }
    $acl = Get-Acl -LiteralPath $Path
    $otherSids = $acl.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) |
        Where-Object { $_.IdentityReference.Value -ne $user } |
        ForEach-Object { $_.IdentityReference.Value } | Select-Object -Unique
    foreach ($sid in $otherSids) {
        & icacls $Path /remove "*$sid" | Out-Null
        if ($LASTEXITCODE) { throw 'Could not remove an unrelated signing-key ACL entry.' }
    }
    $acl = Get-Acl -LiteralPath $Path
    $rules = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
    if (-not $acl.AreAccessRulesProtected -or $rules.Count -ne 1 -or
        $rules[0].IdentityReference.Value -ne $user -or $rules[0].AccessControlType -ne 'Allow') {
        throw 'Signing-key ownership check failed.'
    }
    & icacls $Path /verify | Out-Null
    if ($LASTEXITCODE) { throw 'Signing-key ACL verification failed.' }
}
$null = New-Item -Path $directory -ItemType Directory -Force
Protect-KeyPath $directory -Directory
foreach ($name in 'catalog-signing.key', 'test-signing.key') {
    $path = Join-Path $directory $name
    if (Test-Path -LiteralPath $path) { Protect-KeyPath $path }
}
& python (Join-Path $PSScriptRoot 'catalog_tool.py') keys --launcher $Launcher --key-dir $directory
if ($LASTEXITCODE) { exit $LASTEXITCODE }
foreach ($name in 'catalog-signing.key', 'test-signing.key') { Protect-KeyPath (Join-Path $directory $name) }