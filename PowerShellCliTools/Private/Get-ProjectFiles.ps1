function Get-ProjectFiles {
    [CmdletBinding()]
    param(
        [string[]]$ExcludeDirectories = @('node_modules', 'bin', 'obj'),
        [switch]$SortByName
    )

    $location = Get-Location
    if ($location.Provider.Name -ne 'FileSystem') {
        throw 'Project counters require a file system location.'
    }

    $root = $location.ProviderPath
    foreach ($segment in $root -split '[\\/]') {
        if ($segment -in $ExcludeDirectories) {
            return
        }
    }

    $options = [IO.EnumerationOptions]::new()
    $options.AttributesToSkip = [IO.FileAttributes]::Hidden
    $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $pending.Push([IO.DirectoryInfo]::new($root))
    while ($pending.Count -gt 0) {
        $directory = $pending.Pop()
        try {
            $entries = $directory.GetFileSystemInfos('*', $options)
        }
        catch [IO.IOException], [UnauthorizedAccessException] {
            continue
        }

        # Match Get-ChildItem's traversal order so mixed-case extensions keep their spelling.
        for ($i = $entries.Length - 1; $i -ge 0; $i--) {
            $entry = $entries[$i]
            if ($entry -is [IO.DirectoryInfo] -and $entry.Name -notin $ExcludeDirectories) {
                if (($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -and $entry.LinkTarget) {
                    continue
                }
                $pending.Push($entry)
            }
        }
        if ($SortByName -and $entries.Length -gt 1) {
            [Array]::Sort([string[]]$entries.Name, [object[]]$entries, [StringComparer]::CurrentCultureIgnoreCase)
        }
        foreach ($entry in $entries) {
            if ($entry -is [IO.FileInfo]) {
                $entry
            }
        }
    }
}

[string[]]$script:BinaryExtensions = @(
    '.7z',
    '.bmp',
    '.class',
    '.dll',
    '.doc',
    '.docx',
    '.exe',
    '.gif',
    '.gz',
    '.ico',
    '.jar',
    '.jpeg',
    '.jpg',
    '.mov',
    '.mp3',
    '.mp4',
    '.pdf',
    '.png',
    '.ppt',
    '.pptx',
    '.rar',
    '.so',
    '.tar',
    '.tif',
    '.tiff',
    '.wav',
    '.webp',
    '.xls',
    '.xlsx',
    '.zip'
)

function Get-EmptyExtensionCount {
    param([string]$Extension)

    [pscustomobject]@{
        Extension = $Extension
        Files = 0
        # A binary extension has no line row. An empty text file has zero lines.
        Lines = if ($Extension -notin $script:BinaryExtensions) { 0L }
    }
}

function Measure-ProjectFile {
    [CmdletBinding()]
    param(
        [string[]]$Exts,
        [switch]$CountLines
    )

    $all = $Exts -contains '*'
    $byExtension = @{}
    # Preserve the requested order and spelling, but share totals for duplicate keys.
    $requested = if (-not $all) {
        foreach ($ext in $Exts) {
            $key = if ($ext.StartsWith('.')) { $ext } else { ".$ext" }
            $byExtension[$key] ??= Get-EmptyExtensionCount -Extension $key
            $key
        }
    }

    Get-ProjectFiles -SortByName:$all | ForEach-Object {
        $ext = $_.Extension
        $total = $byExtension[$ext]
        if ($null -eq $total) {
            if (-not $all) {
                return
            }
            $total = Get-EmptyExtensionCount -Extension $ext
            $byExtension[$ext] = $total
        }

        $total.Files++
        if ($CountLines -and $null -ne $total.Lines) {
            $path = $_.FullName
            try {
                $total.Lines += [Linq.Enumerable]::Count([IO.File]::ReadLines($path))
            }
            catch {
                Write-Verbose "Failed to read file: $path"
            }
        }
    }

    [pscustomobject]@{ ByExtension = $byExtension; Requested = $requested }
}

function Format-ProjectCount {
    param(
        $Counts,
        [ValidateSet('Files', 'Lines')]
        [string]$Property
    )

    if ($Counts.Requested) {
        foreach ($ext in $Counts.Requested) {
            $value = $Counts.ByExtension[$ext].$Property
            if ($null -ne $value) {
                '{0,-10} {1}' -f $ext, $value
            }
        }
        return
    }

    # Reproduce the original Group-Object order before sorting totals, including ties.
    $Counts.ByExtension.Values |
        Where-Object { $null -ne $_.$Property } |
        Sort-Object -Property Extension |
        Sort-Object -Property $Property -Descending |
        ForEach-Object {
            $name = if ($_.Extension) { $_.Extension } else { '[no ext]' }
            '{0,-10} {1}' -f $name, $_.$Property
        }
}
