#Requires -Version 7.4
<#
.SYNOPSIS
    Check the application, development scripts or both with PSScriptAnalyzer.
.DESCRIPTION
    Write reports before failing on blocking findings. SourceRoot selects the code
    to check, while the policy always comes from the checkout containing this script.
#>
[CmdletBinding()]
param(
    [Alias('Profile')]
    [ValidateSet('Application', 'Development', 'All')]
    [string]$AnalysisProfile = 'All',
    [string]$SourceRoot = "$PSScriptRoot/../..",
    [string]$OutputDirectory,
    [switch]$InstallIfMissing
)

$ErrorActionPreference = 'Stop'
$version = '1.24.0'
if ($InstallIfMissing -and -not (Get-Module -ListAvailable PSScriptAnalyzer | Where-Object Version -EQ ([version]$version))) {
    Install-Module PSScriptAnalyzer -RequiredVersion $version -Repository PSGallery -Scope CurrentUser -Force
}
Import-Module PSScriptAnalyzer -RequiredVersion $version -Scope Local

$securityRules = @(
    'PSAvoidGlobalAliases'
    'PSAvoidUsingAllowUnencryptedAuthentication'
    'PSAvoidUsingBrokenHashAlgorithms'
    'PSAvoidUsingComputerNameHardcoded'
    'PSAvoidUsingConvertToSecureStringWithPlainText'
    'PSAvoidUsingInvokeExpression'
    'PSAvoidUsingPlainTextForPassword'
    'PSAvoidUsingUsernameAndPasswordParams'
    'PSUsePSCredentialType'
)
$documentationRules = @(
    'PSProvideCommentHelp'
    'PSAvoidNullOrEmptyHelpMessageAttribute'
    'PSUseUTF8EncodingForHelpFile'
)
$applicationBlockers = @(
    'PSAvoidAssignmentToAutomaticVariable'
    'PSAvoidInvokingEmptyMembers'
    'PSAvoidOverwritingBuiltInCmdlets'
    'PSAvoidUsingEmptyCatchBlock'
    'PSMisleadingBacktick'
    'PSPossibleIncorrectComparisonWithNull'
    'PSPossibleIncorrectUsageOfAssignmentOperator'
    'PSPossibleIncorrectUsageOfRedirectionOperator'
    'PSUseUsingScopeModifierInNewRunspaces'
)

function Get-AnalysisFinding {
    param($Diagnostic, [string]$Path, [string]$Scope)

    $rule = $Diagnostic.RuleName
    $severity = $Diagnostic.Severity.ToString()
    $blocking = $rule -in $securityRules
    if ($severity -eq 'ParseError') {
        $severity = 'Error'
        $blocking = $true
    }
    elseif ($rule -in $documentationRules) {
        $severity = 'Information'
        $blocking = $false
    }
    elseif ($Scope -eq 'Application' -and ($severity -eq 'Error' -or $rule -in $applicationBlockers)) {
        $blocking = $true
    }

    [pscustomobject]@{
        File = $Path
        Line = [Math]::Max(1, [int]$Diagnostic.Line)
        Column = [Math]::Max(1, [int]$Diagnostic.Column)
        Rule = $rule
        Severity = $severity
        Blocking = $blocking
        Message = $Diagnostic.Message
    }
}

$root = (Resolve-Path -LiteralPath $SourceRoot).ProviderPath
if ($OutputDirectory) {
    $OutputDirectory = (New-Item -ItemType Directory -Force -Path $OutputDirectory).FullName
}
$targets = [ordered]@{
    Application = @('PowerShellCliTools', 'install.ps1')
    Development = @('tests', 'test', '.github/scripts')
}

$totalBlocking = 0
foreach ($scope in $targets.Keys) {
    if ($AnalysisProfile -notin 'All', $scope) { continue }

    $settings = Import-PowerShellDataFile -LiteralPath "$PSScriptRoot/../psscriptanalyzer/$scope.psd1"
    $files = @(foreach ($target in $targets[$scope]) {
        $item = Get-Item -LiteralPath (Join-Path $root $target) -Force
        if ($item.PSIsContainer) {
            Get-ChildItem -LiteralPath $item.FullName -Recurse -File -Force |
                Where-Object Extension -In '.ps1', '.psm1', '.psd1'
        }
        else {
            $item
        }
    })
    if (-not $files.Count) { throw "No PowerShell files found for $scope." }

    $findings = @(foreach ($file in $files | Sort-Object FullName) {
        $path = [IO.Path]::GetRelativePath($root, $file.FullName).Replace('\', '/')
        foreach ($diagnostic in Invoke-ScriptAnalyzer -Path $file.FullName -Settings $settings) {
            Get-AnalysisFinding -Diagnostic $diagnostic -Path $path -Scope $scope
        }
    })

    $report = [pscustomobject]@{
        Profile = $scope
        Version = $version
        Files = $files.Count
        Errors = $findings.Where({ $_.Severity -eq 'Error' }).Count
        Warnings = $findings.Where({ $_.Severity -eq 'Warning' }).Count
        Information = $findings.Where({ $_.Severity -eq 'Information' }).Count
        Blocking = $findings.Where({ $_.Blocking }).Count
        Findings = $findings
    }
    if ($OutputDirectory) {
        $report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$OutputDirectory/$scope.json" -Encoding utf8
        & "$PSScriptRoot/Export-AnalysisSarif.ps1" -Report $report -Path "$OutputDirectory/$scope.sarif"
    }

    $report | Format-Table Profile, Files, Errors, Warnings, Information, Blocking
    foreach ($finding in $findings) {
        $location = "$($finding.File):$($finding.Line):$($finding.Column)"
        $message = "[$($finding.Rule)] $($finding.Message)"
        if ($finding.Blocking -and $env:GITHUB_ACTIONS -eq 'true') {
            # Keep diagnostic text and paths inside a single workflow command.
            $file = $finding.File.Replace('%', '%25').Replace("`r", '%0D').Replace("`n", '%0A')
            $file = $file.Replace(':', '%3A').Replace(',', '%2C')
            $text = $message.Replace('%', '%25').Replace("`r", '%0D').Replace("`n", '%0A')
            "::error file=$file,line=$($finding.Line),col=$($finding.Column)::$text"
        }
        else {
            $label = if ($finding.Blocking) { 'BLOCKING' } else { $finding.Severity }
            "[$label] $location $message" -replace '[\r\n]+', ' '
        }
    }
    $totalBlocking += $report.Blocking
}
if ($totalBlocking) { throw "PSScriptAnalyzer detected $totalBlocking blocking finding(s)." }
