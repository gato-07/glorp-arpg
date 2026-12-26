extends SceneTree
## Revisa y graba partituras de 8 bits para escucharlas o medirlas.
## godot --headless --path . --script res://tests/tools/render_score.gd -- <salida.wav> <partitura.gd>


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var composer: GDScript = load("res://src/core/audio/chip_composer.gd") as GDScript
	var score: Dictionary = (load(args[1]) as GDScript).get_script_constant_map()["SCORE"]
	var bad: Array = composer.call("validate", score)
	for line: String in bad:
		print("ERROR ", line)
	if bad.is_empty():
		var t: int = Time.get_ticks_msec()
		var wav: AudioStreamWAV = composer.new().call("render_score", score) as AudioStreamWAV
		wav.save_to_wav(args[0])
		print("OK %.1f s de musica, bucle desde %.1f s, compuesta en %d ms" % [composer.call("seconds", score), float(wav.loop_begin) / wav.mix_rate, Time.get_ticks_msec() - t])
	quit(mini(1, bad.size()))
