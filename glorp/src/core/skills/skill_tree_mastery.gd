class_name SkillTreeMastery
extends RefCounted
## Tercera tanda de nodos: por árbol, una activa temprana (nivel 1), una pasiva de maestría
## (nivel 3) y una activa culminante (nivel 4). Cifras por rango (1/2/3), en src/entities/skills.

const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const DARK: int = GameEnums.DamageType.DARK_MAGIC
const TECH: int = GameEnums.DamageType.BIZARRE_TECH
const PHYS: int = GameEnums.DamageType.PHYSICAL


static func register_all() -> void:
	# CLÉRIGO
	_early("cleric_guard", "cleric", "Voto de Represalia",
		"Guardia de 1/1.25/1.5s que bloquea todo golpe. Cada bloqueo devuelve un estallido de luz, aturde 0.6s y da 6/8/10% de tu Vida como escudo.",
		"cleric_aegis", WHITE, 14.0, 7.0, 78.0)
	_mastery("cleric_chalice", "cleric", "Cáliz Rebosante",
		"La curación que sobra con la Vida llena se convierte en escudo: 30/45/60% de lo desperdiciado.",
		"cleric_consecration", WHITE, "overheal")
	_capstone("cleric_chains", "cleric", "Cadenas de Penitencia",
		"Encadena a 4/5/6 enemigos durante 6s y los ralentiza 25%. El daño que sufre uno lo sufren también los demás al 12/16/20%.",
		"cleric_sanctuary", WHITE, 30.0, 12.0, 130.0)

	# MAGO
	_early("mage_blink", "mage", "Reflejo Quebrado",
		"Te teletransportas al cursor. Tu reflejo se queda atrás y a los 0.8s estalla en cristales: daña y congela 0.5/0.7/0.9s.",
		"mage_bolt", WHITE, 16.0, 6.0, 130.0)
	_mastery("mage_brittle", "mage", "Escarcha Quebradiza",
		"Haces 12/20/28% más daño a enemigos ralentizados o congelados, venga de donde venga el frío.",
		"mage_echo", WHITE, "brittle")
	_capstone("mage_singularity", "mage", "Singularidad del Astrolabio",
		"Un pozo de gravedad arrastra a los enemigos 2.5s y luego implosiona: 100/125/150% de daño. A los jefes no los mueve.",
		"mage_meteor", WHITE, 34.0, 14.0, 180.0)

	# BRUJO
	_early("warlock_debt", "warlock", "Pagaré del Abismo",
		"Marca 4s al enemigo junto al cursor. Al vencer o morir estalla: daño base más 35/45/55% de todo lo que sufrió marcado.",
		"warlock_lance", DARK, 16.0, 6.0, 190.0)
	_mastery("warlock_misery", "warlock", "Miseria Compuesta",
		"Haces 5/8/11% más daño por cada mal distinto del enemigo: estigma, quemadura, veneno y hemorragia.",
		"warlock_harvest", DARK, "misery")
	_capstone("warlock_avatar", "warlock", "Avatar del Umbral",
		"8s transformado: tus golpes hacen 20/30/40% más y un aura drena a los cercanos para curarte. Pierdes 2% de Vida por segundo. Cada muerte lo alarga 0.5s.",
		"warlock_tentacle", DARK, 34.0, 22.0, 58.0)

	# INGENIERO
	_early("eng_hook", "engineer", "Arpón Magnético",
		"Lanza un arpón: trae al primer enemigo y lo aturde 0.6/0.8/1s. Si se clava en un muro o un jefe, te arrastra a ti.",
		"eng_tesla", TECH, 14.0, 6.0, 170.0)
	_mastery("eng_hive", "engineer", "Protocolo Colmena",
		"Haces 3/5/7% más daño por cada aparato activo: torretas, drones, minas y vallas. Cuenta hasta 5.",
		"eng_swarm", TECH, "hive")
	_capstone("eng_fence", "engineer", "Valla Tesla",
		"Levanta 7s una valla eléctrica cruzada ante ti: electrocuta (daño 100/125/150%) y rechaza a quien la toca, y detiene los proyectiles enemigos.",
		"eng_drone", TECH, 28.0, 13.0, 78.0)

	# NINJA
	_early("ninja_swap", "ninja", "Permuta Sombría",
		"Cambias tu sitio con el enemigo del cursor, que queda aturdido 0.6/0.8/1s sobre una bomba. A un jefe le apareces detrás.",
		"ninja_clones", PHYS, 16.0, 7.0, 160.0)
	_mastery("ninja_first_cut", "ninja", "Primer Filo",
		"Haces 20/35/50% más daño a enemigos con más del 90% de su Vida.",
		"ninja_ambush", PHYS, "first_cut")
	_capstone("ninja_thousand", "ninja", "Danza de las Mil Sombras",
		"Intocable, saltas de enemigo en enemigo dando 6/8/10 tajos y vuelves al punto de partida.",
		"ninja_rush", PHYS, 34.0, 16.0, 115.0)

	# ORCO
	_early("orc_fissure", "orc", "Grieta Sísmica",
		"Agrietas el suelo en línea: las erupciones avanzan 150 px, dañan (100/125/150%) y aturden 0.5/0.7/0.9s.",
		"orc_whirlwind", PHYS, 18.0, 6.0, 150.0)
	_mastery("orc_grudge", "orc", "Rencor",
		"Cada golpe que recibes te da 4/6/8% de daño durante 5s. Acumula hasta 5.",
		"orc_bloodfury", PHYS, "grudge")
	_capstone("orc_undying", "orc", "Negarse a Morir",
		"Durante 5/6/7s tu Vida no baja de 1. Al acabar ruges: devuelves 60/80/100% del daño sufrido a los cercanos y curas 15% de Vida.",
		"orc_totem", PHYS, 26.0, 24.0, 84.0)


static func _active(id: String, tree_id: String, title: String, desc: String, tier: int, points: int, req: String, dmg_type: int, mana: float, cd: float, range_px: float) -> void:
	var reqs: Array[String] = [req]
	SkillTreeDatabase.register_node(tree_id, SkillTreeDatabase._make_active_node(
		id, tree_id, title, desc, "skill_" + id, tier, 1, 3, reqs, points, dmg_type, mana, cd, 1.0, range_px))


static func _early(id: String, tree_id: String, title: String, desc: String, req: String, dmg_type: int, mana: float, cd: float, range_px: float) -> void:
	_active(id, tree_id, title, desc, 1, 1, req, dmg_type, mana, cd, range_px)


static func _capstone(id: String, tree_id: String, title: String, desc: String, req: String, dmg_type: int, mana: float, cd: float, range_px: float) -> void:
	_active(id, tree_id, title, desc, 4, 8, req, dmg_type, mana, cd, range_px)


static func _mastery(id: String, tree_id: String, title: String, desc: String, req: String, dmg_type: int, tag: String) -> void:
	var reqs: Array[String] = [req]
	SkillTreeDatabase.register_node(tree_id, SkillTreeDatabase._make_passive_node(
		id, tree_id, title, desc, "skill_" + id, 3, 1, 3, reqs, 5, dmg_type, StatBlock.new(), tag))
