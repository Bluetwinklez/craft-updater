[CmdletBinding()]
param([Parameter(Mandatory)][string]$OutputPath, [string[]]$ExtraInstallFolder)
$ErrorActionPreference = 'Stop'

function Get-ComProperty($Object, [string]$Name, [object[]]$Arguments = @()) {
    $Object.GetType().InvokeMember($Name, 'GetProperty', $null, $Object, $Arguments)
}

function Get-ProductProperty($Product, [string]$Name) {
    try { Get-ComProperty $Product 'InstallProperty' @($Name) } catch { $null }
}

function Get-MsiValue($Database, [string]$Query) {
    $view = $Database.OpenView($Query)
    try {
        $view.Execute()
        $record = $view.Fetch()
        if ($record) { Get-ComProperty $record 'StringData' @(1) }
    } finally { $view.Close() }
}

$uninstall = 'Software\Microsoft\Windows\CurrentVersion\Uninstall'
$arpEntries = @(
    foreach ($hive in 'CurrentUser', 'LocalMachine') {
        foreach ($view in 'Registry64', 'Registry32') {
            $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, $view)
            try {
                $key = $base.OpenSubKey($uninstall)
                if (-not $key) { continue }
                try {
                    foreach ($id in $key.GetSubKeyNames()) {
                        $entry = $key.OpenSubKey($id)
                        if (-not $entry) { continue }
                        try {
                            $displayName = $entry.GetValue('DisplayName')
                            if ($displayName -notmatch '^FilmCraft(?: Reels)?(?:$|[ (])') { continue }
                            [pscustomobject]@{
                                Key = $id; Hive = $hive; View = $view; DisplayName = $displayName
                                DisplayVersion = $entry.GetValue('DisplayVersion')
                                Publisher = $entry.GetValue('Publisher')
                                InstallLocation = $entry.GetValue('InstallLocation')
                                UninstallString = $entry.GetValue('UninstallString')
                            }
                        } finally { $entry.Dispose() }
                    }
                } finally { $key.Dispose() }
            } finally { $base.Dispose() }
        }
    }
)

# ProductsEx includes the current user's managed/unmanaged products and machine installs.
# Opening the cached package in mode 0 reads its tables without triggering MSI repair.
$installer = New-Object -ComObject WindowsInstaller.Installer
$collection = @(Get-ComProperty $installer 'ProductsEx' @('', '', 7))
$warnings = [Collections.Generic.List[string]]::new()
$products = @(foreach ($product in $collection) {
    $name = Get-ProductProperty $product 'InstalledProductName'
    if ($name -notmatch '^FilmCraft(?: Reels)?(?:$|[ (])') { continue }
    $productCode = Get-ComProperty $product 'ProductCode'
    $context = [int](Get-ComProperty $product 'Context')
    $scope = if ($context -eq 4) { 'Machine' } else { 'User' }
    $scopeHive = if ($scope -eq 'Machine') { 'LocalMachine' } else { 'CurrentUser' }
    $arp = @($arpEntries | Where-Object { $_.Key -eq $productCode -and $_.Hive -eq $scopeHive })
    $folder = Get-ProductProperty $product 'InstallLocation'
    if (-not $folder) { $folder = $arp | Where-Object InstallLocation | Select-Object -First 1 -ExpandProperty InstallLocation }
    $cachedMsi = Get-ProductProperty $product 'LocalPackage'
    $upgradeCode = $null
    $exe = $null
    if ($cachedMsi -and (Test-Path -LiteralPath $cachedMsi -PathType Leaf)) {
        try {
            $db = $installer.OpenDatabase($cachedMsi, 0)
            $upgradeCode = Get-MsiValue $db "SELECT Property.Value FROM Property WHERE Property.Property = 'UpgradeCode'"
            $component = Get-MsiValue $db "SELECT Component.ComponentId FROM Component, File WHERE Component.Component = File.Component_ AND File.File = 'FilmcraftExe'"
            if ($component) {
                $componentPath = Get-ComProperty $installer 'ComponentPath' @($productCode, $component)
                if ($componentPath -and (Split-Path -Leaf $componentPath) -ieq 'filmcraft.exe') {
                    $exe = $componentPath
                    $folder = Split-Path -Parent $exe
                }
            }
        } catch { $warnings.Add("MSI metadata unavailable for $productCode. $($_.Exception.Message)") }
    }
    if (-not $upgradeCode) { $warnings.Add("UpgradeCode unavailable for $productCode.") }
    if (-not $exe -and $folder) { $exe = Join-Path $folder 'filmcraft.exe' }
    if (-not $folder) { $warnings.Add("Install folder unavailable for $productCode.") }
    [pscustomobject]@{
        Name = $name; ProductCode = $productCode; UpgradeCode = $upgradeCode
        Version = Get-ProductProperty $product 'VersionString'
        Scope = $scope; Context = $context; Folder = $folder; ExePath = $exe
        AddRemovePrograms = $arp
    }
})

$processes = @(Get-CimInstance Win32_Process -Filter "Name='filmcraft.exe' OR Name='filmcraft-cli.exe'" | ForEach-Object {
    $owner = Invoke-CimMethod -InputObject $_ -MethodName GetOwnerSid -ErrorAction SilentlyContinue
    [pscustomobject]@{
        Name = $_.Name; Id = $_.ProcessId; ParentId = $_.ParentProcessId; SessionId = $_.SessionId
        Path = $_.ExecutablePath; CreatedAt = $_.CreationDate; OwnerSid = $owner.Sid
    }
})
$paths = @($products | ForEach-Object ExePath) + @($processes | Where-Object Name -eq 'filmcraft.exe' | ForEach-Object Path)
$paths += @(foreach ($folder in $ExtraInstallFolder) { Join-Path $folder 'filmcraft.exe' })
$executables = @(foreach ($path in ($paths | Where-Object { $_ } | Sort-Object -Unique)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
    $file = Get-Item -LiteralPath $path
    $sig = Get-AuthenticodeSignature -FilePath $file.FullName
    [pscustomobject]@{
        Path = $file.FullName; FileVersion = $file.VersionInfo.FileVersion
        ProductVersion = $file.VersionInfo.ProductVersion
        SignatureStatus = $sig.Status.ToString(); Signer = $sig.SignerCertificate.Subject
        SignerThumbprint = $sig.SignerCertificate.Thumbprint
    }
})
$snapshot = [pscustomobject]@{
    SchemaVersion = 1; CapturedAtUtc = [DateTime]::UtcNow.ToString('o')
    ObserverSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    Products = $products; AddRemovePrograms = $arpEntries
    Executables = $executables; Processes = $processes; Warnings = @($warnings)
}
$parent = Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))
New-Item -Path $parent -ItemType Directory -Force | Out-Null
$snapshot | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $OutputPath -Encoding UTF8
$snapshot
