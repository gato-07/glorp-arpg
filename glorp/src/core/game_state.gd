extends Node

var level: int = 1
var xp: int = 0
var xp_to_next: int = 100
var unspent_attr_points: int = 5
var allocated_attrs: StatBlock = StatBlock.new()
var skill_tree: SkillTreeState = SkillTreeState.new()
var shards: int = 0
var current_zone_id: String = "hub"
var discovered_zones: Dictionary = {}
var inventory: Inventory = Inventory.new()
var equipment: Equipment = Equipment.new()
var computed_stats: ComputedStats = ComputedStats.new()
var current_hp: float = 100.0
var current_mana: float = 50.0
var current_shield: float = 0.0
var run_seed: int = 0
var merchant: MerchantStock = MerchantStock.new()
var _initialized: bool = false


func _ready() -> void:
	if not EventBus.enemy_killed_by_player.is_connected(_on_enemy_killed_by_player):
		EventBus.enemy_killed_by_player.connect(_on_enemy_killed_by_player)
	if not _initialized:
		start_new_run()


func start_new_run(seed_override: int = -1) -> void:
	_initialized = true

	if seed_override >= 0:
		run_seed = seed_override
	else:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		run_seed = int(rng.randi() & 0x7FFFFFFF)

	level = 1
	xp = 0
	xp_to_next = _xp_threshold_for_level(level)
	unspent_attr_points = 5
	allocated_attrs = StatBlock.new()
	skill_tree = SkillTreeState.new()
	skill_tree.unspent_skill_points = 2
	shards = 25
	current_zone_id = "hub"
	discovered_zones = {"hub": true}
	inventory = Inventory.new()
	equipment = Equipment.new()

	var start_weapon: ItemInstance = LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)
	if start_weapon != null:
		var w_slot: int = equipment.get_default_slot_for(start_weapon)
		if w_slot >= 0:
			equipment.slots[w_slot] = start_weapon

	var start_offhand: ItemInstance = LootGenerator.create_instance("aether_buckler", GameEnums.ItemRarity.COMMON, 1, 1)
	if start_offhand != null:
		var o_slot: int = equipment.get_default_slot_for(start_offhand)
		if o_slot >= 0:
			equipment.slots[o_slot] = start_offhand

	var start_armor: ItemInstance = LootGenerator.create_instance("vanguard_vest", GameEnums.ItemRarity.COMMON, 1, 1)
	if start_armor != null:
		var a_slot: int = equipment.get_default_slot_for(start_armor)
		if a_slot >= 0:
			equipment.slots[a_slot] = start_armor

	# Objetos iniciales del inventario (ranuras 0..3)
	var hp_pots: ItemInstance = LootGenerator.create_instance("potion_hp", GameEnums.ItemRarity.COMMON, 1, 3)
	if hp_pots != null:
		inventory.set_item(0, hp_pots)

	var mana_pots: ItemInstance = LootGenerator.create_instance("potion_mana", GameEnums.ItemRarity.COMMON, 1, 2)
	if mana_pots != null:
		inventory.set_item(1, mana_pots)

	var test_two_hand: ItemInstance = LootGenerator.create_instance("greatsword_2h", GameEnums.ItemRarity.MAGIC, 1, 1)
	if test_two_hand != null:
		inventory.set_item(2, test_two_hand)

	var start_shards: ItemInstance = LootGenerator.create_instance("glorp_shard", GameEnums.ItemRarity.COMMON, 1, 5)
	if start_shards != null:
		inventory.set_item(3, start_shards)

	merchant = MerchantStock.new()
	merchant.reset(run_seed)

	recompute_stats(false)
	full_heal()

	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
		EventBus.shards_changed.emit(shards)
		EventBus.inventory_changed.emit()
		EventBus.equipment_changed.emit()
		EventBus.skill_tree_changed.emit()
		EventBus.skill_slots_changed.emit()


func _xp_threshold_for_level(lvl: int) -> int:
	return int(100.0 * pow(float(maxi(1, lvl)), 1.35))


func _get_shield_cap_ratio() -> float:
	if get_tag_rank("white_nova") > 0:
		return 0.85
	return 0.65


func recompute_stats(preserve_ratio: bool = true) -> void:
	var old_max_hp: float = computed_stats.max_hp if computed_stats != null else 0.0
	var old_max_mana: float = computed_stats.max_mana if computed_stats != null else 0.0
	var skill_bonuses: StatBlock = skill_tree.get_total_passive_bonuses() if skill_tree != null else StatBlock.new()

	computed_stats = StatCalculator.compute(
		level,
		allocated_attrs,
		skill_bonuses,
		equipment.get_total_stat_bonuses(),
		equipment.get_weapon_summary()
	)

	if preserve_ratio and old_max_hp > 0.0:
		var hp_ratio: float = clampf(current_hp / old_max_hp, 0.0, 1.0)
		current_hp = clampf(computed_stats.max_hp * hp_ratio, 0.0, computed_stats.max_hp)
	else:
		current_hp = clampf(current_hp, 0.0, computed_stats.max_hp)

	if preserve_ratio and old_max_mana > 0.0:
		var mana_ratio: float = clampf(current_mana / old_max_mana, 0.0, 1.0)
		current_mana = clampf(computed_stats.max_mana * mana_ratio, 0.0, computed_stats.max_mana)
	else:
		current_mana = clampf(current_mana, 0.0, computed_stats.max_mana)

	current_shield = clampf(current_shield, 0.0, computed_stats.max_hp * _get_shield_cap_ratio())

	if is_inside_tree():
		EventBus.player_stats_changed.emit()
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


func spend_attribute_point(attr_key: String) -> bool:
	if unspent_attr_points <= 0:
		return false
	var valid_keys: Array[String] = [
		"strength",
		"dexterity",
		"vitality",
		"intelligence",
		"white_magic",
		"dark_magic",
		"bizarre_tech",
	]
	if not valid_keys.has(attr_key):
		return false

	unspent_attr_points -= 1
	allocated_attrs.add_attr(attr_key, 1)
	recompute_stats(true)
	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
	return true


func invest_skill_point(node_id: String) -> Dictionary:
	if skill_tree == null:
		return {"ok": false, "reason": "Árbol no inicializado", "auto_bound_slot": -1}
	var res: Dictionary = skill_tree.invest_point(node_id)
	if bool(res.get("ok", false)):
		recompute_stats(true)
		if is_inside_tree():
			SoundManager.play_sfx("skill_unlock")
			EventBus.skill_tree_changed.emit()
			EventBus.skill_slots_changed.emit()
	return res


func equip_active_skill(node_id: String, slot_idx: int) -> bool:
	if skill_tree == null:
		return false
	var ok: bool = skill_tree.equip_active_skill(node_id, slot_idx)
	if ok and is_inside_tree():
		EventBus.skill_slots_changed.emit()
	return ok


func get_skill_rank(node_id: String) -> int:
	if skill_tree == null:
		return 0
	return skill_tree.get_rank(node_id)


func get_tag_rank(tag: String) -> int:
	if skill_tree == null:
		return 0
	return skill_tree.get_tag_rank(tag)


func get_blood_fury_damage_mult() -> float:
	var rank: int = get_tag_rank("blood_fury")
	if rank <= 0 or computed_stats == null or computed_stats.max_hp <= 0.0:
		return 1.0
	var missing_ratio: float = clampf(1.0 - current_hp / computed_stats.max_hp, 0.0, 1.0)
	return 1.0 + missing_ratio * (0.28 + 0.17 * float(rank))


func gain_xp(amount: int) -> bool:
	if amount <= 0:
		return false
	xp += amount
	var leveled_up: bool = false
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		unspent_attr_points += 5
		if skill_tree != null:
			skill_tree.unspent_skill_points += 1
		xp_to_next = _xp_threshold_for_level(level)
		leveled_up = true

	if leveled_up:
		recompute_stats(false)
		full_heal()
		if is_inside_tree():
			SoundManager.play_sfx("level_up", 0.02, -5.0)
			EventBus.skill_tree_changed.emit()
			EventBus.toast_message.emit(
				"¡Nivel %d! +5 Atributos con Orvelia · +1 Habilidad [T]" % level,
				Color("#FFD94A")
			)

	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
	return leveled_up


func _on_enemy_killed_by_player(world_pos: Vector2) -> void:
	var rank: int = get_tag_rank("kill_harvest")
	if rank <= 0 or computed_stats == null:
		return
	var hp_gain: float = 8.0 * float(rank)
	var mana_gain: float = 6.0 * float(rank)
	current_hp = minf(computed_stats.max_hp, current_hp + hp_gain)
	current_mana = minf(computed_stats.max_mana, current_mana + mana_gain)
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
		EventBus.floating_text_requested.emit(
			world_pos + Vector2(0.0, -14.0),
			"+%dV +%dM" % [int(round(hp_gain)), int(round(mana_gain))],
			Color("#C97EFF")
		)


func add_item_to_inventory(item: ItemInstance) -> bool:
	var ok: bool = inventory.add_item(item)
	if ok and is_inside_tree():
		EventBus.inventory_changed.emit()
	return ok


func equip_from_inventory(inv_index: int, target_slot: int = -1) -> Dictionary:
	var result: Dictionary = equipment.equip_from_inventory(inventory, inv_index, target_slot)
	if bool(result.get("ok", false)):
		recompute_stats(true)
		if is_inside_tree():
			SoundManager.play_sfx("equip")
			EventBus.inventory_changed.emit()
			EventBus.equipment_changed.emit()
	return result


func unequip_to_inventory(slot: int) -> bool:
	var ok: bool = equipment.unequip_to_inventory(inventory, slot)
	if ok:
		recompute_stats(true)
		if is_inside_tree():
			EventBus.inventory_changed.emit()
			EventBus.equipment_changed.emit()
	return ok


func use_consumable_from_inventory(slot_idx: int) -> bool:
	var consumed: ItemInstance = inventory.consume_one_at(slot_idx)
	if consumed == null or consumed.base_data == null:
		return false

	if consumed.base_data.heal_hp > 0.0:
		current_hp = minf(computed_stats.max_hp, current_hp + consumed.base_data.heal_hp)
	if consumed.base_data.restore_mana > 0.0:
		current_mana = minf(computed_stats.max_mana, current_mana + consumed.base_data.restore_mana)

	if is_inside_tree():
		SoundManager.play_sfx("potion")
		EventBus.inventory_changed.emit()
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
	return true


func use_belt_slot(belt_index: int) -> bool:
	if belt_index < 0 or belt_index > 3:
		return false
	return use_consumable_from_inventory(belt_index)


func full_heal() -> void:
	current_hp = computed_stats.max_hp
	current_mana = computed_stats.max_mana
	current_shield = 0.0
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


func damage_player(raw_amount: float, damage_type: int) -> float:
	var mitigated: float = StatCalculator.calculate_incoming_damage(raw_amount, damage_type, computed_stats)
	if mitigated <= 0.0:
		return 0.0

	var remaining: float = mitigated
	if current_shield > 0.0:
		var absorbed: float = minf(current_shield, remaining)
		current_shield -= absorbed
		remaining -= absorbed

	if remaining > 0.0:
		current_hp = maxf(0.0, current_hp - remaining)

	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
	return mitigated


func spend_mana(cost: float) -> bool:
	if cost < 0.0 or current_mana < cost:
		return false
	current_mana -= cost
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
	return true


func add_shield(amount: float) -> void:
	if amount <= 0.0:
		return
	var cap: float = computed_stats.max_hp * _get_shield_cap_ratio()
	current_shield = clampf(current_shield + amount, 0.0, cap)
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	shards += amount
	if is_inside_tree():
		EventBus.shards_changed.emit(shards)


func spend_shards(amount: int) -> bool:
	if amount < 0 or shards < amount:
		return false
	shards -= amount
	if is_inside_tree():
		EventBus.shards_changed.emit(shards)
	return true


func discover_zone(zone_id: String) -> void:
	if zone_id == "":
		return
	discovered_zones[zone_id] = true


func gamble_bizarre_item(cost: int = 20) -> Dictionary:
	if shards < cost:
		return {
			"ok": false,
			"item": null,
			"message": "Esquirlas insuficientes (necesitas %d)" % cost,
		}
	if inventory.find_free_slot() == -1:
		return {
			"ok": false,
			"item": null,
			"message": "Inventario lleno",
		}

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var roll: float = rng.randf()
	var rarity: int = GameEnums.ItemRarity.MAGIC
	if roll < 0.12:
		rarity = GameEnums.ItemRarity.UNIQUE
	elif roll < 0.48:
		rarity = GameEnums.ItemRarity.RARE

	var tree_pts: Dictionary = skill_tree.get_all_tree_points() if skill_tree != null else {}
	var item: ItemInstance = LootGenerator.generate_item(level + 1, rarity, rng, tree_pts)
	if item == null:
		return {
			"ok": false,
			"item": null,
			"message": "Error al generar objeto",
		}

	if not add_item_to_inventory(item):
		return {
			"ok": false,
			"item": null,
			"message": "Inventario lleno",
		}

	spend_shards(cost)
	return {
		"ok": true,
		"item": item,
		"message": "¡Obtuviste %s!" % item.display_name,
	}
