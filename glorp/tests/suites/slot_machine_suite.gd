extends RefCounted
## Tragaperras de Bibb: cifras exactas, tirada atómica, casilla en el Bastión y panel.

const SAVE_DIR: String = "user://test_slot_chars"
const S := SlotMachine.Sym

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_odds()
	_test_simulation()
	_test_prices()
	_test_transaction()
	_test_jackpot()
	_test_save()
	_test_hub()
	_test_art_and_sound()
	await _test_world()
	await _test_panel()
	await _test_room()
	GameState.start_new_run(777)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## Paradas que enseñan justo esos símbolos.
func _stops(bet: int, want: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for sym: int in want:
		out.append(SlotMachine.strip(bet).find(sym))
	return out


func _fill_inventory(free: int) -> void:
	for i: int in range(Inventory.CAPACITY):
		GameState.inventory.set_item(i, null if i < free else LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.COMMON, 1, 1))


func _items() -> int:
	return Inventory.CAPACITY - GameState.inventory.count_free_slots()


func _test_odds() -> void:
	var one_in: Array[int] = [8000, 3375, 1728]
	for bet: int in range(3):
		var reel: PackedInt32Array = SlotMachine.strip(bet)
		_check.call(reel.size() == SlotMachine.STOPS and reel.count(S.BAG) == SlotMachine.BAGS[bet], "Tira %d: 60 paradas y %d bolsas" % [bet, SlotMachine.BAGS[bet]])
		# A mano, parada a parada: las 216 000 tiradas posibles
		var paid: int = 0
		var hits: int = 0
		var jackpots: int = 0
		for a: int in reel:
			for b: int in reel:
				for c: int in reel:
					var row: Array[int] = [a, b, c]
					var m: int = SlotMachine.multiplier(row)
					paid += m
					if m > 0:
						hits += 1
					elif a == S.BAG and b == S.BAG and c == S.BAG:
						jackpots += 1
		var o: Dictionary = SlotMachine.odds(bet)
		_check.call(int(o["paid"]) == paid and int(o["hits"]) == hits and int(o["jackpots"]) == jackpots, "Apuesta %d: la enumeración coincide con las 216 000 combinaciones" % bet)
		_check.call(absf(float(o["return"]) - 0.80) <= 0.02, "Apuesta %d: retorno del 80 %% ± 2 (%.4f)" % [bet, float(o["return"])])
		_check.call(float(o["return"]) == float(SlotMachine.odds(0)["return"]), "Apuesta %d: mismo retorno que la primera" % bet)
		_check.call(float(o["hit_rate"]) >= 0.25 and float(o["hit_rate"]) <= 0.30, "Apuesta %d: premio en un 25-30 %% (%.4f)" % [bet, float(o["hit_rate"])])
		_check.call(int(o["jackpot_in"]) == one_in[bet], "Apuesta %d: premio gordo 1 de %d (%d)" % [bet, one_in[bet], int(o["jackpot_in"])])
		var ways: Dictionary = o["ways"]
		_check.call(ways.has(1) and ways.has(50) and ways.size() == 7 and float(o["total"]) / float(ways[50]) > 2000.0, "Apuesta %d: siete alturas de premio, de x1 a un x50 muy raro" % bet)
		print("slot bet=%d retorno=%.4f frecuencia=%.4f gordo=1/%d premios=%s" % [bet, float(o["return"]), float(o["hit_rate"]), int(o["jackpot_in"]), str(ways)])
	var two_bags: Array[int] = [S.BAG, S.BAG, S.FLASK]
	_check.call(SlotMachine.multiplier(two_bags) == 0 and not SlotMachine.is_jackpot(two_bags), "Dos bolsas no son nada")


func _test_simulation() -> void:
	const SPINS: int = 200000
	for bet: int in [0, 2]:
		var r: RandomNumberGenerator = _rng(2711 + bet)
		var o: Dictionary = SlotMachine.odds(bet)
		var paid: int = 0
		var hits: int = 0
		var jackpots: int = 0
		for i: int in range(SPINS):
			var row: Array[int] = SlotMachine.symbols_at(bet, SlotMachine.roll(r))
			var m: int = SlotMachine.multiplier(row)
			paid += m
			if m > 0:
				hits += 1
			elif SlotMachine.is_jackpot(row):
				jackpots += 1
		var back: float = float(paid) / float(SPINS)
		var due: float = float(SPINS) / float(o["jackpot_in"])
		_check.call(absf(back - float(o["return"])) < 0.02 and back < 0.9, "Simulación %d: vuelve %.4f, la casa gana" % [bet, back])
		_check.call(absf(float(hits + jackpots) / float(SPINS) - float(o["hit_rate"])) < 0.005, "Simulación %d: frecuencia de premios" % bet)
		_check.call(absf(float(jackpots) - due) < 4.5 * sqrt(due), "Simulación %d: %d premios gordos (esperados %.0f)" % [bet, jackpots, due])


func _test_prices() -> void:
	_check.call([SlotMachine.price(0, 9), SlotMachine.price(1, 9), SlotMachine.price(2, 9)] == [49, 118, 235], "A nivel 9: 49, 118 y 235")
	for bet: int in range(3):
		var up: bool = SlotMachine.price(bet, 1) == int(SlotMachine.BETS[bet])
		for lvl: int in range(2, 31):
			up = up and SlotMachine.price(bet, lvl) > SlotMachine.price(bet, lvl - 1)
		_check.call(up, "La apuesta %d sube con cada nivel" % bet)


func _test_transaction() -> void:
	GameState.start_new_run(501)
	GameState.level = 9
	GameState.shards = 48
	var before: int = _items()
	var res: Dictionary = SlotMachine.spin(0, _rng(1))
	_check.call(not bool(res["ok"]) and str(res["why"]) == "poor" and GameState.shards == 48 and _items() == before, "Sin saldo no se tira ni se cobra")

	GameState.shards = 1000
	_fill_inventory(0)
	res = SlotMachine.spin(0, _rng(1))
	_check.call(not bool(res["ok"]) and str(res["why"]) == "full" and GameState.shards == 1000, "Con el inventario lleno no se tira ni se cobra")

	_fill_inventory(1)
	GameState.shards = 49
	res = SlotMachine.settle(0, _stops(0, [S.MOTH, S.FLASK, S.EYE]), _rng(1))
	_check.call(bool(res["ok"]) and GameState.shards == 0 and int(res["won"]) == 0, "Se puede apostar justo lo que se tiene")
	GameState.shards = 1000
	res = SlotMachine.settle(1, _stops(1, [S.EYE, S.EYE, S.EYE]), _rng(1))
	_check.call(int(res["won"]) == 118 * 25 and GameState.shards == 1000 - 118 + 118 * 25, "Tres ojos: x25 de lo apostado")
	GameState.shards = 1000
	res = SlotMachine.settle(1, _stops(1, [S.FLASK, S.MOTH, S.FLASK]), _rng(1))
	_check.call(GameState.shards == 1000 and int(res["mult"]) == 1, "Dos frascos: se recupera la apuesta")

	# Muchas tiradas reales: el saldo cuadra una a una y la casa se queda con su parte
	GameState.shards = 10000000
	_fill_inventory(20)
	var r: RandomNumberGenerator = _rng(99)
	var expected: int = GameState.shards
	var exact: bool = true
	for i: int in range(6000):
		res = SlotMachine.spin(i % 3, r)
		expected += int(res["won"]) - int(res["cost"])
		exact = exact and bool(res["ok"]) and GameState.shards == expected
	_check.call(exact, "6000 tiradas: el saldo cuadra en todas")
	_check.call(GameState.shards < 10000000 - 50000, "6000 tiradas: la máquina se ha tragado %d Esquirlas" % (10000000 - GameState.shards))


func _test_jackpot() -> void:
	for lvl: int in [1, 9, 17]:
		GameState.start_new_run(600 + lvl)
		GameState.level = lvl
		if lvl > 1:
			GameState.discover_zone("ashen_foundry")
		GameState.shards = 5000
		_fill_inventory(1)
		var pity: float = LegendaryOdds.pity
		var cost: int = SlotMachine.price(2, lvl)
		var res: Dictionary = SlotMachine.settle(2, _stops(2, [S.BAG, S.BAG, S.BAG]), _rng(lvl))
		var item: ItemInstance = res["item"] as ItemInstance
		_check.call(item != null and item.rarity == GameEnums.ItemRarity.UNIQUE and item.item_level == lvl, "Premio gordo a nivel %d: legendario de su nivel" % lvl)
		_check.call(GameState.inventory.get_item(0) == item and GameState.shards == 5000 - cost and int(res["won"]) == 0, "Premio gordo a nivel %d: en el inventario, una vez y sin Esquirlas" % lvl)
		_check.call(LegendaryOdds.pity == pity, "El premio gordo no toca la mala suerte acumulada")
		_check.call(str(SlotMachine.spin(0)["why"]) == "full", "Ya sin hueco, no deja seguir")
	# Lo reservado por un trato no se mueve
	GameState.start_new_run(640)
	GameState.shards = 5000
	_fill_inventory(2)
	var mine: ItemInstance = GameState.inventory.get_item(5)
	GameState.reserved = {mine.uid: 1}
	SlotMachine.settle(0, _stops(0, [S.BAG, S.BAG, S.BAG]), _rng(4))
	_check.call(GameState.inventory.get_item(5) == mine and GameState.reserved_of(mine) == 1, "Lo ofrecido en un trato sigue en su sitio")
	GameState.reserved = {}


func _wipe_saves() -> void:
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for f: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(f))


func _test_save() -> void:
	var old_dir: String = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_wipe_saves()
	var id: String = SaveManager.create_character("Ludo", {})
	GameState.shards = 5000
	var items: int = _items()
	SlotMachine.settle(0, _stops(0, [S.BAG, S.BAG, S.BAG]), _rng(8))
	SaveManager.release_current() # como si se apagara el juego a media animación
	GameState.start_new_run(1)
	_check.call(SaveManager.load_character(id) and GameState.shards == 5000 - SlotMachine.price(0, GameState.level) and _items() == items + 1, "La tirada queda guardada al instante: cobrada y con el legendario")
	SaveManager.release_current()
	_wipe_saves()
	SaveManager.save_dir = old_dir


func _test_hub() -> void:
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 100)
	var at: Vector2i = hub.slot_tile
	_check.call(at.x >= 0 and hub.get_tile(at.x, at.y) != ZoneData.TileType.PATH, "La máquina no pisa la calzada")
	# Se tapia lo sólido, la propia máquina incluida: hay que poder ponerse delante
	for p: Dictionary in hub.props:
		if p.has("solid"):
			var half: int = int(ceil(((p["solid"] as Vector2).x - 16.0) / 32.0))
			for dx: int in range(-half, half + 1):
				hub.set_tile((p["tile"] as Vector2i).x + dx, (p["tile"] as Vector2i).y, ZoneData.TileType.WALL)
	hub.set_tile(at.x, at.y, ZoneData.TileType.WALL)
	var start: Vector2i = hub.spawns["default"] as Vector2i
	_check.call(ZoneGenerator.is_reachable(hub, start, at + Vector2i(0, 1)), "Se llega delante de la máquina")
	for t: Vector2i in [hub.merchant_tile, hub.dispenser_tile, hub.trainer_tile, hub.cook_tile, hub.codex_tile] + hub.dummy_tiles:
		_check.call(t != at and ZoneGenerator.is_reachable(hub, start, t), "Con la máquina puesta se sigue llegando a %s" % t)
	_check.call(hub.casino_rect.has_point(at), "La máquina está en el salón de juego")
	_check.call(hub.casino_rect.end.x <= hub.merchant_tile.x and hub.merchant_tile.x - hub.casino_rect.end.x <= 12, "El salón queda a la izquierda del puesto de Bibb")
	for t: Vector2i in [hub.blackjack_tile, hub.roulette_tile]:
		_check.call(hub.casino_rect.has_point(t) and ZoneGenerator.is_reachable(hub, start, t + Vector2i(0, 1)), "Se llega a la mesa de %s" % t)


func _test_art_and_sound() -> void:
	var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames("slot_machine", "idle")
	_check.call(frames.size() == SlotMachineArt.FRAMES and frames[0].get_image().get_data() != frames[2].get_image().get_data(), "La máquina se mueve en reposo")
	var seen: Dictionary = {}
	for sym: int in range(S.size()):
		seen[hash(SlotMachineArt.symbol(SlotMachine.ART[sym]).get_image().get_data())] = true
	_check.call(seen.size() == S.size(), "Siete símbolos distintos")
	for id: String in ["slot_lever", "slot_spin", "slot_stop", "slot_win", "slot_jackpot", "slot_lose"]:
		_check.call(SoundManager.has_sfx(id) and SoundManager.get_stream(id).data.size() > 2000, "Sonido %s" % id)
	for moment: String in ["slot_open", "slot_lose", "slot_win", "slot_big", "slot_jackpot", "slot_poor", "slot_full"]:
		_check.call(NpcDialogue.pick(NpcDialogue.MERCHANT, moment) != "", "Bibb comenta %s" % moment)


func _test_world() -> void:
	GameState.start_new_run(700)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.process_frame
	world.load_zone("hub", "default")
	await _tree.process_frame
	var slot: WorldInteractable = null
	for n: Node in _tree.get_nodes_in_group("interactables"):
		if n is WorldInteractable and not n.is_queued_for_deletion() and (n as WorldInteractable).kind == WorldInteractable.Kind.SLOT:
			slot = n as WorldInteractable
	_check.call(slot != null and slot.get_node_or_null("SlotBody") != null, "La máquina está en el Bastión y es sólida")
	var hud: HUD = world.get("_hud") as HUD
	# Entre la máquina y el dispensador solo se lee el rótulo del que respondería a [E]
	if slot != null:
		var alone: bool = true
		for step: int in range(9):
			world.get_player().global_position = slot.global_position + Vector2(8.0 * step, -4.0 * step)
			await _tree.process_frame
			var shown: Array[WorldInteractable] = []
			var nearest: WorldInteractable = slot
			for n: Node in _tree.get_nodes_in_group("interactables"):
				var it: WorldInteractable = n as WorldInteractable
				if it == null or it.is_queued_for_deletion():
					continue
				if (it.get("_prompt_panel") as Control).visible:
					shown.append(it)
				if it.global_position.distance_to(world.get_player().global_position) < nearest.global_position.distance_to(world.get_player().global_position):
					nearest = it
			alone = alone and shown.size() <= 1 and (shown.is_empty() or shown[0] == nearest)
		_check.call(alone, "Nunca se pisan dos rótulos y se lee el del más cercano")
	if slot != null and hud != null:
		slot.activate(world.get_player())
		_check.call(hud.slot_machine_panel.visible and hud.is_modal_open(), "Usarla abre el panel")
		hud.call("_handle_escape")
		_check.call(not hud.slot_machine_panel.visible and not _tree.paused, "Escape lo cierra sin pausar")
	world.queue_free()
	await _tree.process_frame
	await _tree.process_frame


func _key(panel: SlotMachinePanel, code: Key, echo: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = echo
	panel.call("_input", ev)


func _test_panel() -> void:
	GameState.start_new_run(701)
	GameState.level = 9
	GameState.shards = 1000
	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	EventBus.slot_machine_requested.emit()
	await _tree.process_frame
	await _tree.process_frame
	var p: SlotMachinePanel = hud.slot_machine_panel
	_check.call(p.visible and Rect2(0.0, 0.0, 640.0, HUD.PANEL_BOTTOM + 1.0).encloses(Rect2(p.position, p.size)), "El panel cabe sin tapar la consola (%s %s)" % [p.position, p.size])
	_check.call((p.get("_marquee") as Label).text.contains("8000") and (p.get("_jackpot_odds") as Label).text.contains("8000"), "El panel dice la probabilidad real del premio gordo")

	# Moraga cabe en su esquina sin pisar nada y no se queda con los clics
	var cat: Control = p.get("_moraga")
	var spot: Rect2 = cat.call("spot")
	spot.position += cat.global_position
	_check.call(p.get_global_rect().encloses(spot) and cat.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Moraga cabe en el panel y deja pasar los clics (%s)" % spot)
	var others: Array = [p.get("_machine"), p.get("_facts"), p.get("_spin_btn"), p.get("_speech")] + (p.get("_bet_btns") as Array)
	for row: Dictionary in p.get("_pay_rows"):
		others.append((row["amount"] as Label).get_parent().get_parent().get_child(0))
	for other: Control in others:
		_check.call(not spot.intersects(other.get_global_rect()), "Moraga no pisa %s" % other.name)
	for row: Dictionary in p.get("_pay_rows"):
		var odds: Label = row["odds"]
		_check.call(not spot.intersects(Rect2(odds.global_position, odds.get_minimum_size())), "Moraga no tapa «%s»" % odds.text)
	p.call("_process", 0.01)
	_check.call(cat.get("anim") == "calm", "En reposo, Moraga mira al frente")

	_key(p, KEY_2)
	_check.call(p.bet == 1 and (p.get("_marquee") as Label).text.contains("3375"), "Al cambiar de apuesta cambia la probabilidad")
	_key(p, KEY_LEFT)
	_check.call(p.bet == 0, "Las flechas cambian la apuesta")

	# Tirar, no poder cambiar la apuesta girando y parar ya
	_key(p, KEY_SPACE)
	var after: int = GameState.shards
	var res: Dictionary = p.get("_result")
	_check.call(p.is_spinning() and after == 1000 - 49 + int(res["won"]), "Espacio tira: ya está cobrado y pagado")
	_check.call((p.get("_shards_label") as Label).text == "%d Esquirlas" % (1000 - 49), "El saldo no adelanta el premio")
	p.set_bet(2)
	_key(p, KEY_SPACE, true)
	_check.call(p.bet == 0 and p.is_spinning(), "Girando no cambia la apuesta, y dejar la tecla apretada no hace nada")
	p.call("_process", 0.01)
	_check.call(cat.get("anim") == "watch", "Girando, mira los rodillos")
	_key(p, KEY_SPACE)
	_check.call(not p.is_spinning() and GameState.shards == after, "Pulsar otra vez para los rodillos y no cobra")
	var reels: Array = p.get("_reels")
	var stops: Array[int] = res["stops"]
	_check.call(range(3).all(func(i: int) -> bool: return posmod(roundi(reels[i].at), SlotMachine.STOPS) == stops[i]), "Los rodillos paran donde salió la tirada")
	_key(p, KEY_SPACE, true)
	_check.call(not p.is_spinning(), "No hay tirada automática")

	# Paran solos, de izquierda a derecha, en 1,5 s
	p.play_result(SlotMachine.settle(0, _stops(0, [S.FLASK, S.FLASK, S.MOTH]), _rng(3)))
	p.call("_advance", 0.75)
	_check.call(int(p.get("_stopped")) == 1 and p.is_spinning(), "A los 0,75 s ha parado uno")
	p.call("_advance", 0.40)
	_check.call(int(p.get("_stopped")) == 2 and p.is_spinning(), "A los 1,15 s, dos")
	p.call("_advance", 0.36)
	_check.call(not p.is_spinning() and (p.get("_display") as Label).text.contains("Recuperas"), "A los 1,5 s, los tres y el resultado")

	p.play_result(SlotMachine.settle(0, _stops(0, [S.TOOTH, S.TOOTH, S.TOOTH]), _rng(3)))
	p.skip()
	p.call("_process", 0.01)
	_check.call(cat.get("anim") == "toast", "Con premio, alza el vaso")
	for step: int in range(40):
		cat.call("tick", 0.1)
	_check.call(cat.get("anim") == "calm", "Tras el brindis vuelve a su sitio")
	var seen: Dictionary = {}
	for step: int in range(900):
		cat.call("tick", 0.1)
		seen[cat.get("anim")] = true
	_check.call(seen.has("sip") and seen.has("yawn") and seen.has("wash") and seen.size() == 4, "Si nadie juega, bebe, bosteza y se lava (%s)" % [seen.keys()])
	p.play_result(SlotMachine.settle(0, _stops(0, [S.SHARD, S.SHARD, S.SHARD]), _rng(3)))
	p.skip()
	_check.call(cat.get("anim") == "cheer", "Con un premio grande lo celebra, a su manera")
	p.play_result(SlotMachine.settle(0, _stops(0, [S.MOTH, S.EYE, S.MOTH]), _rng(3)))
	p.skip()
	_check.call(cat.get("anim") == "shake", "Sin premio niega con la cabeza")

	# Cerrar a media tirada
	var toasts: Array[String] = []
	var listen := func(text: String, _c: Color) -> void: toasts.append(text)
	EventBus.toast_message.connect(listen)
	GameState.shards = 1000
	p.play_result(SlotMachine.settle(0, _stops(0, [S.SCREW, S.SCREW, S.SCREW]), _rng(3)))
	hud.call("_handle_escape")
	_check.call(not p.visible and not p.is_spinning() and GameState.shards == 1000 - 49 + 49 * 8 and toasts.size() == 1 and toasts[0].contains("392"), "Cerrar a media tirada conserva el premio y lo cuenta")
	EventBus.toast_message.disconnect(listen)
	EventBus.slot_machine_requested.emit()
	_check.call(p.visible and not p.is_spinning() and GameState.shards == 1000 - 49 + 49 * 8, "Reabrir no repite nada")

	# Premio gordo: ficha del objeto y Escape la cierra antes que el panel
	var size_before: Vector2 = p.size
	p.play_result(SlotMachine.settle(0, _stops(0, [S.BAG, S.BAG, S.BAG]), _rng(3)))
	p.skip()
	await _tree.process_frame
	await _tree.process_frame
	_check.call(p.is_showing_prize() and p.size == size_before, "El premio gordo enseña el objeto sin mover el panel")
	var held: int = GameState.shards
	p.pull()
	_check.call(GameState.shards == held and not p.is_spinning(), "Con la celebración delante no se tira")
	_key(p, KEY_ESCAPE)
	_check.call(not p.is_showing_prize() and p.visible, "Escape cierra primero la celebración")

	GameState.shards = 10
	p.pull()
	_check.call(not p.is_spinning() and (p.get("_display") as Label).text == "Te faltan 39 Esquirlas", "Sin saldo dice cuánto falta")
	_check.call(cat.get("anim") == "empty", "Sin saldo, vuelca el vaso vacío")
	GameState.shards = 1000
	_fill_inventory(0)
	p.pull()
	_check.call(not p.is_spinning() and GameState.shards == 1000 and (p.get("_display") as Label).text.contains("hueco"), "Sin hueco lo dice y no cobra")
	hud.queue_free()
	await _tree.process_frame


## En una sala es cosa de cada uno: nada viaja por la red y un trato que se abre manda sobre el panel.
func _test_room() -> void:
	GameState.start_new_run(702)
	GameState.level = 9
	GameState.shards = 1000
	_check.call(Net.host_room("Azar") == "", "Se abre la sala")
	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	EventBus.slot_machine_requested.emit()
	var p: SlotMachinePanel = hud.slot_machine_panel
	p.pull()
	_check.call(p.is_spinning() and not _tree.paused and Net.is_online(), "En sala se juega sin pausar el mundo")
	p.skip()
	GameState.shards = 1000
	p.play_result(SlotMachine.settle(0, _stops(0, [S.TOOTH, S.TOOTH, S.TOOTH]), _rng(3)))
	Net.trade.party.opened.emit()
	_check.call(not p.visible and not p.is_spinning() and GameState.shards == 1000 - 49 + 49 * 15, "Si se abre un trato, el panel se aparta y el premio ya estaba pagado")
	hud.queue_free()
	Net.leave_room()
	await _tree.process_frame
