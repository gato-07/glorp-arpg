extends RefCounted
## Lanza todas las habilidades activas y prueba cada pasiva de la expansión en un WorldRoot real.

const PHYS: int = GameEnums.DamageType.PHYSICAL
const NEW_IDS: Array[String] = [
	"cleric_judgment", "cleric_sanctuary", "cleric_martyr", "cleric_retribution",
	"mage_meteor", "mage_blizzard", "mage_orbs", "mage_clearcast",
	"warlock_agony", "warlock_tentacle", "warlock_blood_magic", "warlock_execute",
	"eng_mines", "eng_drone", "eng_plating", "eng_overclock",
	"ninja_smoke", "ninja_rush", "ninja_venom", "ninja_evasion",
	"orc_leap", "orc_totem", "orc_bleed", "orc_frenzy",
	"cleric_guard", "cleric_chains", "cleric_chalice", "mage_blink", "mage_singularity", "mage_brittle",
	"warlock_debt", "warlock_avatar", "warlock_misery", "eng_hook", "eng_fence", "eng_hive",
	"ninja_swap", "ninja_thousand", "ninja_first_cut", "orc_fissure", "orc_undying", "orc_grudge",
	"cleric_bell", "cleric_choir", "mage_prism", "mage_twin", "warlock_maw",
	"eng_express", "eng_battery", "ninja_onecut", "ninja_step", "orc_boulder",
	"warlock_eye", "warlock_seam", "warlock_tithe",
]
## No dañan por sí solas en los 3 s de la prueba general (se prueban aparte).
const NO_PLAIN_DAMAGE: Array[String] = ["orc_totem", "ninja_smoke", "cleric_guard", "warlock_debt", "orc_undying", "eng_fence",
	"cleric_choir", "mage_twin", "eng_battery", "ninja_step", "warlock_seam", "warlock_tithe"]
## Nodos por árbol.
const TREE_SIZES: Dictionary = {"cleric": 13, "mage": 13, "warlock": 15, "engineer": 13, "ninja": 13, "orc": 12}

var _tree: SceneTree
var _check: Callable
var _gs: Node
var _bus: Node
var _db: GDScript
var _world: Node
var _player: Node2D
var _base: Vector2


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_gs = tree.root.get_node("GameState")
	_bus = tree.root.get_node("EventBus")
	_db = load("res://src/core/skills/skill_tree_database.gd") as GDScript
	# Pasos de física de 1/60 s, pero ocho veces más rápido que el reloj.
	var old_ticks: int = Engine.physics_ticks_per_second
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second = 480
	seed(99)

	_gs.start_new_run(4242)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(_world)
	await _steps(5)
	_player = tree.get_first_node_in_group("player") as Node2D
	_base = _open_spot()

	await _sections()

	_world.queue_free()
	await tree.process_frame
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = old_ticks
	_gs.start_new_run(4242)


## La tanda de maestría corre aparte (skills_mastery_suite) para ir en paralelo.
func _sections() -> void:
	_test_data()
	_gs.start_new_run(4242)
	await _test_every_active_casts()
	await _test_cleric()
	await _test_mage()
	await _test_warlock()
	await _test_engineer()
	await _test_ninja()
	await _test_orc()
	await _test_boss_and_cleanup()


# --- Utilidades -----------------------------------------------------------------

func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Skills: " + msg)


func _steps(n: int) -> void:
	for i: int in range(n):
		Engine.time_scale = 8.0 # las micro-pausas de los golpes lo devuelven a 1
		await _tree.physics_frame


func _secs(s: float) -> void:
	await _steps(int(ceil(s * 60.0)))


## Punto con suelo libre alrededor.
func _open_spot() -> Vector2:
	var best: Vector2 = _player.global_position
	var best_score: float = -1.0
	for gx: int in range(-8, 9):
		for gy: int in range(-8, 9):
			var p: Vector2 = _player.global_position + Vector2(gx, gy) * 24.0
			var zone: Variant = _world.get_current_zone()
			var t: Vector2i = zone.world_to_tile(p)
			if not zone.is_walkable(t.x, t.y):
				continue
			var score: float = INF
			for k: int in range(8):
				var dir: Vector2 = Vector2.from_angle(TAU * float(k) / 8.0)
				score = minf(score, p.distance_to(_player.last_walkable_between(p, p + dir * 160.0)))
			if score > best_score:
				best_score = score
				best = p
	return best


## Escenario limpio con las habilidades indicadas {id: rango}.
func _reset(ranks: Dictionary = {}) -> void:
	for g: String in ["enemies", "skill_mines", "umbral_tentacles", "hornet_drones", "war_totems", "turrets", "tesla_fences", "void_avatars", "shadow_clones", FieldBattery.GROUP, SpellTwin.GROUP, DawnChoir.GROUP, EndlessStep.GROUP]:
		for n: Node in _tree.get_nodes_in_group(g):
			n.queue_free()
	_bus.zone_changed.emit("test", "test")
	await _steps(2)
	_gs.start_new_run(4242)
	for id: String in ranks:
		_gs.skill_tree.ranks[id] = int(ranks[id])
	_gs.recompute_stats(false)
	_gs.computed_stats.crit_chance = 0.0
	_gs.computed_stats.tech_proc_chance = 0.0
	_gs.computed_stats.hp_regen = 0.0
	_gs.computed_stats.mana_regen = 0.0
	_gs.computed_stats.life_leech = 0.0
	_gs.current_hp = _gs.computed_stats.max_hp
	_gs.current_mana = _gs.computed_stats.max_mana
	_gs.current_shield = 0.0
	_player.passives = (load("res://src/entities/skills/player_passives.gd") as GDScript).new(_player)
	for i: int in range(8):
		_player._cooldowns[i] = 0.0
	_player._off_wait = 0.0
	_player._invuln_timer = 0.0
	_player._stealth_timer = 0.0
	_player._warcry_timer = 0.0
	_player._whirlwind_timer = 0.0
	_player._cancel_force_move()
	_player.velocity = Vector2.ZERO
	_player.global_position = _base
	_player.aim_override = _base + Vector2(60.0, 0.0)


## Enemigo inmóvil y dócil.
func _dummy(offset: Vector2, life: float = 100000.0) -> Node2D:
	var e: Node2D = _world.spawn_enemy("spore_crawler", _base + offset, 1, false) as Node2D
	e.max_hp = life
	e.hp = life
	e._aggro_range = 0.0
	e.attack_damage = 0.0
	return e


func _lost(e: Node2D) -> float:
	return float(e.max_hp) - float(e.hp)


func _cast(id: String) -> bool:
	_gs.skill_tree.equipped_active_slots[0] = id
	_player._cooldowns[2] = 0.0
	_player._cancel_force_move()
	_player._try_cast_active_slot(0)
	return float(_player._cooldowns[2]) > 0.0


# --- Datos ----------------------------------------------------------------------

func _test_data() -> void:
	var caster: GDScript = load("res://src/entities/skills/skill_caster.gd") as GDScript
	var art: GDScript = load("res://src/render/skill_icon_art.gd") as GDScript
	var icons: Dictionary = {}
	for t: Variant in _db.get_all_trees():
		_ok(t.nodes.size() == TREE_SIZES[t.id], "%s tiene %d nodos" % [t.id, TREE_SIZES[t.id]])
		var cells: Dictionary = {}
		for n: Variant in t.nodes:
			var cell := Vector2i(n.tier, n.col)
			_ok(not cells.has(cell), "%s no comparte casilla" % n.id)
			cells[cell] = true
			for r: String in n.required_nodes:
				_ok(_db.get_node(r) != null, "%s requiere un nodo existente" % n.id)
			if n.is_active:
				_ok(caster.has_handler(n.id), "%s tiene handler" % n.id)
	for id: String in NEW_IDS:
		var n: Variant = _db.get_node(id)
		_ok(n != null, "%s registrado" % id)
		if n == null:
			continue
		_ok(art.has_icon(n.icon_id), "%s tiene icono" % id)
		if art.has_icon(n.icon_id):
			icons[hash(art.build_icon(n.icon_id).get_data())] = true
	_ok(icons.size() == NEW_IDS.size(), "los iconos son distintos")
	# Se puede completar cada árbol invirtiendo puntos de verdad.
	for t: Variant in _db.get_all_trees():
		_gs.start_new_run(4242)
		_gs.skill_tree.unspent_skill_points = 99
		for pass_i: int in range(6):
			for n: Variant in t.nodes:
				while bool(_gs.skill_tree.can_invest(n.id).get("ok", false)):
					_gs.invest_skill_point(n.id)
		for n: Variant in t.nodes:
			_ok(_gs.get_skill_rank(n.id) == n.max_rank, "%s llega a rango máximo" % n.id)


func _test_every_active_casts() -> void:
	for n: Variant in _db.get_active_nodes():
		await _reset({n.id: 1})
		var near: Node2D = _dummy(Vector2(34.0, 0.0))
		var far: Node2D = _dummy(Vector2(60.0, 0.0))
		var mana: float = _gs.current_mana
		_ok(_cast(n.id), "%s se lanza y entra en espera" % n.id)
		_ok(is_equal_approx(_gs.current_mana, mana - n.mana_cost), "%s cuesta su maná" % n.id)
		await _secs(3.0)
		if not NO_PLAIN_DAMAGE.has(n.id):
			_ok(_lost(near) + _lost(far) > 0.0, "%s hace daño" % n.id)


# --- Árboles --------------------------------------------------------------------

func _test_cleric() -> void:
	var by_rank: Array[float] = []
	for r: int in [1, 3]:
		await _reset({"cleric_judgment": r})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		_cast("cleric_judgment")
		await _secs(0.3)
		_ok(_lost(e) == 0.0, "Juicio tarda 0.4s")
		await _secs(0.2)
		_ok(e.status.is_frozen(), "Juicio aturde")
		by_rank.append(_lost(e))
	_ok(is_equal_approx(by_rank[1], by_rank[0] * 1.5), "Juicio escala con el rango")

	for r: int in [1, 3]:
		await _reset({"cleric_sanctuary": r})
		_gs.current_hp = 10.0
		_cast("cleric_sanctuary")
		await _secs(2.0)
		var healed: float = (_gs.current_hp - 10.0) / _gs.computed_stats.max_hp
		_ok(absf(healed - 0.01 * float(r + 2)) < 0.004, "Suelo cura %.1f%%/s (medido %.3f en 2s)" % [0.5 * float(r + 2), healed])

	await _reset({"cleric_martyr": 1})
	_player.receive_damage(99999.0, PHYS)
	_ok(is_equal_approx(_gs.current_hp, _gs.computed_stats.max_hp * 0.20), "Mártir deja al 20%")
	_ok(is_equal_approx(_player._invuln_timer, 1.5) and _player.passives.last_stand_cd > 119.0, "Mártir: 1.5s invulnerable, 120s de recarga")
	await _reset({"cleric_martyr": 2})
	_player.receive_damage(99999.0, PHYS)
	_ok(is_equal_approx(_gs.current_hp, _gs.computed_stats.max_hp * 0.30), "Mártir rango 2 deja al 30%")

	await _reset({"cleric_retribution": 1})
	var foe: Node2D = _dummy(Vector2(40.0, 0.0))
	_gs.current_shield = 5.0
	_player.receive_damage(60.0, PHYS)
	_ok(_lost(foe) > 0.0, "Vidriera estalla al romperse el escudo")
	var once: float = _lost(foe)
	_player._invuln_timer = 0.0
	_gs.current_shield = 5.0
	_player.receive_damage(60.0, PHYS)
	_ok(is_equal_approx(_lost(foe), once), "Vidriera como mucho una vez por segundo")


func _test_mage() -> void:
	await _reset({"mage_meteor": 1})
	var e: Node2D = _dummy(Vector2(60.0, 0.0))
	_cast("mage_meteor")
	await _secs(0.65)
	_ok(_lost(e) == 0.0, "Meteoro tarda 0.75s")
	await _secs(0.2)
	var impact: float = _lost(e)
	await _secs(4.0)
	_ok(impact > 0.0 and absf((_lost(e) - impact) / impact - 0.40) < 0.02, "Meteoro quema el 40%% extra (%.2f)" % ((_lost(e) - impact) / maxf(1.0, impact)))

	for r: int in [1, 2, 3]:
		await _reset({"mage_blizzard": r})
		e = _dummy(Vector2(60.0, 0.0))
		_cast("mage_blizzard")
		await _secs(0.3)
		_ok(is_equal_approx(e.status.time_scale(), 1.0 - [0.35, 0.45, 0.55][r - 1]), "Ventisca ralentiza a rango %d" % r)
		if r == 1:
			await _secs(6.5)
			var total: float = _lost(e)
			_ok(is_equal_approx(e.status.time_scale(), 1.0), "la ralentización termina")
			await _secs(1.0)
			_ok(is_equal_approx(_lost(e), total), "la Ventisca termina")

	await _reset({"mage_orbs": 3})
	e = _dummy(Vector2(34.0, 0.0))
	await _secs(2.5)
	_ok(_lost(e) > 0.0, "los Satélites golpean")
	await _reset()
	e = _dummy(Vector2(34.0, 0.0))
	await _secs(1.0)
	_ok(_lost(e) == 0.0, "sin la pasiva no hay Satélites")

	await _reset({"mage_clearcast": 3, "mage_nova": 1})
	e = _dummy(Vector2(40.0, 0.0))
	var procs: int = 0
	for i: int in range(400):
		_player.passives.clearcast = false
		_player.passives.clearcast_cd = 0.0
		e.take_damage(1.0, PHYS, true)
		procs += 1 if _player.passives.clearcast else 0
	_ok(absf(float(procs) / 400.0 - 0.55) < 0.09, "Lucidez salta un 55%% (%d/400)" % procs)
	_player.passives.clearcast = true
	var mana: float = _gs.current_mana
	_cast("mage_nova")
	_ok(is_equal_approx(_gs.current_mana, mana) and not _player.passives.clearcast, "Lucidez hace gratis la siguiente habilidad")


func _test_warlock() -> void:
	await _reset({"warlock_agony": 1})
	var mana: float = _gs.current_mana
	_ok(not _cast("warlock_agony") and is_equal_approx(_gs.current_mana, mana), "Estigma sin objetivo no gasta nada")
	var victim: Node2D = _dummy(Vector2(60.0, 0.0), 3.0)
	var others: Array[Node2D] = [_dummy(Vector2(80.0, 20.0)), _dummy(Vector2(80.0, -20.0)), _dummy(Vector2(95.0, 0.0))]
	var xp: int = _gs.xp
	_ok(_cast("warlock_agony"), "Estigma se lanza sobre el enemigo del cursor")
	await _secs(1.5)
	_ok(not is_instance_valid(victim), "el Estigma mata")
	_ok(_gs.xp > xp, "morir por estado da experiencia")
	var cursed: int = 0
	for o: Node2D in others:
		cursed += 1 if o.status.has_dot("agony") else 0
	_ok(cursed == 2, "el Estigma salta a 2 enemigos (%d)" % cursed)

	await _reset({"warlock_tentacle": 1})
	var e: Node2D = _dummy(Vector2(80.0, 0.0))
	_cast("warlock_tentacle")
	await _secs(0.6)
	_ok(_lost(e) > 0.0 and is_equal_approx(e.status.time_scale(), 0.7), "el Tentáculo azota y ralentiza 30%")
	await _secs(8.0)
	_ok(_tree.get_nodes_in_group("umbral_tentacles").is_empty(), "el Tentáculo dura 8s")

	await _reset({"warlock_blood_magic": 1, "warlock_entropy": 1})
	e = _dummy(Vector2(40.0, 0.0))
	_cast("warlock_entropy")
	await _secs(0.2)
	var plain: float = _lost(e)
	e.hp = e.max_hp
	_gs.current_mana = 0.0
	_gs.current_hp = 100.0
	_ok(_cast("warlock_entropy"), "Contrato lanza sin maná")
	await _secs(0.2)
	_ok(absf(_lost(e) / plain - 1.15) < 0.01, "Contrato: +15%% de daño (%.3f)" % (_lost(e) / plain))
	var price: float = _db.get_node("warlock_entropy").mana_cost / _gs.computed_stats.max_mana * _gs.computed_stats.max_hp * PlayerPassives.BLOOD_PRICE[0]
	_ok(absf(100.0 - _gs.current_hp - price) < 0.5, "Contrato cobra Vida según la parte de la barra que falta (%.1f)" % price)
	_gs.current_mana = 0.0
	_gs.current_hp = 5.0
	_ok(not _cast("warlock_entropy") and _gs.current_hp >= 5.0, "Contrato nunca mata")

	await _reset({"warlock_execute": 1})
	e = _dummy(Vector2(40.0, 0.0), 1000.0)
	e.take_damage(880.0, PHYS)
	_ok(e.hp > 0.0, "Siega no actúa al 12%")
	e.take_damage(30.0, PHYS)
	_ok(e.hp <= 0.0, "Siega ejecuta por debajo del 10%")


func _test_engineer() -> void:
	await _reset({"eng_mines": 1})
	_cast("eng_mines")
	await _secs(1.0)
	_ok(_tree.get_nodes_in_group("skill_mines").size() == 3, "3 minas esperan")
	var e: Node2D = _dummy(Vector2(60.0, -22.0))
	await _secs(0.2)
	_ok(_lost(e) > 0.0 and _tree.get_nodes_in_group("skill_mines").size() < 3, "una mina explota al acercarse un enemigo")
	await _secs(12.0)
	_ok(_tree.get_nodes_in_group("skill_mines").is_empty(), "las minas caducan")

	for r: int in [1, 3]:
		await _reset({"eng_drone": r})
		_cast("eng_drone")
		await _secs(3.1)
		_ok(is_equal_approx(_gs.current_shield, [4.0, 6.0, 8.0][r - 1]), "el Dron da su escudo a rango %d (%.1f)" % [r, _gs.current_shield])
	_cast("eng_drone")
	await _steps(2)
	_ok(_tree.get_nodes_in_group("hornet_drones").size() == 1, "solo un Dron activo")

	var taken: Array[float] = []
	for r: int in [0, 3]:
		await _reset({"eng_plating": r})
		e = _dummy(Vector2(50.0, 0.0))
		var before: float = _gs.current_hp
		_player.receive_damage(50.0, PHYS)
		taken.append(before - _gs.current_hp)
		_ok((_lost(e) > 0.0) == (r > 0), "Blindaje descarga un arco solo con la pasiva (rango %d)" % r)
	_ok(absf(taken[1] / taken[0] - 0.85) < 0.02, "Blindaje reduce 15%% (%.3f)" % (taken[1] / taken[0]))

	for r: int in [0, 2]:
		await _reset({"eng_turret": 1, "eng_overclock": r})
		e = _dummy(Vector2(90.0, 0.0))
		_cast("eng_turret")
		e.set_physics_process(false)  # sin retroceso: siempre a tiro
		await _secs(8.0)
		taken.append(_lost(e))
		await _secs(2.5)
		var after_10: float = _lost(e)
		await _secs(1.5)
		_ok((_lost(e) > after_10) == (r > 0), "Reloj alarga la torreta (rango %d)" % r)
	_ok(taken[3] / taken[2] > 1.3, "Reloj: la torreta dispara más (x%.2f)" % (taken[3] / taken[2]))


func _test_ninja() -> void:
	await _reset({"ninja_smoke": 1})
	var e: Node2D = _dummy(Vector2(40.0, 0.0))
	_cast("ninja_smoke")
	var hp: float = _gs.current_hp
	_player.receive_damage(50.0, PHYS)
	_ok(_player.is_stealthed() and _gs.current_hp == hp, "Hollín vuelve intocable")
	_ok(is_equal_approx(e.status.time_scale(), 0.6), "Hollín ralentiza 40%")
	e.take_damage(100.0, PHYS)
	_ok(absf(_lost(e) - 100.0 * _gs.computed_stats.crit_multiplier * 1.4) < 0.5, "el golpe desde el humo es crítico +40%")
	_ok(not _player.is_stealthed(), "golpear rompe el sigilo")
	await _steps(3)
	var prev: float = _lost(e)
	e.take_damage(100.0, PHYS)
	_ok(absf(_lost(e) - prev - 100.0) < 0.5, "solo potencia un golpe")

	await _reset({"ninja_rush": 1})
	var a: Node2D = _dummy(Vector2(30.0, 0.0))
	var b: Node2D = _dummy(Vector2(70.0, 5.0))
	_ok(_cast("ninja_rush"), "Senda entra en espera si no mata")
	await _secs(0.3)
	_ok(_lost(a) > 0.0 and _lost(b) > 0.0, "Senda corta a todos en línea")
	_ok(_player.global_position.x > _base.x + 80.0, "Senda desplaza al jugador")
	await _reset({"ninja_rush": 1})
	_dummy(Vector2(30.0, 0.0), 1.0)
	_cast("ninja_rush")
	_ok(_player._cooldowns[2] <= SkillTuning.REFRESH_WAIT, "Senda se recarga al matar en 1,5 s")

	await _reset({"ninja_venom": 3})
	e = _dummy(Vector2(40.0, 0.0))
	for i: int in range(60):
		e.take_damage(1.0, PHYS)
	_ok(e.status.has_dot("poison") and int(e.status.dots["poison"]["stacks"]) == 5, "Cicuta acumula hasta 5")

	await _reset({"ninja_evasion": 3})
	var dodged: int = 0
	for i: int in range(500):
		_gs.current_hp = _gs.computed_stats.max_hp
		_player._invuln_timer = 0.0
		_player._cooldowns[1] = 1.0
		_player.receive_damage(5.0, PHYS)
		dodged += 1 if _player._cooldowns[1] == 0.0 else 0
	_ok(absf(float(dodged) / 500.0 - 0.20) < 0.07, "Reflejo esquiva un 20%% (%d/500)" % dodged)


func _test_orc() -> void:
	await _reset({"orc_leap": 1})
	var e: Node2D = _dummy(Vector2(85.0, 0.0))
	_cast("orc_leap")
	_player.receive_damage(50.0, PHYS)
	_ok(_gs.current_hp == _gs.computed_stats.max_hp, "invulnerable durante el Salto")
	await _secs(0.5)
	_ok(_player.global_position.distance_to(_base + Vector2(60.0, 0.0)) < 6.0, "el Salto llega al cursor")
	_ok(_lost(e) > 0.0 and is_equal_approx(e.status.time_scale(), 0.5), "el Salto aplasta y ralentiza 50%")

	# Saltos y embestidas hacia cualquier dirección acaban siempre en suelo.
	var walled: int = 0
	var zone: Variant = _world.get_current_zone()
	for i: int in range(24):
		for id: String in ["orc_leap", "ninja_rush"]:
			_player._cancel_force_move()
			_gs.current_mana = 100.0
			_gs.skill_tree.ranks[id] = 1
			_player.aim_override = _player.global_position + Vector2.from_angle(float(i) * 1.7) * 400.0
			_cast(id)
			await _secs(0.5)
			var t: Vector2i = zone.world_to_tile(_player.global_position)
			walled += 0 if zone.is_walkable(t.x, t.y) else 1
	_ok(walled == 0, "ningún desplazamiento acaba en un muro (%d)" % walled)

	await _reset({"orc_totem": 1})
	e = _dummy(Vector2(50.0, 0.0))
	_gs.current_hp = 10.0
	_cast("orc_totem")
	await _secs(1.0)
	var healed: float = (_gs.current_hp - 10.0) / _gs.computed_stats.max_hp
	_ok(absf(healed - 0.01) < 0.002, "el Tótem cura 1%%/s (%.3f)" % healed)
	e.take_damage(100.0, PHYS)
	_ok(absf(_lost(e) - 115.0) < 0.5, "el Tótem da +15% de daño")
	_player.global_position = _base + Vector2(-140.0, 0.0)
	await _secs(0.4)
	var prev: float = _lost(e)
	e.take_damage(100.0, PHYS)
	_ok(absf(_lost(e) - prev - 100.0) < 0.5, "fuera del Tótem no hay bono")

	await _reset({"orc_bleed": 3})
	e = _dummy(Vector2(40.0, 0.0))
	e.take_damage(100.0, PHYS)
	_ok(not e.status.has_dot("bleed"), "sin crítico no hay hemorragia")
	e.take_damage(100.0, PHYS, true)
	await _secs(4.5)
	_ok(absf(_lost(e) - 340.0) < 2.0, "la hemorragia hace el 140%% (%.1f)" % (_lost(e) - 200.0))

	await _reset({"orc_frenzy": 3})
	for i: int in range(7):
		_dummy(Vector2(40.0, 0.0), 1.0).take_damage(10.0, PHYS)
	_ok(_player.passives.frenzy_stacks == 5, "Festín acumula hasta 5")
	_ok(is_equal_approx(_player.passives.attack_speed_mult(), 1.3) and is_equal_approx(_player.passives.move_speed_mult(), 1.1), "Festín: +6% ataque y +2% movimiento por carga")
	await _secs(5.2)
	_ok(_player.passives.frenzy_stacks == 0, "Festín caduca a los 5s")


func _entity_count() -> int:
	var left: int = 0
	var script: Script = load("res://src/entities/skills/skill_entity.gd") as Script
	var stack: Array[Node] = [_world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var sc: Script = n.get_script() as Script
		left += 1 if sc != null and sc.get_base_script() == script and not n.is_queued_for_deletion() else 0
		stack.append_array(n.get_children())
	return left


func _test_boss_and_cleanup() -> void:
	await _reset({"warlock_execute": 1, "orc_totem": 1, "eng_mines": 1, "eng_drone": 1, "mage_blizzard": 1})
	var boss: Node2D = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as Node2D
	_player.get_parent().add_child(boss)
	boss.global_position = _base + Vector2(500.0, 0.0)
	boss.setup(3, "boss_archon")
	boss.status.apply_freeze(1.0)
	_ok(is_equal_approx(boss.status.time_scale(), 0.70), "los jefes no se congelan, van un 30% más lentos")
	boss.status.clear()
	boss.status.apply_slow(0.5, 1.0)
	_ok(is_equal_approx(boss.status.time_scale(), 0.80), "los jefes sufren el 40% de la ralentización")
	boss.hp = boss.max_hp
	boss.take_damage(100.0, PHYS)
	var healthy: float = _lost(boss)
	boss.hp = boss.max_hp * 0.09
	var hp: float = boss.hp
	boss.take_damage(100.0, PHYS)
	_ok(boss.hp > 0.0 and absf((hp - boss.hp) / healthy - 1.15) < 0.02, "Siega: +15%% a jefes heridos (%.3f)" % ((hp - boss.hp) / healthy))
	# Las habilidades que mueven enemigos dejan quieto al jefe.
	boss.hp = boss.max_hp
	boss.set_physics_process(false)
	_player.global_position = _base
	boss.global_position = _base + Vector2(80.0, 0.0)
	for id: String in ["ninja_swap", "eng_hook", "mage_singularity"]:
		_player.global_position = _base
		_gs.current_mana = 200.0
		_cast(id)
		await _secs(0.8)
		_ok(boss.global_position.distance_to(_base + Vector2(80.0, 0.0)) < 1.0 and _lost(boss) > 0.0, "%s daña al jefe sin moverlo" % id)
		if id == "ninja_swap":
			_ok(_player.global_position.x > boss.global_position.x, "Permuta deja al jugador tras el jefe")
	boss.set_physics_process(true)
	boss.global_position = _base + Vector2(500.0, 0.0)
	var kills: Array[int] = [0]
	boss.boss_killed.connect(func(_p: Vector2) -> void: kills[0] += 1)
	boss.status.apply_dot("burn", 100000.0, 3.0, PHYS)
	await _secs(1.5)
	_ok(kills[0] == 1, "un jefe muere por estado una sola vez (%d)" % kills[0])

	for id: String in ["orc_totem", "eng_mines", "eng_drone", "mage_blizzard"]:
		_gs.current_mana = 200.0
		_cast(id)
	_world.load_zone("overworld", "from_hub")
	await _steps(3)
	var left: int = _entity_count()
	_ok(left == 0, "al cambiar de zona no quedan entidades (%d)" % left)
