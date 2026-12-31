extends RefCounted
## Pruebas de recuadros de efectos activos (_BuffStrip + BuffTooltip) y barra de XP en el HUD.

const SCREEN := Rect2(0.0, 0.0, 640.0, 360.0)

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	await _test_all_game_buffs_and_fallbacks()
	await _test_hover_live_time_and_overflow()
	await _test_xp_bar_live_levelup_and_bonus()
	await _test_panels_pause_and_gamepad()
	await _test_click_passthrough_in_world()
	GameState.start_new_run(42)


func _move_mouse(hud: HUD, hud_pos: Vector2) -> void:
	var root: Control = hud.get("_root") as Control
	var vp_pos: Vector2 = root.get_global_transform_with_canvas() * hud_pos
	var ev := InputEventMouseMotion.new()
	ev.position = vp_pos
	ev.global_position = vp_pos
	ev.relative = Vector2(2.0, 0.0)
	_tree.root.push_input(ev, true)
	await _tree.process_frame
	await _tree.process_frame


func _click_left(hud: HUD, hud_pos: Vector2, pressed: bool) -> void:
	var root: Control = hud.get("_root") as Control
	var vp_pos: Vector2 = root.get_global_transform_with_canvas() * hud_pos
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = vp_pos
	ev.global_position = vp_pos
	ev.pressed = pressed
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_tree.root.push_input(ev, true)


func _make_hud() -> HUD:
	GameState.start_new_run(1313)
	var hud := HUD.new()
	_tree.root.add_child(hud)
	return hud


func _test_all_game_buffs_and_fallbacks() -> void:
	GameState.start_new_run(1301)
	var missing_consumables: Array[String] = []
	for row: Array in ItemCatalogExtra.CONSUMABLES:
		var eff: String = str(row[3])
		if eff != "buff" and eff != "bizarre_warranty":
			continue
		var item_id: String = str(row[0])
		GameState.buffs = BuffState.new()
		var inst: ItemInstance = LootGenerator.create_instance(item_id, GameEnums.ItemRarity.COMMON, 1)
		ConsumableEffects.apply(inst)
		var active: Array[Dictionary] = GameState.buffs.get_active()
		if active.is_empty():
			missing_consumables.append(item_id + ":sin_efecto")
			continue
		var entry: Dictionary = active[0]
		var title: String = BuffTooltip.title_of(entry)
		var lines: Array[String] = BuffTooltip.describe_lines(entry)
		var expected_lines: Array[String] = (entry["bonuses"] as StatBlock).get_summary_lines()
		if title == "" or title == str(entry["id"]) or lines.is_empty() or lines != expected_lines:
			missing_consumables.append(item_id)
	_check.call(missing_consumables.is_empty(), "Consumibles con efecto: todos muestran nombre y bonos de StatBlock (%s)" % [missing_consumables])

	# Comidas de Moraga (incluidos platos de XP y Plato de la Casa)
	GameState.level = 18
	var meal_bad: Array[String] = []
	for ids: Array in [["ing_sunflower", "ing_teriyaki"], ["ing_beans", "ing_herb"], ["ing_glorp", "ing_meat", "ing_cheese"], ["ing_meat"]]:
		GameState.buffs = BuffState.new()
		var dish: Dictionary = MealCatalog.cook(ids, GameState.level)
		MealCatalog.eat(dish)
		var entry: Dictionary = GameState.buffs.get_active()[0]
		var title: String = BuffTooltip.title_of(entry)
		var lines: Array[String] = BuffTooltip.describe_lines(entry)
		var expected: Array[String] = (dish["bonuses"] as StatBlock).get_summary_lines()
		if title != str(dish["name"]) or lines != expected or lines.is_empty():
			meal_bad.append(str(dish["id"]))
	_check.call(meal_bad.is_empty(), "Comidas de Moraga: nombre y bonos exactos (%s)" % [meal_bad])
	# Verifica explícitamente +22% Ganancia de XP del Girasol Empanizado Frito
	GameState.buffs = BuffState.new()
	MealCatalog.eat(MealCatalog.cook(["ing_sunflower", "ing_teriyaki"], 5))
	var sf_lines: Array[String] = BuffTooltip.describe_lines(GameState.buffs.get_active()[0])
	_check.call(sf_lines.any(func(l: String) -> bool: return l.contains("+22%") and l.contains("XP")), "Girasol Empanizado Frito muestra +22%% Ganancia de XP (%s)" % [sf_lines])

	# Pacto de Bibb (bono negativo)
	GameState.buffs = BuffState.new()
	var penalty := StatBlock.new()
	penalty.flat_hp = -35.0
	GameState.buffs.add(BizarreMarket.PACT_BUFF_ID, penalty, BizarreMarket.PACT_DURATION, "Pacto de Bibb", "skull_candle")
	var pact_entry: Dictionary = GameState.buffs.get_active()[0]
	var pact_lines: Array[String] = BuffTooltip.describe_lines(pact_entry)
	_check.call(BuffTooltip.title_of(pact_entry) == "Pacto de Bibb" and pact_lines == ["-35 Vida"], "Pacto de Bibb muestra nombre y penalización (%s)" % [pact_lines])

	# Todos los santuarios e Ídolo de PoiCatalog
	var shrine_bad: Array[String] = []
	for variant: String in PoiCatalog.SHRINES:
		GameState.buffs = BuffState.new()
		var s: Dictionary = PoiCatalog.SHRINES[variant]
		var sb := StatBlock.new()
		for k: String in s["bonuses"]:
			sb.set(k, s["bonuses"][k])
		GameState.buffs.add("poi_shrine", sb, PoiCatalog.SHRINE_TIME, str(s["name"]), str(s["icon"]))
		var e: Dictionary = GameState.buffs.get_active()[0]
		if BuffTooltip.title_of(e) != str(s["name"]) or BuffTooltip.describe_lines(e) != sb.get_summary_lines():
			shrine_bad.append(variant)
	_check.call(shrine_bad.is_empty(), "Santuarios e Ídolo: todos muestran nombre y bonos reales (%s)" % [shrine_bad])

	# Campana del Gozo (BuffState.mark: bonuses == null, value > 0)
	GameState.buffs = BuffState.new()
	GameState.buffs.mark(DawnBell.BUFF_ID, 0.15, DawnBell.BUFF_TIME, "Campana del Gozo", "skill_cleric_bell")
	var bell_entry: Dictionary = GameState.buffs.get_active()[0]
	var bell_lines: Array[String] = BuffTooltip.describe_lines(bell_entry)
	_check.call(bell_entry["bonuses"] == null and BuffTooltip.title_of(bell_entry) == "Campana del Gozo" and bell_lines == ["+15% Daño Blanco"], "Campana del Gozo (mark sin StatBlock) describe su bono real (%s)" % [bell_lines])

	# Defensivos: bono nulo, StatBlock vacío, sin nombre visible (no enseña id interno)
	GameState.buffs = BuffState.new()
	GameState.buffs.add("efecto_interno_x", null, 15.0, "", "default")
	var null_entry: Dictionary = GameState.buffs.get_active()[0]
	var null_title: String = BuffTooltip.title_of(null_entry)
	var null_lines: Array[String] = BuffTooltip.describe_lines(null_entry)
	_check.call(null_title != "" and null_title != "efecto_interno_x" and not null_lines.is_empty(), "Efecto con bonuses null y sin nombre: ni vacío ni id interno (%s / %s)" % [null_title, null_lines])

	GameState.buffs = BuffState.new()
	GameState.buffs.add("vacio_interno", StatBlock.new(), 12.0, "Prueba Vacía", "default")
	var empty_lines: Array[String] = BuffTooltip.describe_lines(GameState.buffs.get_active()[0])
	_check.call(not empty_lines.is_empty(), "Efecto con StatBlock vacío sigue mostrando descripción (%s)" % [empty_lines])

	GameState.buffs = BuffState.new()
	GameState.buffs.mark("marca_externa", 0.20, 8.0, "Marca de Prueba", "default")
	var mark_lines: Array[String] = BuffTooltip.describe_lines(GameState.buffs.get_active()[0])
	_check.call(not mark_lines.is_empty() and mark_lines[0].contains("+20%"), "Marca genérica con value muestra su porcentaje (%s)" % [mark_lines])
	await _tree.process_frame


func _test_hover_live_time_and_overflow() -> void:
	var hud: HUD = _make_hud()
	await _tree.process_frame
	await _tree.process_frame

	var sb := StatBlock.new()
	sb.flat_hp = 20.0
	sb.attack_speed_bonus = 0.10
	GameState.buffs.add("fury", sb, 10.0, "Elixir de Furia", "elixir_fury")
	GameState.buffs.mark(DawnBell.BUFF_ID, 0.12, 6.0, "Campana del Gozo", "skill_cleric_bell")
	await _tree.process_frame

	var strip: Control = hud.get("_buff_strip") as Control
	var tip: BuffTooltip = hud.get("_buff_tooltip") as BuffTooltip
	var cell0_center: Vector2 = strip.global_position + (strip.call("cell_rect", 0) as Rect2).get_center()
	var cell1_center: Vector2 = strip.global_position + (strip.call("cell_rect", 1) as Rect2).get_center()

	# Cursor encima de la miniatura 0
	await _move_mouse(hud, cell0_center)
	var txt0: String = tip.full_text()
	_check.call(tip.visible and txt0.contains("Elixir de Furia") and txt0.contains("+20 Vida") and txt0.contains("+0.10 Vel. Ataque") and txt0.contains("Quedan 10 s"), "Hover miniatura 0: muestra nombre, bonos y tiempo (%s)" % txt0.replace("\n", " | "))
	_check.call(SCREEN.encloses(tip.get_global_rect()), "Recuadro de efecto dentro de 640×360 (%s)" % str(tip.get_global_rect()))

	# Tiempo vivo mientras el cursor no se mueve
	GameState.buffs.tick(3.2)
	await _tree.process_frame
	await _tree.process_frame
	_check.call(tip.visible and tip.full_text().contains("Quedan 7 s"), "Tiempo vivo: baja de 10 s a 7 s sin mover el cursor (%s)" % tip.full_text().replace("\n", " | "))

	# Cambiar a la miniatura 1 (Campana del Gozo, mark sin StatBlock)
	await _move_mouse(hud, cell1_center)
	var txt1: String = tip.full_text()
	_check.call(tip.visible and txt1.contains("Campana del Gozo") and txt1.contains("+12% Daño Blanco") and txt1.contains("Quedan 3 s"), "Hover miniatura 1: Campana del Gozo con su bono y tiempo vivo (%s)" % txt1.replace("\n", " | "))

	# Al caducar el efecto bajo el cursor, el recuadro se oculta solo
	GameState.buffs.tick(3.5)
	await _tree.process_frame
	await _tree.process_frame
	_check.call(not tip.visible, "Al caducar el efecto bajo el cursor el recuadro se oculta")

	# Cursor fuera oculta el recuadro
	await _move_mouse(hud, cell0_center)
	_check.call(tip.visible, "Miniatura 0 aún activa vuelve a abrir el recuadro")
	await _move_mouse(hud, Vector2(320.0, 180.0))
	_check.call(not tip.visible, "Al sacar el cursor el recuadro se oculta")

	# Más efectos que miniaturas visibles (> MAX_SHOWN = 6): insignia +N y recuadro de desbordamiento
	GameState.buffs = BuffState.new()
	var ids_and_names: Array = [
		["fury", "Elixir de Furia", "elixir_fury"],
		["stone", "Elixir de Piedra", "elixir_stone"],
		["haste", "Elixir de Prisa", "elixir_haste"],
		["focus", "Elixir del Tercer Ojo", "elixir_focus"],
		["hunter", "Suero del Cazador", "elixir_hunter"],
		["food", "Hogaza de Taberna", "bread_loaf"],
		["warranty", "Póliza de Garantía Extendida", "bizarre_warranty_scroll"],
		["glorp_cola", "Refresco de Glorp 2711", "bizarre_glorp_cola"],
	]
	for pair: Array in ids_and_names:
		var b := StatBlock.new()
		b.flat_hp = 5.0
		GameState.buffs.add(str(pair[0]), b, 60.0, str(pair[1]), str(pair[2]))
	await _tree.process_frame
	await _tree.process_frame
	var ov_rect: Rect2 = strip.call("overflow_rect") as Rect2
	var width_ov: float = float(strip.call("visible_width"))
	_check.call(width_ov > 144.0, "Con 8 efectos la tira reserva espacio para el indicador +2 (ancho=%.0f)" % width_ov)
	await _move_mouse(hud, strip.global_position + ov_rect.get_center())
	var ov_txt: String = tip.full_text()
	_check.call(tip.visible and ov_txt.contains("Otros 2 efectos") and ov_txt.contains("Póliza de Garantía Extendida") and ov_txt.contains("Refresco de Glorp 2711"), "Hover en +2 lista los efectos ocultos (%s)" % ov_txt.replace("\n", " | "))
	_check.call(SCREEN.encloses(tip.get_global_rect()), "Recuadro de desbordamiento dentro de 640×360 (%s)" % str(tip.get_global_rect()))

	hud.free()
	await _tree.process_frame


func _test_xp_bar_live_levelup_and_bonus() -> void:
	var hud: HUD = _make_hud()
	await _tree.process_frame
	await _tree.process_frame

	var xp_bar: Control = hud.get("_xp_bar") as Control
	var tip: BuffTooltip = hud.get("_buff_tooltip") as BuffTooltip
	var xp_zone: Rect2 = hud.xp_hover_rect()
	_check.call(xp_zone.size.y >= 11.0 and xp_zone.size.x > xp_bar.size.x, "Barra de XP tiene margen cómodo sin crecer visualmente (%s vs %s)" % [str(xp_zone.size), str(xp_bar.size)])

	# Estado conocido: nivel 1, 0 / 500 XP
	var need1: int = GameState.xp_to_next
	# Probar en el margen superior cómodo de la barra (2 px por encima del tubo)
	var margin_pt := Vector2(xp_bar.global_position.x + xp_bar.size.x * 0.5, xp_bar.global_position.y - 2.0)
	await _move_mouse(hud, margin_pt)
	var t0: String = tip.full_text()
	_check.call(tip.visible and t0.contains("Nivel 1") and t0.contains("0 / %s XP (0 %%)" % BuffTooltip.format_int(need1)) and t0.contains("Faltan %s para el nivel 2" % BuffTooltip.format_int(need1)), "XP inicial exacta en margen superior (%s)" % t0.replace("\n", " | "))
	_check.call(SCREEN.encloses(tip.get_global_rect()), "Recuadro de XP dentro de 640×360 (%s)" % str(tip.get_global_rect()))
	_check.call(not t0.contains("ganancia de XP"), "Sin bono de XP no muestra línea de bono")

	# Ganar XP en vivo con el cursor quieto encima
	GameState.gain_xp(205)
	await _tree.process_frame
	await _tree.process_frame
	var t1: String = tip.full_text()
	var exp_pct1: int = floori(205.0 * 100.0 / float(need1))
	var exp_rem1: int = need1 - 205
	_check.call(tip.visible and t1.contains("205 / %s XP (%d %%)" % [BuffTooltip.format_int(need1), exp_pct1]) and t1.contains("Faltan %s para el nivel 2" % BuffTooltip.format_int(exp_rem1)), "XP se actualiza en vivo al ganar experiencia (%s)" % t1.replace("\n", " | "))

	# Subir de nivel con el cursor encima
	GameState.gain_xp(need1)
	await _tree.process_frame
	await _tree.process_frame
	var need2: int = GameState.xp_to_next
	var cur2: int = GameState.xp
	var rem2: int = need2 - cur2
	var pct2: int = floori(float(cur2) * 100.0 / float(need2))
	var t2: String = tip.full_text()
	_check.call(tip.visible and GameState.level == 2 and t2.contains("Nivel 2") and t2.contains("%s / %s XP (%d %%)" % [BuffTooltip.format_int(cur2), BuffTooltip.format_int(need2), pct2]) and t2.contains("Faltan %s para el nivel 3" % BuffTooltip.format_int(rem2)), "XP exacta tras subir de nivel (%s)" % t2.replace("\n", " | "))

	# Activar comida con +22% ganancia de XP: debe anunciarse en el recuadro de la barra
	GameState.level = 5
	GameState.xp = 1240
	GameState.xp_to_next = 3000
	MealCatalog.eat(MealCatalog.cook(["ing_sunflower", "ing_teriyaki"], 5))
	await _tree.process_frame
	await _tree.process_frame
	var t3: String = tip.full_text()
	_check.call(tip.visible and t3.contains("Nivel 5") and t3.contains("1.240 / 3.000 XP (41 %)") and t3.contains("Faltan 1.760 para el nivel 6") and t3.contains("+22% ganancia de XP"), "XP con miles y bono activo de comida (%s)" % t3.replace("\n", " | "))

	# Respeto al nivel máximo (si existe o xp_to_next <= 0)
	var max_info: Dictionary = BuffTooltip.describe_xp(99, 0, 0, 0.22, true)
	_check.call(str(max_info["title"]).contains("máximo") and not str((max_info["lines"] as Array)[0]).contains("Faltan"), "Nivel máximo formateado sin división por cero (%s)" % str(max_info))

	# Con barra extra encendida, el recuadro de XP no la pisa
	SkillKeys.set_extra_enabled(true)
	hud.call("_refresh_skills")
	await _move_mouse(hud, Vector2(400.0, xp_bar.global_position.y + 2.0))
	var extra_bar: Control = hud.get("_extra_bar") as Control
	_check.call(tip.visible and SCREEN.encloses(tip.get_global_rect()) and not tip.get_global_rect().intersects(extra_bar.get_global_rect()), "Con barra extra activa el recuadro de XP la esquiva (%s vs %s)" % [str(tip.get_global_rect()), str(extra_bar.get_global_rect())])
	SkillKeys.set_extra_enabled(false)

	# Salir de la barra oculta el recuadro
	await _move_mouse(hud, Vector2(320.0, 200.0))
	_check.call(not tip.visible, "Sacar el cursor de la barra de XP oculta el recuadro")

	hud.free()
	await _tree.process_frame


func _test_panels_pause_and_gamepad() -> void:
	var hud: HUD = _make_hud()
	await _tree.process_frame
	await _tree.process_frame

	var sb := StatBlock.new()
	sb.flat_hp = 14.0
	GameState.buffs.add("fury", sb, 30.0, "Elixir de Furia", "elixir_fury")
	await _tree.process_frame

	var strip: Control = hud.get("_buff_strip") as Control
	var tip: BuffTooltip = hud.get("_buff_tooltip") as BuffTooltip
	var cell_pt: Vector2 = strip.global_position + (strip.call("cell_rect", 0) as Rect2).get_center()

	await _move_mouse(hud, cell_pt)
	_check.call(tip.visible, "Recuadro visible antes de abrir panel")

	# Abrir un panel lo oculta inmediatamente y sigue oculto en _process
	hud.toggle_inventory()
	_check.call(not tip.visible, "Abrir inventario oculta el recuadro al instante")
	await _tree.process_frame
	_check.call(not tip.visible, "Con inventario abierto permanece oculto")
	hud.toggle_inventory()
	await _tree.process_frame
	_check.call(tip.visible, "Al cerrar inventario vuelve a aparecer si el cursor sigue encima")

	# Pausa lo oculta
	hud.call("_set_paused", true)
	await _tree.process_frame
	_check.call(not tip.visible, "En pausa el recuadro se oculta")
	hud.call("_set_paused", false)
	await _tree.process_frame
	_check.call(tip.visible, "Al reanudar vuelve")

	# Mando: botón o eje apaga el recuadro y no reaparece hasta mover el ratón
	var jb := InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	jb.pressed = true
	_tree.root.push_input(jb, true)
	await _tree.process_frame
	await _tree.process_frame
	_check.call(not tip.visible, "Con botón de mando el recuadro se oculta y no vuelve solo")

	await _move_mouse(hud, cell_pt)
	_check.call(tip.visible, "Mover el ratón vuelve a habilitar el recuadro")

	var jm := InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_X
	jm.axis_value = 0.85
	_tree.root.push_input(jm, true)
	await _tree.process_frame
	await _tree.process_frame
	_check.call(not tip.visible, "Con palanca del mando el recuadro también se oculta")

	hud.free()
	_tree.paused = false
	await _tree.process_frame


func _test_click_passthrough_in_world() -> void:
	GameState.start_new_run(1399)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.physics_frame

	var hud: HUD = world.get("_hud") as HUD
	var player: Player = world.get_player()
	hud._close_all_panels()

	var sb := StatBlock.new()
	sb.strength = 3
	GameState.buffs.add("fury", sb, 45.0, "Elixir de Furia", "elixir_fury")
	await _tree.process_frame

	var strip: Control = hud.get("_buff_strip") as Control
	var xp_bar: Control = hud.get("_xp_bar") as Control
	var tip: BuffTooltip = hud.get("_buff_tooltip") as BuffTooltip
	_check.call(strip.mouse_filter == Control.MOUSE_FILTER_IGNORE and xp_bar.mouse_filter == Control.MOUSE_FILTER_IGNORE and tip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Tira, barra de XP y recuadro mantienen MOUSE_FILTER_IGNORE")

	# Clic encima de una miniatura de efecto llega al jugador (ataca)
	var buff_pt: Vector2 = strip.global_position + (strip.call("cell_rect", 0) as Rect2).get_center()
	await _move_mouse(hud, buff_pt)
	_check.call(tip.visible, "Mundo: recuadro visible sobre el efecto")
	player.set("_lmb_held", false)
	_click_left(hud, buff_pt, true)
	await _tree.process_frame
	var hit_buff: bool = bool(player.get("_lmb_held"))
	_click_left(hud, buff_pt, false)
	await _tree.process_frame
	_check.call(hit_buff, "Clic sobre la miniatura de efecto llega al jugador sin quedar atrapado")

	# Clic encima de la barra de XP también llega al jugador
	var xp_pt: Vector2 = xp_bar.get_global_rect().get_center()
	await _move_mouse(hud, xp_pt)
	_check.call(tip.visible, "Mundo: recuadro visible sobre la barra de XP")
	player.set("_lmb_held", false)
	_click_left(hud, xp_pt, true)
	await _tree.process_frame
	var hit_xp: bool = bool(player.get("_lmb_held"))
	_click_left(hud, xp_pt, false)
	await _tree.process_frame
	_check.call(hit_xp, "Clic sobre la barra de XP llega al jugador sin quedar atrapado")

	world.queue_free()
	await _tree.process_frame
