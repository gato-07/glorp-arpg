class_name AffixDatabase
extends RefCounted

## Las cifras de cada afijo son proporciones: el tamaño final sale del nivel, la ranura, la rareza y
## cuántos afijos lleva la pieza (ver ItemScaling.affix_bonuses).

static var _by_id: Dictionary = {}


## Afijo del catálogo o null. Es compartido: no hay que modificarlo.
static func by_id(id: String) -> AffixData:
	if _by_id.is_empty():
		for a: AffixData in get_prefixes() + get_suffixes():
			_by_id[a.id] = a
	return _by_id.get(id) as AffixData


static func _make_affix(
	id: String,
	display_name: String,
	is_prefix: bool,
	school: int,
	bonuses: StatBlock
) -> AffixData:
	var a: AffixData = AffixData.new()
	a.id = id
	a.display_name = display_name
	a.is_prefix = is_prefix
	a.school = school
	a.bonuses = bonuses
	var lines: Array[String] = bonuses.get_summary_lines()
	a.summary_text = ", ".join(PackedStringArray(lines))
	return a


static func get_prefixes() -> Array[AffixData]:
	var list: Array[AffixData] = []

	# Fuego y escarcha
	list.append(_make_affix("prefix_ember", "Ígneo", true, GameEnums.DamageType.PHYSICAL, StatBlock.from_dict(
		{"flat_physical_damage": 5.0, "crit_chance_bonus": 0.02})))
	list.append(_make_affix("prefix_frost", "Gélido", true, GameEnums.DamageType.WHITE_MAGIC, StatBlock.from_dict(
		{"flat_white_damage": 5.0, "res_physical": 0.03})))

	# Físico
	var p_brutal: StatBlock = StatBlock.new()
	p_brutal.flat_physical_damage = 4.0
	p_brutal.strength = 2
	list.append(_make_affix("prefix_brutal", "Brutal", true, GameEnums.DamageType.PHYSICAL, p_brutal))

	var p_armored: StatBlock = StatBlock.new()
	p_armored.flat_armor = 12.0
	p_armored.vitality = 1
	p_armored.res_physical = 0.04
	list.append(_make_affix("prefix_armored", "Acorazado", true, GameEnums.DamageType.PHYSICAL, p_armored))

	var p_iron: StatBlock = StatBlock.new()
	p_iron.strength = 1
	p_iron.flat_hp = 20.0
	list.append(_make_affix("prefix_iron", "Férreo", true, GameEnums.DamageType.PHYSICAL, p_iron))

	# Magia Blanca
	var p_sacred: StatBlock = StatBlock.new()
	p_sacred.white_magic = 2
	p_sacred.flat_white_damage = 4.0
	p_sacred.res_dark = 0.05
	list.append(_make_affix("prefix_sacred", "Sacro", true, GameEnums.DamageType.WHITE_MAGIC, p_sacred))

	var p_radiant: StatBlock = StatBlock.new()
	p_radiant.white_magic = 2
	p_radiant.flat_hp = 16.0
	p_radiant.flat_mana = 14.0
	list.append(_make_affix("prefix_radiant", "Radiante", true, GameEnums.DamageType.WHITE_MAGIC, p_radiant))

	var p_albo: StatBlock = StatBlock.new()
	p_albo.white_magic = 1
	p_albo.intelligence = 2
	p_albo.res_white = 0.05
	list.append(_make_affix("prefix_dawnbound", "Albo", true, GameEnums.DamageType.WHITE_MAGIC, p_albo))

	# Magia Oscura
	var p_abyssal: StatBlock = StatBlock.new()
	p_abyssal.dark_magic = 2
	p_abyssal.flat_dark_damage = 5.0
	p_abyssal.life_leech_bonus = 0.02
	list.append(_make_affix("prefix_abyssal", "Abisal", true, GameEnums.DamageType.DARK_MAGIC, p_abyssal))

	var p_corrupt: StatBlock = StatBlock.new()
	p_corrupt.dark_magic = 2
	p_corrupt.crit_chance_bonus = 0.03
	p_corrupt.flat_dark_damage = 3.0
	list.append(_make_affix("prefix_corrupt", "Corrupto", true, GameEnums.DamageType.DARK_MAGIC, p_corrupt))

	var p_umbral: StatBlock = StatBlock.new()
	p_umbral.dark_magic = 1
	p_umbral.res_white = 0.05
	p_umbral.flat_mana = 16.0
	list.append(_make_affix("prefix_umbral", "Umbrío", true, GameEnums.DamageType.DARK_MAGIC, p_umbral))

	# Tech Bizarra
	var p_tesla: StatBlock = StatBlock.new()
	p_tesla.bizarre_tech = 2
	p_tesla.flat_tech_damage = 5.0
	p_tesla.tech_proc_bonus = 0.05
	list.append(_make_affix("prefix_tesla", "Tesla", true, GameEnums.DamageType.BIZARRE_TECH, p_tesla))

	var p_biomech: StatBlock = StatBlock.new()
	p_biomech.bizarre_tech = 2
	p_biomech.attack_speed_bonus = 0.08
	p_biomech.vitality = 1
	list.append(_make_affix("prefix_biomech", "Biomecánico", true, GameEnums.DamageType.BIZARRE_TECH, p_biomech))

	var p_kinetic: StatBlock = StatBlock.new()
	p_kinetic.bizarre_tech = 1
	p_kinetic.move_speed_bonus = 8.0
	p_kinetic.cooldown_reduction_bonus = 0.04
	list.append(_make_affix("prefix_kinetic", "Cinético", true, GameEnums.DamageType.BIZARRE_TECH, p_kinetic))

	# Ninja / Orc / Bizarros (RoR2)
	var p_shadow: StatBlock = StatBlock.new()
	p_shadow.dexterity = 2
	p_shadow.dark_magic = 1
	p_shadow.crit_chance_bonus = 0.035
	p_shadow.flat_dark_damage = 3.0
	list.append(_make_affix("prefix_shadow", "Sombrío", true, GameEnums.DamageType.DARK_MAGIC, p_shadow))

	var p_fierce: StatBlock = StatBlock.new()
	p_fierce.strength = 2
	p_fierce.flat_physical_damage = 5.0
	p_fierce.attack_speed_bonus = 0.06
	list.append(_make_affix("prefix_fierce", "Feroz", true, GameEnums.DamageType.PHYSICAL, p_fierce))

	var p_hyperbolic: StatBlock = StatBlock.new()
	p_hyperbolic.bizarre_tech = 2
	p_hyperbolic.move_speed_bonus = 10.0
	p_hyperbolic.tech_proc_bonus = 0.06
	list.append(_make_affix("prefix_hyperbolic", "Hiperbólico", true, GameEnums.DamageType.BIZARRE_TECH, p_hyperbolic))

	var p_viscous: StatBlock = StatBlock.new()
	p_viscous.vitality = 1
	p_viscous.dark_magic = 2
	p_viscous.life_leech_bonus = 0.025
	p_viscous.flat_hp = 14.0
	list.append(_make_affix("prefix_viscous", "Viscoso", true, GameEnums.DamageType.DARK_MAGIC, p_viscous))

	return list


static func get_suffixes() -> Array[AffixData]:
	var list: Array[AffixData] = []

	# Fuego y escarcha
	list.append(_make_affix("suffix_pyre", "de la Pira", false, GameEnums.DamageType.PHYSICAL, StatBlock.from_dict(
		{"strength": 2, "flat_physical_damage": 3.0})))
	list.append(_make_affix("suffix_winter", "del Invierno", false, GameEnums.DamageType.WHITE_MAGIC, StatBlock.from_dict(
		{"flat_mana": 18.0, "res_white": 0.06})))

	# Físico
	var s_titan: StatBlock = StatBlock.new()
	s_titan.strength = 2
	s_titan.flat_hp = 18.0
	list.append(_make_affix("suffix_titan", "del Titán", false, GameEnums.DamageType.PHYSICAL, s_titan))

	var s_precision: StatBlock = StatBlock.new()
	s_precision.dexterity = 2
	s_precision.crit_chance_bonus = 0.035
	list.append(_make_affix("suffix_precision", "de Precisión", false, GameEnums.DamageType.PHYSICAL, s_precision))

	var s_bastion: StatBlock = StatBlock.new()
	s_bastion.flat_armor = 10.0
	s_bastion.vitality = 2
	list.append(_make_affix("suffix_bastion", "del Bastión", false, GameEnums.DamageType.PHYSICAL, s_bastion))

	# Magia Blanca
	var s_aether: StatBlock = StatBlock.new()
	s_aether.white_magic = 2
	s_aether.flat_mana = 18.0
	s_aether.res_dark = 0.05
	list.append(_make_affix("suffix_aether", "del Aether", false, GameEnums.DamageType.WHITE_MAGIC, s_aether))

	var s_dawn: StatBlock = StatBlock.new()
	s_dawn.white_magic = 2
	s_dawn.flat_white_damage = 4.0
	s_dawn.flat_hp = 14.0
	list.append(_make_affix("suffix_dawn", "del Alba", false, GameEnums.DamageType.WHITE_MAGIC, s_dawn))

	var s_halo: StatBlock = StatBlock.new()
	s_halo.intelligence = 2
	s_halo.white_magic = 1
	s_halo.res_white = 0.05
	list.append(_make_affix("suffix_halo", "del Nimbo", false, GameEnums.DamageType.WHITE_MAGIC, s_halo))

	# Magia Oscura
	var s_void: StatBlock = StatBlock.new()
	s_void.dark_magic = 2
	s_void.flat_dark_damage = 4.0
	s_void.res_dark = 0.05
	list.append(_make_affix("suffix_void", "del Vacío", false, GameEnums.DamageType.DARK_MAGIC, s_void))

	var s_sanguine: StatBlock = StatBlock.new()
	s_sanguine.life_leech_bonus = 0.025
	s_sanguine.dark_magic = 1
	s_sanguine.flat_hp = 15.0
	list.append(_make_affix("suffix_sanguine", "del Sanguinario", false, GameEnums.DamageType.DARK_MAGIC, s_sanguine))

	var s_eclipse: StatBlock = StatBlock.new()
	s_eclipse.crit_chance_bonus = 0.03
	s_eclipse.dark_magic = 2
	s_eclipse.intelligence = 1
	list.append(_make_affix("suffix_eclipse", "del Eclipse", false, GameEnums.DamageType.DARK_MAGIC, s_eclipse))

	# Tech Bizarra
	var s_capacitor: StatBlock = StatBlock.new()
	s_capacitor.bizarre_tech = 2
	s_capacitor.cooldown_reduction_bonus = 0.045
	s_capacitor.flat_mana = 15.0
	list.append(_make_affix("suffix_capacitor", "del Condensador", false, GameEnums.DamageType.BIZARRE_TECH, s_capacitor))

	var s_overload: StatBlock = StatBlock.new()
	s_overload.flat_tech_damage = 5.0
	s_overload.tech_proc_bonus = 0.055
	s_overload.attack_speed_bonus = 0.06
	list.append(_make_affix("suffix_overload", "de Sobrecarga", false, GameEnums.DamageType.BIZARRE_TECH, s_overload))

	var s_synapse: StatBlock = StatBlock.new()
	s_synapse.bizarre_tech = 1
	s_synapse.res_tech = 0.06
	s_synapse.dexterity = 2
	list.append(_make_affix("suffix_synapse", "de Sinapsis", false, GameEnums.DamageType.BIZARRE_TECH, s_synapse))

	# Ninja / Orc / Bizarros (RoR2)
	var s_shadow: StatBlock = StatBlock.new()
	s_shadow.dexterity = 2
	s_shadow.crit_chance_bonus = 0.035
	s_shadow.move_speed_bonus = 8.0
	list.append(_make_affix("suffix_shadow", "de la Sombra", false, GameEnums.DamageType.DARK_MAGIC, s_shadow))

	var s_phantom_blade: StatBlock = StatBlock.new()
	s_phantom_blade.dexterity = 2
	s_phantom_blade.attack_speed_bonus = 0.09
	s_phantom_blade.flat_dark_damage = 4.0
	list.append(_make_affix("suffix_phantom_blade", "del Filo Fantasma", false, GameEnums.DamageType.DARK_MAGIC, s_phantom_blade))

	var s_fury: StatBlock = StatBlock.new()
	s_fury.strength = 2
	s_fury.attack_speed_bonus = 0.07
	s_fury.flat_physical_damage = 4.0
	list.append(_make_affix("suffix_fury", "de Furia", false, GameEnums.DamageType.PHYSICAL, s_fury))

	var s_berserker: StatBlock = StatBlock.new()
	s_berserker.strength = 3
	s_berserker.life_leech_bonus = 0.02
	s_berserker.crit_chance_bonus = 0.03
	list.append(_make_affix("suffix_berserker", "del Berserker", false, GameEnums.DamageType.PHYSICAL, s_berserker))

	var s_fungus: StatBlock = StatBlock.new()
	s_fungus.vitality = 2
	s_fungus.white_magic = 2
	s_fungus.flat_hp = 24.0
	list.append(_make_affix("suffix_fungus", "del Hongo", false, GameEnums.DamageType.WHITE_MAGIC, s_fungus))

	var s_plasma: StatBlock = StatBlock.new()
	s_plasma.bizarre_tech = 2
	s_plasma.flat_tech_damage = 6.0
	s_plasma.cooldown_reduction_bonus = 0.04
	list.append(_make_affix("suffix_plasma", "del Plasma", false, GameEnums.DamageType.BIZARRE_TECH, s_plasma))

	return list


## Un afijo para `item`, que llevará `count` en total.
static func roll_affix(
	is_prefix: bool,
	item: ItemInstance,
	count: int,
	rng: RandomNumberGenerator,
	exclude_ids: Array[String] = [],
	preferred_school: int = -1
) -> AffixData:
	var r: RandomNumberGenerator = rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var full_pool: Array[AffixData] = get_prefixes() if is_prefix else get_suffixes()
	var filtered: Array[AffixData] = []
	for candidate: AffixData in full_pool:
		if not exclude_ids.has(candidate.id):
			filtered.append(candidate)

	var pool: Array[AffixData] = filtered if filtered.size() > 0 else full_pool
	var picked: AffixData = pool[0]
	if preferred_school >= 0:
		var total_weight: float = 0.0
		var weights: Array[float] = []
		for candidate: AffixData in pool:
			var w: float = 2.5 if candidate.school == preferred_school else 1.0
			weights.append(w)
			total_weight += w
		var pick: float = r.randf() * total_weight
		var acc: float = 0.0
		for i: int in range(pool.size()):
			acc += weights[i]
			if pick <= acc:
				picked = pool[i]
				break
	else:
		picked = pool[r.randi_range(0, pool.size() - 1)]

	var roll: float = r.randf_range(ItemScaling.ROLL_MIN, 1.0)
	return _make_affix(picked.id, picked.display_name, picked.is_prefix, picked.school,
		ItemScaling.affix_bonuses(picked.bonuses, item.base_data, item.rarity, item.item_level, count, roll))
