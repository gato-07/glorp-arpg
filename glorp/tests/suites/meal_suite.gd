extends RefCounted
## Pruebas de la cocina de Moraga: coherencia del catálogo, bloqueo por nivel, orden indiferente,
## cook/eat sin acumular, tamaño y flujo de MealPanel, teclado, subida de nivel y aviso toast.

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	var gs: Node = tree.root.get_node("GameState")
	_test_catalog_coherence()
	_test_level_locking_and_order()
	_test_cook_and_eat_buffs(gs)
	_test_level_up_unlock_toast(gs)
	await _test_panel_sizes_and_flow(gs)
	await _test_panel_keyboard_and_blocking(gs)
	await _test_panel_live_level_up(gs)
	gs.call("start_new_run", 777)


func _statblock_fields() -> Dictionary:
	var sb := StatBlock.new()
	var fields: Dictionary = {}
	for p: Dictionary in sb.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			fields[str(p["name"])] = true
	return fields


func _test_catalog_coherence() -> void:
	var fields: Dictionary = _statblock_fields()
	var all_ids: Dictionary = {}
	var ing_ids: Dictionary = {}

	_check.call(MealCatalog.INGREDIENTS.size() == 17, "Catálogo tiene 17 ingredientes (%d)" % MealCatalog.INGREDIENTS.size())
	_check.call(MealCatalog.RECIPES.size() == 17, "Catálogo tiene 17 recetas (%d)" % MealCatalog.RECIPES.size())

	for ing: Dictionary in MealCatalog.INGREDIENTS:
		var id: String = str(ing["id"])
		_check.call(not all_ids.has(id), "Ingrediente con id único: %s" % id)
		all_ids[id] = true
		ing_ids[id] = true
		_check.call(int(ing["level"]) >= 1, "Ingrediente %s tiene nivel >= 1" % id)
		for key: String in (ing["bonuses"] as Dictionary):
			_check.call(fields.has(key), "Ingrediente %s usa campo StatBlock válido: %s" % [id, key])
		for key: String in (ing["per_level"] as Dictionary):
			_check.call(fields.has(key), "Ingrediente %s per_level válido: %s" % [id, key])
		var ico: Texture2D = PixelArtFactory.get_item_icon(id)
		_check.call(ico != null and ico.get_width() == 24 and ico.get_height() == 24, "Icono de %s es 24x24" % id)

	var combo_keys: Dictionary = {}
	for rec: Dictionary in MealCatalog.RECIPES:
		var rid: String = str(rec["id"])
		_check.call(not all_ids.has(rid), "Receta con id único: %s" % rid)
		all_ids[rid] = true
		var uses: Array = rec["uses"] as Array
		_check.call(uses.size() >= 1 and uses.size() <= MealCatalog.MAX_PICK, "Receta %s usa 1..%d ingredientes" % [rid, MealCatalog.MAX_PICK])
		var sorted: Array[String] = []
		var seen_u: Dictionary = {}
		for u: String in uses:
			_check.call(ing_ids.has(u), "Receta %s referencia ingrediente real: %s" % [rid, u])
			_check.call(not seen_u.has(u), "Receta %s no repite ingrediente: %s" % [rid, u])
			seen_u[u] = true
			sorted.append(u)
		sorted.sort()
		var combo_key: String = "|".join(sorted)
		_check.call(not combo_keys.has(combo_key), "Receta %s tiene combinación única (%s)" % [rid, combo_key])
		combo_keys[combo_key] = true
		for key: String in (rec["bonuses"] as Dictionary):
			_check.call(fields.has(key), "Receta %s usa campo StatBlock válido: %s" % [rid, key])
		for key: String in (rec["per_level"] as Dictionary):
			_check.call(fields.has(key), "Receta %s per_level válido: %s" % [rid, key])
		var ico: Texture2D = PixelArtFactory.get_item_icon(rid)
		_check.call(ico != null and ico.get_width() == 32 and ico.get_height() == 32, "Icono de %s es 32x32" % rid)

	var house_ico: Texture2D = PixelArtFactory.get_item_icon(MealCatalog.HOUSE_DISH)
	_check.call(house_ico != null and house_ico.get_width() == 32 and house_ico.get_height() == 32, "Icono de dish_house es 32x32")

	# Algo nuevo en cada tramo de nivel (1, 2..5, 6..10, 11..15, 16..20)
	_check.call(MealCatalog.unlocked_between(0, 1).size() >= 1, "Tramo nivel 1 tiene ingredientes iniciales")
	for span: Vector2i in [Vector2i(1, 5), Vector2i(5, 10), Vector2i(10, 15), Vector2i(15, 20)]:
		_check.call(not MealCatalog.unlocked_between(span.x, span.y).is_empty(), "Tramo %d..%d desbloquea ingredientes nuevos" % [span.x + 1, span.y])


func _test_level_locking_and_order() -> void:
	_check.call(MealCatalog.is_unlocked("ing_meat", 1), "ing_meat disponible a nivel 1")
	_check.call(not MealCatalog.is_unlocked("ing_fish", 2), "ing_fish bloqueado a nivel 2")
	_check.call(MealCatalog.is_unlocked("ing_fish", 3), "ing_fish disponible a nivel 3")
	_check.call(not MealCatalog.is_unlocked("ing_glorp", 17), "ing_glorp bloqueado a nivel 17")
	_check.call(MealCatalog.is_unlocked("ing_glorp", 18), "ing_glorp disponible a nivel 18")

	var feast: Dictionary = MealCatalog.get_recipe("dish_feast")
	_check.call(MealCatalog.recipe_level(feast) == 18, "Banquete Viscoso exige nivel 18")
	_check.call(MealCatalog.why_not(feast["uses"], 17) != "", "why_not rechaza Banquete Viscoso en nivel 17")
	_check.call(MealCatalog.cook(feast["uses"], 17).is_empty(), "cook rechaza receta bloqueada")

	# Orden indiferente en find_recipe y cook
	var a: Dictionary = MealCatalog.cook(["ing_meat", "ing_root", "ing_herb"], 10)
	var b: Dictionary = MealCatalog.cook(["ing_herb", "ing_meat", "ing_root"], 10)
	_check.call(not a.is_empty() and a["id"] == "dish_skewer" and bool(a["is_recipe"]), "Brocheta reconocida en orden original")
	_check.call(b["id"] == a["id"] and (b["bonuses"] as StatBlock).to_dict() == (a["bonuses"] as StatBlock).to_dict(), "Orden de ingredientes es indiferente")

	# Mezcla fuera de la carta -> Plato de la Casa
	var house: Dictionary = MealCatalog.cook(["ing_meat", "ing_herb"], 1)
	_check.call(not house.is_empty() and house["id"] == MealCatalog.HOUSE_DISH and not bool(house["is_recipe"]), "Combinación fuera de carta produce Plato de la Casa")

	# Escala por nivel
	var stew_1: Dictionary = MealCatalog.cook(["ing_meat", "ing_mushroom"], 1)
	var stew_10: Dictionary = MealCatalog.cook(["ing_meat", "ing_mushroom"], 10)
	_check.call((stew_10["bonuses"] as StatBlock).flat_hp > (stew_1["bonuses"] as StatBlock).flat_hp, "Los bonos con per_level crecen con el nivel")


func _test_cook_and_eat_buffs(gs: Node) -> void:
	gs.call("start_new_run", 7701)
	gs.set("level", 10)
	gs.call("recompute_stats", false)

	var base_hp: float = float(gs.get("computed_stats").get("max_hp"))
	var base_mana: float = float(gs.get("computed_stats").get("max_mana"))

	# Comida de bolsillo independiente ("food")
	var pocket := StatBlock.new()
	pocket.flat_armor = 10.0
	gs.get("buffs").call("add", "food", pocket, 60.0, "Ración", "potion_hp")

	var stew: Dictionary = MealCatalog.cook(["ing_meat", "ing_mushroom"], 10)
	gs.set("current_hp", 10.0)
	MealCatalog.eat(stew)
	var hp_after_stew: float = float(gs.get("computed_stats").get("max_hp"))
	_check.call(hp_after_stew > base_hp, "eat(stew) aumenta vida máxima")
	_check.call(is_equal_approx(float(gs.get("current_hp")), hp_after_stew), "eat() deja al héroe con la vida llena")

	# Comer otro plato sustituye al anterior sin acumular ni borrar "food"
	var soup: Dictionary = MealCatalog.cook(["ing_root", "ing_herb"], 10)
	MealCatalog.eat(soup)
	var hp_after_soup: float = float(gs.get("computed_stats").get("max_hp"))
	var mana_after_soup: float = float(gs.get("computed_stats").get("max_mana"))
	_check.call(is_equal_approx(hp_after_soup, base_hp), "Segundo plato sustituye al primero sin acumular vida")
	_check.call(mana_after_soup > base_mana, "Segundo plato aplica sus propios bonos de maná")

	var active: Array[Dictionary] = gs.get("buffs").call("get_active")
	var meal_count: int = 0
	var has_food: bool = false
	for b: Dictionary in active:
		if str(b["id"]) == MealCatalog.BUFF_ID:
			meal_count += 1
			_check.call(str(b["name"]) == "Sopa sin Preguntas", "El buff activo lleva el nombre del nuevo plato")
		elif str(b["id"]) == "food":
			has_food = true
	_check.call(meal_count == 1 and has_food, "Solo hay una comida de Moraga activa y convive con food")


func _test_level_up_unlock_toast(gs: Node) -> void:
	gs.call("start_new_run", 7702)
	var bus: Node = _tree.root.get_node("EventBus")
	var toasts: Array[String] = []
	var listener := func(txt: String, _col: Color) -> void:
		if txt.begins_with("Moraga tiene género nuevo:"):
			toasts.append(txt)
	bus.connect("toast_message", listener)

	# Subir de nivel 1 a 2: no se desbloquea ningún ingrediente
	var xp_1_to_2: int = int(gs.get("xp_to_next"))
	gs.call("gain_xp", xp_1_to_2)
	_check.call(int(gs.get("level")) == 2 and toasts.is_empty(), "Subir a nivel 2 sin género nuevo no emite aviso de Moraga")

	# Subir de nivel 2 a 3: se desbloquea Pez de Charco Alto
	var xp_2_to_3: int = int(gs.get("xp_to_next"))
	gs.call("gain_xp", xp_2_to_3)
	_check.call(int(gs.get("level")) == 3 and toasts.size() == 1 and toasts[0].contains("Pez de Charco Alto"), "Subir a nivel 3 avisa de Pez de Charco Alto (%s)" % str(toasts))

	# Subir varios niveles de golpe (3 -> 7): una sola vez por subida con los nuevos
	toasts.clear()
	gs.call("gain_xp", 20000)
	_check.call(int(gs.get("level")) >= 7 and toasts.size() == 1, "Subida múltiple emite un único aviso de Moraga (%d)" % toasts.size())

	bus.disconnect("toast_message", listener)


func _all_labels(node: Node, out: Array[Label]) -> Array[Label]:
	if node is Label:
		out.append(node as Label)
	for c: Node in node.get_children():
		_all_labels(c, out)
	return out


func _test_panel_sizes_and_flow(gs: Node) -> void:
	gs.call("start_new_run", 7703)
	var panel := MealPanel.new()
	_tree.root.add_child(panel)
	await _tree.process_frame

	# Al hacerse visible se refresca y vacía la selección
	panel.visible = true
	panel.reset_size()
	await _tree.process_frame
	panel.reset_size()
	_check.call(panel.get_picked().is_empty(), "Al abrirse el panel vacía la selección")
	_check.call((panel.get("_order_btn") as Button).disabled, "Pedir está desactivado sin ingredientes")
	_check.call(panel.size.x <= MealPanel.PANEL_SIZE.x + 1.0 and panel.size.y <= MealPanel.PANEL_SIZE.y + 1.0, "Panel Nv.1 vacío cabe en 548x266 (%s)" % str(panel.size))

	# No se puede elegir ingrediente bloqueado ni receta bloqueada
	_check.call(not panel.toggle_ingredient("ing_glorp"), "No se puede añadir ingrediente bloqueado en Nv.1")
	_check.call(not panel.select_recipe("dish_feast"), "No se puede elegir receta bloqueada en Nv.1")
	_check.call(panel.get_picked().is_empty() and (panel.get("_order_btn") as Button).disabled, "Lo bloqueado mantiene la mesa vacía")

	# Al inspeccionar una receta bloqueada, NO revela sus ingredientes bloqueados
	panel.call("_on_hover_enter", MealPanel.InspectKind.RECIPE, MealCatalog.RECIPES.size() - 1)
	await _tree.process_frame
	var leaked_ing: bool = false
	for lbl: Label in _all_labels(panel, []):
		if lbl.is_visible_in_tree() and (lbl.text.contains("Bolita de Glorp") or lbl.text.contains("Queso con Historial")):
			leaked_ing = true
	_check.call(not leaked_ing, "Receta bloqueada no revela ingredientes que aún no se tienen")

	# Comprobar tamaño en nivel 1, 10 y 20 con vacío, casa, receta, Banquete Viscoso y aviso de comida activa
	var feast_dish: Dictionary = MealCatalog.cook(["ing_glorp", "ing_meat", "ing_cheese"], 20)
	MealCatalog.eat(feast_dish)

	for state: Dictionary in [
		{"lvl": 1, "picks": []},
		{"lvl": 1, "picks": ["ing_meat", "ing_herb"]},
		{"lvl": 1, "picks": ["ing_meat", "ing_mushroom"]},
		{"lvl": 10, "picks": ["ing_noodles", "ing_egg", "ing_chili"]},
		{"lvl": 20, "picks": ["ing_glorp", "ing_meat", "ing_cheese"]},
	]:
		gs.set("level", int(state["lvl"]))
		panel.clear_selection()
		for pid: String in (state["picks"] as Array):
			panel.toggle_ingredient(pid)
		panel.refresh()
		await _tree.process_frame
		_check.call(
			panel.size.x <= MealPanel.PANEL_SIZE.x + 1.0 and panel.size.y <= MealPanel.PANEL_SIZE.y + 1.0,
			"Tamaño estable en Nv.%d con %s (%s)" % [int(state["lvl"]), str(state["picks"]), str(panel.size)]
		)
	_check.call((panel.get("_replace_bar") as Control).visible, "Con comida activa muestra aviso de sustitución")

	# Pedir emite `ordered` UNA vez con el plato correcto y NO emite `closed`
	var ordered_dishes: Array[Dictionary] = []
	var closed_hits: Array[int] = [0]
	panel.ordered.connect(func(d: Dictionary) -> void: ordered_dishes.append(d))
	panel.closed.connect(func() -> void: closed_hits[0] += 1)

	gs.set("level", 20)
	gs.set("shards", 500) # la carta ya no es gratis
	panel.visible = true
	await _tree.process_frame
	_check.call(panel.select_recipe("dish_feast"), "En Nv.20 se puede elegir Banquete Viscoso")
	(panel.get("_order_btn") as Button).emit_signal("pressed")
	(panel.get("_order_btn") as Button).emit_signal("pressed")
	await _tree.process_frame
	_check.call(ordered_dishes.size() == 1 and str(ordered_dishes[0]["id"]) == "dish_feast", "Pedir emite ordered una sola vez con el plato correcto")
	_check.call(not panel.visible and closed_hits[0] == 0, "Pedir cierra el panel sin emitir closed")

	# Cerrar sin pedir emite `closed` una sola vez
	panel.visible = true
	await _tree.process_frame
	_check.call(panel.get_picked().is_empty(), "Reabrir vacía la selección anterior")
	panel.close_panel()
	panel.close_panel()
	_check.call(not panel.visible and closed_hits[0] == 1, "close_panel emite closed una sola vez")

	panel.free()
	await _tree.process_frame


func _send_key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		_tree.root.push_input(ev)
		await _tree.process_frame


func _test_panel_keyboard_and_blocking(gs: Node) -> void:
	gs.call("start_new_run", 7704)
	var sound: Node = _tree.root.get_node("SoundManager")
	var was_muted: bool = bool(sound.get("muted"))

	var hud := HUD.new()
	_tree.root.add_child(hud)
	var panel := MealPanel.new()
	_tree.root.add_child(panel)
	await _tree.process_frame

	var ordered_dishes: Array[Dictionary] = []
	var closed_hits: Array[int] = [0]
	panel.ordered.connect(func(d: Dictionary) -> void: ordered_dishes.append(d))
	panel.closed.connect(func() -> void: closed_hits[0] += 1)

	panel.visible = true
	await _tree.process_frame

	# Teclas del juego (I, C, T) no llegan al HUD mientras MealPanel está abierto
	await _send_key(KEY_I)
	await _send_key(KEY_C)
	await _send_key(KEY_T)
	_check.call(not hud.inventory_panel.visible and not hud.character_panel.visible and not hud.skill_tree_panel.visible, "Teclas I/C/T no llegan al juego con MealPanel abierto")

	# Tecla M (silenciar) SÍ pasa
	await _send_key(KEY_M)
	_check.call(bool(sound.get("muted")) != was_muted, "Tecla M de silenciar pasa al HUD con MealPanel abierto")
	await _send_key(KEY_M)

	# Elegir primer ingrediente con E, mover a la derecha con D/flecha y elegir segundo con Espacio
	await _send_key(KEY_E)
	await _send_key(KEY_RIGHT)
	await _send_key(KEY_SPACE)
	_check.call(panel.get_picked() == ["ing_meat", "ing_mushroom"], "Teclado selecciona ingredientes con flechas, E y Espacio (%s)" % str(panel.get_picked()))

	# Navegar hasta Pedir (despensa de 6 columnas): col 1 -> 2 -> 3 -> 4 -> 5 -> SLOTS[0] -> ACTIONS[0] (Vaciar) -> ACTIONS[1] (Pedir)
	await _send_key(KEY_D)
	await _send_key(KEY_D)
	await _send_key(KEY_D)
	await _send_key(KEY_D)
	await _send_key(KEY_D)
	await _send_key(KEY_S)
	await _send_key(KEY_D)
	await _send_key(KEY_ENTER)
	_check.call(ordered_dishes.size() == 1 and str(ordered_dishes[0]["id"]) == "dish_stew", "Navegación por teclado llega a Pedir y pide Guiso Reglamentario")

	# Reabrir y cerrar con Escape
	panel.visible = true
	await _tree.process_frame
	await _send_key(KEY_ESCAPE)
	_check.call(not panel.visible and closed_hits[0] == 1 and not _tree.paused, "Escape cierra MealPanel sin pausar")

	if bool(sound.get("muted")) != was_muted:
		sound.call("toggle_mute")
	panel.free()
	hud.free()
	await _tree.process_frame


func _test_panel_live_level_up(gs: Node) -> void:
	gs.call("start_new_run", 7705)
	var panel := MealPanel.new()
	_tree.root.add_child(panel)
	panel.visible = true
	await _tree.process_frame

	panel.toggle_ingredient("ing_meat")
	_check.call(panel.get_picked() == ["ing_meat"], "Selección previa antes de subir de nivel")
	var label_before: String = (panel.get("_level_label") as Label).text

	# Subir a nivel 3 con el panel abierto (1->2: 500 XP, 2->3: 1414 XP)
	gs.call("gain_xp", 2000)
	await _tree.process_frame
	_check.call(int(gs.get("level")) >= 3, "Jugador sube a nivel >= 3 con panel abierto")
	_check.call(panel.get_picked() == ["ing_meat"], "Subir de nivel con panel abierto conserva la selección válida")
	_check.call((panel.get("_level_label") as Label).text != label_before, "Subir de nivel refresca el panel en vivo")
	_check.call(panel.toggle_ingredient("ing_fish"), "El ingrediente recién desbloqueado ya se puede elegir sin reabrir")

	panel.free()
	await _tree.process_frame
