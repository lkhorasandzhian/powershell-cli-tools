Describe 'PowerShellCliTools module' {
    BeforeAll {
        $moduleManifest = Join-Path $PSScriptRoot '..\PowerShellCliTools\PowerShellCliTools.psd1'
        Import-Module $moduleManifest -Force
    }

    It 'counts all lines in a multi-line file' {
        $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
        New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

        try {
            Set-Location $tempDir
            @('first', 'second', 'third') | Set-Content -Path '.\sample.ps1'

            $result = Get-LineCount -Exts ps1

            $result | Should -Match '\.ps1\s+3$'
        }
        finally {
            Set-Location $PSScriptRoot

            if (Test-Path $tempDir) {
                Remove-Item $tempDir -Recurse -Force
            }
        }
    }

    Context 'project counters' {
        BeforeEach {
            $sampleDir = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Path $sampleDir | Out-Null
            Push-Location -LiteralPath $sampleDir
        }

        AfterEach {
            Pop-Location
        }

        It 'returns zero for an absent extension' {
            'sample content' | Set-Content -LiteralPath './sample.ps1'
            Get-LineCount -Exts xyz -ErrorAction Stop | Should -Match '^\.xyz\s+0$'
        }

        It 'returns zero in an empty directory' {
            Get-LineCount -Exts ps1 -ErrorAction Stop | Should -Match '^\.ps1\s+0$'
        }

        It 'preserves requested order, casing and duplicates while matching extensions case-insensitively' {
            'one' | Set-Content -LiteralPath 'first.ps1'
            'two', 'three' | Set-Content -LiteralPath 'second.PS1'
            'binary' | Set-Content -LiteralPath 'icon.png'
            $exts = 'Ps1', '.xyz', 'PNG', '.ps1'

            (Get-FileCount -Exts $exts) -replace '\s+', ' ' |
                Should -BeExactly @('.Ps1 2', '.xyz 0', '.PNG 1', '.ps1 2')
            (Get-LineCount -Exts $exts) -replace '\s+', ' ' |
                Should -BeExactly @('.Ps1 3', '.xyz 0', '.ps1 3')
        }

        It 'sorts wildcard totals independently and skips binary files only for line counts' {
            'one' | Set-Content -LiteralPath 'a.ps1', 'b.ps1', 'c.ps1'
            'binary' | Set-Content -LiteralPath 'a.png', 'b.png'
            'one', 'two', 'three', 'four' | Set-Content -LiteralPath 'LICENSE'

            (Get-FileCount -Exts '*') -replace '\s+', ' ' | Should -Be @('.ps1 3', '.png 2', '[no ext] 1')
            (Get-LineCount -Exts '*') -replace '\s+', ' ' | Should -Be @('[no ext] 4', '.ps1 3')
        }

        It 'combines the same rows as the two standalone commands' {
            'one', 'two' | Set-Content -LiteralPath 'sample.ps1'
            'binary' | Set-Content -LiteralPath 'icon.png'
            $exts = 'png', 'ps1', 'xyz'
            $expected = @(Get-FileCount -Exts $exts) + @(Get-LineCount -Exts $exts)

            Get-CodeStats -Exts $exts 6>$null | Should -BeExactly $expected
        }

        It 'scans the project once for both sections of Get-CodeStats' {
            Mock Get-ProjectFiles -ModuleName PowerShellCliTools {}

            Get-CodeStats -Exts ps1, txt 6>$null | Out-Null

            Should -Invoke Get-ProjectFiles -ModuleName PowerShellCliTools -Exactly -Times 1
        }

        It 'keeps the first spelling of each extension and breaks wildcard ties by extension' {
            'one' | Set-Content -LiteralPath 'z.ps1', 'a.Ps1', 'c.txt', 'd.txt'
            $rows = Get-CodeStats -Exts '*' 6>&1 | ForEach-Object { "$_" }

            $rows | Should -BeExactly @(
                'Files:', '.Ps1       2', '.txt       2', '',
                'Lines:', '.Ps1       2', '.txt       2'
            )
        }

        It 'excludes bin, obj and node_modules at any depth but keeps similarly named directories' {
            foreach ($dir in 'bin', 'src/OBJ', 'src/deps/node_modules', 'src/bin-extra') {
                New-Item -ItemType Directory -Path $dir -Force | Out-Null
                'first', 'second' | Set-Content -LiteralPath "$dir/sample.ps1"
            }

            Get-FileCount -Exts ps1 | Should -Match '^\.ps1\s+1$'
            Get-LineCount -Exts ps1 | Should -Match '^\.ps1\s+2$'
        }
    }

    It 'exports the approved-verb commands' {
        Get-Command Get-FileCount -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command Get-LineCount -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command Get-CodeStats -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command Show-ColorTree -ErrorAction Stop | Should -Not -BeNullOrEmpty
    }

    It 'keeps the legacy aliases' {
        Get-Command file-counter -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command line-counter -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command super-counter -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command tree-color -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command la -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command .. -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command home -ErrorAction Stop | Should -Not -BeNullOrEmpty
        Get-Command repos -ErrorAction Stop | Should -Not -BeNullOrEmpty
    }
}
