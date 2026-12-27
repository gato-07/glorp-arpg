# Corre cada suite en su propio proceso a la vez, con user:// aislado.
param([string]$Godot = 'E:\T3\Godot_v4.8-stable_win64_console.exe')
$proj = Split-Path $PSScriptRoot -Parent
$names = @('core') + (Get-ChildItem "$PSScriptRoot\suites\*.gd" | ForEach-Object BaseName)
$tmp = Join-Path $env:TEMP ('glorp_tests_{0:x}' -f $proj.GetHashCode())
$realAppData = $env:APPDATA
# Estas lanzan otros procesos del juego y miden tiempos de red: van solas, después de las demás.
$alone = @('net_suite', 'net_boss_suite', 'net_bridge_suite')
$bad = 0
foreach ($wave in @(@($names | Where-Object { $_ -notin $alone }), @($names | Where-Object { $_ -in $alone }))) {
	$jobs = foreach ($n in $wave) {
		$dir = Join-Path $tmp $n
		New-Item -ItemType Directory -Force $dir | Out-Null
		$env:APPDATA = $dir
		$p = Start-Process $Godot -PassThru -NoNewWindow -RedirectStandardOutput "$dir\out.log" -RedirectStandardError "$dir\err.log" `
			-ArgumentList "--headless --path `"$proj`" --script res://tests/run_tests.gd -- $n"
		$null = $p.Handle
		[pscustomobject]@{ Name = $n; Proc = $p; Dir = $dir }
	}
	$env:APPDATA = $realAppData
	foreach ($j in $jobs) {
		$j.Proc.WaitForExit()
		$res = Select-String -Path "$($j.Dir)\out.log" -Pattern '=== Results' | ForEach-Object Line
		Write-Output ("{0,-14} exit={1} {2}" -f $j.Name, $j.Proc.ExitCode, $res)
		if ($j.Proc.ExitCode -ne 0 -or -not $res) { $bad++ }
		Get-Content "$($j.Dir)\err.log" | Select-Object -First 25
	}
}
exit $bad
