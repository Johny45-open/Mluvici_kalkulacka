$file = Join-Path $PSScriptRoot 'lib/dialogs/reading_order_dialog.dart'
$content = Get-Content $file -Raw -Encoding UTF8

Write-Host "Processing: $file"
Write-Host "Before length: $($content.Length)"

# The key insight from sed output: lines start with exactly 21 spaces (shown as dots, each being a space)
# In the file these are actual space characters, not tabs

# Function to strip Semantics wrapper from button blocks
# Pattern: find "Semantics(\n" followed by "button:true,...\nchild:OutlinedButton(...)\n\n"
# And replace with just "OutlinedButton(...)"

$updated = $content

# For section buttons (replace _moveSection version first to be specific)
# The pattern: from 'enabled: !isFirst' inside a Semantics containing 'Posunout $label výše' down to the OutlinedButton's onPressed callback ending with '_moveSection(i, -1)'

# Using regex multiline mode
$sectionUpPattern = '                                      Semantics\(\s*\n\s*button:\s*true,\s*\n.+?enabled:\s*!isFirst,\s*\n\s*child:\s*OutlinedButton\(\s*\n\s+onPressed:\s+isFirst\s+\?\s+null\s+\:\s+\(\)\s+\=>\s+_moveSection\(i,\s+-1\),'
Write-Host "Section up pattern length: $($sectionUpPattern.Length)"

# Check if section buttons exist (have _moveSection with isEnabled)
$hasSection = $content -match '_moveSection\(i,\s*-1\)'
Write-Host "Content has _moveSection(i, -1): $hasSection"

# Let me just look for patterns by their content anchors
$anchorsSectionUp = "'Posunout `\$label výše'"  # in section list context
$hasSectionUp = $content.Contains("'Posunout \$label výše'")
Write-Host "'Posunout `\$label výše' exists: $hasSectionUp"

# Find each block by line content rather than regex
$arrLines = $content -split "`r?`n"
$replacements = @() # array of [startIndex, endIndexReplacement]

for ($i = 0; $i -lt $arrLines.Length; $i++) {
    if ($arrLines[$i].Contains("Semantics(") -eq $false) { continue }
    if ($arrLines[$i].Trim() -ne "Semantics(") { continue }
    
    # Check next 5 lines for the pattern
    $next6 = ($arrLines[$i]+'\n'+($arrLines[($i+1)..[Math]::Min($i+5,$arrLines.Length-1)] -join '\n'))
    
    if ($next6.Contains("'Posunout") -and $next6.Contains('button: true') -and 
        ($next6.Contains("_moveSection") -or $next6.Contains("_moveItem")) -and
        $next6.Contains('enabled:') -and $next6.Contains("OutlinedButton(">)) {
        
        # Found a Semantics wrapper around a button! Find its end.
        Write-Host "Found potential block at line $($i+1)"
        
        # Find the OutlinedButton callback content (the last part before ')
        for ($j = $i; $j -lt [Math]::Min($arrLines.Length, $i+25); $j++) {
            if ($arrLines[$j].Trim() -eq '),' -or 
                ($arrLines[$j].Trim().EndsWith('),') -and ($j + 1 -lt $arrLines.Length) -and 
                ($arrLines[$j+1].Trim() -eq ')' -or $arrLines[$j+1].Trim() -eq ''),")) {
                Write-Host "  End at line $($j+2): $($arrLines[$j].Trim())"
                break
            }
        }
    }
}

# OK this is way too complex for regex matching. Let me just use line numbers directly.
# Section up: lines 635-648 (1-indexed) = indices 634-647 (0-indexed)
# Section down: lines 650-663 = indices 649-662
# Item up: lines 903-916 = indices 902-915
# Item down: lines 918-931 = indices 917-930

Write-Host "=== Using direct line number replacement ==="

# Get raw bytes of each critical block to verify exact content
Write-Host "--- Section Up (lines 634-648) ---"
for ($i = 634; $i -le 648; $i++) {
    $line = $arrLines[$i]
    Write-Host "$($i+1): [$(if ($line.Contains("`t")){'TAPE'}else {'SPC'})] $(($line | Select-Object -First 50) -join '')"
}

Write-Host "--- Section Down (lines 649-663) ---"
for ($i = 649; $i -le 663; $i++) {
    $line = $arrLines[$i]
    Write-Host "$($i+1): [$(if ($line.Contains("`t")){'TAPE'}else {'SPC'})]"
}

Write-Host "--- Item Up (lines 902-916) ---"
for ($i = 902; $i -le 916; $i++) {
    $line = $arrLines[$i]
    Write-Host "$($i+1): [$(if ($line.Contains("`t")){'TAPE'}else {'SPC'})]"
}

Write-Host "--- Item Down (lines 917-931) ---"
for ($i = 917; $i -le 931; $i++) {
    $line = $arrLines[$i]
    Write-Host "$($i+1): [$(if ($line.Contains("`t")){'TAPE'}else {'SPC'})]"
}
