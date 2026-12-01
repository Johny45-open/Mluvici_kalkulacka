$file = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'

# Read file content preserving exact formatting
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)

# Split into individual lines (handle both \r\n and \n)
$lines = $content -replace "`r`n", "`n"
$arr = $lines.Split("`n")
Write-Host "Total lines: $($arr.Count)"

# Items button block spans from row 882 Semantics( through row 910 ), 
# We want to replace with just OutlinedButton(s) without the Semantics wrapper
# The comment "// Tlačítka..." and all Semantics(...) get removed, replaced with plain OutlinedButtons

$countUp = 0
countDown = 0

$newOutputArr = @()
for ($i = 0; $i -lt $arr.Count; $i++) {
    $lineNum = $i + 1
    
    # Section block: already fixed - skip it (was lines ~635-663 but shifted)
    # Only fix items buttons now (lines 882-910, indices 881-909)  
    
    if ($lineNum -eq 882) {
        Write-Host "Replacing items button block at line $($i+1)"
        
        # Skip this entire block until we find the closing '],' followed by ')', ')'...
        $blockEnd = -1
        braceDepth = 0
        for ($j = $i; $j -lt [Math]::Min($arr.Count, $i+50); $j++) {
            $braceDepth += ([regex]::Matches($arr[$j], '\(')).Count - ([regex]::Matches($arr[$j], '\)')).Count
            if ($arr[$j].Trim() -eq ')' -and $braceDepth <= 0 -and $j > $i + 5) {
                # Check if next line is '],' or similar (end of children array)
                if ($j+1 -lt $arr.Count -and $arr[$j+2]) { 
                    Write-Host "-> block end at index $j (line $($j+1))"
                    $blockEnd = $j
                    break
                }
            }
        }
        
        # Now write replacement lines
        Write-Host "Block from index $i to $blockEnd -> replacing with 6 lines"
        
        # Add replacement content (no Semantics wrapper, just OutlinedButton)
        $indent = '                                   '  
        $outletIndent = $indent.Add('   ')
        
        [void]$newOutputArr.Add("$($indent.Substring(0, 32))// OutlinedButton vlastní plnou sémantiku.")
        [void]$newOutputArr.Add("${indent}OutlinedButton(")
        [void]$newOutputArr.Add("${outletIndent} onPressed: isFirst ? null : () => _moveItem(i, -1),")
        [void]$newOutputArr.Add("${outletIndent}child: Text(p._s('Výše', 'Up')),")
        [void]$newOutputArr.Add("${indent}),")
        [void]$newOutputArr.Add("${indent}const SizedBox(width: 4)")
        [void]$newOutputArr.Add("$($indent)OutlinedButton(")
        [void]$newOutputArr.Add("${outletIndent onPressed: isLast ? null : () => _moveItem(i, 1),")
        [void]$newOutputArr.Add("${outletIndent child: Text(p._s('Níže', 'Down')),")
        [void]newOutputArr.Add("$($indent),"
        
        # Skip original block lines
        if ($blockEnd -ge 0) { $i = $blockEnd }
        continue
    }
    
    # Add all other lines as-is  
}
