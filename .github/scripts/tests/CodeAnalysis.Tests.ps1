Describe 'PSScriptAnalyzer profiles' {
    BeforeAll {
        $runner = Join-Path $PSScriptRoot '../Invoke-CodeAnalysis.ps1'
        $reports = Join-Path $TestDrive 'reports'
        foreach ($path in 'PowerShellCliTools', 'test', 'tests', '.github/scripts') {
            New-Item -ItemType Directory -Path "$TestDrive/$path" -Force | Out-Null
        }

        $module = @'
function Get-Fixture {
    [CmdletBinding()]
    param([Parameter(HelpMessage='')][string]$Name)
    $Name
}
Export-ModuleMember -Function Get-Fixture
'@
        $module | Set-Content -LiteralPath "$TestDrive/PowerShellCliTools/Help #1.psm1"
        $module | Set-Content -LiteralPath "$TestDrive/tests/Help #1.psm1"
        $sample = @(
            'try { Get-Item . } catch {}'
            "Invoke-Expression 'Get-Date'"
            ('#' * 130)
        )
        $sample | Set-Content -LiteralPath "$TestDrive/install.ps1"
        $sample | Set-Content -LiteralPath "$TestDrive/test/sample.ps1"
        'function Get-Broken {' | Set-Content -LiteralPath "$TestDrive/PowerShellCliTools/Broken.ps1"
        'function Get-Broken {' | Set-Content -LiteralPath "$TestDrive/.github/scripts/Broken.ps1"

        # Both reports must survive a failed Application scan.
        { & $runner -Profile All -SourceRoot $TestDrive -OutputDirectory $reports | Out-Null } |
            Should -Throw '*blocking finding*'
        function Get-AnalysisReport($Name) {
            Get-Content "$reports/$Name.json" -Raw | ConvertFrom-Json
        }
    }

    It 'checks the installer only in Application and enables opt-in rules only there' {
        $app = Get-AnalysisReport Application
        $dev = Get-AnalysisReport Development
        $app.Files | Should -Be 3
        $dev.Files | Should -Be 3
        $app.Findings.Where({ $_.Rule -eq 'PSAvoidLongLines' }).File | Should -Be 'install.ps1'
        $dev.Findings.Rule | Should -Not -Contain 'PSAvoidLongLines'
        $dev.Findings.File | Should -Not -Contain 'install.ps1'
    }

    It 'keeps documentation informational and blocks security and syntax issues in both profiles' {
        foreach ($scope in 'Application', 'Development') {
            $report = Get-AnalysisReport $scope
            foreach ($rule in 'PSProvideCommentHelp', 'PSAvoidNullOrEmptyHelpMessageAttribute') {
                $help = $report.Findings.Where({ $_.Rule -eq $rule })
                $help.Severity | Should -Be 'Information'
                $help.Blocking | Should -BeFalse
            }
            $report.Findings.Where({ $_.Rule -eq 'PSAvoidUsingInvokeExpression' }).Blocking | Should -BeTrue
            $report.Findings.Where({ $_.Rule -eq 'MissingEndCurlyBrace' }).Blocking | Should -BeTrue
        }
    }

    It 'blocks an empty catch only in the application' {
        $app = Get-AnalysisReport Application
        $dev = Get-AnalysisReport Development
        $app.Findings.Where({ $_.Rule -eq 'PSAvoidUsingEmptyCatchBlock' }).Blocking | Should -BeTrue
        $dev.Findings.Where({ $_.Rule -eq 'PSAvoidUsingEmptyCatchBlock' }).Blocking | Should -BeFalse
    }

    It 'exports the gate decision and repository-relative locations to SARIF' {
        $app = Get-AnalysisReport Application
        $run = (Get-Content "$reports/Application.sarif" -Raw | ConvertFrom-Json).runs[0]
        $run.results.Where({ $_.level -eq 'error' }).Count | Should -Be $app.Blocking
        $help = $run.results.Where({ $_.ruleId -eq 'PSProvideCommentHelp' })[0]
        $help.level | Should -Be 'note'
        $help.locations[0].physicalLocation.artifactLocation.uri | Should -Be 'PowerShellCliTools/Help%20%231.psm1'
    }

    It 'fails closed when the installer is missing from the selected source' {
        $root = Join-Path $TestDrive 'incomplete'
        New-Item -ItemType Directory -Path "$root/PowerShellCliTools" -Force | Out-Null
        { & $runner -Profile Application -SourceRoot $root } | Should -Throw '*install.ps1*'
    }

    It 'passes a development-only scan with ordinary warnings and no application files' {
        $root = Join-Path $TestDrive 'dev-only'
        foreach ($path in 'test', 'tests', '.github/scripts') {
            New-Item -ItemType Directory -Path "$root/$path" -Force | Out-Null
        }
        'try { Get-Item . } catch {}' | Set-Content -LiteralPath "$root/tests/example.ps1"
        & $runner -Profile Development -SourceRoot $root -OutputDirectory $root | Out-Null
        $result = Get-Content "$root/Development.json" -Raw | ConvertFrom-Json
        $result.Warnings | Should -Be 1
        $result.Blocking | Should -Be 0
        Test-Path "$root/Application.json" | Should -BeFalse
    }
}
