Describe 'PowerShellCliTools installer' {
    BeforeAll {
        $installer = Join-Path $PSScriptRoot '..\install.ps1'
        $pwsh = (Get-Process -Id $PID).Path
        $runner = Join-Path $PSScriptRoot 'Run-Installer.ps1'
        . (Join-Path $PSScriptRoot 'Invoke-TestInstaller.ps1')
        . (Join-Path $PSScriptRoot 'Get-TestDate.ps1')
    }

    BeforeEach {
        $caseDir = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $caseProfile = Join-Path $caseDir 'profile.ps1'
        $moduleDir = Join-Path $caseDir 'Modules\PowerShellCliTools'
        New-Item -ItemType Directory -Path $caseDir | Out-Null
        Set-Content -LiteralPath $caseProfile -Value '# My PowerShell settings' -NoNewline
        Set-Content -LiteralPath "$caseProfile.bak" -Value '# My backup' -NoNewline
    }

    It 'preserves a user backup and cleans up its own backup on success' {
        $result = Invoke-TestInstaller

        $result.ExitCode | Should -Be 0 -Because $result.Output
        Get-Content -LiteralPath "$caseProfile.bak" -Raw | Should -Be '# My backup'
        Get-Content -LiteralPath $caseProfile -Raw | Should -Match '# My PowerShell settings'
        Get-Content -LiteralPath $caseProfile -Raw | Should -Match 'Import-Module'
        Join-Path $moduleDir 'PowerShellCliTools.psd1' | Should -Exist
        @(Get-ChildItem -LiteralPath $caseDir -Filter '*.bak').Count | Should -Be 1
    }

    It 'restores the profile and the previous module and exits nonzero when the update fails' {
        New-Item -ItemType Directory -Path $moduleDir -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $moduleDir 'previous-version.txt') -Value 'previous'

        $result = Invoke-TestInstaller -InstallerArguments '-FailProfileUpdate'

        $result.ExitCode | Should -Not -Be 0
        $result.Output | Should -Match 'Test failure during profile update'
        Get-Content -LiteralPath $caseProfile -Raw | Should -Be '# My PowerShell settings'
        Get-Content -LiteralPath "$caseProfile.bak" -Raw | Should -Be '# My backup'
        Join-Path $moduleDir 'previous-version.txt' | Should -Exist
        Join-Path $moduleDir 'PowerShellCliTools.psd1' | Should -Not -Exist
        @(Get-ChildItem -LiteralPath $caseDir -Filter '*.bak').Count | Should -Be 1
    }

    It 'keeps its dated backup for recovery when restore fails and the first name was taken' {
        $timestamp = Get-TestDate -Format 'yyyy-MM-dd_HH-mm-ss'
        $existingDatedBackup = "$caseProfile.$timestamp.bak"
        Set-Content -LiteralPath $existingDatedBackup -Value '# Earlier backup' -NoNewline

        $result = Invoke-TestInstaller -InstallerArguments '-FailProfileUpdate', '-FailProfileRestore'

        $result.ExitCode | Should -Not -Be 0
        $result.Output | Should -Match 'Test failure during profile restore'
        Get-Content -LiteralPath "$caseProfile.$timestamp.2.bak" -Raw |
            Should -Be '# My PowerShell settings'
        Get-Content -LiteralPath $existingDatedBackup -Raw | Should -Be '# Earlier backup'
        Get-Content -LiteralPath "$caseProfile.bak" -Raw | Should -Be '# My backup'
        $moduleDir | Should -Not -Exist
    }
}
