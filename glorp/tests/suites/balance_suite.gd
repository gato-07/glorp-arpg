extends RefCounted
## Legendarios, ritmo por zona, dureza y velocidad de proyectiles.

const SimScript := preload("res://tests/tools/balance_sim.gd")
const PROJECTILE: PackedScene = preload("res://src/entities/projectile.tscn")


func run(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 4242)
	_odds(check)
	_pity(gs, check)
	_uniques(check)
	_economy(check)
	_early_unique(gs, check)
	_pacing(gs, check)
	_mastery(gs, check)
	_speeds(check)
	await _flight(tree, gs, check)
	await _world(tree, gs, check)
	gs.call("start_new_run", 777)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _odds(check: Callable) -> void:
	for source: String in LegendaryOdds.CHANCE:
		var ok: bool = true
		for t: int in range(2, 10):
			ok = ok and LegendaryOdds.base_chance(source, t) > LegendaryOdds.base_chance(source, t - 1)
		check.call(ok, "%s: más únicos cuanto más lejos" % source)
		check.call(LegendaryOdds.base_chance(source, 1) <= 0.02, "%s: casi nada en la zona 1" % source)
		check.call(LegendaryOdds.base_chance(source, 0) == LegendaryOdds.base_chance(source, 1) and LegendaryOdds.base_chance(source, 99) == LegendaryOdds.base_chance(source, 9), "%s: tier fuera de rango" % source)


func _pity(gs: Node, check: Callable) -> void:
	LegendaryOdds.pity = 0.0
	var fresh: float = LegendaryOdds.chance("boss", 3)
	LegendaryOdds.pity = 1.0
	check.call(LegendaryOdds.chance("boss", 3) > fresh * 2.5, "La mala suerte sube la probabilidad")
	LegendaryOdds.pity = LegendaryOdds.PITY_GUARANTEE
	check.call(LegendaryOdds.roll("champion", 2, _rng(1)) and LegendaryOdds.pity == 0.0, "Tras mucha mala suerte cae seguro y se reinicia")
	LegendaryOdds.pity = LegendaryOdds.PITY_GUARANTEE
	check.call(LegendaryOdds.chance("normal", 6) < 0.02 and LegendaryOdds.chance("dispenser", 6) < 0.06, "Ni un bicho cualquiera ni el dispensador cobran la garantía")
	LegendaryOdds.pity = LegendaryOdds.PITY_GUARANTEE
	check.call(LegendaryOdds.chance("champion", 1) < 0.02, "La garantía no se cobra en la zona 1")
	var rng: RandomNumberGenerator = _rng(5)
	var worst: int = 0
	var since: int = 0
	LegendaryOdds.pity = 0.0
	for i: int in range(6000):
		since = 0 if LegendaryOdds.roll("champion", 4, rng) else since + 1
		worst = maxi(worst, since)
	check.call(worst <= ceili(LegendaryOdds.PITY_GUARANTEE / LegendaryOdds.base_chance("champion", 4)) + 1, "Racha mala acotada (%d campeones)" % worst)

	LegendaryOdds.pity = 0.75
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.call("to_dict")))
	gs.call("start_new_run", 1)
	check.call(LegendaryOdds.pity == 0.0, "Partida nueva sin mala suerte heredada")
	gs.call("load_dict", saved)
	check.call(is_equal_approx(LegendaryOdds.pity, 0.75), "La mala suerte se guarda")
	for bad: Variant in [null, "x", -3.0]:
		saved["legend_pity"] = bad
		gs.call("load_dict", saved)
		check.call(LegendaryOdds.pity == 0.0, "Valor %s tolerado" % str(bad))
	saved.erase("legend_pity")
	gs.call("load_dict", saved)
	check.call(LegendaryOdds.pity == 0.0, "Partida antigua sin el campo")
	gs.call("start_new_run", 4242)


func _uniques(check: Callable) -> void:
	var tiers: Dictionary = {}
	var by_name: Dictionary = {}
	for t: Dictionary in ItemDatabase.get_unique_templates():
		tiers[int(t["min_tier"])] = int(tiers.get(int(t["min_tier"]), 0)) + 1
		by_name[t["display_name"]] = int(t["min_tier"])
	for id: String in ItemDatabase.UNIQUE_MIN_TIER:
		check.call(ItemDatabase.get_unique_templates().any(func(t: Dictionary) -> bool: return t["base_id"] == id), "min_tier de %s apunta a un único" % id)
	check.call(int(tiers.get(1, 0)) >= 8, "Hay variedad de únicos desde el principio (%d)" % int(tiers.get(1, 0)))
	var rng: RandomNumberGenerator = _rng(3)
	for tier: int in [1, 2, 3, 6]:
		var ok: bool = true
		var top: int = 0
		for i: int in range(400):
			var need: int = by_name[LootGenerator.generate_item(5, GameEnums.ItemRarity.UNIQUE, rng, {}, tier).display_name]
			ok = ok and need <= tier
			top = maxi(top, need)
		check.call(ok and top == mini(tier, 4), "Tier %d: solo únicos permitidos" % tier)
	for id: String in ["claws_1h", "greatsword_2h", "tower_shield", "hourglass_relic"]:
		var low: ItemInstance = LootGenerator.create_instance(id, GameEnums.ItemRarity.UNIQUE, 2)
		var high: ItemInstance = LootGenerator.create_instance(id, GameEnums.ItemRarity.UNIQUE, 14)
		var a: Dictionary = low.affixes[0].bonuses.to_dict()
		var b: Dictionary = high.affixes[0].bonuses.to_dict()
		var grows: bool = a.size() == b.size()
		for k: String in a:
			grows = grows and float(b[k]) >= float(a[k])
		check.call(grows and b != a, "%s crece con el nivel de objeto" % low.display_name)


# Botín bruto de una zona grande: 90 normales, 7 campeones, 6 cofres y el jefe.
func _economy(check: Callable) -> void:
	var rng: RandomNumberGenerator = _rng(11)
	var with_unique: Array[int] = [0, 0]
	var gear: float = 0.0
	var rares: float = 0.0
	var shards: float = 0.0
	const RUNS: int = 60
	for t: int in range(2):
		for i: int in range(RUNS):
			LegendaryOdds.pity = 0.0
			var found: bool = false
			for spec: Array in [["normal", 90], ["champion", 7], ["chest", 6], ["boss", 1]]:
				for k: int in range(int(spec[1])):
					var had: bool = false
					for it: ItemInstance in LootGenerator.roll_enemy_drops(spec[0], 4, rng, {}, 1 if t == 0 else 6):
						found = found or it.rarity == GameEnums.ItemRarity.UNIQUE
						if it.base_data.id == "glorp_shard":
							had = true
							shards += float(it.quantity) / RUNS / 2.0
						elif it.is_equippable():
							gear += 1.0 / RUNS / 2.0
							rares += float(it.rarity == GameEnums.ItemRarity.RARE) / RUNS / 2.0
					shards += float(LootGenerator.roll_world_shards(spec[0], had, rng)) / RUNS / 2.0
			with_unique[t] += int(found)
	check.call(with_unique[0] <= RUNS / 8, "Zona 1 limpia: único en %d de %d" % [with_unique[0], RUNS])
	check.call(with_unique[1] >= RUNS / 2, "Zona 6 limpia: único en %d de %d" % [with_unique[1], RUNS])
	check.call(gear > 9.0 and gear < 14.0, "Una docena de piezas por zona (%.1f)" % gear)
	check.call(rares > 2.5 and rares < 5.5, "Unos pocos raros por zona (%.1f)" % rares)
	check.call(shards > 60.0 and shards < 105.0, "Esquirlas por zona (%.0f)" % shards)
	LegendaryOdds.pity = 0.0


func _early_unique(gs: Node, check: Callable) -> void:
	var sim: RefCounted = SimScript.new(gs)
	var jumps: Array[float] = []
	for build: String in SimScript.BUILDS:
		for s: int in range(4):
			var h: RefCounted = sim.call("hero_at", build, 4, _rng(s))
			var base: float = h.power()
			var slots: Dictionary = h.eq.slots.duplicate()
			for t: Dictionary in ItemDatabase.get_unique_templates():
				if int(t["min_tier"]) > 1:
					continue
				h.try_item(LootGenerator.create_instance(t["base_id"], GameEnums.ItemRarity.UNIQUE, 4))
				jumps.append(h.power() / base)
				h.eq.slots = slots.duplicate()
				h.refresh()
	jumps.sort()
	check.call(jumps[int(jumps.size() * 0.9)] <= 1.25, "Un único temprano no dispara el poder (p90 x%.2f)" % jumps[int(jumps.size() * 0.9)])
	check.call(jumps[-1] <= 1.45, "Ni en el peor caso (x%.2f)" % jumps[-1])


func _pacing(gs: Node, check: Callable) -> void:
	var sim: RefCounted = SimScript.new(gs)
	var rows: Array[Dictionary] = sim.call("average", 9)
	var lo: float = INF
	var hi: float = 0.0
	for r: Dictionary in rows:
		var id: String = r["zone"]
		var z: Dictionary = ZoneRegistry.get_zone(id)
		var up: float = r["lvl_out"] - r["lvl_in"]
		check.call(up >= (0.2 if z["kind"] == "cave" else 0.3) and up <= 4.0, "%s sube %.1f niveles" % [id, up])
		check.call(r["lvl_in"] >= float(z["min_level"]) - 0.75, "%s: se llega con nivel (%.1f para %d)" % [id, r["lvl_in"], z["min_level"]])
		check.call(r["mid_ttk"] >= 0.4 and r["mid_ttk"] <= 2.0, "%s: un enemigo normal cae en %.2f s" % [id, r["mid_ttk"]])
		if z["boss"] == "":
			check.call(r["boss_ttk"] >= 9.0 and r["boss_ttk"] <= 34.0, "%s: el guardián aguanta %.1f s" % [id, r["boss_ttk"]])
			continue
		check.call(r["boss_ttk"] > r["mid_ttk"] * 12.0, "%s: el jefe es un pico" % id)
		lo = minf(lo, r["boss_ttk"])
		hi = maxf(hi, r["boss_ttk"])
	check.call(rows.size() == ZoneRegistry.ZONES.size() - 1 and hi / lo < 3.5 and lo >= 28.0 and hi <= 115.0, "Jefes de unos 35 a unos 105 s (%.1f a %.1f s)" % [lo, hi])
	var prev: int = 0
	for z: Dictionary in ZoneRegistry.ZONES:
		var id: String = z["id"]
		if int(z["tier"]) == 0:
			continue
		var lvl: int = ZoneRegistry.level_for(id, 1)
		if z["kind"] == "cave":
			check.call(lvl > ZoneRegistry.level_for(ZoneRegistry.above(id), 1), "%s: más dura que lo que tiene encima" % id)
		else:
			check.call(lvl > prev, "Nivel mínimo creciente en %s" % id)
			prev = lvl
		var open_end: bool = id.begins_with("endless_archive")
		check.call(ZoneRegistry.level_for(id, 40) == (40 if open_end else int(z["min_level"]) + ZoneRegistry.LEVEL_ROOM), "%s: techo de nivel (la última, sin techo)" % id)
	check.call(rows[-1]["lvl_out"] >= 20.0 and rows[-1]["lvl_out"] <= 25.0, "Una vuelta entera acaba a nivel %.1f" % rows[-1]["lvl_out"])
	gs.call("start_new_run", 4242)


func _mastery(gs: Node, check: Callable) -> void:
	gs.get("skill_tree").unspent_skill_points = 60
	var mastered: bool = false
	for id: String in SkillTreeDatabase.get_active_nodes().map(func(n: SkillNodeDefinition) -> String: return n.id):
		while bool((gs.call("invest_skill_point", id) as Dictionary)["ok"]):
			pass
		mastered = mastered or bool(gs.call("is_mastered", id))
		if mastered:
			break
	check.call(mastered, "Se llega a rango máximo con su sonido")
	gs.call("start_new_run", 4242)


func _speeds(check: Callable) -> void:
	var gun_speed: Dictionary = {} # las balas vuelan a la velocidad de su arma
	for gun: Dictionary in ProjectileTuning.FIREARMS.values():
		gun_speed[gun["sprite"]] = float(gun["speed"])
	for id: String in ProjectileTuning.PLAYER_MULT:
		check.call(ProjectileTuning.tuned_speed(float(gun_speed.get(id, 220.0)), true, id, 1, 210.0) > 210.0 * 1.2, "%s adelanta a un jugador rápido" % id)
	for raw: float in [92.0, 112.0, 158.0]:
		var t1: float = ProjectileTuning.tuned_speed(raw, false, "proj_void", 1, 115.0)
		var t6: float = ProjectileTuning.tuned_speed(raw, false, "proj_void", 6, 115.0)
		check.call(t6 > t1 and t6 < t1 * 1.45, "Enemigo %d: algo más rápido al final" % int(raw))
		check.call(120.0 / t1 > 0.65, "Enemigo %d: %.2f s para reaccionar en la zona 1" % [int(raw), 120.0 / t1])
		check.call(ProjectileTuning.tuned_speed(raw, false, "proj_void", 6, 210.0) <= ProjectileTuning.ENEMY_MAX, "Enemigo %d: velocidad acotada" % int(raw))
	check.call(ProjectileTuning.tuned_speed(112.0, false, "proj_void", 4, 160.0) > 160.0, "Un jugador medio no deja atrás al acólito")


func _shoot(tree: SceneTree, dir: Vector2, speed: float, sprite: String, life: float) -> Projectile:
	var p: Projectile = PROJECTILE.instantiate()
	tree.root.add_child(p)
	p.setup(Vector2(4000.0, 4000.0), dir, speed, 5.0, GameEnums.DamageType.PHYSICAL, true, sprite, life)
	return p


class Wall:
	extends RefCounted
	var x: float = 0.0

	func is_walkable_world(p: Vector2) -> bool:
		return p.x < x or p.x > x + 16.0


class Dummy:
	extends CharacterBody2D
	var hits: int = 0

	func take_damage(_a: float, _t: int, _c: bool, _s: int = 0) -> float:
		hits += 1
		return 0.0


func _flight(tree: SceneTree, gs: Node, check: Callable) -> void:
	gs.set("current_zone_id", "overworld")
	for spec: Array in [["proj_shuriken", 260.0, 0.95], ["proj_magma", 235.0, 0.48], ["proj_void", 245.0, 0.95]]:
		var p: Projectile = _shoot(tree, Vector2.RIGHT, spec[1], spec[0], spec[2])
		p.set_physics_process(false)
		var last: float = 0.0
		while not p.is_queued_for_deletion():
			last = p.global_position.x - 4000.0
			p._physics_process(1.0 / 60.0)
		var want: float = float(spec[1]) * float(spec[2])
		check.call(absf(last - want) < 14.0, "%s conserva su alcance (%.0f de %.0f)" % [spec[0], last, want])
		p.free()

	# A 2400 px/s da pasos de 40 px: más que un muro o un enemigo.
	var wall := Wall.new()
	wall.x = 4060.0
	var fast: Projectile = _shoot(tree, Vector2.RIGHT, 2400.0, "proj_arcane", 1.0)
	fast.world_zone = wall
	fast.set_physics_process(false)
	for i: int in range(4):
		if not fast.is_queued_for_deletion():
			fast._physics_process(1.0 / 60.0)
	check.call(fast.is_queued_for_deletion() and fast.global_position.x < 4078.0, "No atraviesa muros")

	var foe := Dummy.new()
	foe.collision_layer = 4
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 6.5
	foe.add_child(shape)
	foe.add_to_group("enemies")
	tree.root.add_child(foe)
	foe.global_position = Vector2(4060.0, 4000.0)
	await tree.physics_frame
	await tree.physics_frame
	var bullet: Projectile = _shoot(tree, Vector2.RIGHT, 2400.0, "proj_arcane", 1.0)
	for i: int in range(8):
		await tree.physics_frame
	check.call(foe.hits == 1 and not is_instance_valid(bullet), "No atraviesa enemigos (%d impactos)" % foe.hits)
	foe.hits = 0
	var pierce: Projectile = _shoot(tree, Vector2.RIGHT, 2400.0, "proj_void", 1.0)
	pierce._piercing = true
	for i: int in range(8):
		await tree.physics_frame
	check.call(foe.hits == 1, "Perforante: un solo impacto por enemigo (%d)" % foe.hits)
	if is_instance_valid(pierce):
		pierce.free()
	foe.free()

	var owner_node := Node2D.new()
	tree.root.add_child(owner_node)
	owner_node.global_position = Vector2(4000.0, 4000.0)
	var boom: Projectile = _shoot(tree, Vector2.RIGHT, 218.0, "proj_boomerang", 2.0)
	boom.configure_boomerang(owner_node, 0.36)
	boom.set_physics_process(false)
	var far: float = 0.0
	var ticks: int = 0
	while not boom.is_queued_for_deletion() and ticks < 400:
		boom._physics_process(1.0 / 60.0)
		far = maxf(far, boom.global_position.x - 4000.0)
		ticks += 1
	var home: float = boom.global_position.distance_to(owner_node.global_position + Vector2(0.0, -6.0))
	check.call(home <= 18.0 and ticks < 110, "El bumerán vuelve a la mano (%.0f px, %d ticks)" % [home, ticks])
	check.call(far > 74.0 and far < 110.0, "El bumerán conserva el alcance (%.0f px)" % far)
	boom.free()
	owner_node.free()
	await tree.process_frame


func _world(tree: SceneTree, gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 4242)
	var w: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(w)
	await tree.process_frame
	w.call("load_zone", "ashen_foundry", "from_hub")
	await tree.process_frame
	var foe: Node = w.call("spawn_enemy", "spore_crawler", (w.call("get_player") as Node2D).global_position + Vector2(300.0, 0.0), 5)
	var raw: Node = (load("res://src/entities/enemy.tscn") as PackedScene).instantiate()
	raw.call("setup", "spore_crawler", 5, false)
	check.call(is_equal_approx(foe.get("max_hp"), roundf(float(raw.get("max_hp")) * ZoneDifficulty.hp_mult(ZoneRegistry.step_of("ashen_foundry"), false))) and foe.get("hp") == foe.get("max_hp"), "Enemigos con la dureza de su zona")
	raw.free()
	var boss: Node = tree.get_first_node_in_group("boss")
	check.call(boss != null and float(boss.get("hp")) == float(boss.get("max_hp")) and float(boss.get("max_hp")) > 4000.0, "Jefe con la dureza de su zona")
	gs.set("current_shield", 0.0)
	gs.call("full_heal")
	var there: float = gs.call("damage_player", 20.0, GameEnums.DamageType.PHYSICAL)
	gs.set("current_zone_id", "hub")
	var here: float = gs.call("damage_player", 20.0, GameEnums.DamageType.PHYSICAL)
	check.call(is_equal_approx(there / here, ZoneDifficulty.damage_mult(ZoneRegistry.step_of("ashen_foundry"))), "El daño recibido sube con la zona")
	w.free()
	await tree.process_frame
