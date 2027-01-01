extends RefCounted
## Pisadas: cuándo suenan (con el dibujo), qué suena, cuánto y cuántas. Se anda de verdad y se escucha
## lo que Footsteps hace sonar. Mientras falten los .ogg se prestan otros, para probar lo mismo.

const DT: float = 1.0 / 60.0

var _tree: SceneTree
var _check: Callable
var _world: Node
var _player: Player
var _center: Vector2
var _steps: Footsteps
var _heard: Array[Dictionary] = []
var _lent: Array[String] = []


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	seed(1409)
	GameState.start_new_run(1409)
	SoundManager.set_muted(false)
	_steps = SoundManager.steps
	_silent_without_files()
	_lend()
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(_world)
	_player = _world.call("get_player") as Player
	_world.call("load_zone", "dungeon_boss", "default")
	_world.set("_sleep_timer", 1e9)
	await _frames(3)
	var z: ZoneData = _world.call("get_current_zone") as ZoneData
	_center = z.tile_to_world(z.boss_spawn)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	_player._invuln_timer = 1e9
	_player.set_physics_process(false)
	_player.global_position = _center
	_steps.set_process(false)
	_steps.tap = _listen
	await _frames(2)
	await _hero()
	_grounds()
	await _ally()
	await _casts()
	await _own_states()
	await _asleep()
	await _bosses()
	await _guests()
	await _distance()
	await _crowd()
	await _voices()
	await _cost()
	_steps.tap = Callable()
	_steps.hush()
	_steps.set_process(true)
	for id: String in _lent:
		(SoundManager.bank().get("_paths") as Dictionary).erase(id)
	tree.root.remove_child(_world)
	_world.queue_free()
	await tree.process_frame


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, msg)


func _frames(n: int) -> void:
	for i: int in range(n):
		await _tree.physics_frame


func _listen(id: String, db: float, pitch: float, who: Node2D) -> void:
	_heard.append({"id": id, "db": db, "pitch": pitch, "who": who})


func _clear() -> void:
	_heard.clear()
	_steps.hush()
	_steps._now += 10.0


func _ids() -> Array[String]:
	var out: Array[String] = []
	for h: Dictionary in _heard:
		if not out.has(h["id"]):
			out.append(h["id"])
	return out


func _only(id: String) -> bool:
	var ids: Array[String] = _ids()
	return ids.size() == 1 and ids[0] == id


func _silent_without_files() -> void:
	var me := Node2D.new()
	_tree.root.add_child(me)
	me.add_to_group("player")
	_steps.tap = _listen
	_steps.hero("step_no_existe", false)
	_steps.foe(me, "walk_no_existe")
	_ok(_heard.is_empty(), "Un sonido sin archivo calla")
	_steps.tap = Callable()
	_steps._ear = null
	me.free()


func _lend() -> void:
	var paths: Dictionary = SoundManager.bank().get("_paths")
	for id: String in StepBook.all_ids():
		if not paths.has(id):
			paths[id] = (paths["hit"] as Array[String]).duplicate()
			_lent.append(id)
	print("   pisadas prestadas: %d de %d" % [_lent.size(), StepBook.all_ids().size()])


# --- Héroe ----------------------------------------------------------------------------------

func _walk_hero(seconds: float, action: String = "move_right") -> float:
	await _tree.physics_frame
	var from: Vector2 = _player.global_position
	Input.action_press(action)
	for i: int in range(roundi(seconds / DT)):
		_steps._now += DT
		_player._physics_process(DT)
	Input.action_release(action)
	return from.distance_to(_player.global_position)


func _hero() -> void:
	var stride: float = 110.0 * HeroMotion.duration("walk") * 0.5
	var counts: Array[int] = []
	for slow: float in [1.0, 0.5]:
		_player.global_position = _center + Vector2(-60.0, 0.0)
		_player._mire_mult = slow
		_player._mire_until = Engine.get_physics_frames() + 1000
		_clear()
		var gone: float = await _walk_hero(1.0)
		counts.append(_heard.size())
		_ok(gone > 40.0 and absf(float(_heard.size()) - gone / stride) <= 1.0, "Un paso por zancada: %d en %.0f px" % [_heard.size(), gone])
		_ok(_only("step_nave"), "En la nave suena la nave %s" % [_ids()])
	_ok(counts[0] > counts[1], "Más deprisa, más pasos %s" % [counts])
	_player._mire_until = 0
	_player.global_position = _center
	_clear()
	for i: int in range(60):
		_player._physics_process(DT)
	_ok(_heard.is_empty(), "Quieto no pisa")
	# Impulso, salto forzado y asiento
	_player._dash_dir = Vector2.RIGHT
	_player._dash_timer = 0.5
	await _walk_hero(0.45)
	_player._dash_timer = 0.0
	_ok(_heard.is_empty(), "En la esquiva no pisa")
	_player.force_move(_center, 0.5, 14.0, Callable())
	await _walk_hero(0.45)
	_ok(_heard.is_empty(), "En un salto no pisa")
	_player._cancel_force_move()
	_player.sit_down(_center, false)
	await _walk_hero(0.8)
	_ok(_heard.is_empty(), "Sentado no pisa")
	_player.leave_seat()
	_player.global_position = _center + Vector2(-60.0, 0.0)
	_player._set_lift(200.0)
	await _walk_hero(0.8)
	_ok(_heard.is_empty(), "En el aire no pisa")
	_player._set_lift(0.0)
	_player.global_position = _center + Vector2(-60.0, 0.0)
	_player.enter_stealth(30.0)
	await _walk_hero(0.8)
	_ok(not _heard.is_empty() and float(_heard[0]["db"]) <= Footsteps.HERO_DB - 10.0, "En sigilo, mucho más bajo")
	_player.break_stealth()
	SoundManager.set_muted(true)
	_clear()
	_player.global_position = _center + Vector2(-60.0, 0.0)
	await _walk_hero(0.8)
	_ok(_heard.is_empty(), "Silenciado no suena")
	SoundManager.set_muted(false)
	for v: Node in _steps.get_children():
		_ok(v.get("bus") == &"SFX", "%s va por el bus de efectos" % v.name)
	_player.global_position = _center


func _grounds() -> void:
	var home: String = GameState.current_zone_id
	var zones: Array[String] = []
	for z: Dictionary in ZoneRegistry.ZONES:
		zones.append(str(z["id"]))
	for id: String in zones:
		GameState.current_zone_id = id
		var main: String = ZoneRegistry.parent_of(id) if ZoneRegistry.is_cave(id) else id
		_ok(StepBook.GROUND.has(main), "%s tiene suelo propio" % id)
		_player.velocity = Vector2(110.0, 0.0)
		_player._walk_phase = 0.49
		_player._last_step = 0
		_clear()
		_player._advance_walk(DT, Vector2.RIGHT, 1.0)
		_ok(_only(StepBook.GROUND.get(main, "")), "%s suena a su suelo %s" % [id, _ids()])
	GameState.current_zone_id = home
	_player.velocity = Vector2.ZERO


# --- Aliado ---------------------------------------------------------------------------------

func _ally() -> void:
	var r := RemotePlayer.new()
	_player.get_parent().add_child(r)
	r.set_process(false)
	# Se graba lo que manda un jugador al andar y se lo hace andar aquí, como si fuera otro
	var film: Array[PackedFloat32Array] = []
	_player.global_position = _center + Vector2(-60.0, 0.0)
	_clear()
	await _tree.physics_frame
	Input.action_press("move_right")
	for i: int in range(60):
		_player._physics_process(DT)
		if i % 3 == 0:
			film.append(_player.net_pose())
	Input.action_release("move_right")
	var mine: int = _heard.size()
	var loud: float = float(_heard[0]["db"])
	_player.global_position = _center
	_clear()
	for pose: PackedFloat32Array in film:
		_steps._now += 0.05
		r.apply_pose(pose)
	_ok(mine >= 2 and absi(_heard.size() - mine) <= 1, "Los pasos del compañero son los que dio (%d de %d)" % [_heard.size(), mine])
	_ok(_heard.all(func(h: Dictionary) -> bool: return float(h["db"]) < loud - 3.0 and h["who"] == r), "Y suenan más bajo que los propios")
	for flag: int in [RemotePlayer.F_DASH, RemotePlayer.F_SEATED, RemotePlayer.F_DOWN]:
		_clear()
		for pose: PackedFloat32Array in film:
			var bent: PackedFloat32Array = pose.duplicate()
			bent[RemotePlayer.FLAGS] = float(int(bent[RemotePlayer.FLAGS]) | flag)
			r.apply_pose(bent)
		_ok(_heard.is_empty(), "Un compañero en esquiva, sentado o caído no pisa (%d)" % flag)
	# Atacando sobre la marcha las piernas siguen: mismo compás con cuadros de "<acción>_run"
	_clear()
	var run_anim: int = HeroMotion.names().find("attack_run")
	for i: int in range(24):
		var pose: PackedFloat32Array = film[0].duplicate()
		pose[RemotePlayer.ANIM] = float(run_anim)
		pose[RemotePlayer.FRAME] = float(HeroMotion.run_frame(2, i % 8))
		r.apply_pose(pose)
	_ok(_heard.size() == 5, "Atacando en marcha pisa igual (%d)" % _heard.size())
	r.queue_free()


# --- Enemigos -------------------------------------------------------------------------------

func _foe(type: String, guardian: bool = false, at: Vector2 = Vector2(100.0, 0.0)) -> Enemy:
	var e: Enemy = (load("res://src/entities/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.setup(type, 8, guardian)
	if guardian:
		e.make_guardian({"name": "Prueba", "type": type, "move": "nova"})
	e.global_position = _center + at
	_player.get_parent().add_child(e)
	e.set_physics_process(false)
	e._spawn_timer = 0.0
	e._attack_timer = 1e9
	e._move_rest = 1e9
	return e


## Anda unos segundos y comprueba en cada pisada que el dibujo apoya.
func _march(e: Enemy, seconds: float) -> bool:
	var fair: bool = true
	for i: int in range(roundi(seconds / DT)):
		var before: int = _heard.size()
		_steps._now += DT
		e._physics_process(DT)
		if _heard.size() > before:
			var lands: Array = [0, 4] if Footsteps.beats_of_foe(e.look) == 2 else [0]
			fair = fair and e._shown_anim in ["walk", "swim", "roll"] and lands.has(e._shown_frame)
	return fair


func _casts() -> void:
	var home: String = GameState.current_zone_id
	for zone: String in ZoneRegistry.CASTS:
		GameState.current_zone_id = zone
		for type: String in ZoneRegistry.CASTS[zone]:
			for chief: bool in [false, true]:
				var e: Enemy = _foe(type, chief)
				var id: String = StepBook.of_foe(e.look)
				var name: String = "%s en %s%s" % [type, zone, " (guardián)" if chief else ""]
				_ok(StepBook.all_ids().has(id), "%s tiene su pisada (%s)" % [name, e.look])
				_clear()
				var fair: bool = _march(e, 2.6)
				_ok(id != "" and _only(id), "%s suena a lo suyo %s" % [name, _ids()])
				_ok(fair, "%s suena cuando el dibujo apoya" % name)
				if chief and not _heard.is_empty():
					_ok(_heard.all(func(h: Dictionary) -> bool: return float(h["pitch"]) < 0.9), "%s suena más grave" % name)
				_clear()
				e.status.apply_freeze(5.0)
				_march(e, 1.0)
				_ok(e.status.is_frozen() and _heard.is_empty(), "%s: congelado calla" % name)
				e.status.clear()
				e._aggro_range = 0.0
				_march(e, 0.2) # se para
				_clear()
				_march(e, 1.5)
				_ok(_heard.is_empty(), "%s: quieto calla %s" % [name, _ids()])
				e.queue_free()
		await _frames(1)
	GameState.current_zone_id = home


## Rodar, volar, atacar: qué suena en los estados propios de cada especie.
func _own_states() -> void:
	for type: String in FoeLooks.TYPES:
		var near: float = {"spore_crawler": 18.0, "bone_sentinel": 26.0}.get(type, 80.0)
		var e: Enemy = _foe(type, false, Vector2(near, 0.0))
		e._guard_dir = Vector2.LEFT
		e._attack_timer = 0.0
		_clear()
		var acted: bool = false
		var rolled: int = 0
		var fair: bool = true
		for i: int in range(240):
			var before: int = _heard.size()
			_steps._now += DT
			e._physics_process(DT)
			acted = acted or e._shown_anim in ["act", "glide", "roll"]
			if _heard.size() > before:
				fair = fair and e._shown_anim in ["walk", "swim", "roll"]
				rolled += 1 if e._shown_anim == "roll" else 0
		_ok(acted and fair, "%s: atacando, volcado o deslizándose no pisa" % type)
		if type == "glass_scarab":
			_ok(rolled >= 1, "El escarabajo rueda con ruido (%d)" % rolled)
		e.queue_free()
		await _frames(1)


func _asleep() -> void:
	var e: Enemy = _foe("spore_crawler")
	e.set_physics_process(true)
	_clear()
	await _frames(60)
	_ok(not _heard.is_empty(), "Despierto, anda y suena")
	e.process_mode = Node.PROCESS_MODE_DISABLED
	_clear()
	await _frames(60)
	_ok(_heard.is_empty(), "Dormido calla")
	e.queue_free()


# --- Jefes ----------------------------------------------------------------------------------

func _bosses() -> void:
	for type: String in BossCatalog.DATA:
		var b: BossEntity = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
		b.global_position = _center
		_player.global_position = _center + Vector2(150.0, 0.0)
		_player.get_parent().add_child(b)
		b.set_physics_process(false)
		b.setup(18, type)
		_clear()
		b._attack_timer = 1e9
		_player.global_position = _center + Vector2(250.0, 0.0)
		_run_boss(b, 1.0)
		_ok(not b._activated and _heard.is_empty(), "%s: dormido calla" % type)
		b._activate()
		b._attack_timer = 1e9
		_run_boss(b, BossEntity.WAKE_TIME)
		_clear()
		_run_boss(b, 2.5)
		_ok(StepBook.of_boss(type) != "" and _only(StepBook.of_boss(type)), "%s anda con lo suyo %s" % [type, _ids()])
		var enough: int = 6 if Footsteps.beats_of_boss(type) == 4 else (3 if Footsteps.beats_of_boss(type) == 2 else 2)
		_ok(_heard.size() >= enough, "%s: al compás de su dibujo (%d)" % [type, _heard.size()])
		_clear()
		b._stagger_timer = 1.0
		_run_boss(b, 0.9)
		_ok(_heard.is_empty(), "%s: aturdido calla" % type)
		b._stagger_timer = 0.0
		var film: Array = []
		for i: int in range(120):
			b._physics_process(DT)
			if i % 4 == 0:
				film.append(b.net_state())
		b.puppet = true
		_clear()
		for state: Array in film:
			_steps._now += 4.0 * DT
			b.net_apply(state)
		_ok(_only(StepBook.of_boss(type)), "%s: también en la sala de un invitado" % type)
		b.queue_free()
		for n: Node in _tree.get_nodes_in_group("enemies"):
			n.queue_free()
		await _frames(1)
	_player.global_position = _center


func _run_boss(b: BossEntity, seconds: float) -> void:
	for i: int in range(roundi(seconds / DT)):
		_steps._now += DT
		b._physics_process(DT)


# --- Marioneta de un invitado ---------------------------------------------------------------

func _guests() -> void:
	for type: String in FoeLooks.TYPES:
		var host: Enemy = _foe(type)
		var film: Array[PackedByteArray] = []
		_clear()
		for i: int in range(180):
			_steps._now += DT
			host._physics_process(DT)
			if i % 4 == 0:
				var out := StreamPeerBuffer.new()
				host.net_write(out)
				film.append(out.data_array)
		var steps: int = _heard.size()
		host.queue_free()
		var guest: Enemy = _foe(type)
		guest.puppet = true
		var play: Callable = func() -> void:
			_clear()
			for shot: PackedByteArray in film:
				var buf := StreamPeerBuffer.new()
				buf.data_array = shot
				buf.seek(4)
				guest.net_read(buf)
				for k: int in range(4):
					_steps._now += DT
					guest._physics_process(DT)
		play.call()
		_ok(steps > 0 and absi(_heard.size() - steps) <= 1, "%s: la marioneta pisa como el del anfitrión (%d de %d)" % [type, _heard.size(), steps])
		_ok(_only(StepBook.of_foe(guest.look)), "%s: y con su sonido" % type)
		guest.process_mode = Node.PROCESS_MODE_DISABLED
		play.call()
		_ok(_heard.is_empty(), "%s: marioneta dormida calla" % type)
		guest.queue_free()
		await _frames(1)


# --- Mezcla ---------------------------------------------------------------------------------

func _distance() -> void:
	var e: Enemy = _foe("bone_sentinel")
	var last: float = INF
	for d: float in [20.0, 80.0, 160.0, 230.0]:
		_clear()
		e.global_position = _center + Vector2(d, 0.0)
		_steps.foe(e, "walk_sentinel")
		_ok(_heard.size() == 1 and float(_heard[0]["db"]) < last, "A %d px, más bajo" % d)
		last = float(_heard[0]["db"]) if not _heard.is_empty() else last
	_clear()
	for off: Vector2 in [Vector2(320.0, 0.0), Vector2(-320.0, 0.0), Vector2(0.0, 180.0), Vector2(0.0, -180.0)]:
		e.global_position = _center + off
		_steps.foe(e, "walk_sentinel")
		_steps.boss(e, "walk_colossus")
		_steps.ally(e, "step_nave", false)
	_ok(_heard.is_empty(), "Fuera de la pantalla no se oye a nadie")
	e.global_position = _center + Vector2(200.0, 0.0)
	_steps.foe(e, "walk_sentinel")
	_clear()
	_steps.boss(e, "walk_colossus")
	_ok(float(_heard[0]["db"]) > last + 6.0, "Un jefe se oye más y más lejos")
	e.queue_free()
	await _frames(1)


func _crowd() -> void:
	var foes: Array[Enemy] = []
	for i: int in range(30):
		foes.append(_foe("spore_crawler", false, Vector2.from_angle(float(i) * 2.4) * (24.0 + float(i) * 4.0)))
	_clear()
	var most: int = 0
	var recent: Array[int] = []
	for i: int in range(180):
		var before: int = _heard.size()
		_steps._now += DT
		for e: Enemy in foes:
			e._anim_time += DT
			e._walk_phase = fposmod(e._walk_phase + DT * 13.0 / 8.0, 1.0)
			e._show_frame("walk", int(e._walk_phase * 8.0))
			e._tread(true)
		recent.append(_heard.size() - before)
		if recent.size() > 12:
			recent.pop_front()
		var sum: int = 0
		for n: int in recent:
			sum += n
		most = maxi(most, sum)
	var rate: float = float(_heard.size()) / 3.0
	_ok(most <= 9 and rate < 18.0, "30 encima: %.1f pisadas por segundo y como mucho %d en 0,2 s" % [rate, most])
	_ok(rate > 6.0, "Pero la multitud se oye")
	var late: Dictionary = {}
	for h: Dictionary in _heard.slice(_heard.size() / 2):
		late[foes.find(h["who"])] = true
	_ok(late.size() <= Footsteps.WALKERS and late.keys().all(func(i: int) -> bool: return i < 9), "Se oye a los más cercanos %s" % [late.keys()])
	_ok(late.has(0), "El más cercano siempre")
	_heard.clear()
	await _walk_hero(0.8)
	_ok(not _heard.filter(func(h: Dictionary) -> bool: return h["who"] == null).is_empty(), "El héroe suena con la multitud encima")
	_player.global_position = _center
	for e: Enemy in foes:
		e.queue_free()
	await _frames(1)


func _voices() -> void:
	var pool: Array = SoundManager.get("_pool")
	var recent: Dictionary = SoundManager.get("_recent")
	recent.clear()
	SoundManager.play_sfx("hit", 0.0, -8.0)
	var size: int = pool.size()
	var busy: Array = pool.map(func(p: AudioStreamPlayer) -> AudioStream: return p.stream if p.playing else null)
	var frame: int = SoundManager.last_sfx_frame
	var kids: int = _steps.get_child_count()
	await _frames(3)
	var foes: Array[Enemy] = []
	for i: int in range(12):
		foes.append(_foe("spore_crawler", false, Vector2(20.0 + float(i) * 8.0, 0.0)))
	for i: int in range(200):
		_steps._now += 0.03
		_steps.hero("step_nave", false)
		_steps.foe(foes[i % 12], "walk_spore")
	_ok(pool.size() == size and _steps.get_child_count() == kids and kids <= 14, "Ni la reserva de efectos ni la suya crecen (%d, %d)" % [size, kids])
	var still: bool = true
	for i: int in range(size):
		still = still and (busy[i] == null or (pool[i] as AudioStreamPlayer).stream == busy[i])
	_ok(still, "Un paso no quita la voz a un golpe")
	_ok(SoundManager.last_sfx_frame == frame, "No cuenta como efecto pedido")
	_ok(recent.keys() == ["hit"], "Ni gasta el límite de los demás %s" % [recent.keys()])
	SoundManager.set_muted(true)
	_ok(_steps.get_children().all(func(v: Node) -> bool: return not bool(v.get("playing"))), "Silenciar corta las que suenan")
	SoundManager.set_muted(false)
	for e: Enemy in foes:
		e.queue_free()
	await _frames(1)


func _cost() -> void:
	var foes: Array[Enemy] = []
	for i: int in range(140):
		foes.append(_foe("spore_crawler", false, Vector2.from_angle(float(i)) * (20.0 + float(i) * 2.0)))
		foes[i]._shown_anim = "walk"
	await _frames(1)
	_steps.tap = Callable()
	var best: float = INF
	for round_i: int in range(5):
		var spent: int = 0
		for i: int in range(60):
			_steps._now += DT
			for e: Enemy in foes:
				e._walk_phase = fposmod(e._walk_phase + DT * 13.0 / 8.0, 1.0)
				e._shown_frame = int(e._walk_phase * 8.0)
			var from: int = Time.get_ticks_usec()
			for e: Enemy in foes:
				e._tread(true)
			spent += Time.get_ticks_usec() - from
		best = minf(best, float(spent) / 60000.0)
	print("   140 andando: %.3f ms por fotograma" % best)
	# El objetivo es 0,3 ms con el equipo tranquilo; el margen es para las suites en paralelo
	_ok(best < 0.8, "140 andando cuestan muy poco (%.3f ms)" % best)
	_steps.tap = _listen
	for e: Enemy in foes:
		e.queue_free()
	await _frames(1)
