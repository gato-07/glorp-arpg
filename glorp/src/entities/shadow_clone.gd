class_name ShadowCloneEntity
extends Node2D

const CHASE_RANGE: float = 200.0
const SLASH_RANGE: float = 28.0
const BOSS_SLASH_RANGE: float = 36.0
const SLASH_INTERVAL: float = 0.55
const MOVE_SPEED: float = 148.0
const ORBIT_RADIUS: float = 24.0
const SPLIT_TIME: float = 0.22
const FADE_TIME: float = 0.9

var _damage: float = 12.0
var _duration: float = 10.0
var _remaining: float = 10.0
var _slash_timer: float = 0.14
var _attack_anim_timer: float = 0.0
var _anim_time: float = 0.0
var _orbit_angle: float = 0.0
var _orbit_speed: float = 2.0
var _lunge_offset: Vector2 = Vector2.ZERO
var _facing_left: bool = false
var _moving: bool = false
var _expired: bool = false
var _has_texture: bool = false
## Distinto de 0: es el de ese compañero y aquí solo se dibuja.
var ghost_of: int = 0
var _split_from: Vector2 = Vector2.INF
var _guardian: bool = false
var _slashes: int = 0

var _sprite: Sprite2D = null
var _idle_frames: Array[Texture2D] = []
var _walk_frames: Array[Texture2D] = []
var _attack_frames: Array[Texture2D] = []


func _ready() -> void:
	if ghost_of == 0:
		add_to_group("shadow_clones")
		_orbit_speed = 1.9 if (get_instance_id() & 1) == 0 else -1.9
		Net.ghosts.track(self)
	_orbit_angle = randf_range(0.0, TAU)
	_ensure_nodes()
	_load_frames()
	_update_animation()
	queue_redraw()
	LightField.glow(self, 38.0, LightSources.JADE if _guardian else LightSources.VIOLET, Vector2(0.0, -8.0), "breath", 0.42)


func setup(p_damage: float, p_duration: float = 10.0) -> void:
	_damage = maxf(1.0, p_damage)
	_duration = maxf(0.5, p_duration)
	_remaining = _duration
	_slash_timer = 0.14
	_attack_anim_timer = 0.0
	_lunge_offset = Vector2.ZERO
	_expired = false
	if is_node_ready():
		_ensure_nodes()
		_load_frames()
		_update_animation()
		queue_redraw()


## El clon se desprende del cuerpo del héroe. guardian: puede sacrificarse por él.
func split_from(origin: Vector2, guardian: bool) -> void:
	_split_from = origin
	_guardian = guardian


## Recibe un golpe en lugar del jugador y se deshace. False si ya no puede.
func sacrifice(player: Player) -> bool:
	if _expired or not _guardian:
		return false
	_expired = true
	VfxForge.play("sil", player.global_position, {"tex": _sprite.texture, "flip": _facing_left, "ramp": "jade", "life": 0.5, "radius": 10.0, "aim": Vector2.RIGHT if _facing_left else Vector2.LEFT})
	VfxForge.play("cross", player.global_position + Vector2(0.0, -8.0), {"ramp": "gold", "radius": 13.0, "life": 0.3})
	VfxForge.play("paper", player.global_position + Vector2(0.0, -8.0), {"radius": 24.0, "amount": 5, "life": 0.6})
	VfxForge.play("smoke", global_position + Vector2(0.0, -7.0), {"ramp": "jade", "radius": 13.0, "amount": 6, "life": 0.4})
	EventBus.floating_text_requested.emit(player.global_position + Vector2(0.0, -20.0), "¡Señuelo!", Color("#48E59B"))
	SoundManager.play_sfx("sk_clone_decoy", 0.08, -7.0)
	queue_free()
	return true


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)


func _load_anim_list(anim_name: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var remote: RemotePlayer = Net.remote(ghost_of) if ghost_of != 0 else null
	var raw: Array = PixelArtFactory.get_shadow_frames(remote.appearance() if remote != null else GameState.appearance, anim_name)
	for f: Variant in raw:
		if f is Texture2D:
			result.append(f as Texture2D)
	return result


func _load_frames() -> void:
	_idle_frames = _load_anim_list("idle")
	_walk_frames = _load_anim_list("walk")
	_attack_frames = _load_anim_list("attack")

	_has_texture = not _idle_frames.is_empty()
	if _sprite != null and _has_texture:
		var tex: Texture2D = _idle_frames[0]
		_sprite.texture = tex
		_sprite.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)


func _ghost_step(delta: float) -> void:
	_anim_time += delta
	_remaining -= delta
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_lunge_offset = _lunge_offset.lerp(Vector2.ZERO, clampf(delta * 14.0, 0.0, 1.0))
	_update_animation()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if ghost_of != 0:
		_ghost_step(delta)
		return
	if _expired:
		return

	_remaining -= delta
	if _remaining <= 0.0:
		_expire()
		return

	_anim_time += delta
	_orbit_angle += _orbit_speed * delta
	if _slash_timer > 0.0:
		_slash_timer = maxf(0.0, _slash_timer - delta)
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)

	_lunge_offset = _lunge_offset.lerp(Vector2.ZERO, clampf(delta * 14.0, 0.0, 1.0))

	var target: Node2D = _find_nearest_enemy()
	_moving = false

	if target != null:
		var to_target: Vector2 = target.global_position - global_position
		var dist: float = to_target.length()
		var dir: Vector2 = to_target / dist if dist > 0.001 else Vector2.RIGHT
		if absf(dir.x) > 0.06:
			_facing_left = dir.x < 0.0

		var reach: float = BOSS_SLASH_RANGE if target.is_in_group("boss") else SLASH_RANGE
		if dist > reach * 0.72:
			var speed_mult: float = 1.25 if dist > 64.0 else 1.0
			var step: Vector2 = dir * MOVE_SPEED * speed_mult * delta
			if step.length() > dist - reach * 0.6:
				step = dir * maxf(0.0, dist - reach * 0.6)
			global_position += step
			_moving = step.length_squared() > 0.04

		if dist <= reach and _slash_timer <= 0.0:
			_perform_slash(target, dir)
			_slash_timer = SLASH_INTERVAL
	else:
		var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if player_node != null and is_instance_valid(player_node):
			var orbit_pos: Vector2 = player_node.global_position + Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS
			var to_orbit: Vector2 = orbit_pos - global_position
			var o_dist: float = to_orbit.length()
			if o_dist > 3.0:
				var o_dir: Vector2 = to_orbit / o_dist
				var follow_spd: float = MOVE_SPEED * (1.25 if o_dist > 84.0 else 0.72)
				var o_step: Vector2 = o_dir * minf(o_dist, follow_spd * delta)
				global_position += o_step
				_moving = o_step.length_squared() > 0.04
				if absf(o_dir.x) > 0.06:
					_facing_left = o_dir.x < 0.0

	_update_animation()
	queue_redraw()


func _find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_dist: float = CHASE_RANGE
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var d: float = global_position.distance_to(enemy.global_position)
		if d <= best_dist:
			best_dist = d
			best = enemy
	return best


func _perform_slash(target: Node2D, dir: Vector2) -> void:
	_attack_anim_timer = 0.22
	_lunge_offset = dir * 6.5

	_slashes += 1
	VfxForge.play("slash", global_position + Vector2(0.0, -7.0), {"aim": dir, "radius": 21.0, "ramp": "violet" if _slashes % 2 == 0 else "jade", "life": 0.2})

	SoundManager.play_sfx("sk_clone_slash", 0.12, -12.0)

	if is_instance_valid(target) and target.has_method("take_damage"):
		target.call("take_damage", _damage, GameEnums.DamageType.DARK_MAGIC, false, PlayerPassives.SRC_INDIRECT)


func _update_animation() -> void:
	if _sprite == null or not _has_texture:
		return

	var frames: Array[Texture2D] = _idle_frames
	var idx: int = HeroMotion.loop_frame("idle", _anim_time + _orbit_speed)
	if _attack_anim_timer > 0.0:
		frames = _attack_frames
		idx = HeroMotion.action_frame("attack", 1.0 - _attack_anim_timer / 0.22)
	elif _moving:
		frames = _walk_frames
		idx = HeroMotion.loop_frame("walk", _anim_time * 1.25)
	var tex: Texture2D = frames[idx]
	_sprite.texture = tex
	_sprite.flip_h = _facing_left

	var shimmer: float = 0.5 + 0.5 * sin(_anim_time * 7.0)
	var jade: Color = Color(0.80, 1.15, 1.0, 0.78)
	var violet: Color = Color(1.10, 0.92, 1.25, 0.82)
	var tint: Color = jade.lerp(violet, shimmer)
	if _attack_anim_timer > 0.0:
		tint = Color(0.86, 1.0, 0.94, 0.92)
	if _remaining < FADE_TIME:
		# Se apaga a parpadeos, no en un fundido liso
		tint.a *= 0.35 if int(_anim_time * VfxForge.FPS) % 3 == 0 else 0.85
	_sprite.modulate = tint

	_sprite.position = Vector2(_lunge_offset.x, -float(tex.get_height()) * 0.5 + 2.0 + _lunge_offset.y)
	if _split_from.is_finite() and _anim_time < SPLIT_TIME:
		# Sale del héroe como silueta estirada y clara
		var t: float = roundf(_anim_time / SPLIT_TIME * 5.0) / 5.0
		_sprite.position += to_local(_split_from) * (1.0 - t)
		_sprite.scale = Vector2(1.0 + 0.5 * (1.0 - t), 1.0 - 0.25 * (1.0 - t))
		_sprite.modulate = Color(1.6, 2.2, 1.9, 0.85) if _guardian else Color(1.9, 1.4, 2.4, 0.85)
	else:
		_sprite.scale = Vector2.ONE


func _expire() -> void:
	if _expired:
		return
	_expired = true
	VfxForge.play("sil", global_position, {"tex": _sprite.texture, "flip": _facing_left, "ramp": "violet", "life": 0.45})
	VfxForge.play("smoke", global_position + Vector2(0.0, -7.0), {"ramp": "smoke", "radius": 12.0, "amount": 6, "life": 0.4})
	queue_free()


func _draw() -> void:
	var frame: int = int(_anim_time * VfxForge.FPS)
	VfxForge.shadow(self, Vector2(0.0, 1.0), 7.0, 0.42)
	# Jirones que se escapan de los pies
	for i: int in range(4):
		var u: float = fposmod(float(frame) * 0.07 + float(i) * 0.25, 1.0)
		var x: float = (VfxForge.rnd(i, int(float(frame) * 0.07 + float(i) * 0.25)) - 0.5) * 14.0
		VfxForge.px(self, Vector2(x, -10.0 * u), 2.0, 2.0 if u < 0.6 else 1.0, Color(VfxForge.RAMPS["violet"][1 if i % 2 == 0 else 0] as Color, 0.8 * (1.0 - u)))
	if _guardian:
		# Cinta jade: este clon puede recibir un golpe por ti
		var side: float = 1.0 if _facing_left else -1.0
		for k: int in range(5):
			var y: float = -13.0 + roundf(sin(float(frame) * 0.5 + float(k)) * 1.5)
			VfxForge.px(self, Vector2(side * (4.0 + float(k) * 2.0), y), 2.0, 2.0, VfxForge.RAMPS["jade"][1 if k < 4 else 2] as Color)

	if not _has_texture:
		draw_rect(Rect2(_lunge_offset + Vector2(-4.5, -13.0), Vector2(9.0, 12.0)), Color(0.45, 0.92, 0.70, 0.72))
	VfxForge.gauge(self, -25.0, _remaining / maxf(0.1, _duration), VfxForge.RAMPS["jade" if _guardian else "violet"][1] as Color)
