class_name LootGenerator
extends RefCounted

const RARE_FIRST: Array[String] = [
	"Grito",
	"Filo",
	"Pulso",
	"Garra",
	"Ojo",
	"Corazón",
	"Sello",
	"Velo",
	"Colmillo",
	"Corona",
	"Eco",
	"Marca",
]

const RARE_SECOND: Array[String] = [
	"Abisal",
	"Tesla",
	"del Aether",
	"del Vacío",
	"Sanguinario",
	"Biomecánico",
	"Solar",
	"de Espora",
	"Cinético",
	"Corrupto",
	"del Alba",
	"Espectral",
]


static func _ensure_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.randomize()
	return r


static func _school_for_tree(tree_id: String) -> int:
	match tree_id:
		"cleric", "mage":
			return GameEnums.DamageType.WHITE_MAGIC
		"warlock", "ninja":
			return GameEnums.DamageType.DARK_MAGIC
		"engineer":
			return GameEnums.DamageType.BIZARRE_TECH
		"orc":
			return GameEnums.DamageType.PHYSICAL
		_:
			return -1


static func _dominant_school(tree_points: Dictionary) -> int:
	if tree_points.is_empty():
		return -1

	var school_totals: Dictionary = {
		GameEnums.DamageType.PHYSICAL: 0,
		GameEnums.DamageType.WHITE_MAGIC: 0,
		GameEnums.DamageType.DARK_MAGIC: 0,
		GameEnums.DamageType.BIZARRE_TECH: 0,
	}

	for key: Variant in tree_points.keys():
		var pts: int = int(tree_points.get(key, 0))
		if pts <= 0:
			continue
		var school: int = _school_for_tree(str(key))
		if school >= 0:
			school_totals[school] = int(school_totals.get(school, 0)) + pts

	var best_school: int = -1
	var best_points: int = 0
	for s_key: Variant in school_totals.keys():
		var s_val: int = int(school_totals.get(s_key, 0))
		if s_val > best_points:
			best_points = s_val
			best_school = int(s_key)

	return best_school


static func _affinity_weight(affinity_tree: String, tree_points: Dictionary, base_weight: float) -> float:
	var w: float = base_weight
	if affinity_tree != "":
		var pts: int = int(tree_points.get(affinity_tree, 0))
		if pts > 0:
			w *= 1.0 + float(pts) * 1.1
	return w


static func _pick_weighted_item(
	pool: Array[ItemData],
	rng: RandomNumberGenerator,
	tree_points: Dictionary
) -> ItemData:
	if pool.is_empty():
		return null

	var weights: Array[float] = []
	var total_weight: float = 0.0
	for candidate: ItemData in pool:
		var base_w: float = 1.0
		if (
			candidate.category == GameEnums.ItemCategory.WEAPON
			and candidate.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
			and candidate.base_max_damage > 0.0
		):
			base_w = 1.15
		var w: float = _affinity_weight(candidate.affinity_tree, tree_points, base_w)
		weights.append(w)
		total_weight += w

	if total_weight <= 0.0:
		return pool[rng.randi_range(0, pool.size() - 1)]

	var roll: float = rng.randf() * total_weight
	var acc: float = 0.0
	for i: int in range(pool.size()):
		acc += weights[i]
		if roll <= acc:
			return pool[i]

	return pool[pool.size() - 1]


static func _pick_weighted_unique(
	templates: Array[Dictionary],
	rng: RandomNumberGenerator,
	tree_points: Dictionary
) -> Dictionary:
	if templates.is_empty():
		return {}

	var weights: Array[float] = []
	var total_weight: float = 0.0
	for tpl: Dictionary in templates:
		var aff_tree: String = str(tpl.get("affinity_tree", ""))
		if aff_tree == "":
			var base_id: String = str(tpl.get("base_id", ""))
			var base_data: ItemData = ItemDatabase.get_item_data(base_id)
			if base_data != null:
				aff_tree = base_data.affinity_tree
		var w: float = _affinity_weight(aff_tree, tree_points, 1.0)
		weights.append(w)
		total_weight += w

	if total_weight <= 0.0:
		return templates[rng.randi_range(0, templates.size() - 1)]

	var roll: float = rng.randf() * total_weight
	var acc: float = 0.0
	for i: int in range(templates.size()):
		acc += weights[i]
		if roll <= acc:
			return templates[i]

	return templates[templates.size() - 1]


static func _make_unique_affix(tpl: Dictionary) -> AffixData:
	var bonuses: StatBlock = (tpl.get("bonuses", StatBlock.new()) as StatBlock).duplicate_block()
	var a: AffixData = AffixData.new()
	a.id = "unique_affix"
	a.display_name = str(tpl.get("display_name", "Único"))
	a.is_prefix = true
	var aff_tree: String = str(tpl.get("affinity_tree", ""))
	var school: int = _school_for_tree(aff_tree)
	a.school = school if school >= 0 else GameEnums.DamageType.BIZARRE_TECH
	a.bonuses = bonuses
	a.summary_text = ", ".join(PackedStringArray(bonuses.get_summary_lines()))
	return a


static func _apply_affixes(
	inst: ItemInstance,
	rng: RandomNumberGenerator,
	preferred_school: int = -1
) -> void:
	if inst == null or inst.base_data == null or not inst.is_equippable():
		return

	inst.affixes.clear()
	inst.unique_effect_text = ""

	match inst.rarity:
		GameEnums.ItemRarity.COMMON:
			inst.display_name = inst.base_data.display_name
		GameEnums.ItemRarity.MAGIC:
			var roll_mode: int = rng.randi_range(0, 2)
			var prefix_name: String = ""
			var suffix_name: String = ""
			if roll_mode == 0 or roll_mode == 2:
				var p: AffixData = AffixDatabase.roll_affix(true, inst.item_level, rng, [], preferred_school)
				inst.affixes.append(p)
				prefix_name = p.display_name + " "
			if roll_mode == 1 or roll_mode == 2:
				var s: AffixData = AffixDatabase.roll_affix(false, inst.item_level, rng, [], preferred_school)
				inst.affixes.append(s)
				suffix_name = " " + s.display_name
			inst.display_name = prefix_name + inst.base_data.display_name + suffix_name
		GameEnums.ItemRarity.RARE:
			var count: int = rng.randi_range(3, 5)
			var used_ids: Array[String] = []
			for i: int in range(count):
				var is_prefix: bool = (i % 2) == 0
				var affix: AffixData = AffixDatabase.roll_affix(is_prefix, inst.item_level, rng, used_ids, preferred_school)
				used_ids.append(affix.id)
				inst.affixes.append(affix)
			var first_word: String = RARE_FIRST[rng.randi_range(0, RARE_FIRST.size() - 1)]
			var second_word: String = RARE_SECOND[rng.randi_range(0, RARE_SECOND.size() - 1)]
			inst.display_name = "%s %s" % [first_word, second_word]
		GameEnums.ItemRarity.UNIQUE:
			var templates: Array[Dictionary] = ItemDatabase.get_unique_templates()
			var matched: Dictionary = {}
			for tpl: Dictionary in templates:
				if str(tpl.get("base_id", "")) == inst.base_data.id:
					matched = tpl
					break
			if not matched.is_empty():
				inst.display_name = str(matched.get("display_name", inst.base_data.display_name))
				inst.unique_effect_text = str(matched.get("unique_effect_text", ""))
				inst.affixes.append(_make_unique_affix(matched))
			else:
				var used_u: Array[String] = []
				for i: int in range(4):
					var ua: AffixData = AffixDatabase.roll_affix((i % 2) == 0, inst.item_level + 2, rng, used_u, preferred_school)
					used_u.append(ua.id)
					inst.affixes.append(ua)
				var fw: String = RARE_FIRST[rng.randi_range(0, RARE_FIRST.size() - 1)]
				var sw: String = RARE_SECOND[rng.randi_range(0, RARE_SECOND.size() - 1)]
				inst.display_name = "%s %s" % [fw, sw]
				inst.unique_effect_text = "Reliquia anómala forjada en la grieta de Petrichor."


static func create_instance(
	base_id: String,
	rarity: int = GameEnums.ItemRarity.COMMON,
	item_level: int = 1,
	quantity: int = 1
) -> ItemInstance:
	var data: ItemData = ItemDatabase.get_item_data(base_id)
	if data == null:
		return null

	var inst: ItemInstance = ItemInstance.new()
	inst.base_data = data
	inst.display_name = data.display_name
	inst.rarity = rarity
	inst.item_level = maxi(1, item_level)
	inst.quantity = clampi(quantity, 1, maxi(1, data.max_stack))

	if inst.is_equippable() and rarity != GameEnums.ItemRarity.COMMON:
		var rng: RandomNumberGenerator = _ensure_rng(null)
		_apply_affixes(inst, rng, -1)

	return inst


static func generate_item(
	item_level: int,
	forced_rarity: int = -1,
	rng: RandomNumberGenerator = null,
	tree_points: Dictionary = {}
) -> ItemInstance:
	var r: RandomNumberGenerator = _ensure_rng(rng)
	var lvl: int = maxi(1, item_level)
	var preferred_school: int = _dominant_school(tree_points)

	var rarity: int = forced_rarity
	if rarity < 0:
		var bonus: float = minf(12.0, float(lvl - 1) * 1.4)
		var w_common: float = maxf(18.0, 46.0 - bonus)
		var w_magic: float = 32.0 + bonus * 0.30
		var w_rare: float = 17.0 + bonus * 0.45
		var w_unique: float = 5.0 + bonus * 0.25
		var total_w: float = w_common + w_magic + w_rare + w_unique
		var roll: float = r.randf() * total_w
		if roll < w_unique:
			rarity = GameEnums.ItemRarity.UNIQUE
		elif roll < w_unique + w_rare:
			rarity = GameEnums.ItemRarity.RARE
		elif roll < w_unique + w_rare + w_magic:
			rarity = GameEnums.ItemRarity.MAGIC
		else:
			rarity = GameEnums.ItemRarity.COMMON

	if rarity == GameEnums.ItemRarity.UNIQUE:
		var templates: Array[Dictionary] = ItemDatabase.get_unique_templates()
		var tpl: Dictionary = _pick_weighted_unique(templates, r, tree_points)
		var base_id: String = str(tpl.get("base_id", "greatsword_2h"))
		var base_data: ItemData = ItemDatabase.get_item_data(base_id)
		if base_data == null:
			return null
		var u_inst: ItemInstance = ItemInstance.new()
		u_inst.base_data = base_data
		u_inst.rarity = GameEnums.ItemRarity.UNIQUE
		u_inst.item_level = lvl
		u_inst.quantity = 1
		u_inst.display_name = str(tpl.get("display_name", base_data.display_name))
		u_inst.unique_effect_text = str(tpl.get("unique_effect_text", ""))
		u_inst.affixes.append(_make_unique_affix(tpl))
		return u_inst

	var pool: Array[ItemData] = ItemDatabase.get_equippable_pool()
	if pool.is_empty():
		return null
	var chosen: ItemData = _pick_weighted_item(pool, r, tree_points)
	if chosen == null:
		return null
	var inst: ItemInstance = ItemInstance.new()
	inst.base_data = chosen
	inst.display_name = chosen.display_name
	inst.rarity = rarity
	inst.item_level = lvl
	inst.quantity = 1
	_apply_affixes(inst, r, preferred_school)
	return inst


static func roll_enemy_drops(
	tier: String,
	level: int,
	rng: RandomNumberGenerator = null,
	tree_points: Dictionary = {}
) -> Array[ItemInstance]:
	var r: RandomNumberGenerator = _ensure_rng(rng)
	var lvl: int = maxi(1, level)
	var drops: Array[ItemInstance] = []

	match tier:
		"boss":
			var main_rarity: int = (
				GameEnums.ItemRarity.UNIQUE
				if r.randf() < 0.35
				else GameEnums.ItemRarity.RARE
			)
			var main_drop: ItemInstance = generate_item(lvl, main_rarity, r, tree_points)
			if main_drop != null:
				drops.append(main_drop)

			var extra_rarity: int = (
				GameEnums.ItemRarity.RARE
				if r.randf() < 0.35
				else GameEnums.ItemRarity.MAGIC
			)
			var extra_drop: ItemInstance = generate_item(lvl, extra_rarity, r, tree_points)
			if extra_drop != null:
				drops.append(extra_drop)

			if r.randf() < 0.50:
				var bonus_drop: ItemInstance = generate_item(lvl, GameEnums.ItemRarity.MAGIC, r, tree_points)
				if bonus_drop != null:
					drops.append(bonus_drop)

			var hp_pot: ItemInstance = create_instance("potion_hp", GameEnums.ItemRarity.COMMON, lvl, 2)
			if hp_pot != null:
				drops.append(hp_pot)
			var mana_pot: ItemInstance = create_instance("potion_mana", GameEnums.ItemRarity.COMMON, lvl, 1)
			if mana_pot != null:
				drops.append(mana_pot)
			var shards: ItemInstance = create_instance("glorp_shard", GameEnums.ItemRarity.COMMON, lvl, r.randi_range(8, 16))
			if shards != null:
				drops.append(shards)

		"champion":
			var c_roll: float = r.randf()
			var c_rarity: int = GameEnums.ItemRarity.MAGIC
			if c_roll < 0.08:
				c_rarity = GameEnums.ItemRarity.UNIQUE
			elif c_roll < 0.38:
				c_rarity = GameEnums.ItemRarity.RARE
			var c_drop: ItemInstance = generate_item(lvl, c_rarity, r, tree_points)
			if c_drop != null:
				drops.append(c_drop)

			if r.randf() < 0.45:
				var pot_id: String = "potion_hp" if r.randf() < 0.65 else "potion_mana"
				var pot: ItemInstance = create_instance(pot_id, GameEnums.ItemRarity.COMMON, lvl, 1)
				if pot != null:
					drops.append(pot)

			if r.randf() < 0.50:
				var c_shards: ItemInstance = create_instance("glorp_shard", GameEnums.ItemRarity.COMMON, lvl, r.randi_range(2, 5))
				if c_shards != null:
					drops.append(c_shards)

		"chest":
			var count: int = 2 if r.randf() < 0.55 else 1
			for i: int in range(count):
				var ch_roll: float = r.randf()
				var ch_rarity: int = GameEnums.ItemRarity.COMMON
				if ch_roll < 0.10:
					ch_rarity = GameEnums.ItemRarity.UNIQUE
				elif ch_roll < 0.45:
					ch_rarity = GameEnums.ItemRarity.RARE
				elif ch_roll < 0.85:
					ch_rarity = GameEnums.ItemRarity.MAGIC
				var ch_drop: ItemInstance = generate_item(lvl, ch_rarity, r, tree_points)
				if ch_drop != null:
					drops.append(ch_drop)

			var chest_pot_id: String = "potion_hp" if r.randf() < 0.65 else "potion_mana"
			var chest_pot: ItemInstance = create_instance(chest_pot_id, GameEnums.ItemRarity.COMMON, lvl, 1)
			if chest_pot != null:
				drops.append(chest_pot)

		_:
			# "normal"
			if r.randf() < 0.38:
				if r.randf() < 0.45:
					var n_pot_id: String = "potion_hp" if r.randf() < 0.65 else "potion_mana"
					var n_pot: ItemInstance = create_instance(n_pot_id, GameEnums.ItemRarity.COMMON, lvl, 1)
					if n_pot != null:
						drops.append(n_pot)
				else:
					var n_item: ItemInstance = generate_item(lvl, -1, r, tree_points)
					if n_item != null:
						drops.append(n_item)

	return drops
