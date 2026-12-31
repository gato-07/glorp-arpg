extends RefCounted

# Interfaz: título, ajustes de sonido, HUD y paneles modales.
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	var sound: Node = tree.root.get_node("SoundManager")
	var before: Dictionary = {}
	for bus: String in ["Master", "Music", "SFX"]:
		before[bus] = float(sound.call("get_bus_volume", bus))
	var was_muted: bool = bool(sound.get("muted"))

	await _test_title(tree)
	await _test_settings(tree, sound)
	await _test_hud(tree)
	await _test_skill_tree_still(tree)
	await _test_shop_still(tree)

	for bus: String in before:
		sound.call("set_bus_volume", bus, before[bus])
	if bool(sound.get("muted")) != was_muted:
		sound.call("toggle_mute")
	if sound.has_method("save_settings"):
		sound.call("save_settings")


func _texts(node: Node, out: Array[String]) -> Array[String]:
	if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
		out.append(String(node.get("text")))
	for c: Node in node.get_children():
		_texts(c, out)
	return out


func _press(tree: SceneTree, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	tree.root.push_input(ev)


func _key(tree: SceneTree, key: Key, unicode: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.unicode = unicode
	ev.pressed = true
	tree.root.push_input(ev)
	ev.pressed = false
	tree.root.push_input(ev)


func _click(tree: SceneTree, control: Control) -> void:
	var at: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	tree.root.push_input(motion, true)
	await tree.process_frame
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = at
	down.global_position = at
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	tree.root.push_input(down, true)
	await tree.process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = at
	up.global_position = at
	tree.root.push_input(up, true)
	await tree.process_frame


func _test_title(tree: SceneTree) -> void:
	TitleScreen.intro_seen = true # el menú sale directo; la presentación la prueba title_suite
	var title: Control = (load("res://src/ui/title_screen.tscn") as PackedScene).instantiate() as Control
	tree.root.add_child(title)
	await tree.process_frame
	var visible_texts: Array[String] = []
	for b: Node in title.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			visible_texts.append((b as Button).text)
	_check.call(visible_texts == ["Jugar", "Ajustes", "Controles", "Salir"], "Título: menú de cuatro opciones (%s)" % str(visible_texts))
	var labels: int = 0
	for l: Node in title.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text != "":
			labels += 1
	_check.call(labels == 0, "Título: sin textos sueltos aparte del logotipo")
	var has_logo: bool = false
	for c: Node in title.find_children("*", "", true, false):
		if c is GlorpLogo:
			has_logo = true
	_check.call(has_logo, "Título: muestra el logotipo GLORP")

	var sp: Control = title.get("_settings_panel")
	title.call("_open_modal", sp)
	_check.call(sp.visible, "Título: Ajustes se abre")
	_press(tree, "pause")
	_check.call(not sp.visible, "Título: Esc cierra Ajustes")
	title.free()
	await tree.process_frame


func _test_settings(tree: SceneTree, sound: Node) -> void:
	var sp := SettingsPanel.new()
	tree.root.add_child(sp)
	sp.open_panel()
	for bus: String in ["Master", "Music", "SFX"]:
		var sl: HSlider = sp.sliders[bus] as HSlider
		sl.value = 35.0
		_check.call(absf(float(sound.call("get_bus_volume", bus)) - 0.35) < 0.011, "Ajustes: el control de %s cambia el volumen" % bus)
		_check.call(_texts(sp, []).has("35%"), "Ajustes: porcentaje en vivo de %s" % bus)
		sound.call("set_bus_volume", bus, 0.6)
		sp.refresh()
		_check.call(is_equal_approx(sl.value, 60.0), "Ajustes: %s refleja el volumen guardado" % bus)
	var light: int = LightField.quality()
	for q: int in [LightField.OFF, LightField.LOW, LightField.HIGH]:
		(sp.light_buttons[q] as Button).pressed.emit()
		var cfg := ConfigFile.new()
		cfg.load(LightField.SETTINGS_PATH)
		_check.call(LightField.quality() == q and int(cfg.get_value("video", "light", -1)) == q, "Ajustes: efectos de luz «%s» se aplica y se guarda" % LightField.NAMES[q])
	sound.call("save_settings")
	var kept := ConfigFile.new()
	kept.load(LightField.SETTINGS_PATH)
	_check.call(int(kept.get_value("video", "light", -1)) == LightField.HIGH, "Ajustes: guardar el volumen no borra los efectos de luz")
	LightField.set_quality(light)
	var closed_hits: Array[int] = [0]
	sp.closed.connect(func() -> void: closed_hits[0] += 1)
	sp.close_panel()
	sp.close_panel()
	_check.call(not sp.visible and closed_hits[0] == 1, "Ajustes: cierra y avisa una sola vez")
	sp.free()


func _test_hud(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	var bus: Node = tree.root.get_node("EventBus")
	gs.call("start_new_run", 4242)
	var hud := HUD.new()
	tree.root.add_child(hud)
	await tree.process_frame
	await tree.process_frame

	_check.call(not hud.is_modal_open(), "HUD: empieza sin paneles abiertos")
	for t: String in _texts(hud.get("_root"), []):
		if t == "VIDA" or t == "MANÁ" or t.begins_with("["):
			_check.call(false, "HUD: texto sobrante '%s'" % t)

	bus.emit_signal("shop_requested")
	_check.call(hud.shop_panel.visible and hud.is_modal_open(), "HUD: el comerciante abre la tienda")
	bus.emit_signal("trainer_requested")
	_check.call(hud.trainer_panel.visible and not hud.shop_panel.visible, "HUD: el Maestro reemplaza a la tienda")
	_press(tree, "pause")
	_check.call(not hud.is_modal_open() and not tree.paused, "HUD: Esc cierra el panel sin pausar")

	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	var panels: Array[Control] = [hud.inventory_panel, hud.character_panel, hud.skill_tree_panel, hud.waypoint_modal, hud.shop_panel, hud.trainer_panel]
	for p: Control in panels:
		hud.call("_open_panel", p)
		await tree.process_frame
		await tree.process_frame
		var r := Rect2(p.position, p.size)
		_check.call(p.visible and screen.encloses(r), "HUD: panel dentro de pantalla %s" % str(r))
		_check.call(r.end.y <= HUD.PANEL_BOTTOM + 1.0, "HUD: el panel no tapa la consola %s" % str(r))
		var open_count: int = 0
		for q: Control in panels:
			open_count += 1 if q.visible else 0
		_check.call(open_count == 1, "HUD: un solo panel abierto a la vez")
	hud.call("_close_all_panels")

	# Pausa y Ajustes: Esc cierra primero Ajustes
	_press(tree, "pause")
	_check.call(tree.paused and hud.is_modal_open(), "HUD: Esc pausa")
	hud.call("_open_settings")
	bus.emit_signal("shop_requested")
	_check.call(not hud.shop_panel.visible, "HUD: la tienda no se abre en pausa")
	_press(tree, "pause")
	_check.call(not hud.settings_panel.visible and tree.paused and (hud.get("_pause_panel") as Control).visible, "HUD: Esc cierra Ajustes y vuelve a la pausa")
	_press(tree, "pause")
	_check.call(not tree.paused and not hud.is_modal_open(), "HUD: Esc reanuda")

	# Aviso de puntos sin gastar
	var badge: Control = hud.get("_stats_badge")
	gs.set("unspent_attr_points", 3)
	hud.call("_refresh_badges")
	_check.call(badge.visible and (badge.get_parent() as Button).tooltip_text.contains("Orvelia"), "HUD: el aviso remite al Orvelia")
	gs.set("unspent_attr_points", 0)
	hud.call("_refresh_badges")
	_check.call(not badge.visible, "HUD: sin puntos no hay aviso")

	# Mapa por debajo de los iconos y barra de jefe separada de los avisos
	var btn: Button = badge.get_parent() as Button
	hud.toggle_map()
	_check.call(hud.minimap_overlay.position.y >= btn.global_position.y + btn.size.y, "HUD: el mapa no pisa los iconos")
	hud.toggle_map()
	bus.emit_signal("boss_spawned", "Coloso", "", 100.0, 100.0)
	bus.emit_signal("boss_hp_changed", 40.0, 100.0)
	await tree.process_frame
	var boss: Control = hud.get("_boss_container")
	_check.call(boss.visible and is_equal_approx(float((hud.get("_boss_bar") as Control).get("ratio")), 0.4), "HUD: barra de jefe")
	_check.call((hud.get("_toast_box") as Control).position.y >= boss.position.y + float(UiArt.BOSS_SIZE.y), "HUD: los avisos no pisan al jefe")

	bus.emit_signal("player_vitals_changed", 50.0, 200.0, 30.0, 60.0, 25.0)
	_check.call((hud.get("_hp_label") as Label).text == "50/200" and (hud.get("_shield_label") as Label).visible, "HUD: vida y escudo legibles")
	hud.call("_open_panel", hud.character_panel)
	await tree.process_frame
	var story_screen := Rect2(0.0, 0.0, 640.0, 360.0)
	var story_rect := Rect2(hud.character_panel.position, hud.character_panel.size)
	_check.call(story_screen.encloses(story_rect), "Personaje: historia dentro de 640x360")
	hud.call("_open_origin_story")
	await tree.process_frame
	var editor: OriginStoryPanel = hud.origin_story_panel
	_check.call(editor.visible and hud.character_panel.visible, "Historia: modal sobre personaje")
	_check.call(story_screen.encloses(editor.get_global_rect()), "Historia: editor dentro de 640x360")
	editor._edit.grab_focus()
	for pair: Array in [[KEY_C, 99], [KEY_I, 105], [KEY_K, 107], [KEY_E, 101], [KEY_W, 119], [KEY_A, 97], [KEY_S, 115], [KEY_D, 100], [KEY_SPACE, 32], [KEY_M, 109]]:
		_key(tree, pair[0], pair[1])
	_check.call(editor._edit.text.contains("cikewasd m"), "Historia: teclas reales llegan al editor (%s)" % editor._edit.text)
	_check.call(not hud.inventory_panel.visible and not hud.skill_tree_panel.visible, "Historia: letras no abren otros paneles")
	_press(tree, "pause")
	_check.call(not editor.visible and hud.character_panel.visible and not tree.paused, "Historia: Esc cierra solo el editor")
	hud.call("_open_origin_story")
	await tree.process_frame
	var save_button: Button
	for candidate: Node in editor.find_children("*", "Button", true, false):
		if (candidate as Button).text == "Guardar":
			save_button = candidate as Button
	editor._edit.text = "Historia editada"
	await _click(tree, save_button)
	_check.call(not editor.visible and gs.origin_story == "Historia editada", "Historia: clic real en Guardar")
	var has_cancel: bool = false
	var cancel_button: Button
	for candidate: Node in editor.find_children("*", "Button", true, false):
		has_cancel = has_cancel or (candidate as Button).text == "Cancelar"
		if (candidate as Button).text == "Cancelar":
			cancel_button = candidate as Button
	_check.call(has_cancel, "Historia: botón Cancelar disponible")
	var before_cancel: String = gs.origin_story
	hud.call("_open_origin_story")
	await tree.process_frame
	_check.call(editor.visible and tree.paused, "Historia: el juego espera mientras se escribe")
	editor._edit.text = "descartar"
	await _click(tree, cancel_button)
	_check.call(not tree.paused, "Historia: al cerrar sigue el juego")
	_check.call(not editor.visible and gs.origin_story == before_cancel and hud.character_panel.visible, "Historia: clic real en Cancelar conserva el personaje")
	# Texto lleno: escribir en medio no se come el final, y pegar solo mete lo que cabe
	editor.open("a".repeat(300) + "\n" + "z".repeat(299))
	await tree.process_frame
	editor._edit.set_caret_line(0)
	editor._edit.set_caret_column(100)
	editor._edit.insert_text_at_caret("ñu")
	await tree.process_frame
	_check.call(editor._edit.text == "a".repeat(300) + "\n" + "z".repeat(299), "Historia: llena, no borra lo ya escrito")
	_check.call(editor._edit.get_caret_line() == 0 and editor._edit.get_caret_column() == 100, "Historia: llena, el cursor no salta")
	editor.open("hola")
	editor._edit.insert_text_at_caret("é".repeat(900))
	await tree.process_frame
	_check.call(editor._edit.text == "hola" + "é".repeat(596) and editor._counter.text == "600/600", "Historia: pegar de más se recorta (%s)" % editor._counter.text)
	editor._edit.grab_focus()
	_key(tree, KEY_TAB)
	_check.call(tree.root.gui_get_focus_owner() is Button and (tree.root.gui_get_focus_owner() as Button).text == "Guardar", "Historia: Tab llega a Guardar")
	editor.close()
	gs.origin_story = "Larga historia de muchas palabras.\n".repeat(17)
	hud.character_panel.refresh()
	await tree.process_frame
	await tree.process_frame
	_check.call(story_screen.encloses(hud.character_panel.get_global_rect()) and hud.character_panel.size.y <= 300.0, "Personaje: una historia larga no estira la hoja (%s)" % hud.character_panel.size)
	hud.free()
	tree.paused = false


# El panel de habilidades no se mueve ni un píxel al pasar de un nodo a otro, diga lo que diga.
func _test_skill_tree_still(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 77)
	var hud := HUD.new()
	tree.root.add_child(hud)
	await tree.process_frame
	hud.toggle_skill_tree()
	var p: SkillTreePanel = hud.skill_tree_panel
	await tree.process_frame
	await tree.process_frame
	var parts: Array[Control] = [p, p._graph_canvas, p._tabs_row, p._detail_icon_frame, p._detail_name, p._detail_rank_label, p._detail_scroll, p._detail_req_label, p._invest_btn, p._slot_hint, p._respec_btn]
	parts.append_array(p._slot_cells)
	var rects := func() -> Array: return parts.map(func(c: Control) -> Rect2: return c.get_global_rect())
	var home: Array = rects.call()
	var state: SkillTreeState = gs.get("skill_tree")
	var moved: String = ""
	var graph_out: String = ""
	var look := func(node: SkillNodeDefinition, what: String) -> void:
		p._select(node.id)
		for i: int in range(2):
			await tree.process_frame
		var now: Array = rects.call()
		for i: int in range(parts.size()):
			if now[i] != home[i]:
				moved = "%s (%s) pieza %d: %s -> %s" % [node.id, what, i, home[i], now[i]]
	for def: SkillTreeDefinition in SkillTreeDatabase.get_all_trees():
		p._selected_tree_id = def.id
		p._selected_node_id = def.nodes[0].id
		p.refresh()
		for node: SkillNodeDefinition in def.nodes:
			for rank: int in range(node.max_rank + 1):
				state.ranks[node.id] = rank
				await look.call(node, "rango %d" % rank)
			state.ranks.erase(node.id)
			var cell: Rect2 = (p._node_widgets[node.id] as Control).get_global_rect()
			if not p._graph_canvas.get_global_rect().encloses(cell):
				graph_out = node.id
	# Lo peor de cada casa: sin texto, y con todo larguísimo.
	var odd: SkillNodeDefinition = SkillTreeDatabase.get_tree(p._selected_tree_id).nodes[0]
	var keep: Array = [odd.display_name, odd.description, odd.mastery_text, odd.required_tree_points]
	for text: String in ["", "Palabra larguísima que no acaba nunca. ".repeat(20)]:
		odd.display_name = text.left(90)
		odd.description = text
		odd.mastery_text = text
		odd.required_tree_points = 99
		for rank: int in [0, odd.max_rank]:
			state.ranks[odd.id] = rank
			await look.call(odd, "texto de %d letras" % text.length())
	odd.display_name = keep[0]
	odd.description = keep[1]
	odd.mastery_text = keep[2]
	odd.required_tree_points = keep[3]
	_check.call(moved == "", "Habilidades: nada se mueve al cambiar de nodo (%s)" % moved)
	_check.call(graph_out == "" and home.all(func(r: Rect2) -> bool: return Rect2(0.0, 0.0, 640.0, 360.0).encloses(r)), "Habilidades: todo dentro de la ventana (%s)" % graph_out)
	hud.free()

	# Cualquier conexión entre celdas, con la rejilla llena, rodea a los nodos que no une.
	var taken: Dictionary = {}
	for tier: int in range(SkillTreePanel.TIERS):
		for col: int in range(SkillTreePanel.COLS):
			taken[Vector2i(tier, col)] = true
	var crossed: String = ""
	for from: Vector2i in taken:
		for to: Vector2i in taken:
			if to.x < from.x or to == from:
				continue
			var path: PackedVector2Array = SkillTreePanel.route(from, to, taken)
			for i: int in range(path.size() - 1):
				var bit := Rect2(path[i], Vector2.ZERO).expand(path[i + 1]).grow(0.5)
				for cell: Vector2i in taken:
					if cell != from and cell != to and bit.intersects(Rect2(SkillTreePanel.cell_pos(cell.x, cell.y), Vector2.ONE * SkillTreePanel.NODE_SIZE)):
						crossed = "%s -> %s pisa %s" % [from, to, cell]
	_check.call(crossed == "", "Habilidades: las conexiones no pisan otros nodos (%s)" % crossed)


# La tienda tampoco se mueve, con la ficha corta ni con la larga (Alt).
func _test_shop_still(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 78)
	(gs.get("defeated_bosses") as Dictionary)["prueba"] = true
	var inv: Inventory = gs.get("inventory")
	var n: int = 4
	for d: ItemData in ItemDatabase.get_equippable_pool():
		if n < Inventory.CAPACITY and d.id.length() % 3 == 0:
			inv.set_item(n, LootGenerator.create_instance(d.id, GameEnums.ItemRarity.UNIQUE, 5))
			n += 1
	var hud := HUD.new()
	tree.root.add_child(hud)
	await tree.process_frame
	hud.call("_open_panel", hud.shop_panel)
	var shop: ShopPanel = hud.shop_panel
	await tree.process_frame
	await tree.process_frame
	var home: Array[Rect2] = [shop.get_global_rect(), shop._action_btn.get_global_rect()]
	var moved: String = ""
	for tab: int in range(3):
		shop.set_tab(tab)
		for step: int in range(n if tab == 1 else 18):
			match tab:
				0:
					shop._buy_cursor = step
				1:
					shop._sell_slot = step
				2:
					shop._bizarre_idx = step % 5
			for detail: bool in [false, true]:
				if detail:
					Input.action_press(ItemCard.DETAIL_ACTION)
				shop.refresh()
				await tree.process_frame
				await tree.process_frame
				Input.action_release(ItemCard.DETAIL_ACTION)
				if shop.get_global_rect() != home[0] or shop._action_btn.get_global_rect() != home[1]:
					moved = "pestaña %d, pieza %d, detalle %s: %s %s" % [tab, step, detail, shop.get_global_rect(), shop._action_btn.get_global_rect()]
	_check.call(moved == "", "Tienda: ni la ventana ni el botón se mueven (%s)" % moved)
	hud.free()
	(gs.get("defeated_bosses") as Dictionary).erase("prueba")
