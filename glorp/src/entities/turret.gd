class_name TurretEntity
extends Node2D

const PROJECTILE_SCENE: PackedScene = preload("res://src/entities/projectile.tscn")
const FIRE_RANGE: float = 145.0
const FIRE_INTERVAL: float = 0.62
const CHAIN_JUMP_RANGE: float = 88.0
const MUZZLE_OFFSET: Vector2 = Vector2(0.0, -9.0)

var _damage: float = 12.0
var _duration: float = 9.0
var _remaining: float = 9.0
var _chain_jumps: int = 0
var _fire_timer: float = 0.16
var _attack_anim_timer: float = 0.0
var _anim_time: float = 0.0
var _pulse_time: float = 0.0
var _recoil_scale: Vector2 = Vector2.ONE
var _facing_left: bool = false
var _expired: bool = false
var _has_texture: bool = false

var _sprite: Sprite2D = null
var _idle_frames: Array[Texture2D] = []
var _attack_frames: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("turrets")
	_ensure_nodes()
	_load_frames()
	_update_animation(0.0)
	queue_redraw()


func setup(p_damage: float, p_duration: float = 9.0, p_chain_jumps: int = 0) -> void:
	_damage = maxf(1.0, p_damage)
	_duration = maxf(0.5, p_duration)
	_remaining = _duration
	_chain_jumps = maxi(0, p_chain_jumps)
	_fire_timer = 0.16
	_attack_anim_timer = 0.0
	_expired = false
	if is_node_ready():
		_ensure_nodes()
		_load_frames()
		_update_animation(0.0)
		queue_redraw()


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)


func _load_frames() -> void:
	_idle_frames.clear()
	_attack_frames.clear()

	var raw_idle: Array = PixelArtFactory.get_animation_frames("turret", "idle")
	for f: Variant in raw_idle:
		if f is Texture2D:
			_idle_frames.append(f as Texture2D)

	var raw_atk: Array = PixelArtFactory.get_animation_frames("turret", "attack")
	for f: Variant in raw_atk:
		if f is Texture2D:
			_attack_frames.append(f as Texture2D)

	if _idle_frames.is_empty():
		var fallback: Texture2D = PixelArtFactory.get_sprite("turret")
		if fallback != null:
			_idle_frames.append(fallback)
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
	_pulse_time += delta
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)

	_recoil_scale = _recoil_scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		var target: Node2D = _find_nearest_enemy()
		if target != null:
			_fire_at(target)
			_fire_timer = FIRE_INTERVAL / PlayerPassives.overclock_rate()
		else:
			_fire_timer = 0.12

	_update_animation(delta)
	queue_redraw()


func _update_animation(_delta: float) -> void:
	if _sprite == null or not _has_texture:
		return

	var frames: Array[Texture2D] = _attack_frames if _attack_anim_timer > 0.0 and not _attack_frames.is_empty() else _idle_frames
	if frames.is_empty():
		return

	var fps: float = 12.0 if _attack_anim_timer > 0.0 else 5.0
	var idx: int = int(floor(_anim_time * fps)) % frames.size()
	var tex: Texture2D = frames[idx]
	_sprite.texture = tex
	_sprite.flip_h = _facing_left
	_sprite.scale = _recoil_scale
	_sprite.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)


func _find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_dist: float = FIRE_RANGE
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var d: float = global_position.distance_to(enemy.global_position)
		if d <= best_dist:
			best_dist = d
			best = enemy
	return best


func _fire_at(target: Node2D) -> void:
	var muzzle_pos: Vector2 = global_position + MUZZLE_OFFSET
	var target_pos: Vector2 = target.global_position + Vector2(0.0, -6.0)
	var dir: Vector2 = (target_pos - muzzle_pos).normalized()
	if dir.length_squared() < 0.001:
		dir = Vector2.RIGHT
	if absf(dir.x) > 0.05:
		_facing_left = dir.x < 0.0

	_attack_anim_timer = 0.25
	_recoil_scale = Vector2(1.18, 0.85)

	var stats: ComputedStats = GameState.computed_stats
	var is_crit: bool = stats != null and randf() < stats.crit_chance
	var shot_dmg: float = _damage * (stats.crit_multiplier if is_crit and stats != null else 1.0)
	var leech: float = (stats.life_leech * 0.5) if stats != null else 0.0

	var proj: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if proj != null:
		var layer: Node = get_parent()
		if wr != null and wr.has_method("get_effects_layer"):
			var fx: Variant = wr.call("get_effects_layer")
			if fx is Node:
				layer = fx as Node
		if layer != null:
			layer.add_child(proj)
			proj.setup(
				muzzle_pos + dir * 7.0,
				dir,
				225.0,
				shot_dmg,
				GameEnums.DamageType.BIZARRE_TECH,
				true,
				"proj_tech",
				0.9,
				false
			)
			proj.configure_player_bonus(is_crit, leech)
			proj.hit_source = PlayerPassives.SRC_INDIRECT
			if wr != null and wr.has_method("get_current_zone"):
				var z: Variant = wr.call("get_current_zone")
				if z is RefCounted:
					proj.world_zone = z as RefCounted
		else:
			proj.queue_free()

	if _chain_jumps > 0:
		_trigger_chain_arc(muzzle_pos, target, _damage * 0.65, _chain_jumps)


func _trigger_chain_arc(muzzle_pos: Vector2, first_target: Node2D, arc_dmg: float, max_jumps: int) -> void:
	if first_target == null or not is_instance_valid(first_target):
		return

	var points: Array[Vector2] = [muzzle_pos, first_target.global_position + Vector2(0.0, -7.0)]
	var visited: Dictionary = {}
	visited[first_target.get_instance_id()] = true
	first_target.call("take_damage", arc_dmg * 0.85, GameEnums.DamageType.BIZARRE_TECH, false, PlayerPassives.SRC_INDIRECT)

	var cur_pos: Vector2 = first_target.global_position
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for _jump: int in range(max_jumps):
		var best: Node2D = null
		var best_dist: float = CHAIN_JUMP_RANGE
		for node: Node in enemies:
			var cand: Node2D = node as Node2D
			if cand == null or not is_instance_valid(cand) or not cand.has_method("take_damage"):
				continue
			if visited.has(cand.get_instance_id()):
				continue
			var d: float = cand.global_position.distance_to(cur_pos)
			if d < best_dist:
				best_dist = d
				best = cand
		if best == null:
			break
		visited[best.get_instance_id()] = true
		points.append(best.global_position + Vector2(0.0, -7.0))
		cur_pos = best.global_position
		best.call("take_damage", arc_dmg, GameEnums.DamageType.BIZARRE_TECH, false, PlayerPassives.SRC_INDIRECT)

	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_chain_lightning"):
		wr.call("spawn_chain_lightning", points)


func _expire() -> void:
	if _expired:
		return
	_expired = true
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -8.0), Color("#42F5E6"), 16.0)
	queue_free()


func _draw() -> void:
	# Subtle expanding cyan range pulse ring
	var pulse_phase: float = fmod(_pulse_time * 0.55, 1.0)
	var ring_r: float = lerpf(10.0, FIRE_RANGE * 0.30, pulse_phase)
	var ring_a: float = (1.0 - pulse_phase) * 0.14
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.52))
	draw_circle(Vector2.ZERO, 8.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 24, Color(0.26, 0.96, 0.90, ring_a), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not _has_texture:
		draw_rect(Rect2(Vector2(-5.0, -13.0), Vector2(10.0, 12.0)), Color("#2A7F8A"))
		draw_rect(Rect2(Vector2(-3.0, -11.0), Vector2(6.0, 4.0)), Color("#42F5E6"))

	# Compact lifetime bar above turret
	var bar_w: float = 16.0
	var bar_h: float = 2.5
	var top_y: float = -21.0
	var ratio: float = clampf(_remaining / maxf(0.1, _duration), 0.0, 1.0)
	draw_rect(Rect2(Vector2(-bar_w * 0.5 - 1.0, top_y - 1.0), Vector2(bar_w + 2.0, bar_h + 2.0)), Color(0.03, 0.04, 0.07, 0.85))
	draw_rect(Rect2(Vector2(-bar_w * 0.5, top_y), Vector2(bar_w * ratio, bar_h)), Color("#42F5E6"))
