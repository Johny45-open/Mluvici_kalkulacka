$file = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'
$bytes = [System.IO.File]::ReadAllBytes($file)
$text = [System.Text.Encoding]::UTF8.GetString($bytes)

$oldSectionUp = "                                      Semantics(`n                                        button: true,nlabel: p._s(`n                                          'Posunout `\$label výře',`n                                          'Move \$label up',n                                         ),`"

"File length: $($text.Length)"

# Find position of the items button blocks by searching for '_moveItem(i -1)' after char pos 30000
$target = '_moveItem(i, -1)'
$count = 0
$start = 0
while ($true) {
    $pos = $text.IndexOf($target, $start)
    if (-1 -eq $pos) { break }
    $count++
    "Found target #$count at char pos: $pos"
    
    # Show 200 chars before and after
    $before = [Math]::Max(0, $pos - 150)
    $afterStart = $pos
    $len = [Math]::Min(300, $text.Length - $before)
    "$context (char pos: $before-$($before + $len))" "Starting from char $before:" 
    if ($before -gt 0) { "..." }
    "$startChar($begin): $($text.Substring`($before, $len`))"
    if `($afterStart + len < $text.length)
}

'Write-Host "Target occurrences: $count"'
