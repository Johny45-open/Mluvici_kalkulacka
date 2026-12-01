$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$lines = Get-Content $file -Encoding UTF8

Write-Host "=== Before replacement ==="
Write-Host "Lines: $($lines.Count)"

# Build section button replacement content (lines 635-663, indices 634-662)
$sectionReplacementEndsAt = [Math]::Min(663, $lines.Count) # line numbers are what we replace
$sectionStartLine = 635

# Section block replacement (removes sematics wrapper lines 635-648 for UP and 650-663 for DOWN)
# Lines to keep: comment + two OutlinedButtons
$sectionNewContent = @(
    "                                    // OutlinedButton má vlastní plnou sémantiku.",
    "                                   OutlinedButton(",
    "                                         onPressed: isFirst ? null : () => _moveSection(i, -1),",
    "                                         child: Text(p._s('Výše', 'Up')),",
    "                                     ),",
    "                                    const SizedBox(width: 4),",
    "                                   OutlinedButton(",
    "                                         onPressed: isLast ? null : () => _moveSection(i, 1),",
    "                                         child: Text(p._s('Níže', 'Down')),",
    "                                     ),"
)

# Item button replacement (lines 903-931, indices 902-930)
$itemNewContent = @(
    "                                    OutlinedButton(",
    "                                              onPressed: isFirst ? null : () => _moveItem(i, -1),",
    "                                               child: Text(p._s('Výše', 'Up')),",
    "                                           ),",
    "                                       const SizedBox(width: 4),",
    "                                      OutlinedButton(",
    "                                               onPressed: isLast ? null : () => _moveItem(i, 1),",
    "                                               child: Text(p._s('Níže', 'Down')),",
    "                                           ),"
)

Write-Host "`n=== Checking line content around expected replacement blocks ==="

# Show what we expect to find (lines 635-648 for section UP)
Write-Host "`nLines 635-648 (section up block to replace):"
for ($i = 634; $i -lt 648; $i++) {
    Write-Host "L$($i+1): $($lines[$i])"
}

# Show what we expect to find (lines 650-663 for section DOWN)
Write-Host "`nLines 650-663 (section down block to replace):"
for ($i = 649; $i -lt 663; $i++) {
    Write-Host "L$($i+1): $($lines[$i])"
}

# Show what we expect to find (lines 903-916 for item UP)
Write-Host "`nLines 903-916 (item up block to replace):"
for ($i = 902; $i -lt 916; $i++) {
    Write-Host "L$($i+1): $($lines[$i])"
}

# Show what we expect to find (lines 918-931 for item DOWN)
Write-Host "`nLines 918-931 (item down block to replace):"
for ($i = 917; $i -lt 931; $i++) {
    Write-Host "L$($i+1): $($lines[$i])"
}

# Now do the actual replacement using line array
$newLines = @()

Write-Host "`n=== Building new content ==="

for ($i = 0; $i -lt $lines.Count; $i++) {
    $lineNum = $i + 1
    
    # Replace section block (lines 635-648 and 650-663)
    if ($i -ge 634 -and $i -lt 648) {
        # This is section UP block
        continue  # Skip original lines (already added section new content below)
    }
    
    if ($i -eq 634) {
        # Add new section content starting from line 635
        foreach ($line in $sectionNewContent) {
            $newLines += $line
        }
        continue
    }
    
    # Skip the second part of section block (lines 650-663) - already handled
    if ($i -ge 649 -and $i -lt 663) {
        continue
    }
    
    # Replace item block (lines 903-916 and 918-931)
    if ($i -ge 902 -and $i -lt 916) {
        continue
    }
    
    if ($i -eq 902) {
        foreach ($line in $itemNewContent) {
            $newLines += $line
        }
        continue
    }
    
    # Skip the second part of item block (lines 918-931)
    if ($i -ge 917 -and $i -lt 931) {
        continue
    }
    
    # Keep all other lines
    $newLines += $lines[$i]
}

Write-Host "`nOriginal: $($lines.Count), New: $($newLines.Count)"

# Verify section replacement looks right
Write-Host "`n=== Section button new content (starting from index 634) ==="
for ($j = 0; $j -lt [Math]::Min(12, $newLines.Count); $j++) {
    Write-Host "L$($j+1): $($newLines[$j])"
}

# Write back
$newContent = $newLines -join "`r`n"
Set-Content $file $newContent -Encoding UTF8 -NoNewline
Write-Host "`nFile written. New lines: $([String]::Join("`n", $newLines).Split("`n").Count)"
