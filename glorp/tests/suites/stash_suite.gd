extends RefCounted
## Alijo del Bastión: por ningún camino se pierde ni se duplica un objeto. Los del panel usan eventos
## de ratón, teclado y mando de verdad.

const SAVE_DIR: String = "user://test_stash"

var _check: Callable
var _tree: SceneTree
var _rng := RandomNumberGenerator.new()
var _hud: HUD
var _p: StashPanel


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_rng.seed = 41077
	_test_fuzz()
	_test_rules()
	_test_trade()
	_test_save()
	_test_disk()
	_test_art()
	GameState.start_new_run(31)
	_hud = HUD.new()
	tree.root.add_child(_hud)
	await tree.process_frame
	_p = _hud.stash_panel
	await _test_panel()
	await _test_panel_fuzz()
	await _test_keys()
	_hud.free()
	await tree.process_frame
	await _test_world()
	GameState.start_new_run(32)


# --- Utilidades ---------------------------------------------------------------------

func _make(id: String, qty: int = 1) -> ItemInstance:
	return LootGenerator.create_instance(id, GameEnums.ItemRarity.COMMON, 1, qty)


# Multiconjunto de bolsa, equipo y alijo: identidad para piezas únicas, total para lo apilable.
func _census() -> Dictionary:
	var all: Array = GameState.inventory.slots.duplicate()
	all.append_array(GameState.equipment.slots.values())
	for t: Inventory in GameState.stash.tabs:
		all.append_array(t.slots)
	var out: Dictionary = {}
	var seen: Dictionary = {}
	for it: ItemInstance in all:
		if it == null:
			continue
		if seen.has(it):
			out["repetido"] = true
		seen[it] = true
		var key: String = "%s/%d" % [it.base_data.id, it.rarity] if it.is_stackable() else "u%d" % it.uid
		out[key] = int(out.get(key, 0)) + it.quantity
		if it.quantity < 1 or it.quantity > maxi(1, it.base_data.max_stack):
			out["cantidad ilegal " + key] = it.quantity
	return out


# Igual, pero por contenido: sirve antes y después de guardar.
func _ledger() -> Dictionary:
	var out: Dictionary = {}
	for b: int in range(-1, Stash.TABS):
		for i: int in range(Inventory.CAPACITY):
			var it: ItemInstance = GameState.stash.item_at(GameState.inventory, Vector2i(b, i))
			if it != null:
				out["%d:%d" % [b, i]] = JSON.stringify(it.to_dict())
	return out


func _fill(b: Inventory, free: int) -> void:
	for i: int in range(Inventory.CAPACITY):
		b.slots[i] = null
	var order: Array = range(Inventory.CAPACITY)
	for k: int in range(Inventory.CAPACITY - free):
		var i: int = order.pop_at(_rng.randi() % order.size())
		if _rng.randf() < 0.45:
			var id: String = ["potion_hp", "potion_mana", "glorp_shard"][_rng.randi() % 3]
			b.slots[i] = _make(id, _rng.randi_range(1, ItemDatabase.get_item_data(id).max_stack))
		else:
			b.slots[i] = LootGenerator.generate_item(5, _rng.randi() % 4, _rng, {})


func _fill_all(free: int) -> void:
	_fill(GameState.inventory, free)
	for t: Inventory in GameState.stash.tabs:
		_fill(t, free)


func _spot() -> Vector2i:
	return Vector2i(_rng.randi_range(-1, Stash.TABS - 1), _rng.randi() % Inventory.CAPACITY)


# --- Modelo -------------------------------------------------------------------------

func _test_fuzz() -> void:
	var broken: int = 0
	var lied: int = 0
	var touched: int = 0
	var done: int = 0
	for round_i: int in range(15):
		GameState.start_new_run(100 + round_i)
		_fill_all([0, 1, 3, 12, 30][round_i % 5])
		var bag: Inventory = GameState.inventory
		var st: Stash = GameState.stash
		var before: Dictionary = _census()
		for i: int in range(300):
			var from: Vector2i = _spot()
			var it: ItemInstance = st.item_at(bag, from)
			var qty: int = _rng.randi_range(0, it.quantity + 1) if it != null and _rng.randf() < 0.5 else -1
			var roll: float = _rng.randf()
			if roll < 0.55:
				var to: Vector2i = _spot()
				var why: String = st.why_not(bag, from, to, qty)
				var res: String = st.move(bag, from, to, qty)
				lied += int(why != res)
				done += int(res == "")
			elif roll < 0.93:
				var was: int = it.quantity if it != null else 0
				var sent: String = st.send(bag, from, _rng.randi_range(-1, Stash.TABS - 1), qty)
				done += int(sent == "")
				touched += int(sent != "" and it != null and (st.item_at(bag, from) != it or it.quantity != was))
			elif roll < 0.98:
				st.sort(bag, _rng.randi_range(-1, Stash.TABS - 1))
			elif it != null and from.x == Stash.BAG: # la bolsa sigue viva por su cuenta
				var spot := Vector2i(ItemMover.GRID, from.y)
				ItemMover.give_back(bag, GameState.equipment, spot, ItemMover.take(bag, GameState.equipment, spot, 1))
			broken += int(_census() != before)
	_check.call(broken == 0, "Alijo: 4500 movimientos al azar sin perder ni duplicar (%d fallos)" % broken)
	_check.call(lied == 0, "Alijo: why_not acierta lo que hará move (%d)" % lied)
	_check.call(touched == 0, "Alijo: lo que no se puede no toca nada (%d)" % touched)
	_check.call(done > 1200, "Alijo: la prueba mueve de verdad (%d)" % done)


func _test_rules() -> void:
	GameState.start_new_run(5)
	var bag: Inventory = GameState.inventory
	var st: Stash = GameState.stash
	_check.call(st.count() == 0 and st.tabs.size() == 3, "Partida nueva: alijo vacío de tres pestañas")
	var most: int = ItemDatabase.get_item_data("potion_hp").max_stack
	for i: int in range(Inventory.CAPACITY):
		bag.slots[i] = null
		st.tabs[0].slots[i] = _make("iron_blade_1h")
	st.tabs[0].slots[7] = _make("potion_hp", most - 2)
	bag.slots[9] = _make("potion_hp", 5)
	_check.call(st.send(bag, Vector2i(-1, 9), 0) == "" and bag.get_item(9).quantity == 3 and st.tabs[0].get_item(7).quantity == most, "Pestaña llena: entra lo que cabe en la pila y el resto se queda")
	_check.call(st.send(bag, Vector2i(-1, 9), 0) != "" and bag.get_item(9).quantity == 3, "Pestaña llena: si no cabe nada, avisa y no toca")
	var sword: ItemInstance = _make("iron_blade_1h")
	bag.slots[20] = sword
	var old: ItemInstance = st.tabs[0].get_item(3)
	_check.call(st.move(bag, Vector2i(-1, 20), Vector2i(0, 3)) == "" and st.tabs[0].get_item(3) == sword and bag.get_item(20) == old, "Alijo lleno: se puede intercambiar")
	_check.call(st.move(bag, Vector2i(-1, 9), Vector2i(0, 3), 1) != "" and bag.get_item(9).quantity == 3, "Media pila sobre otra pieza: no")
	_check.call(st.move(bag, Vector2i(-1, 9), Vector2i(1, 0), 1) == "" and bag.get_item(9).quantity == 2 and st.tabs[1].get_item(0).quantity == 1, "Media pila a una casilla libre")
	for bad: Vector2i in [Vector2i(3, 0), Vector2i(-2, 0), Vector2i(0, 40), Vector2i(0, -1), Stash.NOWHERE]:
		_check.call(st.move(bag, Vector2i(-1, 9), bad) != "" and st.move(bag, bad, Vector2i(-1, 9)) != "" and bag.get_item(9).quantity == 2, "Posición imposible %s: nada" % bad)
	var belt: Array = bag.slots.slice(0, 4)
	st.sort(bag, Stash.BAG)
	_check.call(bag.slots.slice(0, 4) == belt, "Ordenar la bolsa respeta el cinturón")
	# Encargos de Juan
	var quest_id: String = ""
	for q: Dictionary in QuestCatalog.MAIN_QUESTS:
		for v: Variant in q.values():
			if v is String and ItemDatabase.get_item_data(v) != null and ItemDatabase.get_item_data(v).quest:
				quest_id = v
	_check.call(quest_id != "", "Hay un objeto de encargo con el que probar")
	bag.slots[30] = _make(quest_id)
	var errand: ItemInstance = bag.get_item(30)
	st.tabs[2].slots[0] = _make("iron_blade_1h")
	_check.call(st.send(bag, Vector2i(-1, 30), 1) != "" and st.move(bag, Vector2i(-1, 30), Vector2i(1, 5)) != "" and st.move(bag, Vector2i(2, 0), Vector2i(-1, 30)) != "" and bag.get_item(30) == errand, "Los encargos no entran al alijo, tampoco de rebote")


func _test_trade() -> void:
	GameState.start_new_run(6)
	var bag: Inventory = GameState.inventory
	var st: Stash = GameState.stash
	bag.slots[10] = _make("potion_hp", 6)
	bag.slots[11] = _make("iron_blade_1h")
	st.tabs[0].slots[0] = _make("iron_blade_1h")
	GameState.reserved = {bag.get_item(10).uid: 2, bag.get_item(11).uid: 1}
	var before: Dictionary = _ledger()
	_check.call(st.send(bag, Vector2i(-1, 10), 0) != "" and st.move(bag, Vector2i(-1, 11), Vector2i(0, 1)) != "", "Lo ofrecido en un trato no entra al alijo")
	_check.call(st.move(bag, Vector2i(0, 0), Vector2i(-1, 11)) != "" and st.sort(bag, Stash.BAG) != "", "Ni se intercambia ni se ordena")
	_check.call(_ledger() == before, "Con el trato abierto nada se mueve")
	GameState.reserved = {}
	_check.call(st.send(bag, Vector2i(-1, 11), 0) == "", "Al acabar el trato, sí")


func _reload() -> void:
	var text: String = JSON.stringify(GameState.to_dict(), "", false, true)
	GameState.start_new_run(999)
	GameState.load_dict(JSON.parse_string(text) as Dictionary)


func _test_save() -> void:
	GameState.start_new_run(7)
	_fill_all(4)
	var before: Dictionary = _ledger()
	_reload()
	_check.call(_ledger() == before and before.size() == 36 * 4, "Guardar y cargar: todo en su casilla (%d)" % before.size())
	GameState.start_new_run(8)
	_check.call(GameState.stash.count() == 0, "Otro personaje no hereda el alijo")
	# Partida de antes del alijo
	var old: Dictionary = GameState.to_dict()
	old.erase("stash")
	GameState.stash.tabs[0].slots[0] = _make("iron_blade_1h")
	GameState.load_dict(old)
	_check.call(GameState.stash.count() == 0 and GameState.inventory.get_item(0) != null, "Partida vieja: carga con el alijo vacío")
	# Basura: nada revienta y lo bueno sobrevive
	var good: Dictionary = _make("iron_blade_1h").to_dict()
	for bad: Variant in [null, 5, "x", [], {"tabs": 3}, {"tabs": [1, null, "a"]}, {"tabs": [], "aside": 4}]:
		old["stash"] = bad
		GameState.load_dict(old)
		_check.call(GameState.stash.count() == 0, "Alijo ilegible (%s): vacío" % str(bad))
	var broken_items: Dictionary = {"0": good, "1": 7, "2": {"id": 4}, "3": good.merged({"qty": "muchas"}, true), "4": good.merged({"affixes": {}}, true), "5": good.merged({"affixes": [{"bonuses": {"strength": []}}]}, true), "6": good.merged({"rarity": 99, "level": 1e9, "qty": 500}, true)}
	old["stash"] = {"tabs": [broken_items, {}, {}, {"0": good}], "aside": []}
	GameState.load_dict(old)
	var odd: ItemInstance = GameState.stash.tabs[0].get_item(6)
	_check.call(GameState.stash.count() == 3 and odd.rarity < GameEnums.ItemRarity.size() and odd.item_level <= Stash.MAX_LEVEL and odd.quantity == 1, "Fichas rotas fuera; lo demás, dentro de rango (%d)" % GameState.stash.count())
	# Casillas fuera de sitio y objetos que esta versión no conoce
	var alien: Dictionary = good.merged({"id": "cosa_del_futuro"}, true)
	old["stash"] = {"tabs": [{"0": good, "00": good, "77": good, "-3": good, "zz": good, "9": alien}]}
	GameState.load_dict(old)
	_check.call(GameState.stash.count() == 5 and GameState.stash.aside.size() == 1, "Lo mal colocado encuentra casilla y lo desconocido se aparta")
	_reload()
	_check.call(GameState.stash.count() == 5 and GameState.stash.aside.size() == 1 and GameState.stash.aside[0]["id"] == "cosa_del_futuro", "Lo apartado sobrevive a otro guardado, sin duplicarse")


func _test_disk() -> void:
	var dir: String = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	var id: String = SaveManager.create_character("Alijera", {})
	_check.call(id != "", "Personaje de prueba creado")
	GameState.inventory.set_item(20, _make("iron_blade_1h"))
	GameState.stash.send(GameState.inventory, Vector2i(-1, 20), 2)
	EventBus.inventory_changed.emit()
	_check.call(float(SaveManager.get("_dirty_in")) >= 0.0, "Mover al alijo programa un guardado")
	var before: Dictionary = _ledger()
	SaveManager.save_current()
	SaveManager.release_current()
	GameState.start_new_run(1)
	_check.call(SaveManager.load_character(id) and _ledger() == before and GameState.stash.tabs[2].get_item(0) != null, "Del disco vuelve igual")
	SaveManager.delete_character(id)
	SaveManager.release_current()
	SaveManager.save_dir = dir


func _test_art() -> void:
	var sizes: bool = true
	for anim: String in ["idle", "lid", "open"]:
		var frames: Array[Image] = StashArt.build_animation(StashArt.SPRITE_ID, anim)
		sizes = sizes and frames.size() > 1 and frames.all(func(i: Image) -> bool: return i.get_size() == StashArt.SIZE)
	_check.call(sizes, "Cofre: tres animaciones del mismo tamaño")
	var lid: Array[Image] = StashArt.build_animation(StashArt.SPRITE_ID, "lid")
	_check.call(lid[0].get_data() == StashArt.build_animation(StashArt.SPRITE_ID, "idle")[0].get_data() and lid[-1].get_data() == StashArt.build_animation(StashArt.SPRITE_ID, "open")[0].get_data(), "Cofre: la tapa empieza cerrada y acaba abierta")
	_check.call(lid[-1].get_used_rect().size.y > lid[0].get_used_rect().size.y, "Cofre: abierto es más alto")


# --- Panel --------------------------------------------------------------------------

func _cell(side: int, idx: int) -> Vector2:
	return (_p._cells[side][idx]["panel"] as Panel).get_global_rect().get_center()


# Lo recibe la casilla donde se pulsó, como hace Godot mientras el botón sigue apretado.
func _mouse(side: int, idx: int, at: Vector2, button: int, down: bool, shift: bool = false) -> void:
	var ctrl: Control = _p._cells[side][idx]["panel"]
	var ev := InputEventMouseButton.new()
	ev.button_index = button as MouseButton
	ev.pressed = down
	ev.shift_pressed = shift
	ev.position = ctrl.get_global_transform_with_canvas().affine_inverse() * at
	ctrl.gui_input.emit(ev)


func _motion(side: int, idx: int, at: Vector2) -> void:
	var ctrl: Control = _p._cells[side][idx]["panel"]
	var ev := InputEventMouseMotion.new()
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = ctrl.get_global_transform_with_canvas().affine_inverse() * at
	ctrl.gui_input.emit(ev)


func _drag(side: int, idx: int, to: Vector2, shift: bool = false, release: bool = true) -> void:
	_mouse(side, idx, _cell(side, idx), MOUSE_BUTTON_LEFT, true, shift)
	_motion(side, idx, _cell(side, idx) + Vector2(6.0, 0.0))
	_motion(side, idx, to)
	if release:
		_mouse(side, idx, to, MOUSE_BUTTON_LEFT, false, shift)


func _click(side: int, idx: int, button: int = MOUSE_BUTTON_LEFT, shift: bool = false) -> void:
	_mouse(side, idx, _cell(side, idx), button, true, shift)
	_mouse(side, idx, _cell(side, idx), button, false, shift)


func _open() -> void:
	EventBus.stash_requested.emit(null)
	await _tree.process_frame
	await _tree.process_frame


func _clear() -> void:
	for i: int in range(Inventory.CAPACITY):
		GameState.inventory.slots[i] = null
		for t: Inventory in GameState.stash.tabs:
			t.slots[i] = null


func _test_panel() -> void:
	await _open()
	_check.call(_p.visible and _hud.is_modal_open(), "El cofre abre el panel")
	var r: Rect2 = _p.get_global_rect()
	_check.call(Rect2(0.0, 0.0, 640.0, HUD.PANEL_BOTTOM + 1.0).encloses(r), "El panel cabe en pantalla sin tapar la consola (%s)" % r)
	_clear()
	var bag: Inventory = GameState.inventory
	var tabs: Array[Inventory] = GameState.stash.tabs
	var sword: ItemInstance = _make("iron_blade_1h")
	bag.slots[12] = sword
	bag.slots[13] = _make("potion_hp", 7)
	EventBus.inventory_changed.emit()
	_drag(1, 12, _cell(0, 5))
	_check.call(tabs[0].get_item(5) == sword and bag.get_item(12) == null, "Arrastrar de la bolsa al alijo")
	_click(0, 5, MOUSE_BUTTON_RIGHT)
	_check.call(bag.get_item(0) == sword and tabs[0].get_item(5) == null, "Clic derecho: vuelve a la bolsa")
	_click(1, 0, MOUSE_BUTTON_LEFT, true)
	_check.call(tabs[0].get_item(0) == sword, "Mayús+clic: al otro lado")
	_drag(1, 13, _cell(0, 9), true)
	_check.call(bag.get_item(13).quantity == 4 and tabs[0].get_item(9).quantity == 3, "Mayús y arrastrar: media pila")
	_drag(1, 13, _p._tab_btns[2].get_global_rect().get_center())
	_check.call(bag.get_item(13) == null and tabs[2].get_item(0).quantity == 4 and _p.tab == 0, "Soltar en una pestaña guarda ahí")
	var before: Dictionary = _ledger()
	for out: Vector2 in [Vector2(2.0, 2.0), Vector2(320.0, 340.0), _p.get_global_rect().position + Vector2(30.0, 12.0)]:
		_drag(0, 0, out)
	_check.call(_ledger() == before, "Soltar fuera no tira nada al suelo")
	# Clic, cambio de pestaña y clic
	_click(0, 0)
	_p._tab_btns[1].pressed.emit()
	_click(0, 3)
	_check.call(tabs[1].get_item(3) == sword and tabs[0].get_item(0) == null, "Elegir, cambiar de pestaña y colocar")
	_check.call(_p._tab_btns[1].text.ends_with("1/40") and _p._total.text.contains("3/120"), "Contadores al día (%s, %s)" % [_p._tab_btns[1].text, _p._total.text])
	# A medias
	before = _ledger()
	for way: String in ["esc", "cerrar", "zona", "foco", "pestaña", "carga"]:
		await _open()
		_p.select_tab(1)
		_drag(0, 3, _cell(1, 20), false, false)
		var held: bool = _p.is_dragging()
		match way:
			"esc":
				var ev := InputEventAction.new()
				ev.action = "pause"
				ev.pressed = true
				_p._input(ev)
				_check.call(_p.visible, "Esc suelta primero el arrastre")
			"cerrar":
				_hud.call("_handle_escape")
				_check.call(not _p.visible and not _tree.paused, "Esc cierra el panel sin pausar")
			"zona":
				EventBus.zone_changed.emit("overworld", "Páramo")
				_check.call(not _p.visible, "Cambiar de zona cierra el alijo")
			"foco":
				_p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"pestaña":
				_p.select_tab(2)
			"carga": # guardar y cargar con la pieza en la mano
				_reload()
		_check.call(held and not _p.is_dragging(), "A medias (%s): se suelta" % way)
		_mouse(0, 3, _cell(1, 20), MOUSE_BUTTON_LEFT, false)
		_check.call(_ledger() == before, "A medias (%s): nada se pierde ni se mueve" % way)
	# Guardar con algo en la mano: el archivo lo tiene en su sitio
	await _open()
	_p.select_tab(1)
	_drag(0, 3, _cell(1, 20), false, false)
	_check.call((GameState.to_dict()["stash"]["tabs"][1] as Dictionary).has("3"), "Guardar a medias incluye lo que hay en la mano")
	# La pieza desaparece por otra vía mientras se arrastra
	tabs = GameState.stash.tabs
	tabs[1].slots[3] = null
	EventBus.inventory_changed.emit()
	_mouse(0, 3, _cell(1, 20), MOUSE_BUTTON_LEFT, false)
	_check.call(GameState.inventory.get_item(20) == null, "Si la pieza ya no está, soltar no la inventa")
	# Convive con los demás paneles
	_hud.toggle_inventory()
	_check.call(not _p.visible and _hud.inventory_panel.visible, "Abrir el inventario cierra el alijo")
	_hud.call("_close_all_panels")


func _test_panel_fuzz() -> void:
	await _open()
	_fill_all(5)
	EventBus.inventory_changed.emit()
	var before: Dictionary = _census()
	var broken: int = 0
	var places: Dictionary = {}
	for i: int in range(500):
		var side: int = _rng.randi() % 2
		var idx: int = _rng.randi() % 40
		var shift: bool = _rng.randf() < 0.4
		match _rng.randi() % 8:
			0, 1, 2:
				_drag(side, idx, _cell(_rng.randi() % 2, _rng.randi() % 40), shift)
			3:
				_drag(side, idx, _p._tab_btns[_rng.randi() % 3].get_global_rect().get_center(), shift)
			4:
				_click(side, idx, [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE][_rng.randi() % 3], shift)
			5:
				_p.select_tab(_rng.randi() % 3)
			6:
				_drag(side, idx, Vector2(_rng.randf() * 640.0, _rng.randf() * 360.0), shift, _rng.randf() < 0.6)
			7:
				if i % 40 == 7:
					_p._on_sort(side)
				else:
					_click(side, idx)
		broken += int(_census() != before)
		places[_ledger().hash()] = true
	_check.call(broken == 0, "Panel: 500 gestos al azar sin perder ni duplicar (%d fallos)" % broken)
	_check.call(places.size() > 200, "Panel: los gestos mueven de verdad (%d)" % places.size())
	_hud.call("_close_all_panels")


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	_p._input(ev)


func _pad(button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	_p._input(ev)


func _test_keys() -> void:
	_clear()
	var sword: ItemInstance = _make("iron_blade_1h")
	GameState.inventory.slots[8] = sword
	_p.select_tab(0)
	await _open()
	for i: int in range(9): # la primera pulsación enseña el cursor; ocho más cruzan a la bolsa
		_key(KEY_RIGHT)
	_key(KEY_DOWN)
	_key(KEY_SPACE)
	_check.call(GameState.stash.tabs[0].get_item(0) == sword, "Teclado: flechas y Espacio mandan al alijo")
	_key(KEY_2)
	_check.call(_p.tab == 1, "Teclado: los números cambian de pestaña")
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	_check.call(_p.tab == 0, "Mando: los gatillos cambian de pestaña")
	for i: int in range(12):
		_pad(JOY_BUTTON_DPAD_LEFT)
	_pad(JOY_BUTTON_DPAD_UP)
	_pad(JOY_BUTTON_A)
	_pad(JOY_BUTTON_DPAD_RIGHT)
	_pad(JOY_BUTTON_A)
	_check.call(GameState.stash.tabs[0].get_item(1) == sword, "Mando: A coge y A coloca")
	_pad(JOY_BUTTON_X)
	_check.call(GameState.inventory.get_item(0) == sword, "Mando: X manda al otro lado")
	_pad(JOY_BUTTON_B)
	_check.call(not _p.visible, "Mando: B cierra")


# --- Mundo --------------------------------------------------------------------------

func _test_world() -> void:
	GameState.start_new_run(700)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.process_frame
	world.load_zone("hub", "default")
	await _tree.process_frame
	var hub: ZoneData = world.get_current_zone()
	var found: Array = _tree.get_nodes_in_group("interactables").filter(func(n: Node) -> bool:
		return n is WorldInteractable and not n.is_queued_for_deletion() and (n as WorldInteractable).kind == WorldInteractable.Kind.STASH)
	_check.call(found.size() == 1, "Un solo cofre en el Bastión")
	var chest: WorldInteractable = found[0]
	var start: Vector2i = hub.spawns["default"] as Vector2i
	var t: Vector2i = hub.stash_tile
	_check.call(ZoneGenerator.is_reachable(hub, start, t + Vector2i(0, 1)) and hub.get_tile(t.x, t.y) == ZoneData.TileType.FLOOR, "Se llega al cofre y no pisa calzada")
	_check.call(not hub.props.any(func(p: Dictionary) -> bool: return p["tile"] == t), "Nada encima del cofre")
	_check.call(world.hub_portal_spot().distance_to(chest.global_position) > 48.0, "El portal del grupo no cae encima")
	for n: Node in _tree.get_nodes_in_group("interactables"):
		if n != chest and not n.is_queued_for_deletion():
			_check.call((n as Node2D).global_position.distance_to(chest.global_position) > WorldInteractable.PROMPT_DIST * 1.5, "No se pelea por la tecla E con %s" % str(n.get("label_text")))
	for id: String in ["overworld"]:
		_check.call(ZoneGenerator.generate_zone(id, 5).stash_tile.x < 0, "Fuera del Bastión no hay alijo")
	var hud: HUD = world.get("_hud") as HUD
	var hero: Player = world.get_player()
	hero.global_position = chest.global_position + Vector2(0.0, 16.0)
	hero.call("_try_interact")
	await _tree.create_timer(0.5).timeout
	_check.call(hud.stash_panel.visible and float(chest.get("_lid")) == 1.0, "[E] abre el panel y la tapa")
	_check.call(not (chest.get("_prompt_panel") as Control).visible, "Con el cofre abierto no hay rótulo que tape la tapa")
	hero.global_position = chest.global_position + Vector2(0.0, 120.0)
	await _tree.create_timer(0.5).timeout
	_check.call(not hud.stash_panel.visible and float(chest.get("_lid")) == 0.0, "Al alejarse se cierran los dos")
	hero.global_position = chest.global_position + Vector2(0.0, 16.0)
	hero.call("_try_interact")
	world.load_zone("overworld", "from_hub")
	await _tree.process_frame
	await _tree.process_frame
	_check.call(not hud.stash_panel.visible, "Con el viaje se cierra el alijo")
	world.queue_free()
	await _tree.process_frame
