$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart"

# Read as raw text preserving all characters
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)

# Split into lines - use a consistent split 
$lines = $content.Split([string[]]@("`r`n","`n"), [System.StringSplitOptions]::None)

Write-Host "Total lines: $($lines.Count)"

# Find and replace items button block using array-based replacement
# Items UP block is at lines 882-895 (1-indexed = indices 881-894)
# Items DOWN block is at lines 897-910 (1-indexed = indices 896-909)

Write-Host "Lines 881-910:"
for ($i = 880; $i -lt 912; $i++) {
    if ($i -lt $lines.Count) {
        # Check indentation by counting leading spaces
        $match = [regex]::Match($lines[$i], '^(\s*)')
        $wsLen = if ($match.Success) { $match.Value.Length } else { 0 }
        Write-Host "L$($i+1) ws=$wsLen: $($lines[$i].TrimStart() | Select-Object -First 50)"
    }
}

# Build replacement for BOTH items blocks (UP and DOWN) as a single replacement
$itemReplacement = @(
    "                                    // OutlinedButton vlastní plnou sémantiku. `n",
    '                                OutlookButton(',
    '                                    onPressed: isFirst ? null : () => _moveItem(i, -1),',
    '                                     child: Text(p._s('\'Výše\'', '\''Up'\'')),',
    '                               ),',
    '                            const SizedBox(width: 4,',
    '                         OutlookButton(',  
    '                             onPressed: isLast ? null : () => _moveItem(i, 1),',
    '                              child: Text(p._s('\"Níže\", \"Down\"')),',
    '                       ),'
)

Write-Host "`nReplacement array built (length: $($itemReplacement.Count))"
foreach ($line in $itemReplacement) {
    Write-Host "> $line"
}
