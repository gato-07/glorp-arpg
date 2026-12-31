extends RefCounted
## Sonidos de jefes y enemigos: rugido y ataques propios de cada jefe, ataque de cada especie (también
## en la marioneta de un invitado) y muertes. Se escucha lo que SoundManager apunta en _recent.

const DT: float = 1.0 / 60.0
## Lo que ya no puede sonar en un jefe ni en un enemigo: es del héroe o del menú.
const HERO: Array[String] = ["heavy_slam", "slam", "tesla_zap", "frost", "orc_whirlwind", "dash", "swing", "thrust", "fire_blast",
	"holy_smite", "void_summon", "shuriken", "prism_hum", "codex_page", "boss_roar"]

var _tree: SceneTree
var _check: Callable
var _world: Node
var _player: Node2D
var _center: Vector2


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	seed(4711)
	GameState.start_new_run(777)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(_world)
	_player = _world.call("get_player")
	_world.call("load_zone", "dungeon_boss", "default")
	_world.set("_sleep_timer", 1e9)
	await _frames(3)
	var z: ZoneData = _world.call("get_current_zone") as ZoneData
	_center = z.tile_to_world(z.boss_spawn)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	_player.set("_invuln_timer", 1e9)
	_player.set_physics_process(false)
	await _frames(2)
	await _bosses()
	await _foes()
	await _guest()
	await _crowd()
	_deaths()
	tree.root.remove_child(_world)
	_world.queue_free()
	await tree.process_frame


func _frames(n: int) -> void:
	for i: int in range(n):
		await _tree.physics_frame


func _hush() -> void:
	(SoundManager.get("_recent") as Dictionary).clear()
	Enemy._near_sfx_ms = -1000


func _heard() -> Array[String]:
	var out: Array[String] = []
	out.assign((SoundManager.get("_recent") as Dictionary).keys())
	return out


func _recorded(id: String) -> bool:
	return SoundManager.bank().has(id)


func _bosses() -> void:
	var owner_of: Dictionary = {}
	for type: String in BossCatalog.DATA:
		_player.global_position = _center + Vector2(70.0, 20.0)
		var b: BossEntity = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
		b.global_position = _center
		_player.get_parent().add_child(b)
		b.set_physics_process(false)
		b.setup(18, type)
		_hush()
		b._activate()
		b._attack_timer = 999.0
		_steps(b, BossEntity.WAKE_TIME + 0.1)
		var roar: String = "boss_roar_" + type.trim_prefix("boss_")
		_check.call(b.roar_id() == roar and _recorded(roar) and _heard().has(roar), "%s: ruge con lo suyo al despertar %s" % [type, _heard()])
		b._phase2 = true
		b._second_look = true
		for spec: Array in b.patterns():
			b.global_position = _center
			_hush()
			b._gesture = str(spec[0])
			b._brain.cast(str(spec[0]), b.aim_at(_player), _player.global_position)
			_steps(b, 0.1)
			_check.call(not _heard().is_empty(), "%s: %s se oye desde el principio" % [type, spec[0]])
			_steps(b, 5.0)
			var all: Array[String] = _heard()
			_check.call(all.all(_recorded), "%s: %s, todo pregrabado %s" % [type, spec[0], all])
			_check.call(not all.any(func(id: String) -> bool: return HERO.has(id)), "%s: %s no usa sonidos ajenos %s" % [type, spec[0], all])
			for id: String in all:
				if not id.begins_with("boss_"):
					continue # refuerzos que atacan por su cuenta
				_check.call(str(owner_of.get(id, type)) == type, "%s es solo de %s (también %s)" % [id, owner_of.get(id, type), type])
				owner_of[id] = type
		b.queue_free()
		for n: Node in _tree.get_nodes_in_group("enemies") + _tree.get_nodes_in_group("boss_gears"):
			n.queue_free()
		await _frames(2)
	for type: String in BossCatalog.DATA:
		_check.call(owner_of.values().count(type) >= 4, "%s tiene al menos cuatro sonidos de ataque (%d)" % [type, owner_of.values().count(type)])


func _steps(b: BossEntity, seconds: float) -> void:
	for i: int in range(ceili(seconds / DT)):
		b._physics_process(DT)


func _foe(type: String) -> Enemy:
	var e: Enemy = (load("res://src/entities/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.setup(type, 8, false)
	e.global_position = _center
	_player.get_parent().add_child(e)
	e.set_physics_process(false)
	e._spawn_timer = 0.0
	e._attack_timer = 0.0
	return e


const SECOND: Dictionary = {"volt_leech": "foe_volt_leech_leap", "amber_wasp": "foe_amber_wasp_dive", "ink_tome": "foe_ink_tome_glide"}


func _foes() -> void:
	for type: String in FoeLooks.TYPES:
		_player.global_position = _center + Vector2({"spore_crawler": 18.0, "bone_sentinel": 26.0}.get(type, 70.0), 0.0)
		var e: Enemy = _foe(type)
		e._guard_dir = Vector2.RIGHT
		_hush()
		for i: int in range(300):
			e._physics_process(DT)
			Enemy._near_sfx_ms = -1000
		var all: Array[String] = _heard()
		_check.call(_recorded(e._attack_id()) and all.has(e._attack_id()), "%s: su ataque suena %s" % [type, all])
		if SECOND.has(type):
			_check.call(all.has(SECOND[type]), "%s: su segundo movimiento suena" % type)
		_check.call(not all.any(func(id: String) -> bool: return HERO.has(id)), "%s: nada prestado %s" % [type, all])
		e.queue_free()
		await _frames(1)
	_check.call(_recorded("foe_glass_scarab_crash"), "El escarabajo tiene su choque")
	var chief: Enemy = _foe("spore_crawler")
	chief.is_champion = true
	chief.make_guardian({"name": "Prueba", "type": "spore_crawler", "move": "nova"})
	chief._move_rest = 0.0
	_player.global_position = _center + Vector2(60.0, 0.0)
	_hush()
	for i: int in range(80):
		chief._physics_process(DT)
	_check.call(_heard().has("foe_guardian_atk"), "El golpe del guardián es el suyo %s" % [_heard()])
	chief.queue_free()
	await _frames(1)


## Un invitado solo recibe fotos y avisos del suelo: con eso oye lo mismo.
func _guest() -> void:
	for type: String in FoeLooks.TYPES:
		_player.global_position = _center + Vector2({"spore_crawler": 18.0, "bone_sentinel": 26.0}.get(type, 70.0), 0.0)
		var e: Enemy = _foe(type)
		e._guard_dir = Vector2.RIGHT
		var twin: Enemy = _foe(type)
		twin.puppet = true
		var told: int = 0
		var heard: Dictionary = {}
		for i: int in range(300):
			e._physics_process(DT)
			_hush()
			if e._layer != null:
				# El aviso del suelo viaja aparte (foe_event)
				for h: Dictionary in e._layer.warnings:
					if not h.has("told"):
						h["told"] = true
						told += 1
						var extra: Dictionary = h.duplicate()
						for k: String in ["pos", "elapsed", "duration", "radius", "damage", "dmg_type", "color"]:
							extra.erase(k)
						twin.net_event("hazard", [h["pos"], h["radius"], h["duration"], 0.0 if float(h["damage"]) <= 0.0 else 0.001, h["dmg_type"], h["color"], extra])
			if i % 4 == 0:
				var buf := StreamPeerBuffer.new()
				e.net_write(buf)
				buf.seek(4)
				twin.net_read(buf)
			twin._puppet_step(DT)
			for id: String in _heard():
				heard[id] = true
		_check.call(heard.has(e._attack_id()), "%s: el invitado oye su ataque %s (%d avisos)" % [type, heard.keys(), told])
		if SECOND.has(type):
			_check.call(heard.has(SECOND[type]), "%s: el invitado oye su segundo movimiento" % type)
		e.queue_free()
		twin.queue_free()
		await _frames(1)


func _crowd() -> void:
	var e: Enemy = _foe("void_acolyte")
	_player.global_position = _center + Vector2(Enemy.NEAR_SFX + 20.0, 0.0)
	_hush()
	e._near_sfx(e._attack_id())
	_check.call(_heard().is_empty(), "Lejos del jugador local no suena")
	_player.global_position = _center + Vector2(40.0, 0.0)
	for i: int in range(60):
		e._near_sfx(e._attack_id())
	var n: Vector2i = (SoundManager.get("_recent") as Dictionary).get(e._attack_id(), Vector2i.ZERO)
	_check.call(n.y == 1, "Sesenta a la vez suenan como uno (%d)" % n.y)
	e.queue_free()
	await _frames(1)


func _deaths() -> void:
	for id: String in ["enemy_die", "boss_die", "die_champion", "boss_roar"]:
		_check.call(_recorded(id), "%s pregrabado" % id)
	for type: String in FoeLooks.ORIGINALS:
		_check.call(_recorded(FoeBurst.sound_of(type)), "%s: su muerte existe" % type)
	for style: String in FoeLooks.CAST:
		for type: String in FoeLooks.CAST[style]:
			var id: String = FoeBurst.sound_of(FoeLooks.look_in(type, style))
			_check.call(_recorded(id) and SoundManager.bank().count(id) >= 2, "%s en %s: muerte %s con variantes" % [type, style, id])
