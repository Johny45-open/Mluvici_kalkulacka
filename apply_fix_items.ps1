# Read the file content and find items button blocks directly
$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$lines = Get-Content $file -Raw -Encoding UTF8

Write-Host ("="*60)
Write-Host "Searching for items button blocks..."
Write-Host ("="*60)

# Find lines containing _moveItem inside Semantics context
for ($i = 0; $i -lt ([regex]::Matches($lines, "`n")).Count; $i++) {
    if ($lines -match '(?<=\n)' + [regex]::Escape("`n") + ".*_moveItem\(i," -and 
        ($i+1) -gt 800) { # Only look beyond the section area
        
        Write-Host "Found _moveItem at approximate position $i"
        
        # Get surrounding context (lines with content around this position)
        $charPos = $lines.IndexOf("_moveItem(i,")
        if ($charPos -ge 0) {
            $lineStart = ([regex]::Matches($lines.Substring(0, $charPos), "`n")).Count + 1
            Write-Host "Character pos: $charPos"
            Write-Host "Line number: $lineStart"
            
            # Show surrounding lines  
            for ($j = [Math]::Max(1, $lineStart-3); $j -lt [Math]::Min($lineStart+8, ([regex]::Matches($lines, "`n")).Count + 2); $j++) {
                # Extract line from content
                Write-Host "L$j"
            }
        }
    }
}

Write-Host "`n=== Final approach: manual content replacement ==="

# Let me just find the exact character positions of sections and items patterns
$sectionPattern = "'Move $label up'`r`n                                        ),`r`n                                        enabled!: !isFirst,"
$itemPattern  = "                                  Semantics(`n                                     button: true,`n                                    label:! p._s(`n                                     'Posun-out $label výře',`n                                      'Move$label up',`n                                   ),`n                                    enabled: !isFirst,"

Write-Host "`nCounting occurrences of '_moveSection' vs '_moveItem':"
$sectionCount = ($lines -split "[^\r\n]*_moveSection[^\r\n]*").Count - 1
$itemUpCount = ($lines -split "[^\r\n]*_moveItem\(i, *-1\)[^\r\n]*").Count - 1
Write-Host "Section: $sectionCount"  
Write-Host "Items UP: $itemUpCount"

# Check what's at lines immediately around items 
# The key is lines 876-932 in current file (after section removal)
Write-Host "`n=== Items area around _moveItem ==="
for ($l = 1; $l -le $lines.Length; $l++) {
    if ($lines[$l-1] -match "_moveItem") {
        Write-Host "Line ${l}: $($lines[$l-1])"
    }
}

Write-Host "=== Done ===" 
