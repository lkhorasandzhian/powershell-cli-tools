function Invoke-TestInstaller {
    param([string[]]$InstallerArguments)

    $PSNativeCommandUseErrorActionPreference = $false
    $output = & $pwsh -NoProfile -NonInteractive -File $runner -Installer $installer -Sandbox $caseDir @InstallerArguments 2>&1
    [pscustomobject]@{
        ExitCode = $LASTEXITCODE
        Output   = $output -join [Environment]::NewLine
    }
}
