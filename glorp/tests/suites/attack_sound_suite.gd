extends RefCounted
## Sonido de los golpes: cada arma cuerpo a cuerpo con su voz, cada manera con su impacto y sin restos.

const MELEE: Array[String] = ["light", "heavy", "stab", "lance", "slam"]
const MAIN: int = GameEnums.EquipSlot.MAIN_HAND

var _check: Callable
var _muted: bool = false


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_muted = SoundManager.muted
	SoundManager.muted = false
	_test_ids()
	_test_hit()
	await _test_strikes(tree)
	SoundManager.muted = _muted


func _test_ids() -> void:
	var bank: SfxBank = SoundManager.bank()
	var melee: int = 0
	for id: String in WeaponFlair.ids():
		if WeaponFamily.of(ItemDatabase.get_item_data(id)) in MELEE:
			melee += 1
			_check.call(bank.count("atk_" + id) == 3, "%s tiene su sonido de ataque con tres variantes" % id)
	_check.call(melee >= 23 and bank.count("atk_fist") == 3, "Repasadas %d armas cuerpo a cuerpo, y los puños" % melee)
	for family: String in WeaponFamily.SPECS:
		var blow: String = AttackSound.blow_of(family)
		_check.call(blow == "" or bank.count("imp_" + blow) == 3, "La familia %s tiene impacto (%s)" % [family, blow])
		_check.call((blow == "") == (family in ["wand", "staff"]), "Solo varitas y bastones suenan a magia (%s)" % family)
	var kinds: Dictionary = {}
	for t: int in GameEnums.DamageType.values():
		var kind: String = AttackSound.element(t)
		kinds[kind] = true
		_check.call(bank.count("imp_" + kind) == 3 and (kind == "phys" or bank.has("elem_" + kind)), "El tipo de daño %s tiene impacto y capa" % kind)
	_check.call(kinds.size() == 4, "Cada tipo de daño suena distinto")
	for id: String in ["imp_block", "imp_crit", "hit", "crit", "player_hurt", "dash", "swing", "thrust", "slam"]:
		_check.call(bank.count(id) == 3, "%s está pregrabado" % id)


## Lo que suena al hacer algo: id -> veces.
func _heard(what: Callable) -> Dictionary:
	SoundManager._recent.clear()
	AttackSound._since = -1000
	what.call()
	var out: Dictionary = {}
	for id: String in SoundManager._recent:
		out[id] = (SoundManager._recent[id] as Vector2i).y
	return out


func _hit(type: int, crit: bool = false, blocked: bool = false, source: int = PlayerPassives.SRC_DIRECT, times: int = 1) -> Dictionary:
	return _heard(func() -> void:
		for _i: int in range(times):
			AttackSound.hit(type, crit, blocked, -8.5, source))


func _test_hit() -> void:
	var phys: int = GameEnums.DamageType.PHYSICAL
	var dark: int = GameEnums.DamageType.DARK_MAGIC
	AttackSound.blow = ""
	_check.call(_hit(dark) == {"imp_dark": 1}, "Una habilidad suena a su tipo de daño")
	AttackSound.blow = "cleave"
	_check.call(_hit(dark) == {"imp_cleave": 1}, "Un arma suena a su manera de golpear")
	_check.call(_hit(phys, true) == {"imp_cleave": 1, "imp_crit": 1}, "El crítico se suma al impacto")
	_check.call(_hit(phys, true, true) == {"imp_block": 1}, "Bloqueado suena a bloqueo, sin crítico")
	_check.call(_hit(dark, false, false, PlayerPassives.SRC_INDIRECT) == {"imp_dark": 1}, "Lo indirecto no hereda el arma")
	_check.call(_hit(phys, true, false, PlayerPassives.SRC_DIRECT, 12) == {"imp_cleave": 2, "imp_crit": 1}, "Un golpe a doce no pasa de dos impactos y un crítico")
	AttackSound.blow = ""
	var tech: int = GameEnums.DamageType.BIZARRE_TECH
	var plain: Dictionary = _heard(func() -> void: AttackSound.weapon("iron_blade_1h", "light", phys))
	var charged: Dictionary = _heard(func() -> void: AttackSound.weapon("iron_blade_1h", "light", phys, 1.0, tech))
	_check.call(plain == {"atk_iron_blade_1h": 1} and charged == {"atk_iron_blade_1h": 1, "elem_tech": 1}, "El daño añadido por afijos pone una capa y nada más")


func _test_strikes(tree: SceneTree) -> void:
	GameState.start_new_run(777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(world)
	await tree.process_frame
	world.load_zone("hub", "default")
	await tree.physics_frame
	var player: Player = world.get_player()
	var dummy: TrainingDummy = tree.get_nodes_in_group(TrainingDummy.GROUP)[0] as TrainingDummy
	player.global_position = dummy.global_position + Vector2(-18.0, 0.0)
	player.set("_attack_slot", MAIN)
	for id: String in ["", "iron_blade_1h", "greatsword_2h", "void_dagger_1h", "ashen_spear_2h", "anchor_2h"]:
		GameState.equipment.slots[MAIN] = LootGenerator.create_instance(id, GameEnums.ItemRarity.COMMON, 1) if id != "" else null
		GameState.equipment.slots[GameEnums.EquipSlot.OFF_HAND] = null
		GameState.recompute_stats(false)
		GameState.computed_stats.crit_chance = 0.0
		GameState.computed_stats.tech_proc_chance = 0.0
		var blow: String = AttackSound.blow_of(WeaponFamily.of(ItemDatabase.get_item_data(id) if id != "" else null))
		var before: int = dummy.hits
		var heard: Dictionary = {}
		# Se apunta con el ratón: se prueba hacia los dos lados hasta dar al muñeco
		for side: float in [-18.0, 18.0]:
			player.global_position = dummy.global_position + Vector2(side, 0.0)
			heard = _heard(func() -> void: player.call("_strike"))
			if dummy.hits > before:
				break
		var own: String = "atk_" + (id if id != "" else "fist")
		_check.call(heard.has(own), "%s suena al golpear" % own)
		_check.call(dummy.hits > before and heard.has("imp_" + blow), "%s da con imp_%s (%s)" % [own, blow, str(heard)])
		_check.call(AttackSound.blow == "", "%s no deja puesta su manera de golpear" % own)
		await tree.physics_frame
	# Un arco que salta en mitad de un golpe de arma suena a arco y devuelve el arma a su sitio
	AttackSound.blow = "crush"
	var arc: Dictionary = _heard(func() -> void: player.trigger_chain_lightning(dummy, 5.0, 2))
	_check.call(arc.has("imp_tech") and not arc.has("imp_crush") and AttackSound.blow == "crush", "El arco no hereda el golpe (%s)" % str(arc))
	AttackSound.blow = ""
	world.queue_free()
	await tree.process_frame
