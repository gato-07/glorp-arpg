class_name StatBlock
extends RefCounted

# Atributos primarios
var strength: int = 0
var dexterity: int = 0
var vitality: int = 0
var intelligence: int = 0
var white_magic: int = 0
var dark_magic: int = 0
var bizarre_tech: int = 0

# Bonos planos / porcentuales
var flat_hp: float = 0.0
var flat_mana: float = 0.0
var flat_armor: float = 0.0
var flat_physical_damage: float = 0.0
var flat_white_damage: float = 0.0
var flat_dark_damage: float = 0.0
var flat_tech_damage: float = 0.0
var crit_chance_bonus: float = 0.0
var attack_speed_bonus: float = 0.0
var move_speed_bonus: float = 0.0
var life_leech_bonus: float = 0.0
var tech_proc_bonus: float = 0.0
var cooldown_reduction_bonus: float = 0.0
var res_physical: float = 0.0
var res_white: float = 0.0
var res_dark: float = 0.0
var res_tech: float = 0.0
## Parte extra de experiencia (0.22 = 22 %). Solo la da la comida de Moraga: from_dict la ignora,
## así que no entra por afijos, partidas guardadas ni red, y GameState solo la lee de las mejoras.
var xp_gain_bonus: float = 0.0


func duplicate_block() -> StatBlock:
	var copy := StatBlock.new()
	copy.strength = strength
	copy.dexterity = dexterity
	copy.vitality = vitality
	copy.intelligence = intelligence
	copy.white_magic = white_magic
	copy.dark_magic = dark_magic
	copy.bizarre_tech = bizarre_tech

	copy.flat_hp = flat_hp
	copy.flat_mana = flat_mana
	copy.flat_armor = flat_armor
	copy.flat_physical_damage = flat_physical_damage
	copy.flat_white_damage = flat_white_damage
	copy.flat_dark_damage = flat_dark_damage
	copy.flat_tech_damage = flat_tech_damage
	copy.crit_chance_bonus = crit_chance_bonus
	copy.attack_speed_bonus = attack_speed_bonus
	copy.move_speed_bonus = move_speed_bonus
	copy.life_leech_bonus = life_leech_bonus
	copy.tech_proc_bonus = tech_proc_bonus
	copy.cooldown_reduction_bonus = cooldown_reduction_bonus
	copy.res_physical = res_physical
	copy.res_white = res_white
	copy.res_dark = res_dark
	copy.res_tech = res_tech
	copy.xp_gain_bonus = xp_gain_bonus
	return copy


func add_inplace(other: StatBlock) -> void:
	if other == null:
		return
	strength += other.strength
	dexterity += other.dexterity
	vitality += other.vitality
	intelligence += other.intelligence
	white_magic += other.white_magic
	dark_magic += other.dark_magic
	bizarre_tech += other.bizarre_tech

	flat_hp += other.flat_hp
	flat_mana += other.flat_mana
	flat_armor += other.flat_armor
	flat_physical_damage += other.flat_physical_damage
	flat_white_damage += other.flat_white_damage
	flat_dark_damage += other.flat_dark_damage
	flat_tech_damage += other.flat_tech_damage
	crit_chance_bonus += other.crit_chance_bonus
	attack_speed_bonus += other.attack_speed_bonus
	move_speed_bonus += other.move_speed_bonus
	life_leech_bonus += other.life_leech_bonus
	tech_proc_bonus += other.tech_proc_bonus
	cooldown_reduction_bonus += other.cooldown_reduction_bonus
	res_physical += other.res_physical
	res_white += other.res_white
	res_dark += other.res_dark
	res_tech += other.res_tech
	xp_gain_bonus += other.xp_gain_bonus


func get_attr(key: String) -> int:
	match key:
		"strength":
			return strength
		"dexterity":
			return dexterity
		"vitality":
			return vitality
		"intelligence":
			return intelligence
		"white_magic":
			return white_magic
		"dark_magic":
			return dark_magic
		"bizarre_tech":
			return bizarre_tech
		_:
			return 0


func add_attr(key: String, delta: int) -> void:
	match key:
		"strength":
			strength += delta
		"dexterity":
			dexterity += delta
		"vitality":
			vitality += delta
		"intelligence":
			intelligence += delta
		"white_magic":
			white_magic += delta
		"dark_magic":
			dark_magic += delta
		"bizarre_tech":
			bizarre_tech += delta


## Único sitio que convierte los bonos en texto: tarjetas de objeto, carta de Moraga y efectos.
func get_summary_lines() -> Array[String]:
	var lines: Array[String] = []
	if strength != 0:
		lines.append("%+d Fuerza" % strength)
	if dexterity != 0:
		lines.append("%+d Destreza" % dexterity)
	if vitality != 0:
		lines.append("%+d Vitalidad" % vitality)
	if intelligence != 0:
		lines.append("%+d Inteligencia" % intelligence)
	if white_magic != 0:
		lines.append("%+d Magia Blanca" % white_magic)
	if dark_magic != 0:
		lines.append("%+d Magia Oscura" % dark_magic)
	if bizarre_tech != 0:
		lines.append("%+d Tech Bizarra" % bizarre_tech)

	if flat_hp != 0.0:
		lines.append("%+d Vida" % int(round(flat_hp)))
	if flat_mana != 0.0:
		lines.append("%+d Maná" % int(round(flat_mana)))
	if flat_armor != 0.0:
		lines.append("%+d Armadura" % int(round(flat_armor)))
	if flat_physical_damage != 0.0:
		lines.append("%+d Daño Físico" % int(round(flat_physical_damage)))
	if flat_white_damage != 0.0:
		lines.append("%+d Daño Blanco" % int(round(flat_white_damage)))
	if flat_dark_damage != 0.0:
		lines.append("%+d Daño Oscuro" % int(round(flat_dark_damage)))
	if flat_tech_damage != 0.0:
		lines.append("%+d Daño Tech" % int(round(flat_tech_damage)))
	if crit_chance_bonus != 0.0:
		lines.append("%+.1f%% Crítico" % (crit_chance_bonus * 100.0))
	if attack_speed_bonus != 0.0:
		lines.append("%+.2f Vel. Ataque" % attack_speed_bonus)
	if move_speed_bonus != 0.0:
		lines.append("%+d Vel. Movimiento" % int(round(move_speed_bonus)))
	if life_leech_bonus != 0.0:
		lines.append("%+.1f%% Robo de Vida" % (life_leech_bonus * 100.0))
	if tech_proc_bonus != 0.0:
		lines.append("%+.1f%% Proc Tech" % (tech_proc_bonus * 100.0))
	if cooldown_reduction_bonus != 0.0:
		lines.append("%+.1f%% Red. Enfriamiento" % (cooldown_reduction_bonus * 100.0))
	if res_physical != 0.0:
		lines.append("%+.1f%% Res. Física" % (res_physical * 100.0))
	if res_white != 0.0:
		lines.append("%+.1f%% Res. Blanca" % (res_white * 100.0))
	if res_dark != 0.0:
		lines.append("%+.1f%% Res. Oscura" % (res_dark * 100.0))
	if res_tech != 0.0:
		lines.append("%+.1f%% Res. Tech" % (res_tech * 100.0))
	if xp_gain_bonus != 0.0:
		lines.append("%+d%% Ganancia de XP" % roundi(xp_gain_bonus * 100.0))
	return lines


## Solo guarda los campos distintos de cero.
func to_dict() -> Dictionary:
	var d: Dictionary = {}
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and float(get(p["name"])) != 0.0:
			d[p["name"]] = get(p["name"])
	return d


static func from_dict(d: Dictionary) -> StatBlock:
	var b := StatBlock.new()
	for p: Dictionary in b.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and p["name"] != "xp_gain_bonus" and d.has(p["name"]):
			b.set(p["name"], int(d[p["name"]]) if int(p["type"]) == TYPE_INT else float(d[p["name"]]))
	return b
