#Requires -Version 7.2
param(
    [Parameter(Mandatory)]$Report,
    [Parameter(Mandatory)][string]$Path
)

$ErrorActionPreference = 'Stop'
$results = @(foreach ($finding in $Report.Findings) {
    # GitHub uses the result level for annotations. Keep the analyzer severity
    # separately so a security warning can fail CI without losing its origin.
    $level = if ($finding.Blocking) { 'error' }
             elseif ($finding.Severity -eq 'Information') { 'note' }
             else { 'warning' }
    $uri = ($finding.File.Split('/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    [ordered]@{
        ruleId = $finding.Rule
        level = $level
        message = @{ text = $finding.Message }
        locations = @(@{
            physicalLocation = @{
                artifactLocation = @{ uri = $uri }
                region = @{ startLine = $finding.Line; startColumn = $finding.Column }
            }
        })
        properties = @{ severity = $finding.Severity; blocking = $finding.Blocking }
    }
})

$rules = @($Report.Findings | Select-Object -ExpandProperty Rule -Unique | Sort-Object | ForEach-Object {
    @{ id = $_; shortDescription = @{ text = $_ } }
})
$log = [ordered]@{
    '$schema' = 'https://json.schemastore.org/sarif-2.1.0.json'
    version = '2.1.0'
    runs = @(@{
        tool = @{
            driver = @{
                name = 'PSScriptAnalyzer'
                version = $Report.Version
                informationUri = 'https://github.com/PowerShell/PSScriptAnalyzer'
                rules = $rules
            }
        }
        results = $results
    })
}
$log | ConvertTo-Json -Depth 15 | Set-Content -LiteralPath $Path -Encoding utf8
