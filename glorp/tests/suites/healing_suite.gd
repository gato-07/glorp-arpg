extends "res://tests/suites/skills_suite.gd"
## Curación: un solo tope por segundo que nadie se salta, atributo de robo limitado, pociones que
## curan poco a poco con espera compartida, y regeneración casi nula en pelea.

const CAP: float = PlayerPassives.HEAL_CAP
const STORE: float = PlayerPassives.HEAL_CAP * PlayerPassives.HEAL_CAP_STORE


func _sections() -> void:
	_test_attribute()
	await _test_cap()
	await _test_sources_share_cap()
	await _test_regen()
	await _test_potions()
	await _test_food()
	await _test_mistakes_kill()


func _ratio() -> float:
	return _gs.current_hp / _gs.computed_stats.max_hp


func _test_attribute() -> void:
	var gear := StatBlock.new()
	gear.life_leech_bonus = 5.0
	var points := StatBlock.new()
	points.dark_magic = 200
	var mad: ComputedStats = StatCalculator.compute(20, points, null, gear, {})
	_ok(mad.life_leech <= StatCalculator.MAX_LIFE_LEECH + 0.0001, "El atributo no pasa del 4%% (%.3f)" % mad.life_leech)
	gear.life_leech_bonus = 0.03
	var some: float = StatCalculator.compute(5, null, null, gear, {}).life_leech
	gear.life_leech_bonus = 0.06
	var more: float = StatCalculator.compute(5, null, null, gear, {}).life_leech
	_ok(some > 0.015 and more > some and more < some * 2.0, "Más robo siempre suma, cada vez menos (%.3f, %.3f)" % [some, more])


func _test_cap() -> void:
	await _reset()
	_gs.current_hp = 1.0
	var from: float = _ratio()
	_player.apply_leech(1e6)
	_ok(is_equal_approx(_ratio() - from, STORE), "Un robo enorme cura como mucho la reserva (%.3f)" % (_ratio() - from))
	_ok(_player.apply_leech(1e6) == 0.0, "Y el siguiente, nada")
	await _reset()
	_gs.current_hp = 1.0
	from = _ratio()
	for i: int in range(240):
		for k: int in range(8):
			_player.apply_leech(500.0)
		await _steps(1)
	var got: float = _ratio() - from
	_ok(got <= STORE + CAP * 4.1 and got >= CAP * 3.8, "Ocho robos por paso durante 4 s: %.3f de la Vida" % got)


## Robo de arma, habilidades en área, suelo sagrado, tótem y maestrías a la vez, contra un grupo.
func _test_sources_share_cap() -> void:
	await _reset({"cleric_sanctuary": 3, "orc_totem": 3, "warlock_entropy": 3, "cleric_vow": 3, "orc_whirlwind": 3, "warlock_avatar": 3})
	for i: int in range(8):
		_dummy(Vector2.from_angle(TAU * float(i) / 8.0) * 34.0, 1e7)
	_gs.computed_stats.life_leech = 0.35
	_gs.current_hp = 1.0
	_gs.current_shield = 50.0
	var from: float = _ratio()
	for step: int in range(300):
		_gs.current_mana = 1000.0
		for id: String in ["cleric_sanctuary", "orc_totem", "warlock_entropy", "orc_whirlwind", "warlock_avatar"]:
			if step % 60 == 0:
				_cast(id)
		_player._try_cast_primary()
		await _steps(1)
	var got: float = _ratio() - from
	_ok(got > CAP * 3.0 and got <= STORE + CAP * 5.1, "Con todo a la vez y ocho enemigos, 5 s curan %.3f" % got)


func _test_regen() -> void:
	await _reset()
	_gs.computed_stats.hp_regen = 20.0
	_gs.current_hp = 10.0
	await _secs(1.0)
	var calm: float = _gs.current_hp - 10.0
	_ok(absf(calm - 20.0) < 1.5, "En calma regenera entera (%.1f/s)" % calm)
	_player.receive_damage(1.0, PHYS)
	_gs.current_hp = 10.0
	await _secs(1.0)
	var fight: float = _gs.current_hp - 10.0
	_ok(fight <= 1.2, "Tras recibir un golpe, casi nada (%.1f/s)" % fight)
	var e: Node2D = _dummy(Vector2(40.0, 0.0))
	_player.passives.fight_timer = 0.0
	e.take_damage(5.0, PHYS)
	_ok(_player.passives.regen_share() < 0.1, "Pegar también cuenta como pelea")
	_player.passives.fight_timer = 0.0
	_ok(is_equal_approx(_player.passives.regen_share(), 1.0), "Y después vuelve")


func _drink(id: String) -> bool:
	var it: ItemInstance = LootGenerator.create_instance(id)
	_gs.inventory.slots[0] = it
	return _gs.use_belt_slot(0)


func _test_potions() -> void:
	var potion: ItemData = null
	var mana: ItemData = null
	for d: ItemData in ItemDatabase.get_all_items():
		if d.shares_wait():
			if d.heal_hp > 0.0 and potion == null:
				potion = d
			elif d.restore_mana > 0.0 and d.heal_hp <= 0.0 and mana == null:
				mana = d
	_ok(potion != null and mana != null, "Hay poción de Vida y de maná")
	await _reset()
	_gs.computed_stats.max_hp = 5000.0
	_gs.current_hp = 100.0
	_gs.buffs.drink_wait = 0.0
	_ok(_drink(potion.id), "Se bebe la poción")
	_ok(_gs.current_hp < 101.0, "No cura de golpe")
	await _secs(1.0)
	var part: float = (_gs.current_hp - 100.0) / potion.heal_hp
	_ok(part > 0.2 and part < 0.4, "Al segundo lleva %.0f %%" % (part * 100.0))
	_ok(not _drink(potion.id) and not _drink(mana.id), "Las pociones comparten espera")
	await _secs(ItemData.DRINK_TIME)
	_ok(absf(_gs.current_hp - 100.0 - potion.heal_hp) < 1.0, "Cura justo lo que promete (%.0f)" % (_gs.current_hp - 100.0))
	_ok(_gs.buffs.drink_wait > 0.0 and _gs.buffs.drink_wait < ItemData.DRINK_WAIT, "La espera dura más que el efecto")
	_gs.buffs.drink_wait = 0.0
	_ok(_drink(mana.id), "Acabada la espera se puede beber otra")


func _test_food() -> void:
	await _reset()
	_gs.computed_stats.max_hp = 5000.0
	_gs.current_hp = 100.0
	var snack := ItemData.new()
	snack.id = "test_snack"
	snack.use_effect = "buff"
	snack.heal_hp = 100.0
	_gs.buffs.drink_wait = 5.0
	_gs.buffs.consume(snack)
	_ok(is_equal_approx(_gs.buffs.drink_wait, 5.0), "La comida no gasta la espera de las pociones")
	await _secs(2.0)
	_gs.buffs.consume(snack)
	await _secs(ItemData.FOOD_TIME + 0.5)
	var got: float = _gs.current_hp - 100.0
	_ok(got > 100.0 and got < 125.0, "Repetir empieza de nuevo, no suma dos (%.0f)" % got)


## Con el robo al máximo, recibir un golpe fuerte de jefe cada 2 s acaba matando.
func _test_mistakes_kill() -> void:
	await _reset()
	_gs.computed_stats.max_hp = ZoneDifficulty.hero_life(10)
	_gs.current_hp = _gs.computed_stats.max_hp
	var time: float = 0.0
	var blow: float = ZoneDifficulty.boss_hit(2.4, 10, 4)
	while _gs.current_hp > 0.0 and time < 30.0:
		_gs.current_hp -= blow
		if _gs.current_hp <= 0.0:
			break
		for i: int in range(120):
			_player.apply_leech(1e5)
			await _steps(1)
		time += 2.0
	_ok(time >= 4.0 and time <= 12.0, "Fallando siempre se muere aunque se robe vida (%.0f s)" % time)
	_gs.current_hp = _gs.computed_stats.max_hp
	for tier: int in range(1, 7):
		var worst: float = ZoneDifficulty.boss_hit(2.75, 10, tier) / ZoneDifficulty.hero_life(10)
		_ok(worst < 0.40 and ZoneDifficulty.boss_hit(1.0, 10, tier) / ZoneDifficulty.hero_life(10) >= 0.10, "Zona %d: ningún golpe de jefe mata a vida llena (%.0f %%)" % [tier, worst * 100.0])
		_ok(is_equal_approx(ZoneDifficulty.boss_raw(2.0, 10, tier) * ZoneDifficulty.damage_mult(tier), ZoneDifficulty.boss_hit(2.0, 10, tier)), "Zona %d: el daño de jefe no se multiplica dos veces" % tier)
