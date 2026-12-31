class_name StatCalculator
extends RefCounted

const MAX_RESISTANCE: float = 0.75
const MIN_RESISTANCE: float = -0.50

## Peso del golpe de arma: se ataca unas 2,7 veces más despacio que antes y cada golpe hace 2,7
## veces más daño. Las armas ya traen su daño a esta escala en el catálogo; aquí se aplica a lo que
## suman los atributos y los bonos. `physical_damage`, la base de las habilidades, queda aparte.
const ATTACK_WEIGHT: float = 2.7
## Parte de cada escuela que acompaña al golpe de arma. La física pesa más porque es la única que
## vive sobre todo del arma, pero no tanto como para dejar atrás a quien lanza hechizos.
const PHYS_ON_HIT: float = 0.80
const WHITE_ON_HIT: float = 0.45
const DARK_ON_HIT: float = 0.40
const TECH_ON_HIT: float = 0.40

## Destreza de partida: solo acelera la que pasa de aquí.
const BASE_DEXTERITY: int = 6

## Ataques por segundo. El arma pone el ritmo base; destreza, equipo, comida y furias se suman y
## pasan juntos por una curva que nunca llega a MAX_HASTE. Además, nadie pasa de MAX_RATE.
const BASE_RATE: float = 0.23
const MIN_RATE: float = 0.85
const SOFT_RATE: float = 1.9
const MAX_RATE: float = 2.3
const MAX_HASTE: float = 0.60
const RATE_PER_DEX: float = 0.006

## Movimiento: igual, una sola curva para todo lo que acelera (también lo temporal).
const BASE_MOVE: float = 108.0
const MIN_MOVE: float = 80.0
const MAX_MOVE: float = 145.0
const MOVE_PER_DEX: float = 0.30

## Curvas del maná: cuánto suman los atributos y a partir de dónde se frenan.
const MANA_GAIN: float = 55.0
const MANA_EASE: float = 60.0
const REGEN_GAIN: float = 1.6
const REGEN_EASE: float = 2.5

const MAX_COOLDOWN_REDUCTION: float = 0.40
const MAX_LIFE_LEECH: float = 0.04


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


## Rendimiento decreciente: lo primero que sumas cuenta entero y el total nunca llega a `cap`.
static func soft_cap(raw: float, cap: float) -> float:
	return raw if raw <= 0.0 else cap * (1.0 - exp(-raw / cap))


## Ataques por segundo con el ritmo base del arma y todo lo que lo acelera (en ataques/s).
## `temporary` es el factor de las mejoras pasajeras: entra en la misma curva, no la multiplica.
static func attack_rate(base: float, extra: float = 0.0, temporary: float = 1.0) -> float:
	var haste: float = (1.0 + extra / base) * temporary - 1.0
	var rate: float = maxf(MIN_RATE, base * (1.0 + soft_cap(haste, MAX_HASTE)))
	return rate if rate <= SOFT_RATE else SOFT_RATE + soft_cap(rate - SOFT_RATE, MAX_RATE - SOFT_RATE)


## Con dos armas, segundos que espera la otra mano tras un golpe. Cada golpe hace el daño entero de su
## arma; lo que se reparte es el ritmo, para que alternarlas rinda `total` (daño por segundo de la
## ficha) y nunca menos que usar solo la mejor. `hit` y `other` son [daño medio, intervalo].
static func dual_gap(hit: Vector2, other: Vector2, total: float) -> float:
	var goal: float = maxf(total, maxf(hit.x / hit.y, other.x / other.y))
	return (hit.x + other.x) / goal * hit.y / (hit.y + other.y)


## Píxeles por segundo con `extra` sumado a la base. Sin contar Impulso ni saltos.
static func move_rate(extra: float, temporary: float = 1.0) -> float:
	var raw: float = extra + (BASE_MOVE + maxf(0.0, extra)) * (temporary - 1.0)
	return maxf(MIN_MOVE, BASE_MOVE + soft_cap(raw, MAX_MOVE - BASE_MOVE))


## Barra de maná: el nivel pone la base; Inteligencia, magias y equipo suman cada vez menos, sin tope.
static func max_mana_for(level: int, total: StatBlock) -> float:
	var raw: float = float(total.intelligence) * 8.0 + float(total.white_magic + total.dark_magic) * 2.0 + total.flat_mana
	return maxf(10.0, 92.0 + float(level) * 3.2 + _taper(raw, MANA_GAIN, MANA_EASE))


## Maná por segundo. Paga alrededor de un tercio de la rotación completa: el resto sale de la barra.
static func mana_regen_for(level: int, total: StatBlock) -> float:
	var raw: float = float(total.intelligence) * 0.35 + float(total.white_magic + total.dark_magic) * 0.10
	return 3.5 + float(level) * 0.10 + _taper(raw, REGEN_GAIN, REGEN_EASE)


## Rendimiento decreciente sin techo: cada vez que `raw` se dobla suma parecido. Lo negativo resta entero.
static func _taper(raw: float, gain: float, ease_at: float) -> float:
	return raw if raw <= 0.0 else gain * log(1.0 + raw / ease_at)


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

	var w_min: float = float(weapon_summary.get("min_damage", 11.0))
	var w_max: float = float(weapon_summary.get("max_damage", 19.0))
	var w_speed: float = float(weapon_summary.get("attack_speed", 1.1))
	var w_armor: float = float(weapon_summary.get("armor", 0.0))
	var dual_wield: bool = bool(weapon_summary.get("dual_wield", false))
	var w_avg: float = (w_min + w_max) * 0.5

	result.max_hp = maxf(20.0, 80.0 + float(level) * 12.0 + float(total.vitality) * 14.0 + total.flat_hp)
	result.max_mana = max_mana_for(level, total)
	result.hp_regen = 4.0 + float(total.vitality) * 0.5 + float(total.white_magic) * 0.3
	result.mana_regen = mana_regen_for(level, total)

	result.physical_damage = maxf(1.0, w_avg / ATTACK_WEIGHT + float(total.strength) * 1.8 + total.flat_physical_damage)
	result.white_damage = maxf(0.0, float(total.white_magic) * 2.2 + total.flat_white_damage)
	result.dark_damage = maxf(0.0, float(total.dark_magic) * 2.2 + total.flat_dark_damage)
	result.tech_damage = maxf(0.0, float(total.bizarre_tech) * 2.2 + total.flat_tech_damage)

	# Lo que se lee en la ficha es lo que pega el arma, magia incluida.
	var on_hit: float = (float(total.strength) * 1.8 + total.flat_physical_damage) * PHYS_ON_HIT
	on_hit += result.white_damage * WHITE_ON_HIT + result.dark_damage * DARK_ON_HIT + result.tech_damage * TECH_ON_HIT
	on_hit *= float(weapon_summary.get("bonus_weight", 1.0)) # ItemScaling: dos manos y armas lentas
	result.min_damage = maxf(1.0, w_min + on_hit * ATTACK_WEIGHT)
	result.max_damage = maxf(result.min_damage, w_max + on_hit * ATTACK_WEIGHT)

	result.armor = maxf(0.0, 5.0 + float(total.strength) * 1.2 + w_armor + total.flat_armor)
	result.crit_chance = clampf(0.05 + float(total.dexterity) * 0.006 + total.crit_chance_bonus, 0.05, 0.75)
	result.crit_multiplier = 1.65 + float(total.dark_magic) * 0.01
	var dw_speed: float = 0.15 if dual_wield else 0.0
	var agile: float = float(total.dexterity - BASE_DEXTERITY)
	result.attack_speed_base = BASE_RATE + w_speed + dw_speed
	result.attack_speed_extra = agile * RATE_PER_DEX + total.attack_speed_bonus
	result.attack_speed = attack_rate(result.attack_speed_base, result.attack_speed_extra)
	result.move_extra = agile * MOVE_PER_DEX + total.move_speed_bonus
	result.move_speed = move_rate(result.move_extra)
	result.life_leech = maxf(0.0, soft_cap(float(total.dark_magic) * 0.0005 + total.life_leech_bonus, MAX_LIFE_LEECH))
	result.tech_proc_chance = clampf(float(total.bizarre_tech) * 0.015 + total.tech_proc_bonus, 0.0, 0.75)
	result.cooldown_reduction = maxf(0.0, soft_cap(float(total.bizarre_tech - 5) * 0.006 + total.cooldown_reduction_bonus, MAX_COOLDOWN_REDUCTION))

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
