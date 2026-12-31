extends "res://tests/suites/skills_suite.gd"
## Sonido de las armas a distancia: cada una con su voz, y el proyectil dice cómo golpea y se calla.

const FAMILIES: Array[String] = ["pistol", "rifle", "blast", "throw", "boomerang", "wand", "staff", "beam"]
const TECH: int = GameEnums.DamageType.BIZARRE_TECH


## Anota qué golpe estaba marcado al recibir el daño.
class Ear extends Node2D:
	var hp: float = 100.0
	var heard: Array[String] = []

	func take_damage(_amount: float, _type: int, _crit: bool = false, _source: int = 0) -> float:
		heard.append(AttackSound.blow)
		return 1.0


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Sonido a distancia: " + msg)


func _sections() -> void:
	_test_voices()
	_test_shared()
	await _test_blow()
	await _test_blast()
	await _test_wall()


func _ranged() -> Array:
	return ItemDatabase.get_all_items().filter(func(d: ItemData) -> bool: return ItemScaling.is_attack_weapon(d) and WeaponFamily.of(d) in FAMILIES)


func _code(id: String) -> int:
	return WeaponFlair.ids().find(id) + 1


func _test_voices() -> void:
	var all: Array = _ranged()
	_ok(all.size() >= 22, "el catálogo tiene armas a distancia (%d)" % all.size())
	var kinds: Dictionary = {}
	for d: ItemData in all:
		kinds[WeaponFamily.of(d)] = true
		_ok(SoundManager.bank().count("atk_" + d.id) >= 3, "%s tiene voz propia con variantes" % d.id)
	_ok(kinds.size() == FAMILIES.size(), "están todas las familias")


func _test_shared() -> void:
	for id: String in ["shoot", "gunshot", "shotgun", "cannon", "beam", "boomerang", "boomerang_catch", "imp_wall", "shot_blast"]:
		_ok(SoundManager.bank().has(id), "%s está grabado" % id)
	for family: String in WeaponFamily.SPECS:
		_ok(SoundManager.has_sfx(str(WeaponFamily.SPECS[family]["sound"][0])), "%s tiene sonido de reserva" % family)


func _shot(code: int, sprite: String, at: Vector2) -> Projectile:
	var p := Projectile.new()
	_world.get_effects_layer().add_child(p)
	p.wear(code)
	p.setup(at, Vector2.RIGHT, 1.0, 5.0, TECH, true, sprite, 3.0)
	return p


func _ear(at: Vector2) -> Ear:
	var e := Ear.new()
	e.add_to_group("enemies")
	_world.get_effects_layer().add_child(e)
	e.global_position = at
	return e


func _test_blow() -> void:
	await _reset()
	for d: ItemData in _ranged():
		var e: Ear = _ear(_base)
		var p: Projectile = _shot(_code(d.id), "proj_tech", _base)
		AttackSound.blow = ""
		p._on_body_entered(e)
		var want: String = AttackSound.blow_of(WeaponFamily.of(d))
		_ok(e.heard == ([want] as Array[String]) and AttackSound.blow == "", "%s marca «%s» y lo limpia (%s)" % [d.id, want, e.heard])
		e.free()
		p.free()
	var foe: Ear = _ear(_base)
	var skill: Projectile = _shot(0, "proj_tech", _base)
	skill._on_body_entered(foe)
	_ok(foe.heard == ([""] as Array[String]), "un proyectil de habilidad no marca nada")
	skill.free()
	var ghost: Projectile = _shot(_code("flint_pistol_1h"), "proj_bullet", _base)
	ghost.ghost = true
	ghost._on_body_entered(foe)
	_ok(foe.heard.size() == 1 and AttackSound.blow == "", "el de un compañero no golpea ni marca")
	ghost.free()
	foe.free()


func _test_blast() -> void:
	await _reset()
	var e: Ear = _ear(_base + Vector2(10.0, 0.0))
	var p: Projectile = _shot(_code("ember_blunderbuss_2h"), "proj_cannonball", _base)
	p.blast_radius = 36.0
	SoundManager._recent.erase("shot_blast")
	p._impact(true)
	_ok(e.heard == (["bullet"] as Array[String]) and AttackSound.blow == "", "la salpicadura del cañón también marca y limpia")
	_ok(SoundManager._recent.has("shot_blast"), "la bala de cañón estalla con su sonido")
	e.free()
	await _tree.process_frame


## Pide _wall_sound() y dice si ha sonado.
func _knocks(p: Projectile) -> bool:
	SoundManager._recent.erase("imp_wall")
	p._wall_sound()
	return SoundManager._recent.has("imp_wall")


func _test_wall() -> void:
	await _reset()
	_player.global_position = _base
	var p: Projectile = _shot(_code("flint_pistol_1h"), "proj_bullet", _base)
	Projectile._last_wall_ms = -Projectile.WALL_GAP_MS
	_ok(_knocks(p), "la bala suena contra la piedra")
	_ok(not _knocks(p), "una ráfaga no repite el golpe")
	Projectile._last_wall_ms = -Projectile.WALL_GAP_MS
	p.global_position = _base + Vector2(Projectile.WALL_HEAR + 40.0, 0.0)
	_ok(not _knocks(p), "lejos no se oye")
	p.global_position = _base
	p.ghost = true
	_ok(not _knocks(p), "la de un compañero tampoco")
	p.free()
	var skill: Projectile = _shot(0, "proj_tech", _base)
	_ok(not _knocks(skill), "ni la de una habilidad")
	skill.free()
	# El búmeran vuelve a la mano
	var b: Projectile = _shot(_code("saw_boomerang_1h"), "proj_boomerang", _player.global_position + Vector2(0.0, -6.0))
	b.configure_boomerang(_player, 0.36)
	b._returning = true
	SoundManager._recent.erase("boomerang_catch")
	b._physics_process(0.001)
	_ok(b.is_queued_for_deletion() and SoundManager._recent.has("boomerang_catch"), "el búmeran se recoge con su sonido")
	await _tree.process_frame
