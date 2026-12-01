# Replace redundant Semantics wrappers around OutlinedButton children
$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"

# Read file content preserving exact line structure  
[byte[]]$bytes = [io.File]::ReadAllBytes($file)
$content = [System.Text.Encoding]::UTF8.GetString($bytes)

# Show first 50 chars of file to verify encoding
Write-Host "File size: $($content.Length)"

# Look for the section-level Semantics button blocks (near _moveSection)
$count1 = ([regex]::Matches($content, "Semantics\(\s+button: true")).Count
Write-Host "Total 'Sem(button:true' occurrences: $count1"

# Find all occurrences and their positions
$matches = [regex]::Matches($content, "Semantics\(|OutlinedButton\(|_moveSection|_moveItem|Enabled:")
foreach ($m in $matches) {
    Write-Host "$($m.Value.Substring(0,[Math]::Min(30,$m.Value.Length))) at $($m.Index)"
}
