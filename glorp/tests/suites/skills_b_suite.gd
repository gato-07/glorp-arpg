extends "res://tests/suites/skills_suite.gd"
## Maestrías de Ingeniero, Ninja y Orco: activas al rango máximo e inactivas por debajo,
## y limpieza de sus efectos al cambiar de zona o morir.

const TECH: int = GameEnums.DamageType.BIZARRE_TECH
const TREES: Array[String] = ["engineer", "ninja", "orc"]


func _sections() -> void:
	_test_texts()
	await _test_eng_actives()
	await _test_eng_passives()
	await _test_ninja_actives()
	await _test_ninja_passives()
	await _test_orc_actives()
	await _test_orc_passives()
	await _test_ranks_felt()
	await _test_no_leftovers()


## Rangos {por debajo, máximo} de un nodo.
func _low_high(id: String) -> Array:
	var top: int = _db.get_node(id).max_rank
	return [top - 1, top]


func _fx_count() -> int:
	return _tree.get_node_count_in_group("forge_fx")


func _hurt(amount: float) -> void:
	_player._invuln_timer = 0.0
	_player.receive_damage(amount, PHYS)


func _enemy_shot(offset: Vector2, dir: Vector2, dmg: float = 5.0) -> Node2D:
	var proj: Node2D = (load("res://src/entities/projectile.tscn") as PackedScene).instantiate() as Node2D
	_world.get_effects_layer().add_child(proj)
	proj.setup(_base + offset, dir, 120.0, dmg, PHYS, false, "proj_tech", 3.0, false)
	return proj


func _test_texts() -> void:
	var seen: Dictionary = {}
	for t: Variant in _db.get_all_trees():
		if not TREES.has(t.id):
			continue
		for n: Variant in t.nodes:
			var txt: String = n.mastery_text
			_ok(txt.length() >= 30 and txt.length() <= 120, "%s tiene texto de maestría (%d)" % [n.id, txt.length()])
			_ok(not seen.has(txt), "%s: maestría única" % n.id)
			seen[txt] = true
	_ok(seen.size() == 33, "33 maestrías (%d)" % seen.size())


# --- Ingeniero --------------------------------------------------------------------

func _test_eng_actives() -> void:
	for r: int in _low_high("eng_tesla"):
		var on: bool = r == 3
		await _reset({"eng_tesla": r})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		var side: Node2D = _dummy(Vector2(60.0, 60.0))
		var last: Node2D = _dummy(Vector2(60.0, 95.0))
		_cast("eng_tesla")
		await _steps(2)
		var before: Array[float] = [_lost(e), _lost(side), _lost(last)]
		_ok(before.min() > 0.0, "Tesla encadena a los tres (rango %d)" % r)
		await _secs(1.0)
		_ok((_lost(last) > before[2]) == on and (_lost(side) > before[1]) == on, "la carga de Tesla estalla solo con maestría (rango %d)" % r)
		_ok(_lost(e) == before[0], "la carga estalla en el último, no en el primero")
		_ok(not on or absf((_lost(last) - before[2]) / before[0] - 0.60) < 0.01, "la carga hace el 60%")

		on = r == 3
		await _reset({"eng_turret": r})
		e = _dummy(Vector2(130.0, 0.0))
		e.set_physics_process(false)
		_cast("eng_turret")
		var most: int = 0
		for i: int in range(150):
			await _steps(1)
			var n: int = 0
			for c: Node in _world.get_effects_layer().get_children():
				n += 1 if c is Projectile else 0
			most = maxi(most, n)
		_ok((most >= 3) == on, "la Torreta suelta ráfagas de 3 solo con maestría (rango %d, %d)" % [r, most])

		await _reset({"eng_mines": r})
		_cast("eng_mines")
		await _secs(0.6)
		e = _dummy(Vector2(60.0, -60.0))
		await _secs(0.5)
		_ok((_lost(e) > 0.0) == on, "las Minas saltan a 38 px solo con maestría (rango %d)" % r)

		await _reset({"eng_drone": r})
		_cast("eng_drone")
		await _secs(0.5)
		var shots: Array[Node2D] = [_enemy_shot(Vector2(50.0, -6.0), Vector2.LEFT), _enemy_shot(Vector2(58.0, -20.0), Vector2.LEFT)]
		await _secs(0.12)
		var left: int = shots.filter(func(s: Variant) -> bool: return is_instance_valid(s)).size()
		_ok(left == (1 if on else 2), "el Dron derriba un proyectil solo con maestría (rango %d, quedan %d)" % [r, left])
		await _secs(1.0)

		await _reset({"eng_hook": r})
		var row: Array[Node2D] = [_dummy(Vector2(70.0, 0.0)), _dummy(Vector2(92.0, 0.0)), _dummy(Vector2(114.0, 0.0))]
		_cast("eng_hook")
		await _secs(0.9)
		var hooked: int = row.filter(func(f: Node2D) -> bool: return _lost(f) > 0.0).size()
		_ok(hooked == (3 if on else 1), "el Arpón trae %d (rango %d)" % [hooked, r])
		if on:
			_ok(row.all(func(f: Node2D) -> bool: return f.global_position.distance_to(_base) < 45.0), "los tres llegan junto a ti")

		await _reset({"eng_fence": r})
		e = _dummy(Vector2(130.0, 0.0))
		_cast("eng_fence")
		await _secs(0.4)
		_enemy_shot(Vector2(95.0, -6.0), Vector2.LEFT)
		await _secs(1.0)
		_ok((_lost(e) > 0.0) == on, "la Valla devuelve el proyectil solo con maestría (rango %d)" % r)


func _test_eng_passives() -> void:
	for r: int in _low_high("eng_coil"):
		var on: bool = r == 3
		await _reset({"eng_coil": r})
		var e: Node2D = _dummy(Vector2(40.0, 0.0))
		var other: Node2D = _dummy(Vector2(80.0, 0.0))
		e.take_damage(10.0, PHYS)
		var first: float = _lost(other)
		_ok((first > 0.0) == on, "Bobinado suelta un arco con el golpe (rango %d)" % r)
		e.take_damage(10.0, PHYS)
		_ok(_lost(other) == first, "Bobinado espera 5s entre arcos")
		await _secs(5.1)
		e.take_damage(10.0, PHYS)
		_ok((_lost(other) > first) == on, "Bobinado se recarga (rango %d)" % r)

		await _reset({"eng_plating": r})
		var foes: Array[Node2D] = [_dummy(Vector2(40.0, 0.0)), _dummy(Vector2(70.0, 0.0)), _dummy(Vector2(100.0, 0.0)), _dummy(Vector2(130.0, 0.0))]
		_hurt(20.0)
		var hit: int = foes.filter(func(f: Node2D) -> bool: return _lost(f) > 0.0).size()
		_ok(hit == (3 if on else 1), "Blindaje alcanza a %d (rango %d)" % [hit, r])
		_ok(foes[0].status.is_frozen() == on, "Blindaje aturde solo con maestría")

		await _reset({"eng_hive": r, "eng_turret": 1})
		_cast("eng_turret")
		await _secs(0.5)
		var t: Node2D = _tree.get_first_node_in_group("turrets") as Node2D
		e = _dummy(Vector2(-150.0, 0.0))
		e.global_position = t.global_position + Vector2(20.0, 0.0)
		t._fire_timer = 99.0
		var base_hp: float = _lost(e)
		t._remaining = 0.01
		await _steps(3)
		_ok((_lost(e) > base_hp) == on, "un aparato agotado estalla solo con maestría (rango %d)" % r)

	for r: int in _low_high("eng_swarm"):
		var on: bool = r == 2
		await _reset({"eng_swarm": r, "eng_tesla": 1})
		for i: int in range(6):
			_dummy(Vector2(50.0 + 12.0 * float(i), 0.0))
		_cast("eng_tesla")
		_ok(is_equal_approx(_gs.current_shield, 8.0 if on else 0.0), "Enjambre da escudo con el arco, tope 8 (rango %d, %.1f)" % [r, _gs.current_shield])

		await _reset({"eng_overclock": r, "eng_turret": 1})
		_cast("eng_turret")
		await _secs(0.4)
		var t: Node = _tree.get_first_node_in_group("turrets")
		t._fire_timer = 99.0
		var span: float = t._duration
		for i: int in range(7):
			_dummy(Vector2(60.0, 0.0), 1.0).take_damage(5.0, TECH, false, 1)
		_ok(is_equal_approx(t._duration - span, 5.0 if on else 0.0), "Reloj alarga por muertes, tope 5s (rango %d, +%.1f)" % [r, t._duration - span])
		span = t._duration
		_dummy(Vector2(60.0, 0.0), 1.0).take_damage(5.0, PHYS)
		_ok(is_equal_approx(t._duration, span), "tus propias muertes no alargan aparatos")


# --- Ninja ------------------------------------------------------------------------

func _test_ninja_actives() -> void:
	for r: int in _low_high("ninja_clones"):
		var on: bool = r == 3
		await _reset({"ninja_clones": r})
		_cast("ninja_clones")
		await _secs(0.3)
		var clones: int = _tree.get_nodes_in_group("shadow_clones").size()
		_hurt(_gs.computed_stats.max_hp * 0.05)
		await _steps(2)
		_ok(_tree.get_nodes_in_group("shadow_clones").size() == clones and _gs.current_hp < _gs.computed_stats.max_hp, "un golpe flojo no gasta clones (rango %d)" % r)
		var hp: float = _gs.current_hp
		_hurt(_gs.computed_stats.max_hp * 0.5)
		await _steps(2)
		_ok((_gs.current_hp == hp) == on, "un clon anula el golpe fuerte solo con maestría (rango %d)" % r)
		_ok(_tree.get_nodes_in_group("shadow_clones").size() == clones - (1 if on else 0), "se pierde un clon")

		await _reset({"ninja_shuriken": r})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		e.set_physics_process(false)
		_cast("ninja_shuriken")
		await _secs(0.4)
		var out: float = _lost(e)
		await _secs(1.6)
		_ok(out > 0.0 and (_lost(e) > out) == on, "los shurikens vuelven y cortan solo con maestría (rango %d)" % r)
		_ok(not on or _lost(e) - out <= out * 2.6, "la vuelta corta a la mitad (%.1f y %.1f)" % [out, _lost(e) - out])

		await _reset({"ninja_smoke": r})
		_cast("ninja_smoke")
		await _secs(2.9)
		var dodged: int = 0
		for i: int in range(200):
			_gs.current_hp = _gs.computed_stats.max_hp
			_hurt(5.0)
			dodged += 1 if _gs.current_hp == _gs.computed_stats.max_hp else 0
		_ok(absf(float(dodged) / 200.0 - (0.30 if on else 0.0)) < 0.12, "dentro de la nube se esquiva (rango %d, %d/200)" % [r, dodged])
		e = _dummy(Vector2(30.0, 0.0))
		await _secs(0.4)
		_ok((e.status.slow_time > 0.0) == on, "la nube sigue ralentizando (rango %d)" % r)
		await _secs(1.2)
		_ok(_player.passives.smoke_timer <= 0.0, "la nube se acaba")

		await _reset({"ninja_rush": r})
		e = _dummy(Vector2(50.0, 0.0))
		e.set_physics_process(false)
		_cast("ninja_rush")
		await _secs(0.3)
		out = _lost(e)
		await _secs(0.3)
		_ok(is_equal_approx(_lost(e) / out, 1.5 if on else 1.0), "la estela vuelve a cortar al 50%% solo con maestría (rango %d, %.2f)" % [r, _lost(e) / out])

		await _reset({"ninja_swap": r})
		_dummy(Vector2(60.0, 0.0))
		_ok(_cast("ninja_swap"), "Permuta se lanza (rango %d)" % r)
		await _secs(0.6)
		var mana: float = _gs.current_mana
		_player._try_cast_active_slot(0)
		_ok((_player.global_position.distance_to(_base) < 2.0) == on, "Permuta vuelve al inicio solo con maestría (rango %d)" % r)
		_ok(is_equal_approx(_gs.current_mana, mana), "volver no cuesta maná")
		_ok(_player._cooldowns[2] > 4.0, "tras volver, Permuta sigue en espera (%.1f)" % _player._cooldowns[2])
		var there: Vector2 = _player.global_position
		_player._try_cast_active_slot(0)
		_ok(_player.global_position == there, "solo se vuelve una vez")

		await _reset({"ninja_thousand": r})
		var tank: Node2D = _dummy(Vector2(50.0, 0.0))
		tank.set_physics_process(false)
		for i: int in range(5):
			_dummy(Vector2.from_angle(1.0 + float(i)) * 45.0, 1.0).xp_reward = 0
		var dance: Node = null
		_cast("ninja_thousand")
		await _steps(1)
		for n: Node in _player.get_parent().get_children():
			if n.get_script() == load("res://src/entities/skills/thousand_shadows.gd"):
				dance = n
		await _secs(2.6)
		_ok(is_instance_valid(dance) == false, "la Danza termina")
		var per: float = (8.0 + _gs.computed_stats.physical_damage * 0.6 + float(_gs.computed_stats.attributes.dexterity) * 0.9) * (1.0 + 0.25 * float(r - 1)) * _db.get_node("ninja_thousand").damage_multiplier
		var dead: int = 6 - _tree.get_nodes_in_group("enemies").size()
		var cuts: int = int(round(_lost(tank) / per)) + dead
		_ok(cuts == (8 if r == 2 else 10 + mini(6, dead * 2)), "la Danza da %d tajos con %d muertes (rango %d)" % [cuts, dead, r])
	# La ventana de Permuta se cierra sola y deja la espera que tocaba.
	await _reset({"ninja_swap": 3})
	_dummy(Vector2(60.0, 0.0))
	_cast("ninja_swap")
	await _secs(1.0)
	_ok(_player._cooldowns[2] == 0.0, "la vuelta se ofrece lista")
	await _secs(2.2)
	_ok(absf(_player._cooldowns[2] - (_player.full_skill_cooldown("ninja_swap") - 3.2)) < 0.3 and _player.passives.recasts.is_empty(), "sin volver, la espera sigue contando (%.1f)" % _player._cooldowns[2])


func _test_ninja_passives() -> void:
	for r: int in _low_high("ninja_agility"):
		var on: bool = r == 3
		await _reset({"ninja_agility": r})
		_player._cooldowns[3] = 5.0
		_player._parked_cooldowns["orc_leap"] = 5.0
		_player._try_cast_dash()
		_ok(is_equal_approx(_player._cooldowns[3], 4.4 if on else 5.0) and is_equal_approx(float(_player._parked_cooldowns["orc_leap"]), 4.4 if on else 5.0), "el Impulso acorta esperas solo con maestría (rango %d)" % r)
		_player._parked_cooldowns.clear()
		await _secs(0.3)

		await _reset({"ninja_venom": r})
		var e: Node2D = _dummy(Vector2(40.0, 0.0))
		var frozen: bool = false
		for i: int in range(80):
			e.take_damage(1.0, PHYS)
			if e.status.is_frozen():
				frozen = true
				_ok(int(e.status.dots["poison"]["stacks"]) == 5, "Cicuta paraliza justo con 5 dosis")
				break
		_ok(frozen == on, "Cicuta paraliza solo con maestría (rango %d)" % r)
		if on:
			await _secs(1.2)
			for i: int in range(20):
				e.take_damage(1.0, PHYS)
			_ok(not e.status.is_frozen(), "Cicuta no repite antes de 6s")

		await _reset({"ninja_evasion": r})
		e = _dummy(Vector2(60.0, 0.0))
		for i: int in range(200):
			_player._cooldowns[1] = 1.0
			_hurt(1.0)
			_gs.current_hp = _gs.computed_stats.max_hp
			if _player._cooldowns[1] == 0.0:
				break
		await _secs(0.5)
		_ok((_lost(e) > 0.0) == on, "al esquivar respondes con shurikens solo con maestría (rango %d)" % r)

		await _reset({"ninja_first_cut": r})
		e = _dummy(Vector2(50.0, 0.0))
		e.take_damage(10.0, PHYS)
		_ok(e.status.is_frozen() == on, "Primer Filo aturde solo con maestría (rango %d)" % r)
		_ok(is_equal_approx(_player.passives.move_speed_mult(), 1.2 if on else 1.0), "Primer Filo acelera")
		await _secs(0.6)
		e.take_damage(10.0, PHYS)
		_ok(not e.status.is_frozen(), "Primer Filo aturde una vez por enemigo")
		await _secs(2.0)
		_ok(is_equal_approx(_player.passives.move_speed_mult(), 1.0), "la velocidad caduca")

	for r: int in _low_high("ninja_ambush"):
		var on: bool = r == 2
		await _reset({"ninja_ambush": r})
		var near: Node2D = _dummy(Vector2(-30.0, 0.0))
		var ahead: Node2D = _dummy(Vector2(100.0, 0.0))
		near.set_physics_process(false)
		ahead.set_physics_process(false)
		_player._try_cast_dash()
		await _secs(0.4)
		_ok(_lost(near) > 0.0, "Emboscada corta al salir (rango %d)" % r)
		_ok((_lost(ahead) > 0.0) == on, "Emboscada repite el tajo al llegar solo con maestría (rango %d, %.0f px)" % [r, _player.global_position.distance_to(ahead.global_position)])
		_ok(not on or absf(_lost(ahead) / _lost(near) - 0.60) < 0.01, "el segundo tajo hace el 60%")


# --- Orco -------------------------------------------------------------------------

func _test_orc_actives() -> void:
	for r: int in _low_high("orc_whirlwind"):
		var on: bool = r == 3
		await _reset({"orc_whirlwind": r})
		var e: Node2D = _dummy(Vector2(42.0, 0.0))
		var hits: Array[int] = [0]
		var prev: float = 0.0
		_cast("orc_whirlwind")
		for i: int in range(90):
			await _steps(1)
			if _lost(e) > prev:
				hits[0] += 1
				prev = _lost(e)
		_ok(on == (hits[0] == 5) and hits[0] >= 1, "el Torbellino da 5 golpes solo con maestría (rango %d, %d)" % [r, hits[0]])
		_ok((e.global_position.distance_to(_base) < 42.0) == on, "el Torbellino atrae solo con maestría (%.0f px)" % e.global_position.distance_to(_base))

		await _reset({"orc_warcry": r})
		for i: int in range(3):
			e = _dummy(Vector2.from_angle(float(i)) * 50.0)
		_cast("orc_warcry")
		_ok(e.status.is_frozen() == on, "el Grito aturde solo con maestría (rango %d)" % r)
		_ok(is_equal_approx(_player._warcry_timer, 11.0 if on else 7.0), "la Furia dura %.0fs (rango %d)" % [_player._warcry_timer, r])

		for foes: int in [2, 3]:
			await _reset({"orc_leap": r})
			for i: int in range(foes):
				_dummy(Vector2(60.0, 0.0) + Vector2.from_angle(TAU * float(i) / float(foes)) * 20.0)
			_cast("orc_leap")
			await _secs(0.5)
			var full: float = _player.full_skill_cooldown("orc_leap")
			_ok((_player._cooldowns[2] < full * 0.55) == (on and foes == 3), "el Salto devuelve media espera con 3 aplastados y maestría (rango %d, %d enemigos, %.1f)" % [r, foes, _player._cooldowns[2]])

		await _reset({"orc_totem": r})
		e = _dummy(Vector2(50.0, 0.0))
		_cast("orc_totem")
		await _secs(2.3)
		_ok(_lost(e) == 0.0, "el Tótem no pisotea antes de tiempo")
		await _secs(0.4)
		_ok((_lost(e) > 0.0) == on and (e.status.slow_time > 0.0) == on, "el Tótem pisotea solo con maestría (rango %d)" % r)

		await _reset({"orc_fissure": r})
		_cast("orc_fissure")
		var crack: Node2D = null
		for n: Node in _player.get_parent().get_children():
			if n.get_script() == load("res://src/entities/skills/seismic_fissure.gd"):
				crack = n
		var tips: Array[Node2D] = []
		for s: Dictionary in crack._steps:
			if bool(s["fork"]):
				tips.append(_dummy((s["p"] as Vector2) + crack.global_position - _base))
		await _secs(1.0)
		_ok((tips.size() >= 2) == on and tips.all(func(d: Node2D) -> bool: return _lost(d) > 0.0), "la Grieta se bifurca solo con maestría (rango %d, %d erupciones de rama)" % [r, tips.size()])

		await _reset({"orc_undying": r})
		e = _dummy(Vector2(50.0, 0.0))
		_cast("orc_undying")
		await _secs(0.5)
		_hurt(60.0)
		_player._try_cast_active_slot(0)
		_ok(_lost(e) == 0.0, "la doble pulsación no gasta el rugido")
		await _secs(0.8)
		_player._try_cast_active_slot(0)
		_ok((_lost(e) > 0.0) == on, "Negarse a Morir ruge a petición solo con maestría (rango %d)" % r)
		await _steps(2)
		_ok((_player.passives.undying == null) == on, "el rugido termina el estado")
		_ok(_player._cooldowns[2] > 15.0, "tras rugir queda la espera completa (%.1f)" % _player._cooldowns[2])


func _test_orc_passives() -> void:
	for r: int in _low_high("orc_thick_skin"):
		var on: bool = r == 3
		await _reset({"orc_thick_skin": r})
		var top: float = _gs.computed_stats.max_hp
		_hurt(top * 0.8)
		var loss: float = (top - _gs.current_hp) / top
		_ok((absf(loss - 0.30) < 0.01) if on else loss > 0.45, "Piel de Hierro limita el golpe al 30%% (rango %d, %.2f)" % [r, loss])

		await _reset({"orc_bleed": r})
		var e: Node2D = _dummy(Vector2(40.0, 0.0), 300.0)
		_gs.current_hp = 20.0
		e.take_damage(100.0, PHYS, true)
		e.take_damage(1000.0, PHYS)
		_ok(is_equal_approx(_gs.current_hp - 20.0, _gs.computed_stats.max_hp * 0.04 if on else 0.0), "matar a quien sangra cura 4%% solo con maestría (rango %d)" % r)
		_gs.current_hp = 20.0
		_dummy(Vector2(40.0, 0.0), 10.0).take_damage(1000.0, PHYS)
		_ok(_gs.current_hp == 20.0, "sin hemorragia no cura")

		await _reset({"orc_frenzy": r})
		e = _dummy(Vector2(40.0, 0.0))
		var other: Node2D = _dummy(Vector2(65.0, 0.0))
		_player.passives.frenzy_stacks = 4
		_player.passives.frenzy_timer = 5.0
		e.take_damage(100.0, PHYS)
		_ok(_lost(other) == 0.0, "con 4 cargas no salpica")
		_player.passives.frenzy_stacks = 5
		await _steps(1)
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(other) - (30.0 if on else 0.0)) < 0.5, "Festín salpica 30%% con 5 cargas y maestría (rango %d, %.0f)" % [r, _lost(other)])

		await _reset({"orc_grudge": r})
		e = _dummy(Vector2(40.0, 0.0))
		for i: int in range(4):
			_hurt(1.0)
		_ok(_gs.current_shield == 0.0, "Rencor espera a la quinta carga")
		_hurt(1.0)
		_ok(is_equal_approx(_gs.current_shield, _gs.computed_stats.max_hp * 0.12 if on else 0.0), "Rencor da escudo a 5 cargas solo con maestría (rango %d)" % r)
		await _secs(0.4)
		_ok((e.global_position.distance_to(_base) > 50.0) == on, "Rencor empuja (%.0f px)" % e.global_position.distance_to(_base))

	for r: int in _low_high("orc_bloodfury"):
		await _reset({"orc_bloodfury": r})
		var e: Node2D = _dummy(Vector2(40.0, 0.0))
		var top: float = _gs.computed_stats.max_hp
		for part: float in [0.5, 0.2]:
			_gs.current_hp = top * part
			e.take_damage(100.0, PHYS)
			_ok(absf(_gs.current_hp - top * part - (6.0 if r == 2 and part < 0.35 else 0.0)) < 0.1, "Berserker cura 6%% bajo el 35%% solo con maestría (rango %d, %.0f%%)" % [r, part * 100.0])


# --- Rangos intermedios y limpieza -------------------------------------------------

func _test_ranks_felt() -> void:
	var spans: Array[float] = []
	var fury: Array[float] = []
	for r: int in [1, 2]:
		await _reset({"ninja_clones": r, "orc_warcry": r, "orc_leap": r})
		_cast("ninja_clones")
		spans.append(_tree.get_first_node_in_group("shadow_clones")._duration)
		_cast("orc_warcry")
		fury.append(_player._warcry_timer)
	_ok(spans[1] > spans[0] and fury[1] > fury[0], "clones y Furia duran más por rango")


func _test_no_leftovers() -> void:
	for t: Variant in _db.get_all_trees():
		if not TREES.has(t.id):
			continue
		for n: Variant in t.nodes:
			if not n.is_active:
				continue
			for by_death: bool in [false, true]:
				await _reset({n.id: 3})
				for i: int in range(3):
					_dummy(Vector2.from_angle(float(i)) * 45.0, 100000.0)
				_cast(n.id)
				var drawn: int = 0
				for i: int in range(24):
					await _steps(1)
					drawn = maxi(drawn, _fx_count())
				_ok(drawn > 0 and drawn <= 60, "%s dibuja sus efectos sin saturar (%d)" % [n.id, drawn])
				if by_death:
					for g: String in ["shadow_clones"]:
						for c: Node in _tree.get_nodes_in_group(g):
							c.queue_free()
					await _steps(2)
					_player._stealth_timer = 0.0
					_player._forced_time = 0.0
					_player.passives.undying = null
					for i: int in range(40):
						if _gs.current_hp > 0.0:
							_hurt(99999.0)
					_ok(_gs.current_hp <= 0.0, "%s: el jugador muere" % n.id)
					await _secs(1.4)
				else:
					_world.load_zone("hub", "default")
				var spawn: Vector2 = _player.global_position
				await _secs(0.5)
				_ok(_entity_count() == 0 and _fx_count() == 0, "%s no deja nodos (%s: %d entidades, %d efectos)" % [n.id, "muerte" if by_death else "zona", _entity_count(), _fx_count()])
				_ok(_player.passives.recasts.is_empty() and _player.global_position.distance_to(spawn) < 2.0, "%s no deja estados" % n.id)
				if n.id == "ninja_swap" or n.id == "orc_undying":
					_ok(_player._cooldowns[2] > 0.0, "%s conserva su espera tras interrumpirse" % n.id)
	_world.load_zone("hub", "default")
	await _steps(3)
