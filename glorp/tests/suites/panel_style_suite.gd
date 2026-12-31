extends RefCounted

# Sistema de interfaz: niveles de botón, cajas, entrada de paneles y adornos quietos.
const SCREEN := Rect2(0.0, 0.0, 640.0, 360.0)

var _check: Callable
var _tree: SceneTree
var _hud: HUD
var _sound: Node


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_tree = tree
	_sound = tree.root.get_node("SoundManager")
	_test_boxes()
	await _test_levels()
	await _test_sound()
	tree.root.get_node("GameState").call("start_new_run", 91)
	_hud = HUD.new()
	tree.root.add_child(_hud)
	await tree.process_frame
	await _test_open()
	await _test_quick()
	await _test_trim()
	await _test_tree_width()
	_hud.free()
	tree.paused = false


func _button(level: int, h: float = 22.0) -> Button:
	var b := Button.new()
	b.text = "Prueba"
	b.custom_minimum_size = Vector2(90.0, h)
	UiTheme.skin_button(b, level)
	_tree.root.add_child(b)
	return b


func _test_boxes() -> void:
	_check.call(UiTheme.make_slot_style(Color.WHITE, Color.TRANSPARENT) is StyleBoxFlat, "Cajas: sin fondo queda el aro plano del foco")
	_check.call(UiTheme.make_slot_style(Color.RED) == UiTheme.make_slot_style(Color.RED), "Cajas: las casillas iguales se comparten")
	_check.call(UiTheme.make_flat_slot(Color.RED) != UiTheme.make_flat_slot(Color.RED), "Cajas: la plana es propia y se puede cambiar")
	var p: StyleBox = UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 11, 7)
	_check.call(p.get_margin(SIDE_LEFT) == 11.0 and p.get_margin(SIDE_BOTTOM) == 7.0, "Cajas: los márgenes son los pedidos, no los del arte")
	for i: int in range(UiTheme.BOX_CACHE_MAX + 40):
		UiTheme.make_slot_style(Color(float(i) / 1000.0, 0.5, 0.5))
	_check.call(UiTheme._boxes.size() <= UiTheme.BOX_CACHE_MAX, "Cajas: la memoria tiene tope")


func _test_levels() -> void:
	for level: int in [UiTheme.ButtonLevel.QUIET, UiTheme.ButtonLevel.NORMAL, UiTheme.ButtonLevel.IMPORTANT]:
		var b: Button = _button(level)
		await _tree.process_frame
		var before: Vector2 = b.get_combined_minimum_size()
		var fx: PanelButtonFx = PanelButtonFx.of(b)
		_check.call((fx == null) == (level == UiTheme.ButtonLevel.QUIET) and (fx == null or fx.is_resting()), "Botón %d: en reposo no procesa nada" % level)
		b.button_down.emit()
		var sparks: bool = fx != null and not fx.is_resting()
		_check.call(sparks == (level == UiTheme.ButtonLevel.IMPORTANT), "Botón %d: chispas solo en los importantes" % level)
		for i: int in range(4):
			UiTheme.skin_button(b, level)
		_check.call(b.get_child_count(true) == (0 if level == UiTheme.ButtonLevel.QUIET else 1) and b.get_child_count() == 0, "Botón %d: revestirlo no acumula nada" % level)
		_check.call(b.get_combined_minimum_size() == before, "Botón %d: revestirlo no cambia su tamaño" % level)
		if fx != null:
			for i: int in range(40):
				fx._process(0.02)
			_check.call(fx.is_resting(), "Botón %d: el efecto se apaga solo" % level)
		var sums: Array = UiTheme.STATES.keys().map(func(s: String) -> Vector2: return b.get_theme_stylebox(s).get_minimum_size())
		_check.call(sums.all(func(v: Vector2) -> bool: return v == sums[0]), "Botón %d: hundirse no mueve el panel" % level)
		b.free()
	# De importante a normal: deja de soltar chispas
	var c: Button = _button(UiTheme.ButtonLevel.IMPORTANT)
	UiTheme.skin_tab(c, true)
	c.button_down.emit()
	_check.call(PanelButtonFx.of(c).is_resting(), "Pestaña: elegida, sin chispas")
	c.free()


func _test_sound() -> void:
	for level: int in [UiTheme.ButtonLevel.QUIET, UiTheme.ButtonLevel.NORMAL, UiTheme.ButtonLevel.IMPORTANT]:
		var b: Button = _button(level)
		await _tree.process_frame
		_sound.set("last_sfx_frame", -1)
		b.pressed.emit()
		await _tree.process_frame
		_check.call((int(_sound.get("last_sfx_frame")) >= 0) == (level != UiTheme.ButtonLevel.QUIET), "Sonido: el nivel %d %s" % [level, "calla" if level == UiTheme.ButtonLevel.QUIET else "hace clic"])
		b.free()
	_sound.set("last_sfx_frame", Engine.get_process_frames())
	var recent: Variant = (_sound.get("_recent") as Dictionary).get("ui_click")
	UiTheme.click_if_silent(UiTheme.ButtonLevel.NORMAL)
	_check.call(recent == (_sound.get("_recent") as Dictionary).get("ui_click"), "Sonido: si la acción ya sonó, el botón calla")


func _test_open() -> void:
	for p: Control in _hud._panels():
		if p == _hud.dialog_box:
			continue # se abre con un personaje delante
		var who: String = PanelTrim.name_of(p)
		_hud.call("_open_panel", p)
		if not p.visible or p.size == Vector2.ZERO:
			continue
		var first := Rect2(p.position, p.size)
		await _tree.process_frame
		await _tree.process_frame
		var early := Rect2(p.position, p.size)
		_check.call(p.scale != Vector2.ONE or p.offset_transform_visual_only, "%s: la entrada es solo visual" % who)
		await _tree.create_timer(PanelReveal.TIME + 0.1).timeout
		_check.call(p.position.distance_to(early.position) < 1.0 and first.size.x > 0.0, "%s: la entrada no mueve la posición (%s -> %s)" % [who, early, p.position])
		_check.call(p.modulate.a == 1.0 and not p.offset_transform_enabled and not p.has_meta(PanelReveal.META), "%s: termina opaco y en su sitio" % who)
		_check.call(SCREEN.encloses(p.get_rect()), "%s: dentro de la pantalla %s" % [who, p.get_rect()])
		_hud.call("_close_all_panels")
		_check.call(not p.visible, "%s: cerrar es inmediato" % who)


func _test_quick() -> void:
	_check.call(PanelReveal.TIME <= 0.15 and PanelReveal.RISE >= 6.0 and PanelReveal.RISE <= 8.0, "Entrada: corta")
	for i: int in range(6):
		_hud.toggle_inventory()
		_check.call(_hud.inventory_panel.visible, "Cambio rápido %d: visible desde el primer momento" % i)
		_hud.toggle_character()
		_check.call(_hud.character_panel.visible and not _hud.inventory_panel.visible, "Cambio rápido %d: uno solo" % i)
		_hud.toggle_character()
	_check.call(_hud.inventory_panel.modulate.a == 1.0 and _hud.character_panel.modulate.a == 1.0, "Cambio rápido: ninguno queda a medio fundir")
	_hud.toggle_inventory()
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	_tree.root.push_input(esc)
	_check.call(not _hud.is_modal_open() and not _tree.paused, "Escape cierra también a media entrada")
	# Un clic en el primer cuadro llega al botón
	_hud.toggle_skill_tree()
	await _tree.process_frame
	var close: Button = null
	for b: Node in _hud.skill_tree_panel.find_children("*", "Button", true, false):
		if (b as Button).text == "×":
			close = b as Button
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = close.get_global_rect().get_center()
		ev.global_position = ev.position
		ev.pressed = down
		_tree.root.push_input(ev, true)
	_check.call(not _hud.skill_tree_panel.visible, "Un clic a media entrada funciona")
	_hud.call("_close_all_panels")


func _test_trim() -> void:
	for p: Control in _hud._panels():
		if p == _hud.dialog_box:
			continue
		var trims: Array = p.get_children().filter(func(c: Node) -> bool: return c is PanelTrim)
		if trims.is_empty():
			continue
		var trim: PanelTrim = trims[0]
		var who: String = trim.id
		_hud.call("_open_panel", p)
		if not p.visible:
			continue
		for i: int in range(PanelTrim.SETTLE_FRAMES + 2):
			await _tree.process_frame
		var busy: Array[Rect2] = []
		PanelTrim._collect(p, Rect2(Vector2.ZERO, Vector2(p.size.x, 24.0)), p.get_global_rect().position, busy)
		var clash: bool = trim.goo.any(func(g: Dictionary) -> bool:
			var r := Rect2(g["at"] as Vector2, PanelFrameArt.ornament(str(g["id"])).get_size())
			return busy.any(func(b: Rect2) -> bool: return b.intersects(r)))
		_check.call(not clash, "%s: los pegotes no tapan texto ni botones" % who)
		_check.call(trim.goo.size() <= 2 and not trim.is_processing() and trim.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: adornos quietos y sin ratón" % who)
		_check.call(p.position.y + PanelTrim.CREST_Y >= 0.0, "%s: la cimera cabe en la pantalla" % who)
		var again: Array[Dictionary] = trim._find_goo(p)
		_check.call(again == trim.goo, "%s: siempre en el mismo sitio" % who)
	_hud.call("_close_all_panels")


# El árbol ya se deformó una vez por contenido ancho: ninguna rama lo estira.
func _test_tree_width() -> void:
	_hud.toggle_skill_tree()
	var p: SkillTreePanel = _hud.skill_tree_panel
	await _tree.process_frame
	await _tree.process_frame
	var home: Rect2 = p.get_rect()
	var bad: String = ""
	for def: SkillTreeDefinition in SkillTreeDatabase.get_all_trees():
		for node: SkillNodeDefinition in def.nodes:
			GameState.skill_tree.ranks[node.id] = node.max_rank # puntos gastados en todas: pestañas más anchas
		p._selected_tree_id = def.id
		p._selected_node_id = def.nodes[0].id
		p.refresh()
		await _tree.process_frame
		await _tree.process_frame
		if p.get_rect() != home or p.get_combined_minimum_size().x > SkillTreePanel.PANEL_WIDTH + 0.5:
			bad = "%s: %s" % [def.id, p.get_rect()]
	_check.call(bad == "", "Árbol: ninguna rama lo ensancha (%s)" % bad)
	GameState.skill_tree.ranks.clear()
	_hud.call("_close_all_panels")
