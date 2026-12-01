$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$content = Get-Content -Path $file -Raw -Encoding UTF8

# Split into lines (handle both \r\n and \n)
$lines = ($content -replace "`r`n", "`n").Split("`n")
Write-Host "Total lines: $($lines.Count)"

# Define blocks to replace as [start_line, end_line] in 1-based indexing

# Section block: lines 634-662 (includes comment starting at line 634)
# Replaces // Tlačítka..., Semantics wrapper for UP button, SizedBox, Semantics wrapper for DOWN button
# With just OutlinedButton(s) with minimal comment

# Item block: lines 885-930 (includes both Up and Down buttons)

Write-Host "=== Building new file ==="

$newLines = New-Object 'System.Collections.ArrayList'

for ($i = 0; $i -lt $lines.Count; $i++) {
    $lineNum = $i + 1 # 1-based
    
    if ($lineNum -eq 634) {
        # Section block start - replace with clean version
        [void]$newLines.Add("// OutlinedButton vlastní plnou sémantiku.")
        [void]$newLines.Add("                                  OutlinedButton(")
        [void]$newLines.Add("                                      onPressed: isFirst ? null : () => _moveSection(i, -1),")  
        [void]$newLines.Add("                                      child: Text(p._s('Výše', 'Up')),")
        [void]$newLines.Add("                                   ),")
        [void]$newLines.Add("const SizedBox(width: 4),")
        [void]$newLines.Add("                                  OutlinedButton(")
        [void]$newLines.Add("                                      onPressed: isLast ? null : () => _moveSection(i, 1),")  
        [void]$newLines.Add("                                      child: Text(p._s('Níže', 'Down')),")
        [void]$newLines.Add("                                   ),")
        
        # Now skip original lines 635-664
        while ($i + 1 -lt 664) { $i++; }
        continue
    }
    
    if ($lineNum -ge 902 -and $lineNum -le 930) {
        # Item block - only process start line
        if ($lineNum -eq 902) {
            [void]$newLines.Add("                                      OutlinedButton(")
            [void]$newLines.Add("                                        onPressed: isFirst ? null : () => _moveItem(i, -1),")  
            [void]$newLines.Add("                                         child: Text(p._s('Výše', 'Up')),")
            [void]$newLines.Add("                                     ),")
            [void]$newLines.Add("                                       const SizedBox(width: 4),")
            [void]$newLines.Add("                                      OutlinedButton(")  
            [void]$newLines.Add("                                        onPressed: isLast ? null : () => _moveItem(i, 1),")  
            [void]$newLines.Add("                                         child: Text(p._s('Níže', 'Down')),")
            
            while ($i + 1 -lt 930) { $i++; }
        }
        continue
    }
    
    # Keep all other lines
    [void]$newLines.Add($lines[$i])
}

# Write back
$newContent = $newLines -join "`n"
# Fix double newlines from original split
Write-Host "Original: $($lines.Count)"
Write-Host "New content length: $($newContent.Length)"

# Count lines in new file
$lCount = ($newContent -split "\n").Count
Write-Host "New line count: $lCount"

[io.file]::WriteAllText($file, $newContent, [System.Text.UTF8Encoding]::new($false))
Write-Host "File written successfully"

# Verify section replacement
$verify = (Get-Content -Path $file -Raw).Split("`r`n".ToCharArray())
Write-Host "`n=== Verify section (lines 630-670) ==="
for ($i = 628; $i -lt 670; $i++) {
    if ($i -lt $verify.Count) {
        Write-Host "$($i+1): $($verify[$i])"
    }
}
