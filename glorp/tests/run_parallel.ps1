# Corre cada suite en su propio proceso, con user:// aislado y pocas a la vez: muchas suites miden
# tiempos y con el PC saturado fallan sin motivo. Con nombres detrás corre solo esas suites.
param([string]$Godot = 'E:\T3\Godot_v4.8-stable_win64_console.exe', [int]$AtOnce = 0, [string[]]$Only = @(), [int]$Limit = 420)
$proj = Split-Path $PSScriptRoot -Parent
$names = @('core') + (Get-ChildItem "$PSScriptRoot\suites\*.gd" | ForEach-Object BaseName)
if ($Only.Count) { $names = @($names | Where-Object { $_ -in $Only }) }
if ($AtOnce -lt 1) { $AtOnce = [Math]::Max(2, [int]([Environment]::ProcessorCount / 2)) }
$tmp = Join-Path $env:TEMP ('glorp_tests_{0:x}' -f $proj.GetHashCode())
$realAppData = $env:APPDATA
# Estas lanzan otros procesos del juego y miden tiempos de red: van después y de dos en dos.
$alone = @('net_suite', 'net_boss_suite', 'net_bridge_suite', 'net_trip_suite', 'net_caves_suite', 'net_aggro_suite', 'net_trade_suite', 'net_trade_guests_suite', 'chat_suite', 'breakables_suite')
$bad = 0

function Start-Suite([string]$n) {
	$dir = Join-Path $tmp $n
	New-Item -ItemType Directory -Force $dir | Out-Null
	$env:APPDATA = $dir
	$p = Start-Process $Godot -PassThru -NoNewWindow -RedirectStandardOutput "$dir\out.log" -RedirectStandardError "$dir\err.log" `
		-ArgumentList "--headless --path `"$proj`" --script res://tests/run_tests.gd -- $n"
	$env:APPDATA = $realAppData
	$null = $p.Handle
	[pscustomobject]@{ Name = $n; Proc = $p; Dir = $dir; Start = Get-Date }
}

foreach ($wave in @(@{ List = @($names | Where-Object { $_ -notin $alone }); Max = $AtOnce }, @{ List = @($names | Where-Object { $_ -in $alone }); Max = 2 })) {
	$queue = [System.Collections.Queue]::new(@($wave.List))
	$jobs = @()
	while ($queue.Count -or $jobs.Count) {
		while ($queue.Count -and $jobs.Count -lt $wave.Max) { $jobs += Start-Suite $queue.Dequeue() }
		Start-Sleep -Milliseconds 200
		# Una suite colgada (alguna vez, al cerrar el motor) cuenta como fallo y no frena a las demas.
		foreach ($j in $jobs) { if (-not $j.Proc.HasExited -and ((Get-Date) - $j.Start).TotalSeconds -gt $Limit) { Write-Output "$($j.Name) COLGADA"; $j.Proc.Kill() } }
		$done = @($jobs | Where-Object { $_.Proc.HasExited })
		foreach ($j in $done) {
			$j.Proc.WaitForExit()
			$res = Select-String -Path "$($j.Dir)\out.log" -Pattern '=== Results' | ForEach-Object Line
			Write-Output ("{0,-24} {1,4:0} s exit={2} {3}" -f $j.Name, ((Get-Date) - $j.Start).TotalSeconds, $j.Proc.ExitCode, $res)
			if ($j.Proc.ExitCode -ne 0 -or -not $res) { $bad++ }
			Get-Content "$($j.Dir)\err.log" | Select-Object -First 25
		}
		$jobs = @($jobs | Where-Object { $_ -notin $done })
	}
}
exit $bad
