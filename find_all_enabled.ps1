$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart"
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)

Write-Host "Total length: $($content.Length)"

# Find all 'enabled:' positions in the file and show context for each
$start = 0
$count = 0
while ($true) {
    $pos = $content.IndexOf("enabled:", $start)
    if ($pos -lt 0) { break }
    
    # Count which occurrence number this is (starting from a reasonable search point)
    $count++
    
    if ($pos -gt 1000) {  # We care about 'enabled' after the first 1000 chars (skip any early occurrences)
        Write-Host "`n--- Enabled occurrence #$count at char pos: $pos ---"
        
        # Count line number
        $linesBefore = ([regex]::Matches($content.Substring(0, [Math]::Max(0, $pos)), "`n")).Count
        
        # Show 200 chars before and after
        $beforeStart = [Math]::Max(0, $pos - 150)
        $afterEnd = [Math]::Min($content.Length, $pos + 151)
        
        if ($beforeStart > 0) { Write-Host "..." }
        Write-Host "[Char $beforeStart-$afterEnd]: $($content.Substring($beforeStart, $afterEnd - $beforeStart))"
        if ($afterEnd -lt $content.Length) { Write-Host "..." }
        
        Write-Host "Line: ~$linesBefore"
        
        # Check if this is near '_moveItem' or '_moveSection'  
        $nearBy = $content.Substring($pos, [Math]::Min(200, $content.Length - $pos))
        if ($nearBy.Contains('_moveItem')) { Write-Host "  -> Near _moveItem" }
        if ($nearBy.Contains('_moveSection')) { Write-Host "  -> Near _moveSection" }
    }
    
    $start = $pos + 8
}

Write-Host "`nTotal enabled occurrences: $count"
