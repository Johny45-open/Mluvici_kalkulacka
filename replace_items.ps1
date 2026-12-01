$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"

# Read file as text (preserving Windows CRLF line endings)
$lines = [System.IO.File]::ReadAllText($file) -split "`r`n"

Write-Host "Total lines: $($lines.Count)"

# Find the items button block by searching for the unique anchor
# Lines 882-910 contain Semantics + OutlinedButton with '_moveItem(i, -1)'
$startIdx = $null
$endIdx = $null

for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i].Contains("enabled: !isFirst") -and 
        ($lines[$i+1] -like "*OutlinedButton*") -or
        $lines[$i+5] -like "*_moveItem(i, -1)*")) {
        
        # Search backward for Semantics( line
        $semiIdx = $i
        for ($j = $i; $j -ge [Math]::Max(0, $i-5); $j--) {
            if ($lines[$j].Trim() -eq "Semantics(") {
                $startIdx = $j
                Write-Host "Found Semantics( at line $($j+1)"
                break
            }
        }
        
        # Search forward for end of block (line with just '),') 
        for ($j = $i+5; $j -lt [Math]::Min($lines.Count, $i+30); $j++) {
            if ($lines[$j].Trim() -eq ")" -or 
                ($lines[$j] -match "^\s{49}\),$") ) {
                Write-Host "Found end at line $($j+1)"
                $endIdx = $j
                break
            }
        }
        
        if ($startIdx -and $endIdx) {
            Write-Host "Block spans lines $($startIdx+1) to $($endIdx+1)"
            
            # Build replacement array
            $sectionIndent = '                                    '  # 32 spaces (matching Row children indent)
            $buttonIndent = $sectionIndent + '   '  # 35 spaces for button props
            
            $replacement = @(
                "${sectionIndent}// OutlinedButton vlastní plnou sémantiku.",
                "${sectionIndent}OutlinedButton(",
                "${buttonIndent}onPressed: isFirst ? null : () => _moveItem(i, -1),",
                "${buttonIndent}child: Text(p._s(`'Výše`', `'Up`')),",
                "${sectionIndent}),",
                "${sectionIndent}else SizedBox(width: 4)",
                "${sectionIndent}elseOutlinedButton(",
                "${buttonIndent}onPressed isLast ? null : () => _moveItem(i, 1),",
                "${buttonIndent}child: Text(p._s`'Níže`, `'Down`'))", 
                "${sectionIndent}),",
            )
            
            Write-Host "`nReplacement:"
            foreach ($line in $replacement) {
                Write-Host "> ${len}"
            }
        }
    }
}
