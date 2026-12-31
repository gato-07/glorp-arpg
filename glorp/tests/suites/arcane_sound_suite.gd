extends "res://tests/suites/skills_suite.gd"
## Sonido de Clérigo, Mago y Brujo: cada habilidad activa se lanza con el suyo, los golpes, tics y
## finales suenan, y todo está pregrabado.

const TREES: Array[String] = ["cleric", "mage", "warlock"]
## Lo que debe oírse después del lanzamiento, a rango máximo y con enemigos delante.
const AFTER: Dictionary = {
	"cleric_hammer": ["sk_hammer_hit"],
	"cleric_judgment": ["sk_judgment_land", "sk_judgment_small"],
	"cleric_sanctuary": ["sk_sanctuary_tick", "sk_sanctuary_end"],
	"cleric_chains": ["sk_chains_tug"],
	"cleric_bell": ["sk_bell_land", "sk_bell_toll"],
	"cleric_choir": ["sk_choir_wave"],
	"mage_bolt": ["sk_bolt_split"],
	"mage_nova": ["sk_nova_back"],
	"mage_meteor": ["sk_meteor_land", "sk_meteor_crater"],
	"mage_blizzard": ["sk_blizzard_tick", "sk_blizzard_freeze"],
	"mage_blink": ["sk_blink_shatter"],
	"mage_singularity": ["sk_singularity_tick", "sk_singularity_implode"],
	"mage_prism": ["sk_prism_tick"],
	"warlock_lance": ["sk_lance_hit"],
	"warlock_tentacle": ["sk_tentacle_lash", "sk_tentacle_sweep"],
	"warlock_debt": ["sk_debt_pay"],
	"warlock_avatar": ["sk_avatar_tick", "sk_avatar_end"],
	"warlock_maw": ["sk_maw_bite"],
}


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Sonido arcano: " + msg)


func _sections() -> void:
	var was_muted: bool = SoundManager.muted
	SoundManager.muted = false
	_test_files()
	await _test_casts()
	await _test_extras()
	SoundManager.muted = was_muted


## Ids propios de habilidad que han sonado desde el último borrado.
func _heard() -> Array[String]:
	var out: Array[String] = []
	for id: String in SoundManager._recent:
		if id.begins_with("sk_"):
			out.append(id)
	return out


func _test_files() -> void:
	var re := RegEx.create_from_string("\"(sk_[a-z0-9_]+)\"")
	var asked: Dictionary = {}
	for f: String in ["cleric_skills", "mage_skills", "warlock_skills", "dawn_bell", "dawn_choir", "holy_guard", "penance_chains", "delayed_strike", "ground_zone",
			"arcane_masteries", "mirror_echo", "prism_ray", "singularity", "abyss_maw", "debt_mark", "umbral_tentacle", "void_avatar"]:
		for m: RegExMatch in re.search_all(FileAccess.get_file_as_string("res://src/entities/skills/%s.gd" % f)):
			asked[m.get_string(1)] = true
	var missing: Array = asked.keys().filter(func(id: String) -> bool: return not SoundManager.bank().has(id))
	_ok(asked.size() > 50 and missing.is_empty(), "los %d sonidos pedidos están pregrabados (faltan %s)" % [asked.size(), str(missing)])


func _test_casts() -> void:
	var owner_of: Dictionary = {}
	for n: Variant in _db.get_active_nodes():
		if not TREES.has(n.tree_id):
			continue
		await _reset({n.id: n.max_rank})
		var near: Node2D = _dummy(Vector2(34.0, 0.0))
		_dummy(Vector2(60.0, 0.0))
		SoundManager._recent.clear()
		_ok(_cast(n.id), "%s se lanza" % n.id)
		var launch: Array[String] = _heard()
		_ok(launch.size() == 1, "%s suena con un solo sonido propio al lanzarse %s" % [n.id, str(launch)])
		for id: String in launch:
			_ok(not owner_of.has(id), "%s no comparte %s con %s" % [n.id, id, owner_of.get(id, "nadie")])
			owner_of[id] = n.id
		if not AFTER.has(n.id):
			continue
		var want: Array = AFTER[n.id]
		var left: Array = want
		# Golpes propios: tensan las cadenas y despiertan al coro
		for _i: int in range(60):
			await _secs(0.25)
			left = want.filter(func(id: String) -> bool: return not _heard().has(id))
			if left.is_empty():
				break
			if is_instance_valid(near):
				near.take_damage(1.0, PHYS)
		_ok(left.is_empty(), "%s deja oír %s (faltan %s)" % [n.id, str(want), str(left)])


func _test_extras() -> void:
	# Voto: el bloqueo
	await _reset({"cleric_guard": 1})
	_dummy(Vector2(40.0, 0.0))
	_cast("cleric_guard")
	await _steps(2)
	SoundManager._recent.clear()
	(_player.passives.guard as HolyGuard).on_block()
	_ok(_heard().size() == 1 and _heard()[0] == "sk_guard_block", "el bloqueo tiene su sonido")
	# Reflejo: volver al espejo
	await _reset({"mage_blink": 3})
	_cast("mage_blink")
	await _steps(2)
	SoundManager._recent.clear()
	_ok(_player.passives.arcane.try_recast("mage_blink") and _heard().has("sk_blink_return"), "volver al reflejo suena distinto que irse")
	# Estigma: cobrar lo pendiente
	await _reset({"warlock_agony": 3})
	_dummy(Vector2(40.0, 0.0))
	_cast("warlock_agony")
	SoundManager._recent.clear()
	_cast("warlock_agony")
	_ok(_heard().has("sk_agony_reap"), "cobrar el Estigma suena")
