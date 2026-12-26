function Get-CodeStats {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Exts
    )

    Write-Host 'Files:'
    $counts = Measure-ProjectFile -Exts $Exts -CountLines
    Format-ProjectCount -Counts $counts -Property Files

    Write-Host
    Write-Host 'Lines:'
    Format-ProjectCount -Counts $counts -Property Lines
}
