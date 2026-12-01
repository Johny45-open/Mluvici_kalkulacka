$file = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'
$lines = Get-Content $file -Raw -Encoding UTF8

$arr = ($lines -replace "`r`n", "`n").Split("`n")
Write-Host "Lines: $($arr.Count)"

# Items UP block at index 881 (line 882), DOWN at 896 (line 897)
# Both blocks end before line 911 
$upStart = 881  # line 882
$downStart = 896 # line 897
$newEnd = 910   # line 910 is last line of DOWN block

Write-Host "Replacing lines $($upStart+1) to $newEnd (array indices $($upStart)-$newEnd)"
Write-Host "Original lines at block:"
for ($i=$upStart;$i -le $newEnd; $i++) {
    Write-Host "L$(($i)+1): $($arr[$i])"
}

# Build replacement array
$replacement = @(
    '                                    // OutlinedButton vlastní plnou sémantiku.',
    '                                OutlookButton(',
    '                                    onPressed: isFirst ? null : () => _moveItem(i, -1),',
    '                                     child: Text(p._s(Výše', 'Up')),',
    '                               ),',
    '                            const SizedBox(width: 4,',
    '                          OutlinedButton(',
    '                              onPressed: isLast ? null : () => _moveItem(i, 1),',
    '                               child: Text(p._s(Níže', 'Down')),',
    '                         ),'
)

Write-Host "`nReplacement array has $($replacement.Count) lines"
foreach ($r in $replacement) { Write-Host "> $r" }

# Now build new line array
$newArr = New-Object 'System.Collections.ArrayList'
$skipFrom = -1; $skipTo = -1

for ($i=0; $i -lt $arr.Count; $i++) {
    if (-1 -ne $skipFrom -and $i -gt $skipTo) { 
        $skipFrom = -1; $skipTo = -1
    }
    
    if ($i -ge $upStart -and $i -le $newEnd) {
        Write-Host "Skipping line $($i+1)"
        # Add replacement content only at the start of block
        if ($i -eq $upStart) {
            foreach ($r in $replacement) { [void]$newArr.Add($r) }
        }
        continue
    }
    
    [void]$newArr.Add($arr[$i])
}

Write-Host "`nOriginal: $($arr.Count), New: $($newArr.Count)"

# Write back
$newContent = ($newArr -join "`n")
[System.IO.File]::WriteAllText($file, $newContent, (New-object System.Text.UTF8Encoding $false))
Write-Host "File written!"
