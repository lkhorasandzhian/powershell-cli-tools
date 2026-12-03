function Get-TestDate {
    param([string]$Format)

    [datetime]::new(2026, 4, 8, 20, 51, 0).ToString($Format)
}
