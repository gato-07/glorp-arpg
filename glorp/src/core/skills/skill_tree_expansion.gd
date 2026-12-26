class_name SkillTreeExpansion
extends RefCounted
## Niveles 3 y 4 de los seis árboles. Las cifras de las descripciones van por rango (1/2/3)
## y corresponden a los handlers de src/entities/skills y a PlayerPassives.

const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const DARK: int = GameEnums.DamageType.DARK_MAGIC
const TECH: int = GameEnums.DamageType.BIZARRE_TECH
const PHYS: int = GameEnums.DamageType.PHYSICAL


static func register_all() -> void:
	# CLÉRIGO
	_passive("cleric_retribution", "cleric", "Vidriera Quebrada",
		"Cuando rompen tu escudo, estalla en luz y empuja a los cercanos: 100/125/150% de daño. Máximo una vez por segundo.",
		2, 3, "cleric_vow", WHITE, "shield_retribution")
	_active("cleric_judgment", "cleric", "Juicio del Cénit",
		"Un pilar de luz cae sobre el cursor tras 0.4s: 100/125/150% de daño y aturde 0.8s.",
		2, "cleric_hammer", WHITE, 24.0, 5.5, 190.0)
	_passive("cleric_martyr", "cleric", "Reliquia del Mártir",
		"Un golpe mortal no te mata: recuperas 25/40% de la Vida y eres invulnerable 1.5s. Se recarga en 90/60s.",
		3, 2, "cleric_retribution", WHITE, "last_stand")
	_active("cleric_sanctuary", "cleric", "Suelo Sacrosanto",
		"Consagra el suelo 6s: dentro recuperas 2/3/4% de Vida por segundo y los enemigos arden en luz.",
		3, "cleric_judgment", WHITE, 26.0, 14.0, 58.0)

	# MAGO
	_passive("mage_orbs", "mage", "Satélites Arcanos",
		"1/2/3 orbes orbitan a tu alrededor y golpean lo que tocan. Escalan con Inteligencia.",
		2, 3, "mage_mind", WHITE, "arcane_orbs")
	_active("mage_blizzard", "mage", "Ventisca Cronal",
		"Tormenta helada de 5s en el cursor: daña cada 0.5s y ralentiza 35/45/55%.",
		2, "mage_nova", WHITE, 30.0, 10.0, 190.0)
	_passive("mage_clearcast", "mage", "Lucidez Prismática",
		"Tus críticos tienen 15/25/35% de probabilidad de que la próxima habilidad no cueste maná.",
		3, 3, "mage_orbs", WHITE, "clearcast")
	_active("mage_meteor", "mage", "Meteoro del Astrolabio",
		"Un meteoro cae en 0.75s: 100/125/150% de daño. Los supervivientes arden: un 40% extra en 3s.",
		3, "mage_blizzard", WHITE, 32.0, 7.0, 200.0)

	# BRUJO
	_passive("warlock_blood_magic", "warlock", "Contrato de Hemorragia",
		"Sin maná, pagas lo que falte con Vida (1.5/1.2/0.9 por punto) y esa habilidad pega 15/25/35% más. Nunca te mata.",
		2, 3, "warlock_pact", DARK, "blood_pact")
	_active("warlock_agony", "warlock", "Estigma Voraz",
		"Maldice al enemigo junto al cursor durante 6s. Si muere maldito, el estigma salta a 2/3/4 enemigos.",
		2, "warlock_entropy", DARK, 14.0, 2.0, 190.0)
	_passive("warlock_execute", "warlock", "Siega Final",
		"Tus golpes ejecutan a enemigos por debajo del 10/15/20% de Vida. A un jefe así de herido le haces 15/25/35% más daño.",
		3, 3, "warlock_blood_magic", DARK, "execute")
	_active("warlock_tentacle", "warlock", "Tentáculo del Umbral",
		"Brota un tentáculo 8s: azota al enemigo más cercano (100/125/150% de daño) y lo ralentiza 30%.",
		3, "warlock_agony", DARK, 24.0, 10.0, 150.0)

	# INGENIERO
	_passive("eng_plating", "engineer", "Blindaje Reactivo",
		"Recibes 5/10/15% menos de daño y, al ser golpeado, descargas un arco Tesla al enemigo más cercano (cada 1.5s).",
		2, 3, "eng_coil", TECH, "reactive_plating")
	_active("eng_mines", "engineer", "Minas Percutoras",
		"Siembra 3 minas en el cursor. Duran 12s y explotan en 38/42/46 px cuando un enemigo se acerca. Daño 100/125/150%.",
		2, "eng_turret", TECH, 20.0, 7.0, 130.0)
	_passive("eng_overclock", "engineer", "Reloj Desbocado",
		"Torretas y drones disparan 25/50% más rápido y duran 2/4s más.",
		3, 2, "eng_plating", TECH, "overclock")
	_active("eng_drone", "engineer", "Dron Avispón",
		"Un dron te escolta 14s: dispara al enemigo cercano y te da 6/9/12 de escudo cada 3s.",
		3, "eng_mines", TECH, 28.0, 18.0, 150.0)

	# NINJA
	_passive("ninja_venom", "ninja", "Filo de Cicuta",
		"Tus golpes tienen 25/40/55% de probabilidad de envenenar 4s. Acumula hasta 5 dosis; escala con Destreza.",
		2, 3, "ninja_agility", PHYS, "venom")
	_active("ninja_smoke", "ninja", "Bomba de Hollín",
		"Invisible e intocable 1.5/2/2.5s o hasta golpear; ralentiza 40% alrededor. Ese golpe es crítico con +40/60/80% de daño.",
		2, "ninja_shuriken", PHYS, 18.0, 14.0, 60.0)
	_passive("ninja_evasion", "ninja", "Reflejo de Humo",
		"8/14/20% de probabilidad de esquivar un golpe. Al esquivar, el Impulso se recarga.",
		3, 3, "ninja_venom", PHYS, "evasion")
	_active("ninja_rush", "ninja", "Senda de Cuchillas",
		"Atraviesas a los enemigos cortando todo a tu paso (daño 100/125/150%). Si matas a alguno, se recarga al instante.",
		3, "ninja_smoke", PHYS, 14.0, 5.0, 120.0)

	# ORCO
	_passive("orc_bleed", "orc", "Hacha Carnicera",
		"Tus críticos físicos abren una hemorragia: 40/60/80% del golpe como daño extra en 4s.",
		2, 3, "orc_thick_skin", PHYS, "bleed")
	_active("orc_leap", "orc", "Salto Demoledor",
		"Saltas hasta el cursor sin recibir daño y aplastas la zona (daño 100/125/150%): empuja y ralentiza 50% durante 2/2.5/3s.",
		2, "orc_warcry", PHYS, 16.0, 7.0, 140.0)
	_passive("orc_frenzy", "orc", "Festín de Cráneos",
		"Cada muerte da 4/6/8% de vel. de ataque y 2/3/4% de movimiento durante 5s. Acumula hasta 5.",
		3, 3, "orc_bleed", PHYS, "kill_frenzy")
	_active("orc_totem", "orc", "Tótem de Guerra",
		"Clava un tótem 10s. Cerca de él haces 15/25/35% más daño y recuperas 2% de Vida por segundo.",
		3, "orc_leap", PHYS, 22.0, 16.0, 84.0)


static func _required_points(tier: int) -> int:
	return 3 if tier <= 2 else 5


static func _active(id: String, tree_id: String, title: String, desc: String, tier: int, req: String, dmg_type: int, mana: float, cd: float, range_px: float) -> void:
	var reqs: Array[String] = [req]
	SkillTreeDatabase.register_node(tree_id, SkillTreeDatabase._make_active_node(
		id, tree_id, title, desc, "skill_" + id, tier, 2, 3, reqs, _required_points(tier), dmg_type, mana, cd, 1.0, range_px))


static func _passive(id: String, tree_id: String, title: String, desc: String, tier: int, max_rank: int, req: String, dmg_type: int, tag: String) -> void:
	var reqs: Array[String] = [req]
	SkillTreeDatabase.register_node(tree_id, SkillTreeDatabase._make_passive_node(
		id, tree_id, title, desc, "skill_" + id, tier, 0, max_rank, reqs, _required_points(tier), dmg_type, StatBlock.new(), tag))
