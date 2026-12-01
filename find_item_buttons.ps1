$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart"
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)

# Find ALL occurrences of '_moveItem(i' in context with 'onPressed:' (the buttons)
$positions = @()
$start = 0
while ($true) {
    $pos = $content.IndexOf("_moveItem(i", $start)
    if ($pos -lt 0) { break }
    
    # Get surrounding context to determine if this is a button callback or custom action
    $contextStart = [Math]::Max(0, $pos - 30)
    $context = $content.Substring($contextStart, 60)
    $isButton = $context.Contains("onPressed:")
    
    Write-Host "Found '_moveItem(i' at char pos: $pos (button: $isButton)"
    if ($isButton) {
        Write-Host "  Context before: '$context'"
    }
    
    $start = $pos + 1
}

# Now find the items button blocks by their anchor text "'Move $label up'" inside Semantics(button:true,enabled...)
Write-Host "`n=== Looking for button blocks with enabled!isFirst/!isLast ==="
$start = 0
while ($true) {
    # Search for 'Posunout' inside 'button: true' context
    $pos = $content.IndexOf("'Move `\$label up'", $start)
    if ($pos -lt 0) { break }
    
    # Check if this is near 'enabled:' (should be within ~80 chars)
    $nearEnabled = $false
    for ($d = [Math]::Max(0, $pos - 200); $d -lt $pos + 10; $d++) {
        if ($content[$d] -eq 'e' -and $pos - $d -lt 80) {
            # Check context for "enabled"
            $ctx = $content.Substring($d, [Math]::Min(15, $content.Length - $d))
            if ($ctx.StartsWith("enabled:") -or $ctx.Contains("!isFirst") -or $ctx.Contains("!isLast")) {
                $nearEnabled = $true
                break
            }
        }
    }
    
    Write-Host "Found 'Move \$label up' at char pos: $pos (near enabled: $nearEnabled)"
    
    # Print context around this position to understand structure
    $ctxStart = [Math]::Max(0, $pos - 150)
    $ctxLen = [Math]::Min(300, $content.Length - $ctxStart)
    Write-Host "  Surrounding char pos [$ctxStart..$($ctxStart+$ctxLen)]:"
    Write-Host ($content.Substring($ctxStart, $ctxLen))
    
    $start = $pos + 1
}
