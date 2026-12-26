class_name ShadowCloneEntity
extends Node2D

const CHASE_RANGE: float = 200.0
const SLASH_RANGE: float = 28.0
const BOSS_SLASH_RANGE: float = 36.0
const SLASH_INTERVAL: float = 0.55
const MOVE_SPEED: float = 148.0
const ORBIT_RADIUS: float = 24.0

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

var _sprite: Sprite2D = null
var _idle_frames: Array[Texture2D] = []
var _walk_frames: Array[Texture2D] = []
var _attack_frames: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("shadow_clones")
	_orbit_angle = randf_range(0.0, TAU)
	_orbit_speed = 1.9 if (get_instance_id() & 1) == 0 else -1.9
	_ensure_nodes()
	_load_frames()
	_update_animation()
	queue_redraw()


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


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)


func _load_anim_list(anim_name: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var raw: Array = PixelArtFactory.get_animation_frames("shadow_clone", anim_name)
	for f: Variant in raw:
		if f is Texture2D:
			result.append(f as Texture2D)
	return result


func _load_frames() -> void:
	_idle_frames = _load_anim_list("idle")
	_walk_frames = _load_anim_list("walk")
	_attack_frames = _load_anim_list("attack")

	if _idle_frames.is_empty():
		var fallback: Texture2D = PixelArtFactory.get_sprite("shadow_clone")
		if fallback != null:
			_idle_frames.append(fallback)
	if _walk_frames.is_empty() and not _idle_frames.is_empty():
		_walk_frames = _idle_frames.duplicate()
	if _attack_frames.is_empty() and not _idle_frames.is_empty():
		_attack_frames = _idle_frames.duplicate()

	_has_texture = not _idle_frames.is_empty()
	if _sprite != null and _has_texture:
		var tex: Texture2D = _idle_frames[0]
		_sprite.texture = tex
		_sprite.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)


func _physics_process(delta: float) -> void:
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

	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_slash_arc"):
		wr.call("spawn_slash_arc", origin, dir, 26.0, Color("#B46BFF"))
		wr.call("spawn_slash_arc", origin + dir * 2.0, dir, 21.0, Color("#48E59B"))

	SoundManager.play_sfx("swing", 0.14, -13.0)

	if is_instance_valid(target) and target.has_method("take_damage"):
		target.call("take_damage", _damage, GameEnums.DamageType.DARK_MAGIC, false, PlayerPassives.SRC_INDIRECT)


func _update_animation() -> void:
	if _sprite == null or not _has_texture:
		return

	var frames: Array[Texture2D] = _idle_frames
	var fps: float = 5.0
	if _attack_anim_timer > 0.0 and not _attack_frames.is_empty():
		frames = _attack_frames
		fps = 14.0
	elif _moving and not _walk_frames.is_empty():
		frames = _walk_frames
		fps = 10.0

	if frames.is_empty():
		return

	var idx: int = int(floor(_anim_time * fps)) % frames.size()
	var tex: Texture2D = frames[idx]
	_sprite.texture = tex
	_sprite.flip_h = _facing_left

	var shimmer: float = 0.5 + 0.5 * sin(_anim_time * 7.0)
	var jade: Color = Color(0.36, 0.96, 0.70, 0.74)
	var violet: Color = Color(0.76, 0.48, 1.0, 0.78)
	var tint: Color = jade.lerp(violet, shimmer)
	if _attack_anim_timer > 0.0:
		tint = Color(0.86, 1.0, 0.94, 0.92)
	if _remaining < 1.2:
		tint.a *= clampf(_remaining / 1.2, 0.25, 1.0)
	_sprite.modulate = tint

	var bob: float = sin(_anim_time * 10.0) * 1.1 if _moving else sin(_anim_time * 4.0) * 0.6
	_sprite.position = Vector2(_lunge_offset.x, -float(tex.get_height()) * 0.5 + 2.0 + bob + _lunge_offset.y)


func _expire() -> void:
	if _expired:
		return
	_expired = true
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -7.0), Color("#B46BFF"), 18.0)
		wr.call("spawn_burst", global_position + Vector2(0.0, -7.0), Color("#48E59B"), 12.0)
	queue_free()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 5.0)
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 6.5, Color(0.04, 0.01, 0.08, 0.36))
	draw_circle(Vector2.ZERO, 9.0 + pulse * 1.5, Color(0.45, 0.26, 0.72, 0.18))
	draw_arc(Vector2.ZERO, 8.5, 0.0, TAU, 18, Color(0.28, 0.90, 0.61, 0.30 + pulse * 0.15), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not _has_texture:
		var col: Color = Color(0.45, 0.92, 0.70, 0.72) if sin(_anim_time * 6.0) >= 0.0 else Color(0.72, 0.42, 1.0, 0.72)
		draw_rect(Rect2(_lunge_offset + Vector2(-4.5, -13.0), Vector2(9.0, 12.0)), col)

	# Tiny duration bar
	var bar_w: float = 14.0
	var bar_h: float = 2.0
	var top_y: float = -20.0
	var ratio: float = clampf(_remaining / maxf(0.1, _duration), 0.0, 1.0)
	draw_rect(Rect2(Vector2(-bar_w * 0.5 - 1.0, top_y - 1.0), Vector2(bar_w + 2.0, bar_h + 2.0)), Color(0.04, 0.02, 0.08, 0.82))
	var fill_col: Color = Color("#48E59B").lerp(Color("#B46BFF"), 1.0 - ratio)
	draw_rect(Rect2(Vector2(-bar_w * 0.5, top_y), Vector2(bar_w * ratio, bar_h)), fill_col)
