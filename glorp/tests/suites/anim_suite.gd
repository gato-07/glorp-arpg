extends RefCounted
## Arte animado del héroe y las criaturas, y su enlace con las entidades.

const SIZES: Dictionary = {
	"spore_crawler": Vector2i(34, 32), "void_acolyte": Vector2i(30, 34), "coil_drone": Vector2i(30, 28),
	"volt_leech": Vector2i(40, 34), "bone_sentinel": Vector2i(44, 42),
	"glass_scarab": Vector2i(42, 34), "amber_wasp": Vector2i(42, 36), "ink_tome": Vector2i(46, 40),
	"boss_matriarch": Vector2i(76, 58), "boss_colossus": Vector2i(88, 68), "boss_seraph": Vector2i(92, 66),
	"boss_archon": Vector2i(84, 66), "boss_eel": Vector2i(96, 70), "boss_bonewright": Vector2i(96, 74),
	"boss_scorpion": Vector2i(126, 92), "boss_queen": Vector2i(130, 110), "boss_librarian": Vector2i(124, 98),
}


func run(tree: SceneTree, check: Callable) -> void:
	_hero_options(check)
	_hero_frames(check)
	_creatures(check)
	_cave_looks(check)
	_biome_props_and_floors(check)
	await _in_world(tree, check)
	await _looks_in_world(tree, check)
	tree.root.get_node("GameState").call("start_new_run", 777)


func _hero_options(check: Callable) -> void:
	var ids: Array[String] = HeroArt.get_option_ids()
	check.call(ids.size() == 10, "Diez opciones de apariencia")
	var def: Dictionary = HeroArt.default_appearance()
	for id: String in ids:
		var n: int = HeroArt.option_count(id)
		check.call(n >= 7 and HeroArt.option_label(id) != "" and def.get(id) == 0, "Opción %s completa" % id)
		var names: Dictionary = {}
		for i: int in range(n):
			names[HeroArt.option_value_name(id, i)] = true
		check.call(names.size() == n and not names.has(""), "Opción %s: nombres únicos" % id)
	check.call(HeroArt.sanitize({}) == def, "Apariencia vacía = por defecto")
	var bad: Dictionary = HeroArt.sanitize({"skin": 999, "hair": -5, "eyes": 2.0, "cape": "x", "inventada": 3})
	var valid: bool = bad.size() == ids.size()
	for id: String in ids:
		valid = valid and bad.has(id) and int(bad[id]) >= 0 and int(bad[id]) < HeroArt.option_count(id)
	check.call(valid and bad["eyes"] == 2, "Sanea valores fuera de rango, de otro tipo y claves ajenas")
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 5
	b.seed = 5
	check.call(HeroArt.random_appearance(a) == HeroArt.random_appearance(b), "Azar reproducible con la misma semilla")


func _hero_frames(check: Callable) -> void:
	var def: Dictionary = HeroArt.default_appearance()
	var anims: Array[String] = HeroMotion.names()
	check.call(anims.slice(0, HeroMotion.ANIMS.size()) == HeroMotion.ANIMS, "Las animaciones de siempre van primero")
	for family: String in WeaponFamily.SPECS:
		for off_hand: bool in [false, true]:
			for act: String in WeaponFamily.gestures(family, off_hand and not family in ["heavy", "lance", "slam", "rifle", "blast", "staff"]):
				check.call(anims.has(act) and anims.has(act + "_run"), "%s tiene su gesto %s, parado y andando" % [family, act])
	for anim: String in anims:
		var frames: Array[Image] = HeroArt.build_frames(def, anim)
		var ok: bool = frames.size() == HeroMotion.poses(anim).size() and frames.size() >= 3
		for im: Image in frames:
			ok = ok and im.get_size() == Vector2i(HeroArt.W, HeroArt.H) and im.get_used_rect().get_area() > 80
		check.call(ok, "Héroe %s: frames completos" % anim)
	check.call(HeroArt.build_frames({"skin": 999}, "idle").size() == HeroMotion.poses("idle").size(), "build_frames tolera apariencias rotas")

	# Cada valor de cada opción cambia el dibujo (el pelo se ve solo sin casco)
	for id: String in HeroArt.get_option_ids():
		var seen: Dictionary = {}
		for i: int in range(HeroArt.option_count(id)):
			var look: Dictionary = def.duplicate()
			if id != "headgear":
				look["headgear"] = _bare_head()
			look[id] = i
			seen[HeroArt.build_frames(look, "idle")[0].get_data().hex_encode().md5_text()] = true
		check.call(seen.size() == HeroArt.option_count(id), "Opción %s: todos los valores se distinguen (%d)" % [id, seen.size()])

	for anim: String in HeroMotion.ANIMS:
		var last: int = HeroMotion.poses(anim).size() - 1
		check.call(HeroMotion.action_frame(anim, 0.0) == 0 and HeroMotion.action_frame(anim, 1.0) == last, "%s recorre todos sus frames" % anim)
	for act: String in HeroMotion.ACTIONS:
		var n: int = HeroMotion.poses(act + "_run").size()
		check.call(HeroMotion.run_frame(HeroMotion.poses(act).size() - 1, 7) == n - 1, "%s andando: índices en rango" % act)

	var one: Array[Texture2D] = PixelArtFactory.get_hero_frames({}, "walk")
	check.call(one[0] == PixelArtFactory.get_hero_frames(def, "walk")[0], "Misma apariencia, misma textura en caché")
	check.call(PixelArtFactory.get_shadow_frames(def, "walk")[0] != one[0], "La sombra tiene su propio dibujo")


func _bare_head() -> int:
	for i: int in range(HeroArt.option_count("headgear")):
		if HeroArt.option_value_name("headgear", i).to_lower().begins_with("sin") or HeroArt.option_value_name("headgear", i).to_lower().begins_with("ning"):
			return i
	return 1


func _creatures(check: Callable) -> void:
	for id: String in CreatureArt.SPRITES:
		var ok: bool = true
		var moving: bool = true
		var boss: bool = BossMotion.is_boss(id)
		var anims: Array[String] = CreatureArt.ANIMS.duplicate()
		if boss:
			anims = BossMotion.all_anims(id)
		elif id == "volt_leech":
			anims.append_array(["swim", "open"] as Array[String])
		elif id == "bone_sentinel":
			anims.append_array(["block", "open"] as Array[String])
		for anim: String in anims:
			var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(id, anim)
			ok = ok and frames.size() >= 2
			for tex: Texture2D in frames:
				ok = ok and Vector2i(tex.get_size()) == SIZES[id]
			if frames.size() >= 2:
				moving = moving and frames[0].get_image().get_data() != frames[1].get_image().get_data()
		check.call(ok, "%s: todas las animaciones, tamaño estable" % id)
		check.call(moving, "%s: los frames cambian" % id)
		if not boss:
			check.call(PixelArtFactory.get_animation_frames(id, "attack").size() == CreatureArt.ACTION_FRAMES, "%s: ataque completo" % id)
			continue
		var looks: Dictionary = {}
		var enough: bool = true
		for pattern: String in BossMotion.patterns(id):
			var seg: Array = BossMotion.segments(id, pattern)
			var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(id, pattern)
			enough = enough and frames.size() == int(seg[0]) + int(seg[1]) + int(seg[2]) and frames.size() >= 7 and int(seg[0]) >= 3
			looks[frames[int(seg[0]) - 1].get_image().get_data().hex_encode().md5_text()] = true
			enough = enough and PixelArtFactory.get_animation_frames(id, pattern + BossMotion.SUFFIX_P2)[0].get_image().get_data() != frames[0].get_image().get_data()
		check.call(enough, "%s: cada ataque tiene aviso, golpe y vuelta, en los dos aspectos" % id)
		check.call(looks.size() == BossMotion.patterns(id).size(), "%s: cada ataque se anuncia con una postura distinta" % id)
	check.call(CreatureArt.windup_frame(0.0) == 0 and CreatureArt.windup_frame(1.0) == CreatureArt.RELEASE_FRAME - 1, "La anticipación acaba justo antes del golpe")
	check.call(CreatureArt.release_frame(0.0) == CreatureArt.RELEASE_FRAME and CreatureArt.release_frame(1.0) == CreatureArt.ACTION_FRAMES - 1, "El golpe arranca en su frame")


## Enemigos con aspecto propio en su caverna: completos y distintos del normal.
func _cave_looks(check: Callable) -> void:
	for id: String in CaveFoeArt.SPRITES:
		var base: String = FoeLooks.base_of(id)
		var ok: bool = true
		var moving: bool = true
		for anim: String in CreatureArt.anims_of(base):
			var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(id, anim)
			var normal: Array[Texture2D] = PixelArtFactory.get_animation_frames(base, anim)
			ok = ok and frames.size() == normal.size()
			for i: int in range(frames.size()):
				ok = ok and Vector2i(frames[i].get_size()) == CaveFoeArt.SPRITES[id] and frames[i].get_image().get_data() != normal[i].get_image().get_data()
			moving = moving and frames[0].get_image().get_data() != frames[1].get_image().get_data()
		check.call(ok and CreatureArt.anims_of(id) == CreatureArt.anims_of(base), "%s: las mismas animaciones que %s, con otro dibujo" % [id, base])
		check.call(moving, "%s: los frames cambian" % id)
	for id: String in CaveFoeArt.SHOTS:
		check.call(PixelArtFactory.get_sprite(id + ("@ice" if id == "proj_frost" else "@ember")).get_image().get_used_rect().get_area() > 40, "%s: disparo dibujado" % id)


## Cada equipo deduce el aspecto de su zona; reglas, hitbox y animaciones no se enteran.
func _looks_in_world(tree: SceneTree, check: Callable) -> void:
	tree.root.get_node("GameState").call("start_new_run", 777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(world)
	for zone: String in ["ashen_foundry_cave", "ashen_foundry_cave2", "crystal_glacier_cave"]:
		world.load_zone(zone)
		world.get_player().set("_invuln_timer", 9999.0)
		var ok: bool = true
		var chief: Enemy = null
		for n: Node in tree.get_nodes_in_group("enemies"):
			var e: Enemy = n as Enemy
			if e == null or e.is_queued_for_deletion():
				continue
			ok = ok and e.look == FoeLooks.sprite_for(e.enemy_type, zone, e.is_guardian())
			if e.is_guardian():
				chief = e
		check.call(ok and chief != null and chief.look.ends_with("_chief"), "%s: todos con su aspecto y el guardián con el suyo" % zone)
		if chief == null:
			continue
		var twin: Enemy = world.spawn_puppet([9001, false, chief.enemy_type, chief.enemy_level, true, chief.max_hp, chief.hp, chief.global_position, WorldRoot.GUARDIAN]) as Enemy
		check.call(twin.look == chief.look and twin.get("_anim_names") == chief.get("_anim_names"), "%s: un invitado lo ve igual sin que viaje por la red" % zone)
		twin.queue_free()
		var before: int = _art_keys()
		world.spawn_foe_projectile(chief.global_position, Vector2.RIGHT, 100.0, 1.0, GameEnums.DamageType.DARK_MAGIC, "proj_void", 1.0)
		var shot: Projectile = world.get_effects_layer().get_child(-1) as Projectile
		check.call(shot.get("_sprite_id") == "proj_void" and (shot.get("_collision").shape as CircleShape2D).radius == 4.5 and not (shot.get("_look") as Array).is_empty(), "%s: el disparo cambia de dibujo, no de tamaño ni de vuelo" % zone)
		chief.take_damage(1.0e9, 0, false)
		var ghosts: Array = world.get_node("DeathFx").get("_ghosts")
		check.call(_art_keys() == before and ghosts.back().frames == PixelArtFactory.get_animation_frames(chief.look, "death"), "%s: cae con su propio dibujo, ya preparado" % zone)
		await _wait(tree, 0.05)
	world.load_zone("overworld")
	await _wait(tree, 0.05)
	check.call(tree.get_nodes_in_group("enemies").all(func(n: Node) -> bool: return n.is_queued_for_deletion() or not n is Enemy or (n as Enemy).look == FoeLooks.sprite_for((n as Enemy).enemy_type, "overworld")), "En otra zona, cada uno con el aspecto de allí")
	tree.root.remove_child(world)
	world.queue_free()
	await tree.process_frame


func _biome_props_and_floors(check: Callable) -> void:
	var new_ids: Array[String] = [
		"prop_frost_brazier", "prop_ice_ember", "prop_frozen_chimney", "prop_frost_girder",
		"prop_ash_cairn", "prop_basalt_shard", "decal_ash_drift",
		"prop_rail_cart", "prop_dead_signal", "prop_twisted_rail", "prop_rail_buffer",
		"prop_sunken_gear", "prop_bone_pile", "decal_rail_ties",
		"prop_stalagmite", "prop_cave_shroom", "prop_cave_crystal",
		"prop_cave_roots", "prop_cave_bones", "prop_cave_torch",
		"cave_mouth_overworld", "cave_mouth_ashen_foundry", "cave_mouth_crystal_glacier",
		"cave_mouth_volt_marsh", "cave_mouth_bone_clockwork", "cave_mouth_dungeon_boss",
		"cave_exit", "cave_down",
	]
	for id: String in new_ids:
		var spr: Texture2D = PixelArtFactory.get_sprite(id)
		var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(id, "idle")
		var used: Rect2i = spr.get_image().get_used_rect() if spr != null else Rect2i()
		var expected: int = int(BiomeArt.FRAMES[id])
		var anim_ok: bool = frames.size() == expected and (expected <= 1 or frames[0].get_image().get_data() != frames[expected / 2].get_image().get_data())
		check.call(spr != null and used.get_area() > 60 and anim_ok, "BiomeArt '%s': sprite no vacío y %d frames" % [id, expected])

	# Suelos nuevos y variantes subterráneas distintas de su superficie
	var floor_hashes: Dictionary = {}
	for zt: int in [
		GameEnums.ZoneType.OVERWORLD, GameEnums.ZoneType.ASHEN_FOUNDRY, GameEnums.ZoneType.CRYSTAL_GLACIER,
		GameEnums.ZoneType.VOLT_MARSH, GameEnums.ZoneType.BONE_CLOCKWORK, GameEnums.ZoneType.DUNGEON_BOSS,
		GameEnums.ZoneType.ASHFROST_PASS, GameEnums.ZoneType.DROWNED_RAILS,
	]:
		var surf := _mini_zone("surf_%d" % zt, zt, false)
		var img_s: Image = FloorPainter.paint(surf)
		var hs: String = img_s.get_data().hex_encode().md5_text()
		floor_hashes[hs] = true
		if zt != GameEnums.ZoneType.ASHFROST_PASS and zt != GameEnums.ZoneType.DROWNED_RAILS:
			var cave := _mini_zone("cave_%d" % zt, zt, true)
			var img_c: Image = FloorPainter.paint(cave)
			var hc: String = img_c.get_data().hex_encode().md5_text()
			check.call(hc != hs, "Suelo de caverna (%d) distinto de su superficie" % zt)
			floor_hashes[hc] = true
	check.call(floor_hashes.size() == 14, "Los 8 biomas y las 6 cavernas generan 14 suelos distintos (%d)" % floor_hashes.size())


func _mini_zone(zid: String, ztype: int, underground: bool) -> ZoneData:
	var z := ZoneData.new()
	z.id = zid
	z.zone_type = ztype
	z.underground = underground
	z.zone_seed = 42
	z.init_buffers(12, 10, ZoneData.TileType.WALL)
	for y: int in range(2, 8):
		for x: int in range(2, 10):
			z.set_tile(x, y, ZoneData.TileType.FLOOR)
	for x: int in range(2, 10):
		z.set_tile(x, 5, ZoneData.TileType.PATH)
	z.set_tile(5, 4, ZoneData.TileType.ACCENT)
	z.set_tile(6, 4, ZoneData.TileType.ACCENT)
	z.set_tile(8, 6, ZoneData.TileType.GAP)
	z.set_tile(9, 6, ZoneData.TileType.GAP)
	return z


func _wait(tree: SceneTree, seconds: float) -> void:
	for i: int in range(int(ceil(seconds * 60.0))):
		await tree.physics_frame


func _in_world(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)
	var world: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(world)
	var pl: Node2D = world.call("get_player")
	world.call("load_zone", "overworld", "default")
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	await _wait(tree, 0.1)
	check.call(pl.get("_shown_anim") == "idle", "Quieto: reposo")

	# Tajos alternos y golpe
	var seen: Array[String] = []
	for i: int in range(2):
		pl.call("cancel_attack") # el golpe anterior aún no ha llegado al contacto
		pl.set("_cooldowns", [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float])
		pl.call("_try_cast_primary")
		await _wait(tree, 0.05)
		seen.append(str(pl.get("_shown_anim")))
	var style: int = int(gs.get("equipment").get_weapon_summary().get("attack_style", 0))
	check.call(style != GameEnums.WeaponAttackStyle.SWING or (seen.has("attack") and seen.has("attack_up")), "Los tajos alternan bajada y subida")
	await _wait(tree, 0.4)
	pl.set("_invuln_timer", 0.0)
	pl.call("receive_damage", 1.0, 0)
	await _wait(tree, 0.04)
	check.call(pl.get("_shown_anim") == "hurt", "Recibir daño: gesto de dolor")
	await _wait(tree, 0.4)
	check.call(pl.get("_shown_anim") == "idle", "Tras el golpe vuelve al reposo")

	# Aviso del acólito: dispara al agotarse, ni antes ni después
	pl.set("_invuln_timer", 9999.0)
	var acolyte: Node2D = world.call("spawn_enemy", "void_acolyte", pl.global_position + Vector2(95.0, 0.0), 1, false)
	acolyte.set("_attack_timer", 0.0)
	await _wait(tree, 0.04)
	check.call(float(acolyte.get("_windup_timer")) > 0.2 and is_equal_approx(float(acolyte.get("_windup_total")), 0.30), "El acólito avisa 0,30 s")
	check.call(float(acolyte.get("_action_anim_timer")) == 0.0, "No suelta el gesto antes de tiempo")
	await _wait(tree, 0.32)
	check.call(float(acolyte.get("_action_anim_timer")) > 0.0, "Dispara y suelta el gesto a la vez")

	# Jugar no fabrica texturas del héroe ni de criaturas
	for ty: String in ["spore_crawler", "coil_drone"]:
		world.call("spawn_enemy", ty, pl.global_position + Vector2(60.0, 0.0), 1, false)
	await _wait(tree, 0.1)
	var before: int = _art_keys()
	await _wait(tree, 1.5)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.call("take_damage", 1e6, 0, false)
	await _wait(tree, 0.2)
	check.call(_art_keys() == before, "Sin texturas de personajes nuevas en pleno combate")

	# Un solo cuerpo de jefe aunque dos nodos anuncien su muerte
	var fx: Node = world.get_node("DeathFx")
	fx.call("clear")
	fx.call("spawn_boss", Vector2(300, 200), "boss_archon", Color.WHITE)
	fx.call("spawn_boss", Vector2(300, 200), "boss_archon", Color.WHITE)
	check.call((fx.get("_ghosts") as Array).size() == 1, "Un solo cuerpo de jefe")
	fx.call("clear")

	# Muerte: se ve la caída, sin control ni más daño, y resurge entero en el lobby
	pl.set("_invuln_timer", 0.0)
	for i: int in range(12):
		if float(pl.get("_death_timer")) > 0.0:
			break
		pl.set("_invuln_timer", 0.0)
		pl.call("receive_damage", 1e7, 0)
	await _wait(tree, 0.3)
	check.call(pl.get("_shown_anim") == "death" and str(world.get("current_zone").id) == "overworld", "Morir reproduce la caída antes de cambiar de zona")
	check.call(bool(pl.call("is_stealthed")), "Los enemigos dejan en paz a quien ha caído")
	await _wait(tree, 1.3)
	check.call(str(world.get("current_zone").id) == "hub", "Resurge en el lobby")
	check.call(is_equal_approx(float(gs.get("current_hp")), float(gs.get("computed_stats").max_hp)), "Resurge con la vida llena")
	check.call(pl.get("_shown_anim") != "death" and not bool(pl.get("_respawning")), "Recupera el control")

	tree.root.remove_child(world)
	world.queue_free()
	await tree.process_frame


func _art_keys() -> int:
	var n: int = 0
	for key: Variant in PixelArtFactory._cache.keys():
		var k: String = str(key)
		if k.contains("hero") or k.contains("shadow"):
			n += 1
			continue
		for id: String in CreatureArt.SPRITES:
			if k.contains(id):
				n += 1
				break
	return n
