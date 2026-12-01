$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$content = Get-Content -Path $file -Raw -Encoding UTF8

$lines = [regex]::Split($content, "`r`n|`\n")
$lineCount = $lines.Count

Write-Host "Total lines: $lineCount"

# Find items button block (both UP and DOWN) by its UNIQUE content _moveItem(i, -1) 
# inside Semantics wrapper context
$itemsStart = -1
$sectionStartIdx = -1  # already replaced!

for ($i = 0; $i -lt $lineCount; $i++) {
    if ($lines[$i] -eq "Semantics(" -and $i + 5 -lt $lineCount) {
        $blockText = ($lines[$i]..$([Math]::Min($i+4, $lineCount-1)) -join "`n")
        
        if ($blockText.Contains('Enabled: !isFirst') -and 
            $blockText.Contains('_moveItem(i')) {
            
            Write-Host "Found items block starting at line $($i+1)"
            
            # Find the end of this block (the closing ),) followed by SizedBox or similar
            $endIdx = -1
            for ($j = $i + 1; $j -lt [Math]::Min($lineCount, $i+20); $j++) {
                if ($lines[$j].Trim() -eq ")," -or $lines[$j].Trim() -eq "),") {
                    # Check if next line is const SizedBox( this marks end of UP button Semantics block
                    if ($lines[$j+1] -like "*constSizedBox*" -or $lines[$j+2] -like "*constSizedBox*") {
                        $endIdx = $j
                        break
                    } else {
                        $endIdx = $j  # tentative end (might be start of DOWN button block)
                    }
                }
            }
            
            Write-Host "Block spans lines $($i+1) to $($endIdx+1)"
            break
        }
    }
}

Write-Host "`n=== Building replacement ==="

# Now replace the found blocks by replacing in content string directly
# We need to handle TWO blocks: up buttons and down buttons for items
# Each is a complete Semantics(button:true,label,...,child:) block

$replacementPattern = @"
                                      Semantics\(
                                        button: true,
                                        label: p\._s\(
                                          'Posunout \$label výše',
                                          'Move \$label up',
                                        ),
                                        enabled: !isFirst,
                                        child: OutlinedButton\(
                                          onPressed: isFirst
                                              \? null
                                              : \(\) => _moveItem\(i, -1\),
                                          child: Text\(p\._s\('Výše', 'Up'\)\),
                                        ),
                                      \),
"@

Write-Host "Pattern length: $($replacementPattern.Length)"

# Simpler approach - find by line content and do array-based replacement
Write-Host "`n=== Direct line-by-line approach ==="
$newLines = $lines.Clone()

for ($i = 0; $i -lt $lineCount - 2; $i++) {
    # Look for the OUTLINED BUTTON pattern we want to remove
    if ($lines[$i] -eq "Semantics(" -and $lines[$i+1] -like "*button: true*" -and $lines[$i+3] -like '*vých*') {
        Write-Host "Found UP button block at line $($i+1)"
        Write-Host "Lines [\$i..(\$i+4)]: $(($lines[$i..[Math]::Min($i+4, $lineCount-1)]) -join ' | ')"
        
        # Search next 20 lines for end of block  
        if ([regex]::Match(($lines[$i..$([Math]::Min($i+30, $lineCount))] -join "`n"), "enabled: !isLast" -ne).Success) {
            Write-Host "Also found down pattern nearby!"
        } else {
            Write-Host "Down button not in this block range"
        }
    }
}

Write-Host "`n=== DONE ==="
