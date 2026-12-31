extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== GLORP ARPG Headless Test Suite ===")
	# Filtro opcional para paralelizar: `-- core`, `-- audio_suite`, `-- ui_suite`...
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or only.has("core"):
		_test_stat_calculator()
		_test_skill_trees()
		_test_sound_manager()
		_test_inventory()
		_test_equipment_1h_2h()
		_test_weapon_styles_and_bizarre_loot()
		_test_loot_affinity_bias()
		_test_zone_generator_bfs_5_zones()
		_test_pixel_art_animations_and_icons()
		await _test_integration_smoke()
	await _run_suites(only)
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		quit(1)
	else:
		quit(0)


# Cada archivo de tests/suites/*.gd define: func run(tree: SceneTree, check: Callable) -> void
func _run_suites(only: PackedStringArray) -> void:
	var files: PackedStringArray = DirAccess.get_files_at("res://tests/suites")
	for f: String in files:
		if not f.ends_with(".gd") or not (only.is_empty() or only.has(f.get_basename())):
			continue
		print("-- Suite %s --" % f)
		var scr: GDScript = load("res://tests/suites/" + f) as GDScript
		if scr == null or not scr.can_instantiate():
			_assert(false, "Suite %s compila" % f)
			continue
		var suite: RefCounted = scr.new() as RefCounted
		await suite.call("run", self, _assert)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] " + msg)


func _assert_approx(a: float, b: float, tol: float, msg: String) -> void:
	_assert(absf(a - b) <= tol, "%s (got %.4f, expected %.4f)" % [msg, a, b])


func _test_stat_calculator() -> void:
	print("-- Testing StatCalculator (Classless + Skill Bonuses) --")
	var base: StatBlock = StatCalculator.get_base_attributes()
	_assert(base.strength == 6 and base.white_magic == 5 and base.dark_magic == 5 and base.bizarre_tech == 5, "Classless base attributes are balanced")

	var allocated := StatBlock.new()
	allocated.strength = 5
	allocated.white_magic = 10
	allocated.dark_magic = 10
	allocated.bizarre_tech = 10

	var skill_bonus := StatBlock.new()
	skill_bonus.intelligence = 4
	skill_bonus.flat_hp = 40.0
	skill_bonus.flat_mana = 50.0

	var equip_bonus := StatBlock.new()
	equip_bonus.flat_hp = 50.0
	equip_bonus.res_dark = 2.0
	equip_bonus.res_tech = 2.0
	equip_bonus.res_white = 2.0
	equip_bonus.res_physical = 2.0

	var w_summary_1h: Dictionary = {
		"min_damage": 10.0,
		"max_damage": 14.0,
		"attack_speed": 1.2,
		"armor": 8.0,
		"dual_wield": false,
		"two_hand": false,
		"damage_type": GameEnums.DamageType.PHYSICAL,
		"attack_style": GameEnums.WeaponAttackStyle.SWING,
		"affinity_tree": "",
	}
	var cs: ComputedStats = StatCalculator.compute(1, allocated, skill_bonus, equip_bonus, w_summary_1h)
	var cs_no_skill: ComputedStats = StatCalculator.compute(1, allocated, StatBlock.new(), equip_bonus, w_summary_1h)
	_assert(cs.max_hp > cs_no_skill.max_hp, "Skill passive bonuses increase max HP")
	_assert(cs.max_mana > cs_no_skill.max_mana, "Skill passive bonuses increase max Mana")
	_assert_approx(cs.res_physical, 0.75, 0.001, "Physical resistance caps at 75%")
	_assert_approx(cs.res_white, 0.75, 0.001, "White resistance caps at 75%")
	_assert_approx(cs.res_dark, 0.75, 0.001, "Dark resistance caps at 75%")
	_assert_approx(cs.res_tech, 0.75, 0.001, "Tech resistance caps at 75%")

	var neg_sb := StatBlock.new()
	neg_sb.flat_hp = -20.0
	var neg_lines: Array[String] = neg_sb.get_summary_lines()
	_assert(neg_lines.size() == 1 and neg_lines[0] == "-20 Vida", "Negative flat_hp formats cleanly without +-")

	var mitigated: float = StatCalculator.calculate_incoming_damage(100.0, GameEnums.DamageType.DARK_MAGIC, cs)
	_assert_approx(mitigated, 25.0, 0.01, "75% resistance reduces 100 dmg to 25")

	var w_summary_dw: Dictionary = w_summary_1h.duplicate()
	w_summary_dw["dual_wield"] = true
	var cs_dw: ComputedStats = StatCalculator.compute(1, allocated, skill_bonus, StatBlock.new(), w_summary_dw)
	var cs_single: ComputedStats = StatCalculator.compute(1, allocated, skill_bonus, StatBlock.new(), w_summary_1h)
	_assert_approx(cs_dw.attack_speed - cs_single.attack_speed, 0.15, 0.001, "Dual-wield grants +0.15 attack speed")


func _test_skill_trees() -> void:
	print("-- Testing 6 Skill Trees (incl. Ninja & Orc) --")
	var trees: Array[SkillTreeDefinition] = SkillTreeDatabase.get_all_trees()
	_assert(trees.size() >= 6, "At least 6 skill trees registered")
	var required_trees: Array[String] = ["cleric", "mage", "warlock", "engineer", "ninja", "orc"]
	for tid: String in required_trees:
		var t: SkillTreeDefinition = SkillTreeDatabase.get_tree(tid)
		_assert(t != null and t.nodes.size() >= 4, "Tree %s exists with >= 4 nodes" % tid)

	var st := SkillTreeState.new()
	_assert(st.unspent_skill_points == 2, "Starts with 2 unspent skill points")
	_assert(not bool(st.can_invest("ninja_shuriken")["ok"]), "ninja_shuriken locked before ninja_clones")
	_assert(not bool(st.can_invest("orc_bloodfury")["ok"]), "orc_bloodfury locked before req points")

	_assert(bool(st.invest_point("ninja_clones")["ok"]), "Invest ninja_clones succeeds")
	_assert(st.get_equipped_skill_id(0) == "ninja_clones", "ninja_clones auto-binds to slot 0")
	_assert(bool(st.invest_point("orc_whirlwind")["ok"]), "Cross-tree invest orc_whirlwind succeeds")
	_assert(st.get_equipped_skill_id(1) == "orc_whirlwind", "orc_whirlwind auto-binds to slot 1")

	var pts: Dictionary = st.get_all_tree_points()
	_assert(int(pts.get("ninja", 0)) == 1 and int(pts.get("orc", 0)) == 1, "get_all_tree_points tracks ninja & orc")

	st.unspent_skill_points = 8
	_assert(bool(st.invest_point("ninja_agility")["ok"]), "Invest ninja_agility")
	_assert(bool(st.invest_point("ninja_clones")["ok"]), "Invest ninja_clones rank 2")
	_assert(bool(st.invest_point("ninja_ambush")["ok"]), "Unlock ninja_ambush capstone")
	_assert(st.get_tag_rank("shadow_ambush") == 1, "shadow_ambush tag rank == 1")

	_assert(bool(st.invest_point("orc_thick_skin")["ok"]), "Invest orc_thick_skin")
	_assert(bool(st.invest_point("orc_whirlwind")["ok"]), "Invest orc_whirlwind rank 2")
	_assert(bool(st.invest_point("orc_bloodfury")["ok"]), "Unlock orc_bloodfury capstone")
	_assert(st.get_tag_rank("blood_fury") == 1, "blood_fury tag rank == 1")

	_assert(st.equip_active_skill("ninja_clones", 2), "Re-equip ninja_clones to slot 2 (R)")
	_assert(st.get_equipped_skill_id(2) == "ninja_clones", "Slot 2 holds ninja_clones")


func _test_sound_manager() -> void:
	print("-- Testing SoundManager (32 Procedural SFX) --")
	var sm: Node = root.get_node_or_null("SoundManager")
	_assert(sm != null, "SoundManager autoload exists")
	if sm == null:
		return
	var sfx_list: Array[String] = [
		"swing", "thrust", "shoot", "shotgun", "beam", "boomerang", "slam",
		"cleric_heal", "mage_cast", "warlock_curse", "tesla_zap", "turret_deploy",
		"ninja_clone", "shuriken", "orc_whirlwind", "orc_warcry", "dash",
		"hit", "crit", "player_hurt", "enemy_die", "boss_roar", "boss_die",
		"loot_drop", "loot_rare", "loot_pickup", "equip", "potion",
		"level_up", "skill_unlock", "portal", "ui_click",
	]
	for id: String in sfx_list:
		_assert(bool(sm.call("has_sfx", id)), "SFX synthesized: " + id)
	sm.call("play_sfx", "swing")
	_assert(bool(sm.call("toggle_mute")) == true, "toggle_mute turns mute on")
	sm.call("play_sfx", "boss_roar")
	_assert(bool(sm.call("toggle_mute")) == false, "toggle_mute turns mute off")


func _test_inventory() -> void:
	print("-- Testing Inventory (8x5, 1x1, Stacking) --")
	var inv := Inventory.new()
	_assert(inv.slots.size() == 40, "Inventory has 40 slots")

	var pot1: ItemInstance = LootGenerator.create_instance("potion_hp", GameEnums.ItemRarity.COMMON, 1, 15)
	var pot2: ItemInstance = LootGenerator.create_instance("potion_hp", GameEnums.ItemRarity.COMMON, 1, 10)
	_assert(inv.add_item(pot1) and inv.add_item(pot2), "Potion stacking with overflow")
	_assert(inv.get_item(0).quantity == 20 and inv.get_item(1).quantity == 5, "Stack caps at 20 with overflow of 5")

	var full_inv := Inventory.new()
	for i in range(40):
		_assert(full_inv.add_item(LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)), "Fill slot %d" % i)
	_assert(not full_inv.add_item(LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)), "Full inventory rejects extra gear")


func _test_equipment_1h_2h() -> void:
	print("-- Testing Equipment (1H/2H Atomic + Attack Style) --")
	var inv := Inventory.new()
	var eq := Equipment.new()

	var main_1h: ItemInstance = LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)
	var shield: ItemInstance = LootGenerator.create_instance("aether_buckler", GameEnums.ItemRarity.COMMON, 1, 1)
	var shotgun_2h: ItemInstance = LootGenerator.create_instance("scrap_shotgun_2h", GameEnums.ItemRarity.MAGIC, 1, 1)

	inv.set_item(0, main_1h)
	inv.set_item(1, shield)
	inv.set_item(2, shotgun_2h)

	_assert(bool(eq.equip_from_inventory(inv, 0, GameEnums.EquipSlot.MAIN_HAND)["ok"]), "Equip 1H main")
	_assert(bool(eq.equip_from_inventory(inv, 1, GameEnums.EquipSlot.OFF_HAND)["ok"]), "Equip shield offhand")

	for i in range(Inventory.CAPACITY):
		if i == 2:
			continue
		inv.set_item(i, LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.COMMON, 1, 1))
	var fail_2h: Dictionary = eq.equip_from_inventory(inv, 2, GameEnums.EquipSlot.MAIN_HAND)
	_assert(not bool(fail_2h["ok"]), "2H rejected atomically when full")
	_assert(eq.get_item(GameEnums.EquipSlot.MAIN_HAND) == main_1h and eq.get_item(GameEnums.EquipSlot.OFF_HAND) == shield, "Hands preserved after failed 2H equip")

	inv.remove_at(3)
	_assert(bool(eq.equip_from_inventory(inv, 2, GameEnums.EquipSlot.MAIN_HAND)["ok"]), "2H shotgun equips when space available")
	var sum: Dictionary = eq.get_weapon_summary()
	_assert(int(sum.get("attack_style", -1)) == GameEnums.WeaponAttackStyle.BURST_SHOT, "Weapon summary exposes BURST_SHOT attack style")
	_assert(str(sum.get("affinity_tree", "")) == "engineer", "Weapon summary exposes engineer affinity_tree")


func _test_weapon_styles_and_bizarre_loot() -> void:
	print("-- Testing All 7 Weapon Attack Styles & 12 Bizarre Uniques --")
	var found_styles: Dictionary = {}
	for it_data: ItemData in ItemDatabase.get_equippable_pool():
		if it_data.category == GameEnums.ItemCategory.WEAPON and it_data.base_max_damage > 0.0:
			found_styles[it_data.attack_style] = true
	for style_val: int in [
		GameEnums.WeaponAttackStyle.SWING,
		GameEnums.WeaponAttackStyle.THRUST,
		GameEnums.WeaponAttackStyle.PROJECTILE,
		GameEnums.WeaponAttackStyle.BURST_SHOT,
		GameEnums.WeaponAttackStyle.BEAM,
		GameEnums.WeaponAttackStyle.BOOMERANG,
		GameEnums.WeaponAttackStyle.NOVA_SLAM,
	]:
		_assert(found_styles.has(style_val), "Catalog includes weapon style %s" % GameEnums.attack_style_name(style_val))

	_assert(ItemDatabase.get_unique_templates().size() >= 12, "At least 12 unique bizarre templates exist")
	_assert(ItemDatabase.get_item_data("paul_hoof_boots") != null, "RoR2 item paul_hoof_boots exists")
	_assert(ItemDatabase.get_item_data("shaped_glass_amulet") != null, "RoR2 item shaped_glass_amulet exists")
	_assert(ItemDatabase.get_item_data("bustling_fungus_amulet") != null, "RoR2 item bustling_fungus_amulet exists")


func _test_loot_affinity_bias() -> void:
	print("-- Testing Skill-Tree Loot Affinity Weighting --")
	var rng := RandomNumberGenerator.new()
	rng.seed = 202607
	var ninja_pts: Dictionary = {"ninja": 8}
	var ninja_hits: int = 0
	var cleric_hits: int = 0
	var total: int = 160
	for _i in range(total):
		var it: ItemInstance = LootGenerator.generate_item(5, GameEnums.ItemRarity.RARE, rng, ninja_pts)
		if it != null and it.base_data != null:
			if it.base_data.affinity_tree == "ninja":
				ninja_hits += 1
			elif it.base_data.affinity_tree == "cleric":
				cleric_hits += 1
	_assert(ninja_hits > cleric_hits * 2, "Heavy ninja tree investment strongly biases drops to ninja (got %d vs %d)" % [ninja_hits, cleric_hits])


func _test_zone_generator_bfs_5_zones() -> void:
	print("-- Testing 7 Large Zones, BFS Connectivity & Boss Types --")
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 100)
	_assert(hub.boss_type == "", "Hub has no boss")
	_assert(ZoneGenerator.is_reachable(hub, hub.spawns["default"] as Vector2i, hub.waypoint_tile), "Hub reaches waypoint")

	var specs: Array[Dictionary] = [
		{"id": "overworld", "spawn": "from_hub", "min_w": 132, "min_h": 100, "boss": "boss_matriarch"},
		{"id": "ashen_foundry", "spawn": "from_overworld", "min_w": 144, "min_h": 112, "boss": "boss_colossus"},
		{"id": "crystal_glacier", "spawn": "from_foundry", "min_w": 148, "min_h": 112, "boss": "boss_seraph"},
		{"id": "volt_marsh", "spawn": "from_glacier", "min_w": 140, "min_h": 108, "boss": "boss_eel"},
		{"id": "bone_clockwork", "spawn": "from_marsh", "min_w": 140, "min_h": 112, "boss": "boss_bonewright"},
		{"id": "dungeon_boss", "spawn": "from_clockwork", "min_w": 128, "min_h": 100, "boss": "boss_archon"},
	]
	for spec: Dictionary in specs:
		var zid: String = str(spec["id"])
		var z: ZoneData = ZoneGenerator.generate_zone(zid, 555 + zid.length())
		_assert(z.width >= int(spec["min_w"]) and z.height >= int(spec["min_h"]), "Zone %s is expanded size (%dx%d)" % [zid, z.width, z.height])
		_assert(z.boss_type == str(spec["boss"]), "Zone %s has boss_type %s" % [zid, str(spec["boss"])])
		var sp: Vector2i = z.spawns[str(spec["spawn"])] as Vector2i
		_assert(ZoneGenerator.is_reachable(z, sp, z.waypoint_tile), "%s reaches waypoint" % zid)
		_assert(ZoneGenerator.is_reachable(z, sp, z.boss_spawn), "%s reaches boss arena" % zid)
		for p in z.portals:
			_assert(ZoneGenerator.is_reachable(z, sp, p["tile"] as Vector2i), "%s reaches portal %s" % [zid, str(p.get("label", ""))])
		for ch_tile: Vector2i in z.chests:
			_assert(ZoneGenerator.is_reachable(z, sp, ch_tile), "%s reaches chest" % zid)


func _test_pixel_art_animations_and_icons() -> void:
	print("-- Testing PixelArtFactory Bosses, Clone, Props & Icons --")
	for b_id: String in ["boss_matriarch", "boss_colossus", "boss_seraph", "boss_eel", "boss_bonewright", "boss_archon", "boss_scorpion", "boss_queen", "boss_librarian"]:
		_assert(PixelArtFactory.get_animation_frames(b_id, "idle").size() >= 7, "%s idle is fluid" % b_id)
		_assert(PixelArtFactory.get_animation_frames(b_id, "walk").size() >= 7, "%s walk is fluid" % b_id)
		_assert(PixelArtFactory.get_animation_frames(b_id, "cast").size() >= 7, "%s cast is fluid" % b_id)

	_assert(PixelArtFactory.get_animation_frames("shadow_clone", "idle").size() >= 4, "shadow_clone idle")
	_assert(PixelArtFactory.get_animation_frames("shadow_clone", "attack").size() >= 4, "shadow_clone attack")
	_assert(PixelArtFactory.get_animation_frames("prop_forge", "idle").size() == 4, "prop_forge idle 4f")
	_assert(PixelArtFactory.get_animation_frames("prop_ice_spire", "idle").size() == 4, "prop_ice_spire idle 4f")

	for sk_id: String in [
		"tree_ninja", "skill_ninja_clones", "skill_ninja_agility", "skill_ninja_shuriken", "skill_ninja_ambush",
		"tree_orc", "skill_orc_whirlwind", "skill_orc_thick_skin", "skill_orc_warcry", "skill_orc_bloodfury",
	]:
		var ico: Texture2D = PixelArtFactory.get_skill_icon(sk_id)
		_assert(ico != null and ico.get_width() == 16 and ico.get_height() == 16, "Skill icon %s is 16x16" % sk_id)


func _test_integration_smoke() -> void:
	print("-- Testing SceneTree Integration Smoke Test (7 Zones + Clones + Boss HP) --")
	var boss_packed: PackedScene = load("res://src/entities/boss.tscn") as PackedScene
	if boss_packed != null:
		for bt: String in ["boss_matriarch", "boss_colossus", "boss_seraph", "boss_eel", "boss_bonewright", "boss_archon", "boss_scorpion", "boss_queen", "boss_librarian"]:
			var bnode: Node = boss_packed.instantiate()
			_assert(bnode != null and bnode.has_method("setup"), "Boss %s instantiates cleanly" % bt)
			if bnode != null:
				root.add_child(bnode)
				bnode.call("setup", 3, bt)
				var b_hp: float = float(bnode.get("max_hp"))
				_assert(b_hp >= 900.0, "Boss %s has high epic HP (%.0f)" % [bt, b_hp])
				bnode.queue_free()
		await process_frame

	var title_packed: PackedScene = load("res://src/ui/title_screen.tscn") as PackedScene
	_assert(title_packed != null, "title_screen.tscn loads")
	if title_packed != null:
		var title_node: Node = title_packed.instantiate()
		root.add_child(title_node)
		await process_frame
		await process_frame
		title_node.queue_free()
		await process_frame

	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.call("start_new_run", 777)

	var world_packed: PackedScene = load("res://src/world/world_root.tscn") as PackedScene
	_assert(world_packed != null, "world_root.tscn loads")
	if world_packed != null:
		var world_node: Node = world_packed.instantiate()
		root.add_child(world_node)
		await process_frame
		await process_frame

		var clone_node: Node2D = world_node.call("spawn_shadow_clone", Vector2(240.0, 192.0), 16.0, 2.0) as Node2D
		_assert(clone_node != null, "WorldRoot.spawn_shadow_clone spawns ShadowCloneEntity")
		var turret_node: Node2D = world_node.call("spawn_turret", Vector2(256.0, 192.0), 14.0, 2.0, 1) as Node2D
		_assert(turret_node != null, "WorldRoot.spawn_turret spawns TurretEntity")
		await process_frame

		for z_step: Dictionary in [
			{"id": "overworld", "sp": "from_hub"},
			{"id": "ashen_foundry", "sp": "from_overworld"},
			{"id": "crystal_glacier", "sp": "from_foundry"},
			{"id": "volt_marsh", "sp": "from_glacier"},
			{"id": "bone_clockwork", "sp": "from_marsh"},
			{"id": "dungeon_boss", "sp": "from_clockwork"},
		]:
			world_node.call("load_zone", str(z_step["id"]), str(z_step["sp"]))
			await process_frame
			var zc: ZoneData = world_node.call("get_current_zone") as ZoneData
			_assert(zc != null and zc.id == str(z_step["id"]), "Loaded zone %s" % str(z_step["id"]))

		world_node.queue_free()
		await process_frame
