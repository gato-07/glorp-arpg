class_name LootGenerator
extends RefCounted
## Qué cae y de quién. La mejora sale de la élite: campeones, guardianes y jefes dan más de cuatro de
## cada cinco raros de una zona; los enemigos del montón, piezas comunes y mágicas para ir tirando.

## Probabilidad de que un enemigo suelte equipo y, de esas piezas, de que sea raro (el resto, mágico
## hasta el segundo valor y común lo demás).
const NORMAL_GEAR: float = 0.035
const NORMAL_RARE: float = 0.03
const CHAMPION_GEAR: float = 0.56
const CHAMPION_RARE: float = 0.40
const CHEST_GEAR: float = 0.70
const CHEST_RARE: float = 0.10
const BOSS_SECOND_RARE: float = 0.35
## Raro en el premio de un lugar de interés, según lo que cueste ganarlo; si no, mágico.
const POI_RARE: Dictionary = {"cursed_chest": 0.50, "totem": 0.30, "camp": 0.25, "well": 0.10, "vending": 0.08}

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
		var base_w: float = candidate.drop_weight
		if (
			candidate.category == GameEnums.ItemCategory.WEAPON
			and candidate.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
			and candidate.base_max_damage > 0.0
		):
			base_w *= 1.15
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


static func _make_unique_affix(tpl: Dictionary, item_level: int, base: ItemData) -> AffixData:
	var bonuses: StatBlock = ItemScaling.special_bonuses(tpl["bonuses"] as StatBlock, base, item_level, ItemScaling.UNIQUE_LEVELS)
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


## count: cuántos afijos lleva; -1 = los que toquen por azar.
static func _apply_affixes(
	inst: ItemInstance,
	rng: RandomNumberGenerator,
	preferred_school: int = -1,
	count: int = -1
) -> void:
	if inst == null or inst.base_data == null or not inst.is_equippable():
		return

	inst.affixes.clear()
	inst.unique_effect_text = ""

	match inst.rarity:
		GameEnums.ItemRarity.COMMON:
			inst.display_name = inst.base_data.display_name
		GameEnums.ItemRarity.MAGIC:
			var roll_mode: int = rng.randi_range(0, 2) if count < 0 else (2 if count >= 2 else rng.randi_range(0, 1))
			var total: int = 2 if roll_mode == 2 else 1
			var prefix_name: String = ""
			var suffix_name: String = ""
			if roll_mode == 0 or roll_mode == 2:
				var p: AffixData = AffixDatabase.roll_affix(true, inst, total, rng, [], preferred_school)
				inst.affixes.append(p)
				prefix_name = p.display_name + " "
			if roll_mode == 1 or roll_mode == 2:
				var s: AffixData = AffixDatabase.roll_affix(false, inst, total, rng, [], preferred_school)
				inst.affixes.append(s)
				suffix_name = " " + s.display_name
			inst.display_name = prefix_name + inst.base_data.display_name + suffix_name
		GameEnums.ItemRarity.RARE:
			var total: int = rng.randi_range(3, 5) if count < 0 else clampi(count, 1, 5)
			var used_ids: Array[String] = []
			for i: int in range(total):
				var is_prefix: bool = (i % 2) == 0
				var affix: AffixData = AffixDatabase.roll_affix(is_prefix, inst, total, rng, used_ids, preferred_school)
				used_ids.append(affix.id)
				inst.affixes.append(affix)
			var first_word: String = RARE_FIRST[rng.randi_range(0, RARE_FIRST.size() - 1)]
			var second_word: String = RARE_SECOND[rng.randi_range(0, RARE_SECOND.size() - 1)]
			inst.display_name = "%s %s" % [first_word, second_word]
		GameEnums.ItemRarity.UNIQUE:
			var matched: Dictionary = ItemDatabase.unique_template_for(inst.base_data.id)
			if not matched.is_empty():
				inst.display_name = str(matched.get("display_name", inst.base_data.display_name))
				inst.unique_effect_text = str(matched.get("unique_effect_text", ""))
				inst.affixes.append(_make_unique_affix(matched, inst.item_level, inst.base_data))
			else:
				var used_u: Array[String] = []
				for i: int in range(4):
					var ua: AffixData = AffixDatabase.roll_affix((i % 2) == 0, inst, 4, rng, used_u, preferred_school)
					used_u.append(ua.id)
					inst.affixes.append(ua)
				var fw: String = RARE_FIRST[rng.randi_range(0, RARE_FIRST.size() - 1)]
				var sw: String = RARE_SECOND[rng.randi_range(0, RARE_SECOND.size() - 1)]
				inst.display_name = "%s %s" % [fw, sw]
				inst.unique_effect_text = "Infundida con glorp de más. Se nota. Se huele."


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


## zone_tier decide qué objetos base y qué únicos pueden salir. Sin rareza forzada, la de un enemigo
## normal. affix_count: afijos exactos de un mágico o raro; -1 = al azar.
static func generate_item(
	item_level: int,
	forced_rarity: int = -1,
	rng: RandomNumberGenerator = null,
	tree_points: Dictionary = {},
	zone_tier: int = 6,
	affix_count: int = -1
) -> ItemInstance:
	var r: RandomNumberGenerator = _ensure_rng(rng)
	var lvl: int = maxi(1, item_level)
	var preferred_school: int = _dominant_school(tree_points)

	var rarity: int = forced_rarity
	if rarity < 0:
		var magic: float = minf(0.65, 0.45 + 0.02 * float(lvl - 1))
		var roll: float = r.randf()
		if LegendaryOdds.roll("normal", zone_tier, r):
			rarity = GameEnums.ItemRarity.UNIQUE
		elif roll < NORMAL_RARE:
			rarity = GameEnums.ItemRarity.RARE
		elif roll < NORMAL_RARE + magic:
			rarity = GameEnums.ItemRarity.MAGIC
		else:
			rarity = GameEnums.ItemRarity.COMMON

	if rarity == GameEnums.ItemRarity.UNIQUE:
		var templates: Array[Dictionary] = ItemDatabase.get_unique_templates().filter(
			func(t: Dictionary) -> bool: return int(t.get("min_tier", 1)) <= zone_tier)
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
		u_inst.affixes.append(_make_unique_affix(tpl, lvl, base_data))
		return u_inst

	var pool: Array[ItemData] = ItemDatabase.get_equippable_pool(clampi(zone_tier, 1, 6))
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
	_apply_affixes(inst, r, preferred_school, affix_count)
	return inst


## Las pociones básicas son lo más común; el resto aparece según su drop_weight.
static func _roll_consumable_id(rng: RandomNumberGenerator) -> String:
	var pool: Array[ItemData] = ItemDatabase.get_consumable_pool()
	var total: float = 0.0
	for c: ItemData in pool:
		total += c.drop_weight
	var roll: float = rng.randf() * total
	for c: ItemData in pool:
		roll -= c.drop_weight
		if roll <= 0.0:
			return c.id
	return "potion_hp"


## Nivel de lo que cae. Manda la ZONA, no el jugador: enemigos normales, el suyo o uno menos;
## campeones, cofres y lugares, el suyo; jefe y guardián, uno más. El nivel del jugador ya no cuenta
## (se conserva en la firma): volver a una zona vieja no da equipo nuevo.
static func drop_level(zone_level: int, _player_level: int = 0, source: String = "normal", rng: RandomNumberGenerator = null) -> int:
	match source:
		"boss", "guardian":
			return maxi(1, zone_level + 1)
		"champion", "chest":
			return maxi(1, zone_level)
	return maxi(1, zone_level - (rng.randi_range(0, 1) if rng != null else randi() % 2))


## zone_tier: progreso de la zona (ZoneRegistry.tier_of). Cae poco y con criterio: una
## zona limpia deja una docena de piezas, y dos tercios vienen del jefe, los campeones y los cofres.
static func roll_enemy_drops(
	tier: String,
	level: int,
	rng: RandomNumberGenerator = null,
	tree_points: Dictionary = {},
	zone_tier: int = 1
) -> Array[ItemInstance]:
	var r: RandomNumberGenerator = _ensure_rng(rng)
	var lvl: int = maxi(1, level)
	var drops: Array[ItemInstance] = []

	match tier:
		"boss":
			_add_gear(drops, lvl, _roll_rarity("boss", zone_tier, r, 1.0, 1.0), r, tree_points, zone_tier)
			_add_gear(drops, lvl, GameEnums.ItemRarity.RARE if r.randf() < BOSS_SECOND_RARE else GameEnums.ItemRarity.MAGIC, r, tree_points, zone_tier)
			_add_stack(drops, "potion_hp", 2)
			_add_stack(drops, "potion_mana", 1)
			_add_stack(drops, _roll_consumable_id(r), 1)
			_add_stack(drops, "glorp_shard", r.randi_range(8, 16))

		"guardian": # cierra las cavernas y las zonas de paso: menos que un jefe, pero nunca de vacío
			_add_gear(drops, lvl, GameEnums.ItemRarity.RARE, r, tree_points, zone_tier)
			_add_stack(drops, _roll_consumable_id(r), 1)
			_add_stack(drops, "glorp_shard", r.randi_range(5, 10))

		"champion":
			if r.randf() < CHAMPION_GEAR:
				_add_gear(drops, lvl, _roll_rarity("champion", zone_tier, r, CHAMPION_RARE, 1.0), r, tree_points, zone_tier)
			if r.randf() < 0.30:
				_add_stack(drops, _roll_consumable_id(r), 1)
			if r.randf() < 0.50:
				_add_stack(drops, "glorp_shard", r.randi_range(1, 3))

		"chest":
			if r.randf() < CHEST_GEAR:
				_add_gear(drops, lvl, _roll_rarity("chest", zone_tier, r, CHEST_RARE, 0.90), r, tree_points, zone_tier)
			if r.randf() < 0.65:
				_add_stack(drops, _roll_consumable_id(r), 1)

		_:
			var roll: float = r.randf()
			if roll < 0.06:
				_add_stack(drops, _roll_consumable_id(r), 1)
			elif roll < 0.06 + NORMAL_GEAR:
				_add_gear(drops, lvl, -1, r, tree_points, zone_tier)

	return drops


## Esquirlas sueltas que añade el mundo aparte de roll_enemy_drops. had_drop: ya soltó Esquirlas.
static func roll_world_shards(kind: String, had_drop: bool, rng: RandomNumberGenerator = null) -> int:
	var r: RandomNumberGenerator = _ensure_rng(rng)
	match kind:
		"boss":
			return r.randi_range(10, 20)
		"guardian":
			return 0 if had_drop else r.randi_range(5, 10)
		"chest":
			return r.randi_range(2, 4)
		"champion":
			return 0 if had_drop else r.randi_range(1, 3)
	return r.randi_range(1, 2) if not had_drop and r.randf() < 0.22 else 0


# rare y magic son acumulados: lo que no llega a magic es común.
static func _roll_rarity(source: String, zone_tier: int, rng: RandomNumberGenerator, rare: float, magic: float) -> int:
	if LegendaryOdds.roll(source, zone_tier, rng):
		return GameEnums.ItemRarity.UNIQUE
	var roll: float = rng.randf()
	if roll < rare:
		return GameEnums.ItemRarity.RARE
	return GameEnums.ItemRarity.MAGIC if roll < magic else GameEnums.ItemRarity.COMMON


static func _add_gear(drops: Array[ItemInstance], lvl: int, rarity: int, rng: RandomNumberGenerator, tree_points: Dictionary, zone_tier: int) -> void:
	var it: ItemInstance = generate_item(lvl, rarity, rng, tree_points, zone_tier)
	if it != null:
		drops.append(it)


static func _add_stack(drops: Array[ItemInstance], id: String, quantity: int) -> void:
	var it: ItemInstance = create_instance(id, GameEnums.ItemRarity.COMMON, 1, quantity)
	if it != null:
		drops.append(it)
