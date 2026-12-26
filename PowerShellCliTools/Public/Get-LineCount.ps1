function Get-LineCount {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Exts
    )

    $counts = Measure-ProjectFile -Exts $Exts -CountLines
    Format-ProjectCount -Counts $counts -Property Lines
}
