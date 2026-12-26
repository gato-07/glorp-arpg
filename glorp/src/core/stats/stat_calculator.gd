class_name StatCalculator
extends RefCounted

const MAX_RESISTANCE: float = 0.75
const MIN_RESISTANCE: float = -0.50


static func get_base_attributes() -> StatBlock:
	var base := StatBlock.new()
	base.strength = 6
	base.dexterity = 6
	base.vitality = 7
	base.intelligence = 6
	base.white_magic = 5
	base.dark_magic = 5
	base.bizarre_tech = 5
	return base


static func compute(
	level: int,
	allocated: StatBlock,
	skill_bonuses: StatBlock,
	equip_bonus: StatBlock,
	weapon_summary: Dictionary
) -> ComputedStats:
	var result := ComputedStats.new()
	var total := get_base_attributes()

	if allocated != null:
		total.add_inplace(allocated)
	if skill_bonuses != null:
		total.add_inplace(skill_bonuses)
	if equip_bonus != null:
		total.add_inplace(equip_bonus)

	result.attributes = total

	var w_min: float = float(weapon_summary.get("min_damage", 4.0))
	var w_max: float = float(weapon_summary.get("max_damage", 7.0))
	var w_speed: float = float(weapon_summary.get("attack_speed", 1.1))
	var w_armor: float = float(weapon_summary.get("armor", 0.0))
	var dual_wield: bool = bool(weapon_summary.get("dual_wield", false))
	var w_avg: float = (w_min + w_max) * 0.5

	result.max_hp = maxf(20.0, 80.0 + float(level) * 12.0 + float(total.vitality) * 14.0 + total.flat_hp)
	result.max_mana = maxf(10.0, 45.0 + float(level) * 5.0 + float(total.intelligence) * 8.0 + float(total.white_magic + total.dark_magic) * 2.0 + total.flat_mana)
	result.hp_regen = 1.0 + float(total.vitality) * 0.15 + float(total.white_magic) * 0.25
	result.mana_regen = 2.0 + float(total.intelligence) * 0.35 + float(total.white_magic + total.dark_magic) * 0.10

	result.physical_damage = maxf(1.0, w_avg + float(total.strength) * 1.8 + total.flat_physical_damage)
	result.white_damage = maxf(0.0, float(total.white_magic) * 2.2 + total.flat_white_damage)
	result.dark_damage = maxf(0.0, float(total.dark_magic) * 2.2 + total.flat_dark_damage)
	result.tech_damage = maxf(0.0, float(total.bizarre_tech) * 2.2 + total.flat_tech_damage)

	var str_bonus: float = float(total.strength) * 1.8 + total.flat_physical_damage
	result.min_damage = maxf(1.0, w_min + str_bonus)
	result.max_damage = maxf(result.min_damage, w_max + str_bonus)

	result.armor = maxf(0.0, 5.0 + float(total.strength) * 1.2 + w_armor + total.flat_armor)
	result.crit_chance = clampf(0.05 + float(total.dexterity) * 0.006 + total.crit_chance_bonus, 0.05, 0.75)
	result.crit_multiplier = 1.65 + float(total.dark_magic) * 0.02
	var dw_speed: float = 0.15 if dual_wield else 0.0
	result.attack_speed = clampf(w_speed + float(total.dexterity) * 0.012 + dw_speed + total.attack_speed_bonus, 0.4, 3.5)
	result.move_speed = clampf(108.0 + float(total.dexterity) * 1.2 + total.move_speed_bonus, 80.0, 210.0)
	result.life_leech = clampf(float(total.dark_magic) * 0.004 + total.life_leech_bonus, 0.0, 0.35)
	result.tech_proc_chance = clampf(float(total.bizarre_tech) * 0.015 + total.tech_proc_bonus, 0.0, 0.75)
	result.cooldown_reduction = clampf(float(total.bizarre_tech) * 0.008 + total.cooldown_reduction_bonus, 0.0, 0.50)

	var armor_mitigation: float = clampf(result.armor / (result.armor + 120.0), 0.0, 0.65)
	result.res_physical = clampf(armor_mitigation + total.res_physical, MIN_RESISTANCE, MAX_RESISTANCE)
	result.res_white = clampf(float(total.dark_magic) * 0.005 + total.res_white, MIN_RESISTANCE, MAX_RESISTANCE)
	result.res_dark = clampf(float(total.white_magic) * 0.008 + total.res_dark, MIN_RESISTANCE, MAX_RESISTANCE)
	result.res_tech = clampf(float(total.intelligence) * 0.005 + total.res_tech, MIN_RESISTANCE, MAX_RESISTANCE)

	return result


static func calculate_incoming_damage(raw_damage: float, damage_type: int, target_stats: ComputedStats) -> float:
	if raw_damage <= 0.0:
		return 0.0
	var res: float = 0.0
	if target_stats != null:
		match damage_type:
			GameEnums.DamageType.PHYSICAL:
				res = target_stats.res_physical
			GameEnums.DamageType.WHITE_MAGIC:
				res = target_stats.res_white
			GameEnums.DamageType.DARK_MAGIC:
				res = target_stats.res_dark
			GameEnums.DamageType.BIZARRE_TECH:
				res = target_stats.res_tech
	res = clampf(res, MIN_RESISTANCE, MAX_RESISTANCE)
	return maxf(1.0, raw_damage * (1.0 - res))
