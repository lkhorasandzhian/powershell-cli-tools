@{
    # Selecting every rule alone does not activate the opt-in rules.
    IncludeRules = @('*')
    Rules = @{
        PSAlignAssignmentStatement               = @{ Enable = $true }
        PSAvoidExclaimOperator                   = @{ Enable = $true }
        PSAvoidLongLines                         = @{ Enable = $true }
        PSAvoidSemicolonsAsLineTerminators       = @{ Enable = $true }
        PSAvoidUsingDoubleQuotesForConstantString = @{ Enable = $true }
        PSPlaceCloseBrace                        = @{ Enable = $true }
        PSPlaceOpenBrace                         = @{ Enable = $true }
        PSUseConsistentIndentation               = @{ Enable = $true }
        PSUseConsistentWhitespace                = @{ Enable = $true }
        PSUseCorrectCasing                       = @{ Enable = $true }

        PSUseCompatibleSyntax = @{
            Enable = $true
            TargetVersions = @('7.2')
        }
        # The newest built-in Windows reference data predates PowerShell 7.2.
        # Findings from these three reference profiles are advisory.
        PSUseCompatibleCommands = @{
            Enable = $true
            TargetProfiles = @('win-4_x64_10.0.18362.0_7.0.0_x64_3.1.2_core')
        }
        PSUseCompatibleTypes = @{
            Enable = $true
            TargetProfiles = @('win-4_x64_10.0.18362.0_7.0.0_x64_3.1.2_core')
        }
        PSUseCompatibleCmdlets = @{
            Compatibility = @('core-6.1.0-windows')
        }
    }
}
