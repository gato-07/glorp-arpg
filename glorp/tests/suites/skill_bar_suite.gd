extends RefCounted
## Barra extra de habilidades y teclas a elección: estado, guardado, archivo de ajustes, entrada, esperas,
## HUD, árbol y paneles.

const PATH: String = "user://controls_prueba.cfg"
const IDS: Array[String] = ["cleric_aegis", "mage_bolt", "warlock_lance", "eng_tesla", "ninja_clones", "orc_whirlwind", "mage_nova", "eng_turret"]
const SCREEN := Rect2(0.0, 0.0, 640.0, 360.0)

var _tree: SceneTree
var _check: Callable
var _gs: Node


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_gs = tree.root.get_node("GameState")
	var old_path: String = SkillKeys.path
	SkillKeys.path = PATH
	_wipe()
	_test_state()
	_test_save()
	_test_file()
	_test_assign()
	_test_match()
	_test_names()
	_wipe()
	await _test_world()
	_wipe()
	await _test_panel()
	_wipe()
	SkillKeys.path = old_path
	SkillKeys.load_keys()
	SkillKeys.apply()


func _wipe() -> void:
	DirAccess.remove_absolute(PATH)
	SkillKeys.load_keys()
	SkillKeys.apply()


static func _k(code: int, mods: int = 0) -> Vector3i:
	return Vector3i(SkillKeys.KIND_KEY, code, mods)


static func _m(button: int, mods: int = 0) -> Vector3i:
	return Vector3i(SkillKeys.KIND_MOUSE, button, mods)


static func _event(key: Vector3i, pressed: bool = true) -> InputEventWithModifiers:
	var ev: InputEventWithModifiers
	if key.x == SkillKeys.KIND_KEY:
		ev = InputEventKey.new()
		(ev as InputEventKey).physical_keycode = key.y as Key
		(ev as InputEventKey).pressed = pressed
	else:
		ev = InputEventMouseButton.new()
		(ev as InputEventMouseButton).button_index = key.y as MouseButton
		(ev as InputEventMouseButton).pressed = pressed
	ev.shift_pressed = key.z & SkillKeys.SHIFT != 0
	ev.ctrl_pressed = key.z & SkillKeys.CTRL != 0
	ev.alt_pressed = key.z & SkillKeys.ALT != 0
	return ev


func _learn(st: SkillTreeState, count: int) -> void:
	st.unspent_skill_points = 60
	for i: int in range(count):
		st.ranks[IDS[i]] = 1


func _test_state() -> void:
	_check.call(not SkillKeys.extra_enabled() and SkillKeys.slot_count() == 6, "La barra extra viene apagada")
	var st := SkillTreeState.new()
	st.unspent_skill_points = 60
	for i: int in range(6):
		st.invest_point(IDS[i])
	var res: Dictionary = st.invest_point("mage_nova")
	_check.call(bool(res["ok"]) and int(res["auto_bound_slot"]) == -1 and not st.equipped_active_slots.has("mage_nova"), "Apagada: aprender no llena un hueco extra")
	_check.call(not st.equip_active_skill("mage_nova", 6) and not st.equip_active_skill("", 6), "Apagada: no se asigna en ella")
	SkillKeys.set_extra_enabled(true)
	_check.call(int(st.invest_point("eng_turret")["auto_bound_slot"]) == 6 and st.get_equipped_slot_for("eng_turret") == 6, "Encendida: la séptima activa va al primer hueco extra")
	_check.call(st.equip_active_skill("mage_nova", 11) and not st.equip_active_skill("mage_nova", 12), "Doce huecos, ni uno más")
	SkillKeys.set_extra_enabled(false)
	_check.call(st.get_equipped_skill_id(6) == "" and st.get_equipped_slot_for("eng_turret") == -1 and st.usable_slots().size() == 6, "Apagada: sus huecos no se consultan")
	_check.call(st.equipped_active_slots[6] == "eng_turret" and st.equipped_active_slots[11] == "mage_nova", "Apagada: lo asignado se conserva")
	st.equip_active_skill("eng_turret", 0)
	_check.call(st.equipped_active_slots.count("eng_turret") == 1 and st.equipped_active_slots[6] == IDS[0], "Subir una escondida la intercambia, sin repetirla")
	st.reset_all()
	_check.call(st.equipped_active_slots.all(func(id: String) -> bool: return id == ""), "Reiniciar vacía los doce huecos")


func _test_save() -> void:
	_gs.start_new_run(5)
	_learn(_gs.skill_tree, 8)
	SkillKeys.set_extra_enabled(true)
	for i: int in range(6):
		_gs.skill_tree.equip_active_skill(IDS[i], i)
	_gs.skill_tree.equip_active_skill(IDS[6], 7)
	_gs.skill_tree.equip_active_skill(IDS[7], 11)
	SkillKeys.set_extra_enabled(false)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_gs.to_dict()))
	_check.call((saved["skill_slots"] as Array).size() == 12, "Se guardan los doce huecos con la barra apagada")
	_gs.load_dict(saved)
	_check.call(_gs.skill_tree.equipped_active_slots[7] == IDS[6] and _gs.skill_tree.equipped_active_slots[11] == IDS[7], "Y se recuperan apagada")
	SkillKeys.set_extra_enabled(true)
	_check.call(_gs.skill_tree.get_equipped_skill_id(11) == IDS[7], "Al encenderla vuelven a estar")
	SkillKeys.set_extra_enabled(false)
	saved["skill_slots"] = IDS.slice(0, 6)
	_gs.load_dict(saved)
	var six: Array[String] = _gs.skill_tree.usable_slots()
	_check.call(six == IDS.slice(0, 6) and _gs.skill_tree.equipped_active_slots.size() == 12 and _gs.skill_tree.equipped_active_slots[6] == "", "Una partida de seis huecos carga igual")
	saved["skill_slots"] = [IDS[0], IDS[0], 7.0, null, {}, "mage_mind", IDS[0], "nada", IDS[6], "", "", "", IDS[7], IDS[5]]
	_gs.load_dict(saved)
	var st: SkillTreeState = _gs.skill_tree
	_check.call(st.equipped_active_slots.count("") == 10 and st.equipped_active_slots[0] == IDS[0] and st.equipped_active_slots[8] == IDS[6], "Huecos rotos, repetidos o de más se descartan (%s)" % [st.equipped_active_slots])


func _write(text: String) -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	SkillKeys.load_keys()


func _all_default(skip: Array = []) -> bool:
	for i: int in range(SkillKeys.SLOTS):
		if not skip.has(i) and SkillKeys.key_of(i) != SkillKeys.DEFAULTS[i]:
			return false
	return true


func _test_file() -> void:
	_wipe()
	var clean: bool = true
	for i: int in range(SkillKeys.SLOTS):
		clean = clean and SkillKeys.refusal(SkillKeys.DEFAULTS[i]) == "" and SkillKeys.DEFAULTS.count(SkillKeys.DEFAULTS[i]) == 1
	_check.call(clean and _all_default(), "Las doce teclas de fábrica no chocan con el juego ni entre sí")
	SkillKeys.set_extra_enabled(true)
	SkillKeys.assign(0, _m(MOUSE_BUTTON_WHEEL_UP))
	SkillKeys.assign(8, _k(KEY_Q, SkillKeys.CTRL))
	SkillKeys.clear(3)
	SkillKeys.load_keys()
	_check.call(SkillKeys.extra_enabled() and SkillKeys.key_of(0) == _m(MOUSE_BUTTON_WHEEL_UP) and SkillKeys.key_of(8) == _k(KEY_Q, SkillKeys.CTRL) and SkillKeys.key_of(3) == SkillKeys.NONE and _all_default([0, 3, 8]), "Todo se guarda y se vuelve a leer")
	_write("")
	_check.call(not SkillKeys.extra_enabled() and _all_default(), "Archivo vacío: de fábrica")
	_write("[skills]\nextra_bar=\"sí\"\nslot_1=[1, 87, 0]\nslot_2=[1, 81]\nslot_3=\"R\"\nslot_4=[1, 75.5, 0]\nslot_5=[9, 71, 0]\nslot_6=[1, 86, 99]\nslot_7=[2, 1, 0]\nslot_8=[2, 400, 0]\nslot_9=[1, -5, 0]\nslot_10=[1, 4194304, 0]\n")
	_check.call(not SkillKeys.extra_enabled() and _all_default(), "Valores imposibles o teclas del juego: de fábrica")
	_write("[skills]\nextra_bar=true\nslot_1=[1, 81, 0]\nslot_5=[1, 81, 0]\n")
	var seen: Dictionary = {}
	for i: int in range(SkillKeys.SLOTS):
		if SkillKeys.key_of(i) != SkillKeys.NONE:
			seen[SkillKeys.key_of(i)] = int(seen.get(SkillKeys.key_of(i), 0)) + 1
	_check.call(SkillKeys.extra_enabled() and SkillKeys.key_of(0) == _k(KEY_Q) and SkillKeys.key_of(4) == _k(KEY_G) and seen.values().max() == 1, "Una tecla repetida en el archivo no queda en dos huecos")
	print("  (el error de ConfigFile que sigue es a propósito)")
	_write("[skills\nextra_bar=tr&&\n\u0001\u0002 slot_1=[[[")
	_check.call(not SkillKeys.extra_enabled() and _all_default(), "Archivo corrupto: de fábrica, sin romper nada")


func _test_assign() -> void:
	_wipe()
	var res: Dictionary = SkillKeys.assign(6, _k(KEY_Q))
	_check.call(bool(res["ok"]) and SkillKeys.key_of(6) == _k(KEY_Q) and SkillKeys.key_of(1) == _k(KEY_Z) and str(res["text"]).contains("Habilidad 2"), "Tecla de otra habilidad: se intercambian y se dice (%s)" % res["text"])
	SkillKeys.clear(6)
	res = SkillKeys.assign(6, _k(KEY_X))
	_check.call(SkillKeys.key_of(0) == SkillKeys.NONE and str(res["text"]).contains("sin tecla"), "Si no hay con qué cambiarla, la otra se queda sin tecla y se dice (%s)" % res["text"])
	var before: Vector3i = SkillKeys.key_of(2)
	var let_in: Array[String] = []
	for action: String in SkillKeys.GAME_ACTIONS:
		_check.call(InputMap.has_action(action), "Acción del juego vigilada: %s" % action)
		for ev: InputEvent in InputMap.action_get_events(action):
			var key: Vector3i = _k((ev as InputEventKey).physical_keycode) if ev is InputEventKey else _m((ev as InputEventMouseButton).button_index)
			for mods: int in [0, SkillKeys.CTRL, SkillKeys.SHIFT]:
				res = SkillKeys.assign(2, Vector3i(key.x, key.y, mods))
				if bool(res["ok"]) or str(res["text"]) == "":
					let_in.append(SkillKeys.long_name(key))
	_check.call(let_in.is_empty() and SkillKeys.key_of(2) == before, "Las teclas del juego se rechazan con su motivo, también combinadas (%s)" % [let_in])
	var watched: Array = SkillKeys.GAME_ACTIONS.keys() + SkillKeys.ACTIONS
	var loose: Array = InputMap.get_actions().filter(func(a: StringName) -> bool: return not str(a).begins_with("ui_") and not str(a).begins_with("spatial_editor") and not watched.has(str(a)))
	_check.call(loose.is_empty(), "No hay acciones del juego sin vigilar (%s)" % [loose])
	for key: Vector3i in [_k(KEY_CTRL), _k(KEY_META), _k(KEY_DELETE), _k(KEY_F4, SkillKeys.ALT), _k(0), _m(0), _m(40), Vector3i(7, 7, 0)]:
		_check.call(not bool(SkillKeys.assign(2, key)["ok"]), "No vale %s" % key)
	_check.call(not bool(SkillKeys.assign(12, _k(KEY_P))["ok"]) and not bool(SkillKeys.assign(-1, _k(KEY_P))["ok"]), "Huecos que no existen se rechazan")
	SkillKeys.restore_defaults()
	_check.call(_all_default(), "Restaurar devuelve las de fábrica")
	_check.call((InputMap.action_get_events("skill_slot_12")[0] as InputEventKey).physical_keycode == KEY_5 and InputMap.action_get_events("skill_special").size() == 1, "Las acciones de Godot siguen a las teclas")


func _test_match() -> void:
	_wipe()
	SkillKeys.assign(2, _k(KEY_Q, SkillKeys.CTRL))
	SkillKeys.assign(3, _k(KEY_Q, SkillKeys.CTRL | SkillKeys.SHIFT))
	SkillKeys.assign(4, _m(MOUSE_BUTTON_XBUTTON1))
	SkillKeys.assign(7, _k(KEY_Q, SkillKeys.ALT))
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Q))) == 1, "Q sola lanza la suya")
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Q, SkillKeys.CTRL))) == 2, "Ctrl+Q solo la combinación")
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Q, SkillKeys.CTRL | SkillKeys.SHIFT))) == 3, "Gana la combinación más completa")
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Q, SkillKeys.SHIFT))) == 1, "Con el Impulso apretado, Q sigue sirviendo")
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Q, SkillKeys.ALT))) == 1, "Una combinación de la barra apagada no estorba")
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Z))) == -1, "Barra apagada: su tecla no lanza")
	SkillKeys.set_extra_enabled(true)
	_check.call(SkillKeys.slot_of(_event(_k(KEY_Q, SkillKeys.ALT))) == 7 and SkillKeys.slot_of(_event(_k(KEY_Z))) == 6, "Barra encendida: sí")
	_check.call(SkillKeys.slot_of(_event(_m(MOUSE_BUTTON_XBUTTON1))) == 4 and SkillKeys.slot_of(_event(_m(MOUSE_BUTTON_XBUTTON1), false)) == -1, "Botón lateral: al pulsar y no al soltar")
	var echo: InputEventKey = _event(_k(KEY_Z)) as InputEventKey
	echo.echo = true
	_check.call(SkillKeys.slot_of(echo) == -1 and SkillKeys.slot_of(InputEventMouseMotion.new()) == -1, "Ni repeticiones ni movimientos")
	_check.call(SkillKeys.uses_shift() and SkillKeys.shift_may_combine(_event(_k(KEY_SHIFT))) and not SkillKeys.shift_may_combine(_event(_k(KEY_SPACE))), "Con Mayús+tecla solo espera Mayús; Espacio no")


func _test_names() -> void:
	for pair: Array in [
		[_k(KEY_Q), "Q", "Q"], [_k(KEY_Q, SkillKeys.CTRL), "C+Q", "Ctrl+Q"], [_m(MOUSE_BUTTON_WHEEL_UP), "R.Arr", "Rueda arriba"],
		[_m(MOUSE_BUTTON_XBUTTON1), "M4", "Ratón 4"], [_k(KEY_KP_5), "N5", "Núm 5"], [_k(KEY_CAPSLOCK), "BlM", "Bloq Mayús"],
		[_m(MOUSE_BUTTON_WHEEL_DOWN, SkillKeys.SHIFT), "M+RAb", "Mayús+Rueda abajo"], [SkillKeys.NONE, "-", "Sin tecla"], [_k(KEY_F11), "F11", "F11"],
	]:
		_check.call(SkillKeys.short_name(pair[0]) == pair[1] and SkillKeys.long_name(pair[0]) == pair[2], "Nombre de %s: %s / %s" % [pair[2], SkillKeys.short_name(pair[0]), SkillKeys.long_name(pair[0])])
	_wipe()
	_check.call(SkillKeys.summary(0, 3) == "X / Q / R" and SkillKeys.summary(9, 9) == "Y / U / 5", "Resumen para la lista de controles")


# --- Con el jugador y el HUD ----------------------------------------------------------------

func _test_world() -> void:
	_gs.start_new_run(9)
	var st: SkillTreeState = _gs.skill_tree
	_learn(st, 8)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.physics_frame
	var p: Player = world.get_player()
	var hud: HUD = world.get("_hud") as HUD
	hud._close_all_panels()
	p.set_physics_process(false)
	var bar: Control = hud._extra_bar
	_check.call(not bar.visible and hud.busy_rects().size() > 0, "HUD: apagada no se pinta")

	SkillKeys.set_extra_enabled(true)
	for i: int in range(6):
		_gs.equip_active_skill(IDS[i], i)
	_gs.equip_active_skill("mage_nova", 6)
	var plain: Array = hud._skill_panels.map(func(c: Panel) -> Rect2: return c.get_global_rect())
	_check.call(bar.visible and hud._skill_icons[HUD.FIRST_EXTRA].texture != null and hud._skill_key_labels[HUD.FIRST_EXTRA].text == "Z" and hud._skill_mana_labels[HUD.FIRST_EXTRA].visible, "HUD: encendida enseña icono, tecla y maná")

	# Lanzar con la tecla: la espera va a su casilla y a ninguna más
	_gs.current_mana = _gs.computed_stats.max_mana
	p._unhandled_input(_event(_k(KEY_Z)))
	var s: int = Player.FIRST_SKILL + 6
	_check.call(p._cooldowns[s] > 0.0 and p._cooldowns.count(0.0) == p._cooldowns.size() - 1, "Z lanza la primera extra")
	_check.call(hud._skill_cd_labels[HUD.FIRST_EXTRA].visible and not hud._skill_cd_labels[HUD.ARM_2].visible, "HUD: la espera sale en su casilla, no en la del arma 2")

	# Apagar y encender en mitad de la espera no la acorta
	var left: float = p._cooldowns[s]
	SkillKeys.set_extra_enabled(false)
	_check.call(p._cooldowns[s] == 0.0 and is_equal_approx(float(p._parked_cooldowns["mage_nova"]), left), "Apagar a media espera la guarda")
	p._unhandled_input(_event(_k(KEY_Z)))
	p.call("_try_cast_active_slot", 6)
	_check.call(p._cooldowns[s] == 0.0 and not bar.visible, "Apagada: no se lanza ni se pinta")
	p._tick_cooldowns(0.5)
	SkillKeys.set_extra_enabled(true)
	_check.call(is_equal_approx(p._cooldowns[s], left - 0.5) and hud._skill_cd_labels[HUD.FIRST_EXTRA].visible, "Encender devuelve la espera que quedaba (%.2f de %.2f)" % [p._cooldowns[s], left])
	SkillKeys.set_extra_enabled(false)
	_gs.equip_active_skill("mage_nova", 2)
	_check.call(is_equal_approx(p._cooldowns[Player.FIRST_SKILL + 2], left - 0.5), "Pasarla a la barra principal tampoco la reinicia")
	p.set_skill_cooldown("mage_nova", 4.0)
	p.cut_skill_cooldowns(1.0)
	_check.call(is_equal_approx(p._cooldowns[Player.FIRST_SKILL + 2], 3.0), "Los recortes de espera siguen a la habilidad")
	_gs.equip_active_skill(IDS[2], 2)
	SkillKeys.set_extra_enabled(true)
	_gs.equip_active_skill("mage_nova", 6)
	p.cut_skill_cooldowns(99.0)

	# Combinación con Mayús y el Impulso
	p._cooldowns[1] = 0.0
	p._unhandled_input(_event(_k(KEY_SHIFT, SkillKeys.SHIFT)))
	_check.call(p._cooldowns[1] > 0.0, "Sin combinaciones de Mayús, el Impulso sale al instante")
	SkillKeys.assign(6, _k(KEY_Z, SkillKeys.SHIFT))
	p.reset_dash()
	_gs.current_mana = _gs.computed_stats.max_mana
	p._unhandled_input(_event(_k(KEY_SHIFT, SkillKeys.SHIFT)))
	p._unhandled_input(_event(_k(KEY_Z, SkillKeys.SHIFT)))
	p._unhandled_input(_event(_k(KEY_SHIFT), false))
	_check.call(p._cooldowns[1] == 0.0 and p._cooldowns[s] > 0.0, "Mayús+Z lanza la habilidad y no el Impulso")
	p._unhandled_input(_event(_k(KEY_SHIFT, SkillKeys.SHIFT)))
	_check.call(p._cooldowns[1] == 0.0, "Mayús sola espera un instante")
	p._unhandled_input(_event(_k(KEY_SHIFT), false))
	_check.call(p._cooldowns[1] > 0.0, "y al soltarla sale el Impulso")
	p.reset_dash()
	p._unhandled_input(_event(_k(KEY_SHIFT, SkillKeys.SHIFT)))
	p.set_physics_process(true)
	for i: int in range(14):
		await _tree.physics_frame
	p.set_physics_process(false)
	_check.call(p._cooldowns[1] > 0.0, "Mantenida, sale sola")
	p.reset_dash()
	p._unhandled_input(_event(_k(KEY_SPACE)))
	_check.call(p._cooldowns[1] > 0.0, "Espacio nunca espera")
	SkillKeys.restore_defaults()

	# Botones del ratón
	SkillKeys.assign(6, _m(MOUSE_BUTTON_WHEEL_UP))
	p.cut_skill_cooldowns(99.0)
	_gs.current_mana = _gs.computed_stats.max_mana
	p._unhandled_input(_event(_m(MOUSE_BUTTON_WHEEL_UP)))
	_check.call(p._cooldowns[s] > 0.0 and hud._skill_key_labels[HUD.FIRST_EXTRA].text == "R.Arr", "La rueda lanza y la casilla lo dice")

	# Cuándo no se lanza nada
	var quiet := func(why: String) -> void:
		p.cut_skill_cooldowns(99.0)
		_gs.current_mana = _gs.computed_stats.max_mana
		p._unhandled_input(_event(_m(MOUSE_BUTTON_WHEEL_UP)))
		p._unhandled_input(_event(_k(KEY_X)))
		_check.call(p._cooldowns[s] == 0.0 and p._cooldowns[Player.FIRST_SKILL] == 0.0, "No se lanza %s" % why)
	hud.toggle_inventory()
	quiet.call("con un panel abierto")
	hud._close_all_panels()
	p._respawning = true
	quiet.call("caído")
	p._respawning = false
	p._seated = true
	quiet.call("sentado")
	p._seated = false

	# Sitio en la pantalla
	for two: bool in [false, true]:
		hud._place_skill_slots(two)
		await _tree.process_frame
		var others: Array[Rect2] = [ChatBox.FIELD, Rect2(170.0, 0.0, 300.0, 36.0), Rect2(ChatBox.LEFT, 180.0, ChatBox.WIDTH, 122.0), Rect2(468.0, 38.0, 172.0, 140.0), Rect2(180.0, 42.0, 280.0, 60.0)]
		for b: Panel in hud._belt_panels:
			others.append(b.get_global_rect())
		for i: int in range(HUD.SLOT_TOTAL):
			if not HUD._is_extra(i) and hud._skill_panels[i].visible:
				others.append(hud._skill_panels[i].get_global_rect())
		var clash: Array[Rect2] = others.filter(func(r: Rect2) -> bool: return r.intersects(bar.get_global_rect()))
		_check.call(clash.is_empty() and SCREEN.encloses(bar.get_global_rect()), "HUD: la bandeja no tapa nada (dos armas: %s, %s)" % [two, clash])
		var in_tray: bool = true
		for i: int in range(HUD.FIRST_EXTRA, HUD.ARM_2):
			in_tray = in_tray and bar.get_global_rect().encloses(hud._skill_panels[i].get_global_rect()) and hud._skill_panels[i].size == Vector2(SkillBarArt.SLOT, SkillBarArt.SLOT)
		_check.call(in_tray, "HUD: las seis casillas caben en la bandeja")
	hud._place_skill_slots(false)
	_check.call(hud.busy_rects().has(bar.get_rect()), "HUD: las flechas de compañeros la esquivan")
	_check.call(not hud.trade_notice.get_rect().intersects(bar.get_rect()), "HUD: el aviso de trato no la pisa")
	var font: Font = hud._skill_key_labels[2].get_theme_font("font")
	var widest: String = ""
	for key: Vector3i in _nameable():
		var text: String = SkillKeys.short_name(key)
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 7).x > (SkillBarArt.SLOT if key.z == 0 else 26.0):
			widest += text + " "
	_check.call(widest == "", "HUD: las abreviaturas caben en la casilla (%s)" % widest)
	hud._on_skill_hover(HUD.FIRST_EXTRA)
	_check.call(hud._skill_tip_panel.visible and hud._skill_tip_body.text.contains("Rueda arriba") and not hud._skill_tip_panel.get_rect().intersects(bar.get_rect()), "HUD: la ficha dice la tecla entera y no tapa la bandeja")
	hud._hide_skill_tooltip()

	# Árbol
	hud.toggle_skill_tree()
	await _tree.process_frame
	await _tree.process_frame
	hud._process(0.0)
	var tp: SkillTreePanel = hud.skill_tree_panel
	_check.call(not bar.visible or not bar.get_rect().intersects(tp.get_rect()), "HUD: con el árbol abierto no se pisan")
	var inside: bool = SCREEN.encloses(tp.get_global_rect()) and tp.size.x <= SkillTreePanel.PANEL_WIDTH + 0.5
	for i: int in range(SkillKeys.SLOTS):
		inside = inside and tp._slot_cells[i].visible and tp.get_global_rect().encloses(tp._slot_cells[i].get_global_rect()) and tp._slot_keys[i].text == SkillKeys.label(i)
	_check.call(inside and tp.get_global_rect().encloses(tp._respec_btn.get_global_rect()), "Árbol: los doce huecos caben, con sus teclas (%s)" % tp.size)
	tp.call("_drop_on_slot", Vector2.ZERO, {"skill": "eng_turret", "from_slot": -1}, 11)
	_check.call(st.get_equipped_skill_id(11) == "eng_turret", "Árbol: se arrastra a la barra extra")
	SkillKeys.set_extra_enabled(false)
	_check.call(not tp._slot_cells[6].visible and tp._slot_cells[5].visible and tp._slot_hint.text != "", "Árbol: apagada vuelven los seis huecos")
	hud._close_all_panels()
	_check.call(hud._skill_panels.slice(0, HUD.FIRST_EXTRA).map(func(c: Panel) -> Rect2: return c.get_global_rect()) == plain.slice(0, HUD.FIRST_EXTRA), "HUD: la barra principal no se mueve")
	world.queue_free()
	await _tree.process_frame


func _nameable() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for mods: int in [0, SkillKeys.CTRL, SkillKeys.SHIFT, SkillKeys.ALT]:
		for code: int in SkillKeys.KEY_NAMES.keys() + [KEY_W, KEY_M, KEY_F12, KEY_KP_8]:
			if SkillKeys.refusal(_k(code)) == "":
				out.append(_k(code, mods))
		for button: int in range(3, SkillKeys.LAST_BUTTON + 1):
			out.append(_m(button, mods))
	return out


# --- Paneles ----------------------------------------------------------------------------------

func _push(key: Vector3i, pressed: bool = true) -> void:
	_tree.root.push_input(_event(key, pressed))


func _test_panel() -> void:
	var sp := SettingsPanel.new()
	_tree.root.add_child(sp)
	sp.open_panel()
	await _tree.process_frame
	_check.call(sp.get_combined_minimum_size().y <= 340.0 and sp.extra_button.text == "No", "Ajustes: cabe en la pantalla (%s)" % sp.get_combined_minimum_size())
	_check.call(_tree.root.gui_get_focus_owner() == sp.sliders["Master"], "Ajustes: el teclado tiene por dónde empezar")
	sp.extra_button.pressed.emit()
	_check.call(SkillKeys.extra_enabled() and sp.extra_button.text == "Sí", "Ajustes: el botón enciende la barra")
	sp.keys_button.pressed.emit()
	var kp: KeybindPanel = sp.keybind_panel
	await _tree.process_frame
	_check.call(kp.visible and kp.key_buttons.size() == 12 and SCREEN.grow(-4.0).encloses(kp._card.get_global_rect()), "Teclas: se abre y cabe (%s)" % kp._card.get_global_rect())
	_check.call(_tree.root.gui_get_focus_owner() == kp.key_buttons[0], "Teclas: el foco va al primer hueco")

	kp.key_buttons[6].pressed.emit()
	_check.call(kp.is_waiting() and kp.key_buttons[6].text == KeybindPanel.WAITING, "Teclas: espera una tecla")
	_push(_k(KEY_I))
	_check.call(kp.is_waiting() and kp._message.text.contains("inventario") and SkillKeys.key_of(6) == _k(KEY_Z), "Teclas: la del inventario se rechaza y sigue esperando")
	_push(_k(KEY_ESCAPE))
	_check.call(not kp.is_waiting() and kp.visible and SkillKeys.key_of(6) == _k(KEY_Z), "Teclas: Esc cancela sin cerrar")
	kp.key_buttons[6].pressed.emit()
	_push(_k(KEY_CTRL, SkillKeys.CTRL))
	_check.call(kp.is_waiting() and kp.key_buttons[6].text == "Ctrl+…", "Teclas: Ctrl espera compañía")
	_push(_k(KEY_Q, SkillKeys.CTRL))
	_check.call(not kp.is_waiting() and SkillKeys.key_of(6) == _k(KEY_Q, SkillKeys.CTRL) and kp.key_buttons[6].text == "Ctrl+Q", "Teclas: combinación asignada")
	kp.key_buttons[7].pressed.emit()
	_push(_m(MOUSE_BUTTON_WHEEL_DOWN))
	_check.call(SkillKeys.key_of(7) == _m(MOUSE_BUTTON_WHEEL_DOWN), "Teclas: rueda asignada")
	kp.key_buttons[8].pressed.emit()
	_push(_k(KEY_X))
	_check.call(SkillKeys.key_of(8) == _k(KEY_X) and SkillKeys.key_of(0) == _k(KEY_N) and kp.key_buttons[0].text == "N" and kp._message.text.contains("Habilidad 1"), "Teclas: choque con otra habilidad, se intercambian y se dice")
	kp.key_buttons[8].pressed.emit()
	_push(_k(KEY_DELETE))
	_check.call(SkillKeys.key_of(8) == SkillKeys.NONE and kp.key_buttons[8].text == "Sin tecla", "Teclas: Supr la quita")
	kp.key_buttons[9].grab_focus()
	_push(_k(KEY_DELETE))
	_check.call(SkillKeys.key_of(9) == SkillKeys.NONE, "Teclas: Supr también sobre la casilla con el foco")
	kp.restore_button.pressed.emit()
	_check.call(_all_default() and SkillKeys.extra_enabled(), "Teclas: Restaurar")
	var hits: Array[int] = [0]
	sp.closed.connect(func() -> void: hits[0] += 1)
	_push(_k(KEY_ESCAPE))
	_check.call(not kp.visible and sp.visible and hits[0] == 0 and _tree.root.gui_get_focus_owner() == sp.keys_button, "Teclas: Esc vuelve a Ajustes y al botón")
	sp.keys_button.pressed.emit()
	sp.close_panel()
	sp.open_panel()
	_check.call(hits[0] == 1 and not kp.visible, "Ajustes: al cerrar se lleva el panel de teclas")
	sp.free()
	SkillKeys.set_extra_enabled(false)
