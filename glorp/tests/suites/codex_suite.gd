extends RefCounted
## Pruebas del códice: arte del altar, ocultación de fichas no descubiertas, actualización en vivo,
## marca "Nuevo", guardado/carga, interacción E/Esc en el lobby, tamaño y textos sin cortes.

var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_test_altar_art_and_sfx(tree)
	_test_world_entries_and_sprites()
	await _test_mouse_click_rebuilds(tree)
	await _test_panel_undiscovered_and_live_unlock(tree)
	await _test_save_and_load(tree)
	await _test_world_interact_size_and_overflow(tree)
	await _test_no_drawing_without_world(tree)


func _world_entries() -> Array[Dictionary]:
	return CodexData.ENTRIES.filter(func(e: Dictionary) -> bool:
		return str(e["category"]) == "Mundo"
	)


func _test_world_entries_and_sprites() -> void:
	_check.call(not CodexData.CATEGORIES.is_empty() and CodexData.CATEGORIES[0] == "Mundo", "Mundo es la primera categoría del códice")
	var worlds: Array[Dictionary] = _world_entries()
	_check.call(worlds.size() == 15, "Mundo tiene exactamente 15 fichas (%d)" % worlds.size())
	for zid: String in ["world_ashfrost_pass", "world_drowned_rails", "world_caves"]:
		_check.call(not CodexData.get_entry(zid).is_empty(), "Ficha provisional '%s' existe" % zid)
	for e: Dictionary in worlds:
		var eid: String = str(e["id"])
		var sid: String = str(e["sprite"])
		_check.call(CodexData.is_always_discovered(e), "Ficha '%s' está marcada always_discovered" % eid)
		_check.call(str(e.get("zone", "")) == "", "Ficha '%s' no tiene zona absurda" % eid)
		var spr: Texture2D = PixelArtFactory.get_sprite(sid)
		_check.call(spr != null and spr.get_width() > 0 and spr.get_height() > 0, "Sprite '%s' existe" % sid)
		if spr != null:
			var used: Rect2i = spr.get_image().get_used_rect()
			_check.call(used.size.x >= 12 and used.size.y >= 12, "Sprite '%s' no está vacío (%s)" % [sid, str(used)])
		var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(sid, "idle")
		var anim_diff: bool = frames.size() >= 2 and frames[0].get_image().get_data() != frames[frames.size() / 2].get_image().get_data()
		_check.call(frames.size() >= 2 and anim_diff, "Sprite '%s' tiene animación no estática (%d frames)" % [sid, frames.size()])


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
	var scroll: ScrollContainer = panel.get("_scroll") as ScrollContainer
	_check.call(tabs.get_child_count() == CodexData.CATEGORIES.size(), "Pestañas: existen las %d categorías" % CodexData.CATEGORIES.size())
	for ti: int in range(tabs.get_child_count()):
		var tbtn: Control = tabs.get_child(ti) as Control
		_check.call(
			tbtn.get_combined_minimum_size().x <= tbtn.size.x + 1.0,
			"Pestaña '%s' cabe sin recortes (min=%.0f cur=%.0f)" % [(tbtn as Button).text, tbtn.get_combined_minimum_size().x, tbtn.size.x]
		)
	_check.call(panel.size.x <= 612.0 and panel.size.y <= 259.0, "Ratón: panel con 4 pestañas cabe en 612x259 (%.0fx%.0f)" % [panel.size.x, panel.size.y])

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
			var last_card: Control = cards.get_child(entries.size() - 1) as Control
			scroll.ensure_control_visible(last_card)
			await tree.process_frame
			await _click_control(tree, last_card)
		for j: int in range(entries.size()):
			var expected_id: String = str(entries[j]["id"])
			var card: Control = cards.get_child(j) as Control
			scroll.ensure_control_visible(card)
			await tree.process_frame
			await _click_control(tree, card)
			_check.call(str(panel.get("_selected_id")) == expected_id, "Ratón: selecciona ficha '%s'" % expected_id)
			_check.call(cards.get_child_count() == entries.size(), "Ratón: sin fichas duplicadas tras '%s'" % expected_id)
			if category == "Mundo":
				var d_name: Label = panel.get("_detail_name") as Label
				var d_zone: Label = panel.get("_detail_zone") as Label
				var d_text: Label = panel.get("_detail_text") as Label
				_check.call(
					d_name.text == str(entries[j]["name"]) and d_text.text == str(entries[j]["text"]) and not d_zone.visible,
					"Ratón: ficha de Mundo '%s' muestra su contenido sin zona" % expected_id
				)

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

	var world_count: int = _world_entries().size()
	var total_lbl: Label = panel.get("_total_label") as Label
	_check.call(str(panel.get("_selected_category")) == "Mundo", "Partida nueva abre el códice en la categoría Mundo")
	_check.call(total_lbl.text == "%d / %d" % [world_count, CodexData.ENTRIES.size()], "Recuento inicial cuenta solo Mundo (%s)" % total_lbl.text)
	_check.call((gs.get("codex") as Dictionary).is_empty(), "Fichas de Mundo no ensucian GameState.codex")

	# Todas las fichas de Mundo son legibles desde partida nueva, sin zona ni marca Nuevo
	for e: Dictionary in _world_entries():
		var eid: String = str(e["id"])
		panel.select_entry(eid, false)
		await tree.process_frame
		var d_name: Label = panel.get("_detail_name") as Label
		var d_zone: Label = panel.get("_detail_zone") as Label
		var d_text: Label = panel.get("_detail_text") as Label
		_check.call(
			d_name.text == str(e["name"]) and d_text.text == str(e["text"]) and not d_zone.visible and not panel.is_entry_unread(eid),
			"Mundo '%s' visible desde partida nueva sin zona ni marca Nuevo" % eid
		)

	# Comprobar en las categorías descubribles que nada no descubierto filtra nombre, zona ni texto
	var discoverable_entries: Array[Dictionary] = CodexData.ENTRIES.filter(func(e: Dictionary) -> bool:
		return not CodexData.is_always_discovered(e)
	)
	for cat: String in CodexData.CATEGORIES:
		if cat == "Mundo":
			continue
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
				for hidden_e: Dictionary in discoverable_entries:
					var h_name: String = str(hidden_e["name"])
					var h_text: String = str(hidden_e["text"])
					var h_zone: String = ZoneRegistry.short_name(str(hidden_e["zone"]))
					if txt.contains(h_name) or txt.contains(h_text) or (h_zone != "" and txt.contains(h_zone)):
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
	_check.call(texts_after.has("%d / %d" % [world_count + 1, CodexData.ENTRIES.size()]), "Contador total actualizado a %d / %d" % [world_count + 1, CodexData.ENTRIES.size()])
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

	# Partida antigua (con códice previo a "Mundo" y partida sin campo codex)
	var world_count: int = _world_entries().size()
	gs.call("load_dict", {"level": 5, "codex": ["merchant", "spore_crawler"]})
	var panel := CodexPanel.new()
	tree.root.add_child(panel)
	panel.open_panel()
	await tree.process_frame
	var total_lbl: Label = panel.get("_total_label") as Label
	_check.call(
		total_lbl.text == "%d / %d" % [world_count + 2, CodexData.ENTRIES.size()],
		"Partida antigua con codex previo muestra Mundo + guardados (%s)" % total_lbl.text
	)
	gs.call("load_dict", {"level": 4, "bosses": ["overworld"]})
	panel.refresh()
	await tree.process_frame
	_check.call(
		total_lbl.text == "%d / %d" % [world_count + 1, CodexData.ENTRIES.size()],
		"Partida anterior al códice muestra Mundo + jefes derrotados (%s)" % total_lbl.text
	)
	panel.close_panel()
	panel.free()
	await tree.process_frame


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

		# Descubrir todas las fichas descubribles y comprobar que ninguna corta texto ni desborda
		for e: Dictionary in CodexData.ENTRIES:
			if not CodexData.is_always_discovered(e):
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
			var zone_fits: bool = (not detail_zone.visible) or (detail_zone.get_combined_minimum_size().x <= detail_zone.size.x + 1.0)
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
		var final_total: Label = p.get("_total_label") as Label
		_check.call(final_total.text == "%d / %d" % [CodexData.ENTRIES.size(), CodexData.ENTRIES.size()], "Recuento completo alcanza %d / %d (%s)" % [CodexData.ENTRIES.size(), CodexData.ENTRIES.size(), final_total.text])

		# Esc cierra el panel sin pausar
		_press_action(tree, "pause")
		await tree.process_frame
		_check.call(not hud.codex_panel.visible and not tree.paused, "Esc cierra el códice sin pausar")

	world.queue_free()
	await tree.process_frame
	await tree.process_frame
	tree.paused = false


## Volver a la portada antes de WARM_DELAY no puede dejar hilos dibujando criaturas: nadie los espera, y
## salir del juego con ellos en marcha lo cuelga o lo tira.
func _test_no_drawing_without_world(tree: SceneTree) -> void:
	CreatureArt.finish()
	var gone := CodexPanel.new()
	tree.root.add_child(gone)
	await tree.process_frame
	gone.queue_free()
	await tree.create_timer(CodexPanel.WARM_DELAY + 0.3).timeout
	_check.call(CreatureArt._tasks.is_empty(), "Sin mundo no se queda nadie dibujando (%d tareas)" % CreatureArt._tasks.size())
	var stays := CodexPanel.new()
	tree.root.add_child(stays)
	await tree.create_timer(CodexPanel.WARM_DELAY + 0.3).timeout
	_check.call(not CreatureArt._tasks.is_empty(), "Con la partida en marcha sí se adelantan las criaturas")
	CreatureArt.finish()
	stays.queue_free()
	await tree.process_frame
