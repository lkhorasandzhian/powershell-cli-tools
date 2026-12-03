param(
    [string]$Installer,
    [string]$Sandbox,
    [switch]$FailProfileUpdate,
    [switch]$FailProfileRestore
)

$ErrorActionPreference = 'Stop'
$PROFILE = Microsoft.PowerShell.Management\Join-Path $Sandbox 'profile.ps1'
. (Join-Path $PSScriptRoot 'Get-TestDate.ps1')

# These functions shadow built-in cmdlets in the child PowerShell process
# that runs the installer, leaving the parent Pester session unaffected.

function Get-Date {
    param([string]$Format)

    Get-TestDate -Format $Format
}

function Join-Path {
    param([string]$Path, [string]$ChildPath)

    if ($ChildPath -eq 'Documents\PowerShell\Modules') {
        return (Microsoft.PowerShell.Management\Join-Path $Sandbox 'Modules')
    }
    Microsoft.PowerShell.Management\Join-Path $Path $ChildPath
}

function Add-Content {
    param([string]$LiteralPath, [string]$Value)

    if ($FailProfileUpdate -and $Value -like 'Import-Module*') {
        throw 'Test failure during profile update'
    }
    Microsoft.PowerShell.Management\Add-Content @PSBoundParameters
}

function Copy-Item {
    param([string]$LiteralPath, [string]$Destination, [switch]$Recurse, [switch]$Force)

    if ($FailProfileRestore -and $LiteralPath -like '*.bak') {
        throw 'Test failure during profile restore'
    }
    Microsoft.PowerShell.Management\Copy-Item @PSBoundParameters
}

& $Installer -Yes
