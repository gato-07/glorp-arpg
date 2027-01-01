class_name BossEntity
extends CharacterBody2D
## Cuerpo común de los jefes: despertar, ritmo de ataques, avisos, segunda fase, aturdimiento,
## animación y muerte. La ficha de cada uno está en BossCatalog y sus ataques en su BossBrain.

signal boss_killed(boss_pos: Vector2)

const ACTIVATE_RANGE: float = 175.0
const FLOATERS: Array[String] = ["boss_seraph", "boss_archon", "boss_queen"]
## Ataques cuyo sostén se reproduce entero de principio a fin en vez de repetirse.
const PROGRESS_HOLD: Array[String] = ["leap", "toll"]
const WAKE_TIME: float = 1.15
const PHASE_TIME: float = 1.20
## Fracción de PHASE_TIME en la que el cuerpo se rompe (cuadro 6 de 14 de la animación).
const PHASE_BREAK: float = 6.0 / 14.0
const STAGGER_TIME: float = 0.75
const STAGGER_COOLDOWN: float = 9.0
## Vida (fracción) que hay que quitarle de golpe para que se tambalee; la cuenta se enfría sola.
const STAGGER_POISE: float = 0.11
## Segunda fase: ataca más seguido y se mueve más deprisa.
const PHASE2_WAIT: float = 0.70
const PHASE2_SPEED: float = 1.35
## Herido hace menos de esto, da el rodeo que haga falta: no se le puede matar desde detrás de un muro.
const SORE_TIME: float = 8.0

var boss_type: String = "boss_archon"
var boss_name: String = "Arconte Crono-Viscoso"
var boss_subtitle: String = "Señor de la Bobina Oscura"
var boss_level: int = 3
var max_hp: float = 2050.0
var hp: float = 2050.0
var move_speed: float = 34.0
var xp_reward: int = 350

var _aura_color: Color = Color("#5CE1D6")
var _phase2_color: Color = Color("#C24BFF")
var _phase2_toast: String = ""
var _data: Dictionary = {}
var _brain: BossBrain = null

var _activated: bool = false
var _phase2: bool = false
var _second_look: bool = false
var _dead: bool = false
var _anim_time: float = 0.0
var _attack_timer: float = 1.2
var _attack_index: int = 0
var _windup_timer: float = 0.0
var _windup_total: float = 0.34
var _gesture: String = ""
var _release_timer: float = 0.0
var _release_total: float = 0.34
var _hold_timer: float = 0.0
var _hold_total: float = 0.0
var _hurt_timer: float = 0.0
var _wake_timer: float = 0.0
var _phase_timer: float = 0.0
var _phase_queued: bool = false
var _stagger_timer: float = 0.0
var _stagger_wait: float = 0.0
var _poise: float = 0.0
var _root_timer: float = 0.0
var _busy: bool = false
var _home_in_room: bool = false
var _walk_phase: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _jolt: Vector2 = Vector2.ZERO
var _hit_tilt: float = 0.0
var _hit_freeze: float = 0.0
var _height: float = 0.0
var _pending_attack: int = -1
var _flash_timer: float = 0.0

## Avisos pendientes: es la misma lista que _layer.warnings.
var _hazards: Array[Dictionary] = []
var _queued_actions: Array[Dictionary] = []
var _lunge_timer: float = 0.0
var _lunge_total: float = 0.36
var _lunge_dir: Vector2 = Vector2.RIGHT
var _lunge_speed: float = 205.0
var _lunge_damage: float = 0.0
var _lunge_type: int = 0
var _lunge_hit: bool = false
var _leap: Dictionary = {}
var _ghost_timer: float = 0.0
var _minions: Array[Node] = []

var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _layer: HazardLayer = null
var _has_texture: bool = false
var status: StatusEffects = StatusEffects.new(self, true)
var _anims: Dictionary = {}
var _art_pending: Array[PackedStringArray] = []
var _is_set_up: bool = false

## Sala: ver Enemy. La marioneta dibuja lo que manda el anfitrión y juzga los peligros para su jugador.
var net_id: int = 0
var puppet: bool = false
var net_last_hitter: int = 1
var _target: Node2D = null
var _sore: float = 0.0
var _path: FoePaths = null
var _look: float = 0.0
var _walled: bool = false
var _glide: Glide = null
var _shown_anim: String = "sleep"
var _shown_frame: int = 0
var _gait: Footsteps.Gait = Footsteps.Gait.new()


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 1
	_ensure_nodes()
	LightField.glow(self, 104.0, _aura_color, Vector2.ZERO, "breath", 0.55)
	# El mundo lo añade y lo configura justo después: aún no se sabe qué arte dibujar
	if _is_set_up:
		_apply_visuals()


func setup(p_level: int = 3, p_boss_type: String = "boss_archon") -> void:
	boss_level = maxi(1, p_level)
	boss_type = p_boss_type if BossCatalog.DATA.has(p_boss_type) else "boss_archon"
	_configure_boss_archetype()
	_is_set_up = true
	hp = max_hp
	_activated = false
	_phase2 = false
	_second_look = false
	_dead = false
	_ensure_nodes()
	_layer.clear()
	_queued_actions.clear()
	status.clear()
	_attack_timer = 0.45
	_attack_index = 0
	_windup_timer = 0.0
	_release_timer = 0.0
	_hold_timer = 0.0
	_phase_timer = 0.0
	_phase_queued = false
	_stagger_timer = 0.0
	_stagger_wait = 0.0
	_poise = 0.0
	_root_timer = 0.0
	_busy = false
	_height = 0.0
	_leap = {}
	_pending_attack = -1
	_lunge_timer = 0.0
	if is_node_ready():
		_apply_visuals()


func _configure_boss_archetype() -> void:
	_data = BossCatalog.get_data(boss_type)
	var hp_curve: Array = _data["hp"] as Array
	boss_name = str(_data["name"])
	boss_subtitle = str(_data["subtitle"])
	max_hp = float(hp_curve[0]) + float(hp_curve[1]) * float(boss_level)
	move_speed = float(_data["speed"])
	xp_reward = int(_data["xp"])
	_aura_color = _data["aura"] as Color
	_phase2_color = _data["aura2"] as Color
	_phase2_toast = str(_data["toast"]) % boss_name
	_brain = BossCatalog.make_brain(boss_type)
	_brain.boss = self


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -14.0)
		add_child(_sprite)
	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 12.0
		_collision.shape = shape
		_collision.position = Vector2(0.0, -4.0)
		add_child(_collision)
	if _layer == null:
		_layer = HazardLayer.new()
		_hazards = _layer.warnings
		add_child(_layer)


func _apply_visuals() -> void:
	if _sprite == null:
		return
	_anims.clear()
	_gait.set_up(StepBook.of_boss(boss_type), Footsteps.beats_of_boss(boss_type))
	var minions: Array[String] = []
	for type: String in _data["minions"]: # con el aspecto de esta zona
		minions.append(FoeLooks.sprite_for(type, GameState.current_zone_id))
	CreatureArt.warm(boss_type, minions)
	_art_pending.clear()
	for id: String in [boss_type] + minions:
		for anim: String in CreatureArt.anims_of(id):
			_art_pending.append(PackedStringArray([id, anim]))
	_has_texture = true
	_show_frame("sleep", 0)
	queue_redraw()


# --- Consultas y ayudas para los BossBrain --------------------------------------

func patterns() -> Array:
	return _data["patterns"] as Array


func pattern_count() -> int:
	return patterns().size() if _phase2 else int(_data["phase1"])


## Su lumbre: tenue dormido, viva despierto y más con el segundo aspecto. Sube con él cuando salta.
func light_shape() -> Array:
	var power: float = 0.45 if not _activated else (1.35 if _second_look else 1.0)
	return [Vector2(0.0, -14.0 - _height), Vector2.ZERO, power, aura_now()]


func aura_now() -> Color:
	return _phase2_color if _second_look else _aura_color


func get_player() -> Node2D:
	_target = Targets.pick(self, _target)
	return _target


func aim_at(player: Node2D) -> Vector2:
	var d: Vector2 = player.global_position - global_position if player != null else Vector2.RIGHT
	return d.normalized() if d.length_squared() > 0.01 else Vector2.RIGHT


func sfx(id: String, volume_db: float) -> void:
	Net.world.foe_event(self, "sfx", [id, volume_db])
	SoundManager.play_sfx(id, 0.08, volume_db)


## Cada jefe ruge con lo suyo.
func roar_id() -> String:
	return "boss_roar_" + boss_type.trim_prefix("boss_")


func burst(at: Vector2, color: Color, radius: float) -> void:
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", at, color, radius)


func shake(strength: float) -> void:
	Net.world.foe_event(self, "shake", [strength])
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", strength)


func lightning(points: Array[Vector2]) -> void:
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_chain_lightning"):
		wr.call("spawn_chain_lightning", points)


## Onda que sale del jefe; solo adorno.
func wave(color: Color, radius: float) -> void:
	Net.world.foe_event(self, "wave", [color, radius])
	_layer.add_wave(global_position, radius, color)


func leave_ghost(color: Color, life: float = 0.28) -> void:
	Net.world.foe_event(self, "ghost", [color, life])
	if _sprite.texture != null:
		_layer.add_ghost(_sprite.texture, global_position + _sprite.position, _sprite.offset, _sprite.flip_h, color, life)


## Sala del jefe en tiles; vacía si la zona no tiene o el jefe no despertó dentro de ella.
func _room() -> Rect2i:
	var z: ZoneData = _zone()
	return z.boss_room_rect if z != null and _home_in_room else Rect2i()


func _zone() -> ZoneData:
	var wr: Node = _get_world_root()
	return wr.call("get_current_zone") as ZoneData if wr != null and wr.has_method("get_current_zone") else null


## Punto pisable más cercano a want, con sitio alrededor y dentro de la sala del jefe.
func safe_spot(want: Vector2) -> Vector2:
	var z: ZoneData = _zone()
	if z == null:
		return want
	var room: Rect2i = _room()
	var bounds := Rect2i(0, 0, z.width, z.height) if not room.has_area() else room
	var tile: Vector2i = z.world_to_tile(want).clamp(bounds.position, bounds.end - Vector2i.ONE)
	if z.world_to_tile(want) == tile and _roomy(z, tile):
		return want
	for r: int in range(0, 14):
		var best: Vector2i = Vector2i(-1, -1)
		var best_d: float = INF
		for y: int in range(-r, r + 1):
			for x: int in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var q: Vector2i = tile + Vector2i(x, y)
				if bounds.has_point(q) and _roomy(z, q):
					var d: float = z.tile_to_world(q).distance_squared_to(want)
					if d < best_d:
						best_d = d
						best = q
		if best.x >= 0:
			return z.tile_to_world(best)
	return global_position


# El cuerpo mide casi dos tiles: además del suyo deben pisarse los cuatro vecinos.
func _roomy(z: ZoneData, t: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not z.is_walkable(t.x + d.x, t.y + d.y):
			return false
	return true


func summon(enemy_type: String, offset: Vector2) -> void:
	var wr: Node = _get_world_root()
	if wr == null or not wr.has_method("spawn_enemy"):
		return
	var at: Vector2 = safe_spot(global_position + offset)
	var minion: Node = wr.call("spawn_enemy", enemy_type, at, boss_level, false) as Node
	if minion != null:
		_minions.append(minion)
		burst(at, aura_now(), 22.0)


func minions_alive(enemy_type: String) -> int:
	var n: int = 0
	for i: int in range(_minions.size() - 1, -1, -1):
		if not is_instance_valid(_minions[i]) or _minions[i].is_queued_for_deletion():
			_minions.remove_at(i)
		elif str(_minions[i].get("enemy_type")) == enemy_type:
			n += 1
	return n


func start_lunge(dir: Vector2, speed: float, duration: float, dmg: float, dmg_type: int) -> void:
	_lunge_dir = dir
	_lunge_speed = speed
	_lunge_timer = duration
	_lunge_total = duration
	_lunge_damage = dmg
	_lunge_type = dmg_type
	_lunge_hit = false


func start_leap(to: Vector2, duration: float, height: float) -> void:
	_leap = {"from": global_position, "to": to, "t": 0.0, "dur": duration, "height": height}
	_layer.add_wave(global_position, 28.0, _aura_color)


func set_busy(value: bool) -> void:
	_busy = value


func hold_gesture(duration: float) -> void:
	_hold_timer = duration
	_hold_total = duration
	_release_timer = 0.0


func release_now() -> void:
	_hold_timer = 0.0
	_start_release(0.60)


func root_for(duration: float) -> void:
	_root_timer = maxf(_root_timer, duration)


## ¿Está a mitad de un movimiento que no se puede cortar?
func _airborne() -> bool:
	return _busy or not _leap.is_empty() or _lunge_timer > 0.0


# --- Animación ------------------------------------------------------------------

func _frames(anim: String) -> Array:
	var key: String = anim
	if _second_look and anim != "phase" and anim != "wake" and anim != "sleep":
		key += BossMotion.SUFFIX_P2
	if not _anims.has(key):
		_anims[key] = PixelArtFactory.get_animation_frames(boss_type, key)
	return _anims[key] as Array


# Sube a la gráfica lo que el hilo ya haya dibujado, una animación por cuadro.
func _preload_step() -> void:
	if _art_pending.is_empty():
		return
	var id: String = _art_pending[0][0]
	var anim: String = _art_pending[0][1]
	if not CreatureArt.is_warm(id, anim):
		return
	_art_pending.remove_at(0)
	var frames: Array = PixelArtFactory.get_animation_frames(id, anim)
	if id == boss_type:
		_anims[anim] = frames


func _show_frame(anim: String, idx: int) -> void:
	var frames: Array = _frames(anim)
	_shown_anim = anim
	_shown_frame = idx
	var tex: Texture2D = frames[clampi(idx, 0, frames.size() - 1)] as Texture2D
	if _sprite.texture != tex:
		_sprite.texture = tex
		_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 4.0)


func _start_release(duration: float) -> void:
	_release_total = duration
	_release_timer = duration
	_squash = Vector2(1.10, 0.92)


## Tras el aviso: si el ataque dejó peligros en el suelo, sostiene el gesto y lo descarga justo
## cuando estallan; si encoló proyectiles, la descarga dura hasta el último.
func _begin_follow_through() -> void:
	if _busy:
		return
	var fuse: float = _layer.fuse_left()
	if fuse > 0.0 and _lunge_timer <= 0.0:
		hold_gesture(fuse)
		return
	var tail: float = 0.0
	for q: Dictionary in _queued_actions:
		tail = maxf(tail, float(q["delay"]))
	_start_release(maxf(_lunge_timer + 0.35, tail + 0.40))


func _animate(delta: float, move_ratio: float) -> void:
	if _sprite == null or not _has_texture:
		return
	if _hit_freeze > 0.0:
		_hit_freeze = maxf(0.0, _hit_freeze - delta)
		_sprite.scale = _squash
		_sprite.rotation = _hit_tilt
		_sprite.position = _jolt + Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8)) - Vector2(0.0, _height)
		return
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_walk_phase = fposmod(_walk_phase + delta * CreatureArt.loop_fps(boss_type, true) / 8.0 * move_ratio, 1.0)

	var seg: Array = BossMotion.segments(boss_type, _gesture)
	var n_wind: int = int(seg[0])
	var n_hold: int = int(seg[1])
	if not _activated:
		_show_frame("sleep", int(_anim_time * 3.0) % 8)
	elif _phase_timer > 0.0:
		_show_frame("phase", int((1.0 - _phase_timer / PHASE_TIME) * 14.0))
	elif _wake_timer > 0.0:
		_show_frame("wake", int((1.0 - _wake_timer / WAKE_TIME) * 12.0))
	elif _stagger_timer > 0.0:
		var u: float = 1.0 - _stagger_timer / STAGGER_TIME
		_show_frame("stagger", int(u * 8.0))
	elif _windup_timer > 0.0:
		_show_frame(_gesture, mini(n_wind - 1, int((1.0 - _windup_timer / _windup_total) * float(n_wind))))
	elif _hold_timer > 0.0 and n_hold > 0:
		var k: int = int(_anim_time * 9.0) % n_hold
		if PROGRESS_HOLD.has(_gesture):
			k = mini(n_hold - 1, int((1.0 - _hold_timer / maxf(0.01, _hold_total)) * float(n_hold)))
		_show_frame(_gesture, n_wind + k)
	elif _release_timer > 0.0:
		_show_frame(_gesture, n_wind + n_hold + mini(int(seg[2]) - 1, int((1.0 - _release_timer / _release_total) * float(seg[2]))))
	elif _hurt_timer > 0.0:
		_show_frame("hurt", int((1.0 - _hurt_timer / 0.18) * 3.0))
	elif move_ratio > 0.05:
		_show_frame("walk", int(_walk_phase * 8.0))
	else:
		_show_frame("idle", int(_anim_time * CreatureArt.loop_fps(boss_type, false)) % 8)
	_tread()
	_pose_sprite(delta)


func _tread() -> void:
	if _gait.lands(_shown_anim == "walk", _shown_frame):
		SoundManager.steps.boss(self, _gait.id)


func _pose_sprite(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, clampf(delta * 11.0, 0.0, 1.0))
	_jolt = _jolt.move_toward(Vector2.ZERO, delta * 30.0)
	_hit_tilt = lerpf(_hit_tilt, 0.0, clampf(delta * 11.0, 0.0, 1.0))
	_sprite.scale = _squash
	_sprite.position = _jolt - Vector2(0.0, _height)
	if FLOATERS.has(boss_type) and _activated:
		_sprite.position.y -= 2.0 + sin(_anim_time * 2.4) * 2.2
	var move_tilt: float = clampf(velocity.x / 200.0, -1.0, 1.0) * 0.12
	_sprite.rotation = lerpf(_sprite.rotation, move_tilt + _hit_tilt, clampf(delta * 12.0, 0.0, 1.0))


func _draw() -> void:
	if _brain != null:
		_brain.draw_under(self)
	if boss_type != "boss_eel":
		# En el aire la sombra se encoge: se lee la altura del salto
		var lift: float = 1.0 - clampf(_height / 110.0, 0.0, 0.5)
		draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.52))
		draw_circle(Vector2.ZERO, 16.0 * lift, Color(0.0, 0.0, 0.0, 0.44))
		if _activated:
			var a: Color = aura_now()
			draw_circle(Vector2.ZERO, 20.0 * lift, Color(a.r, a.g, a.b, 0.28 + 0.12 * sin(_anim_time * 4.0) if _second_look else 0.18 + 0.08 * sin(_anim_time * 3.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if status.any_active():
		status.draw_on(self, -48.0, 14.0, _anim_time)


# --- Bucle ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if puppet:
		_puppet_step(delta)
		return
	if not _is_set_up:
		setup(boss_level, boss_type)
	if status.any_active():
		status.tick(delta)
		if _dead:
			return
	_sprite.self_modulate = status.tint()
	_preload_step()
	_anim_time += delta
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_sprite.modulate = Color(2.8, 2.8, 2.8, 1.0) if _flash_timer > 0.0 else Color.WHITE

	var player_node: Node2D = get_player()
	# Los peligros, y el jefe mientras vuela hacia ellos, no se ralentizan: el aviso no miente.
	_tick_hold(delta)
	_tick_leap(delta)
	_update_hazards(delta)
	if _dead:
		return
	_brain.tick(delta, player_node)
	_update_queued_actions(delta, player_node)
	_root_timer = maxf(0.0, _root_timer - delta)

	# La ralentización afecta al movimiento y a la cadencia
	var time_scale: float = status.time_scale()
	delta *= time_scale
	_release_timer = maxf(0.0, _release_timer - delta)
	queue_redraw()

	if player_node == null:
		_animate(delta, 0.0)
		return
	var dist: float = global_position.distance_to(player_node.global_position)
	var dir: Vector2 = aim_at(player_node)

	if not _activated:
		_animate(delta, 0.0)
		if dist <= ACTIVATE_RANGE:
			_activate()
		return
	if absf(dir.x) > 0.15 and _hold_timer <= 0.0 and _lunge_timer <= 0.0:
		_sprite.flip_h = dir.x < 0.0

	if _wake_timer > 0.0:
		var before: float = _wake_timer
		_wake_timer = maxf(0.0, _wake_timer - delta)
		# El rugido coincide con el cuadro en que se yergue
		if before > WAKE_TIME * 0.42 and _wake_timer <= WAKE_TIME * 0.42:
			sfx(roar_id(), -4.0)
			wave(_aura_color, 54.0)
			shake(3.4)
		_stand(delta)
		return
	if _phase_queued and not _airborne():
		_start_phase_two()
	if _phase_timer > 0.0:
		_tick_phase(delta)
		return
	if _lunge_timer > 0.0:
		_tick_lunge(delta, player_node)
		return
	_stagger_wait = maxf(0.0, _stagger_wait - delta)
	_poise = maxf(0.0, _poise - max_hp * 0.03 * delta)
	if _stagger_timer > 0.0:
		_stagger_timer = maxf(0.0, _stagger_timer - delta)
		_stand(delta)
		return
	if _windup_timer > 0.0:
		_windup_timer -= delta
		if _flash_timer <= 0.0:
			# El destello crece con la carga: se lee cuánto falta
			_sprite.modulate = Color.WHITE.lerp(aura_now().lerp(Color.WHITE, 0.5) * 1.35, clampf(0.75 - _windup_timer / _windup_total, 0.0, 0.6))
		_stand(delta)
		if _windup_timer <= 0.0:
			_sprite.modulate = Color.WHITE
			_execute_pending_attack(dir, player_node)
			_begin_follow_through()
		return
	if _airborne():
		_animate(delta, 0.0)
		return

	var move_dir: Vector2 = _way_round(player_node, delta)
	if move_dir != Vector2.ZERO:
		pass
	elif dist > 118.0:
		move_dir = dir
	elif dist < 62.0:
		move_dir = -dir * 0.72
	else:
		move_dir = Vector2(-dir.y, dir.x) * sin(_anim_time * 0.9) * 0.68
	# Con el gesto en alto se planta; los que flotan siguen a la deriva
	if _root_timer > 0.0:
		move_dir = Vector2.ZERO
	elif _hold_timer > 0.0 or _release_timer > 0.0:
		move_dir *= 0.45 if FLOATERS.has(boss_type) else 0.0
	# Herido desde detrás de un muro: primero llegar, luego atacar
	var coming: bool = _walled and _sore > 0.0 and dist > ACTIVATE_RANGE
	velocity = move_dir * (move_speed * (PHASE2_SPEED if _phase2 else 1.0) * (FoeAlert.RUSH if coming else 1.0)) * time_scale
	move_and_slide()
	_animate(delta, move_dir.length())

	if not coming:
		_attack_timer -= delta
	if _attack_timer <= 0.0:
		_pending_attack = _attack_index % pattern_count()
		_attack_index += 1
		var spec: Array = patterns()[_pending_attack] as Array
		_gesture = str(spec[0])
		_windup_timer = float(spec[1])
		_windup_total = _windup_timer
		_hold_timer = 0.0
		_release_timer = 0.0
		_attack_timer = float(spec[2]) * (PHASE2_WAIT if _phase2 else 1.0)


func _stand(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	_animate(delta, 0.0)


# Hacia dónde rodear si le están pegando y no hay paso recto hasta el jugador; cero si no hace falta.
func _way_round(prey: Node2D, delta: float) -> Vector2:
	_sore = maxf(0.0, _sore - delta)
	if _sore <= 0.0:
		return Vector2.ZERO
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_walled = not _open_way(prey.global_position)
	if not _walled:
		return Vector2.ZERO
	if _path == null:
		_path = FoePaths.new()
		_path.wide = true
	return _path.toward(_zone(), global_position, prey.global_position, delta)


# De lejos cuentan también los hombros: su cuerpo no cabe por donde pasa una línea.
func _open_way(to: Vector2) -> bool:
	var side: Vector2 = global_position.direction_to(to).orthogonal() * 11.0
	if not FoePaths.clear(_zone(), global_position, to, false):
		return false
	return global_position.distance_to(to) <= 118.0 or (FoePaths.clear(_zone(), global_position + side, to, false) and FoePaths.clear(_zone(), global_position - side, to, false))


func _tick_hold(delta: float) -> void:
	if _hold_timer <= 0.0:
		return
	_hold_timer -= delta
	if _hold_timer <= 0.0:
		if _busy:
			_hold_timer = 0.001
		else:
			_start_release(0.50)


func _tick_leap(delta: float) -> void:
	if _leap.is_empty():
		return
	_leap["t"] = float(_leap["t"]) + delta
	var u: float = clampf(float(_leap["t"]) / float(_leap["dur"]), 0.0, 1.0)
	# Sube deprisa, cuelga un instante y cae a plomo
	global_position = (_leap["from"] as Vector2).lerp(_leap["to"] as Vector2, smoothstep(0.0, 0.85, u))
	_height = float(_leap["height"]) * (1.0 - pow(absf(u * 2.0 - 0.96) / 1.04, 2.4))
	_ghost_timer -= delta
	if _ghost_timer <= 0.0:
		_ghost_timer = 0.07
		leave_ghost(_aura_color)
	if u >= 1.0:
		_leap = {}
		_height = 0.0
		_squash = Vector2(1.25, 0.76)


func _tick_lunge(delta: float, player_node: Node2D) -> void:
	_lunge_timer = maxf(0.0, _lunge_timer - delta)
	velocity = _lunge_dir * _lunge_speed
	move_and_slide()
	_release_timer = maxf(_release_timer, _lunge_timer + 0.01)
	_animate(delta, 1.0)
	_ghost_timer -= delta
	if _ghost_timer <= 0.0:
		_ghost_timer = 0.05
		leave_ghost(aura_now())
	if not _lunge_hit and global_position.distance_to(player_node.global_position) <= 28.0:
		_lunge_hit = true
		HazardLayer.hurt(player_node, _lunge_damage, _lunge_type)
		shake(3.0)
		_lunge_timer = 0.0
	if _lunge_timer <= 0.0:
		velocity = Vector2.ZERO
		# Sigue por la frenada, sin volver al cuadro de la carrera
		_release_total = 0.60
		_release_timer = 0.30


func _activate() -> void:
	if _activated:
		return
	_activated = true
	var z: ZoneData = _zone()
	_home_in_room = z != null and z.boss_room_rect.has_point(z.world_to_tile(global_position))
	_wake_timer = WAKE_TIME
	GameState.discover_character(boss_type)
	EventBus.boss_spawned.emit(boss_name, boss_subtitle, hp, max_hp)
	EventBus.toast_message.emit("¡%s ha despertado!" % boss_name, _aura_color)


func _execute_pending_attack(dir: Vector2, player_node: Node2D) -> void:
	_brain.cast(_gesture, dir, player_node.global_position)
	_pending_attack = -1


# --- Segunda fase y aturdimiento -------------------------------------------------

func _trigger_phase_two() -> void:
	if _phase2:
		return
	_phase2 = true
	EventBus.toast_message.emit(_phase2_toast, _phase2_color)
	EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -28.0), "¡FASE 2!", _phase2_color)
	# Si está en el aire o bajo el agua, primero termina el movimiento
	_phase_queued = true


func _start_phase_two() -> void:
	_phase_queued = false
	_phase_timer = PHASE_TIME
	_windup_timer = 0.0
	_hold_timer = 0.0
	_release_timer = 0.0
	_stagger_timer = 0.0
	_pending_attack = -1
	_sprite.modulate = Color.WHITE
	_squash = Vector2(1.20, 0.82)


func _tick_phase(delta: float) -> void:
	_phase_timer = maxf(0.0, _phase_timer - delta)
	if not _second_look and 1.0 - _phase_timer / PHASE_TIME >= PHASE_BREAK:
		# El cuerpo se rompe: cambia de aspecto, ruge y llegan los refuerzos
		_second_look = true
		_flash_timer = 0.10
		sfx(roar_id(), -3.5)
		burst(global_position + Vector2(0.0, -10.0), _phase2_color, 38.0)
		wave(_phase2_color, 72.0)
		shake(4.8)
		_brain.on_phase_two()
	_stand(delta)
	if _phase_timer <= 0.0:
		_attack_index = int(_data["opener"])
		_attack_timer = 0.05


func _try_stagger(amount: float) -> void:
	_poise += amount
	if _poise < max_hp * STAGGER_POISE or _stagger_wait > 0.0 or _phase_queued:
		return
	# Nunca corta un ataque ya anunciado
	if _windup_timer > 0.0 or _hold_timer > 0.0 or _phase_timer > 0.0 or _wake_timer > 0.0 or _root_timer > 0.0 or _airborne():
		return
	_poise = 0.0
	_stagger_wait = STAGGER_COOLDOWN
	_stagger_timer = STAGGER_TIME
	_release_timer = 0.0
	_squash = Vector2(1.18, 0.84)


# --- Peligros y proyectiles -------------------------------------------------------

func _add_hazard(pos: Vector2, radius: float, duration: float, dmg: float, dmg_type: int, color: Color, extra: Dictionary = {}) -> void:
	var full: Dictionary = {"style": str(_data["style"])}
	full.merge(extra, true)
	_layer.add(pos, radius, duration, dmg, dmg_type, color, full)
	Net.world.foe_event(self, "hazard", [pos, radius, duration, dmg, dmg_type, color, full])


func queue_proj(delay: float, dir: Vector2, speed: float, dmg: float, dmg_type: int, sprite_id: String) -> void:
	_queued_actions.append({"delay": delay, "kind": "proj", "dir": dir, "speed": speed, "damage": dmg, "dmg_type": dmg_type, "sprite": sprite_id})


func _update_queued_actions(delta: float, player_node: Node2D) -> void:
	for i: int in range(_queued_actions.size() - 1, -1, -1):
		var act: Dictionary = _queued_actions[i]
		act["delay"] = float(act["delay"]) - delta
		if float(act["delay"]) > 0.0:
			continue
		_queued_actions.remove_at(i)
		match str(act.get("kind", "proj")):
			"proj":
				_spawn_proj(act["dir"] as Vector2, float(act["speed"]), float(act["damage"]), int(act["dmg_type"]), str(act["sprite"]))
			"aimed_proj":
				_spawn_proj(aim_at(player_node), float(act["speed"]), float(act["damage"]), int(act["dmg_type"]), str(act["sprite"]))
			_:
				_brain.run_action(act, player_node)


# Cada equipo juzga si el golpe del suelo alcanza a su propio jugador.
func _update_hazards(delta: float) -> void:
	var blown: Array[Dictionary] = _layer.advance(delta, Targets.local(get_tree()))
	if blown.is_empty():
		return
	var jolt: float = 0.0
	for h: Dictionary in blown:
		jolt = maxf(jolt, float(h.get("shake", 2.2)))
	shake(jolt)
	_brain.on_blast(blown)


func _get_world_root() -> Node:
	return get_tree().get_first_node_in_group("world_root")


func _effects_layer() -> Node:
	var wr: Node = _get_world_root()
	var fx: Node = wr.call("get_effects_layer") as Node if wr != null and wr.has_method("get_effects_layer") else null
	return fx if fx != null else get_parent()


func _spawn_proj(dir: Vector2, speed: float, dmg: float, dmg_type: int, sprite_id: String) -> void:
	var wr: WorldRoot = _get_world_root() as WorldRoot
	if wr != null:
		wr.spawn_foe_projectile(global_position + Vector2(0.0, -10.0), dir, speed, dmg, dmg_type, sprite_id, 2.6)


func spawn_gear(dir: Vector2, speed: float, dmg: float) -> void:
	var wr: WorldRoot = _get_world_root() as WorldRoot
	if wr != null:
		var tuned: float = Projectile.tuned_speed_for(speed, false, "proj_gear")
		wr.spawn_foe_gear(global_position + dir * 14.0, dir * tuned, dmg, BoneGear.LIFE * speed / tuned) # mismo recorrido, como en Projectile


## Al morir no deja nada suyo en el campo: avisos, zonas, proyectiles, engranajes ni esbirros.
func _clear_field() -> void:
	_layer.clear()
	_queued_actions.clear()
	for gear: Node in get_tree().get_nodes_in_group("boss_gears"):
		gear.queue_free()
	var layer: Node = _effects_layer()
	if layer != null:
		for n: Node in layer.get_children():
			if n is Projectile and not (n as Projectile).is_from_player():
				n.queue_free()
	for minion: Node in _minions:
		if is_instance_valid(minion) and not minion.is_queued_for_deletion() and minion.has_method("dismiss"):
			minion.call("dismiss")
	_minions.clear()


# --- Daño -------------------------------------------------------------------------

func take_damage(amount: float, damage_type: int, is_crit: bool = false, source: int = PlayerPassives.SRC_DIRECT) -> float:
	if _dead or amount <= 0.0:
		return 0.0
	if not _activated and not puppet:
		_activate()

	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		var hit: Dictionary = passives.modify_hit(self, amount, is_crit, source, damage_type)
		amount = float(hit["amount"])
		is_crit = bool(hit["crit"])
	var final_dmg: float = maxf(1.0, amount)
	var hitter: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var push_dir: Vector2 = (global_position - hitter.global_position).normalized() if hitter != null else Vector2.RIGHT
	var hit_color: Color = Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type)
	_react(final_dmg, push_dir, hit_color, is_crit)
	AttackSound.hit(damage_type, is_crit, false, -7.5, source)
	if passives != null:
		passives.on_hit_landed(is_crit, source)
		if hp > final_dmg:
			passives.after_hit(self, final_dmg, damage_type, is_crit, source)
	net_last_hitter = Net.my_id()
	if puppet:
		_show_damage(final_dmg, Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type), is_crit)
		Net.world.send_hit(self, final_dmg, damage_type, is_crit, false)
		return final_dmg
	_try_stagger(final_dmg)
	_lose_hp(final_dmg, Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type), is_crit)
	return final_dmg


## Daño en el tiempo: sin crítico y sin activar efectos de golpe.
func take_dot_damage(amount: float, _damage_type: int, color: Color) -> void:
	if _dead or amount <= 0.0:
		return
	if puppet:
		_show_damage(amount, color, false) # la vida la lleva el anfitrión
	else:
		_activate()
		_lose_hp(amount, color, false)


func _lose_hp(amount: float, color: Color, is_crit: bool, show: bool = true) -> void:
	_sore = SORE_TIME
	hp = maxf(0.0, hp - amount)
	EventBus.boss_hp_changed.emit(hp, max_hp)
	if show:
		_show_damage(amount, color, is_crit)
	if hp > 0.0 and not _phase2 and hp <= max_hp * 0.5:
		_trigger_phase_two()
	if hp <= 0.0:
		_die()


func _react(amount: float, push_dir: Vector2, color: Color, is_crit: bool) -> void:
	var ratio: float = amount / maxf(1.0, max_hp)
	var weight: float = clampf(ratio * 6.0 + (0.20 if is_crit else 0.0), 0.28, 1.0)
	var telegraphing: bool = _windup_timer > 0.0 or _hold_timer > 0.0
	# Destello breve: acusa el golpe sin tapar el telegrafiado de ataque.
	_flash_timer = 0.095 if is_crit else (0.065 if telegraphing else 0.085)
	if _sprite != null:
		_sprite.modulate = Color(2.8, 2.8, 2.8, 1.0)
	var dir: Vector2 = push_dir.normalized() if push_dir.length_squared() > 0.01 else Vector2.RIGHT
	var damp: float = 0.55 if telegraphing else 1.0
	_jolt = dir * lerpf(2.2, 5.2, weight) * damp
	_squash = Vector2(lerpf(1.08, 1.20, weight), lerpf(0.93, 0.82, weight)) if not telegraphing else Vector2(1.08, 0.93)
	var lean_dir: float = signf(dir.x) if absf(dir.x) > 0.12 else (1.0 if _sprite != null and _sprite.flip_h else -1.0)
	_hit_tilt = lean_dir * lerpf(0.07, 0.18, weight) * damp
	if _sprite != null:
		_sprite.rotation = _hit_tilt
	if is_crit or ratio >= 0.03:
		_hurt_timer = 0.18

	var wr: Node = _get_world_root()
	if wr != null:
		var layer: Node2D = wr.call("get_effects_layer") as Node2D if wr.has_method("get_effects_layer") else null
		if layer != null:
			CombatFx.impact(layer, global_position + Vector2(0.0, -14.0), dir, weight, color, is_crit)
		if wr.has_method("add_shake"):
			wr.call("add_shake", lerpf(1.8, 4.4, weight) * (1.25 if is_crit else 1.0), dir)
		if is_crit or ratio >= 0.025:
			var pause_ms: int = clampi(int(round(lerpf(34.0, 66.0, weight))), DeathFx.HIT_STOP_MIN_MS, DeathFx.HIT_STOP_MAX_MS)
			if Net.is_online():
				_hit_freeze = float(pause_ms) / 1000.0
			else:
				var dfx: DeathFx = wr.get_node_or_null("DeathFx") as DeathFx
				if dfx != null:
					dfx.request_hit_stop(pause_ms, 0.06)


func _show_damage(amount: float, color: Color, is_crit: bool) -> void:
	var txt: String = ("%d!" if is_crit else "%d") % maxi(1, int(round(amount)))
	var at: Vector2 = global_position + Vector2(randf_range(-7.0, 7.0), -28.0 if is_crit else -26.0)
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_floating_text"):
		wr.call("spawn_floating_text", at, txt, color, is_crit)
	else:
		EventBus.floating_text_requested.emit(at, txt, color)


func _die() -> void:
	if _dead:
		return
	_dead = true
	Net.world.foe_died(self, net_last_hitter, global_position, Vector2.ZERO)
	_fall(net_last_hitter == Net.my_id())


# Lo que cada equipo hace al caer el jefe: experiencia y botín para todos; los efectos de matar,
# solo para quien dio el último golpe.
func _fall(mine: bool) -> void:
	_clear_field()
	var death_pos: Vector2 = global_position
	SoundManager.play_sfx("boss_die", 0.03, -3.5)
	GameState.gain_foe_xp(xp_reward, boss_level)
	if mine:
		EventBus.enemy_killed_by_player.emit(death_pos)
		var passives: PlayerPassives = PlayerPassives.of(get_tree())
		if passives != null:
			passives.on_kill(self)
	EventBus.boss_hp_changed.emit(0.0, max_hp)
	EventBus.boss_defeated.emit(boss_name)
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		NetFx.local(func() -> void:
			wr.call("spawn_burst", death_pos + Vector2(0.0, -10.0), Color("#FFD94A"), 46.0)
			wr.call("spawn_burst", death_pos + Vector2(0.0, -10.0), _phase2_color, 34.0))
	if wr != null and wr.has_method("spawn_boss_death_fx"):
		wr.call("spawn_boss_death_fx", death_pos + Vector2(0.0, -10.0), boss_type, _phase2_color)
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 6.8)
	boss_killed.emit(death_pos)
	queue_free()


# --- Sala: marioneta y golpes ajenos -----------------------------------------------------

## Estado visible para los invitados.
func net_state() -> Array:
	return [
		global_position, _shown_anim, _shown_frame, _sprite.flip_h, _height, hp, _activated, _phase2, _second_look,
		_sprite.modulate, status.slow_time > 0.0, status.dot_bits(), _brain.net_state(),
	]


func net_apply(d: Array) -> void:
	if _dead or d.size() != 13 or not (d[0] is Vector2 and d[1] is String and d[2] is int and d[4] is float and d[5] is float and d[9] is Color and d[11] is int and d[12] is Array):
		return
	if not (d[0] as Vector2).is_finite() or not (_anims.has(d[1]) or CreatureArt.anims_of(boss_type).has(d[1])):
		return
	if _glide == null:
		_glide = Glide.new()
	_glide.push(d[0])
	if not _activated and d[6] == true:
		_activate()
	if not _phase2 and d[7] == true:
		_phase2 = true
		EventBus.toast_message.emit(_phase2_toast, _phase2_color)
	_second_look = d[8] == true
	_show_frame(d[1], d[2])
	_tread()
	_sprite.flip_h = d[3] == true
	_height = d[4]
	if d[5] != hp:
		hp = clampf(d[5], 0.0, max_hp)
		EventBus.boss_hp_changed.emit(hp, max_hp)
	_sprite.modulate = d[9]
	status.mirror(d[10] == true, false, d[11])
	_brain.net_apply(d[12])


func _puppet_step(delta: float) -> void:
	if status.any_active():
		status.tick(delta)
	_sprite.self_modulate = status.tint()
	_preload_step()
	_anim_time += delta
	if _glide != null:
		global_position = _glide.step(delta)
		velocity = _glide.velocity
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_sprite.modulate = Color(2.4, 2.4, 2.4) if _flash_timer > 0.0 else Color.WHITE
	_layer.advance(delta, Targets.local(get_tree()))
	_brain.puppet_tick(delta)
	_pose_sprite(delta)
	queue_redraw()


## Aviso del anfitrión sobre este jefe.
func net_event(kind: String, args: Array) -> void:
	match kind:
		"curse":
			status.curse_from_host(args)
		"hazard":
			_layer.add.callv(args)
		"wave":
			_layer.add_wave(global_position, float(args[1]), args[0] as Color)
		"ghost":
			if _sprite.texture != null:
				_layer.add_ghost(_sprite.texture, global_position + _sprite.position, _sprite.offset, _sprite.flip_h, args[0] as Color, float(args[1]))


func net_die(mine: bool, at: Vector2, _push: Vector2) -> void:
	if _dead:
		return
	_dead = true
	global_position = at
	_fall(mine)


## Golpe de un invitado, ya calculado con sus pasivas.
func net_take_hit(amount: float, damage_type: int, is_crit: bool, _blocked: bool, peer_id: int) -> void:
	if _dead:
		return
	if not _activated:
		_activate()
	net_last_hitter = peer_id
	var hit_color: Color = Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type)
	_react(amount, Vector2.RIGHT, hit_color, is_crit)
	_try_stagger(amount)
	_lose_hp(amount, GameEnums.damage_type_color(damage_type), is_crit, false)
