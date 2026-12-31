extends "res://tests/suites/skills_suite.gd"
## Reglas del maná: cuánto dura la barra, qué parte de la rotación sostiene la regeneración y que ni
## recortes, ni maestrías, ni Vida paguen una rotación sin fin. Los combates largos, con equipo real,
## se miden con `run_tree_bench.gd -- real mana`.

const LEVELS: Array[int] = [5, 10, 15, 24]

## tests/tools/tree_bench.gd: de ahí salen los personajes y su equipo.
var _bench: GDScript


func _sections() -> void:
	_bench = load("res://tests/tools/tree_bench.gd") as GDScript
	_test_curves()
	_test_rotation()
	_test_costs()
	await _test_sources()
	await _test_blood()
	await _test_warning()
	_bench = null
	# Suite corta: si Godot se cierra con hilos dibujando criaturas, casca al salir
	for task: int in CreatureArt._tasks:
		while not WorkerThreadPool.is_task_completed(task):
			await _tree.process_frame


func _attrs(intel: int, magic: int = 0) -> StatBlock:
	var a := StatBlock.new()
	a.intelligence = intel
	a.white_magic = magic
	return a


func _sheet(level: int, a: StatBlock) -> ComputedStats:
	return StatCalculator.compute(level, a, null, null, {})


# --- Curvas ---------------------------------------------------------------------

func _test_curves() -> void:
	for level: int in [1, 10, 24]:
		var last_pool: float = INF
		var last_regen: float = INF
		for step: int in range(6):
			var a: ComputedStats = _sheet(level, _attrs(step * 40))
			var b: ComputedStats = _sheet(level, _attrs(step * 40 + 40))
			var pool: float = b.max_mana - a.max_mana
			var regen: float = b.mana_regen - a.mana_regen
			_ok(pool > 2.0 and regen > 0.1, "nivel %d: 40 de INT más siempre ayudan (+%.0f, +%.2f)" % [level, pool, regen])
			_ok(pool < last_pool and regen < last_regen, "nivel %d: cada vez ayudan menos" % level)
			last_pool = pool
			last_regen = regen
	_ok(_sheet(24, _attrs(300)).mana_regen < 14.0, "ni con 300 de INT se regenera más de 14/s")
	_ok(_sheet(1, null).max_mana >= 130.0, "la barra de nivel 1 da para varias habilidades")
	var cursed: StatBlock = _attrs(0)
	cursed.flat_mana = -18.0
	_ok(_sheet(5, cursed).max_mana < _sheet(5, null).max_mana, "restar maná resta")


# --- Rotación -------------------------------------------------------------------

## Misma rotación que el banco (prioridad, espera real, una habilidad cada PACE), solo con las cuentas:
## [segundos hasta quedarse seco, parte sostenida después].
func _spam(casts: Array, stats: ComputedStats, cut: float, time: float = 45.0) -> Array[float]:
	var asked: Array[float] = [0.0, 0.0]
	var dry: float = time
	for free: bool in [true, false]:
		var mana: float = stats.max_mana
		var ready: Dictionary = {}
		var rest: float = 0.0
		var t: float = 0.0
		while t < time:
			mana = stats.max_mana if free else minf(stats.max_mana, mana + stats.mana_regen * 0.05)
			rest -= 0.05
			for id: String in casts:
				if rest > 0.0 or float(ready.get(id, 0.0)) > t:
					continue
				var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id)
				if mana < node.mana_cost * cut:
					dry = minf(dry, t)
					continue
				mana -= node.mana_cost * cut
				if t > time / 3.0:
					asked[0 if free else 1] += node.mana_cost * cut
				ready[id] = t + node.cooldown * (1.0 - stats.cooldown_reduction)
				rest = float(_bench.PACE)
			t += 0.05
	return [dry, asked[1] / asked[0]]


func _test_rotation() -> void:
	for id: String in _bench.BUILDS:
		var build: Dictionary = _bench.BUILDS[id]
		for level: int in LEVELS:
			_gs.start_new_run(4242)
			_gs.level = level
			for attr: String in build["attrs"]:
				_gs.allocated_attrs.add_attr(attr, 1 + level)
			_gs.skill_tree.ranks = _bench.ranks_at(id, level)
			var worn: Dictionary = _gs.equipment.slots
			for slot: Variant in worn.keys():
				worn[slot] = null
			# Mismo equipo que `run_tree_bench.gd -- real`
			_bench.new()._wear_real(build, level)
			_gs.recompute_stats(false)
			var stats: ComputedStats = _gs.computed_stats
			var cut: float = _player._effective_mana_cost(1.0)
			var casts: Array = (build["cast"] as Array).filter(func(s: String) -> bool: return _gs.get_skill_rank(s) > 0)
			var six: Array[float] = _spam(casts, stats, cut)
			_ok(six[0] >= 7.5 and six[0] <= 20.0, "%s nivel %d: lanzar sin parar vacía la barra en %.1f s" % [id, level, six[0]])
			_ok(six[1] >= 0.24 and six[1] <= 0.50, "%s nivel %d: en seco se sostiene un %.0f%% de la rotación" % [id, level, six[1] * 100.0])
			var twelve: Array[float] = _spam(_bench.wide_casts(id), stats, cut)
			_ok(twelve[0] < six[0] and twelve[1] < six[1], "%s nivel %d: doce habilidades no traen más maná (%.1f s, %.0f%%)" % [id, level, twelve[0], twelve[1] * 100.0])


# --- Costes ---------------------------------------------------------------------

func _test_costs() -> void:
	var low: ComputedStats = _sheet(1, null)
	for id: String in SkillTuning.ACTIVES:
		var node: SkillNodeDefinition = _db.get_node(id)
		_ok(node.mana_cost >= 12.0 and node.mana_cost <= low.max_mana, "%s cuesta maná y cabe en la barra (%.0f)" % [id, node.mana_cost])
	# Al empezar: la primera de cada árbol sale con regularidad solo con la regeneración.
	for id: String in ["cleric_aegis", "mage_bolt", "warlock_lance", "eng_tesla", "ninja_clones", "orc_whirlwind"]:
		var node: SkillNodeDefinition = _db.get_node(id)
		_ok(node.mana_cost / low.mana_regen < maxf(8.0, node.cooldown), "%s a nivel 1: una cada %.1f s ya en seco" % [id, node.mana_cost / low.mana_regen])
		_ok(low.max_mana / node.mana_cost >= 4.0, "%s a nivel 1: %d seguidas con la barra llena" % [id, int(low.max_mana / node.mana_cost)])
	for rank: int in range(0, 9):
		var pays: float = SkillTuning.paid_cost(100.0, rank)
		_ok(pays >= 75.0 and pays <= 100.0, "Eco de Maná a rango %d: se paga el %.0f%%" % [rank, pays])
	_gs.skill_tree.ranks = {"mage_echo": 2}
	_ok(is_equal_approx(_player._effective_mana_cost(50.0), 40.0), "Eco dominado recorta un 20%")
	_ok(_db.get_node("mage_echo").description.contains("10/20%"), "Eco de Maná dice la verdad")
	_ok(SkillTuning.paid_cost(0.0, 2) == 0.0, "lo gratis sigue gratis")


# --- Otras fuentes ----------------------------------------------------------------

func _test_sources() -> void:
	# Cosecha y Diezmo comparten tope
	await _reset({"warlock_harvest": 2, "warlock_tithe": 3})
	_gs.current_mana = 0.0
	for i: int in range(100):
		_gs.call("_on_enemy_killed_by_player", _base)
	var top: float = _gs.computed_stats.max_mana
	var burst: float = top * PlayerPassives.MANA_CAP * PlayerPassives.MANA_CAP_STORE
	_ok(absf(_gs.current_mana - burst) < 0.1, "cien muertes seguidas dan como mucho %.0f de maná (%.1f)" % [burst, _gs.current_mana])
	await _secs(1.0)
	var before: float = _gs.current_mana
	for i: int in range(20):
		_player.passives.gain_mana(50.0)
	_ok(absf(_gs.current_mana - before - top * PlayerPassives.MANA_CAP) < top * 0.002, "y luego un 1%% de la barra por segundo (%.2f)" % (_gs.current_mana - before))
	await _reset({"warlock_harvest": 1})
	_gs.current_mana = 20.0
	_gs.call("_on_enemy_killed_by_player", _base)
	_ok(absf(_gs.current_mana - 24.0) < 0.05, "Cosecha da 4 de maná a rango 1")
	_gs.current_mana = _gs.computed_stats.max_mana
	_ok(_player.passives.gain_mana(9.0) == 0.0, "con la barra llena no se gasta el tope")

	# Lucidez: una cada CLEARCAST_WAIT
	await _reset({"mage_clearcast": 3})
	var e: Node2D = _dummy(Vector2(40.0, 0.0))
	var got: int = 0
	for i: int in range(200):
		_player.passives.clearcast = false
		e.take_damage(1.0, PHYS, true)
		got += 1 if _player.passives.clearcast else 0
	_ok(got == 1, "cientos de críticos seguidos dan una sola Lucidez (%d)" % got)
	_player.passives.tick(PlayerPassives.CLEARCAST_WAIT + 0.1)
	_player.passives.clearcast = false
	for i: int in range(60):
		e.take_damage(1.0, PHYS, true)
	_ok(_player.passives.clearcast, "pasada la espera vuelve a saltar")

	# Todo junto y constante, a nivel 24: sigue sin pagar la rotación del Mago.
	var stats: ComputedStats = _sheet(24, _attrs(300, 10))
	var dearest: float = 0.0
	var asks: float = 0.0
	for id: String in _bench.BUILDS["mage"]["cast"]:
		var node: SkillNodeDefinition = _db.get_node(id)
		dearest = maxf(dearest, node.mana_cost * 0.8)
		asks += node.mana_cost * 0.8 / (node.cooldown * 0.8)
	var income: float = stats.mana_regen * (1.0 + ArcaneMasteries.MIND_BOOST) + stats.max_mana * PlayerPassives.MANA_CAP + dearest / PlayerPassives.CLEARCAST_WAIT
	_ok(income < asks * 0.75, "todas las fuentes a la vez pagan %.1f de %.1f/s" % [income, asks])
	for d: ItemData in ItemDatabase.get_all_items():
		if d.restore_mana > 0.0 and d.shares_wait():
			_ok(income + d.restore_mana / ItemData.DRINK_WAIT < asks, "%s sin parar tampoco cierra el bucle" % d.display_name)


# --- Pagar con Vida -----------------------------------------------------------------

func _test_blood() -> void:
	for level: int in [5, 24]:
		await _reset({"warlock_blood_magic": 3, "warlock_lance": 3})
		var stats: ComputedStats = _gs.computed_stats
		stats.max_hp = 350.0 if level == 5 else 1000.0
		stats.max_mana = 198.0 if level == 5 else 329.0
		_gs.current_hp = stats.max_hp
		var casts: int = 0
		var healed: float = 0.0
		# Peor caso: seco, curándose siempre a tope y matando tras cada lanzamiento.
		while casts < 200:
			_gs.current_mana = 0.0
			if not bool(_player.passives.pay_cost(28.0)["ok"]):
				break
			casts += 1
			_player.passives.heal_room = PlayerPassives.HEAL_CAP
			healed += _player.apply_leech(9999.0)
		_ok(casts >= 5 and casts < 60, "Contrato a nivel %d: %d lanzamientos y se acaba" % [level, casts])
		_ok(_gs.current_hp > 0.0, "y no mata")
	await _reset({"warlock_blood_magic": 3})
	_player.passives.arcane.blood_paid = 5000.0
	_player.passives.arcane.blood_timer = 3.0
	_gs.current_hp = 1.0
	_dummy(Vector2(60.0, 0.0), 1.0).take_damage(10.0, PHYS)
	_ok(_gs.current_hp < _gs.computed_stats.max_hp * 0.06, "matar devuelve la Vida pagada solo hasta el tope de curación")


# --- Aviso ----------------------------------------------------------------------

func _test_warning() -> void:
	await _reset({"mage_bolt": 1})
	var seen: Array[int] = [0]
	var count: Callable = func(text: String, _c: Color) -> void: seen[0] += 1 if text == "Maná insuficiente" else 0
	_bus.toast_message.connect(count)
	_gs.current_mana = 0.0
	for i: int in range(30):
		_cast("mage_bolt")
	_ok(seen[0] == 1, "treinta pulsaciones seguidas, un aviso (%d)" % seen[0])
	for i: int in range(150):
		_cast("mage_bolt")
		await _tree.physics_frame
	_ok(seen[0] >= 3 and seen[0] <= 4, "machacando 2,5 s, uno por segundo (%d)" % seen[0])
	_ok(_gs.current_mana == 0.0 and _player._cooldowns[2] == 0.0, "sin maná no se lanza ni se gasta espera")
	_bus.toast_message.disconnect(count)
