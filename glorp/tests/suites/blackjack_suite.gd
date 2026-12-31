extends RefCounted
## Blackjack de Bibb: reglas, dinero (una sola vez, pase lo que pase), retorno y panel.

const SAVE_DIR: String = "user://test_blackjack_chars"
const R := Blackjack.Result
const P := Blackjack.Phase
const MOMENTS: Array[String] = ["bj_open", "bj_blackjack", "bj_win", "bj_dealer_bust", "bj_lose", "bj_bank_natural", "bj_bust", "bj_push", "bj_poor", "bj_double", "bj_split"]

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_totals()
	_test_shoe()
	_test_deal()
	_test_bibb()
	_test_double()
	_test_split()
	_test_limits()
	_test_ledger()
	_test_save()
	await _test_return()
	_test_art()
	await _test_panel()
	await _test_interruptions()
	await _test_layout()
	await _test_room()
	GameState.start_new_run(777)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## Cartas por valor (1 = as, 11-13 = figuras), en el orden en que salen: tú, Bibb, tú, tapada...
func _stack(game: Blackjack, ranks: Array[int]) -> void:
	var out := PackedInt32Array()
	for i: int in range(ranks.size()):
		out.append(ranks[i] - 1 + 13 * (i % 4))
	game.set("_stacked", out)


func _game(ranks: Array[int], bet: int = 100, money: int = 1000) -> Blackjack:
	GameState.shards = money
	var g := Blackjack.new(_rng(5))
	_stack(g, ranks)
	_check.call(g.deal(bet) == "", "Se reparte %s" % [ranks])
	return g


func _hand(ranks: Array[int]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for r: int in ranks:
		out.append(r - 1)
	return out


func _test_totals() -> void:
	for row: Array in [[[1, 13], 21, true], [[1, 1], 12, true], [[1, 6], 17, true], [[1, 6, 10], 17, false], [[10, 6, 5], 21, false],
			[[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], 21, true], [[13, 12, 2], 22, false], [[1, 1, 9], 21, true], [[1, 1, 10], 12, false]]:
		var ranks: Array[int] = []
		ranks.assign(row[0])
		var c: PackedInt32Array = _hand(ranks)
		_check.call(Blackjack.total(c) == int(row[1]) and Blackjack.is_soft(c) == bool(row[2]), "%s suma %d" % [ranks, row[1]])
	_check.call(Blackjack.is_natural(_hand([1, 11])) and not Blackjack.is_natural(_hand([7, 7, 7])), "Blackjack son dos cartas")
	_check.call(Blackjack.payout(10, R.BLACKJACK) == 25 and Blackjack.payout(49, R.BLACKJACK) == 122 and Blackjack.payout(1, R.BLACKJACK) == 2, "3 a 2, redondeado hacia abajo")
	_check.call(Blackjack.payout(49, R.WIN) == 98 and Blackjack.payout(49, R.PUSH) == 49 and Blackjack.payout(49, R.LOSE) == 0 and Blackjack.payout(49, R.BUST) == 0, "Ganar dobla, empatar devuelve")


func _test_shoe() -> void:
	var g := Blackjack.new(_rng(3), true)
	g.set("_left", Blackjack.CARDS)
	var seen: Dictionary = {}
	for i: int in range(Blackjack.CARDS):
		var c: int = g.call("_draw_card")
		seen[c] = int(seen.get(c, 0)) + 1
	_check.call(seen.size() == 52 and seen.values().all(func(n: int) -> bool: return n == Blackjack.DECKS), "Seis barajas: cada carta sale seis veces justas")
	var aces: int = 0
	const HANDS: int = 26000
	for i: int in range(HANDS):
		g.phase = P.IDLE
		g.deal(10)
		aces += 1 if Blackjack.points(g.dealer[0]) == 1 else 0
	_check.call(absf(float(aces) - HANDS / 13.0) < 4.5 * sqrt(HANDS / 13.0), "Baraja entera en cada mano: un as de cada trece (%d de %d)" % [aces, HANDS])


func _test_deal() -> void:
	GameState.start_new_run(801)
	var g: Blackjack = _game([10, 9, 7, 8])
	_check.call(g.phase == P.PLAYER and GameState.shards == 900 and g.hands[0].cards.size() == 2 and g.dealer.size() == 2, "Se cobra antes de decidir nada")
	_check.call(g.deal(100) == "busy" and GameState.shards == 900, "No se reparte otra mano encima ni se cambia la apuesta")
	g.stand()
	_check.call(g.phase == P.DONE and g.hands[0].result == R.PUSH and GameState.shards == 1000, "Empate: vuelve lo apostado")
	_check.call(not g.stand() and not g.hit() and not g.double_down() and not g.split() and not g.finish_now() and GameState.shards == 1000, "Acabada la mano no se cobra otra vez")

	g = _game([1, 9, 13, 7])
	_check.call(g.phase == P.DONE and g.hands[0].result == R.BLACKJACK and GameState.shards == 1150 and g.dealer.size() == 2, "Blackjack: 3 a 2 al momento")
	g = _game([1, 13, 13, 1])
	_check.call(g.hands[0].result == R.PUSH and GameState.shards == 1000, "Blackjack contra blackjack: empate")
	g = _game([1, 13, 13, 1], 49)
	_check.call(GameState.shards == 1000, "El empate no pierde picos")
	g = _game([5, 1, 6, 12])
	_check.call(g.phase == P.DONE and g.hands[0].result == R.LOSE and GameState.shards == 900, "Bibb mira con un as: no deja doblar contra su blackjack")
	g = _game([5, 10, 6, 1])
	_check.call(g.phase == P.DONE and GameState.shards == 900, "Y con un diez también")
	g = _game([10, 9, 6, 8, 10])
	g.hit()
	_check.call(g.phase == P.DONE and g.hands[0].result == R.BUST and GameState.shards == 900 and g.dealer.size() == 2, "Pasarse pierde y Bibb ya no roba")
	g = _game([10, 9, 6, 8, 5])
	g.hit()
	_check.call(g.phase == P.DONE and g.hands[0].result == R.WIN and GameState.shards == 1100, "Con 21 te plantas solo")
	g = _game([7, 9, 7, 13, 7])
	g.hit()
	_check.call(g.hands[0].result == R.WIN and GameState.shards == 1100, "21 con tres cartas paga uno a uno")
	g = _game([5, 1, 6, 5, 10, 5])
	g.hit()
	_check.call(Blackjack.total(g.dealer) == 21 and g.hands[0].result == R.PUSH, "21 de tres cartas empata con 21 de tres cartas")


func _test_bibb() -> void:
	var g: Blackjack = _game([10, 1, 8, 6])
	g.stand()
	_check.call(g.dealer.size() == 2 and g.hands[0].result == R.WIN, "Bibb se planta en 17 con as")
	g = _game([10, 6, 8, 10, 1])
	g.stand()
	_check.call(g.dealer.size() == 3 and Blackjack.total(g.dealer) == 17 and g.hands[0].result == R.WIN, "Con 16 pide")
	g = _game([10, 6, 3, 10, 10])
	g.stand()
	_check.call(Blackjack.total(g.dealer) == 26 and g.hands[0].result == R.WIN and GameState.shards == 1100, "Si Bibb se pasa, ganas con lo que tengas")
	var fair: bool = true
	var r: RandomNumberGenerator = _rng(44)
	var dry := Blackjack.new(r, true)
	for i: int in range(4000):
		dry.deal(10)
		dry.finish_now()
		if dry.hands[0].result == R.BLACKJACK: # cobrado al momento: Bibb no juega
			continue
		var t: int = Blackjack.total(dry.dealer)
		fair = fair and t >= 17 and (dry.dealer.size() == 2 or Blackjack.total(dry.dealer.slice(0, -1)) < 17)
	_check.call(fair, "En 4000 manos Bibb nunca se planta antes ni pide de más")


func _test_double() -> void:
	var g: Blackjack = _game([5, 6, 6, 10, 10, 10])
	_check.call(g.why_not_double() == "" and g.double_down(), "Con dos cartas se dobla")
	_check.call(g.phase == P.DONE and g.hands[0].cards.size() == 3 and g.hands[0].bet == 200 and GameState.shards == 1200, "Doblar: una carta y se cobra el doble")
	g = _game([5, 6, 6, 10, 2, 5])
	g.double_down()
	_check.call(GameState.shards == 800, "Doblar y perder cuesta dos apuestas")
	g = _game([2, 6, 3, 10, 2])
	g.hit()
	_check.call(g.why_not_double() == "no" and not g.double_down() and GameState.shards == 900, "Con tres cartas no se dobla")
	g.finish_now()
	g = _game([5, 6, 6, 10], 100, 199)
	_check.call(g.why_not_double() == "poor" and not g.double_down() and GameState.shards == 99 and g.hands[0].cards.size() == 2, "Sin dinero no se dobla ni sale carta")
	g.finish_now()
	g = _game([5, 6, 6, 10, 10, 10], 100, 200)
	_check.call(g.double_down() and GameState.shards == 400, "Se puede doblar con lo justo")


func _test_split() -> void:
	var g: Blackjack = _game([8, 6, 8, 10, 3, 2, 10, 9, 10])
	_check.call(g.why_not_split() == "" and g.split(), "Una pareja se separa")
	_check.call(g.hands.size() == 2 and GameState.shards == 800 and g.hands[0].cards.size() == 2 and g.hands[1].cards.size() == 2 and g.active == 0, "Dos manos, dos apuestas, dos cartas cada una")
	_check.call(g.double_down() and g.active == 1 and GameState.shards == 700, "Tras separar se puede doblar, y pasa a la otra")
	g.hit()
	_check.call(g.phase == P.PLAYER and Blackjack.total(g.hands[1].cards) == 19, "La segunda se juega aparte")
	g.stand()
	_check.call(g.phase == P.DONE and Blackjack.total(g.dealer) == 26 and GameState.shards == 700 + 400 + 200, "Cada mano paga lo suyo")

	g = _game([1, 6, 1, 10, 13, 9, 10])
	g.split()
	_check.call(g.phase == P.DONE and g.hands[0].cards.size() == 2 and g.hands[1].cards.size() == 2, "Ases separados: una carta cada uno y se acabó")
	_check.call(g.hands[0].result == R.WIN and g.hands[0].paid == 200 and GameState.shards == 1200, "21 tras separar no es blackjack: paga uno a uno")
	g = _game([1, 10, 1, 7, 13, 5])
	g.split()
	_check.call(g.hands[0].result == R.WIN and g.hands[1].result == R.LOSE and GameState.shards == 1000, "Una gana y otra pierde: en paz")
	g = _game([13, 6, 13, 10, 1, 4, 5])
	g.split()
	_check.call(g.active == 1 and g.hands[0].done, "Una figura con as tras separar es 21 y se planta")
	g.stand()
	_check.call(g.hands[0].result == R.PUSH and g.hands[0].paid == 100, "Y empata con un 21 de Bibb")
	g = _game([8, 6, 8, 10, 8, 8, 10])
	g.split()
	_check.call(g.why_not_split() == "no" and not g.split() and g.hands.size() == 2 and GameState.shards == 800, "Solo se separa una vez")
	g.finish_now()
	g = _game([13, 6, 10, 10])
	_check.call(g.why_not_split() == "", "Un rey y un diez valen lo mismo: se separan")
	g.finish_now()
	g = _game([9, 6, 8, 10])
	_check.call(g.why_not_split() == "no" and not g.split() and GameState.shards == 900, "Sin pareja no")
	g.finish_now()
	g = _game([8, 6, 8, 10], 100, 199)
	_check.call(g.why_not_split() == "poor" and not g.split() and g.hands.size() == 1 and GameState.shards == 99, "Sin dinero no")
	g.finish_now()
	g = _game([8, 6, 8, 10, 10, 10, 9, 8, 10])
	g.split()
	g.hit()
	_check.call(g.hands[0].done and g.active == 1, "Pasarse en la primera da paso a la segunda")
	g.stand()
	_check.call(g.hands[0].result == R.BUST and g.hands[0].paid == 0 and g.hands[1].result == R.WIN and GameState.shards == 1000, "Aunque Bibb se pase, la reventada no cobra")


func _test_limits() -> void:
	GameState.start_new_run(802)
	GameState.level = 9
	GameState.shards = 100000
	var g := Blackjack.new(_rng(1))
	for bad: int in [0, -1, -5000]:
		_check.call(g.deal(bad) == "none" and GameState.shards == 100000 and g.phase == P.IDLE, "No se apuestan %d" % bad)
	_check.call(g.deal(Casino.table_max() + 1) == "limit" and GameState.shards == 100000, "Más del tope, no")
	_check.call(g.deal(Casino.table_max()) == "", "El tope justo, sí")
	g.finish_now()
	GameState.shards = 48
	_check.call(g.deal(49) == "poor" and GameState.shards == 48, "Más de lo que se tiene, no")
	_check.call(not g.hit() and not g.stand() and not g.double_down() and not g.split(), "Sin mano en curso no hay jugadas")


## Miles de manos reales jugadas a voleo: el saldo cuadra en todas.
func _test_ledger() -> void:
	GameState.start_new_run(803)
	GameState.level = 9
	GameState.shards = 1000000
	var r: RandomNumberGenerator = _rng(97)
	var g := Blackjack.new(r)
	var exact: bool = true
	for i: int in range(3000):
		var before: int = GameState.shards
		g.deal(r.randi_range(1, Casino.table_max()))
		while g.phase == P.PLAYER:
			exact = exact and GameState.shards == before - g.total_bet()
			match r.randi_range(0, 5):
				0, 1:
					g.hit()
				2:
					g.double_down()
				3:
					g.split()
				4:
					g.stand()
				_:
					g.finish_now()
		var due: int = 0
		for h: Blackjack.Hand in g.hands:
			due += Blackjack.payout(h.bet, h.result)
		exact = exact and due == g.paid and GameState.shards == before - g.total_bet() + due and g.hands.size() <= 2
	_check.call(exact, "3000 manos a voleo: el saldo cuadra en todas")


func _wipe_saves() -> void:
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for f: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(f))


## Apagar el juego en ese punto y volver a cargar: Esquirlas que quedan.
func _reload(id: String) -> int:
	SaveManager.release_current()
	GameState.start_new_run(1)
	return GameState.shards if SaveManager.load_character(id) else -1


func _test_save() -> void:
	var old_dir: String = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_wipe_saves()
	var id: String = SaveManager.create_character("Naipe", {})
	_game([8, 6, 8, 10, 10, 10, 10])
	_check.call(_reload(id) == 900, "Apagar tras repartir: la apuesta está perdida y guardada")
	var g: Blackjack = _game([8, 6, 8, 10, 3, 2, 10])
	g.split()
	_check.call(_reload(id) == 800, "Apagar tras separar: se pierden las dos")
	g = _game([8, 6, 8, 10, 3, 2, 10, 9, 10])
	g.split()
	g.double_down()
	_check.call(_reload(id) == 700, "Apagar tras doblar una: se pierden las tres")
	g = _game([10, 6, 10, 10, 10])
	g.stand()
	_check.call(_reload(id) == 1100, "Acabada la mano, el premio ya está guardado")
	_game([1, 9, 13, 7])
	_check.call(_reload(id) == 1150, "El blackjack de salida también")
	SaveManager.release_current()
	_wipe_saves()
	SaveManager.save_dir = old_dir


## 600 000 manos con estrategia básica, repartidas en tres hilos.
func _test_return() -> void:
	const PARTS: int = 3
	const HANDS: int = 200000
	var out: Array[Dictionary] = []
	out.resize(PARTS)
	var began: int = Time.get_ticks_msec()
	var group: int = WorkerThreadPool.add_group_task(func(i: int) -> void:
		out[i] = Blackjack.simulate(HANDS, 100, _rng(4100 + i)), PARTS, PARTS, true)
	while not WorkerThreadPool.is_group_task_completed(group):
		await _tree.process_frame
	WorkerThreadPool.wait_for_group_task_completion(group)
	var back: float = 0.0
	var naturals: int = 0
	for o: Dictionary in out:
		back += float(o["return"]) / float(PARTS)
		naturals += int(o["naturals"])
	var error: float = float(out[0]["error"]) / sqrt(float(PARTS))
	print("blackjack retorno=%.4f ±%.4f manos=%d ms=%d" % [back, error, PARTS * HANDS, Time.get_ticks_msec() - began])
	_check.call(back < 1.0 and absf(back - 0.9953) < 4.0 * error, "Con estrategia básica vuelve el %.2f %%: la casa gana, por poco" % (back * 100.0))
	var rate: float = float(naturals) / float(PARTS * HANDS)
	_check.call(absf(rate - 0.0453) < 0.0015, "Blackjack cobrado en 1 de cada %.1f manos" % (1.0 / rate))
	# El peor pico: la ficha menor de cada nivel
	var worst: float = 0.0
	for lvl: int in range(1, 31):
		var bet: int = Casino.chip(0, lvl)
		worst = maxf(worst, (1.5 * float(bet) - float(bet * 3 / 2)) / float(bet) * rate)
	_check.call(worst < 0.004, "El redondeo cuesta como mucho un %.2f %%" % (worst * 100.0))


func _test_art() -> void:
	var seen: Dictionary = {}
	for id: int in range(52):
		var img: Image = CardArt.build_card(id)
		seen[hash(img.get_data())] = true
		if id == 0:
			_check.call(img.get_size() == CardArt.SIZE and img.get_width() >= 26 and img.get_height() >= 36, "Cartas de %s" % CardArt.SIZE)
	_check.call(seen.size() == 52, "Cincuenta y dos cartas distintas")
	var all_non_empty: bool = true
	var all_inside: bool = true
	var all_connected: bool = true
	var w: int = BibbDealerArt.SIZE.x
	var h: int = BibbDealerArt.SIZE.y
	for id: String in BibbDealerArt.ANIMS:
		var n: int = int(BibbDealerArt.ANIMS[id]["frames"])
		var hashes: Dictionary = {}
		for f: int in range(n):
			var img: Image = BibbDealerArt.build(id, f)
			var p: Dictionary = BibbDealerArt.pose(id, f)
			hashes[hash(img.get_data())] = true
			if img.get_size() != BibbDealerArt.SIZE or img.is_empty():
				all_non_empty = false
			# Ningún píxel de mano, carta ni brazo cortado por los bordes del lienzo
			for x: int in range(w):
				if img.get_pixel(x, 0).a > 0.05 or img.get_pixel(x, h - 1).a > 0.05:
					all_inside = false
			for y: int in range(h):
				if img.get_pixel(0, y).a > 0.05 or img.get_pixel(w - 1, y).a > 0.05:
					all_inside = false
			# Brazo conectado del hombro a la muñeca y al guante en ambos lados
			var b: int = int(p["breath"]) + 4
			for arm_cfg: Array in [[Vector2(float(BibbDealerArt.MID - 32), float(67 + b)), p["left"] as Vector2, -1, float(p["l_elbow_down"]), float(p["l_ang"])],
					[Vector2(float(BibbDealerArt.MID + 32), float(67 + b)), p["right"] as Vector2, 1, float(p["r_elbow_down"]), float(p["r_ang"])]]:
				var sh: Vector2 = arm_cfg[0]
				var wr: Vector2 = arm_cfg[1]
				var ctrl: Vector2 = BibbDealerArt._elbow(sh, wr, int(arm_cfg[2]), float(arm_cfg[3]))
				for k: int in range(13):
					var t: float = float(k) / 12.0
					var pt: Vector2 = sh.lerp(ctrl, t).lerp(ctrl.lerp(wr, t), t)
					if not _has_opaque_near(img, pt):
						all_connected = false
				var palm_pt: Vector2 = wr + Vector2.from_angle(float(arm_cfg[4])) * 5.0
				if not _has_opaque_near(img, palm_pt):
					all_connected = false
		_check.call(hashes.size() >= mini(4, n), "Bibb tiene fotogramas distintos en %s (%d/%d)" % [id, hashes.size(), n])
		_check.call(hash(BibbDealerArt.build(id, 0).get_data()) != hash(BibbDealerArt.build(id, n / 2 - 1).get_data()), "Bibb se mueve: %s" % id)
	_check.call(all_non_empty, "Todos los fotogramas de Bibb tienen dibujo y tamaño %s" % BibbDealerArt.SIZE)
	_check.call(all_inside, "Manos, brazos, cartas y fichas de Bibb caben sin cortarse en el lienzo")
	_check.call(all_connected, "Brazos, puños y manos de Bibb conectados del hombro a la palma en todos los fotogramas")
	_check.call(str(BibbDealerArt.pose("deal", 1)["r_pose"]) == "deck" and bool(BibbDealerArt.pose("deal", 2)["card"]) and not bool(BibbDealerArt.pose("deal", 4)["card"]), "Reparto: sujeta mazo, pellizca carta y la suelta")
	_check.call(BibbDealerArt.DEAL_RELEASE_DELAY > 0.0 and BibbDealerArt.DEAL_RELEASE_DELAY < float(BlackjackPanel.PACE["card"]), "La carta despega sincronizada con la mano de Bibb")
	BibbDealerArt.warm()
	BibbDealerArt.settle()
	_check.call(BibbDealerArt.frame("deal", 2).get_size() == Vector2(BibbDealerArt.SIZE), "El calentamiento en hilos sirve texturas válidas")
	for id: String in BlackjackPanel.SOUNDS:
		_check.call(SoundManager.has_sfx(id) and SoundManager.get_stream(id).data.size() > 1500, "Sonido %s" % id)
	for moment: String in MOMENTS:
		var lines: Array = NpcDialogue.LINES[NpcDialogue.MERCHANT].get(moment, [])
		_check.call(lines.size() >= 2 and lines.all(func(l: String) -> bool: return l.length() <= 80), "Bibb tiene varias frases cortas de %s" % moment)


static func _has_opaque_near(img: Image, p: Vector2) -> bool:
	var cx: int = roundi(p.x)
	var cy: int = roundi(p.y)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var x: int = cx + dx
			var y: int = cy + dy
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a > 0.5:
				return true
	return false


func _key(panel: BlackjackPanel, code: Key, echo: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = echo
	panel.call("_input", ev)


func _open_hud() -> HUD:
	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	EventBus.blackjack_requested.emit()
	await _tree.process_frame
	await _tree.process_frame
	return hud


func _test_panel() -> void:
	GameState.start_new_run(804)
	GameState.level = 9
	GameState.shards = 1000
	var hud: HUD = await _open_hud()
	var p: BlackjackPanel = hud.blackjack_panel
	_check.call(p.visible and Rect2(0.0, 0.0, 640.0, HUD.PANEL_BOTTOM + 1.0).encloses(Rect2(p.position, p.size)) and p.size == BlackjackPanel.PANEL_SIZE, "El panel cabe sin tapar la consola (%s %s)" % [p.position, p.size])
	var deal_btn: Button = p.get("_deal_btn")
	_check.call(deal_btn.disabled and deal_btn.is_visible_in_tree(), "Sin fichas no se reparte")
	_key(p, KEY_SPACE)
	_check.call(GameState.shards == 1000 and p.game.phase == P.IDLE, "Ni con la tecla")

	_key(p, KEY_4)
	_key(p, KEY_1)
	_check.call(p.bet_total() == 235 + 20 and GameState.shards == 1000 and deal_btn.text.contains("255"), "Las fichas se ponen con números y aún no cuestan")
	p.remove_chip(0)
	_check.call(p.bet_total() == 235, "Se quita una ficha")
	for i: int in range(10):
		p.add_chip(3)
	_check.call(p.bet_total() == 940 and str(p.get("_message")).contains("faltan"), "No deja poner más de lo que tienes")
	GameState.shards = 90000
	for i: int in range(80):
		p.add_chip(0)
	_check.call(p.bet_total() <= Casino.table_max() and p.bet_total() > Casino.table_max() - 20 and str(p.get("_message")).contains(str(Casino.table_max())), "Ni más que el tope de la mesa")
	_key(p, KEY_0)
	_check.call(p.chips.is_empty(), "El 0 retira la apuesta")

	# Una mano entera con teclas
	GameState.shards = 1000
	p.add_chip(3)
	_stack(p.game, [10, 6, 5, 10, 3, 10])
	_key(p, KEY_SPACE)
	_check.call(p.game.phase == P.PLAYER and GameState.shards == 765 and p.is_busy() and p.shown_total(0) == "", "Espacio reparte: cobrado ya, cartas en camino")
	p.add_chip(0)
	_key(p, KEY_1)
	_check.call(p.game.hands[0].cards.size() == 2 and bool(p.get("_fast")) and p.bet_total() == 235, "Pulsar mientras se reparte solo acelera")
	p.skip()
	_check.call(p.shown_total(0) == "15" and p.shown_total(Blackjack.DEALER) == "6", "Los totales cuentan solo lo que se ve")
	_check.call((p.get("_play_row") as Control).visible and not (p.get("_bet_row") as Control).visible, "Toca decidir")
	p.clear_bet()
	p.deal()
	_check.call(p.bet_total() == 235 and GameState.shards == 765, "Con la mano en curso la apuesta no se toca")
	_key(p, KEY_4)
	_check.call(p.game.hands.size() == 1, "El 4 no separa lo que no es pareja")
	_key(p, KEY_1, true)
	_check.call(p.game.hands[0].cards.size() == 2, "Dejar la tecla apretada no pide")
	_key(p, KEY_1)
	p.skip()
	_check.call(p.game.hands[0].cards.size() == 3 and p.shown_total(0) == "18", "El 1 pide")
	_key(p, KEY_2)
	_check.call(p.game.phase == P.DONE and GameState.shards == 765 + 470 and (p.get("_shards_label") as Label).text == "765 Esquirlas", "El 2 planta: ya está pagado y el saldo no lo adelanta")
	p.skip()
	_check.call((p.get("_shards_label") as Label).text == "1235 Esquirlas" and str(p.get("_message")).contains("ganas 235"), "Al acabar dice cuánto ganas")
	_check.call((p.get("_bibb") as Control).get("anim") == "pays", "Bibb paga a regañadientes")
	_check.call(p.bet_total() == 235 and (p.get("_bet_row") as Control).visible, "La misma apuesta queda lista")

	for row: Array in [[[1, 9, 13, 7], "shock", "Blackjack"], [[10, 9, 10, 1], "shrug", "Empate"], [[10, 1, 9, 13], "gloat", "Blackjack de Bibb"]]:
		GameState.shards = 5000
		var ranks: Array[int] = []
		ranks.assign(row[0])
		_stack(p.game, ranks)
		p.deal()
		p.skip()
		if p.game.can_act():
			p.stand()
			p.skip()
		_check.call((p.get("_bibb") as Control).get("anim") == row[1] and str(p.get("_message")).contains(str(row[2])), "Bibb reacciona: %s" % row[2])

	# Doblar y separar sin dinero: lo dice y no pasa nada
	GameState.shards = 300
	_stack(p.game, [8, 6, 8, 10])
	p.deal()
	p.skip()
	_key(p, KEY_3)
	_check.call(p.game.hands[0].bet == 235 and str(p.get("_message")).contains("170"), "Sin dinero no dobla y dice cuánto falta")
	_key(p, KEY_4)
	_check.call(p.game.hands.size() == 1 and GameState.shards == 65, "Ni separa")

	_key(p, KEY_R)
	_check.call((p.get("_rules") as Control).visible, "La R abre las reglas")
	_key(p, KEY_ESCAPE)
	_check.call(not (p.get("_rules") as Control).visible and p.visible and p.game.phase == P.PLAYER, "Escape cierra antes las reglas")

	# Mando: el foco cae en el botón que toca y se mueve
	var joy := InputEventJoypadButton.new()
	joy.button_index = JOY_BUTTON_DPAD_RIGHT
	joy.pressed = true
	p.call("_input", joy)
	_check.call(_tree.root.gui_get_focus_owner() == p.get("_hit_btn"), "Con mando, el foco empieza en Pedir")
	(p.get("_stand_btn") as Button).pressed.emit()
	p.skip()
	_check.call(_tree.root.gui_get_focus_owner() == p.get("_deal_btn"), "Y al acabar pasa a Repartir")
	hud.queue_free()
	await _tree.process_frame


## Cerrar en cada fase: se planta, se paga una vez y se cuenta una vez.
func _test_interruptions() -> void:
	GameState.start_new_run(805)
	GameState.level = 9
	var hud: HUD = await _open_hud()
	var p: BlackjackPanel = hud.blackjack_panel
	p.add_chip(3)
	var toasts: Array[String] = []
	var listen := func(text: String, _c: Color) -> void: toasts.append(text)
	EventBus.toast_message.connect(listen)
	GameState.shards = 1000
	p.chips = [3] as Array[int]
	hud.call("_handle_escape")
	_check.call(not p.visible and GameState.shards == 1000 and toasts.is_empty(), "Cerrar con fichas puestas no cuesta nada")

	var cases: Array = [
		["repartiendo", [10, 6, 5, 10, 10], func() -> void: pass, 1235],
		["decidiendo", [10, 6, 5, 10, 10], func() -> void: p.skip(), 1235],
		["con la mano ya perdida", [10, 9, 6, 8, 10], func() -> void:
			p.skip()
			p.hit(), 765],
		["mientras juega Bibb", [10, 6, 9, 10, 10], func() -> void:
			p.skip()
			p.stand(), 1235],
		["tras separar", [8, 6, 8, 10, 3, 2, 10], func() -> void:
			p.skip()
			p.split(), 1470],
		["en la segunda mano", [8, 6, 8, 10, 3, 2, 10], func() -> void:
			p.skip()
			p.split()
			p.skip()
			p.stand()
			p.skip(), 1470],
		["tras doblar", [5, 6, 6, 10, 10, 10], func() -> void:
			p.skip()
			p.double_down(), 1470],
		["con blackjack en el aire", [1, 9, 13, 7], func() -> void: pass, 1000 + 352],
	]
	for c: Array in cases:
		toasts.clear()
		GameState.shards = 1000
		EventBus.blackjack_requested.emit()
		var ranks: Array[int] = []
		ranks.assign(c[1])
		_stack(p.game, ranks)
		p.deal()
		(c[2] as Callable).call()
		hud.call("_handle_escape")
		_check.call(not p.visible and p.game.phase == P.DONE and GameState.shards == int(c[3]) and toasts.size() == 1, "Cerrar %s: %d Esquirlas y un aviso (%d, %s)" % [c[0], c[3], GameState.shards, toasts])
		p.close_panel()
		EventBus.blackjack_requested.emit()
		_check.call(p.visible and not p.is_busy() and GameState.shards == int(c[3]) and toasts.size() == 1, "Reabrir tras cerrar %s no repite nada" % c[0])
	# Con el resultado ya visto no hay nada que avisar
	toasts.clear()
	_stack(p.game, [10, 9, 10, 7])
	p.deal()
	p.skip()
	p.stand()
	p.skip()
	p.close_panel()
	_check.call(toasts.is_empty(), "Un resultado ya visto no se repite en un aviso")

	# Otro panel que se abre, y la escena que desaparece
	GameState.shards = 1000
	EventBus.blackjack_requested.emit()
	_stack(p.game, [10, 6, 5, 10, 10])
	p.deal()
	EventBus.slot_machine_requested.emit()
	_check.call(not p.visible and GameState.shards == 1235, "Abrir otro panel te planta")
	hud.slot_machine_panel.close_panel()
	GameState.shards = 1000
	EventBus.blackjack_requested.emit()
	_stack(p.game, [10, 6, 5, 10, 10])
	p.deal()
	EventBus.toast_message.disconnect(listen)
	hud.queue_free()
	await _tree.process_frame
	_check.call(GameState.shards == 1235, "Salir al inicio a media mano te planta, una vez")

	# Apagar el juego: se pierde
	hud = await _open_hud()
	p = hud.blackjack_panel
	GameState.shards = 1000
	p.add_chip(3)
	_stack(p.game, [10, 6, 5, 10, 10])
	p.deal()
	p.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	hud.queue_free()
	await _tree.process_frame
	_check.call(GameState.shards == 765, "Apagar el juego a media mano pierde lo apostado")


## Con las manos más largas todo sigue en la mesa y las cifras de las cartas se leen.
func _test_layout() -> void:
	GameState.start_new_run(806)
	GameState.level = 9
	GameState.shards = 90000
	var hud: HUD = await _open_hud()
	var p: BlackjackPanel = hud.blackjack_panel
	for i: int in range(3):
		p.add_chip(3)
	_stack(p.game, [1, 6, 1, 10, 1, 1, 10])
	p.deal()
	p.skip()
	_stack(p.game, [2, 2, 1, 2, 1, 2, 1, 2, 1, 2, 5, 5])
	p.split()
	p.skip()
	# Dos manos de ocho cartas a la fuerza: más de lo que puede dar una separación de ases
	for hand: int in range(2):
		while p.cards_of(hand).size() < 8:
			var c := BlackjackPanel.CardView.new()
			c.hand = hand
			c.travel = 1.0
			(p.get("_cards") as Array).append(c)
	var felt := Rect2(Vector2(14.0, float(CardArt.EDGE)), Vector2(526.0, 150.0))
	var left: Rect2 = p.hand_rect(0)
	var right: Rect2 = p.hand_rect(1)
	var bank: Rect2 = p.hand_rect(Blackjack.DEALER)
	_check.call(felt.encloses(left) and felt.encloses(right) and not left.intersects(right) and not left.intersects(bank) and not right.intersects(bank), "Dos manos largas caben sin pisarse")
	_check.call(p.bet_spot(0).x + 22.0 < right.position.x - 38.0 and p.bet_spot(1).x + 22.0 < 540.0, "Ni las fichas pisan la otra mano")
	_check.call(BlackjackPanel.card_step(8, 140.0, false) >= 12.0, "Con ocho cartas se lee el valor de cada una")
	_check.call(not bank.intersects(Rect2(BlackjackPanel.SHOE_AT, Vector2(CardArt.SHOE))), "Bibb no reparte sobre el zapato")
	hud.queue_free()
	await _tree.process_frame


func _test_room() -> void:
	GameState.start_new_run(807)
	GameState.level = 9
	GameState.shards = 1000
	_check.call(Net.host_room("Naipes") == "", "Se abre la sala")
	var hud: HUD = await _open_hud()
	var p: BlackjackPanel = hud.blackjack_panel
	p.add_chip(3)
	_stack(p.game, [10, 6, 5, 10, 10])
	p.deal()
	_check.call(p.game.can_act() and not _tree.paused, "En sala se juega sin pausar el mundo")
	Net.trade.party.opened.emit()
	_check.call(not p.visible and GameState.shards == 1235, "Si se abre un trato, te plantas y cobras")
	hud.queue_free()
	Net.leave_room()
	await _tree.process_frame
