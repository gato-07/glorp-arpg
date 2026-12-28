class_name SkillTreeUltimate
extends RefCounted
## Cuarta tanda de nodos: por árbol, una segunda culminante (nivel 4, compite con la primera) y,
## en cuatro de ellos, un bufo activo. Cifras por rango (1/2/3), en src/entities/skills.

const CAPSTONE_POINTS: int = 10
const BUFF_POINTS: int = 4

const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const DARK: int = GameEnums.DamageType.DARK_MAGIC
const TECH: int = GameEnums.DamageType.BIZARRE_TECH
const PHYS: int = GameEnums.DamageType.PHYSICAL


static func register_all() -> void:
	# CLÉRIGO
	_capstone("cleric_bell", "cleric", "Campana del Gozo",
		"Tañe 3 veces: daña según tu Magia Blanca (100/125/150%) y aturde. Cura 1.5/2/2.5% de Vida y da +10/12/15% de daño blanco 6s, también a aliados.",
		"cleric_sanctuary", WHITE, 170.0)
	_buff("cleric_choir", "cleric", "Coro del Gozo",
		"8s: cada 4 golpes tuyos sueltan una onda que daña y te da 3/4/5% de Vida como escudo, también a los aliados cercanos.",
		"cleric_aegis", WHITE, 80.0)

	# MAGO
	_capstone("mage_prism", "mage", "Rayo Prismático",
		"2.4s de rayo continuo que sigue al cursor. Quema más cuanto más insistes en el mismo enemigo, hasta un 60%. Daño 100/125/150%.",
		"mage_meteor", WHITE, 190.0)
	_buff("mage_twin", "mage", "Proyección del Espíritu",
		"10s: tu doble repite tus próximas 2/3/3 habilidades de ataque con el 45/45/60% del daño. No copia las culminantes.",
		"mage_bolt", WHITE, 40.0)

	# BRUJO
	_capstone("warlock_maw", "warlock", "Fauces del Vertedero",
		"Se abre una boca en el suelo que atrae y muerde 3 veces. Hace hasta un 60/80/100% más a los malheridos; cada devorado te cura.",
		"warlock_tentacle", DARK, 180.0)

	# INGENIERO
	_capstone("eng_express", "engineer", "Expreso Errante",
		"Viajas en un tren 280 px hacia el cursor: arrolla a cada enemigo una vez y revienta al final. Daño 100/125/150%. Impulso para bajarte.",
		"eng_drone", TECH, 280.0)
	_buff("eng_battery", "engineer", "Batería Glórpica de Campo",
		"10/11/12s: cerca de ella corres un 12/15/18% más y torretas y drones disparan un 25/35/45% más rápido. Potencia minas y vallas.",
		"eng_tesla", TECH, 70.0)

	# NINJA
	_capstone("ninja_onecut", "ninja", "Corte Dimensional",
		"Un tajo de 170 px paraliza 0.8s a los alcanzados y entonces se abren las heridas: daño 100/125/150%, repartido entre todos.",
		"ninja_rush", PHYS, 170.0)
	_buff("ninja_step", "ninja", "Paso de la Muerte",
		"3s: tus próximos 4/5/6 Impulsos se recargan casi al instante y marcan a quien cruzas. Al acabar, las marcas estallan.",
		"ninja_clones", PHYS, 40.0)

	# ORCO
	_capstone("orc_boulder", "orc", "Roca Madre",
		"Arrancas un peñasco y lo lanzas al cursor (100/125/150% de daño). Rebota 3/4/5 veces con el 45%, buscando otros enemigos.",
		"orc_totem", PHYS, 170.0)


static func _capstone(id: String, tree_id: String, title: String, desc: String, req: String, dmg_type: int, range_px: float) -> void:
	_active(id, tree_id, title, desc, 4, 2, CAPSTONE_POINTS, req, dmg_type, range_px)


static func _buff(id: String, tree_id: String, title: String, desc: String, req: String, dmg_type: int, range_px: float) -> void:
	_active(id, tree_id, title, desc, 0, 0, BUFF_POINTS, req, dmg_type, range_px)


static func _active(id: String, tree_id: String, title: String, desc: String, tier: int, col: int, points: int, req: String, dmg_type: int, range_px: float) -> void:
	var reqs: Array[String] = [req]
	SkillTreeDatabase.register_node(tree_id, SkillTreeDatabase._make_active_node(
		id, tree_id, title, desc, "skill_" + id, tier, col, 3, reqs, points, dmg_type, range_px))
