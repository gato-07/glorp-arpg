extends "res://tests/suites/skills_suite.gd"
## Maestrías de Clérigo, Mago y Brujo: activas al rango máximo y ausentes por debajo.

const TREES: Array[String] = ["cleric", "mage", "warlock"]
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC


func _sections() -> void:
	_test_texts()
	await _test_cleric_actives()
	await _test_cleric_passives()
	await _test_mage_actives()
	await _test_mage_passives()
	await _test_warlock_actives()
	await _test_warlock_passives()
	await _test_no_leftovers()


# --- Utilidades -----------------------------------------------------------------

## Proyectil enemigo casi quieto.
func _shot(offset: Vector2) -> Node2D:
	var proj: Node2D = (load("res://src/entities/projectile.tscn") as PackedScene).instantiate() as Node2D
	_world.get_effects_layer().add_child(proj)
	proj.setup(_base + offset, Vector2.LEFT, 1.0, 5.0, PHYS, false, "proj_void", 6.0, false)
	return proj


func _alive(n: Variant) -> bool:
	return is_instance_valid(n) and not (n as Node).is_queued_for_deletion()


func _vfx_count() -> int:
	return _tree.get_nodes_in_group("arcane_vfx").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


func _of(script: String) -> Array[Node]:
	var out: Array[Node] = []
	var want: Script = load("res://src/entities/skills/%s.gd" % script) as Script
	var stack: Array[Node] = [_world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.get_script() == want and not n.is_queued_for_deletion():
			out.append(n)
		stack.append_array(n.get_children())
	return out


## (rango, ¿dominada?) justo por debajo del máximo y al máximo.
func _pair(id: String) -> Array:
	var top: int = int(_db.get_node(id).max_rank)
	return [[top - 1, false], [top, true]]


func _tag(id: String, m: bool) -> String:
	return "%s %s" % [id, "con maestría" if m else "sin maestría"]


func _hp_ratio() -> float:
	return float(_gs.current_hp) / float(_gs.computed_stats.max_hp)


# --- Textos ---------------------------------------------------------------------

func _test_texts() -> void:
	var seen: Dictionary = {}
	for tid: String in TREES:
		for n: Variant in _db.get_tree(tid).nodes:
			var text: String = str(n.mastery_text)
			_ok(text.length() > 10 and text.length() <= 120, "%s tiene texto de maestría (%d)" % [n.id, text.length()])
			seen[text] = true
			if n.is_active:
				_ok(ArcaneInk.GLYPHS.has(n.id), "%s tiene runa" % n.id)
	_ok(seen.size() == 41, "41 maestrías distintas (%d)" % seen.size())


# --- Clérigo --------------------------------------------------------------------

func _test_cleric_actives() -> void:
	for c: Array in _pair("cleric_aegis"):
		var m: bool = c[1]
		await _reset({"cleric_aegis": c[0]})
		var shots: Array[Node2D] = [_shot(Vector2(40.0, 0.0)), _shot(Vector2(0.0, 50.0)), _shot(Vector2(130.0, 0.0))]
		var plain: float = 20.0 + 10.0 * float(c[0]) + float(_gs.computed_stats.attributes.white_magic) * 1.6
		_cast("cleric_aegis")
		_ok(_alive(shots[0]) != m and _alive(shots[1]) != m and _alive(shots[2]), "%s: proyectiles cercanos" % _tag("Égida", m))
		var want: float = plain + (_gs.computed_stats.max_hp * 0.04 if m else 0.0)
		_ok(absf(_gs.current_shield - want) < 0.5, "%s: escudo %.1f de %.1f" % [_tag("Égida", m), _gs.current_shield, want])
		for s: Node2D in shots:
			if _alive(s):
				s.queue_free()

	for c: Array in _pair("cleric_hammer"):
		var m: bool = c[1]
		await _reset({"cleric_hammer": c[0]})
		var near: Node2D = _dummy(Vector2(50.0, 0.0))
		var far: Node2D = _dummy(Vector2(100.0, 0.0))
		_cast("cleric_hammer")
		await _secs(0.45)
		var first: float = _lost(near)
		_ok(first > 0.0, "%s golpea" % _tag("Martillo", m))
		await _secs(1.8)
		_ok((_lost(far) > 0.0) == m, "%s: ¿atraviesa?" % _tag("Martillo", m))
		_ok((_lost(near) > first + 0.1) == m, "%s: ¿golpea al volver?" % _tag("Martillo", m))
		if m:
			# A la vuelta: la mitad, más la salpicadura del golpe a su vecino (si la hay).
			_ok(_lost(near) - first <= first * 1.0, "Martillo: la vuelta pega menos (%.1f de %.1f)" % [_lost(near) - first, first])
	await _reset({"cleric_hammer": 1})
	var struck: Node2D = _dummy(Vector2(50.0, 0.0))
	var beside: Node2D = _dummy(Vector2(62.0, 18.0))
	_cast("cleric_hammer")
	await _secs(0.6)
	_ok(absf(_lost(beside) / _lost(struck) - 0.20) < 0.02, "Martillo salpica un 20%% (%.2f)" % (_lost(beside) / maxf(1.0, _lost(struck))))

	for c: Array in _pair("cleric_judgment"):
		var m: bool = c[1]
		await _reset({"cleric_judgment": c[0]})
		var mid: Node2D = _dummy(Vector2(60.0, 0.0))
		var side: Node2D = _dummy(Vector2(108.0, 0.0))
		_cast("cleric_judgment")
		await _secs(0.5)
		_ok(_lost(mid) > 0.0 and _lost(side) == 0.0, "%s: primero el pilar central" % _tag("Juicio", m))
		await _secs(0.35)
		_ok((_lost(side) > 0.0) == m, "%s: ¿pilares en cruz?" % _tag("Juicio", m))
		if m:
			_ok(absf(_lost(side) / _lost(mid) - 0.5) < 0.02 and side.status.is_frozen(), "Juicio: los menores hacen la mitad y aturden")

	for c: Array in _pair("cleric_sanctuary"):
		var m: bool = c[1]
		await _reset({"cleric_sanctuary": c[0]})
		_cast("cleric_sanctuary")
		_player.global_position = _base + Vector2(70.0, 0.0)
		await _secs(1.0)
		var moved: float = (_of("ground_zone")[0] as Node2D).global_position.distance_to(_base)
		_ok(absf(moved - (45.0 if m else 0.0)) < 3.0, "%s: el suelo se movió %.0f px" % [_tag("Suelo", m), moved])

	for c: Array in _pair("cleric_guard"):
		var m: bool = c[1]
		await _reset({"cleric_guard": c[0]})
		var e: Node2D = _dummy(Vector2(40.0, 0.0))
		_cast("cleric_guard")
		_player.receive_damage(30.0, PHYS)
		await _steps(2)
		var before: float = _lost(e)
		e.take_damage(100.0, PHYS)
		var hit: float = _lost(e) - before
		var want: float = 100.0 * (_gs.computed_stats.crit_multiplier * 1.5 if m else 1.0)
		_ok(absf(hit - want) < 0.5, "%s: contragolpe de %.0f" % [_tag("Voto de Represalia", m), hit])
		await _steps(2)
		before = _lost(e)
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(e) - before - 100.0) < 0.5, "%s: solo un golpe" % _tag("Voto de Represalia", m))

	for c: Array in _pair("cleric_chains"):
		var m: bool = c[1]
		await _reset({"cleric_chains": c[0]})
		var foes: Array[Node2D] = []
		for i: int in range(3 + int(c[0])):
			foes.append(_dummy(Vector2(50.0 + 4.0 * float(i), 0.0)))
		var free_one: Node2D = _dummy(Vector2(118.0, 30.0))
		_cast("cleric_chains")
		_ok(_lost(free_one) == 0.0, "%s: el lejano queda libre" % _tag("Cadenas", m))
		await _steps(2)
		foes[0].hp = 1.0
		foes[0].take_damage(5.0, PHYS)
		await _steps(3)
		var chain: Node = _of("penance_chains")[0]
		_ok(int(chain.bound_count()) == foes.size() - (0 if m else 1), "%s: encadenados %d" % [_tag("Cadenas", m), chain.bound_count()])
		foes[1].take_damage(1000.0, PHYS)
		await _steps(3)
		_ok((_lost(free_one) > 0.0) == m, "%s: ¿el nuevo reparte?" % _tag("Cadenas", m))


func _test_cleric_passives() -> void:
	for c: Array in _pair("cleric_vow"):
		var m: bool = c[1]
		await _reset({"cleric_vow": c[0]})
		_gs.current_hp = 20.0
		await _secs(1.0)
		_ok(is_equal_approx(_gs.current_hp, 20.0), "%s: sin escudo no cura" % _tag("Voto de Luz", m))
		_gs.current_shield = 10.0
		await _secs(2.0)
		var got: float = (_gs.current_hp - 20.0) / _gs.computed_stats.max_hp
		_ok(absf(got - (0.01 if m else 0.0)) < 0.002, "%s: cura %.3f en 2s" % [_tag("Voto de Luz", m), got])

	for c: Array in _pair("cleric_consecration"):
		var m: bool = c[1]
		for full: bool in [true, false]:
			await _reset({"cleric_aegis": 1, "cleric_consecration": c[0]})
			_gs.current_shield = _gs.computed_stats.max_hp * 0.85 if full else 0.0
			# Que el lanzamiento no llegue al tope por sí solo
			if not full:
				_gs.computed_stats.max_hp = 1000.0
			var e: Node2D = _dummy(Vector2(40.0, 0.0))
			_cast("cleric_aegis")
			var first: float = _lost(e)
			await _secs(0.6)
			_ok((_lost(e) > first) == (m and full), "%s, escudo %s: ¿segunda nova?" % [_tag("Consagración", m), "lleno" if full else "a medias"])

	for c: Array in _pair("cleric_retribution"):
		var m: bool = c[1]
		await _reset({"cleric_retribution": c[0]})
		var far: Node2D = _dummy(Vector2.from_angle(0.2) * 105.0)
		_gs.current_shield = 5.0
		_player.receive_damage(60.0, PHYS)
		await _secs(0.7)
		_ok((_lost(far) > 0.0) == m, "%s: ¿cristales a distancia?" % _tag("Vidriera", m))

	for c: Array in _pair("cleric_martyr"):
		var m: bool = c[1]
		await _reset({"cleric_martyr": c[0]})
		_player.passives.last_stand_cd = 50.0
		_dummy(Vector2(40.0, 0.0), 1.0).take_damage(10.0, PHYS)
		_ok(absf(_player.passives.last_stand_cd - (48.0 if m else 50.0)) < 0.1, "%s: recarga %.1f" % [_tag("Reliquia", m), _player.passives.last_stand_cd])

	for c: Array in _pair("cleric_chalice"):
		var m: bool = c[1]
		await _reset({"cleric_chalice": c[0]})
		var e: Node2D = _dummy(Vector2(50.0, 0.0))
		_player.apply_leech(20.0)
		_ok(_lost(e) == 0.0, "%s: mientras quepa no hiere" % _tag("Cáliz", m))
		_gs.current_shield = _gs.computed_stats.max_hp * 0.65
		_player.passives.heal_room = 1.0 # el tope por segundo se prueba en healing_suite
		_player.apply_leech(50.0)
		_ok(absf(_lost(e) - (30.0 if m else 0.0)) < 0.5, "%s: derrama %.1f" % [_tag("Cáliz", m), _lost(e)])


# --- Mago -----------------------------------------------------------------------

func _test_mage_actives() -> void:
	for c: Array in _pair("mage_bolt"):
		var m: bool = c[1]
		await _reset({"mage_bolt": c[0]})
		var hit: Node2D = _dummy(Vector2(50.0, 0.0))
		var up: Node2D = _dummy(Vector2(75.0, -45.0))
		var down: Node2D = _dummy(Vector2(75.0, 45.0))
		_cast("mage_bolt")
		await _secs(0.8)
		_ok(_lost(hit) > 0.0 and (_lost(up) > 0.0) == m and (_lost(down) > 0.0) == m, "%s: ¿esquirlas a los otros dos?" % _tag("Descarga", m))
		if m:
			_ok(absf(_lost(up) / _lost(hit) - 0.40) < 0.02, "Descarga: cada esquirla hace el 40%% (%.2f)" % (_lost(up) / _lost(hit)))

	for c: Array in _pair("mage_nova"):
		var m: bool = c[1]
		await _reset({"mage_nova": c[0]})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		_cast("mage_nova")
		await _secs(0.7)
		var first: float = _lost(e)
		var out: float = e.global_position.distance_to(_base)
		_ok(first > 0.0 and out > 60.0, "%s: golpea y empuja" % _tag("Nova", m))
		await _secs(0.8)
		_ok(absf(_lost(e) - first - (first * 0.5 if m else 0.0)) < 1.0, "%s: vuelta de %.1f" % [_tag("Nova", m), _lost(e) - first])
		_ok((e.global_position.distance_to(_base) < out - 15.0) == m, "%s: ¿atrae? (%.0f -> %.0f)" % [_tag("Nova", m), out, e.global_position.distance_to(_base)])

	for c: Array in _pair("mage_blizzard"):
		var m: bool = c[1]
		await _reset({"mage_blizzard": c[0]})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		_cast("mage_blizzard")
		await _secs(1.8)
		_ok(not e.status.is_frozen(), "%s: a los 1.8s aún no congela" % _tag("Ventisca", m))
		await _secs(0.5)
		_ok(e.status.is_frozen() == m, "%s: ¿congela tras 2.5s?" % _tag("Ventisca", m))
		_ok(e.global_position.distance_to(_base + Vector2(60.0, 0.0)) < 12.0, "la Ventisca no expulsa a los de dentro")

	for c: Array in _pair("mage_meteor"):
		var m: bool = c[1]
		await _reset({"mage_meteor": c[0]})
		_cast("mage_meteor")
		await _secs(2.0)
		var late: Node2D = _dummy(Vector2(60.0, 0.0))
		await _secs(1.2)
		_ok(late.status.has_dot("burn") == m and (_lost(late) > 0.0) == m, "%s: ¿arde el cráter?" % _tag("Meteoro", m))
		await _secs(4.0)
		_ok(_of("ground_zone").is_empty(), "%s: el cráter se apaga" % _tag("Meteoro", m))

	for c: Array in _pair("mage_blink"):
		var m: bool = c[1]
		for wait: float in [0.4, 1.4]:
			await _reset({"mage_blink": c[0]})
			var e: Node2D = _dummy(Vector2(20.0, 0.0))
			_cast("mage_blink")
			await _secs(wait)
			var mana: float = _gs.current_mana
			var cd: float = _player._cooldowns[2]
			_player._try_cast_active_slot(0)
			_ok((_player.global_position.distance_to(_base) < 3.0) == m, "%s: ¿vuelve a los %.1fs?" % [_tag("Reflejo", m), wait])
			_ok(is_equal_approx(_gs.current_mana, mana) and is_equal_approx(_player._cooldowns[2], cd), "%s: volver no gasta" % _tag("Reflejo", m))
			_player.global_position = _base + Vector2(30.0, 0.0)
			_player._try_cast_active_slot(0)
			_ok(_player.global_position.distance_to(_base) > 25.0, "%s: solo una vuelta" % _tag("Reflejo", m))
			await _secs(0.9)
			_ok(_lost(e) > 0.0 and _of("mirror_echo").is_empty(), "%s: el reflejo estalla igual y se va" % _tag("Reflejo", m))
	await _reset({"mage_blink": 3})
	_cast("mage_blink")
	await _secs(2.7)
	_player._try_cast_active_slot(0)
	_ok(_player.global_position.distance_to(_base) > 40.0 and _of("mirror_echo").is_empty(), "Reflejo: a los 2.5s ya no se vuelve")

	var plain: float = 0.0
	for c: Array in _pair("mage_singularity"):
		var m: bool = c[1]
		for n: int in [0, 7]:
			await _reset({"mage_singularity": c[0]})
			var shots: Array[Node2D] = []
			for i: int in range(n):
				shots.append(_shot(Vector2(60.0, -40.0).rotated(0.1 * float(i))))
			_cast("mage_singularity")
			await _secs(0.3)
			var left: int = shots.filter(func(s: Variant) -> bool: return _alive(s)).size()
			_ok(left == (0 if m else n), "%s: quedan %d de %d proyectiles" % [_tag("Singularidad", m), left, n])
			await _secs(1.9)
			for s: Variant in shots:
				if _alive(s):
					s.queue_free()
			var e: Node2D = _dummy(Vector2(60.0, 0.0))
			await _secs(0.7)
			# El último latido puede sumarse: se compara solo entre lanzamientos iguales.
			if n == 0:
				plain = _lost(e)
			else:
				var gain: float = _lost(e) / maxf(1.0, plain)
				_ok(gain > 1.35 and gain <= 1.51 if m else absf(gain - 1.0) < 0.01, "%s: implosión ×%.2f" % [_tag("Singularidad", m), gain])


func _test_mage_passives() -> void:
	for c: Array in _pair("mage_mind"):
		var m: bool = c[1]
		await _reset({"mage_mind": c[0]})
		_gs.computed_stats.mana_regen = 2.0
		_gs.current_mana = 0.0
		await _secs(1.0)
		_ok(absf(_gs.current_mana - (2.0 * (1.0 + ArcaneMasteries.MIND_BOOST) if m else 2.0)) < 0.2, "%s: con poco maná recupera %.1f" % [_tag("Mente", m), _gs.current_mana])
		var high: float = _gs.computed_stats.max_mana * 0.6
		_gs.current_mana = high
		await _secs(1.0)
		_ok(absf(_gs.current_mana - high - 2.0) < 0.3, "%s: con maná, el ritmo normal" % _tag("Mente", m))

	for c: Array in _pair("mage_echo"):
		var m: bool = c[1]
		await _reset({"mage_echo": c[0], "mage_nova": 1})
		_gs.computed_stats.max_mana = 1000.0
		var cds: Array[float] = []
		for i: int in range(9):
			_gs.current_mana = 1000.0
			_cast("mage_nova")
			cds.append(_player._cooldowns[2])
		var halves: int = cds.filter(func(v: float) -> bool: return absf(v - cds[0] * 0.5) < 0.05).size()
		# 46 de maná con un 20% menos son 36,8: el sexto lanzamiento pasa de 200.
		_ok(halves == (1 if m else 0), "%s: esperas a la mitad %d" % [_tag("Eco", m), halves])
		if m:
			_ok(absf(cds[6] - cds[0] * 0.5) < 0.05, "Eco: la siguiente a los 200 de maná")

	for c: Array in _pair("mage_orbs"):
		var m: bool = c[1]
		await _reset({"mage_orbs": c[0], "mage_bolt": 1})
		_player.aim_override = _base + Vector2(0.0, -60.0)
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		e.set_physics_process(false)
		await _secs(1.5)
		_ok(_lost(e) == 0.0, "%s: en reposo no llegan a 60 px" % _tag("Satélites", m))
		_cast("mage_bolt")
		await _secs(1.5)
		_ok((_lost(e) > 0.0) == m, "%s: ¿órbita abierta al lanzar?" % _tag("Satélites", m))
		var total: float = _lost(e)
		await _secs(0.4)
		total = _lost(e)
		await _secs(1.5)
		_ok(is_equal_approx(_lost(e), total), "%s: la órbita se recoge" % _tag("Satélites", m))

	for c: Array in _pair("mage_clearcast"):
		var m: bool = c[1]
		await _reset({"mage_clearcast": c[0], "mage_nova": 1})
		var e: Node2D = _dummy(Vector2(140.0, 0.0))
		for i: int in range(200):
			_player.passives.clearcast_cd = 0.0
			e.take_damage(1.0, PHYS, true)
		var free: int = 0
		for i: int in range(5):
			_gs.current_mana = _gs.computed_stats.max_mana
			var mana: float = _gs.current_mana
			_cast("mage_nova")
			free += 1 if is_equal_approx(_gs.current_mana, mana) else 0
		_ok(free == (3 if m else 1), "%s: %d habilidades gratis" % [_tag("Lucidez", m), free])

	for c: Array in _pair("mage_brittle"):
		var m: bool = c[1]
		for cold: bool in [true, false]:
			await _reset({"mage_brittle": c[0]})
			var victim: Node2D = _dummy(Vector2(50.0, 0.0), 10.0)
			var near: Node2D = _dummy(Vector2(75.0, 0.0))
			var far: Node2D = _dummy(Vector2(140.0, 0.0))
			if cold:
				victim.status.apply_slow(0.3, 3.0)
			victim.take_damage(50.0, PHYS)
			_ok((_lost(near) > 0.0) == (m and cold) and _lost(far) == 0.0, "%s, %s: ¿estalla?" % [_tag("Escarcha", m), "helado" if cold else "sin frío"])
			_ok((near.status.slow_time > 0.0) == (m and cold), "%s: ¿enfría al vecino?" % _tag("Escarcha", m))
	await _reset({"mage_brittle": 3})
	var chain: Array[Node2D] = []
	for i: int in range(5):
		chain.append(_dummy(Vector2(-60.0 + 30.0 * float(i), 0.0), 4.0))
	chain[0].status.apply_slow(0.3, 3.0)
	chain[0].take_damage(50.0, PHYS)
	await _steps(2)
	_ok(chain.filter(func(n: Variant) -> bool: return _alive(n)).is_empty(), "Escarcha encadena estallidos sin romperse")


# --- Brujo ----------------------------------------------------------------------

func _test_warlock_actives() -> void:
	for c: Array in _pair("warlock_lance"):
		var m: bool = c[1]
		await _reset({"warlock_lance": c[0]})
		var row: Array[Node2D] = []
		for i: int in range(5):
			row.append(_dummy(Vector2(30.0 + 26.0 * float(i), 0.0)))
		_cast("warlock_lance")
		await _secs(0.9)
		var base_hit: float = _lost(row[0])
		var good: bool = base_hit > 0.0
		for i: int in range(5):
			var want: float = 1.0 + (0.2 * float(mini(i, 3)) if m else 0.0)
			good = good and absf(_lost(row[i]) / maxf(1.0, base_hit) - want) < 0.02
		_ok(good, "%s: daño por enemigo %s" % [_tag("Lanza", m), str(row.map(func(e: Node2D) -> float: return snappedf(_lost(e) / maxf(1.0, base_hit), 0.01)))])

	for c: Array in _pair("warlock_entropy"):
		var m: bool = c[1]
		for n: int in [0, 2, 8]:
			await _reset({"warlock_entropy": c[0]})
			for i: int in range(n):
				_dummy(Vector2.from_angle(float(i)) * 50.0)
			_cast("warlock_entropy")
			var cut: float = float(_player._durations[2]) - float(_player._cooldowns[2])
			_ok(absf(cut - (minf(3.2, 0.8 * float(n)) if m else 0.0)) < 0.01, "%s, %d enemigos: espera -%.1fs" % [_tag("Entropía", m), n, cut])

	for c: Array in _pair("warlock_agony"):
		var m: bool = c[1]
		await _reset({"warlock_agony": c[0]})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		_cast("warlock_agony")
		_ok(_lost(e) == 0.0, "%s: el primero no cobra nada" % _tag("Estigma", m))
		await _secs(1.8)
		var d: Dictionary = e.status.dots["agony"]
		var due: float = float(d["dps"]) * float(d["time"]) / 3.0
		var before: float = _lost(e)
		_cast("warlock_agony")
		_ok(absf(_lost(e) - before - (due if m else 0.0)) < 0.5, "%s: relanzar cobra %.1f" % [_tag("Estigma", m), _lost(e) - before])
		_ok(absf(float(e.status.dots["agony"]["time"]) - 10.0) < 0.05, "%s: y se renueva" % _tag("Estigma", m))

	for c: Array in _pair("warlock_tentacle"):
		var m: bool = c[1]
		await _reset({"warlock_tentacle": c[0]})
		var close: Node2D = _dummy(Vector2(72.0, 0.0))
		var other: Node2D = _dummy(Vector2(20.0, 30.0))
		for e: Node2D in [close, other]:
			e.set_physics_process(false)
		_cast("warlock_tentacle")
		await _secs(1.7)
		_ok(_lost(close) > 0.0 and _lost(other) == 0.0, "%s: los dos primeros, al más cercano" % _tag("Tentáculo", m))
		await _secs(0.5)
		_ok((_lost(other) > 0.0) == m, "%s: ¿el tercero barre?" % _tag("Tentáculo", m))

	for c: Array in _pair("warlock_debt"):
		var m: bool = c[1]
		await _reset({"warlock_debt": c[0]})
		var debtor: Node2D = _dummy(Vector2(60.0, 0.0), 1000.0)
		var heir: Node2D = _dummy(Vector2(140.0, 0.0))
		_cast("warlock_debt")
		await _steps(3)
		debtor.take_damage(2000.0, PHYS)
		await _steps(4)
		var marks: Array[Node] = _of("debt_mark")
		_ok(marks.size() == (1 if m else 0), "%s: ¿pasa a otro? (%d)" % [_tag("Pagaré", m), marks.size()])
		if m and marks.size() == 1:
			_ok(marks[0].target == heir and absf(float(marks[0].inherited) - 500.0) < 1.0, "Pagaré hereda la mitad (%.0f)" % marks[0].inherited)
			await _secs(6.2)
			_ok(_lost(heir) >= 500.0 * 0.55, "Pagaré cobra la herencia (%.0f)" % _lost(heir))
			_ok(_of("debt_mark").is_empty(), "Pagaré: sin otra muerte no sigue saltando")
	await _reset({"warlock_debt": 3})
	for i: int in range(5):
		_dummy(Vector2(60.0 + 12.0 * float(i), 0.0), 20.0)
	_cast("warlock_debt")
	await _steps(3)
	for n: Node in _tree.get_nodes_in_group("enemies"):
		n.take_damage(500.0, PHYS)
	await _steps(6)
	_ok(_of("debt_mark").is_empty(), "Pagaré: si no queda nadie, se acaba")

	for c: Array in _pair("warlock_avatar"):
		var m: bool = c[1]
		await _reset({"warlock_avatar": c[0]})
		_cast("warlock_avatar")
		await _secs(0.7)
		var e: Node2D = _dummy(Vector2(26.0, 0.0), 1000000.0)
		_gs.current_hp = 50.0
		await _steps(1)
		var before: float = _lost(e)
		_player._try_cast_dash()
		_player._dash_dir = Vector2.RIGHT
		await _secs(0.2)
		var gained: float = (_gs.current_hp - 50.0) / _gs.computed_stats.max_hp
		var hurt: float = _lost(e) - before
		_ok((hurt > 20.0) == m, "%s: el Impulso hace %.0f" % [_tag("Avatar", m), hurt])
		_ok(gained > 0.015 if m else gained < 0.025, "%s: el Impulso cura %.3f" % [_tag("Avatar", m), gained])


func _test_warlock_passives() -> void:
	for c: Array in _pair("warlock_pact"):
		var m: bool = c[1]
		await _reset({"warlock_pact": c[0]})
		_gs.current_hp = _gs.computed_stats.max_hp * 0.30
		var before: float = _gs.current_hp
		_player.apply_leech(4.0)
		_ok(absf(_gs.current_hp - before - (6.0 if m else 4.0)) < 0.01, "%s: malherido cura %.1f" % [_tag("Pacto", m), _gs.current_hp - before])
		_gs.current_hp = _gs.computed_stats.max_hp * 0.60
		before = _gs.current_hp
		_player.apply_leech(4.0)
		_ok(absf(_gs.current_hp - before - 4.0) < 0.01, "%s: sano, lo normal" % _tag("Pacto", m))

	for c: Array in _pair("warlock_harvest"):
		var m: bool = c[1]
		await _reset({"warlock_harvest": c[0]})
		var other: Node2D = _dummy(Vector2(90.0, 0.0))
		_dummy(Vector2(40.0, 0.0), 1.0).take_damage(10.0, PHYS)
		await _secs(1.5)
		_ok((_lost(other) > 0.0) == m, "%s: ¿alma que muerde?" % _tag("Cosecha", m))
		_ok(_of("reaped_soul").is_empty(), "%s: el alma se va" % _tag("Cosecha", m))

	for c: Array in _pair("warlock_blood_magic"):
		var m: bool = c[1]
		for wait: float in [0.5, 4.3]:
			await _reset({"warlock_blood_magic": c[0], "warlock_entropy": 1})
			_gs.current_mana = 0.0
			_cast("warlock_entropy")
			var paid: float = _gs.computed_stats.max_hp - _gs.current_hp
			await _secs(wait)
			_dummy(Vector2(140.0, 0.0), 1.0).take_damage(10.0, PHYS)
			var back: float = paid - (_gs.computed_stats.max_hp - _gs.current_hp)
			var most: float = minf(paid, _gs.computed_stats.max_hp * PlayerPassives.HEAL_CAP * PlayerPassives.HEAL_CAP_STORE)
			_ok(paid > 5.0 and absf(back - (most if m and wait < 4.0 else 0.0)) < 0.1, "%s, a los %.1fs: vuelven %.1f de %.1f" % [_tag("Contrato", m), wait, back, paid])

	for c: Array in _pair("warlock_execute"):
		var m: bool = c[1]
		for reaped: bool in [true, false]:
			await _reset({"warlock_execute": c[0]})
			_player._cooldowns[1] = 1.5
			var e: Node2D = _dummy(Vector2(40.0, 0.0), 1000.0)
			e.hp = 140.0
			e.take_damage(10.0 if reaped else 500.0, PHYS)
			_ok(not _alive(e) or float(e.hp) <= 0.0, "%s: cae" % _tag("Siega", m))
			var on: bool = m and reaped
			_ok((_player._cooldowns[1] == 0.0) == on and is_equal_approx(_player.passives.move_speed_mult(), 1.2 if on else 1.0), "%s, %s: ¿Impulso y velocidad?" % [_tag("Siega", m), "ejecutado" if reaped else "muerte normal"])
	await _secs(3.1)
	_ok(is_equal_approx(_player.passives.move_speed_mult(), 1.0), "Siega: la velocidad caduca")

	for c: Array in _pair("warlock_misery"):
		var m: bool = c[1]
		await _reset({"warlock_misery": c[0]})
		var e: Node2D = _dummy(Vector2(50.0, 0.0))
		e.status.apply_dot("poison", 0.0, 4.0, PHYS)
		e.status.apply_dot("burn", 0.0, 11.6, PHYS)
		e.take_damage(1.0, PHYS)
		_ok(absf(float(e.status.dots["poison"]["time"]) - (5.0 if m else 4.0)) < 0.05, "%s: el veneno dura %.1f" % [_tag("Miseria", m), e.status.dots["poison"]["time"]])
		_ok(float(e.status.dots["burn"]["time"]) <= 12.001, "%s: tope de 12s" % _tag("Miseria", m))
		e.take_damage(1.0, PHYS, false, 1)
		_ok(absf(float(e.status.dots["poison"]["time"]) - (5.0 if m else 4.0)) < 0.05, "%s: lo indirecto no alarga" % _tag("Miseria", m))


# --- Limpieza -------------------------------------------------------------------

## Cambiar de zona o morir con cada activa dominada en marcha no deja entidades, efectos ni estados.
func _test_no_leftovers() -> void:
	var ids: Array[String] = []
	for tid: String in TREES:
		for n: Variant in _db.get_tree(tid).nodes:
			if n.is_active:
				ids.append(n.id)
	_ok(ids.size() == 25, "25 activas (%d)" % ids.size())
	for id: String in ids:
		for dies: bool in [false, true]:
			await _reset({id: 3, "mage_orbs": 3, "warlock_harvest": 2})
			for off: Vector2 in [Vector2(50.0, 0.0), Vector2(30.0, 25.0), Vector2(80.0, -10.0)]:
				_dummy(off)
			_ok(_cast(id), "%s dominada se lanza" % id)
			_ok(_vfx_count() > 0, "%s se ve" % id)
			await _secs(0.25)
			_dummy(Vector2(60.0, 10.0), 1.0).take_damage(5.0, PHYS)
			await _steps(1)
			if dies:
				_player._invuln_timer = 0.0
				_player.passives.guard = null
				_player.receive_damage(99999.0, PHYS)
				await _steps(2)
				_ok(_player.passives.arcane.orb_flare == 0.0 and _player.passives.arcane.recasts.is_empty(), "%s: al morir no queda nada pendiente" % id)
			else:
				_world.load_zone("overworld", "from_hub")
				await _steps(2)
			_ok(_entity_count() == 0 and _vfx_count() == 0, "%s %s: quedan %d entidades y %d efectos" % [id, "al morir" if dies else "al cambiar de zona", _entity_count(), _vfx_count()])
			if dies:
				await _secs(1.8)
			_world.load_zone("hub", "default")
			await _steps(3)
			_ok(not _player.passives.arcane.try_recast(id), "%s: sin segunda activación pendiente" % id)
	# Los efectos sueltos acaban solos.
	await _reset({"cleric_aegis": 3, "warlock_entropy": 3, "mage_nova": 3})
	for id: String in ["cleric_aegis", "warlock_entropy", "mage_nova"]:
		_cast(id)
	await _secs(1.6)
	_ok(_vfx_count() == 0 and _entity_count() == 0, "los efectos terminan por sí solos")
