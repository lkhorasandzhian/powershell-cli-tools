function Get-FileCount {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Exts
    )

    $counts = Measure-ProjectFile -Exts $Exts
    Format-ProjectCount -Counts $counts -Property Files
}
