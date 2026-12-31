extends RefCounted
## Reglas del equilibrio: dureza sin escalones de zona a zona, de quién salen los raros y cuánta
## experiencia se lleva quien va sobrado.

const RARE: int = GameEnums.ItemRarity.RARE
const UNIQUE: int = GameEnums.ItemRarity.UNIQUE
const SimScript := preload("res://tests/tools/balance_sim.gd")

var _check: Callable
var _gs: Node


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_gs = tree.root.get_node("GameState")
	_gs.call("start_new_run", 4242)
	_curve()
	_steps()
	_late()
	_guardians()
	_sources()
	_over_level()
	_journey()
	_gs.call("start_new_run", 777)


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Equilibrio: " + msg)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## Cada paso sube, y ninguno da un salto: el mayor escalón, menos del doble que sus vecinos.
func _curve() -> void:
	for pair: Array in [["vida", ZoneDifficulty.ENEMY_HP, 1.40], ["vida de jefe", ZoneDifficulty.BOSS_HP, 1.20], ["daño", ZoneDifficulty.DAMAGE, 1.10]]:
		var t: Array[float] = pair[1]
		var ok: bool = t.size() == 24
		for i: int in range(1, t.size()):
			ok = ok and t[i] > t[i - 1] and t[i] / t[i - 1] <= float(pair[2])
			if i >= 2:
				ok = ok and (t[i] - t[i - 1]) < (t[i - 1] - t[i - 2]) * 2.0
		_ok(ok, "la %s sube en cada paso y sin saltos" % pair[0])
	_ok(ZoneDifficulty.hp_mult(0, false) == 1.0 and ZoneDifficulty.damage_mult(0) == 1.0, "en el Bastión no hay dureza")
	_ok(ZoneDifficulty.damage_mult(99) == ZoneDifficulty.DAMAGE[-1], "fuera de la tabla, el último valor")


## La última zona no tiene techo de nivel: la vida sigue al equipo cuando se acaban los pasos.
func _late() -> void:
	_ok(ZoneDifficulty.late_hp(1) == 1.0 and ZoneDifficulty.late_hp(24) == 1.0 and ZoneDifficulty.late_hp(25) > 1.0, "hasta el último paso no hay vida de más")
	var sim: RefCounted = SimScript.new(_gs)
	var ttk: Array[float] = []
	for level: int in [24, 29, 35]:
		var dps: float = 0.0
		for i: int in range(6):
			dps += float(sim.call("hero_at", "fuerza", level, _rng(900 + i)).dps) / 6.0
		ttk.append((35.0 + 13.0 * level) * ZoneDifficulty.hp_mult(24, false) * ZoneDifficulty.late_hp(level) / dps)
	print("  vida tardía, TTK a 24/29/35: ", ttk)
	_ok(ttk[1] > ttk[0] * 0.85 and ttk[1] < ttk[0] * 1.2 and ttk[2] > ttk[0] * 0.8 and ttk[2] < ttk[0] * 1.25, "pasado el nivel 24 la última zona aprieta lo mismo (%s)" % str(ttk))


## La dureza sale solo de la zona: igual para anfitrión e invitados, vaya cada uno al nivel que vaya.
func _steps() -> void:
	var top: int = 0
	for z: Dictionary in ZoneRegistry.ZONES:
		var step: int = ZoneRegistry.step_of(z["id"])
		top = maxi(top, step)
		_ok(step == (0 if z["kind"] == "hub" else int(z["min_level"])), "%s: paso %d" % [z["id"], step])
		if z["kind"] == "cave":
			_ok(ZoneDifficulty.hp_mult(step, false) > ZoneDifficulty.hp_mult(ZoneRegistry.step_of(ZoneRegistry.above(z["id"])), false), "%s: más dura que la planta de encima" % z["id"])
	_ok(top == ZoneDifficulty.ENEMY_HP.size() and ZoneRegistry.step_of("no_existe") == 0, "hay un valor para cada paso")
	var route: Array[Dictionary] = ZoneRegistry.route()
	for i: int in range(2, route.size()):
		var a: int = ZoneRegistry.step_of(route[i - 1]["id"])
		var b: int = ZoneRegistry.step_of(route[i]["id"])
		_ok(ZoneDifficulty.hp_mult(b, false) > ZoneDifficulty.hp_mult(a, false) and ZoneDifficulty.damage_mult(b) > ZoneDifficulty.damage_mult(a), "%s: más dura que la zona de antes" % route[i]["id"])
	_gs.call("recompute_stats")
	for id: String in ["ashen_foundry", "ashfrost_pass", "ashen_foundry_cave2", "dungeon_boss"]:
		_gs.set("current_zone_id", id)
		_gs.set("current_shield", 0.0)
		_gs.call("full_heal")
		var step: int = ZoneRegistry.step_of(id)
		var got: float = _gs.call("damage_player", ZoneDifficulty.boss_raw(1.0, 6, step), GameEnums.DamageType.PHYSICAL)
		var want: float = StatCalculator.calculate_incoming_damage(ZoneDifficulty.boss_hit(1.0, 6), GameEnums.DamageType.PHYSICAL, _gs.get("computed_stats"))
		_ok(absf(got - want) < 0.01, "%s: el golpe de jefe llega medido en vida de personaje" % id)
	_gs.set("current_zone_id", "hub")


func _guardians() -> void:
	var life: Dictionary = {}
	for type: String in ["spore_crawler", "void_acolyte", "coil_drone", "volt_leech", "bone_sentinel", "glass_scarab", "amber_wasp", "ink_tome"]:
		var e := Enemy.new()
		e.setup(type, 8, true)
		var champion: float = e.max_hp
		var blow: float = e.attack_damage
		e.make_guardian({"name": "x", "move": "fan"})
		_ok(e.max_hp > champion * 4.0 and e.attack_damage > blow and e.hp == e.max_hp, "%s: el guardián aguanta mucho más que un campeón" % type)
		life[e.max_hp] = true
		e.free()
	_ok(life.size() == 1, "todos los guardianes de un nivel aguantan lo mismo")


# Una zona principal: 95 enemigos, 7 campeones, 7 cofres y el jefe.
func _sources() -> void:
	const RUNS: int = 300
	var rng: RandomNumberGenerator = _rng(31)
	var rares: Dictionary = {}
	var gear: Dictionary = {}
	for i: int in range(RUNS):
		for spec: Array in [["normal", 95], ["champion", 7], ["chest", 7], ["boss", 1]]:
			for k: int in range(int(spec[1])):
				var best: int = 0
				for it: ItemInstance in LootGenerator.roll_enemy_drops(spec[0], 6, rng, {}, 3):
					if it.is_equippable():
						gear[spec[0]] = float(gear.get(spec[0], 0.0)) + 1.0 / RUNS
						rares[spec[0]] = float(rares.get(spec[0], 0.0)) + float(it.rarity == RARE) / RUNS
						best = maxi(best, it.rarity)
				if spec[0] == "boss" and best < RARE:
					_ok(false, "un jefe sin raro ni único")
	LegendaryOdds.pity = 0.0
	var total: float = rares["normal"] + rares["champion"] + rares["chest"] + rares["boss"]
	var elite: float = rares["champion"] + rares["boss"]
	var all_gear: float = gear["normal"] + gear["champion"] + gear["chest"] + gear["boss"]
	_ok(total >= 2.6 and total <= 4.2, "de 3 a 4 raros por zona (%.1f)" % total)
	_ok(elite / total >= 0.80, "al menos el 80 %% de campeones y jefe (%.0f %%)" % (100.0 * elite / total))
	_ok(rares["normal"] / gear["normal"] < 0.06 and rares["normal"] < 0.25, "un enemigo común casi nunca da un raro (%.2f por zona)" % rares["normal"])
	_ok(rares["chest"] / gear["chest"] < 0.17, "ni un cofre (%.2f por zona)" % rares["chest"])
	_ok(all_gear >= 10.0 and all_gear - total >= 7.0, "y sigue habiendo de sobra para ir tirando (%.1f piezas)" % all_gear)
	for t: int in range(1, 10):
		_ok(LegendaryOdds.base_chance("normal", t) < LegendaryOdds.base_chance("champion", t) * 0.2 and LegendaryOdds.base_chance("dispenser", t) < LegendaryOdds.base_chance("champion", t), "zona %d: el legendario está en la élite" % t)
	for kind: String in LootGenerator.POI_RARE:
		_ok(PoiCatalog.KINDS.has(kind) and float(LootGenerator.POI_RARE[kind]) <= 0.5, "%s no es una mina de raros" % kind)
	for i: int in range(2000):
		var it: ItemInstance = BreakableField.roll_loot(8, 4, rng)["item"]
		if it != null and it.rarity >= RARE:
			_ok(false, "un rompible soltó algo raro")


func _over_level() -> void:
	_ok(ZoneDifficulty.catch_up(6, 6) == 1.0 and ZoneDifficulty.catch_up(6, 7) == 1.0 and ZoneDifficulty.catch_up(6, 8) == 1.0, "hasta dos niveles de más, experiencia entera")
	var ok: bool = true
	for over: int in range(3, 8):
		ok = ok and ZoneDifficulty.catch_up(6, 6 + over) < ZoneDifficulty.catch_up(6, 5 + over)
	_ok(ok and is_equal_approx(ZoneDifficulty.catch_up(6, 40), ZoneDifficulty.OVER_MIN), "después baja nivel a nivel hasta el %d %%" % roundi(ZoneDifficulty.OVER_MIN * 100.0))
	_ok(ZoneDifficulty.catch_up(9, 6) > 1.5 and ZoneDifficulty.catch_up(40, 1) == ZoneDifficulty.catch_up(6, 1), "ir por debajo sigue premiado, con tope")
	_gs.call("start_new_run", 4242)
	_gs.set("level", 9)
	_gs.set("xp", 0)
	_gs.set("xp_to_next", 100000)
	_gs.call("gain_foe_xp", 100, 3)
	_ok(int(_gs.get("xp")) < 40, "nivel 9 entre enemigos de nivel 3: casi nada (%d de 100)" % int(_gs.get("xp")))
	_gs.call("start_new_run", 4242)


## La partida simulada: cada zona del viaje aprieta más que la anterior (con margen para el azar).
func _journey() -> void:
	var rows: Array[Dictionary] = (SimScript.new(_gs) as RefCounted).call("average", 36)
	var prev: Dictionary = {}
	var boss: Dictionary = {}
	for r: Dictionary in rows:
		if ZoneRegistry.is_cave(r["zone"]):
			continue
		if not prev.is_empty():
			_ok(r["in_ttk"] > prev["in_ttk"] * 0.94 and r["in_ttk"] < prev["in_ttk"] * 1.35, "%s: un enemigo cae en %.2f s (antes %.2f)" % [r["zone"], r["in_ttk"], prev["in_ttk"]])
			_ok(r["in_hits"] < prev["in_hits"] * 1.06 and r["in_hits"] > prev["in_hits"] * 0.72, "%s: se aguantan %.1f golpes (antes %.1f)" % [r["zone"], r["in_hits"], prev["in_hits"]])
		prev = r
		if ZoneRegistry.get_zone(r["zone"])["boss"] != "":
			if not boss.is_empty():
				_ok(r["boss_ttk"] > boss["boss_ttk"] * 0.97 and r["boss_ttk"] / r["boss_hits"] > boss["boss_ttk"] / boss["boss_hits"], "%s: el jefe es más duro que el anterior (%.0f s, antes %.0f)" % [r["zone"], r["boss_ttk"], boss["boss_ttk"]])
			boss = r
	_ok(prev["in_ttk"] >= 1.5 and prev["in_ttk"] <= 2.1 and prev["in_hits"] >= 6.5 and prev["in_hits"] <= 11.0, "la última zona exige (%.2f s, %.1f golpes)" % [prev["in_ttk"], prev["in_hits"]])
