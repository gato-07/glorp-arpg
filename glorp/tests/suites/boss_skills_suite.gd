extends "res://tests/suites/skills_suite.gd"
## Todas las habilidades, pasivas y estilos de arma contra un BossEntity de verdad, que no tiene
## todo lo que tiene un Enemy (no se le empuja, por ejemplo). Un error de script corta la función a
## medias sin que nadie se entere, así que aquí se cuentan.

class Ear extends Logger:
	var heard: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, error_type: int, _traces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			heard.append("%s:%d %s %s" % [file.get_file(), line, function, rationale if rationale != "" else code])


var _ear: Ear = null


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Contra jefe: " + msg)


func _sections() -> void:
	_ear = Ear.new()
	OS.add_logger(_ear)
	for n: Variant in _db.get_active_nodes():
		for r: int in [1, n.max_rank]:
			var boss: BossEntity = await _face({n.id: r})
			_cast(n.id)
			await _hold(boss, 3.2 if n.id != "eng_express" else 5.0)
			_quiet("%s, rango %d" % [n.id, r])
			_ok(boss.hp < boss.max_hp or NO_PLAIN_DAMAGE.has(n.id), "%s le quita vida (rango %d: %.0f)" % [n.id, r, boss.max_hp - boss.hp])
	await _test_first_blow()
	await _test_everything_at_once()
	await _test_weapons()
	OS.remove_logger(_ear)
	await _reset()


func _quiet(what: String) -> void:
	_ok(_ear.heard.is_empty(), "%s sin errores de script %s" % [what, _ear.heard.slice(0, 2)])
	_ear.heard.clear()


func _face(ranks: Dictionary) -> BossEntity:
	await _reset(ranks)
	_player.global_position = _base
	var boss := (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
	_player.get_parent().add_child(boss)
	boss.global_position = _base + Vector2(50.0, 0.0)
	boss.setup(3, "boss_archon")
	boss._activate()
	boss.max_hp = 200000.0
	boss.hp = boss.max_hp
	_player.aim_override = boss.global_position
	_ear.heard.clear()
	return boss


## Deja pasar el tiempo con el jefe quieto y sin atacar.
func _hold(boss: BossEntity, s: float) -> void:
	for i: int in range(int(ceil(s * 60.0))):
		if is_instance_valid(boss):
			boss.global_position = _base + Vector2(50.0, 0.0)
			boss._wake_timer = 0.0
			boss._attack_timer = 99.0
		_player._invuln_timer = 1.0
		await _steps(1)


## Los que fallaban: el error saltaba antes del daño. Se mira su primer golpe, no lo que venga luego.
func _test_first_blow() -> void:
	for id: String in ["orc_boulder", "eng_express"]:
		var boss: BossEntity = await _face({id: 1})
		_cast(id)
		var hit: bool = false
		for i: int in range(40):
			await _hold(boss, 0.1)
			hit = boss.hp < boss.max_hp
			if hit:
				break
		_ok(hit and boss.max_hp - boss.hp > 20.0, "%s: el primer golpe entra (%.0f)" % [id, boss.max_hp - boss.hp])
		_quiet(id)


## Todas las pasivas a la vez, con golpes, críticos, Impulso, poca vida y un jefe que muere.
func _test_everything_at_once() -> void:
	for tree: String in ["cleric", "mage", "warlock", "engineer", "ninja", "orc"]:
		var ranks: Dictionary = {}
		for n: Variant in _db.get_tree(tree).nodes:
			ranks[n.id] = n.max_rank
		var boss: BossEntity = await _face(ranks)
		for n: Variant in _db.get_tree(tree).nodes:
			if n.is_active:
				_gs.current_mana = 500.0
				_cast(n.id)
				await _hold(boss, 0.4)
		for low: bool in [false, true]:
			_gs.current_hp = _gs.computed_stats.max_hp * (0.2 if low else 1.0)
			boss.take_damage(500.0, PHYS, true)
			_player._cooldowns[1] = 0.0
			_player._try_cast_dash()
			await _hold(boss, 0.5)
		boss.hp = 1.0
		boss.take_damage(500.0, PHYS, true)
		await _steps(20)
		_quiet("%s entero, hasta matarlo" % tree)


func _test_weapons() -> void:
	var seen: Dictionary = {}
	for item: ItemData in ItemDatabase.get_equippable_pool():
		if item.category != GameEnums.ItemCategory.WEAPON or item.base_max_damage <= 0.0 or seen.has(item.attack_style):
			continue
		seen[item.attack_style] = true
		var boss: BossEntity = await _face({})
		_gs.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance(item.id, GameEnums.ItemRarity.COMMON, 1, 1)
		_gs.recompute_stats(false)
		_player._cooldowns[0] = 0.0
		_player._try_cast_primary()
		await _hold(boss, 1.2)
		_ok(boss.hp < boss.max_hp, "%s le quita vida" % item.id)
		_quiet(item.id)
