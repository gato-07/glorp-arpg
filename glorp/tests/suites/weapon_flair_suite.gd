extends "res://tests/suites/skills_suite.gd"
## Firmas visuales de las armas: todas válidas, estables y distintas dentro de su familia; la red las
## conserva y descarta lo que no exista; dibujarlas no toca el combate ni deja restos.

const MAIN: int = GameEnums.EquipSlot.MAIN_HAND
const UNIQUE: int = GameEnums.ItemRarity.UNIQUE
## Matiz (0..1) que puede llevar el cuerpo de cada tipo de daño si está saturado.
const HUES: Dictionary = {
	GameEnums.DamageType.WHITE_MAGIC: [0.07, 0.17], GameEnums.DamageType.DARK_MAGIC: [0.68, 0.84], GameEnums.DamageType.BIZARRE_TECH: [0.40, 0.57],
}


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Firmas: " + msg)


func _sections() -> void:
	_test_table()
	_test_distinct()
	_test_uniques()
	_test_affixes()
	_test_codes()
	await _test_wire()
	await _test_fights()


func _weapons() -> Array:
	return ItemDatabase.get_all_items().filter(func(d: ItemData) -> bool: return ItemScaling.is_attack_weapon(d))


func _item(id: String, rarity: int = 0) -> ItemInstance:
	return LootGenerator.create_instance(id, rarity, 1, 1)


func _code(id: String, rarity: int = 0) -> int:
	return (WeaponFlair.ids().find(id) + 1) | rarity << 8


func _test_table() -> void:
	var all: Array = _weapons()
	_ok(all.size() >= 45 and all.size() == WeaponFlair.ids().size() and all.size() < 255, "todas las armas tienen número (%d)" % all.size())
	for id: String in WeaponFlair.ROWS:
		_ok(WeaponFlair.ids().has(id), "%s existe en el catálogo" % id)
	for d: ItemData in all:
		_ok(WeaponFlair.ROWS.has(d.id), "%s tiene firma a mano" % d.id)
		for rarity: int in [0, UNIQUE]:
			var f: WeaponFlair = WeaponFlair.of(_code(d.id, rarity))
			_ok(f.type == d.damage_type and WeaponFlair.MATTERS.has(f.matter) and WeaponFlair.EDGES.has(f.edge) and WeaponFlair.FINISHES.has(f.finish) and WeaponFlair.MUZZLES.has(f.muzzle), "%s (%d): piezas conocidas" % [d.id, rarity])
			_ok(f.shot == "" or FlairArt.shot_texture(f) != null, "%s: su proyectil tiene dibujo (%s)" % [d.id, f.shot])
			_ok(f.reach >= 0.85 and f.reach <= 1.15 and absi(f.width) <= 2 and f.motes <= 16 and f.pitch >= 0.8 and f.pitch <= 1.2, "%s: variación discreta" % d.id)
			var body: Color = f.ink[1]
			_ok((f.ink[0] as Color).get_luminance() < body.get_luminance() and body.get_luminance() < (f.ink[2] as Color).get_luminance(), "%s: sombra, cuerpo y brillo en orden" % d.id)
			if HUES.has(d.damage_type) and body.s > 0.2:
				_ok(body.h >= HUES[d.damage_type][0] and body.h <= HUES[d.damage_type][1], "%s (%d): su color se lee como su tipo de daño (%.2f)" % [d.id, rarity, body.h])
	# Siempre la misma
	var before: Array = all.map(func(d: ItemData) -> Array: return WeaponFlair.of(_code(d.id, UNIQUE)).signature())
	WeaponFlair._cache.clear()
	_ok(before == all.map(func(d: ItemData) -> Array: return WeaponFlair.of(_code(d.id, UNIQUE)).signature()), "la firma no cambia al rehacerla")
	_ok(WeaponFlair.code_of(_item("tuna_1h")) == WeaponFlair.code_of(_item("tuna_1h")), "dos piezas iguales, la misma firma")
	# Un arma futura sin fila también tiene la suya
	var d: ItemData = ItemDatabase.get_item_data("iron_blade_1h")
	var guessed: Dictionary = {}
	for i: int in range(40):
		var row: Array = WeaponFlair._guess(d, hash("nueva_%d" % i) & 0xFFFF)
		guessed[str(row)] = true
		_ok(row.size() == 11 and WeaponFlair.FINISHES.has(row[7]) and WeaponFlair.MUZZLES.has(row[9]), "arma sin fila %d: firma válida" % i)
	_ok(guessed.size() >= 30, "armas sin fila: casi todas distintas (%d de 40)" % guessed.size())


func _test_distinct() -> void:
	var by_family: Dictionary = {}
	for d: ItemData in _weapons():
		(by_family.get_or_add(WeaponFamily.of(d), []) as Array).append(d)
	for family: String in by_family:
		var list: Array = by_family[family]
		for i: int in range(list.size()):
			for k: int in range(i):
				var a: Array = WeaponFlair.of(_code(list[i].id)).signature()
				var b: Array = WeaponFlair.of(_code(list[k].id)).signature()
				# Color, motas (clase), filo, remate, proyectil o fogonazo: al menos tres cosas a la vista
				var apart: int = 0
				for n: int in [0, 1, 2, 3, 7, 8, 9]:
					apart += 1 if a[n] != b[n] else 0
				_ok(apart >= 3, "%s y %s (%s) se distinguen en %d rasgos" % [list[i].id, list[k].id, family, apart])


func _test_uniques() -> void:
	var details: Dictionary = {}
	for t: Dictionary in ItemDatabase.get_unique_templates():
		var id: String = t["base_id"]
		if not ItemScaling.is_attack_weapon(ItemDatabase.get_item_data(id)):
			continue
		_ok(WeaponFlair.UNIQUES.has(id), "%s tiene dibujo propio" % t["display_name"])
		var f: WeaponFlair = WeaponFlair.of(WeaponFlair.code_of(_item(id, UNIQUE)))
		_ok(f.detail != "" and f.detail != "seal" and not details.has(f.detail), "%s: detalle único (%s)" % [t["display_name"], f.detail])
		details[f.detail] = true
		_ok(f.signature() != WeaponFlair.of(_code(id)).signature() and f.motes > WeaponFlair.of(_code(id)).motes, "%s es más rica que su base" % t["display_name"])
	_ok(details.size() == WeaponFlair.UNIQUES.size(), "ningún dibujo de Único sobra (%d)" % details.size())
	_ok(WeaponFlair.of(_code("anchor_2h", UNIQUE)).detail == "seal" and WeaponFlair.of(_code("anchor_2h")).detail == "", "un Único sin nombre propio lleva el sello común")


func _test_affixes() -> void:
	var it: ItemInstance = _item("iron_blade_1h")
	it.affixes.clear()
	_ok(WeaponFlair.of(WeaponFlair.code_of(it)).second == -1, "sin afijos no hay matiz")
	for row: Array in [["flat_physical_damage", 9.0], ["flat_tech_damage", 3.0], ["flat_dark_damage", 5.0]]:
		var a := AffixData.new()
		a.bonuses.set(row[0], row[1])
		it.affixes.append(a)
	var f: WeaponFlair = WeaponFlair.of(WeaponFlair.code_of(it))
	_ok(f.second == GameEnums.DamageType.DARK_MAGIC and f.accent.a == 1.0, "el matiz es del mayor daño añadido de otro tipo")
	_ok(WeaponFlair.is_valid(WeaponFlair.code_of(it)), "su código es válido")


func _test_codes() -> void:
	_ok(WeaponFlair.code_of(null) == 0 and WeaponFlair.is_valid(0) and WeaponFlair.with_crit(0, true) == 0, "sin arma no hay firma")
	_ok(WeaponFlair.code_of(_item("health_potion")) == 0, "una poción no es un arma")
	for d: ItemData in _weapons():
		var code: int = WeaponFlair.code_of(_item(d.id, UNIQUE))
		_ok(WeaponFlair.is_valid(code) and WeaponFlair.is_valid(WeaponFlair.with_crit(code, true)) and WeaponFlair.of(code).id == d.id, "%s: el código vuelve a su arma" % d.id)
	for bad: int in [-1, 1 << 14, 1 << 40, 255, WeaponFlair.ids().size() + 1, 1 << 8, WeaponFlair.CRIT, _code("iron_blade_1h") | 1 << 10, _code("iron_blade_1h") | 7 << 10, -9223372036854775807]:
		_ok(not WeaponFlair.is_valid(bad), "código falso descartado (%d)" % bad)


func _fx() -> Array:
	return _world.get_effects_layer().get_children().filter(func(n: Node) -> bool: return n is WeaponFx and not n.is_queued_for_deletion())


func _flying() -> Array:
	return _world.get_effects_layer().get_children().filter(func(n: Node) -> bool: return n is Projectile and not n.is_queued_for_deletion())


func _test_wire() -> void:
	await _reset()
	var code: int = _code("saw_boomerang_1h", UNIQUE)
	var mine := Projectile.new()
	_world.get_effects_layer().add_child(mine)
	mine.wear(code)
	mine.setup(_base, Vector2.RIGHT, 200.0, 1.0, GameEnums.DamageType.BIZARRE_TECH, true, "proj_boomerang")
	_ok(mine.light_tone == WeaponFlair.of(code).ink[1], "el proyectil lleva la luz de su arma")
	var sent: Array = mine.net_write()
	sent.append_array(mine.net_write_extras())
	mine.free()
	sent = bytes_to_var(var_to_bytes(sent))
	NetFx._play_shot(_world, 7, sent.duplicate())
	_ok(_flying().size() == 1 and _flying()[0].flair == code and _flying()[0].ghost and _flying()[0].light_tone == WeaponFlair.of(code).ink[1], "un compañero ve la misma firma en el proyectil")
	for p: Projectile in _flying():
		p.free()
	var msg: Array = ["light", _base, Vector2.RIGHT, 30.0, 0, false, _code("tuna_1h", UNIQUE)]
	NetFx._play_one(_world, 7, "weapon", bytes_to_var(var_to_bytes(msg)))
	_ok(_fx().size() == 1 and _fx()[0].flair.id == "tuna_1h" and _fx()[0].flair.detail == "fish", "y en la estela")
	for n: Node in _fx():
		n.free()
	for bad: Variant in [-1, 1 << 14, 255, "tuna_1h", 3.5, null, [1], NAN]:
		var a: Array = msg.duplicate()
		a[6] = bad
		NetFx._play_one(_world, 7, "weapon", a)
		var b: Array = sent.duplicate()
		b[11] = bad
		NetFx._play_shot(_world, 7, b)
		_ok(_fx().is_empty() and _flying().is_empty(), "firma falsa por la red: descartada (%s)" % str(bad))
	NetFx._play_one(_world, 7, "weapon", msg.slice(0, 6))
	NetFx._play_shot(_world, 7, sent.slice(0, 11))
	_ok(_fx().is_empty() and _flying().is_empty(), "y un mensaje corto también")


## Cada arma, normal y única, golpea de verdad: se anuncia con su firma y no quedan restos.
func _test_fights() -> void:
	var told: Array = []
	NetFx.capture = func(kind: String, args: Array) -> void:
		if kind == "weapon" or kind == "shot":
			told.append(args.back())
	for d: ItemData in _weapons():
		for rarity: int in [0, UNIQUE]:
			await _reset()
			_gs.equipment.slots[MAIN] = _item(d.id, rarity)
			_gs.recompute_stats(false)
			_player._refresh_equipped_weapons()
			var foe: Node2D = _dummy(Vector2(26.0, 0.0))
			await _steps(2)
			told.clear()
			_player._try_cast_primary()
			await _steps(36)
			var code: int = WeaponFlair.code_of(_gs.equipment.get_item(MAIN))
			_ok(_lost(foe) > 0.0 and not told.is_empty() and told.all(func(c: int) -> bool: return c & ~WeaponFlair.CRIT == code), "%s (%d): golpea y anuncia su firma (%d avisos)" % [d.id, rarity, told.size()])
	NetFx.capture = Callable()
	await _steps(200)
	_ok(WeaponFx._alive == 0 and _fx().is_empty() and FirearmFx._alive == 0, "no quedan estelas (%d y %d)" % [WeaponFx._alive, FirearmFx._alive])
	_gs.equipment.slots[MAIN] = null
	_gs.recompute_stats(false)
