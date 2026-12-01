$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$content = Get-Content $file -Raw -Encoding UTF8
$lines = $content -split "`r?`n"

Write-Host "Total lines: $($lines.Count)"

# Section up block: lines 635-648 (indices 634-647)
# Check content match
$sectionUpStart = "                                      Semantics("
$sectionUpEnd = "                                        ),"

# Find section button blocks by searching for 'enabled:' pattern with '_moveSection' context nearby
$countEnabled = 0
foreach ($i in 0..($lines.Count-1)) {
    if ($lines[$i].Trim() -eq "Semantics(") {
        # Check next few lines for the button wrapper pattern
        $next6Lines = ($lines[$i]..$([Math]::Min($i+5, $lines.Count-1])) -join "`n"
        
        if ($next6Lines.Contains('button: true') -and 
            $next6Lines.Contains("'Posunout") -and
            $next6Lines.Contains('enabled:')) {
            
            # Find the end of this block by searching for outdent
            $startLine = $i + 1
            for ($j = $i+1; $j -lt [Math]::Min($i+30, $lines.Count); $j++) {
                if (($lines[$j].Trim() -eq ')," -or ($lines[$j].Trim().EndsWith('),') -and 
                    $lines[$j+1] -cmatch '^\s{38}[,;\]]'  # outdents back to 21 spaces) {
                    
                }
            }
        }
    }
}

Write-Host "Looking for blocks by line number..."

# Section up: lines 635-648
$sectionUpLines = $lines[634..647]
Write-Host "`n=== Section Up (lines $($sectionUpLines.Length) total) ==="
for ($i = 0; $i -lt $sectionUpLines.Length; $i++) {
    Write-Host "$($i+1): $($sectionUpLines[$i])"
}

# Section down: lines 650-663  
$sectionDownLines = $lines[649..662]
Write-Host "`n=== Section Down (lines $($sectionDownLines.Length) total) ==="
for ($i = 0; $i -lt $sectionDownLines.Length; $i++) {
    Write-Host "$($i+1): $($sectionDownLines[$i])"
}

# Item up: lines 903-916
$itemUpLines = $lines[902..915]
Write-Host "`n=== Item Up (lines $($itemUpLines.Length) total) ==="
for ($i = 0; $i -lt $itemUpLines.Length; $i++) {
    Write-Host "$($i+1): $($itemUpLines[$i])"
}

# Item down: lines 918-931
$itemDownLines = $lines[917..930]
Write-Host "`n=== Item Down (lines $($itemDownLines.Length) total) ==="
for ($i = 0; $i -lt $itemDownLines.Length; $i++) {
    Write-Host "$($i+1): $($itemDownLines[$i])"
}

# Now replace all blocks in content and write back
$sectionUpBlock = "                                      Semantics(`n                                        button: true,\n                                        label: p._s(\n                                          'Posunout `\$label výše',\n                                          'Move \$label up',\n                                        ),\n                                        enabled: !isFirst,\n                                        child: OutlinedButton(\n                                          onPressed: isFirst\n                                              ? null\n                                              : () => _moveSection(i, -1),\n                                          child: Text(p._s('Výše', 'Up')),\n                                        ),\n                                      ),"

$sectionUpReplacement = "                                    // OutlinedButton má vlastní plnou sémantiku.\n                                  OutlinedButton(\n                                    onPressed: isFirst ? null : () => _moveSection(i, -1),\n                                    child: Text(p._s('Výše', 'Up')),\n                                  ),"

# Find and check if section up block exists
Write-Host "`nChecking if sectionUpBlock found..."
if ($content.Contains($sectionUpBlock)) {
    Write-Host "Section Up block FOUND!"
    $content = $content.Replace($sectionUpBlock, $sectionUpReplacement)
} else {
    Write-Host "Section Up block NOT FOUND - looking for alternate pattern"
    
    # Try shorter pattern
    if ($content.Contains("Enabled: !isFirst,\n                                        child: OutlinedButton")) {
        Write-Host "Partial match found"
    } else {
        Write-Host "Searching in lines 634-648 for partial..."
        $partialCheck = ($lines[634..647] -join "`r`n")
        Write-Host "$partialCheck.Length chars"
        
        # Look for specific unique anchor
        foreach ($i in 0..($lines.Count-1)) {
            if ($i -ge 634 -and $i -le 647) {
                Write-Host "Line $($i+1): $($lines[$i])"
            }
        }
    }
}

Write-Host "`nWriting back..."

$sectionDownBlock = "                                      Semantics(`n                                        button: true,\n                                        label: p._s(\n                                          'Posunout `\$label níže',\n                                          'Move \$label down',\n                                        ),\n                                        enabled: !isLast,\n                                        child: OutlinedButton(\n                                          onPressed: isLast\n                                              ? null\n                                              : () => _moveSection(i, 1),\n                                          child: Text(p._s('Níže', 'Down')),\n                                        ),\n                                      ),"

$sectionDownReplacement = "                                  OutlinedButton(\n                                    onPressed: isLast ? null : () => _moveSection(i, 1),\n                                    child: Text(p._s('Níže', 'Down')),\n                                  ),"

if ($content.Contains($sectionDownBlock)) {
    Write-Host "Section Down block FOUND!"
    $content = $content.Replace($sectionDownBlock, $sectionDownReplacement)
}

Write-Host "`nContent length before items replacement: $($content.Length)"

# Item up replacement
$itemUpAnchor = "_moveItem(i, -1)"
if ($content.Contains($itemUpAnchor)) {
    Write-Host "Found _moveItem anchor at position $($(ConvertTo-SecureString -String $itemUpAnchor))."
}

Write-Host "=== DONE ==="
Set-Content $file $content -Encoding UTF8 -NoNewline
Write-Host "File saved: $($lines.Count) lines -> need to recount"
