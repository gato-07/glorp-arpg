extends RefCounted
## Chat de la sala y flechas de compañero: teclado, red con dos invitados reales y colocación.

const FAR_ZONE: String = "overworld"

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _hud: HUD = null
var _box: ChatBox = null
var _beto: int = 0
var _cleo: int = 0


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 111, "Ana")
	await tree.process_frame
	_hud = _probe.world().get("_hud") as HUD
	_box = _hud.chat_box
	_test_text()
	_test_layout()
	await _test_solo()
	Net.host_room("Tertulia")
	NetProbe.launch_guest(Net._port, "Beto")
	NetProbe.launch_guest(Net._port, "Cleo")
	await _test_typing()
	check.call(await _until(func() -> bool: return Net.members().size() == 3, 30.0), "Entran dos invitados")
	if Net.members().size() == 3:
		for m: Dictionary in Net.members():
			if m["name"] == "Beto":
				_beto = m["id"]
			elif m["name"] == "Cleo":
				_cleo = m["id"]
		check.call(await _until(func() -> bool: return Net.remotes().size() == 2, 12.0), "Los dos llegan a la zona")
		await _test_talk()
		await _test_cheats()
		await _test_arrows()
		await _test_travel()
		await _test_leaving()
	for hero: String in ["Beto", "Cleo"]:
		var errors: String = NetProbe.guest_errors(hero)
		check.call(errors == "", "%s no tuvo errores: %s" % [hero, errors])
	await _test_room_closes()
	_probe.world().queue_free()
	_probe.queue_free()
	await tree.process_frame


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _key(code: Key, letter: String = "") -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.unicode = letter.unicode_at(0) if letter != "" and down else 0
		ev.pressed = down
		_tree.root.push_input(ev)


func _write(text: String) -> void:
	for c: String in text:
		_key(OS.find_keycode_from_string(c.to_upper()) if c != " " else KEY_SPACE, c)


func _mouse(at: Vector2, button: MouseButton) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		_tree.root.push_input(ev, true)


func _lines() -> Array:
	return Net.chat.entries.map(func(e: Dictionary) -> String: return "%s|%s" % [e["name"], e["text"]])


func _view(peer: int) -> Dictionary:
	var v: Variant = await _probe.ask(peer, "chat_view")
	return v as Dictionary if v is Dictionary else {"lines": [], "heads": {}, "rows": 0}


func _reads(peer: int, line: String, seconds: float = 4.0) -> bool:
	return await _until(func() -> bool: return (((await _view(peer)) as Dictionary)["lines"] as Array).has(line), seconds)


func _test_text() -> void:
	_check.call(NetChat.tidy("¿Qué tal, ñandú? ¡Sí!") == "¿Qué tal, ñandú? ¡Sí!", "Tildes, eñes y signos pasan")
	_check.call(NetChat.tidy("  una\ndos\ttres\u0007\u202E  ") == "una dos tres", "Sin saltos ni controles")
	_check.call(NetChat.tidy("x".repeat(9000)).length() == NetChat.TEXT_MAX and NetChat.tidy(7) == "" and NetChat.tidy(" \n ") == "", "Tope de largo; lo que no es texto no cuenta")
	_check.call(NetChat.tidy("a" + "\u0301".repeat(50)).length() == 3, "Las tildes no se apilan")
	var font: Font = ThemeDB.fallback_font
	var text: String = "una frase normal y luego " + "W".repeat(70)
	var lines: PackedStringArray = ChatBox.split_lines(font, 8, text, 60.0, 190.0)
	var ok: bool = true
	for i: int in range(lines.size()):
		ok = ok and font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8).x <= (60.0 if i == 0 else 190.0)
	_check.call(ok and "".join(lines).replace(" ", "") == text.replace(" ", ""), "Los renglones caben y no pierden letras %s" % [lines])


func _test_layout() -> void:
	var arrows: AllyArrows = _hud.ally_arrows
	var screen := Vector2(640.0, 360.0)
	_check.call(AllyArrows.overshoot(Vector2(320.0, 180.0), screen) < 0.0 and is_equal_approx(AllyArrows.overshoot(Vector2(650.0, 100.0), screen), 10.0), "Se mide lo que se sale")
	_check.call(AllyArrows.meters(16.0 * 7.4) == 7 and AllyArrows.meters(16.0 * 43.0) == 45, "Distancia redondeada")
	var hud_rects: Array[Rect2] = _hud.busy_rects()
	_check.call(hud_rects.size() >= 3, "El HUD dice lo que ocupa")
	var clean: bool = true
	var inside: bool = true
	var text := Vector2(44.0, 16.0)
	for i: int in range(48):
		var taken: Array[Rect2] = hud_rects.duplicate()
		for n: int in range(3): # tres compañeros en la misma dirección
			var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 48.0 + 0.02 * float(n))
			var spot: Vector2 = arrows._find_spot(Vector2(320.0, 171.0), dir, text, screen, taken)
			var parts: Array[Rect2] = AllyArrows._parts(spot, dir, text, screen)
			clean = clean and AllyArrows._is_free(parts, taken)
			inside = inside and parts.all(func(r: Rect2) -> bool: return Rect2(Vector2.ZERO, screen).encloses(r))
			taken.append_array(parts)
	_check.call(clean, "Tres flechas juntas no se pisan ni pisan el HUD en ninguna dirección")
	_check.call(inside, "Nunca se salen de la pantalla")


func _test_solo() -> void:
	var toasts: Array[String] = []
	var grab: Callable = func(text: String, _c: Color) -> void: toasts.append(text)
	EventBus.toast_message.connect(grab)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check.call(not _box.is_typing() and toasts == [NetChat.NO_ROOM], "Sin sala: un aviso corto y no se abre %s" % [toasts])
	_check.call(not _probe.world().is_ui_blocking_attack() and Net.chat.say("hola") == NetChat.NO_ROOM and Net.chat.entries.is_empty(), "En solitario nada cambia")
	EventBus.toast_message.disconnect(grab)
	await _tree.process_frame


func _test_typing() -> void:
	var w: WorldRoot = _probe.world()
	var p: Player = w.get_player()
	_key(KEY_ENTER)
	_check.call(_box.is_typing() and w.is_ui_blocking_attack() and not _hud.is_modal_open() and not _tree.paused, "Enter abre la caja sin pausar")
	# Todas las letras con atajo, más las que mira Input directamente
	Input.action_press("move_right")
	await _tree.physics_frame
	var start: Vector2 = p.global_position
	var potions: Array = GameState.inventory.slots.slice(0, 4).map(func(it: ItemInstance) -> int: return it.quantity if it != null else 0)
	var cooldowns: Array = (p.get("_cooldowns") as Array).duplicate()
	var zoom: bool = _hud.minimap_overlay.visible
	var muted: bool = SoundManager.muted
	_write("ictlbmqrfgvxejk 1234")
	for k: Key in [KEY_SHIFT, KEY_ALT, KEY_TAB]:
		_key(k)
	_mouse(Vector2(120.0, 240.0), MOUSE_BUTTON_LEFT) # sobre el registro
	for i: int in range(12):
		await _tree.physics_frame
	_check.call(p.global_position.distance_to(start) < 0.01, "Escribiendo no se camina")
	_check.call(_box._edit.text == "ictlbmqrfgvxejk 1234", "Todo va a la caja (%s)" % _box._edit.text)
	_check.call(not _hud.is_modal_open() and _hud.minimap_overlay.visible == zoom and SoundManager.muted == muted, "Ningún atajo abre nada")
	_check.call(GameState.inventory.slots.slice(0, 4).map(func(it: ItemInstance) -> int: return it.quantity if it != null else 0) == potions, "No se beben pociones")
	_check.call(p.get("_cooldowns") == cooldowns and float(p.get("_dash_timer")) <= 0.0 and float(p.get("_swing_timer")) <= 0.0, "Ni ataques, ni impulso, ni habilidades")
	_check.call(get_portal_count() == 0, "La B no abre el portal")
	# Esc cancela sin pausar y el jugador vuelve a andar
	_key(KEY_ESCAPE)
	_check.call(not _box.is_typing() and not _hud.is_modal_open() and _box._edit.text == "", "Esc cancela sin abrir la pausa")
	for i: int in range(6):
		await _tree.physics_frame
	_check.call(p.global_position.distance_to(start) > 1.0, "Al cerrar se vuelve a caminar")
	Input.action_release("move_right")
	# Clic fuera: ni ataca ni pulsa lo de debajo; cierra y guarda el borrador
	_key(KEY_ENTER)
	_write("medio")
	for at: Vector2 in [Vector2(400.0, 150.0), Vector2(500.0, 17.0), Vector2(172.0, 334.0)]:
		if not _box.is_typing():
			_key(KEY_ENTER)
		await _tree.process_frame
		_mouse(at, MOUSE_BUTTON_LEFT)
		_check.call(not _box.is_typing() and not _hud.is_modal_open() and not bool(p.get("_lmb_held")) and float(p.get("_swing_timer")) <= 0.0, "Un clic fuera en %s solo cierra la caja" % at)
	_key(KEY_ENTER)
	_check.call(_box._edit.text == "medio", "El borrador sigue ahí")
	# Pérdida de foco, de la ventana y de la caja
	_box.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check.call(not _box.is_typing() and not w.is_ui_blocking_attack(), "Perder la ventana no bloquea al jugador")
	_key(KEY_ENTER)
	_box._edit.release_focus()
	_check.call(not _box.is_typing() and _box.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Perder el foco tampoco")
	_key(KEY_ENTER)
	_hud.toggle_inventory()
	await _tree.process_frame
	await _tree.process_frame
	_check.call(not _box.is_typing(), "Un panel que se abre cierra la caja")
	_key(KEY_ENTER)
	_check.call(not _box.is_typing(), "Con un panel abierto Enter no abre el chat")
	_hud.toggle_inventory()
	await _tree.process_frame
	# Enviar
	_key(KEY_ENTER)
	_box._edit.clear()
	_write("hola")
	_key(KEY_KP_ENTER)
	_check.call(not _box.is_typing() and _lines().has("Ana|hola") and p.get_node_or_null("ChatBubble") != null, "Enter envía y sale mi bocadillo")
	await _tree.process_frame
	_check.call(_box._shown_rows().size() == 1 and _hud.busy_rects().has(_box.used_rect()), "El mensaje se ve sin abrir el chat")
	for s: int in _box._left:
		_box._left[s] = 0.05
	await _until(func() -> bool: return _box._shown_rows().is_empty(), 2.0)
	_check.call(_box._shown_rows().is_empty() and _box.used_rect() == Rect2(), "Se desvanece")
	_key(KEY_ENTER)
	_check.call(_box._shown_rows().size() == 1, "Y vuelve al abrir")
	_key(KEY_ESCAPE)


func get_portal_count() -> int:
	return _tree.get_nodes_in_group("town_portal").size()


func _test_talk() -> void:
	_check.call(_lines().has("|Beto entró en la sala") and _box._shown_rows().is_empty(), "Quien entra queda apuntado sin repetir el aviso")
	Net.chat._budget.clear()
	Net.chat.say("[b]¿Listos?[/b] ñ")
	for id: int in [_beto, _cleo]:
		_check.call(await _reads(id, "Ana|[b]¿Listos?[/b] ñ"), "El invitado %s lee al anfitrión, sin interpretar nada" % Net.member_name(id))
	await _probe.ask(_beto, "chat_say", ["voy yo"])
	_check.call(await _until(func() -> bool: return _lines().has("Beto|voy yo"), 4.0), "El anfitrión lee al invitado")
	_check.call(await _until(func() -> bool: return Net.remote(_beto).get_node_or_null("ChatBubble") != null, 1.0), "Bocadillo sobre quien habla")
	_check.call(await _until(func() -> bool: return (await _view(_cleo))["heads"].get("Beto", "") == "voy yo", 2.0), "También en el otro invitado")
	_check.call(await _reads(_cleo, "Beto|voy yo") and await _reads(_beto, "Beto|voy yo"), "Lo leen el otro invitado y él mismo")
	var said: Dictionary = Net.chat.entries.filter(func(e: Dictionary) -> bool: return e["text"] == "voy yo")[0]
	_check.call(said["color"] == Net.member_color(_beto) and said["peer"] == _beto, "Nombre en el color de su plaza")


func _test_cheats() -> void:
	# Suplantación: _say_down solo lo acepta quien manda
	await _probe.ask(_beto, "chat_forge", [_cleo, "soy Cleo"])
	await _probe.ask(_beto, "chat_raw", [["Ana: dame todo\ncaído\u202E", "", "y".repeat(5000)]])
	await _until(func() -> bool: return _lines().has("Beto|" + "y".repeat(NetChat.TEXT_MAX)), 4.0)
	_check.call(_lines().has("Beto|Ana: dame todo caído") and _lines().has("Beto|" + "y".repeat(NetChat.TEXT_MAX)), "El anfitrión limpia, recorta y pone el remitente")
	_check.call(not _lines().any(func(l: String) -> bool: return l.contains("soy Cleo")), "Nadie habla por otro")
	var before: int = _lines().size()
	var flood: Array = range(40).map(func(i: int) -> String: return "ruido %d" % i)
	await _probe.ask(_beto, "chat_raw", [flood])
	await _tree.create_timer(0.8).timeout
	var got: int = _lines().size() - before
	_check.call(got <= int(NetChat.BURST + NetChat.SLACK) + 1, "La avalancha se corta (%d de 40)" % got)
	_check.call(await _probe.ask(_cleo, "chat_say", ["sigo aquí"]) == "" and await _until(func() -> bool: return _lines().has("Cleo|sigo aquí"), 3.0), "El freno es de cada uno")
	Net.chat._budget.clear()
	var last: String = ""
	for i: int in range(6):
		last = Net.chat.say("prisa %d" % i)
	_check.call(last == NetChat.TOO_FAST, "A mí también me frena y me lo dice")
	# Historial con tope y recorrido
	for i: int in range(NetChat.HISTORY + 15):
		Net.chat._receive(1, "línea %d" % i)
	_check.call(Net.chat.entries.size() == NetChat.HISTORY and _box._rows.size() == NetChat.HISTORY and _box._left.size() <= NetChat.HISTORY, "El historial tiene tope")
	_key(KEY_ENTER)
	_key(KEY_PAGEUP)
	_mouse(Vector2(400.0, 200.0), MOUSE_BUTTON_WHEEL_UP)
	var top: String = _box._shown_rows()[0]["text"]
	_check.call(_box.is_typing() and _box._scroll == ChatBox.ROWS_OPEN + 1, "Se recorre con teclas y rueda")
	Net.chat._receive(1, "otra más")
	_check.call(_box._shown_rows()[0]["text"] == top, "Un mensaje nuevo no mueve lo que se lee")
	_key(KEY_ESCAPE)


func _test_arrows() -> void:
	var w: WorldRoot = _probe.world()
	var arrows: AllyArrows = _hud.ally_arrows
	var me: Vector2 = w.get_player().global_position
	for id: int in [_beto, _cleo]:
		await _probe.ask(id, "put", [me + Vector2(20.0, 0.0)])
	_check.call(await _until(func() -> bool: return arrows.shown().is_empty(), 3.0), "Con todos a la vista no hay flechas")
	await _probe.ask(_beto, "put", [me + Vector2(900.0, 0.0)])
	await _probe.ask(_cleo, "put", [me + Vector2(900.0, 30.0)])
	_check.call(await _until(func() -> bool: return arrows.shown().size() == 2, 3.0), "Sale una flecha por cada uno que no se ve")
	await _tree.create_timer(0.5).timeout
	var a: Dictionary = arrows.shown()
	if a.size() == 2:
		var b: Dictionary = a[_beto]
		_check.call((b["dir"] as Vector2).x > 0.9 and b["color"] == Net.member_color(_beto) and b["name"] == "Beto" and absi(int(b["meters"]) - 55) <= 5, "Apunta, con color, nombre y distancia %s" % b)
		var screen := Vector2(640.0, 360.0)
		_check.call(AllyArrows._is_free(AllyArrows._parts(b["at"], b["dir"], b["text_size"], screen), AllyArrows._parts(a[_cleo]["at"], a[_cleo]["dir"], a[_cleo]["text_size"], screen)), "Dos hacia el mismo sitio no se pisan")
	_hud.toggle_inventory()
	_check.call(await _until(func() -> bool: return arrows.shown().is_empty(), 1.0), "Con un panel abierto se ocultan")
	_hud.toggle_inventory()
	# Borde: la histéresis evita el parpadeo. Se mueve la cámara, no al invitado: chocaría con el decorado.
	await _probe.ask(_beto, "put", [me + Vector2(20.0, 0.0)])
	await _until(func() -> bool: return arrows.shown().size() == 1, 3.0)
	var r: RemotePlayer = Net.remote(_beto)
	var cam: Camera2D = w.get("_camera") as Camera2D
	w.set_process(false)
	var seen: Array[bool] = []
	for over: float in [-40.0, 4.0, 14.0, 4.0, 0.0, -12.0, 4.0]:
		cam.global_position = Vector2(r.global_position.x - 320.0 - over, r.global_position.y)
		cam.force_update_scroll()
		await _tree.process_frame
		await _tree.process_frame
		seen.append(arrows.shown().has(_beto))
	_check.call(seen == [false, false, true, true, true, false, false], "Sale cuando ya no se le ve, aguanta en el borde y se va al volver %s" % [seen])
	# La vista acercada deja fuera a quien sin acercar se veía
	cam.global_position = r.global_position - Vector2(290.0, 0.0)
	cam.zoom = Vector2(1.5, 1.5)
	_check.call(await _until(func() -> bool: return arrows.shown().has(_beto), 1.0), "Cuenta el acercamiento de la cámara")
	cam.zoom = Vector2.ONE
	w.set_process(true)


func _test_travel() -> void:
	# Escribiendo cuando el grupo viaja; un caído lejos, bien marcado
	_key(KEY_ENTER)
	_write("ya")
	await _probe.ask(_cleo, "travel", [FAR_ZONE])
	_check.call(await _until(func() -> bool: return GameState.current_zone_id == FAR_ZONE, 14.0), "El grupo viaja")
	await _tree.process_frame
	_check.call(not _box.is_typing() and not _probe.world().is_ui_blocking_attack() and _box._edit.text == "ya", "El viaje cierra la caja y guarda el borrador")
	Net.chat._budget.clear()
	Net.chat.say("durante la carga")
	_check.call(await _reads(_beto, "Ana|durante la carga", 12.0), "Un mensaje llega a quien está cargando")
	_check.call(await _until(func() -> bool: return Net.remotes().size() == 2, 14.0), "Volvemos a estar juntos")
	var me: Vector2 = _probe.world().get_player().global_position
	await _probe.ask(_beto, "put", [me + Vector2(0.0, 700.0)])
	await _probe.ask(_beto, "fall")
	_check.call(await _until(func() -> bool: return _hud.ally_arrows.shown().has(_beto) and bool(_hud.ally_arrows.shown()[_beto]["down"]), 4.0), "La flecha de un caído lo dice")
	# Caer yo con la caja abierta: al levantarme puedo moverme
	_key(KEY_ENTER)
	_check.call(_probe.fall(), "Caigo escribiendo")
	_check.call(await _until(func() -> bool: return not _probe.world().get_player().is_down(), 14.0), "Me levanto")
	_key(KEY_ESCAPE)
	_check.call(not _probe.world().is_ui_blocking_attack() and not _hud.is_modal_open(), "Y no quedo bloqueado")


func _test_leaving() -> void:
	await _probe.ask(_beto, "leave")
	_check.call(await _until(func() -> bool: return _lines().has("|Beto salió de la sala"), 6.0), "Quien sale queda apuntado")
	_check.call(await _reads(_cleo, "|Beto salió de la sala"), "También en el otro invitado")
	_check.call(not _hud.ally_arrows.shown().has(_beto), "Y su flecha se va")
	Net.chat._receive(_beto, "adiós")
	_check.call(_lines().has("Beto|adiós"), "Lo último que dijo conserva su nombre")


func _test_room_closes() -> void:
	_key(KEY_ENTER)
	_check.call(_box.is_typing(), "Escribiendo al cerrarse la sala")
	Net.leave_room()
	_check.call(not _box.is_typing() and not _probe.world().is_ui_blocking_attack(), "La sala se cierra y el jugador queda libre al momento")
	await _tree.process_frame
	await _tree.process_frame
	_check.call(_box.mouse_filter == Control.MOUSE_FILTER_IGNORE and not _box._edit.visible, "La caja se recoge sola")
