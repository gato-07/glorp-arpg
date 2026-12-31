extends RefCounted
## Enemigos por zona (aspecto, nombre, ficha, muerte) y los tres tipos con comportamiento propio.

const DT: float = 1.0 / 60.0
const FUNGI: Array[String] = ["seta", "hongo", "espora", "esporón", "micel", "fung"]

class Dummy:
	extends CharacterBody2D

	var hits: Array[Dictionary] = []
	var stealth: bool = false

	func receive_damage(amount: float, dmg_type: int) -> void:
		hits.append({"amount": amount, "type": dmg_type})

	func is_stealthed() -> bool:
		return stealth

	func is_downed() -> bool:
		return false


var _tree: SceneTree
var _check: Callable
var _arena: Node2D
var _me: Dummy


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	tree.root.get_node("GameState").call("start_new_run", 777)
	_cast()
	_art()
	_names_and_codex()
	_deaths()
	_arena = Node2D.new()
	tree.root.add_child(_arena)
	_me = Dummy.new()
	_me.add_to_group("player")
	_arena.add_child(_me)
	_pressure()
	_scarab()
	_wasp()
	_tome()
	await _common()
	_net()
	_arena.free()
	await tree.process_frame
	await _in_world()


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, msg)


# --- Aspecto ------------------------------------------------------------------------------

## Todo lo que puede salir en una zona, según el mundo generado, su guardián y su jefe.
func _found_in(zone_id: String) -> Array[String]:
	var out: Array[String] = []
	var z: ZoneData = ZoneGenerator.generate_zone(zone_id, 4242)
	for pack: Dictionary in z.enemy_packs:
		for type: Variant in pack["enemy_types"] as Array:
			if not out.has(str(type)):
				out.append(str(type))
	return out


func _cast() -> void:
	for zone: Dictionary in ZoneRegistry.ZONES:
		var id: String = zone["id"]
		if zone["kind"] == "hub":
			_ok(FoeLooks.style_of(id) == "", "El Bastión no tiene enemigos")
			continue
		var style: String = FoeLooks.style_of(id)
		var types: Array[String] = _found_in(id)
		var stray: Array[String] = []
		for type: String in types:
			if not (FoeLooks.CAST[style] as Array).has(type):
				stray.append(type)
		_ok(not types.is_empty() and stray.is_empty(), "%s: solo salen los de su reparto %s" % [id, stray])
		var chief: Dictionary = ZoneRegistry.guardian_of(id)
		if not chief.is_empty():
			types.append(str(chief["type"]))
			_ok(Enemy.GUARDIAN_MOVES.has(chief["move"]), "%s: el guardián tiene un ataque conocido" % id)
		if str(zone["boss"]) != "":
			types.append_array(BossCatalog.DATA[zone["boss"]]["minions"] as Array)
		var plain: Array[String] = []
		for type: String in types + FoeLooks.CAST[style]:
			for guardian: bool in [false, true]:
				var look: String = FoeLooks.sprite_for(type, id, guardian)
				var own: bool = FoeLooks.style_of_look(look) == style or FoeLooks.ORIGINALS.get(look, "") == style
				if not own or (style != "spore" and look == "spore_crawler"):
					plain.append(look)
		_ok(plain.is_empty(), "%s: todos con aspecto propio, sin setas prestadas %s" % [id, plain])
	_ok(FoeLooks.style_of("ashen_foundry") == "ember" and FoeLooks.style_of("ashen_foundry_cave2") == "ember", "La Forja y sus cavernas comparten estilo")


func _art() -> void:
	var seen: Dictionary = {}
	for style: String in FoeLooks.CAST:
		for type: String in FoeLooks.CAST[style]:
			var look: String = FoeLooks.look_in(type, style)
			var bad: Array[String] = []
			for anim: String in CreatureArt.anims_of(look):
				var frames: Array[Image] = CreatureArt.build_animation(look, anim)
				var alive: bool = false
				for im: Image in frames:
					if im == null or im.get_size() != frames[0].get_size():
						bad.append(anim)
						break
					alive = alive or im.get_data() != frames[0].get_data()
				if not alive:
					bad.append(anim)
			var idle: Image = CreatureArt.build_animation(look, "idle")[0]
			_ok(bad.is_empty() and CreatureArt.anims_of(look) == CreatureArt.anims_of(type), "%s: todas las animaciones vivas %s" % [look, bad])
			# Pies en la misma línea que el original, salvo los que flotan
			if type in ["spore_crawler", "bone_sentinel", "glass_scarab"]:
				var gap: int = idle.get_height() - idle.get_used_rect().end.y
				_ok(gap <= 3, "%s: pisa el suelo (%d)" % [look, gap])
			var shape: String = idle.get_data().hex_encode().md5_text()
			_ok(not seen.has(shape), "%s: dibujo único" % look)
			seen[shape] = true
		for id: String in FoeLooks.pack(style).shots:
			var tex: Texture2D = PixelArtFactory.get_sprite(id + "@" + style)
			_ok(tex != null and tex.get_image().get_used_rect().get_area() > 30, "%s: disparo %s dibujado" % [style, id])
		var colors: Dictionary = FoeLooks.pack(style).style
		_ok(["tone", "tell", "charge", "champion", "guardian", "shots"].all(func(k: String) -> bool: return colors.has(k)), "%s: colores completos" % style)
		for id: String in colors["shots"].values():
			_ok(FoeLooks.is_shot(id + "@" + style), "%s: el disparo %s existe" % [style, id])


func _names_and_codex() -> void:
	var names: Dictionary = {}
	var ids: Dictionary = {}
	for zone_id: String in FoeLooks.ZONES:
		var style: String = FoeLooks.ZONES[zone_id]
		for type: String in FoeLooks.CAST[style]:
			var look: String = FoeLooks.look_in(type, style)
			var name: String = FoeLooks.name_of(look)
			_ok(name != "" and not names.has(name), "%s: nombre propio (%s)" % [look, name])
			names[name] = true
			var id: String = CodexData.creature_id(look)
			var entry: Dictionary = CodexData.get_entry(id)
			ids[id] = true
			_ok(not entry.is_empty() and entry["name"] == name and entry["sprite"] == look and entry["zone"] == zone_id, "%s: ficha con su nombre, dibujo y zona" % look)
			if style != "spore" and not entry.is_empty():
				var text: String = (name + " " + str(entry["text"])).to_lower()
				_ok(not FUNGI.any(func(w: String) -> bool: return text.contains(w)), "%s: nada de setas en su ficha" % look)
	var listed: int = CodexData.ENTRIES.filter(func(e: Dictionary) -> bool: return e["category"] == "Criaturas").size()
	_ok(listed == ids.size() and listed == 40, "Una ficha por criatura, ni una más (%d)" % listed)
	# Partida vieja: lo descubierto sigue descubierto
	var gs: Node = _tree.root.get_node("GameState")
	var old: Array = ["spore_crawler", "void_acolyte", "coil_drone", "volt_leech", "bone_sentinel"]
	gs.call("load_dict", {"level": 5, "codex": old})
	_ok(old.all(func(id: String) -> bool: return CodexData.is_entry_discovered(CodexData.get_entry(id), GameState.codex)), "Las partidas viejas conservan sus criaturas")
	gs.call("start_new_run", 777)


func _deaths() -> void:
	var sounds: Array = (load("res://src/core/audio/sfx_synth.gd") as Script).get_script_constant_map()["IDS"]
	for style: String in FoeLooks.CAST:
		for type: String in FoeLooks.CAST[style]:
			var look: String = FoeLooks.look_in(type, style)
			var named: bool = look in FoeLooks.ORIGINALS or style == "ember"
			_ok(named or FoeBurst.has(look), "%s: muerte de su material" % look)
			_ok(sounds.has(FoeBurst.sound_of(look)), "%s: suena al morir" % look)
			if style != "spore":
				_ok(FoeBurst.sound_of(look) != "die_spore_crawler", "%s: no suena a seta" % look)
	for style: String in FoeBurst.STYLES:
		for made_of: Array in (FoeBurst.STYLES[style][2] as Dictionary).values():
			_ok(made_of.all(func(m: String) -> bool: return FoeBurst.MATERIALS.has(m)) and (style == "spore" or not made_of.has("spore")), "%s: materiales conocidos y sin esporas %s" % [style, made_of])


# --- Comportamiento -----------------------------------------------------------------------

func _foe(type: String, level: int = 8, champion: bool = false) -> Enemy:
	var e: Enemy = (load("res://src/entities/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.setup(type, level, champion)
	_arena.add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	e._spawn_timer = 0.0
	e._attack_timer = 0.0
	_me.hits.clear()
	return e


func _run(e: Enemy, seconds: float, until: String = "") -> float:
	var t: float = 0.0
	while t < seconds and e._state != until:
		e._physics_process(DT)
		t += DT
	return t


# Daño por segundo si todo acierta, comparado con los de siempre.
func _pressure() -> void:
	for level: int in [16, 24]:
		var lvl: float = float(level)
		var sentinel: float = (12.0 + lvl * 4.0) / (1.5 + 0.62 + 0.26 + 1.35)
		var acolyte: float = (9.0 + lvl * 3.5) / (2.05 + 0.30)
		var cycles: Dictionary = {
			"glass_scarab": FoeMoves.ROLL_WINDUP + FoeMoves.ROLL_LENGTH / FoeMoves.ROLL_SPEED + FoeMoves.FLIP_TIME,
			"amber_wasp": FoeMoves.WASP_WINDUP + FoeMoves.WASP_DIVE + FoeMoves.WASP_AWAY,
			"ink_tome": FoeMoves.TOME_WINDUP + 0.26 + FoeMoves.TOME_OPEN + FoeMoves.TOME_GLIDE,
		}
		for type: String in cycles:
			var s: Dictionary = FoeMoves.STATS[type]
			var dps: float = (float(s["damage"][0]) + lvl * float(s["damage"][1])) / (float(cycles[type]) + float(s["rest"]))
			_ok(dps > sentinel * 0.6 and dps < acolyte, "%s a nivel %d: %.1f/s, entre los de siempre (%.1f a %.1f)" % [type, level, dps, sentinel, acolyte])


func _scarab() -> void:
	var e: Enemy = _foe("glass_scarab")
	_me.global_position = Vector2(80.0, 0.0)
	e._physics_process(DT)
	_ok(e._state == "wind" and e._layer.warnings.size() == 1 and e._layer.warnings[0]["shape"] == "line" and float(e._layer.warnings[0]["damage"]) == 0.0, "El escarabajo marca su línea antes de rodar")
	_ok(_run(e, 2.0, "roll") > 0.55 and _me.hits.is_empty(), "Medio segundo largo de aviso, sin daño")
	_run(e, 2.0, "open")
	_ok(_me.hits.size() == 1 and is_equal_approx(float(_me.hits[0]["amount"]), e.attack_damage), "La bola hiere una sola vez al pasar (%d)" % _me.hits.size())
	_ok(e.global_position.x > 110.0, "Sigue de largo por su línea (%.0f)" % e.global_position.x)
	e._physics_process(DT)
	e.max_hp = 1.0e6
	e.hp = 1.0e6
	_ok(e._shown_anim == "open" and is_equal_approx(e.take_damage(100.0, 0), 125.0), "Volcado, encaja más")
	_ok(_run(e, 3.0, "crawl") > 1.0, "Tarda en darse la vuelta")
	e.free()
	e = _foe("glass_scarab")
	_me.global_position = Vector2(80.0, 0.0)
	e._physics_process(DT)
	_me.global_position = Vector2(80.0, 26.0)
	_run(e, 3.0, "open")
	_ok(_me.hits.is_empty(), "Un paso al lado basta para esquivarlo")
	e.free()


func _wasp() -> void:
	var e: Enemy = _foe("amber_wasp")
	_me.global_position = Vector2(90.0, 0.0)
	e._physics_process(DT)
	_ok(e._state == "wind" and e._layer.warnings.size() == 1 and (e._layer.warnings[0]["pos"] as Vector2).is_equal_approx(_me.global_position), "La avispa marca dónde va a picar")
	var t: float = _run(e, 3.0, "away")
	_ok(t > 0.8 and _me.hits.size() == 1 and is_equal_approx(float(_me.hits[0]["amount"]), e.attack_damage), "Pica donde avisó, a los %.2f s" % t)
	_ok(e._height < 6.0, "Acaba el picado a ras de suelo")
	_run(e, 2.0, "hover")
	_ok(e.global_position.distance_to(_me.global_position) > 40.0 and e._height > 8.0, "Remonta y se aleja (%.0f)" % e.global_position.distance_to(_me.global_position))
	e.free()
	e = _foe("amber_wasp")
	_me.global_position = Vector2(90.0, 0.0)
	e._physics_process(DT)
	_me.global_position += Vector2(0.0, 30.0)
	_run(e, 3.0, "away")
	_ok(_me.hits.is_empty(), "Si sales de la marca no te alcanza")
	e.free()
	var swarm: Array[Enemy] = []
	for i: int in range(5):
		swarm.append(_foe("amber_wasp"))
		swarm[i].global_position = Vector2(0.0, float(i) * 12.0)
	_me.global_position = Vector2(90.0, 20.0)
	for w: Enemy in swarm:
		w._physics_process(DT)
	_ok(swarm.filter(func(w: Enemy) -> bool: return w._state == "wind").size() == 2, "Del enjambre pican dos a la vez como mucho")
	for w: Enemy in swarm:
		w.free()


func _tome() -> void:
	var e: Enemy = _foe("ink_tome")
	e.max_hp = 1.0e6
	e.hp = 1.0e6
	_me.global_position = Vector2(95.0, 0.0)
	e._attack_timer = 9.0
	_ok(is_equal_approx(e.take_damage(100.0, 0), 100.0 * FoeMoves.SHUT_MULT), "Cerrado resiste los golpes directos")
	_ok(is_equal_approx(e.take_damage(100.0, 0, false, PlayerPassives.SRC_INDIRECT), 100.0), "Trampas e invocaciones no se frenan")
	e._attack_timer = 0.0
	e._physics_process(DT)
	_ok(e._state == "wind" and e._charge() >= 0.0, "Se abre para avisar")
	_ok(is_equal_approx(e.take_damage(100.0, 0), 100.0), "Mientras se abre ya no resiste")
	_ok(_run(e, 2.0, "strike") > 0.5, "Medio segundo de aviso")
	_run(e, 2.0, "open")
	_ok(is_equal_approx(e.take_damage(100.0, 0), 125.0), "En blanco, encaja más")
	_run(e, 3.0, "glide")
	var from: Vector2 = e.global_position
	e._physics_process(DT)
	_ok(e._shown_anim == "glide", "Se hunde en su charco")
	_run(e, 3.0, "shut")
	_ok(e.global_position.distance_to(from) > 40.0, "Se desliza a otro sitio (%.0f)" % e.global_position.distance_to(from))
	e.free()


## Lo que comparten con los demás: estados del juego, élites, guardianes y botín.
func _common() -> void:
	for type: String in FoeMoves.TYPES:
		_me.global_position = Vector2(80.0, 0.0)
		var e: Enemy = _foe(type)
		var home: String = FoeMoves.HOME[type]
		e._physics_process(DT)
		e.status.apply_freeze(0.5)
		var left: float = e._state_time
		for i: int in range(20):
			e._physics_process(DT)
		_ok(e._state == "wind" and is_equal_approx(e._state_time, left) and _me.hits.is_empty(), "%s: congelado, el aviso se detiene" % type)
		e.status.clear()
		e.status.apply_slow(0.5, 9.0)
		var slow: float = _run(e, 4.0, {"glass_scarab": "roll", "amber_wasp": "dive", "ink_tome": "strike"}[type])
		_ok(slow > left * 1.5, "%s: ralentizado avisa más despacio" % type)
		e.free()
		e = _foe(type)
		_me.stealth = true
		e._physics_process(DT)
		_ok(e._state == home, "%s: no ataca a quien no ve" % type)
		await _tree.physics_frame
		e.apply_knockback(Vector2(0.0, 120.0))
		for i: int in range(12):
			e._physics_process(DT)
		_ok(e.global_position.y > 4.0, "%s: los empujes le afectan" % type)
		_me.stealth = false
		e.free()
		e = _foe(type, 8, true)
		var elite: float = e.max_hp
		e.make_guardian({"name": "Prueba", "type": type, "move": "mortar"})
		e._move_rest = 0.0
		e._attack_timer = 9.0
		e._physics_process(DT)
		_ok(e.max_hp > elite and e._layer != null and e._layer.warnings.size() == 3, "%s: de guardián usa su ataque propio" % type)
		var fallen: Array = []
		e.died.connect(func(who: Enemy, _at: Vector2) -> void: fallen.append(who))
		GameState.codex.erase(CodexData.creature_id(e.look))
		e.take_damage(10.0, 0)
		_ok(not GameState.codex.has(CodexData.creature_id(e.look)), "%s: herirlo no abre su ficha" % type)
		e.take_damage(1.0e9, 0)
		_ok(fallen.size() == 1 and e.is_queued_for_deletion() and GameState.codex.has(CodexData.creature_id(e.look)), "%s: cae una vez y abre su ficha" % type)
		await _tree.process_frame


func _net() -> void:
	_ok(Enemy.NET_STATES.size() <= 16, "Los estados caben en su medio byte")
	for type: String in FoeMoves.TYPES:
		_me.global_position = Vector2(80.0, 0.0)
		var host: Enemy = _foe(type)
		var twin: Enemy = _foe(type)
		twin.puppet = true
		var same: bool = true
		var seen: Dictionary = {}
		for i: int in range(260):
			host._physics_process(DT)
			var buf := StreamPeerBuffer.new()
			host.net_id = 7
			host.net_write(buf)
			same = same and buf.get_size() == NetWorld.SNAP_BYTES
			buf.seek(4)
			twin.net_read(buf)
			seen[host._state] = true
			same = same and twin._state == host._state and twin._shown_anim == host._shown_anim and twin._shown_frame == host._shown_frame and absf(twin._height - host._height) < 0.3
		_ok(same and seen.size() >= 4, "%s: el invitado ve los mismos estados y cuadros %s" % [type, seen.keys()])
		host.free()
		twin.free()
	# La bola la juzga cada equipo con su jugador, y no con el del anfitrión
	var ball: Enemy = _foe("glass_scarab")
	ball.puppet = true
	ball._state = "roll"
	_me.global_position = Vector2(4.0, 0.0)
	for i: int in range(5):
		ball._puppet_step(DT)
	_ok(_me.hits.size() == 1, "La bola de una marioneta hiere una vez al jugador de aquí")
	ball._state = "open"
	ball._puppet_step(DT)
	ball._state = "roll"
	ball._puppet_step(DT)
	_ok(_me.hits.size() == 2, "Y vuelve a poder en la siguiente carrera")
	ball.free()


func _in_world() -> void:
	GameState.start_new_run(777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	for zone_id: String in ["glass_dunes", "amber_hive", "endless_archive"]:
		world.load_zone(zone_id)
		world.get_player().set("_invuln_timer", 9999.0)
		var all: bool = true
		for n: Node in _tree.get_nodes_in_group("enemies"):
			if n is Enemy and not n.is_queued_for_deletion():
				all = all and FoeLooks.style_of_look((n as Enemy).look) == FoeLooks.style_of(zone_id)
		_ok(all, "%s: todo el mundo con su aspecto" % zone_id)
		var type: String = FoeLooks.CAST[FoeLooks.style_of(zone_id)][0]
		var at: Vector2 = world.get_player().global_position + Vector2(40.0, 0.0)
		var e: Enemy = world.spawn_enemy(type, at, 16, true)
		if type == "ink_tome":
			var before: int = world.get_effects_layer().get_child_count()
			e._guard_dir = Vector2.RIGHT
			FoeMoves._pages(e)
			var shot: Projectile = world.get_effects_layer().get_child(-1) as Projectile
			_ok(world.get_effects_layer().get_child_count() >= before + 3 and shot != null and str(shot._look[0]) == "proj_folio@archive", "El tomo lanza tres páginas")
		var fx: DeathFx = world.get_node("DeathFx") as DeathFx
		fx.clear()
		e.take_damage(1.0e9, 0)
		_ok(fx.active_count() > 10, "%s: cae soltando su material" % type)
		await _tree.physics_frame
	# Los disparos de jefe conservan su dibujo aunque la zona tenga el suyo
	world.spawn_foe_projectile(Vector2.ZERO, Vector2.RIGHT, 100.0, 1.0, 0, "proj_tech", 2.6)
	_ok(((world.get_effects_layer().get_child(-1) as Projectile)._look as Array).is_empty(), "Los disparos de jefe no se disfrazan")
	_tree.root.remove_child(world)
	world.queue_free()
	await _tree.process_frame
	GameState.start_new_run(777)
