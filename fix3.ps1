$file = "C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib\dialogs\reading_order_dialog.dart"
$lines = Get-Content $file -Encoding UTF8

# Show lines 633-664 (the full section buttons context)
Write-Host "Section block:" 
for ($i = 632; $i -le 664; $i++) {
    Write-Host "$($i+1): $($lines[$i].PadRight(70))"
}

# Also show lines 814-932 (item buttons context)  
Write-Host "`nItem block:" 
for ($i = 901; $i -le 932; $i++) {
    Write-Host "$($i+1): $($lines[$i].PadRight(70))"
}
