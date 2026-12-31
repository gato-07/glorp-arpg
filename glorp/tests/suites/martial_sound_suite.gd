extends RefCounted
## Sonidos de Ingeniero, Ninja y Orco: cada habilidad activa se lanza con el suyo, cada bomba estalla
## a su manera y todo lo que piden sus archivos está pregrabado.

const TREES: Dictionary = {
	"engineer": "res://src/entities/skills/engineer_skills.gd",
	"ninja": "res://src/entities/skills/ninja_skills.gd",
	"orc": "res://src/entities/skills/orc_skills.gd",
}
const NODES: Array[String] = [
	"skills/field_battery", "skills/hornet_drone", "skills/magnet_hook", "skills/percussive_mine", "skills/scrap_express",
	"skills/tesla_charge", "skills/tesla_fence", "skills/endless_step", "skills/shadow_echo", "skills/single_cut",
	"skills/swap_bomb", "skills/swap_mark", "skills/thousand_shadows", "skills/mountain_boulder", "skills/seismic_fissure",
	"skills/undying_rage", "skills/war_totem", "turret", "shadow_clone",
]

var _check: Callable


func run(_tree: SceneTree, check: Callable) -> void:
	_check = check
	_test_launches()
	_test_bombs()
	_test_nodes()


## Primer efecto que pide cada función de lanzamiento, leído del código.
func _test_launches() -> void:
	var owner_of: Dictionary = {}
	var all_handlers: Dictionary = {"engineer": EngineerSkills.handlers(), "ninja": NinjaSkills.handlers(), "orc": OrcSkills.handlers()}
	var re := RegEx.create_from_string("ctx\\.sfx\\(\"([a-z0-9_]+)\"")
	for tree_id: String in TREES:
		var source: String = FileAccess.get_file_as_string(TREES[tree_id])
		var handlers: Dictionary = all_handlers[tree_id]
		_check.call(handlers.size() >= 7, "%s tiene sus activas (%d)" % [tree_id, handlers.size()])
		for skill: String in handlers:
			var m: RegExMatch = re.search(_body(source, String((handlers[skill] as Callable).get_method())))
			var id: String = m.get_string(1) if m != null else ""
			_check.call(id.begins_with("sk_") and SoundManager.bank().has(id), "%s se lanza con un sonido propio pregrabado (%s)" % [skill, id])
			_check.call(not owner_of.has(id), "%s no comparte lanzamiento con %s" % [skill, owner_of.get(id, "nadie")])
			owner_of[id] = skill


func _body(source: String, method: String) -> String:
	var from: int = source.find("static func %s(" % method)
	if from < 0:
		return ""
	var to: int = source.find("\nstatic func ", from + 1)
	return source.substr(from, (to if to > 0 else source.length()) - from)


func _test_bombs() -> void:
	var owner_of: Dictionary = {}
	for row: Array in ItemCatalogExtra.CONSUMABLES:
		if row[3] != "bomb":
			continue
		var id: String = str((row[row.size() - 1] as Dictionary)["sfx"])
		_check.call(id.begins_with("sk_bomb_") and SoundManager.bank().has(id), "%s estalla con sonido pregrabado (%s)" % [row[0], id])
		_check.call(not owner_of.has(id), "%s no comparte estallido con %s" % [row[0], owner_of.get(id, "nadie")])
		owner_of[id] = row[0]
	_check.call(owner_of.size() >= 4, "Hay cuatro bombas o más (%d)" % owner_of.size())


func _test_nodes() -> void:
	var line_re := RegEx.create_from_string("SoundManager\\.play_sfx\\(([^\\n]+)")
	var id_re := RegEx.create_from_string("\"([a-z0-9_]+)\"")
	for file: String in NODES:
		var missing: Array[String] = []
		var seen: int = 0
		for line: RegExMatch in line_re.search_all(FileAccess.get_file_as_string("res://src/entities/%s.gd" % file)):
			for m: RegExMatch in id_re.search_all(line.get_string(1)):
				seen += 1
				if not SoundManager.bank().has(m.get_string(1)):
					missing.append(m.get_string(1))
		_check.call(seen > 0 and missing.is_empty(), "%s suena y todo está pregrabado (%d; faltan %s)" % [file, seen, str(missing)])
