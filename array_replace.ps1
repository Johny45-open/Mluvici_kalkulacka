$file = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'

[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

# Read as array preserving exact content (no trimming!)
$lines = & ([scriptblock]{ Get-Content $file -Raw -Encoding UTF8; }) 2>$null

Write-Host "File read, length: $($lines.Length)"

# Try getting lines properly
$content = [System.IO.File]::ReadAllText($file)
Write-Host ("Content length: " + $content.Length.ToString())

# Split preserving exact content (CR/LF aware)
$allLines = -split $content, "`r`n|" "`n"
Write-Host ("Total split lines: " + $allLines.Count.ToString())

# Find items block by checking line 882 (after section removal ~30 lines shorter)
$targetLine = 910 # This should be line number in file after section was removed
if ($targetLine -le $allLines.Count) {
    Write-Host "Line $targetLine content: $($allLines[$targetLine - 1])"
}

Write-Host "Done reading"
