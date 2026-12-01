$file = Join-Path $PSScriptRoot 'lib/dialogs/reading_order_dialog.dart'
$lines = Get-Content $file -Encoding UTF8

Write-Host "=== Section Up block (lines 635-648) ==="
for ($i = 634; $i -le 647; $i++) {
    $ln = $lines[$i]
    # Count leading whitespace characters
    $match = [regex]::Match($ln, '^(\s+)')
    if ($match.Success) {
        $ws = $match.Value
        $hasTab = $ws.Contains("`t")
        $tabCount = ([regex]::Matches($ws, "`t")).Count
        $spaceCount = $ws.Length - $tabCount
        Write-Host "L$($i+1): tabs=$tabCount spaces=$spaceCount total_ws=$($ws.Length)"
    } else {
        Write-Host "L$($i+1): (no leading whitespace)"
    }
}

Write-Host "`n=== Section Down block (lines 650-663) ==="
for ($i = 649; $i -le 662; $i++) {
    $ln = $lines[$i]
    $match = [regex]::Match($ln, '^(\s+)')
    if ($match.Success) {
        $ws = $match.Value
        $tabCount = ([regex]::Matches($ws, "`t")).Count
        $spaceCount = $ws.Length - $tabCount
        Write-Host "L$($i+1): tabs=$tabCount spaces=$spaceCount total_ws=$($ws.Length)"
    } else {
        Write-Host "L$($i+1): (no leading whitespace)"
    }
}

Write-Host "`n=== Item Up block (lines 903-916) ==="
for ($i = 902; $i -le 915; $i++) {
    $ln = $lines[$i]
    $match = [regex]::Match($ln, '^(\s+)')
    if ($match.Success) {
        $ws = $match.Value
        $tabCount = ([regex]::Matches($ws, "`t")).Count
        $spaceCount = $ws.Length - $tabCount
        Write-Host "L$($i+1): tabs=$tabCount spaces=$spaceCount total_ws=$($ws.Length)"
    } else {
        Write-Host "L$($i+1): (no leading whitespace)"
    }
}

Write-Host "`n=== Item Down block (lines 918-931) ==="
for ($i = 917; $i -le 930; $i++) {
    $ln = $lines[$i]
    $match = [regex]::Match($ln, '^(\s+)')
    if ($match.Success) {
        $ws = $match.Value
        $tabCount = ([regex]::Matches($ws, "`t")).Count
        $spaceCount = $ws.Length - $tabCount
        Write-Host "L$($i+1): tabs=$tabCount spaces=$spaceCount total_ws=$($ws.Length)"
    } else {
        Write-Host "L$($i+1): (no leading whitespace)"
    }
}
