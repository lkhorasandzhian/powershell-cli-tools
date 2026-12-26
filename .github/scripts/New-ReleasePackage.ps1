#Requires -Version 7.4

param(
    [Parameter(Mandatory)]
    [ValidatePattern('\Av[0-9]+\.[0-9]+\.[0-9]+\z')]
    [string]$Tag,

    [Parameter(Mandatory)]
    [string]$Source,

    [Parameter(Mandatory)]
    [string]$RarPath,

    [Parameter(Mandatory)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

function Get-PackageFileHash {
    param([string]$Root)

    Get-ChildItem -LiteralPath $Root -Recurse -File -Force | ForEach-Object {
        $relativePath = [IO.Path]::GetRelativePath($Root, $_.FullName)
        "$relativePath $((Get-FileHash -LiteralPath $_.FullName).Hash)"
    }
}

$name = "Powershell_CLI_Tools_$Tag"
$outputPath = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
$temp = [IO.Directory]::CreateTempSubdirectory('release-').FullName
try {
    $package = New-Item -ItemType Directory -Path (Join-Path $temp $name)
    foreach ($item in 'PowerShellCliTools', 'install.ps1', 'README.md', 'LICENSE') {
        Copy-Item -LiteralPath (Join-Path $Source $item) -Destination $package.FullName -Recurse
    }
    $expected = Get-PackageFileHash -Root $temp

    Push-Location -LiteralPath $temp
    try {
        Compress-Archive -LiteralPath $name -DestinationPath "$outputPath/$name.zip"
        & $RarPath a -m3 "$outputPath/$name.rar" $name
    }
    finally {
        Pop-Location
    }

    # Use an independent reader to verify the top-level folder and every file.
    foreach ($extension in 'zip', 'rar') {
        $extracted = Join-Path $temp $extension
        & 7z x "$outputPath/$name.$extension" "-o$extracted" -y | Out-Null
        $actual = Get-PackageFileHash -Root $extracted
        if (Compare-Object $expected $actual -CaseSensitive) {
            throw "Unexpected contents in $name.$extension."
        }
    }
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force
}
