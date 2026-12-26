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


func _test_title(tree: SceneTree) -> void:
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
	hud.free()
	tree.paused = false
