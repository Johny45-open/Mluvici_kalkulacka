$f = 'C:\Honza\Projekty_Android\Mluvici_kalkulacka\lib/dialogs/reading_order_dialog.dart'
$a = [IO.File]::ReadAllText($f)
$i = $a.IndexOf('_moveItem(i, -1)')
$b = if($i-gt0){$a.Substring(0,[Math]::Max(0,$i-250))+'XMARKER'}else{'N/A'}
Write-Host "Found at: $i"
echo $b
