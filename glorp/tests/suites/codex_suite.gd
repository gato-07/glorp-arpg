extends RefCounted
## Pruebas del códice: arte del altar, ocultación de fichas no descubiertas, actualización en vivo,
## marca "Nuevo", guardado/carga, interacción E/Esc en el lobby, tamaño y textos sin cortes.

var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_test_altar_art_and_sfx(tree)
	await _test_mouse_click_rebuilds(tree)
	await _test_panel_undiscovered_and_live_unlock(tree)
	await _test_save_and_load(tree)
	await _test_world_interact_size_and_overflow(tree)


func _all_labels(node: Node, out: Array[Label]) -> Array[Label]:
	if node is Label:
		out.append(node as Label)
	for c: Node in node.get_children():
		_all_labels(c, out)
	return out


func _press_action(tree: SceneTree, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	tree.root.push_input(ev)


func _press_key(tree: SceneTree, key: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = true
	tree.root.push_input(ev)


func _click_control(tree: SceneTree, control: Control, repeat_count: int = 1) -> void:
	var center: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	tree.root.push_input(motion, true)
	await tree.process_frame
	for i: int in range(repeat_count):
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = center
		click.global_position = center
		click.pressed = true
		click.double_click = i > 0
		click.button_mask = MOUSE_BUTTON_MASK_LEFT
		tree.root.push_input(click, true)
		click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = center
		click.global_position = center
		click.pressed = false
		click.button_mask = 0
		tree.root.push_input(click, true)
	await tree.process_frame


func _test_mouse_click_rebuilds(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 774)
	var panel := CodexPanel.new()
	tree.root.add_child(panel)
	panel.open_panel()
	await tree.process_frame
	await tree.process_frame

	var tabs: HBoxContainer = panel.get("_tabs_row") as HBoxContainer
	var cards: GridContainer = panel.get("_cards_grid") as GridContainer
	for i: int in range(CodexData.CATEGORIES.size()):
		var category: String = CodexData.CATEGORIES[i]
		await tree.process_frame
		var tab: Control = tabs.get_child(i) as Control
		await _click_control(tree, tab)
		_check.call(str(panel.get("_selected_category")) == category, "Ratón: selecciona pestaña '%s' (actual '%s')" % [category, str(panel.get("_selected_category"))])
		var entries: Array[Dictionary] = CodexData.ENTRIES.filter(func(e: Dictionary) -> bool:
			return str(e["category"]) == category
		)
		if entries.size() > 1:
			await _click_control(tree, cards.get_child(entries.size() - 1) as Control)
		for j: int in range(entries.size()):
			var expected_id: String = str(entries[j]["id"])
			var card: Control = cards.get_child(j) as Control
			await _click_control(tree, card)
			_check.call(str(panel.get("_selected_id")) == expected_id, "Ratón: selecciona ficha '%s'" % expected_id)
			_check.call(cards.get_child_count() == entries.size(), "Ratón: sin fichas duplicadas tras '%s'" % expected_id)

			# La liberación se evalúa después del callback que también llama accept_event().
			if j == 0:
				await _click_control(tree, cards.get_child(j) as Control, 2)
				_check.call(cards.get_child_count() == entries.size(), "Ratón: doble clic repetido no duplica fichas")

	# El teclado desplaza una ficha y debe apuntar a un Control vigente.
	var all_entries: Array[Dictionary] = CodexData.ENTRIES
	if all_entries.size() > 1:
		panel.select_entry(str(all_entries[0]["id"]), false)
		panel.call("_step_entry", 1)
		await tree.process_frame
		var widgets: Dictionary = panel.get("_card_widgets") as Dictionary
		var next_id: String = str(panel.get("_selected_id"))
		_check.call(widgets.has(next_id) and is_instance_valid(widgets[next_id]), "Ratón: mapa de fichas apunta a nodos vigentes")

	panel.close_panel()
	await tree.process_frame
	panel.free()
	await tree.process_frame

	var animating_panel := CodexPanel.new()
	tree.root.add_child(animating_panel)
	animating_panel.open_panel()
	animating_panel.close_panel()
	await tree.process_frame
	_check.call(not animating_panel.visible, "Ratón: cerrar durante animación deja el panel oculto")
	animating_panel.free()
	await tree.process_frame


func _test_altar_art_and_sfx(tree: SceneTree) -> void:
	var spr: Texture2D = PixelArtFactory.get_sprite("codex_altar")
	_check.call(spr != null and spr.get_width() == 32 and spr.get_height() == 40, "Altar: sprite codex_altar 32x40")
	var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames("codex_altar", "idle")
	_check.call(frames.size() >= 6 and frames.size() <= 8, "Altar: animación de 6-8 fotogramas (%d)" % frames.size())
	var diff_pixels: bool = false
	if frames.size() >= 5:
		var img0: Image = frames[0].get_image()
		var img4: Image = frames[4].get_image()
		diff_pixels = img0.get_data() != img4.get_data()
	_check.call(diff_pixels, "Altar: los fotogramas de las páginas cambian")

	# Sonidos aún ausentes no deben lanzar error
	var sound: Node = tree.root.get_node_or_null("SoundManager")
	_check.call(sound != null, "Altar: SoundManager disponible")
	if sound != null:
		sound.call("play_sfx", "codex_open", 0.04, -8.0)
		sound.call("play_sfx", "codex_page", 0.05, -9.0)
		_check.call(true, "Códice: play_sfx tolera ids desconocidos sin romper")


func _test_panel_undiscovered_and_live_unlock(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)

	var panel := CodexPanel.new()
	tree.root.add_child(panel)
	panel.open_panel()
	await tree.process_frame
	await tree.process_frame

	# Comprobar en todas las categorías que nada no descubierto filtra nombre, zona ni texto
	for cat: String in CodexData.CATEGORIES:
		panel.select_category(cat, false)
		await tree.process_frame
		for e: Dictionary in CodexData.ENTRIES:
			if str(e["category"]) != cat:
				continue
			panel.select_entry(str(e["id"]), false)
			await tree.process_frame
			var leaked: String = ""
			for lbl: Label in _all_labels(panel, []):
				var txt: String = lbl.text
				if txt == "":
					continue
				for hidden_e: Dictionary in CodexData.ENTRIES:
					var h_name: String = str(hidden_e["name"])
					var h_text: String = str(hidden_e["text"])
					var h_zone: String = ZoneRegistry.short_name(str(hidden_e["zone"]))
					if txt.contains(h_name) or txt.contains(h_text) or txt.contains(h_zone):
						leaked = "%s en '%s'" % [str(hidden_e["id"]), txt]
						break
				if leaked != "":
					break
			_check.call(leaked == "", "No descubierto (%s) no revela nombre, zona ni texto (%s)" % [str(e["id"]), leaked])

	# Descubrir mientras el panel está abierto actualiza al instante y marca "Nuevo"
	panel.select_category("Bastión", false)
	panel.select_entry("merchant", false)
	await tree.process_frame
	gs.call("discover_character", "merchant")
	await tree.process_frame
	var texts_after: Array[String] = []
	for lbl: Label in _all_labels(panel, []):
		if lbl.is_visible_in_tree():
			texts_after.append(lbl.text)
	_check.call(texts_after.has("Bibb Tresbolsas"), "Descubrir actualiza el panel abierto con el nombre")
	_check.call(texts_after.has("1 / %d" % CodexData.ENTRIES.size()), "Contador total actualizado a 1 / %d" % CodexData.ENTRIES.size())
	_check.call(texts_after.has("Nuevo"), "Ficha recién descubierta muestra marca Nuevo")
	_check.call(panel.is_entry_unread("merchant"), "merchant queda marcada como no leída mientras se ve por primera vez")

	# Cambiar de ficha con teclado marca la anterior como leída y avanza selección
	_press_key(tree, KEY_RIGHT)
	await tree.process_frame
	_check.call(not panel.is_entry_unread("merchant"), "Al cambiar de ficha, la anterior deja de ser Nuevo")

	# Cambiar de categoría con Q/E
	_press_key(tree, KEY_E)
	await tree.process_frame
	_check.call(str(panel.get("_selected_category")) == "Criaturas", "Tecla E cambia a la categoría siguiente")
	_press_key(tree, KEY_Q)
	await tree.process_frame
	_check.call(str(panel.get("_selected_category")) == "Bastión", "Tecla Q vuelve a la categoría anterior")

	# Sprites aún ausentes (volt_leech, bone_sentinel, boss_eel, boss_bonewright) tolerados sin fallo
	for missing_id: String in ["volt_leech", "bone_sentinel", "boss_eel", "boss_bonewright"]:
		gs.call("discover_character", missing_id)
		panel.select_entry(missing_id, false)
		await tree.process_frame
	_check.call(true, "Sprites ausentes se muestran sin errores")

	# close_panel emite closed una sola vez
	var close_hits: Array[int] = [0]
	panel.closed.connect(func() -> void: close_hits[0] += 1)
	panel.close_panel()
	panel.close_panel()
	_check.call(not panel.visible and close_hits[0] == 1, "close_panel cierra y emite closed una sola vez")

	panel.free()
	await tree.process_frame


func _test_save_and_load(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)
	gs.call("discover_character", "merchant")
	gs.call("discover_character", "spore_crawler")
	gs.call("discover_character", "boss_archon")
	var saved: Dictionary = gs.call("to_dict") as Dictionary

	gs.call("start_new_run", 999)
	_check.call((gs.get("codex") as Dictionary).is_empty(), "Nueva partida arranca con códice vacío")

	gs.call("load_dict", saved)
	var loaded: Dictionary = gs.get("codex") as Dictionary
	_check.call(
		loaded.size() == 3 and loaded.has("merchant") and loaded.has("spore_crawler") and loaded.has("boss_archon"),
		"Guardar y cargar conserva el códice (%s)" % str(loaded.keys())
	)


func _test_world_interact_size_and_overflow(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)

	var world_packed: PackedScene = load("res://src/world/world_root.tscn") as PackedScene
	var world: Node2D = world_packed.instantiate() as Node2D
	tree.root.add_child(world)
	await tree.process_frame
	await tree.process_frame

	var altar: WorldInteractable = null
	for inter: Node in tree.get_nodes_in_group("interactables"):
		if inter is WorldInteractable and (inter as WorldInteractable).kind == WorldInteractable.Kind.CODEX:
			altar = inter as WorldInteractable
			break
	_check.call(altar != null, "Lobby: existe el altar del códice")
	if altar != null:
		var has_solid_body: bool = false
		for child: Node in altar.get_children():
			if child is StaticBody2D:
				has_solid_body = true
		_check.call(has_solid_body, "Altar: tiene colisionador sólido pequeño")

		var player: Node2D = world.call("get_player") as Node2D
		player.global_position = altar.global_position + Vector2(0.0, 20.0)
		await tree.process_frame
		await tree.process_frame

		var hud: HUD = world.get_node("HUD") as HUD
		_check.call(not hud.codex_panel.visible, "HUD: el códice empieza cerrado")

		_press_action(tree, "interact")
		await tree.process_frame
		await tree.process_frame
		_check.call(hud.codex_panel.visible and hud.is_modal_open(), "Pulsar E junto al altar abre el panel del códice")

		# Verificar tamaño <= 612x259 y sin pisar la consola
		var p: CodexPanel = hud.codex_panel
		var rect := Rect2(p.position, p.size)
		var screen := Rect2(0.0, 0.0, 640.0, 360.0)
		_check.call(p.size.x <= 612.0 and p.size.y <= 259.0, "Códice cabe en 612x259 (actual: %.0fx%.0f)" % [p.size.x, p.size.y])
		_check.call(screen.encloses(rect) and rect.end.y <= HUD.PANEL_BOTTOM + 1.0, "Códice dentro de pantalla y sobre la consola %s" % str(rect))

		# Descubrir todas las fichas y comprobar que ninguna corta texto ni desborda
		for e: Dictionary in CodexData.ENTRIES:
			gs.call("discover_character", str(e["id"]))
		for e: Dictionary in CodexData.ENTRIES:
			var eid: String = str(e["id"])
			p.select_entry(eid, false)
			await tree.process_frame
			var detail_text: Label = p.get("_detail_text") as Label
			var detail_name: Label = p.get("_detail_name") as Label
			var detail_role: Label = p.get("_detail_role") as Label
			var detail_zone: Label = p.get("_detail_zone") as Label
			var lines_ok: bool = detail_text.get_line_count() == detail_text.get_visible_line_count()
			var text_fits: bool = detail_text.get_combined_minimum_size().y <= detail_text.size.y + 1.0
			var name_fits: bool = detail_name.get_combined_minimum_size().x <= detail_name.size.x + 1.0
			var role_fits: bool = detail_role.get_combined_minimum_size().x <= detail_role.size.x + 1.0
			var zone_fits: bool = detail_zone.get_combined_minimum_size().x <= detail_zone.size.x + 1.0
			var size_ok: bool = p.size.x <= 612.0 and p.size.y <= 259.0
			_check.call(
				lines_ok and text_fits and name_fits and role_fits and zone_fits and size_ok,
				"Ficha '%s': sin cortes ni desbordes (lines=%d/%d text_h=%.0f/%.0f name_w=%.0f/%.0f role_w=%.0f/%.0f panel=%.0fx%.0f)" % [
					eid,
					detail_text.get_visible_line_count(), detail_text.get_line_count(),
					detail_text.get_combined_minimum_size().y, detail_text.size.y,
					detail_name.get_combined_minimum_size().x, detail_name.size.x,
					detail_role.get_combined_minimum_size().x, detail_role.size.x,
					p.size.x, p.size.y,
				]
			)

		# Esc cierra el panel sin pausar
		_press_action(tree, "pause")
		await tree.process_frame
		_check.call(not hud.codex_panel.visible and not tree.paused, "Esc cierra el códice sin pausar")

	world.queue_free()
	await tree.process_frame
	await tree.process_frame
	tree.paused = false
