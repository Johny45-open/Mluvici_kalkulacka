$file = "lib/dialogs/reading_order_dialog.dart"
$lines = Get-Content $file -Raw -Encoding UTF8

# Section up button wrapper (lines 635-648, indices 634-647)
# Replace with: OutlinedButton(...) without Semantics
$newSectionUp = @"
// OutlinedButton má vlastní plnou sémantiku, zbytečný Semantics wrapper odstraněn.
                                     OutlinedButton(
                                            onPressed: isFirst ? null : () => _moveSection(i, -1),
                                            child: Text(p._s('Výše', 'Up')),
                                       ),
"@

# Section down button wrapper (lines 650-663)
$newSectionDown = @"
                                    OutlinedButton(
                                           onPressed: isLast ? null : () => _moveSection(i, 1),
                                           child: Text(p._s('Níže', 'Down')),
                                       ),
"@

# Item up button wrapper (lines 903-916)
$newItemUp = @"
                                    OutlinedButton(
                                           onPressed: isFirst ? null : () => _moveItem(i, -1),
                                           child: Text(p._s('Výše', 'Up')),
                                       ),
"@

# Item down button wrapper (lines 918-931)
$newItemDown = @"
                                    OutlinedButton(
                                           onPressed: isLast ? null : () => _moveItem(i, 1),
                                           child: Text(p._s('Níže', 'Down')),
                                       ),
"@

Write-Host "Before: $($lines.Length) lines"
$lineArray = $lines -split "`n"

# Remove section up (lines 635-648, indices 634-647)
$countSectionUp = 0

for ($i = 0; $i -lt $lineArray.Count; $i++) {
    if ($lineArray[$i].Contains("_moveSection") -and $lineArray[$i].Contains("_moveItem")) {
        continue
    }
    if ($i -ge 634 -and $i -le 647) {
        Write-Host "Removing line $($i+1)"
        $countSectionUp++
    } elseif ($i -ge 902 -and $i -le 915) {
        Write-Host "Removing line $($i+1)"
    } elseif ($i -ge 649 -and $i -le 662) {
        Write-Host "Removing line $($i+1)"
    } elseif ($i -ge 917 -and $i -le 930) {
        Write-Host "Removing line $($i+1)"
    }
}

# Better approach - replace by content match
Write-Host "`n=== Looking for section up (lines 635-648) ==="
for ($i = 634; $i -le 647; $i++) {
    Write-Host "L$($i+1): $($lineArray[$i])"
}

Write-Host "`n=== Looking for section down (lines 650-663) ==="
for ($i = 649; $i -le 662; $i++) {
    Write-Host "L$($i+1): $($lineArray[$i])"
}

Write-Host "`nTotal lines: $($lineArray.Count)"
