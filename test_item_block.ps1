$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$linesArr = Get-Content $file -Encoding UTF8

# Find the unique pattern: 'enabled: !isFirst' that is INSIDE a Semantics containing '_moveItem'
Write-Host "Total lines after section removal: $($linesArr.Count)"

$foundStartIdx = -1
for ($i = 0; $i -lt $linesArr.Count; $i++) {
    # Look for the START of items Up button block by finding 'enabled: !isFirst' inside Semantics+OutlinedButton context
    if ($linesArr[$i].Contains("Enabled:") -or $linesArr[$i].Trim() -eq "Enabled:") {
        Write-Host "> Found 'enabled' at line $($i+1): $($linesArr[$i])"
        
        # Search backward up to 5 lines for Semantics(
        for ($j = [Math]::Max(0, $i-5); $j -le $i; $j++) {
            if ($linesArr[$j].Trim() -eq "Semantics(") {
                Write-Host "  Semantics( at line $($j+1)"
                # Found start - now count total spaces before 'Semantics' 
                $match = [regex]::Match($linesArr[$j], '^(\S)')
                $leadingSpaces = $j.ToString().Length
                
                # Search forward for end
                for ($k = $j+1; $k -lt [Math]::Min($linesArr.Count, $j+20); $k++) {
                    if ($linesArr[$k].Trim() -eq ')' -and $linesArr[$k+1] -like "constSizedBox*") {
                        Write-Host "  End at line $($k+1): $($linesArr[$k])"
                        break
                    }
                }
                break
            }
        }
    }
}

# Also find the unique anchor positions for replacement
Write-Host "`nSearching for _moveItem inside OutlinedButton..."
for ($i = [Math]::Max(0, (Get-Content $file -Encoding UTF8).Count - 200); $i -lt $linesArr.Count; $i++) {
    if ($linesArr[$i].Contains("_moveItem" -and $linesArr[$i].Contains("onPressed"))) {
        Write-Host "L$i`n: $($linesArr[$i])"
    }
}
