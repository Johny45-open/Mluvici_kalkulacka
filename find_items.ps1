$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart"
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)

# Search for 'posunout' (case-insensitive) with surrounding context
$start = 0
$count = 0
while ($true) {
    $pos = $content.ToLower().IndexOf("enabled:", $start)
    if ($pos -lt 0) { break }
    
    # Check if this 'enabled:' is near '_moveItem' (within 200 chars)
    $nearMoveItem = $false
    for ($d = [Math]::Max(0, $pos + 5); $d -lt [Math]::Min($pos + 201, $content.Length); $d++) {
        if ($content[$d] -eq '_' -and $d + 10 -lt $content.Length) {
            $ctx = $content.Substring($d, 15)
            if ($ctx.StartsWith("_moveItem")) {
                $nearMoveItem = $true
                Write-Host "Found enabled: at char $pos"
                Write-Host "  Near _moveItem at distance $($d-$pos)"
                
                # Print surrounding context
                $ctxStart = [Math]::Max(0, $pos - 150)
                $ctxLen = 300
                if ($ctxStart + $ctxLen -gt $content.Length) { $ctxLen = $content.Length - $ctxStart }
                Write-Host ("Context:" | Out-String)
                Write-Host "Char range: [$ctxStart..$($ctxStart+$ctxLen)]"
                
                # Count lines from start to this position
                $lineNumBefore = ([regex]::Matches($content.Substring(0, [Math]::Max(0, $pos - 150))), "`n").Count + 1
                Write-Host "Line number before: $lineNumBefore"
                
                break
            }
        }
    }
    
    $start = $pos + 1
}
