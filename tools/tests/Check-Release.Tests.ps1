#requires -Version 5.1

Describe 'FilmCraft Reels release checker' {
    BeforeAll {
        $script:checker = Join-Path $PSScriptRoot '../check-release.ps1'
        $script:fixtures = Join-Path $TestDrive 'fixtures'
        $parameters = @{ OutputPath = $script:fixtures }
        if ($env:CRAFT_TEST_WIX_COMMAND) { $parameters.WixCommand = $env:CRAFT_TEST_WIX_COMMAND }
        if ($env:CRAFT_TEST_WIX_DLL) { $parameters.WixPrefixArguments = @($env:CRAFT_TEST_WIX_DLL) }
        & (Join-Path $PSScriptRoot 'fixtures/New-Fixtures.ps1') @parameters

        function Invoke-Checker {
            param([string]$Case, [hashtable]$Options = @{ AllowTestSignature = $true })

            $folder = Join-Path $script:fixtures $Case
            $lines = & $script:checker -Path $folder @Options
            return @{ Code = $LASTEXITCODE; Lines = $lines }
        }
    }

    It 'accepts a matching x64 package with a valid test signature' {
        $result = Invoke-Checker 'valid'
        $result.Code | Should -Be 0
        $result.Lines | Should -HaveCount 12
        $result.Lines | ForEach-Object { $_ | Should -Match '^GEÇTİ \|' }
    }

    It 'rejects <Case> on <Check>' -TestCases @(
        @{ Case = 'bad-sha'; Check = 'SHA256SUMS.txt' }
        @{ Case = 'wrong-version'; Check = 'MSI ProductVersion' }
        @{ Case = 'wrong-upgrade-code'; Check = 'MSI UpgradeCode' }
        @{ Case = 'missing-sums'; Check = 'SHA256SUMS.txt' }
        @{ Case = 'extra-file'; Check = 'Dosya kümesi' }
        @{ Case = 'unsigned'; Check = 'Authenticode imzası' }
    ) {
        param($Case, $Check)
        $result = Invoke-Checker $Case
        $result.Code | Should -Be 1
        ($result.Lines -join "`n") | Should -Match "(?m)^KALDI \| $([regex]::Escape($Check)) \|"
    }

    It 'rejects a self-signed package unless test signatures are enabled' {
        $result = Invoke-Checker 'valid' -Options @{}
        $result.Code | Should -Be 1
        ($result.Lines -join "`n") | Should -Match '(?m)^KALDI \| Authenticode imzası \|'
    }

    It 'rejects a signer with an unexpected publisher name' {
        $result = Invoke-Checker 'valid' -Options @{ AllowTestSignature = $true; Publisher = 'Other Publisher' }
        $result.Code | Should -Be 1
        ($result.Lines -join "`n") | Should -Match '(?m)^KALDI \| İmza yayıncısı \|'
    }

    It 'requires the supplied tag to match the filename and MSI version' {
        $folder = Join-Path $script:fixtures 'valid'
        $lines = & $script:checker -Path $folder -AllowTestSignature -Tag 'v0.21.2'
        $LASTEXITCODE | Should -Be 1
        ($lines -join "`n") | Should -Match '(?m)^KALDI \| MSI ProductVersion \|'
    }

    Context 'GitHub release metadata and assets' {
        BeforeEach {
            $folder = Join-Path $script:fixtures 'valid'
            $filesById = @{}
            $id = 0
            $assets = foreach ($file in Get-ChildItem -LiteralPath $folder -File) {
                $id++
                $filesById["$id"] = $file.FullName
                $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
                [pscustomobject]@{ name = $file.Name; id = $id; state = 'uploaded'; size = $file.Length; digest = "sha256:$hash" }
            }
            $release = [pscustomobject]@{
                tag_name = 'v0.21.1'
                draft = $false
                prerelease = $false
                assets = $assets
            }
            $global:CraftUpdaterPesterGitHubFixture = @{ Release = $release; FilesById = $filesById }
            Mock Invoke-RestMethod { $global:CraftUpdaterPesterGitHubFixture.Release }
            Mock Invoke-WebRequest {
                $file = $global:CraftUpdaterPesterGitHubFixture.FilesById[([uri]$Uri).Segments[-1]]
                Copy-Item -LiteralPath $file -Destination $OutFile
            }
        }

        AfterEach {
            Remove-Variable -Name CraftUpdaterPesterGitHubFixture -Scope Global -ErrorAction SilentlyContinue
        }

        It 'accepts a published release with matching digests' {
            $lines = & $script:checker -Tag 'v0.21.1' -AllowTestSignature
            $LASTEXITCODE | Should -Be 0
            ($lines -join "`n") | Should -Match '(?m)^GEÇTİ \| GitHub digest \|'
            Should -Invoke Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                "$Uri" -eq 'https://api.github.com/repos/Bluetwinklez/filmcraft-releases/releases/tags/v0.21.1'
            }
        }

        It 'rejects a GitHub digest mismatch despite a matching checksum manifest' {
            $global:CraftUpdaterPesterGitHubFixture.Release.assets[0].digest = "sha256:$('0' * 64)"
            $lines = & $script:checker -Tag 'v0.21.1' -AllowTestSignature
            $LASTEXITCODE | Should -Be 1
            ($lines -join "`n") | Should -Match '(?m)^KALDI \| GitHub digest \|'
            ($lines -join "`n") | Should -Match '(?m)^GEÇTİ \| SHA256SUMS\.txt \|'
        }

        It 'rejects a prerelease' {
            $global:CraftUpdaterPesterGitHubFixture.Release.prerelease = $true
            $lines = & $script:checker -Tag 'v0.21.1' -AllowTestSignature
            $LASTEXITCODE | Should -Be 1
            ($lines -join "`n") | Should -Match '(?m)^KALDI \| Yayın durumu \|'
        }

        It 'finds and accepts a draft using the authenticated release list' {
            $global:CraftUpdaterPesterGitHubFixture.Release.draft = $true
            $savedToken = $env:GH_TOKEN
            try {
                $env:GH_TOKEN = 'fixture'
                $lines = & $script:checker -Tag 'v0.21.1' -ExpectDraft -AllowTestSignature
                $LASTEXITCODE | Should -Be 0
                ($lines -join "`n") | Should -Match '(?m)^GEÇTİ \| Yayın durumu \| Draft=True'
                Should -Invoke Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                    "$Uri" -like '*/releases?per_page=100&page=1' -and $Headers.Authorization -eq 'Bearer fixture'
                }
            }
            finally {
                $env:GH_TOKEN = $savedToken
            }
        }
    }
}
