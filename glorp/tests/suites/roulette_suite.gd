extends RefCounted
## Ruleta de Bibb: tablero, pagos exactos, dinero, recorrido de la bola, tapete y panel.

const SAVE_DIR: String = "user://test_roulette_chars"

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_board()
	_test_payouts()
	_test_limits()
	_test_money()
	_test_save()
	_test_wheel()
	_test_table()
	_test_art_and_sound()
	await _test_panel()
	await _test_input()
	await _test_room()
	GameState.start_new_run(777)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _test_board() -> void:
	_check.call(Roulette.WHEEL.size() == 37 and range(37).all(func(n: int) -> bool: return Roulette.WHEEL.count(n) == 1), "La rueda lleva del 0 al 36, una vez cada uno")
	_check.call(Roulette.WHEEL.slice(0, 5) == [0, 32, 15, 19, 4] and Roulette.WHEEL[-1] == 26, "Orden europeo: el 0 entre el 26 y el 32")
	var alternate: bool = true
	for i: int in range(1, 36):
		alternate = alternate and Roulette.color_of(Roulette.WHEEL[i]) != Roulette.color_of(Roulette.WHEEL[i + 1])
	_check.call(alternate and Roulette.REDS.size() == 18 and Roulette.color_of(0) == "zero", "Rojo y negro se alternan; el cero no es ninguno")
	# Colores de verdad: hasta el 10 y del 19 al 28 los impares son rojos; en el resto, los pares
	var right: bool = true
	for n: int in range(1, 37):
		var odd_red: bool = n <= 10 or (n >= 19 and n <= 28)
		right = right and Roulette.is_red(n) == ((n % 2 == 1) == odd_red)
	_check.call(right, "Los colores son los de la ruleta real")
	_check.call(Roulette.number_at(0, 0) == 3 and Roulette.number_at(2, 0) == 1 and Roulette.number_at(0, 11) == 36 and Roulette.number_at(2, 11) == 34, "Tapete de 3 filas por 12")


func _test_payouts() -> void:
	var pays: Dictionary = {1: 35, 2: 17, 3: 11, 4: 8, 6: 5, 12: 2, 18: 1}
	var count: Dictionary = {}
	var exact: bool = true
	var paid_right: bool = true
	for id: String in Roulette.spots():
		var numbers: Array[int] = Roulette.numbers_of(id)
		count[numbers.size()] = int(count.get(numbers.size(), 0)) + 1
		paid_right = paid_right and Roulette.payout(id) == int(pays[numbers.size()])
		# Una Esquirla a esa casilla, con los 37 números: vuelven 36
		var back: int = 0
		for n: int in range(37):
			back += Roulette.winnings({id: 1}, n)
		exact = exact and back == 36
	_check.call(paid_right, "35, 17, 11, 8, 5, 2 y 1 a 1")
	_check.call(exact, "Las %d apuestas devuelven 36 de cada 37, contadas número a número" % Roulette.spots().size())
	_check.call(count == {1: 37, 2: 60, 3: 14, 4: 23, 6: 11, 12: 6, 18: 6}, "37 plenos, 60 caballos, 14 calles, 23 cuadros, 11 seisenas (%s)" % count)
	var zero_out: bool = true
	for id: String in Roulette.OUTSIDE_NAMES:
		zero_out = zero_out and not Roulette.numbers_of(id).has(0) and Roulette.winnings({id: 10}, 0) == 0
	_check.call(zero_out, "Con el cero pierden todas las de fuera")
	_check.call(Roulette.numbers_of("red").size() + Roulette.numbers_of("black").size() == 36 and Roulette.numbers_of("c0")[1] == 4 and Roulette.numbers_of("d2")[0] == 25, "Colores, columnas y docenas cubren lo suyo")
	_check.call(Roulette.spot_name("14-15-17-18") == "Cuadro 14-15-17-18" and Roulette.spot_name("7") == "Pleno 7" and Roulette.spot_name("0-1-2") == "Calle 0-1-2" and Roulette.spot_name("d0") == "Primera docena", "Cada apuesta por su nombre")


func _test_limits() -> void:
	GameState.start_new_run(801)
	GameState.level = 1
	GameState.shards = 5000
	var top: int = Casino.table_max()
	var bad: Array[Dictionary] = [
		{"17": -5}, {"17": 0}, {"37": 5}, {"": 5}, {"17-20-99": 5}, {"1-36": 5}, {17: 5}, {"17": 5.0}, {"17": "5"}, {"17": null},
		{"17": 100, "red": -50}, {"17": 9223372036854775807, "red": 9223372036854775807},
	]
	var refused: bool = true
	for bets: Dictionary in bad:
		var res: Dictionary = Roulette.spin(bets, _rng(1))
		refused = refused and not bool(res["ok"]) and GameState.shards == 5000
	_check.call(refused, "Apuestas negativas, inventadas o de otro tipo: no se gira ni se cobra")
	_check.call(str(Roulette.spin({})["why"]) == "empty", "Sin fichas no se gira")
	_check.call(str(Roulette.spin({"red": top, "17": 1})["why"]) == "limit" and str(Roulette.spin({"red": top + 1})["why"]) == "limit" and GameState.shards == 5000, "El tope es del giro entero")
	_check.call(bool(Roulette.settle({"red": top - 10, "17": 10}, 2)["ok"]) and GameState.shards == 5000 - top, "Justo el tope sí vale")
	GameState.shards = 50
	_check.call(str(Roulette.spin({"red": 30, "black": 30})["why"]) == "poor" and GameState.shards == 50, "No se apuesta más de lo que se tiene")
	_check.call(bool(Roulette.settle({"red": 50}, 0)["ok"]) and GameState.shards == 0, "Sí todo lo que se tiene")
	GameState.shards = 50
	_check.call(not bool(Roulette.settle({"red": 10}, 37)["ok"]) and not bool(Roulette.settle({"red": 10}, -1)["ok"]) and GameState.shards == 50, "Un número que no existe no cobra")


func _test_money() -> void:
	GameState.start_new_run(802)
	GameState.level = 9
	GameState.shards = 1000
	var res: Dictionary = Roulette.settle({"17": 10, "14-17": 10, "red": 20, "d1": 5}, 17)
	_check.call(int(res["won"]) == 360 + 180 + 15 and GameState.shards == 1000 - 45 + 555, "Al 17: pleno, caballo y docena pagan; el rojo no")
	_check.call(res["hits"] == ["17", "14-17", "d1"] and int(res["cost"]) == 45, "Dice qué apuestas han acertado")

	GameState.shards = 10000000
	var r: RandomNumberGenerator = _rng(2711)
	var ids: Array = Roulette.spots().keys()
	var expected: int = GameState.shards
	var exact: bool = true
	var seen: Dictionary = {}
	for i: int in range(6000):
		var bets: Dictionary = {}
		for k: int in range(1 + i % 4):
			bets[ids[r.randi_range(0, ids.size() - 1)]] = Casino.chip(k % 2)
		res = Roulette.spin(bets, r)
		expected += int(res["won"]) - int(res["cost"])
		exact = exact and bool(res["ok"]) and GameState.shards == expected
		seen[int(res["number"])] = int(seen.get(int(res["number"]), 0)) + 1
	_check.call(exact, "6000 giros: el saldo cuadra en todos")
	# Chi cuadrado con 36 grados de libertad: 80 deja fuera menos de 1 entre 10 000
	var chi: float = 0.0
	for n: int in range(37):
		chi += pow(float(seen.get(n, 0)) - 6000.0 / 37.0, 2.0) / (6000.0 / 37.0)
	_check.call(chi < 80.0, "Los 37 números salen por igual (chi %.1f)" % chi)


func _wipe_saves() -> void:
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for f: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(f))


func _test_save() -> void:
	var old_dir: String = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_wipe_saves()
	var id: String = SaveManager.create_character("Ludo", {})
	for number: int in [17, 18]:
		GameState.shards = 1000
		var due: int = 990 + (360 if number == 17 else 0)
		Roulette.settle({"17": 10}, number)
		SaveManager.release_current() # como si se apagara el juego a media animación
		GameState.start_new_run(1)
		_check.call(SaveManager.load_character(id) and GameState.shards == due, "El giro al %d queda guardado al instante" % number)
	SaveManager.release_current()
	_wipe_saves()
	SaveManager.save_dir = old_dir


func _test_wheel() -> void:
	var w := RouletteWheel.new()
	var landed_at: Array[int] = []
	w.landed.connect(func() -> void: landed_at.append(w.number_under_ball()))
	var steps: Array[float] = [1.0 / 60.0, 1.0 / 144.0, 0.21, 9.0]
	var on_spot: bool = true
	var stays: bool = true
	var smooth: bool = true
	var against: bool = true
	for n: int in range(37):
		w.start(n, n)
		var before: Vector3 = w.ball_state()
		var turned: float = 0.0
		var dt: float = steps[n % steps.size()]
		for i: int in range(3000):
			var ball: Vector3 = w.ball_state()
			var rolling: bool = w.is_rolling()
			var wheel_at: float = w._angle
			w.tick(dt)
			if not w.spinning:
				break
			if dt < 0.1:
				var now: Vector3 = w.ball_state()
				# Sin saltos: ni de sitio ni de altura entre dos fotogramas
				var moved: float = RouletteArt.project(ball.x, ball.y).distance_to(RouletteArt.project(now.x, now.y))
				smooth = smooth and moved < (2200.0 if rolling else 420.0) * dt + 0.5 and absf(now.z - ball.z) < 260.0 * dt + 0.5
				if rolling and w.is_rolling():
					turned += now.x - ball.x
					against = against and now.x < ball.x and w._angle > wheel_at
		on_spot = on_spot and not w.spinning and w.number_under_ball() == n and is_equal_approx(w.ball_state().y, RouletteArt.R_POCKET)
		if dt < 0.1:
			against = against and turned < -TAU * 4.5
		smooth = smooth and is_equal_approx(before.y, RouletteArt.R_TRACK)
		for i: int in range(30):
			w.tick(0.37)
		stays = stays and w.number_under_ball() == n
	_check.call(on_spot and landed_at == range(37), "La bola acaba en su número, los 37, a cualquier velocidad de juego")
	_check.call(stays, "Y se queda en su casilla mientras la rueda sigue girando")
	_check.call(against, "La bola corre al revés que la rueda, casi cinco vueltas o más")
	_check.call(smooth, "Sale de la pista y nunca da un salto brusco")
	var routes: bool = true
	for route: int in range(RouletteWheel.HOPS.size()):
		w.start(5, route)
		routes = routes and w.duration() < 6.0 and w.duration() > 4.0
		w.finish()
		routes = routes and w.number_under_ball() == 5
	_check.call(routes, "Todos los rebotes duran entre 4 y 6 s y terminan igual")
	w.start(20)
	w.tick(0.5)
	w.rush()
	w.tick(RouletteWheel.RUSH_TIME + 0.05)
	_check.call(not w.spinning and w.number_under_ball() == 20, "Acelerado, termina en medio segundo y en el mismo número")
	w.start(21)
	w.rush()
	w.rush()
	_check.call(not w.spinning and w.number_under_ball() == 21, "Con dos toques termina ya")
	w.free()


func _test_table() -> void:
	# Cada apuesta se alcanza pinchando justo donde se apila su ficha
	var all_hit: bool = true
	var missing: Array[String] = []
	var spots: Dictionary = {}
	for id: String in RouletteTable.anchors():
		var at: Vector2 = RouletteTable.anchors()[id]
		if RouletteTable.spot_at(at) != id:
			missing.append(id)
		spots[at] = true
	all_hit = missing.is_empty()
	_check.call(all_hit and spots.size() == Roulette.spots().size(), "Todas las apuestas se pinchan donde va su ficha, sin repetir sitio (%s)" % [missing])
	var area: Dictionary = {}
	var valid: bool = true
	for y: int in range(RouletteArt.TABLE.y):
		for x: int in range(RouletteArt.TABLE.x):
			var id: String = RouletteTable.spot_at(Vector2(x, y) + Vector2(0.5, 0.5))
			valid = valid and (id == "" or Roulette.has_spot(id))
			area[id] = int(area.get(id, 0)) + 1
	_check.call(valid, "Ningún punto del tapete da una apuesta que no existe")
	var least: int = 9999
	for id: String in Roulette.spots():
		least = mini(least, int(area.get(id, 0)))
	_check.call(least >= 80, "La zona más pequeña mide %d píxeles de juego" % least)
	_check.call(RouletteTable.spot_at(Vector2(-3, 5)) == "" and RouletteTable.spot_at(Vector2(10, 100)) == "" and RouletteTable.spot_at(Vector2(5000, 5000)) == "", "Fuera de las casillas no hay nada")

	# Con las flechas se llega a cualquier casilla
	var t := RouletteTable.new()
	var reached: Dictionary = {"17": true}
	var queue: Array[String] = ["17"]
	while not queue.is_empty():
		var from: String = queue.pop_front()
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			t.spot = from
			t.move_cursor(dir)
			if not reached.has(t.spot):
				reached[t.spot] = true
				queue.append(t.spot)
	var lost: Array = Roulette.spots().keys().filter(func(id: String) -> bool: return not reached.has(id))
	_check.call(lost.is_empty(), "Con el cursor se llega a las %d apuestas (faltan %s)" % [Roulette.spots().size(), lost])
	t.free()


func _test_art_and_sound() -> void:
	# El dibujo del rotor lleva en cada casilla el color de su número
	var strip: Image = RouletteArt.image("strip")
	var painted: bool = true
	for i: int in range(37):
		var c: Color = strip.get_pixel(i * RouletteArt.STRIP_POCKET, 70)
		painted = painted and c.is_equal_approx(_as_stored(RouletteArt.POCKET[Roulette.color_of(Roulette.WHEEL[i])] as Color))
	_check.call(painted, "Las 37 casillas pintadas van en el orden y color de la rueda")
	_check.call(RouletteArt.image("bowl").get_size() == RouletteArt.BOWL and RouletteArt.image("table").get_size() == RouletteArt.TABLE, "Cuenco y tapete a su tamaño")
	RouletteArt.finish()
	RouletteArt.warm()
	_check.call(RouletteArt.is_ready(), "Lo pintado no se vuelve a pintar")
	for id: String in RoulettePanel.SOUNDS:
		_check.call(SoundManager.has_sfx(id) and SoundManager.get_stream(id).data.size() > 1000, "Sonido %s" % id)
	for moment: String in ["open", "spin", "win", "straight", "lose", "poor", "zero"]:
		_check.call(NpcDialogue.pick(NpcDialogue.MERCHANT, "roulette_" + moment) != "", "Bibb comenta %s" % moment)


func _as_stored(c: Color) -> Color:
	return Color8(c.r8, c.g8, c.b8)


func _test_panel() -> void:
	GameState.start_new_run(803)
	GameState.level = 9
	GameState.shards = 1000
	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	EventBus.roulette_requested.emit()
	await _tree.process_frame
	await _tree.process_frame
	var p: RoulettePanel = hud.roulette_panel
	var wheel: RouletteWheel = p.get("_wheel")
	var table: RouletteTable = p.get("_table")
	var display: Label = p.get("_display")
	_check.call(p.visible and p.size == RoulettePanel.PANEL_SIZE and Rect2(0.0, 0.0, 640.0, HUD.PANEL_BOTTOM + 1.0).encloses(Rect2(p.position, p.size)), "El panel cabe sin tapar la consola (%s %s)" % [p.position, p.size])
	for part: Control in [wheel, table, p.get("_spin_btn"), p.get("_repeat_btn"), p.get("_history"), p.get("_speech")]:
		_check.call(p.get_global_rect().encloses(part.get_global_rect()), "%s cabe en el panel (%s)" % [part.name, part.get_rect()])

	# Poner y quitar no cobra
	p.place("17")
	p.set_chip(1)
	p.place("17")
	p.place("14-17")
	_check.call(p.bets() == {"17": 20 + 49, "14-17": 49} and GameState.shards == 1000, "Poner fichas no cobra")
	p.take("17")
	p.take("0")
	_check.call(p.bets() == {"17": 20, "14-17": 49}, "El clic derecho quita la última ficha de esa casilla")
	p.double_bets()
	_check.call(p.bets() == {"17": 40, "14-17": 98}, "Doblar dobla todo")
	p.clear_bets()
	_check.call(p.bets().is_empty() and GameState.shards == 1000, "Limpiar vacía la mesa sin tocar el saldo")
	p.spin()
	_check.call(not p.is_spinning() and display.text == "Pon alguna ficha", "Sin fichas no gira")

	# Texto de lo que cubre
	table.call("_point", "14-15-17-18")
	_check.call((p.get("_hint") as Label).text == "Cuadro 14-15-17-18 · paga 8:1", "Al señalar dice qué cubre y cuánto paga")

	# Giro de verdad
	p.set_chip(0)
	p.place("red")
	p.place("5")
	p.spin()
	var res: Dictionary = p.get("_result")
	_check.call(p.is_spinning() and GameState.shards == 1000 - 40 + int(res["won"]), "Al girar ya está cobrado y pagado")
	_check.call((p.get("_shards_label") as Label).text == "960 Esquirlas", "El saldo no adelanta el premio")
	var held: int = GameState.shards
	p.repeat_bets()
	p.double_bets()
	p.clear_bets()
	p.take("5")
	_check.call(p.bets() == {"red": 20, "5": 20} and GameState.shards == held, "Girando no se toca la mesa")
	p.spin()
	p.spin()
	_check.call(not p.is_spinning() and GameState.shards == held and wheel.number_under_ball() == int(res["number"]), "Volver a pulsar lo acelera, no cobra otra vez, y la bola cae en su número")
	_check.call(p.bets().is_empty(), "Tras el giro la mesa queda limpia")
	p.repeat_bets()
	_check.call(p.bets() == {"red": 20, "5": 20} and GameState.shards == held, "Repetir vuelve a poner lo mismo, sin cobrar")
	p.clear_bets()
	# Subir de nivel encarece las fichas: repetir pone las mismas al precio de ahora
	var level: int = GameState.level
	p.close_panel()
	GameState.level = level + 9
	GameState.shards = 5000
	p.open_panel()
	p.repeat_bets()
	_check.call(p.bets() == {"red": Casino.chip(0), "5": Casino.chip(0)} and Casino.chip(0) > 20, "Repetir usa el valor actual de la ficha")
	p.clear_bets()
	GameState.level = level
	p.close_panel()
	p.open_panel()
	# La palanca avanza una casilla por empujón, aunque tiemble el otro eje
	var spots: Array[String] = []
	for push: Array in [[JOY_AXIS_LEFT_X, 1.0], [JOY_AXIS_LEFT_Y, 0.02], [JOY_AXIS_LEFT_X, 0.99], [JOY_AXIS_LEFT_X, 0.0], [JOY_AXIS_LEFT_X, 1.0]]:
		var ev := InputEventJoypadMotion.new()
		ev.axis = push[0]
		ev.axis_value = push[1]
		p.call("_on_stick", ev)
		spots.append(str((p.get("_table") as RouletteTable).spot))
	_check.call(spots[0] == spots[2] and spots[4] != spots[2], "Un paso por empujón de palanca (%s)" % [spots])

	# A su ritmo
	GameState.shards = 1000
	p.place("5")
	p.play_result(Roulette.settle(p.bets(), 5))
	p.call("_process", 2.0)
	_check.call(p.is_spinning(), "A los 2 s sigue rodando")
	p.call("_process", 4.0)
	_check.call(not p.is_spinning() and display.text == "Cobras 720 (+700)" and GameState.shards == 1700, "Un pleno de 20 cobra 720")
	_check.call((p.get("_past") as Array)[0] == 5 and (p.get("_plaque") as TextureRect).visible, "El 5 encabeza el historial y sale en grande")
	for n: int in range(15):
		p.play_result(Roulette.settle({"red": 1}, n))
		wheel.finish()
	_check.call((p.get("_past") as Array).size() == RoulettePanel.HISTORY and (p.get("_past") as Array)[0] == 14, "El historial guarda los últimos %d" % RoulettePanel.HISTORY)

	# Cerrar a medio giro
	var toasts: Array[String] = []
	var listen := func(text: String, _c: Color) -> void: toasts.append(text)
	EventBus.toast_message.connect(listen)
	GameState.shards = 1000
	p.place("17")
	p.play_result(Roulette.settle(p.bets(), 17))
	hud.call("_handle_escape")
	_check.call(not p.visible and not p.is_spinning() and GameState.shards == 1700 and toasts.size() == 1 and toasts[0].contains("720"), "Cerrar a medio giro conserva el premio y lo cuenta")
	EventBus.roulette_requested.emit()
	_check.call(p.visible and not p.is_spinning() and GameState.shards == 1700 and p.bets().is_empty(), "Reabrir no repite nada")
	p.place("17")
	hud.call("_handle_escape")
	_check.call(GameState.shards == 1700 and toasts.size() == 1, "Cerrar con fichas sin girar no cuesta nada")
	EventBus.toast_message.disconnect(listen)

	# Topes
	EventBus.roulette_requested.emit()
	GameState.shards = 100000
	p.set_chip(3)
	for i: int in range(8):
		p.place("red")
	_check.call(p.bets() == {"red": Casino.table_max()} and display.text == "Tope de la mesa: %d" % Casino.table_max(), "No deja pasar del tope")
	p.double_bets()
	_check.call(p.bets() == {"red": Casino.table_max()}, "Doblar tampoco")
	p.clear_bets()
	GameState.shards = 30
	p.set_chip(0)
	p.place("red")
	p.place("red")
	_check.call(p.bets() == {"red": 20} and display.text == "Te faltan 10 Esquirlas", "Ni poner más de lo que se tiene, y dice cuánto falta")
	GameState.shards = 5 # se gastó en otra parte con la ficha ya puesta
	p.spin()
	_check.call(not p.is_spinning() and GameState.shards == 5, "Si el saldo baja con las fichas puestas, no gira ni cobra")
	hud.queue_free()
	await _tree.process_frame


func _key(p: RoulettePanel, code: Key, echo: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = echo
	p.call("_input", ev)


func _pad(p: RoulettePanel, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	p.call("_input", ev)


func _click(table: RouletteTable, at: Vector2, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.position = at
	ev.pressed = true
	table.call("_gui_input", ev)


func _test_input() -> void:
	GameState.start_new_run(804)
	GameState.level = 1
	GameState.shards = 1000
	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	EventBus.roulette_requested.emit()
	await _tree.process_frame
	var p: RoulettePanel = hud.roulette_panel
	var table: RouletteTable = p.get("_table")
	_click(table, RouletteTable.anchors()["22-23"] as Vector2, MOUSE_BUTTON_LEFT)
	_click(table, RouletteTable.anchors()["black"] as Vector2, MOUSE_BUTTON_LEFT)
	_click(table, RouletteTable.anchors()["black"] as Vector2, MOUSE_BUTTON_RIGHT)
	_check.call(p.bets() == {"22-23": 10}, "Clic izquierdo pone y clic derecho quita")
	p.clear_bets()

	table.spot = ""
	_key(p, KEY_RIGHT)
	_check.call(table.spot == "17" and table.is_keyboard(), "Las flechas sacan el cursor en el centro")
	_key(p, KEY_RIGHT)
	_check.call(table.spot == "17-20", "Un paso a la derecha: el caballo")
	_key(p, KEY_RIGHT, true)
	_check.call(table.spot == "20", "Otro, con la tecla apretada: el número de al lado")
	_key(p, KEY_3)
	_key(p, KEY_E)
	_key(p, KEY_E, true)
	_check.call(p.chip == 2 and p.bets() == {"20": 60}, "3 elige ficha y E la pone, una por pulsación")
	_key(p, KEY_Q)
	_check.call(p.bets().is_empty(), "Q la quita")
	_key(p, KEY_E)
	_key(p, KEY_F)
	_check.call(p.bets() == {"20": 120}, "F dobla")
	_key(p, KEY_SPACE)
	_check.call(p.is_spinning(), "Espacio gira")
	_key(p, KEY_SPACE, true)
	_check.call(p.is_spinning(), "Dejarlo apretado no hace nada")
	_key(p, KEY_SPACE)
	_key(p, KEY_SPACE)
	_check.call(not p.is_spinning(), "Dos toques más y termina")

	GameState.shards = 1000
	_pad(p, JOY_BUTTON_DPAD_UP)
	_check.call(table.spot == "20-21", "La cruceta mueve el cursor")
	_pad(p, JOY_BUTTON_LEFT_SHOULDER)
	_pad(p, JOY_BUTTON_A)
	_check.call(p.chip == 1 and p.bets() == {"20-21": 25}, "LB cambia de ficha y A la pone")
	_pad(p, JOY_BUTTON_X)
	_check.call(p.bets().is_empty(), "X la quita")
	_pad(p, JOY_BUTTON_A)
	_pad(p, JOY_BUTTON_Y)
	_check.call(p.is_spinning(), "Y gira")
	_pad(p, JOY_BUTTON_B)
	_check.call(not p.visible and not p.is_spinning(), "B cierra")
	hud.queue_free()
	await _tree.process_frame


## En una sala es cosa de cada uno: nada viaja por la red y un trato que se abre aparta el panel.
func _test_room() -> void:
	GameState.start_new_run(805)
	GameState.level = 1
	GameState.shards = 1000
	_check.call(Net.host_room("Azar") == "", "Se abre la sala")
	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	EventBus.roulette_requested.emit()
	var p: RoulettePanel = hud.roulette_panel
	p.place("17")
	p.play_result(Roulette.settle(p.bets(), 17))
	_check.call(p.is_spinning() and not _tree.paused and Net.is_online(), "En sala se juega sin pausar el mundo")
	Net.trade.party.opened.emit()
	_check.call(not p.visible and not p.is_spinning() and GameState.shards == 1000 - 10 + 360, "Si se abre un trato, el panel se aparta y el premio ya estaba pagado")
	hud.queue_free()
	Net.leave_room()
	await _tree.process_frame
