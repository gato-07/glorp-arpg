class_name SkillTreeCurses
extends RefCounted
## Quinta tanda: las maldiciones del Brujo, en los huecos que dejaba su árbol. Reglas y cifras en
## src/entities/skills/curse_book.gd.

const DARK: int = GameEnums.DamageType.DARK_MAGIC


static func register_all() -> void:
	var eye_req: Array[String] = ["warlock_lance"]
	SkillTreeDatabase.register_node("warlock", SkillTreeDatabase._make_passive_node(
		"warlock_eye", "warlock", "Mal de Ojo",
		"Tus golpes echan mal de ojo 4s, hasta a 6 enemigos: van un 10/14/18% más lentos y fallan ese mismo % de sus golpes. A un jefe, la mitad.",
		"skill_warlock_eye", 0, 0, 3, eye_req, 4, DARK, StatBlock.new(), "evil_eye"))
	var seam_req: Array[String] = ["warlock_lance"]
	SkillTreeDatabase.register_node("warlock", SkillTreeDatabase._make_active_node(
		"warlock_seam", "warlock", "Costura Abierta",
		"Descose 8s al enemigo junto al cursor y a otros 3 cercanos: tus golpes y los de tus aliados les hacen un 6/8/10% más. A un jefe, la mitad.",
		"skill_warlock_seam", 0, 2, 3, seam_req, 4, DARK, 190.0))
	var tithe_req: Array[String] = ["warlock_execute"]
	SkillTreeDatabase.register_node("warlock", SkillTreeDatabase._make_active_node(
		"warlock_tithe", "warlock", "Diezmo de Sangre",
		"Maldice 10s al enemigo junto al cursor: quien lo golpee, tú o un aliado, recupera un 0.6/0.8/1% de Vida, una vez cada 0.5s. De un jefe, la mitad.",
		"skill_warlock_tithe", 4, 0, 3, tithe_req, 8, DARK, 190.0))
