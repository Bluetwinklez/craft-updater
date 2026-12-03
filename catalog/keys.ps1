param([Parameter(Mandatory)] [string] $Launcher)
$ErrorActionPreference = 'Stop'
$directory = Join-Path $env:USERPROFILE '.craft-hub'
$user = [Security.Principal.WindowsIdentity]::GetCurrent().User
$null = New-Item -Path $directory -ItemType Directory -Force
if ((Get-Item -LiteralPath $directory).Attributes -band [IO.FileAttributes]::ReparsePoint) {
    throw 'The key directory must not be a junction or symlink.'
}
$acl = Get-Acl -LiteralPath $directory
$acl.SetAccessRuleProtection($true, $false)
foreach ($identity in ($acl.Access | ForEach-Object IdentityReference | Select-Object -Unique)) {
    $acl.PurgeAccessRules($identity)
}
$acl.SetAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
    $user, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow'
))
Set-Acl -LiteralPath $directory -AclObject $acl
& icacls $directory /inheritance:r /grant:r "*${user}:(OI)(CI)F"
if ($LASTEXITCODE) { throw 'Unable to set the key directory ACL.' }
& icacls $directory /verify
if ($LASTEXITCODE) { throw 'Key directory ACL verification failed.' }
foreach ($name in 'catalog-signing.key', 'test-signing.key') {
    $path = Join-Path $directory $name
    if (Test-Path -LiteralPath $path) {
        if ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'The private key must not be a symlink.'
        }
        $fileAcl = Get-Acl -LiteralPath $path
        $fileAcl.SetAccessRuleProtection($true, $false)
        foreach ($identity in ($fileAcl.Access | ForEach-Object IdentityReference | Select-Object -Unique)) {
            $fileAcl.PurgeAccessRules($identity)
        }
        $fileAcl.SetAccessRule([Security.AccessControl.FileSystemAccessRule]::new($user, 'FullControl', 'Allow'))
        Set-Acl -LiteralPath $path -AclObject $fileAcl
    }
}
& python (Join-Path $PSScriptRoot 'catalog_tool.py') keys --launcher $Launcher --key-dir $directory
if ($LASTEXITCODE) { exit $LASTEXITCODE }
