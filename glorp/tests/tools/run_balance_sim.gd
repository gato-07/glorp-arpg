extends SceneTree


func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = 90
	for a: String in args:
		if a.is_valid_int():
			n = int(a)
	var gs: Node = root.get_node("GameState")
	root.get_node("SoundManager").set("muted", true)
	var script: GDScript = load("res://tests/tools/balance_sim.gd") as GDScript
	var sim: RefCounted = script.new(gs)
	var t0: int = Time.get_ticks_msec()
	var first: int = 1
	for a: String in args: # otra tanda de partidas, para repartir la medida entre procesos
		if a.begins_with("seed="):
			first = int(a.trim_prefix("seed="))
	if args.has("rush"): # solo el jugador con prisa
		sim.set("thoroughness", 0.5)
		script.call("print_table", "Jugador con prisa (media zona, sin dispensador)", sim.call("average", n, "normal", first))
		quit()
		return
	var normal: Array[Dictionary] = sim.call("average", n, "normal", first)
	script.call("print_table", "Partida completa", normal)
	script.call("print_income", "Partida completa", normal)
	if args.has("quick"): # solo la tabla principal
		quit()
		return
	sim.set("thoroughness", 0.5)
	script.call("print_table", "Jugador con prisa (media zona, sin dispensador)", sim.call("average", n))
	sim.set("thoroughness", 1.0)
	var none: Array = sim.call("average", n, "none", 7)
	var early: Array = sim.call("average", n, "early", 7)
	print("\nUn único en la zona 1 (y ninguno más) frente a no tener ninguno:")
	print("  salto al equiparlo x%.2f de media, x%.2f el peor caso" % [early[0]["early_jump"], early[0]["max_jump"]])
	for i: int in range(none.size()):
		var a: Dictionary = early[i]
		var b: Dictionary = none[i]
		print("  %-16s DPS x%.2f  VidaEf x%.2f  índice x%.2f" % [a["zone"], a["mid_dps"] / b["mid_dps"], a["mid_ehp"] / b["mid_ehp"],
			sqrt(a["mid_dps"] * a["mid_ehp"] / (b["mid_dps"] * b["mid_ehp"]))])
	print("\nPartida con los únicos que caen frente a la misma sin equipar ninguno:")
	for i: int in range(none.size()):
		print("  %-16s DPS x%.2f  VidaEf x%.2f" % [none[i]["zone"], normal[i]["mid_dps"] / none[i]["mid_dps"], normal[i]["mid_ehp"] / none[i]["mid_ehp"]])
	print("(%d partidas x4, %d ms)" % [n, Time.get_ticks_msec() - t0])
	quit()
