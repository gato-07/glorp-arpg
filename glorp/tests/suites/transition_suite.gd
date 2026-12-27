extends RefCounted


func run(tree: SceneTree, check: Callable) -> void:
	await _test_headless_shortcut(tree, check)
	await _test_animated_lifecycle_and_motifs(tree, check)
	await _test_external_pause_and_exit_tree(tree, check)
	await _test_world_integration_input_and_reentry(tree, check)


func _wait_done(tree: SceneTree, tr: ZoneTransition, max_frames: int = 240) -> int:
	var frames: int = 0
	while tr.is_playing() and frames < max_frames:
		await tree.process_frame
		frames += 1
	return frames


func _test_headless_shortcut(tree: SceneTree, check: Callable) -> void:
	var tr := ZoneTransition.new()
	tree.root.add_child(tr)
	var calls: Array[int] = [0]
	tr.play("overworld", "portal", func() -> void: calls[0] += 1)
	check.call(not tr.is_playing(), "En headless sin force_animation no anima")
	check.call(not tree.paused, "En headless sin force_animation no pausa el árbol")
	await tree.process_frame
	check.call(calls[0] == 1, "En headless llama on_covered una vez con call_deferred")
	tr.queue_free()
	await tree.process_frame


func _test_animated_lifecycle_and_motifs(tree: SceneTree, check: Callable) -> void:
	var total_nominal: float = ZoneTransition.CLOSE_TIME + ZoneTransition.HOLD_PRE_TIME + ZoneTransition.HOLD_POST_TIME + ZoneTransition.REVEAL_TIME
	check.call(total_nominal < 1.6, "Duración nominal sin carga < 1.6 s (%.2f s)" % total_nominal)

	var tr := ZoneTransition.new()
	tr.force_animation = true
	tree.root.add_child(tr)

	# Comprobar que cada zona de la ruta tiene motivo distinto, las cavernas comparten motivo subterráneo y death tiene el suyo
	var seen_motifs: Dictionary = {}
	var surface_zones: Array[Dictionary] = ZoneRegistry.route()
	for z: Dictionary in surface_zones:
		var zid: String = str(z["id"])
		var covered_calls: Array[int] = [0]
		var paused_at_cover: Array[bool] = [false]
		var progress_at_cover: Array[float] = [0.0]
		tr.play(zid, "portal", func() -> void:
			covered_calls[0] += 1
			paused_at_cover[0] = tree.paused
			progress_at_cover[0] = float(tr.get("_progress"))
		)
		check.call(tr.is_playing(), "is_playing() activo para %s" % zid)
		check.call(tree.paused, "El árbol se pausa al cerrar hacia %s" % zid)
		var m: int = int(tr.get("_motif"))
		seen_motifs[m] = zid
		var used_frames: int = await _wait_done(tree, tr)
		check.call(not tr.is_playing() and used_frames < 240, "Transición a %s termina limpiamente" % zid)
		check.call(covered_calls[0] == 1, "on_covered llamado exactamente una vez en %s" % zid)
		check.call(paused_at_cover[0], "El árbol sigue pausado durante on_covered en %s" % zid)
		check.call(is_equal_approx(progress_at_cover[0], 1.0), "Pantalla totalmente tapada al llamar on_covered en %s" % zid)
		check.call(not tree.paused, "El árbol queda despausado al terminar %s" % zid)

	check.call(seen_motifs.size() == surface_zones.size(), "Las %d zonas de ruta usan motivos distintos (%d)" % [surface_zones.size(), seen_motifs.size()])

	# Motivo de bajar a la caverna: distinto de las zonas de superficie y de death
	var cave_checked: int = 0
	for z: Dictionary in ZoneRegistry.ZONES:
		var zid: String = str(z["id"])
		if not ZoneRegistry.is_cave(zid):
			continue
		tr.play(zid, "portal", func() -> void: pass)
		var cm: int = int(tr.get("_motif"))
		var ck: int = int(tr.get("_kind_idx"))
		check.call(cm == ZoneTransition.MOTIF_CAVE and not seen_motifs.has(cm) and ck == int(ZoneTransition.KIND_INDEX["cave"]), "Caverna %s usa motivo subterráneo propio (%d)" % [zid, cm])
		await _wait_done(tree, tr)
		cave_checked += 1
	check.call(cave_checked >= 6, "Comprobadas las cavernas en ZoneTransition (%d)" % cave_checked)

	# Variante death distinta de todas las zonas y de cavernas; waypoint distinta de portal
	tr.play("hub", "death", func() -> void: pass)
	var death_motif: int = int(tr.get("_motif"))
	var death_kind: int = int(tr.get("_kind_idx"))
	check.call(not seen_motifs.has(death_motif) and death_motif != ZoneTransition.MOTIF_CAVE and death_kind == 2, "death usa motivo propio (%d) distinto de zonas y cavernas" % death_motif)
	await _wait_done(tree, tr)

	tr.play("hub", "waypoint", func() -> void: pass)
	var wp_kind: int = int(tr.get("_kind_idx"))
	check.call(wp_kind == 1, "waypoint usa u_kind=1 (columna de luz)")
	await _wait_done(tree, tr)

	# Segunda llamada a play() directa mientras está activa se descarta
	var first_calls: Array[int] = [0]
	var second_calls: Array[int] = [0]
	tr.play("overworld", "portal", func() -> void: first_calls[0] += 1)
	tr.play("ashen_foundry", "waypoint", func() -> void: second_calls[0] += 1)
	await _wait_done(tree, tr)
	check.call(first_calls[0] == 1 and second_calls[0] == 0, "Una segunda llamada directa durante play() se ignora")

	tr.queue_free()
	await tree.process_frame


func _test_external_pause_and_exit_tree(tree: SceneTree, check: Callable) -> void:
	# 1. Si el árbol ya estaba en pausa por otra causa, no lo despausa
	tree.paused = true
	var tr1 := ZoneTransition.new()
	tr1.force_animation = true
	tree.root.add_child(tr1)
	tr1.play("hub", "waypoint", func() -> void: pass)
	await _wait_done(tree, tr1)
	check.call(tree.paused, "No despausa el árbol si ya estaba en pausa antes de la transición")
	tr1.queue_free()
	await tree.process_frame
	tree.paused = false

	# 2. Si el nodo sale del árbol a mitad (volver al título), no deja el juego en pausa
	var tr2 := ZoneTransition.new()
	tr2.force_animation = true
	tree.root.add_child(tr2)
	tr2.play("ashen_foundry", "portal", func() -> void: pass)
	await tree.process_frame
	check.call(tree.paused, "Árbol pausado durante el cierre antes de salir del árbol")
	tree.root.remove_child(tr2)
	check.call(not tree.paused, "Quitar el nodo a mitad de transición restaura tree.paused = false")
	tr2.free()
	await tree.process_frame

	# 3. Si ya estaba pausado y sale del árbol a mitad, respeta la pausa externa
	tree.paused = true
	var tr3 := ZoneTransition.new()
	tr3.force_animation = true
	tree.root.add_child(tr3)
	tr3.play("dungeon_boss", "portal", func() -> void: pass)
	await tree.process_frame
	tree.root.remove_child(tr3)
	check.call(tree.paused, "Quitar el nodo a mitad respeta una pausa previa del árbol")
	tr3.free()
	tree.paused = false
	await tree.process_frame


func _test_world_integration_input_and_reentry(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	var bus: Node = tree.root.get_node("EventBus")
	gs.call("start_new_run", 777)

	var world: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(world)
	await tree.process_frame

	var tr: ZoneTransition = world.get_node("ZoneTransition") as ZoneTransition
	var hud: HUD = world.get_node("HUD") as HUD
	check.call(tr != null, "WorldRoot crea el nodo ZoneTransition")
	tr.force_animation = true

	# Disparar transición vía EventBus y probar que Esc/I/C/T no abren paneles al tapar
	bus.emit_signal("zone_transition_requested", "overworld", "from_hub")
	await tree.process_frame
	check.call(tr.is_playing(), "EventBus.zone_transition_requested inicia la transición")
	check.call(tree.paused, "El juego queda pausado durante el cierre")

	for kc: Key in [KEY_ESCAPE, KEY_I, KEY_C, KEY_T, KEY_TAB]:
		var ev := InputEventKey.new()
		ev.physical_keycode = kc
		ev.keycode = kc
		ev.pressed = true
		tree.root.push_input(ev)
	await tree.process_frame
	check.call(not hud.is_modal_open(), "Esc/I/C/T no abren paneles mientras la transición tapa la pantalla")

	# Segunda petición durante cierre debe ignorarse
	bus.emit_signal("zone_transition_requested", "ashen_foundry", "default")

	# Esperar hasta la fase de revelado y lanzar otra petición que también debe ignorarse
	var guard: int = 0
	while tr.is_playing() and int(tr.get("_phase")) != 4 and guard < 180:
		await tree.process_frame
		guard += 1
	check.call(not tree.paused, "Al empezar el revelado se reanuda el árbol")
	var zone_now: ZoneData = world.call("get_current_zone") as ZoneData
	check.call(zone_now != null and zone_now.id == "overworld", "La zona destino se cargó al tapar (ignorando la segunda petición)")

	# Segunda petición durante el revelado debe ignorarse sin bloquear peticiones futuras
	bus.emit_signal("zone_transition_requested", "crystal_glacier", "default")
	await _wait_done(tree, tr)
	zone_now = world.call("get_current_zone") as ZoneData
	check.call(zone_now != null and zone_now.id == "overworld", "Petición durante revelado descartada")

	# Al terminar debe aceptar una nueva transición con normalidad
	bus.emit_signal("zone_transition_requested", "ashen_foundry", "default")
	await tree.process_frame
	check.call(tr.is_playing(), "Tras terminar, WorldRoot acepta una nueva transición")
	await _wait_done(tree, tr)
	zone_now = world.call("get_current_zone") as ZoneData
	check.call(zone_now != null and zone_now.id == "ashen_foundry", "La nueva transición carga la zona destino")

	world.queue_free()
	await tree.process_frame
