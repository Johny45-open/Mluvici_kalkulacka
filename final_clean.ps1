$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart"

# Read file as text, preserving exact characters
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)
Write-Host ("=" * 60)
Write-Host "File size: $($content.Length)"
Write-Host "Contains '_moveItem(i, -1)': $($content.Contains('_moveItem(i, -1)'))"

# Find the position of _moveItem inside Enabled/OutlinedButton (the SECOND occurrence for buttons)
$firstMoveItem = $content.IndexOf('_moveItem(i, -1)')
Write-Host "First _moveItem at char pos: $firstMoveItem"

if ($firstMoveItem -ge 0) {
    # Print the surrounding context to identify this block
    $startSearch = [Math]::Max(0, $firstMoveItem - 400)
    $endSearch = [Math]::Min($content.Length, $firstMoveItem + 100)
    Write-Host "`nContext around first _moveItem:"
    Write-Host $content.Substring($startSearch, $endSearch - $startSearch)
}
