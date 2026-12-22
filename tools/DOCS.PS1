# Retro Erik using Codex
# https://www.youtube.com/@RetroErik
# Render the project README as 78-column DOS CP437 text with CRLF lines.
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputLines = [Collections.Generic.List[string]]::new()

function Add-WrappedLine([string]$Value, [int]$Indent = 0) {
    $current = ''
    foreach ($word in ($Value -split '\s+')) {
        if (-not $word) { continue }
        if ($current.Length -gt $Indent -and $current.Length + 1 + $word.Length -gt 78) {
            $outputLines.Add($current)
            $current = ' ' * $Indent
        }
        if ($current.Length -gt 0 -and -not $current.EndsWith(' ')) { $current += ' ' }
        $current += $word
    }
    $outputLines.Add($current)
}

$inCode = $false
foreach ($line in [IO.File]::ReadAllLines((Join-Path $projectRoot 'README.md'))) {
    if ($line -match '^```') { $inCode = -not $inCode; continue }
    if ($inCode) {
        if ($line) { $outputLines.Add('    ' + $line) }
        else { $outputLines.Add('') }
        continue
    }
    if ($line -match '^!\[' -or $line -match '^\|[-| ]+\|$') { continue }
    $clean = $line.Replace('**', '').Replace('`', '')
    $clean = $clean -replace '\[([^\]]+)\]\(([^)]+)\)', '$1 ($2)'
    if ($clean -match '^(#{1,6}) (.+)$') {
        $title = $Matches[2].ToUpperInvariant()
        $underline = if ($Matches[1].Length -eq 1) { '=' } else { '-' }
        $outputLines.Add($title)
        $outputLines.Add($underline * $title.Length)
    }
    elseif ($clean.StartsWith('|')) {
        $columns = @($clean.Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        Add-WrappedLine ($columns -join ': ') 2
    }
    elseif ($clean.StartsWith('- ')) { Add-WrappedLine $clean 2 }
    else { Add-WrappedLine $clean }
}
$encoding = [Text.Encoding]::GetEncoding(437)
[IO.File]::WriteAllText((Join-Path $projectRoot 'game\README.TXT'),
    (($outputLines -join "`r`n") + "`r`n"), $encoding)
Write-Output 'Generated game/README.TXT: DOS CP437, CRLF, 78-column paragraphs.'
