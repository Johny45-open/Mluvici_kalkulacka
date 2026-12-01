# Apply the final fix for reading_order_dialog.dart
$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs/reading_order_dialog.dart"

Write-Host "Reading file..."
$lines = Get-Content $file -Raw -Encoding UTF8
$lineCount = [regex]::Matches($lines, "`n", 0).Count + 1
Write-Host "File has $lineCount lines after first edit fix"

# Convert to mutable array
$arrLines = $lines.Split("`r`n")
if ($arrLines.Count -eq 1) {
    Write-Host "Try another split..."
    $arrLines = ($lines -replace "`r`n", "`n").Split("`n")
}
Write-Host "Actual line array count: $($arrLines.Count)"

# Find the items button block by content - not by line number (line numbers shift)
$itemsBlockStart = -1

for ($i = 0; $i -lt $arrLines.Count - 5; $i++) {
    # Look for Semantics( lines that are INSIDE OutlinedButton with _moveItem
    if ($arrLines[$i].Trim() -eq "Semantics(") {
        # Check if this block contains 'button: true' AND '_moveItem' within next 15 lines
        $blockText = ""
        for ($j = $i; $j -lt [Math]::Min($i+15, $arrLines.Count); $j++) {
            $blockText = $blockText + $arrLines[$j] + "`n" 
        }
        
        if ($blockText.Contains("Enabled:") -and $blockText.Contains("_moveItem(i")) {
            Write-Host "Found items button block starting at line $($i+1)"
            
            # Find the end of this Semantics block (look for closing ),) followed by SizedBox or )
            for ($k = $i + 1; $k -lt [Math]::Min($i+20, $arrLines.Count - 1); $k++) {
                if (($arrLines[$k].Trim() -eq ')' -or $arrLines[$k].Trim() -eq '),') -and ($k + 1) -lt $arrLines.Count) {
                    # Check if this is the end of the UP button block (next line has constSizedBox or similar)
                    $nextLine = $arrLines[$k+1]
                    if ($nextLine.Contains('const') -or $nextLine.Trim() -eq "),") {
                        Write-Host "  End found at line $($k+1)"
                        
                        # Build replacement for THIS block only (UP button)
                        Write-Host "`nReplacing block lines $($i+1)-$($k+1)..."
                        
                        $indent = '                                    '  # 32 spaces
        