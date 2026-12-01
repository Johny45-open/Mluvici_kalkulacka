# Final fix: replace items button Semantics wrappers using content-based search
$file = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'
$lines = Get-Content $file -Raw -Encoding UTF8

Write-Host "Lines count after split: $(($lines -split "`n").Count)"

# Split by lines preserving exact content  
$arr = ($lines -replace '`r`n', "`n").Split("`n", [System.StringSplitOptions]::None)
Write-Host "Array count: $($arr.Count)"

# Find the items button block start by matching the second 'enabled:' after line 500 
$itemsButtonStartIndex = -1
for ($i = 500; $i -lt $arr.Count; $i++) {
    if ($arr[$i].Contains('Enabled: !isFirst') -and 
        $i + 6 -lt $arr.Count -and 
        $arr[$i+6].Contains('_moveItem(i')) {
        # Found! Now search backward for 'Semantics(' to find block start
        $itemsButtonStartIndex = $null
        for ($j = [Math]::Max(0, $i-5); $j -le $i; $j++) {
            if ($arr[$j].Trim() -eq 'Semantics(') {
                $itemsButtonStartIndex = $j
                break
            }
        }
        if ($itemsButtonStartIndex -ge 0) {
            Write-Host "Items button block starts at array index $($itemsButtonStartIndex) (line $($itemsButtonStartIndex+1))"
            
            # Find end of this block - look for ')' followed by const SizedBox or similar
            for ($k = $i+1; $k -lt [Math]::Min($arr.Count, $i+30); $k++) {
                if (($arr[$k].Trim() -eq ')') -or $arr[$k].Trim() -eq '),') {
                    # Check next line for SizedBox or ')' to see if this ends the UP block
                    $nextIsSizedBox = if ($k+1 -lt $arr.Count) { $arr[$k+1].Contains('SizedBox') } else { $false }
                    Write-Host "  Possible end at index $k (line $($k+1)): $($arr[$k].Trim())"
                    if ($nextIsSizedBox) {
                        Write-Host "  -> This is the end of UP button block"
                    }
                }
            }
        }
    }
}

Write-Host "`n=== Now replace using array manipulation ==="

$newArr = @()
$skipUntil = -1
for ($i = 0; $i -lt $arr.Count; $i++) {
    if ($i -ge $skipUntil) {
        # Check if we're at start of UP button block (index == itemsButtonStartIndex)  
        if (-1 -ne $itemsButtonStartIndex -and $i -eq $itemsButtonStartIndex) {
            Write-Host "Replacing UP button block at index $i"
            
            # Build replacement - OUTLINED BUTTON only, no Semantics wrapper
            $sectionIndent = '                                  '  # ~34 spaces matching Row children
            
            # Replace with clean OutlinedButton(s) for both UP and DOWN in one go
            # First find where the DOWN block ends too  
            for ($j = $i+1; $j -lt [Math]::Min($arr.Count, $i+50); $j++) {
                if ($arr[$j].Trim() -eq ')' -and $j + 1 -lt $arr.Count) {
                    # This might be end of UP block
                    # Search further for 'const SizedBox' 
                    $foundSizedBox = $false
                    for ($jj = $j+1; $jj -lt [Math]::Min($arr.Count, $j+10); $jj++) {
                        if ($arr[$jj].Contains('constSizedBox')) {
                            Write-Host "  Found SizedBox at index $jj"
                            # Find end of DOWN block  
                            for ($kk = $jj+1; $kk -lt [Math]::Min($arr.Count, $jj+50); $k++) {
                                if ($arr[$kk].Contains('enabled: !isLast') -and $arr[$kk+3].Contains('_moveItem(i, 1)')) {
                                    Write-Host "  Found DOWN button start at index $kk (should be ~$(jj+5))"
                                    # Find end of down block 
                                    for ($ll = $kk; $ll -lt [Math]::Min($arr.Count, $kk+20); $ll++) {  
                                        if ($arr[$ll].Trim() -eq ',' -or $arr[$ll].Trim() -eq ')') {
                                            Write-Host "  End of button at index $ll"
                                            break
                                    