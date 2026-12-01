# Patch reading_order_dialog.dart - remove Semantics wrappers from items buttons
$file = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'
$lines = Get-Content $file -Raw -Encoding UTF8

Write-Host "Starting to patch file..."

$arr = ($lines -replace "`r`n", "`n").Split("`n")
$countA = $arr.Count  # original line count
Write-Host "Original: $($countA) lines"

# We need to:
# 1. Remove lines 882-910 (items button Semantics wrappers)
# 2. Replace with 6 lines of clean OutlinedButton code

$newLines = @()
for ($i = 0; $i -lt $arr.Count; $i++) {
    if ($i -eq 881) {  # Line 882 in 1-indexed = index 881
        Write-Host "At items block start (line 882)"
        # Check what this line contains
        "Line[0] content: $($arr[$i])"
        
        # Find the END of this block by searching for '],' after _moveItem(i, 1),
        $endIndex = -1
        for ($j = $i; $j -lt [Math]::Min($arr.Count, $i+40); $j++) {
            if ($arr[$j].Contains(', child: Text(p._s(') -and 
                $j+1 -lt $arr.Count -and 
                $arr[$j+1].Trim() -eq '),') ) {
                # This could end a button block
                $endIndex = $j + 1  # Include the ), line too
                Write-Host "-> Found potential end at index $($j+1)"
                
                # Check next few lines for const SizedBox 
                for ($k = $j+2; $k -lt [Math]::Min($arr.Count, $j+5); $k++) {
                    if ($arr[$k].Contains('constSizedBox')) {
                        $endIndex = $k  # End at SizedBox line 
                        Write-Host "-> Confirmed end at index $k (with SizedBox)"
                        break
                    
                }
            }
        }
        
        if ($endIndex -gt $i) {
            Write-Host "Deleting lines $($i+1)-$($endIndex+1) and inserting replace..."
            
            # Add replacement content instead of deleted block
            $ind1 = '                                    '  # 32 spaces
            $inner = '                                      '  # ~38 spaces  
            
            [void]$newLines.Add("$ind1// OutlinedButton vlastní plnou sémantiku.")
            [void]newLines.Add("$($ind1)OutlinedButton(")
            [void]([string[]]$newOutput += [System.String]::Format('{0}    onPressed: isFirst ? null : () => _moveItem(i, -1),', $inner))
