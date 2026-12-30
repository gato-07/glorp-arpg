extends RefCounted
## Luz dinámica: cada proyectil con su luz y su estela, golpes que alumbran, reparto con topes y sin
## parpadeo, brasas en grupo y estados. Lo que se ve de verdad se comprueba con capturas.

const PHYS: int = GameEnums.DamageType.PHYSICAL
const DARK: int = GameEnums.DamageType.DARK_MAGIC
const TECH: int = GameEnums.DamageType.BIZARRE_TECH

var _tree: SceneTree
var _check: Callable
var _world: WorldRoot
var _light: LightField
var _bits: FxParticles
var _at: Vector2


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_looks()
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(_world)
	await _frames(3)
	_light = _world.get_node("LightField") as LightField
	_bits = _world.get_node("FxParticles") as FxParticles
	var before: int = LightField.quality()
	LightField.set_quality(LightField.HIGH, false)
	_world.load_zone("dungeon_boss_cave", "default")
	await _frames(3)
	_at = _world.get_player().global_position
	(_world.get_player() as Player).set("_invuln_timer", 9999.0)
	await _calm()
	await _shots()
	await _flashes()
	await _share()
	await _embers()
	await _status()
	await _skills()
	await _qualities()
	LightField.set_quality(before, false)
	tree.root.remove_child(_world)
	_world.queue_free()
	await tree.process_frame
	LightField.flash(tree.root, Vector2.ZERO, 40.0, Color.WHITE, 0.2)
	_check.call(LightField.shedding().is_empty() and FxParticles.embers().is_empty(), "Sin mundo no hay luces ni falla nada")
	gs.call("start_new_run", 777)


func _frames(n: int) -> void:
	for i: int in range(n):
		await _tree.process_frame


func _wait(seconds: float) -> void:
	await _tree.create_timer(seconds).timeout


# Sin enemigos ni efectos: solo lo que ponga la prueba.
func _calm() -> void:
	_world.set("_sleep_timer", 1e9)
	for n: Node in _tree.get_nodes_in_group("enemies"):
		n.queue_free()
	for n: Node in _world.get_effects_layer().get_children():
		n.queue_free()
	await _frames(2)
	_glows().clear()
	(_light.get("_flashes") as Array).clear()
	_bits.clear()


func _glows() -> Array:
	return _light.get("_glows") as Array


func _shoot(sprite_id: String, damage_type: int, mine: bool = true, tone: Color = Color.TRANSPARENT, speed: float = 60.0) -> Projectile:
	var shot := Projectile.new()
	shot.light_tone = tone
	_world.get_effects_layer().add_child(shot)
	shot.setup(_at + Vector2(0.0, -8.0), Vector2.RIGHT, speed, 0.0, damage_type, mine, sprite_id, 3.0)
	return shot


func _looks() -> void:
	var styles: Dictionary = {"proj_magma": "blaze", "proj_ice": "still", "proj_tech": "zap", "proj_void": "breath"}
	for id: String in styles:
		_check.call(LightSources.shot_look(id, PHYS)[2] == styles[id], "%s late a su manera (%s)" % [id, styles[id]])
	var steel: Array = LightSources.shot_look("proj_kunai", PHYS)
	var fire: Array = LightSources.shot_look("proj_magma", PHYS)
	_check.call(float(steel[3]) > 0.0 and float(steel[3]) < 0.3 and float(steel[0]) < 40.0, "El metal apenas brilla")
	_check.call(float(fire[0]) > 80.0 and (fire[1] as Color).r > (fire[1] as Color).b, "El fuego alumbra ancho y en naranja aunque su daño sea físico")
	_check.call((LightSources.shot_look("proj_ice", GameEnums.DamageType.WHITE_MAGIC)[1] as Color).b > 0.9, "El hielo alumbra en azul, no en el amarillo de su tipo de daño")
	_check.call(LightSources.shot_look("proj_magma", PHYS, Color("#123456"))[1] == Color("#123456"), "light_tone manda sobre el color de siempre")
	_check.call(float(LightSources.shot_look("proj_kunai", PHYS, Color.RED)[3]) > 0.5, "Un metal con color propio sí brilla")
	var low: float = 9.0
	var high: float = 0.0
	var steady: bool = true
	for i: int in range(200):
		var t: float = float(i) * 0.013
		for style: String in ["blaze", "zap", "breath", "halo", "still"]:
			var p: float = LightSources.beat(LightSources.BEATS.find(style), 1.3, t)
			low = minf(low, p)
			high = maxf(high, p)
			steady = steady and (style != "still" or p == 1.0)
	_check.call(low > 0.5 and high < 1.5 and steady, "Los pulsos se quedan entre 0,5 y 1,5 y el hielo no se mueve (%.2f a %.2f)" % [low, high])


func _shots() -> void:
	var fire: Projectile = _shoot("proj_magma", PHYS)
	_check.call(_glows().size() == 1 and not (_light.get("_flashes") as Array).is_empty(), "Un disparo lleva luz y da un destello al salir")
	for i: int in range(30):
		await _tree.physics_frame
	await _tree.process_frame
	if _glows().is_empty():
		_check.call(false, "El disparo sigue con su luz")
		return
	var g: RefCounted = _glows()[0]
	var tail: Vector2 = g.get("tail")
	_check.call(tail.x < -4.0 and tail.length() <= float(g.get("trail")) + 0.1, "La estela queda detrás y tiene tope (%s)" % tail)
	_check.call((g.get("at") as Vector2).distance_to(fire.global_position) < 6.0, "La luz va con el proyectil")
	fire.queue_free()
	await _frames(2)
	_check.call(_glows().size() == 1 and float(g.get("fade")) > 0.0, "Al acabar, la estela no se corta: se apaga")
	await _wait(LightField.TRAIL_FADE + 0.15)
	_check.call(_glows().is_empty(), "y luego se va")

	var normal: Projectile = _shoot("proj_void", DARK, false)
	var small: float = (_glows()[-1] as RefCounted).get("radius")
	var boss := Node2D.new()
	boss.add_to_group("boss")
	_world.add_child(boss)
	boss.global_position = _at
	var big_shot: Projectile = _shoot("proj_void", DARK, false)
	_check.call(float((_glows()[-1] as RefCounted).get("radius")) > small * 1.05, "Los disparos de un jefe alumbran más")
	boss.free()
	normal.queue_free()
	big_shot.queue_free()
	await _calm()

	var wall: Projectile = _shoot("proj_tech", TECH)
	(_light.get("_flashes") as Array).clear()
	wall.call("_impact", true)
	var hits: Array = _light.get("_flashes")
	_check.call(hits.size() == 1 and float((hits[0] as RefCounted).get("radius")) > 100.0, "El impacto alumbra más que el vuelo")
	_check.call(_bits.alive() > 0, "y suelta partículas")
	await _calm()


func _flashes() -> void:
	for i: int in range(6):
		LightField.flash(_world, _at + Vector2(float(i), 0.0), 40.0 + float(i), Color.ORANGE, 0.3)
	var list: Array = _light.get("_flashes")
	_check.call(list.size() == 1 and is_equal_approx(float((list[0] as RefCounted).get("radius")), 45.0), "Varios fogonazos en el mismo sitio son uno (%d)" % list.size())
	list.clear()
	LightField.flash(_world, _at, 200.0, Color.WHITE, 2.0)
	for i: int in range(60):
		LightField.flash(_world, _at + Vector2(float(i) * 20.0, 40.0), 30.0, Color(Color.WHITE, 0.3), 0.3)
	_check.call(list.size() <= LightField.MAX_FLASHES, "Tope de fogonazos")
	_check.call(list.any(func(f: RefCounted) -> bool: return float(f.get("radius")) == 200.0), "Los flojos no echan al fuerte")
	list.clear()
	LightField.flash(_world, Vector2(NAN, 0.0), 40.0, Color.WHITE, 0.3)
	LightField.flash(_world, _at, 40.0, Color.WHITE, 0.3, Vector2(INF, 0.0))
	_check.call(list.is_empty(), "Un sitio imposible no entra")
	LightField.flash(_world, _at - Vector2(900.0, 0.0), 40.0, Color.WHITE, 0.5, Vector2(1800.0, 0.0))
	await _frames(1)
	_check.call((list[0] as RefCounted).get("tail") != Vector2.ZERO, "Un rayo alumbra todo su recorrido")
	await _calm()


func _share() -> void:
	await _wait(0.4) # la cámara se asienta
	var mid: Vector2 = (_light.get("_area") as Rect2).get_center()
	var lamps: Array[Node2D] = []
	for i: int in range(90):
		var lamp := Node2D.new()
		_world.add_child(lamp)
		lamp.global_position = mid + Vector2.from_angle(float(i) * 2.4) * (4.0 + float(i) * 1.6)
		LightField.glow(lamp, 50.0, Color.CYAN)
		lamps.append(lamp)
	await _wait(0.8)
	_check.call(_light.light_count() <= LightField.MAX_LIGHTS, "Tope de luces con 90 pegadas (%d)" % _light.light_count())
	var on: Array = _glows().filter(func(g: RefCounted) -> bool: return g.get("want") and g.get("seen"))
	_check.call(on.size() <= LightField.MAX_MOVING and on.size() >= 6, "Solo las que caben (%d)" % on.size())
	var near: int = 0
	for i: int in range(5):
		near += int(on.any(func(g: RefCounted) -> bool: return g.get("id") == lamps[i].get_instance_id()))
	_check.call(near == 5, "Las más cercanas tienen sitio")
	# Quietas: el reparto no debe cambiar
	var first: Array = on.map(func(g: RefCounted) -> int: return g.get("id"))
	var swaps: int = 0
	for i: int in range(20):
		await _wait(0.03)
		for g: RefCounted in _glows():
			swaps += int(bool(g.get("want")) != first.has(g.get("id")))
	_check.call(swaps == 0, "Sin moverse nadie, ninguna luz cambia de turno (%d)" % swaps)
	var fixed: Array = _light.get("_seen")
	_check.call(fixed.is_empty() or (fixed[0] as LightSources.Source).gain > 0.9, "La antorcha más cercana sigue encendida")
	# Un salto en el reparto se funde
	var worst: float = 0.0
	var last: Dictionary = {}
	for i: int in range(25):
		for k: int in range(lamps.size()):
			lamps[k].global_position += Vector2(6.0 if k % 2 == 0 else -6.0, 0.0)
		var t0: int = Time.get_ticks_usec()
		await _tree.process_frame
		var dt: float = maxf(_light.get_process_delta_time(), float(Time.get_ticks_usec() - t0) / 1e6)
		for g: RefCounted in _glows():
			var id: int = g.get("id")
			if last.has(id) and g.get("seen"):
				worst = maxf(worst, absf(float(g.get("gain")) - float(last[id])) - dt * 9.0)
			last[id] = g.get("gain")
			if not g.get("seen"):
				last.erase(id)
	_check.call(worst < 0.25, "Las que ganan o pierden sitio se funden (salto %.2f)" % worst)
	for lamp: Node2D in lamps:
		lamp.free()
	await _calm()
	for i: int in range(LightField.MAX_GLOWS + 40):
		LightField.glow(_world.get_player(), 20.0, Color.WHITE)
	_check.call(_glows().size() <= LightField.MAX_GLOWS, "Tope de luces pegadas")
	await _calm()


func _embers() -> void:
	FxParticles.burst("ember", _at, 12, FxParticles.HOT, 60.0)
	FxParticles.burst("ember", _at + Vector2(12.0, 0.0), 8, FxParticles.HOT, 60.0)
	await _wait(0.12)
	_check.call(FxParticles.embers().size() == 1, "Veinte brasas juntas dan una sola luz (%d)" % FxParticles.embers().size())
	if not FxParticles.embers().is_empty():
		var p: FxParticles.Puff = FxParticles.embers()[0]
		_check.call(p.power > 0.1 and p.power < 0.7 and p.at.distance_to(_at) < 60.0, "con fuerza y en su sitio (%.2f)" % p.power)
	for i: int in range(20):
		FxParticles.burst("spark", _at + Vector2(float(i) * 60.0, 0.0), 6, FxParticles.HOT)
	_check.call(FxParticles.embers().size() <= FxParticles.MAX_PUFFS, "Tope de puñados con luz")
	_bits.clear()
	_check.call(FxParticles.embers().is_empty(), "Al cambiar de zona no queda ninguno")
	FxParticles.burst("spark", _at, 10, FxParticles.HOT, 60.0)
	var under: bool = false
	for i: int in range(20):
		await _tree.process_frame
		for b: FxParticles.Bit in _bits.get("_bits"):
			under = under or b.height < 0.0
	_check.call(not under, "Las chispas botan: ninguna atraviesa el suelo")
	for what: String in ["spark", "ember", "dust", "smoke", "shard", "mote"]:
		FxParticles.burst(what, _at, 60, FxParticles.DUST)
	_check.call(_bits.alive() <= FxParticles.MAX_ALIVE, "Tope de partículas (%d)" % _bits.alive())
	await _calm()


func _status() -> void:
	var foe := Enemy.new()
	foe.setup("spore_crawler", 1)
	foe.position = _at + Vector2(60.0, 0.0)
	_world.add_zone_node(foe)
	foe.max_hp = 1e6
	foe.hp = 1e6
	await _frames(3)
	var plain: int = _glows().size()
	foe.status.apply_dot("burn", 1.0, 0.5, PHYS)
	await _wait(0.12)
	_check.call(_glows().size() == plain + 1, "Quien arde alumbra")
	foe.status.apply_freeze(0.3)
	await _wait(0.1)
	var lamp: Node2D = foe.status.get("_lamp")
	_check.call(foe.status.get("_lamp_tone") == LightSources.ICE and _glows().size() == plain + 1, "Helado pasa a azul, con la misma luz")
	await _wait(1.0)
	_check.call(lamp != null and not lamp.visible, "y al pasar se apaga")
	foe.queue_free()
	await _calm()


func _skills() -> void:
	# Toda entidad de habilidad alumbra o está fuera a propósito
	var missing: Array[String] = []
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if c["base"] == &"SkillEntity" and not LightSources.SKILLS.has(str(c["class"])) and not ["GroundZone", "DelayedStrike", "SmokeCloud"].has(str(c["class"])):
			missing.append(str(c["class"]))
	_check.call(missing.is_empty(), "Todas las habilidades que perduran tienen luz: faltan %s" % [missing])
	var bomb := ThrownBomb.new()
	bomb.params = {"radius": 40.0, "color": Color.GREEN, "damage_type": PHYS, "sfx": "explosion"}
	bomb.icon_id = "bomb_fire"
	bomb.from = _at + Vector2(-80.0, 0.0)
	bomb.position = _at
	_world.get_effects_layer().add_child(bomb)
	await _frames(2)
	var g: RefCounted = _glows()[-1] if not _glows().is_empty() else null
	_check.call(g != null and g.get("color") == Color.GREEN and (g.get("at") as Vector2).x < _at.x - 10.0, "La bomba alumbra por donde vuela y de su color")
	await _calm()


func _qualities() -> void:
	for i: int in range(40):
		_shoot("proj_tech", TECH)
	LightField.set_quality(LightField.OFF, false)
	await _wait(0.6)
	var few: int = _light.light_count()
	LightField.set_quality(LightField.HIGH, false)
	await _wait(0.3)
	_check.call(_light.visible and few < _light.light_count(), "Apagados reparte menos luces en una caverna (%d < %d)" % [few, _light.light_count()])
	LightField.set_quality(LightField.OFF, false)
	_world.load_zone("overworld", "default")
	await _frames(2)
	_check.call(not _light.visible and not _light.is_processing(), "Apagados al aire libre no calcula nada")
	_check.call(LightField.shedding().is_empty(), "ni suelta pavesas de proyectil")
