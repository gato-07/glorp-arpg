extends RefCounted

# Arrastrar y soltar: nunca se duplica ni se pierde un objeto. Usa eventos de ratón reales.
var _check: Callable
var _tree: SceneTree
var _gs: Node
var _world: Node2D
var _hud: HUD
var _ip: InventoryPanel
var _rng := RandomNumberGenerator.new()


class _FakeWorld:
	extends Node2D
	var floor_items: Array[ItemInstance] = []
	var accept: bool = true

	func drop_item_near_player(item: ItemInstance) -> bool:
		if accept:
			floor_items.append(item)
		return accept


class _FakeBuffs:
	extends BuffState

	func get_active() -> Array[Dictionary]:
		return [{"id": "x", "name": "Furia", "icon_id": "potion_hp", "remaining": 75.0, "duration": 90.0}]


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_tree = tree
	_rng.seed = 90210
	_gs = tree.root.get_node("GameState")
	_test_mover_fuzz()
	_test_sort()
	_test_compare()
	_test_verdict()
	_test_auto_equip()

	_gs.call("start_new_run", 11)
	_world = _FakeWorld.new()
	_world.add_to_group("world_root")
	tree.root.add_child(_world)
	_hud = HUD.new()
	tree.root.add_child(_hud)
	await tree.process_frame
	_hud.toggle_inventory()
	await tree.process_frame
	await tree.process_frame
	_ip = _hud.inventory_panel
	await _test_mouse()
	await _test_mouse_fuzz()
	await _test_hud_layout()
	_hud.free()
	_world.free()
	await _test_real_world()
	_gs.set("character_name", "")
	_gs.call("start_new_run", 12)


# ---------------------------------------------------------------- Utilidades

func _make(id: String, qty: int = 1) -> ItemInstance:
	return LootGenerator.create_instance(id, GameEnums.ItemRarity.COMMON, 1, qty)


func _find(pred: Callable) -> String:
	for d: ItemData in ItemDatabase.get_equippable_pool():
		if pred.call(d):
			return d.id
	return ""


func _two_hand() -> String:
	return _find(func(d: ItemData) -> bool: return d.handedness == GameEnums.WeaponHandedness.TWO_HAND)


func _one_hand() -> String:
	return _find(func(d: ItemData) -> bool: return d.handedness == GameEnums.WeaponHandedness.ONE_HAND)


func _ring() -> String:
	return _find(func(d: ItemData) -> bool: return d.equip_slot == GameEnums.EquipSlot.RING_1 and d.category != GameEnums.ItemCategory.WEAPON)


# Multiconjunto: identidad para piezas únicas, cantidad total para lo apilable.
func _census(inv: Inventory, eq: Equipment, extra: Array[ItemInstance]) -> Dictionary:
	var all: Array = inv.slots.duplicate()
	all.append_array(eq.slots.values())
	all.append_array(extra)
	var out: Dictionary = {}
	for it: ItemInstance in all:
		if it == null:
			continue
		var key: String = "%s/%d" % [it.base_data.id, it.rarity] if it.is_stackable() else "uid%d" % it.uid
		out[key] = int(out.get(key, 0)) + it.quantity
		if it.quantity < 1 or it.quantity > maxi(1, it.base_data.max_stack):
			out["cantidad ilegal " + key] = it.quantity
	return out


func _legal(eq: Equipment) -> bool:
	for slot: int in eq.slots:
		var it: ItemInstance = eq.get_item(slot)
		if it != null and not eq.can_equip_in_slot(it, slot):
			return false
	return not (eq.is_offhand_blocked_by_two_hand() and eq.get_item(GameEnums.EquipSlot.OFF_HAND) != null)


func _random_fill(inv: Inventory, eq: Equipment, free: int) -> void:
	for i: int in range(Inventory.CAPACITY):
		inv.slots[i] = null
	for slot: int in eq.slots:
		eq.slots[slot] = null
	for i: int in range(Inventory.CAPACITY - free):
		if _rng.randf() < 0.3:
			inv.slots[i] = _make(["potion_hp", "potion_mana", "glorp_shard"][_rng.randi() % 3], _rng.randi_range(1, 5))
		elif _rng.randf() < 0.4:
			inv.slots[i] = _make([_two_hand(), _one_hand(), _ring()][_rng.randi() % 3])
		else:
			inv.slots[i] = LootGenerator.generate_item(5, _rng.randi() % 4, _rng, {})


func _random_spot(eq: Equipment) -> Vector2i:
	if _rng.randf() < 0.45:
		return Vector2i(ItemMover.EQUIP, int(eq.slots.keys()[_rng.randi() % eq.slots.size()]))
	return Vector2i(ItemMover.GRID, _rng.randi() % Inventory.CAPACITY)


# ---------------------------------------------------------------- Modelo

func _test_mover_fuzz() -> void:
	var lost: int = 0
	var illegal: int = 0
	var lied: int = 0
	var done: int = 0
	for round_i: int in range(24):
		var inv := Inventory.new()
		var eq := Equipment.new()
		_random_fill(inv, eq, [0, 0, 1, 2, 8][round_i % 5])
		var before: Dictionary = _census(inv, eq, [])
		for i: int in range(500):
			var from: Vector2i = _random_spot(eq)
			var to: Vector2i = _random_spot(eq)
			var it: ItemInstance = ItemMover.item_at(inv, eq, from)
			var qty: int = -1
			if it != null and it.quantity > 1 and _rng.randf() < 0.5:
				qty = _rng.randi_range(1, it.quantity)
			var predicted: bool = ItemMover.why_not(inv, eq, from, to, qty) == ""
			var ok: bool = bool(ItemMover.move(inv, eq, from, to, qty)["ok"])
			done += 1 if ok else 0
			lied += 1 if ok != predicted else 0
			if _rng.randf() < 0.05:
				var some: int = _rng.randi_range(1, 3)
				var out: ItemInstance = ItemMover.take(inv, eq, from, some)
				if out != null:
					ItemMover.give_back(inv, eq, from, out)
			if i % 10 == 0 or i > 490:
				lost += 1 if _census(inv, eq, []) != before else 0
				illegal += 0 if _legal(eq) else 1
	_check.call(lost == 0, "Mover: 12000 movimientos sin perder ni duplicar (%d fallos)" % lost)
	_check.call(illegal == 0, "Mover: el equipo siempre queda en un estado válido (%d)" % illegal)
	_check.call(lied == 0, "Mover: why_not acierta siempre lo que hará move (%d)" % lied)
	_check.call(done > 2000, "Mover: la prueba ejerce movimientos reales (%d)" % done)

	# Dos manos con ambas manos ocupadas
	var inv := Inventory.new()
	var eq := Equipment.new()
	for i: int in range(Inventory.CAPACITY):
		inv.slots[i] = _make(_ring())
	inv.slots[7] = _make(_two_hand())
	eq.slots[GameEnums.EquipSlot.MAIN_HAND] = _make(_one_hand())
	eq.slots[GameEnums.EquipSlot.OFF_HAND] = _make(_one_hand())
	var snapshot: Array = inv.slots.duplicate()
	var main := Vector2i(ItemMover.EQUIP, GameEnums.EquipSlot.MAIN_HAND)
	var there := Vector2i(ItemMover.GRID, 7)
	_check.call(not bool(ItemMover.move(inv, eq, there, main)["ok"]) and inv.slots == snapshot, "Dos manos: con la bolsa llena no cambia nada (rejilla a mano)")
	_check.call(not bool(ItemMover.move(inv, eq, main, there)["ok"]) and inv.slots == snapshot, "Dos manos: con la bolsa llena no cambia nada (mano a rejilla)")
	inv.slots[20] = null
	_check.call(bool(ItemMover.move(inv, eq, main, there)["ok"]) and eq.is_offhand_blocked_by_two_hand() and inv.slots[20] != null and _legal(eq), "Dos manos: con un hueco, la secundaria pasa a la bolsa")


func _test_sort() -> void:
	var inv := Inventory.new()
	var eq := Equipment.new()
	_random_fill(inv, eq, 6)
	var before: Dictionary = _census(inv, eq, [])
	var belt: Array = inv.slots.slice(0, 4)
	inv.sort_items()
	_check.call(_census(inv, eq, []) == before, "Ordenar conserva todos los objetos")
	_check.call(inv.slots.slice(0, 4) == belt, "Ordenar no toca el cinturón")
	var ok: bool = true
	for i: int in range(5, Inventory.CAPACITY):
		var a: ItemInstance = inv.get_item(i - 1)
		var b: ItemInstance = inv.get_item(i)
		if b != null and (a == null or a.base_data.category > b.base_data.category):
			ok = false
	_check.call(ok, "Ordenar agrupa por tipo y sin huecos")
	var first: Array = inv.slots.duplicate()
	inv.sort_items()
	_check.call(inv.slots == first, "Ordenar dos veces da lo mismo")


func _test_compare() -> void:
	_gs.call("start_new_run", 11)
	var worn: ItemInstance = _gs.get("equipment").get_item(GameEnums.EquipSlot.MAIN_HAND)
	_check.call(ItemVerdict.rivals_of(worn).is_empty(), "Comparar: lo ya equipado no se compara consigo")
	var big: ItemInstance = _make(_two_hand())
	_check.call(ItemVerdict.rivals_of(big).size() == 2, "Comparar: a dos manos compite con ambas manos")
	_check.call(ItemCard.compare(worn, [worn]).is_empty(), "Comparar: piezas iguales sin diferencias")
	var other: ItemInstance = worn.duplicate_with_quantity(1)
	var bonus := AffixData.new()
	bonus.bonuses = StatBlock.new()
	bonus.bonuses.flat_hp = 12.0
	bonus.bonuses.strength = -2
	other.affixes.append(bonus)
	var rows: Array[Array] = ItemCard.compare(other, [worn])
	_check.call(rows.size() == 2 and rows[0][0] == "▼ 2 Fuerza" and rows[1][0] == "▲ 12 Vida", "Comparar: flechas por estadística (%s)" % str(rows))


# ---------------------------------------------------------------- Veredicto

func _hero(seed_value: int, level: int, attr: String) -> Equipment:
	_gs.call("start_new_run", seed_value)
	_gs.set("level", level)
	(_gs.get("allocated_attrs") as StatBlock).add_attr(attr, level * 3)
	var eq: Equipment = _gs.get("equipment")
	eq.wearer_level = level
	for s: int in eq.slots:
		eq.slots[s] = null
	_gs.call("recompute_stats")
	return eq


func _test_verdict() -> void:
	var eq: Equipment = _hero(21, 6, "strength")
	var helm: ItemInstance = LootGenerator.create_instance(_of_slot(GameEnums.EquipSlot.HEAD), 0, 6)
	_check.call(ItemVerdict.of(helm).kind == ItemVerdict.Kind.BETTER and ItemVerdict.of(helm).reason == "Ranura vacía", "Veredicto: con la ranura vacía lo dice")
	eq.slots[GameEnums.EquipSlot.HEAD] = helm
	_check.call(ItemVerdict.of(helm).kind == ItemVerdict.Kind.WORN, "Veredicto: se entera de que ya está puesto")
	_check.call(ItemVerdict.of(helm.duplicate_with_quantity(1)).kind == ItemVerdict.Kind.SAME, "Veredicto: dos piezas iguales son «Parecido»")
	eq.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance("cleaver_1h", 0, 4)
	var strong: ItemInstance = LootGenerator.create_instance("cleaver_1h", 0, 6)
	eq.slots[GameEnums.EquipSlot.OFF_HAND] = LootGenerator.create_instance("cleaver_1h", 0, 1)
	var up: ItemVerdict = ItemVerdict.of(strong)
	_check.call(up.kind == ItemVerdict.Kind.BETTER and up.slot == GameEnums.EquipSlot.MAIN_HAND and up.delta > 0.0 and up.unit == "daño/s", "Veredicto: la misma arma con más nivel mejora")
	var weak: ItemVerdict = ItemVerdict.of(LootGenerator.create_instance("cleaver_1h", 0, 2))
	_check.call(weak.kind == ItemVerdict.Kind.BETTER and weak.other_hand and weak.slot == GameEnums.EquipSlot.OFF_HAND, "Veredicto: avisa si a quien gana es al arma 2")
	eq.slots[GameEnums.EquipSlot.OFF_HAND] = strong
	_check.call(ItemVerdict.of(LootGenerator.create_instance("cleaver_1h", 0, 1)).kind == ItemVerdict.Kind.WORSE, "Veredicto: y con menos, peor")
	var far: ItemInstance = LootGenerator.create_instance("cleaver_1h", 0, 9)
	_check.call(ItemVerdict.of(far).kind == ItemVerdict.Kind.USELESS and ItemVerdict.of(far).reason.begins_with("Nivel 9 (tienes 6)"), "Veredicto: sin nivel no sirve")
	_gs.set("level", 9)
	_check.call(ItemVerdict.of(far).kind == ItemVerdict.Kind.BETTER, "Veredicto: al subir de nivel se vuelve a calcular")
	_gs.set("level", 6)
	_check.call(ItemVerdict.useful("strength") and not ItemVerdict.useful("intelligence"), "Veredicto: distingue los atributos que usa")
	_check.call(ItemVerdict.of(_make("potion_hp")).kind == ItemVerdict.Kind.NONE, "Veredicto: una poción no lleva")

	# El número de la ficha es el que sale al ponérselo de verdad.
	var wrong: String = ""
	var contradicts: String = ""
	for n: int in range(150):
		if n % 30 == 0:
			eq = _hero(30 + n, 8, ["strength", "dexterity", "intelligence", "dark_magic", "bizarre_tech"][n / 30])
		var it: ItemInstance = LootGenerator.generate_item(_rng.randi_range(4, 8), _rng.randi() % 4, _rng, {})
		if not it.is_equippable():
			continue
		var v: ItemVerdict = ItemVerdict.of(it)
		if v.kind == ItemVerdict.Kind.WORSE and not v.reason.to_lower().contains("menos") and not v.reason.begins_with("Quita") or v.kind == ItemVerdict.Kind.BETTER and not v.rivals.is_empty() and not v.reason.to_lower().contains("más"):
			contradicts = "%s: %s, %s" % [it.display_name, v.word(), v.reason]
		var bag := Inventory.new()
		bag.set_item(0, it)
		if not bool(eq.equip_from_inventory(bag, 0, v.slot)["ok"]):
			wrong = "no se equipa %s" % it.display_name
		_gs.call("recompute_stats")
		if ItemScaling.is_attack_weapon(it.base_data) and absf(ItemVerdict.dps(_gs.call("hand_stats", v.slot)) - v.value) > 1.0:
			wrong = "%s: %.1f y no %.1f" % [it.display_name, v.value, ItemVerdict.dps(_gs.call("hand_stats", v.slot))]
	_check.call(wrong == "", "Veredicto: el daño/s prometido es el que sale (%s)" % wrong)
	_check.call(contradicts == "", "Veredicto: el motivo no contradice a la palabra (%s)" % contradicts)


func _of_slot(slot: int, hands: int = -1) -> String:
	for d: ItemData in ItemDatabase.get_all_items():
		if d.equip_slot == slot and (hands < 0 or d.handedness == hands):
			return d.id
	return ""


func _label_texts(root: Node) -> Array[String]:
	var out: Array[String] = []
	for l: Node in root.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out.append((l as Label).text)
	return out


# De un vistazo: pocos bonos, el efecto único siempre y todo lo demás solo con Alt.
func _test_card(tip: ItemTooltip) -> void:
	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	var long: String = ""
	var no_star: String = ""
	var out: String = ""
	var plain: String = ""
	for d: ItemData in ItemDatabase.get_all_items():
		var it: ItemInstance = LootGenerator.create_instance(d.id, GameEnums.ItemRarity.UNIQUE if d.category != GameEnums.ItemCategory.CONSUMABLE and d.category != GameEnums.ItemCategory.MATERIAL else 0, 6)
		tip.show_item(it, Vector2(400.0, 200.0))
		await _tree.process_frame
		var lines: Array[String] = _label_texts(tip)
		if lines.filter(func(l: String) -> bool: return l.begins_with("+") or l.begins_with("-")).size() > ItemCard.MAX_BONUSES + 1: # y el número grande
			long = d.id
		if it.unique_effect_text != "" and not lines.has("★ " + it.unique_effect_text):
			no_star = d.id
		if not it.is_equippable() and lines.size() > 4:
			plain = "%s %s" % [d.id, lines]
		if not it.is_equippable():
			continue
		Input.action_press(ItemCard.DETAIL_ACTION)
		await _tree.process_frame
		await _tree.process_frame
		if not screen.encloses(tip.get_global_rect()):
			out = "%s %s" % [d.id, tip.get_global_rect()]
		if not tip._card.detailed or it.unique_effect_text != "" and not _label_texts(tip).has("★ " + it.unique_effect_text):
			no_star = d.id + " (detalle)"
		Input.action_release(ItemCard.DETAIL_ACTION)
	_check.call(long == "", "Ficha: como mucho cuatro bonos (%s)" % long)
	_check.call(no_star == "", "Ficha: el efecto único siempre se ve (%s)" % no_star)
	_check.call(plain == "", "Ficha: lo que no se equipa, en una o dos líneas (%s)" % plain)
	_check.call(out == "", "Ficha: el detalle con Alt cabe en la pantalla (%s)" % out)


func _test_auto_equip() -> void:
	var eq: Equipment = _hero(23, 6, "strength")
	var helm: String = _of_slot(GameEnums.EquipSlot.HEAD)
	var inv: Inventory = _gs.get("inventory")
	for i: int in range(Inventory.CAPACITY):
		inv.set_item(i, _make(helm))
	var hp: float = (_gs.get("computed_stats") as ComputedStats).armor
	var got: ItemInstance = LootGenerator.create_instance(helm, 0, 6)
	_check.call(bool(_gs.call("auto_equip", got)) and eq.get_item(GameEnums.EquipSlot.HEAD) == got and (_gs.get("computed_stats") as ComputedStats).armor > hp, "Autoequipar: ranura vacía, incluso con la bolsa llena")
	_check.call(not bool(_gs.call("auto_equip", _make(helm))) and eq.get_item(GameEnums.EquipSlot.HEAD) == got, "Autoequipar: no cambia lo que llevas")
	var slot_of := func(id: String, level: int = 1) -> int: return int(_gs.call("auto_equip_slot", LootGenerator.create_instance(id, 0, level)))
	_check.call(slot_of.call("cleaver_1h", 9) == -1, "Autoequipar: sin nivel, a la bolsa")
	for want: int in [GameEnums.EquipSlot.RING_1, GameEnums.EquipSlot.RING_2, -1]:
		_check.call(slot_of.call(_ring()) == want, "Autoequipar: anillo a la ranura libre (%d)" % want)
		_gs.call("auto_equip", _make(_ring()))
	var one: String = "cleaver_1h"
	var two: String = _two_hand()
	var shield: String = _of_slot(GameEnums.EquipSlot.OFF_HAND, GameEnums.WeaponHandedness.OFFHAND_ONLY)
	var main: int = GameEnums.EquipSlot.MAIN_HAND
	var off: int = GameEnums.EquipSlot.OFF_HAND
	_check.call(slot_of.call(one) == main and slot_of.call(two) == main and slot_of.call(shield) == off, "Autoequipar: desarmado coge cualquier arma")
	eq.slots[main] = _make(one)
	_check.call(slot_of.call(one) == -1 and slot_of.call(two) == -1 and slot_of.call(shield) == off, "Autoequipar: con un arma, solo el escudo")
	eq.slots[main] = null
	eq.slots[off] = _make(one)
	_check.call(slot_of.call(one) == -1 and slot_of.call(two) == -1, "Autoequipar: el arma 2 también cuenta como arma")
	eq.slots[off] = _make(shield)
	_check.call(slot_of.call(one) == main and slot_of.call(two) == -1, "Autoequipar: a dos manos no quita el escudo")
	eq.slots[main] = _make(two)
	eq.slots[off] = null
	_check.call(slot_of.call(shield) == -1, "Autoequipar: sin mano libre no hay escudo")
	eq.slots[GameEnums.EquipSlot.HEAD] = null
	var drop := LootDrop.new()
	drop.setup_item(got, Vector2.ZERO)
	drop.wait_for_player_to_leave(null)
	drop.free()
	_check.call(int(_gs.call("auto_equip_slot", got)) == -1 and slot_of.call(helm) == GameEnums.EquipSlot.HEAD, "Autoequipar: lo tirado a propósito no vuelve a ponerse")


# ---------------------------------------------------------------- Ratón

func _mouse(at: Vector2, button: int = 0, pressed: bool = false, mask: int = 0, shift: bool = false) -> void:
	var p: Vector2 = _tree.root.get_final_transform() * at
	var ev: InputEventMouse = null
	if button > 0:
		var b := InputEventMouseButton.new()
		b.button_index = button as MouseButton
		b.pressed = pressed
		b.shift_pressed = shift
		ev = b
	else:
		ev = InputEventMouseMotion.new()
	ev.button_mask = mask
	ev.position = p
	ev.global_position = p
	_tree.root.push_input(ev)


func _grab(a: Vector2, b: Vector2, shift: bool = false) -> void:
	_mouse(a)
	_mouse(a, MOUSE_BUTTON_LEFT, true, 1, shift)
	_mouse(a.lerp(b, 0.4), 0, false, 1)
	_mouse(b, 0, false, 1)


func _drag(a: Vector2, b: Vector2, shift: bool = false) -> void:
	_grab(a, b, shift)
	_mouse(b, MOUSE_BUTTON_LEFT, false, 0, shift)


func _at(kind: int, idx: int) -> Vector2:
	return (_ip.call("_rect_of", Vector2i(kind, idx)) as Rect2).get_center()


func _inv(i: int) -> ItemInstance:
	return _gs.get("inventory").get_item(i)


func _put(i: int, it: ItemInstance) -> void:
	_gs.get("inventory").set_item(i, it)


func _eq(slot: int) -> ItemInstance:
	return _gs.get("equipment").get_item(slot)


func _test_mouse() -> void:
	var fake: _FakeWorld = _world as _FakeWorld
	var g: int = InventoryPanel.GRID
	var e: int = InventoryPanel.EQUIP
	var outside := Vector2(4.0, 180.0)
	var potions: ItemInstance = _make("potion_hp", 6)
	_put(0, potions)
	_drag(_at(g, 0), _at(g, 20))
	_check.call(_inv(20) == potions and _inv(0) == null, "Arrastre: mover a casilla libre")
	_put(21, _make("potion_hp", 3))
	_drag(_at(g, 21), _at(g, 20))
	_check.call(_inv(20).quantity == 9 and _inv(21) == null, "Arrastre: fusiona pilas")
	_drag(_at(g, 20), _at(g, 22), true)
	_check.call(_inv(20).quantity == 5 and _inv(22) != null and _inv(22).quantity == 4, "Arrastre: Mayús parte la pila")
	_drag(_at(g, 20), _at(InventoryPanel.BELT, 3))
	_check.call(_inv(3) != null and _inv(3).base_data.id == "potion_hp" and _inv(3).quantity == 5, "Arrastre: rejilla a cinturón")
	_drag(_at(InventoryPanel.BELT, 3), _at(g, 30))
	_check.call(_inv(30) != null and _inv(30).quantity == 5, "Arrastre: cinturón a rejilla")

	var blade: ItemInstance = _make(_one_hand())
	_put(10, blade)
	_drag(_at(g, 10), _at(InventoryPanel.BELT, 1))
	_check.call(_inv(10) == blade, "Arrastre: un arma no entra en el cinturón")
	_drag(_at(g, 10), _at(e, GameEnums.EquipSlot.HEAD))
	_check.call(_inv(10) == blade and _eq(GameEnums.EquipSlot.HEAD) == null, "Arrastre: ranura equivocada, vuelve a su sitio")
	var old: ItemInstance = _eq(GameEnums.EquipSlot.MAIN_HAND)
	_drag(_at(g, 10), _at(e, GameEnums.EquipSlot.MAIN_HAND))
	_check.call(_eq(GameEnums.EquipSlot.MAIN_HAND) == blade and _inv(10) == old, "Arrastre: equipar intercambia")
	_put(11, null)
	_drag(_at(e, GameEnums.EquipSlot.MAIN_HAND), _at(g, 11))
	_check.call(_inv(11) == blade and _eq(GameEnums.EquipSlot.MAIN_HAND) == null, "Arrastre: desequipar a la casilla elegida")

	var ring: ItemInstance = _make(_ring())
	_put(12, ring)
	_drag(_at(g, 12), _at(e, GameEnums.EquipSlot.RING_2))
	_drag(_at(e, GameEnums.EquipSlot.RING_2), _at(e, GameEnums.EquipSlot.RING_1))
	_check.call(_eq(GameEnums.EquipSlot.RING_1) == ring and _eq(GameEnums.EquipSlot.RING_2) == null, "Arrastre: anillo de una ranura a otra")

	_grab(_at(g, 11), outside)
	_check.call(_ip.is_dragging(), "Arrastre: activo mientras se sostiene")
	_mouse(outside, MOUSE_BUTTON_RIGHT, true, 3)
	_mouse(outside, MOUSE_BUTTON_RIGHT, false, 1)
	_mouse(outside, MOUSE_BUTTON_LEFT, false, 0)
	_check.call(not _ip.is_dragging() and _inv(11) == blade and fake.floor_items.is_empty(), "Arrastre: clic derecho cancela")
	_grab(_at(g, 11), outside)
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	_tree.root.push_input(esc)
	_mouse(outside, MOUSE_BUTTON_LEFT, false, 0)
	_check.call(_ip.visible and _inv(11) == blade and fake.floor_items.is_empty(), "Arrastre: Esc cancela sin cerrar el panel")
	_grab(_at(g, 11), outside)
	_hud.toggle_inventory()
	_mouse(outside, MOUSE_BUTTON_LEFT, false, 0)
	_check.call(not _ip.is_dragging() and _inv(11) == blade and fake.floor_items.is_empty(), "Arrastre: cerrar el panel cancela")
	_hud.toggle_inventory()
	await _tree.process_frame
	await _tree.process_frame

	_drag(_at(g, 11), outside)
	_check.call(fake.floor_items.size() == 1 and fake.floor_items[0] == blade and _inv(11) == null, "Arrastre: soltar fuera tira al suelo")
	fake.accept = false
	_drag(_at(g, 30), outside, true)
	_check.call(_inv(30).quantity == 5 and fake.floor_items.size() == 1, "Arrastre: si el mundo lo rechaza, vuelve entero")
	fake.accept = true
	_drag(_at(g, 30), HUD.CONSOLE_POS + Vector2(245.0, 50.0))
	_check.call(_inv(30) != null and fake.floor_items.size() == 1, "Arrastre: sobre la consola no se tira")

	# Clic-clic y clic derecho
	_put(13, ring.duplicate_with_quantity(1))
	var moved: ItemInstance = _inv(13)
	_put(14, null)
	for i: int in [13, 14]:
		_mouse(_at(g, i))
		_mouse(_at(g, i), MOUSE_BUTTON_LEFT, true, 1)
		_mouse(_at(g, i), MOUSE_BUTTON_LEFT, false, 0)
	_check.call(_inv(14) == moved and _inv(13) == null, "Clic y clic: mover")
	_mouse(_at(g, 14), MOUSE_BUTTON_RIGHT, true, 2)
	_mouse(_at(g, 14), MOUSE_BUTTON_RIGHT, false, 0)
	_check.call(_eq(GameEnums.EquipSlot.RING_2) == moved, "Clic derecho: equipa")
	_mouse(_at(e, GameEnums.EquipSlot.RING_2), MOUSE_BUTTON_RIGHT, true, 2)
	_mouse(_at(e, GameEnums.EquipSlot.RING_2), MOUSE_BUTTON_RIGHT, false, 0)
	_check.call(_eq(GameEnums.EquipSlot.RING_2) == null, "Clic derecho: desequipa")

	# El objeto desaparece por otra vía a mitad del arrastre
	_grab(_at(g, 30), _at(g, 31))
	_put(30, null)
	_tree.root.get_node("EventBus").emit_signal("inventory_changed")
	_mouse(_at(g, 31), MOUSE_BUTTON_LEFT, false, 0)
	_check.call(_inv(31) == null and not _ip.is_dragging(), "Arrastre: si el objeto ya no está, se cancela")


func _test_mouse_fuzz() -> void:
	var fake: _FakeWorld = _world as _FakeWorld
	fake.floor_items.clear()
	var inv: Inventory = _gs.get("inventory")
	var eq: Equipment = _gs.get("equipment")
	_random_fill(inv, eq, 3)
	_tree.root.get_node("EventBus").emit_signal("inventory_changed")
	var before: Dictionary = _census(inv, eq, fake.floor_items)
	var bad: int = 0
	var started: int = 0
	for i: int in range(2500):
		var a: Vector2 = _fuzz_point(eq)
		var b: Vector2 = _fuzz_point(eq)
		if _rng.randf() < 0.004:
			b = Vector2(3.0, 200.0)
		if a.is_equal_approx(b):
			continue # sería un clic, y en el cinturón un clic bebe la poción
		_grab(a, b, _rng.randf() < 0.3)
		started += 1 if _ip.is_dragging() else 0
		if _rng.randf() < 0.1:
			_mouse(b, MOUSE_BUTTON_RIGHT, true, 3)
			_mouse(b, MOUSE_BUTTON_RIGHT, false, 1)
		_mouse(b, MOUSE_BUTTON_LEFT, false, 0)
		if i % 5 == 0:
			bad += 1 if _census(inv, eq, fake.floor_items) != before or not _legal(eq) else 0
		if i % 250 == 0:
			await _tree.process_frame
	_check.call(bad == 0 and _census(inv, eq, fake.floor_items) == before, "Ratón: 2500 arrastres aleatorios conservan todo (%d fallos)" % bad)
	_check.call(started > 1200, "Ratón: los arrastres llegan a empezar (%d)" % started)


func _fuzz_point(eq: Equipment) -> Vector2:
	var roll: float = _rng.randf()
	if roll < 0.35:
		return _at(InventoryPanel.EQUIP, int(eq.slots.keys()[_rng.randi() % eq.slots.size()]))
	if roll < 0.45:
		return _at(InventoryPanel.BELT, _rng.randi() % 4)
	return _at(InventoryPanel.GRID, _rng.randi() % Inventory.CAPACITY)


# ---------------------------------------------------------------- HUD

func _test_hud_layout() -> void:
	_check.call(_ip._equip_panels.size() == _gs.get("equipment").slots.size(), "Muñeco: una casilla por cada ranura de equipo")
	for two_weapons: bool in [true, false]:
		_hud._place_skill_slots(two_weapons)
		var rects: Array[Rect2] = []
		for p: Panel in _hud._belt_panels + _hud._skill_panels:
			if p.visible:
				rects.append(p.get_global_rect())
		var overlap: bool = false
		for i: int in range(rects.size()):
			for j: int in range(i):
				overlap = overlap or rects[i].intersects(rects[j])
		var plate := Rect2(HUD.CONSOLE_POS + Vector2(82.0, 14.0), Vector2(float(UiArt.CONSOLE_SIZE.x) - 164.0, 32.0))
		var inside: bool = true
		for r: Rect2 in rects:
			inside = inside and plate.encloses(r)
		_check.call(rects.size() == (13 if two_weapons else 12) and not overlap and inside, "HUD: cinturón, armas y habilidades caben en la consola (dos armas: %s)" % two_weapons)
	_gs.set("buffs", _FakeBuffs.new())
	for i: int in range(240):
		await _tree.process_frame
		if not _hud._buff_strip.entries.is_empty():
			break
	_check.call(_hud._buff_strip.entries.size() == 1, "HUD: muestra las mejoras activas (%s)" % str([_gs.get("buffs"), _hud._buff_strip.is_processing(), _hud._buff_strip._wait]))
	var tip: ItemTooltip = _hud.item_tooltip
	var fits: bool = true
	for i: int in range(60):
		var it: ItemInstance = LootGenerator.generate_item(20, _rng.randi() % 4, _rng, {})
		tip.show_item(it, Vector2(_rng.randf() * 640.0, _rng.randf() * 360.0))
		await _tree.process_frame
		await _tree.process_frame
		fits = fits and Rect2(0.0, 0.0, 640.0, 360.0).encloses(tip.get_global_rect())
	_check.call(fits, "Tooltip: siempre dentro de la pantalla")
	await _test_card(tip)
	tip.hide_tooltip()


# Con el mundo de verdad: el objeto cae al suelo y no vuelve solo al inventario.
func _test_real_world() -> void:
	_gs.call("start_new_run", 13)
	var w: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	_tree.root.add_child(w)
	await _tree.process_frame
	var potions: ItemInstance = _inv(0)
	_put(0, null)
	_check.call(bool(w.call("drop_item_near_player", potions)), "Suelo: el mundo acepta el objeto")
	await _tree.create_timer(1.0).timeout
	var drops: Array[Node] = _tree.get_nodes_in_group("loot_drops")
	_check.call(drops.size() == 1 and (drops[0] as LootDrop).item == potions and _inv(0) == null, "Suelo: no se recoge al instante")
	if drops.size() == 1:
		var pl: Node2D = w.call("get_player")
		var home: Vector2 = (drops[0] as Node2D).global_position
		pl.global_position = home + Vector2(60.0, 0.0)
		await _tree.create_timer(0.2).timeout
		pl.global_position = home
		await _tree.create_timer(0.3).timeout
		_check.call(_inv(0) != null and _inv(0).base_data.id == potions.base_data.id, "Suelo: al alejarse y volver se recoge")
	var eq: Equipment = _gs.get("equipment")
	eq.slots[GameEnums.EquipSlot.HEAD] = null
	var helm: ItemInstance = _make(_of_slot(GameEnums.EquipSlot.HEAD))
	var before: Dictionary = _census(_gs.get("inventory"), eq, [helm])
	var drop: LootDrop = w.call("drop_item", helm, (w.call("get_player") as Node2D).global_position + Vector2(40.0, 0.0))
	drop._label_hovered = true
	await _tree.process_frame
	await _tree.process_frame
	_check.call(drop._tip != null and drop._tip.visible and drop._verdict_label.text.contains("Mejora"), "Suelo: la etiqueta y la ficha dicen si mejora")
	_check.call(drop.try_pickup() and eq.get_item(GameEnums.EquipSlot.HEAD) == helm and _census(_gs.get("inventory"), eq, []) == before, "Suelo: lo recogido va a la ranura vacía, sin duplicarse")
	w.free()
	await _tree.process_frame
