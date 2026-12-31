extends SceneTree


func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	root.get_node("SoundManager").set("muted", true)
	var t0: int = Time.get_ticks_msec()
	var script: GDScript = load("res://tests/tools/tree_bench.gd") as GDScript
	var bench: RefCounted = script.new()
	bench.set("real_gear", args.has("real"))
	bench.set("real_boss", args.has("boss"))
	await bench.call("setup", self)
	var levels: Array = []
	var seeds: int = 1
	for a: String in args:
		if a.is_valid_int():
			levels.append(int(a))
		elif a.begins_with("seeds="):
			seeds = maxi(1, int(a.trim_prefix("seeds=")))
		elif a.begins_with("secs="):
			bench.set("seconds", float(a.trim_prefix("secs=")))
	# Con nombres de árbol mide solo esos: así se reparte entre procesos.
	var only: Array = Array(args).filter(func(a: String) -> bool: return a in script.get("BUILDS"))
	if args.has("skills"):
		await bench.call("skills_table", only)
	elif args.has("mana"):
		for level: int in (levels if not levels.is_empty() else script.get("LEVELS")):
			await bench.call("mana_table", level, only)
	elif args.has("team") or args.has("tank") or args.has("parts"):
		for level: int in (levels if not levels.is_empty() else script.get("LEVELS")):
			if args.has("team"):
				await bench.call("team_table", level, only, seeds)
			elif args.has("tank"):
				await bench.call("tank_table", level, only)
			else:
				await bench.call("parts_table", level, only, seeds)
	elif args.has("caps"):
		await bench.call("capstone_table", only, seeds, levels if not levels.is_empty() else [2, 3])
	else:
		var mean: Array = []
		for level: int in (levels if not levels.is_empty() else script.get("LEVELS")):
			mean = script.call("print_table", level, await bench.call("table", level, seeds, args.has("weapon"), only))
		if args.has("mix"):
			print("\nMezclas a nivel 15 (frente a la media del último nivel medido)")
			await bench.call("mix_table", mean)
	print("(%d ms)" % (Time.get_ticks_msec() - t0))
	quit()
