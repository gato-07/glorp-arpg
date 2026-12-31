class_name TurretEntity
extends Node2D

const FIRE_RANGE: float = 145.0
const FIRE_INTERVAL: float = 0.62
const CHAIN_JUMP_RANGE: float = 88.0
const MUZZLE_OFFSET: Vector2 = Vector2(0.0, -9.0)
const DROP_TIME: float = 0.20
const UNFOLD_TIME: float = 0.24
const FOLD_TIME: float = 0.35
## Maestría: cada BURST_EVERY disparos salen tres pernos en abanico.
const BURST_EVERY: int = 3
const BURST_ANGLE: float = 0.24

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
var _burst: bool = false
var _shots: int = 0
var _extended: float = 0.0
var _thrown_from: Vector2 = Vector2.INF
var _landed: bool = false
var _aim: Vector2 = Vector2.RIGHT
var _has_texture: bool = false
## Distinto de 0: es la de ese compañero y aquí solo se dibuja.
var ghost_of: int = 0

var _sprite: Sprite2D = null
var _idle_frames: Array[Texture2D] = []
var _attack_frames: Array[Texture2D] = []


func _ready() -> void:
	if ghost_of == 0:
		add_to_group("turrets")
		Net.ghosts.track(self)
	_ensure_nodes()
	_load_frames()
	_update_animation(0.0)
	queue_redraw()
	LightField.glow(self, 50.0, LightSources.WARM if _burst else LightSources.TESLA, MUZZLE_OFFSET, "zap", 0.50)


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


## Llegada desde la mano del Ingeniero. burst activa la mejora de maestría.
func arrive_from(origin: Vector2, burst: bool) -> void:
	_thrown_from = origin
	_burst = burst


## Alarga la vida útil hasta un máximo acumulado de cap segundos.
func extend_life(seconds: float, cap: float) -> void:
	var extra: float = minf(seconds, cap - _extended)
	_extended += extra
	_remaining += extra
	_duration += extra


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


func _ghost_step(delta: float) -> void:
	_anim_time += delta
	_remaining -= delta
	if not _landed and _anim_time >= DROP_TIME:
		_landed = true
		_recoil_scale = Vector2(1.35, 0.6)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_recoil_scale = _recoil_scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))
	_update_animation(delta)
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
	_pulse_time += delta
	if not _landed and _anim_time >= DROP_TIME:
		_landed = true
		_recoil_scale = Vector2(1.35, 0.6)
		VfxForge.play("dust", global_position, {"ramp": "dust", "radius": 18.0, "amount": 8, "life": 0.36, "ground": true})
		VfxForge.play("gears", global_position, {"radius": 16.0, "amount": 3, "life": 0.45, "gold": _burst})
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)

	_recoil_scale = _recoil_scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		var target: Node2D = _find_nearest_enemy()
		if target != null:
			_fire_at(target)
			_fire_timer = FIRE_INTERVAL / (PlayerPassives.overclock_rate() * FieldBattery.rate_for(get_tree(), global_position))
		else:
			_fire_timer = 0.12

	_update_animation(delta)
	queue_redraw()


func _update_animation(_delta: float) -> void:
	if _sprite == null or not _has_texture:
		return

	var frames: Array[Texture2D] = _idle_frames
	var idx: int = int(_anim_time * 7.0) % maxi(1, _idle_frames.size())
	if _attack_anim_timer > 0.0:
		frames = _attack_frames
		idx = clampi(int((1.0 - _attack_anim_timer / 0.25) * float(frames.size())), 0, frames.size() - 1)
	var tex: Texture2D = frames[idx]
	_sprite.texture = tex
	_sprite.flip_h = _facing_left
	# Llega plegada en su cápsula, se abre al clavarse y se repliega al acabarse
	var rise: float = clampf((_anim_time - DROP_TIME) / UNFOLD_TIME, 0.0, 1.0) * clampf(_remaining / FOLD_TIME, 0.0, 1.0)
	_sprite.visible = rise > 0.0
	var lift: float = roundf(rise * 5.0) / 5.0
	_sprite.scale = _recoil_scale * Vector2(1.0 + sin(lift * PI) * 0.25, maxf(0.05, sin(lift * PI * 0.62) / sin(PI * 0.62)))
	_sprite.position = Vector2(0.0, 2.0)
	_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)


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
	_aim = dir
	_shots += 1
	SoundManager.play_sfx("sk_turret_shot", 0.10, -12.0)
	var fan: Array[float] = [0.0]
	if _burst and _shots % BURST_EVERY == 0:
		fan = [0.0, -BURST_ANGLE, BURST_ANGLE]
		VfxForge.play("fan", muzzle_pos + dir * 6.0, {"aim": dir, "ramp": "gold", "radius": 17.0, "life": 0.17})
	for off: float in fan:
		_launch(muzzle_pos, dir.rotated(off))

	if _chain_jumps > 0:
		_trigger_chain_arc(muzzle_pos, target, _damage * 0.65, _chain_jumps)


func _launch(muzzle_pos: Vector2, dir: Vector2) -> void:

	var stats: ComputedStats = GameState.computed_stats
	var is_crit: bool = stats != null and randf() < stats.crit_chance
	var shot_dmg: float = _damage * (stats.crit_multiplier if is_crit and stats != null else 1.0)
	var leech: float = (stats.life_leech * 0.5) if stats != null else 0.0

	var proj: Projectile = Projectile.new()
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
			NetFx.emit_shot(proj)
			if wr != null and wr.has_method("get_current_zone"):
				var z: Variant = wr.call("get_current_zone")
				if z is RefCounted:
					proj.world_zone = z as RefCounted
		else:
			proj.queue_free()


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

	EngineerSkills.arc_fx(points)


func _expire() -> void:
	if _expired:
		return
	_expired = true
	VfxForge.play("smoke", global_position + Vector2(0.0, -6.0), {"ramp": "smoke", "radius": 12.0, "amount": 5, "life": 0.4})
	EngineerSkills.scrap_blast(global_position, get_tree())
	queue_free()


func _draw() -> void:
	var frame: int = int(_anim_time * VfxForge.FPS)
	var ramp: Array = VfxForge.RAMPS["gold" if _burst else "tesla"]
	if _anim_time < DROP_TIME + 0.08:
		_draw_capsule(frame)
		if not _landed:
			return
	VfxForge.shadow(self, Vector2(0.0, 1.0), 9.0)
	# Barrido de radar: arco corto que gira, no un anillo que se expande
	for i: int in range(7):
		var a: float = float(frame) * 0.16 + float(i) * 0.13
		VfxForge.px(self, Vector2(cos(a), sin(a) * VfxForge.FLAT) * 18.0, 2.0, 1.0, Color(ramp[1] as Color, 0.12 + 0.08 * float(i)))
	# Estacas de anclaje
	for s: float in [-1.0, 1.0]:
		VfxForge.line(self, Vector2(s * 5.0, -2.0), Vector2(s * 9.0, 1.0), 2.0, VfxForge.INK)
		VfxForge.px(self, Vector2(s * 9.0 - 1.0, 0.0), 2.0, 1.0, Color("#a9b4c4"))

	if not _has_texture:
		draw_rect(Rect2(Vector2(-5.0, -13.0), Vector2(10.0, 12.0)), Color("#2A7F8A"))
		draw_rect(Rect2(Vector2(-3.0, -11.0), Vector2(6.0, 4.0)), Color("#42F5E6"))

	if _attack_anim_timer > 0.14:
		VfxForge.star(self, MUZZLE_OFFSET + _aim * 11.0, 6.0, ramp)
	elif _attack_anim_timer > 0.0:
		# Casquillo que salta hacia atrás
		var u: float = 1.0 - _attack_anim_timer / 0.14
		VfxForge.px(self, Vector2(-signf(_aim.x) * (4.0 + 9.0 * u), -12.0 - sin(u * PI) * 7.0 + 10.0 * u), 2.0, 1.0, Color("#e8b642"))
	if _burst:
		# Tres luces de carga: la ráfaga sale con la tercera
		for i: int in range(BURST_EVERY):
			VfxForge.px(self, Vector2(-5.0 + 4.0 * float(i), -24.0), 3.0, 2.0, Color("#ffd25a") if i < _shots % BURST_EVERY else Color("#5b3826"))
	VfxForge.gauge(self, -20.0, _remaining / maxf(0.1, _duration), ramp[1] as Color)


# Cápsula en vuelo desde la mano y, al caer, tapas que se abren.
func _draw_capsule(frame: int) -> void:
	var t: float = clampf(_anim_time / DROP_TIME, 0.0, 1.0)
	var at := Vector2.ZERO
	if _thrown_from.is_finite():
		at = (to_local(_thrown_from + Vector2(0.0, 6.0)) * (1.0 - t)).round()
	var p: Vector2 = at + Vector2(0.0, -roundf(sin(t * PI) * 24.0 + 6.0 * (1.0 - t)) - 5.0)
	if t < 1.0:
		VfxForge.shadow(self, at, 5.0)
		VfxForge.stamp(self, p, "gear%d" % (frame % 2), "gold" if _burst else "steel")
		VfxForge.px(self, p - Vector2(1.0, 1.0), 2.0, 2.0, Color("#42f5e6"))
		return
	var open: float = (_anim_time - DROP_TIME) / 0.08 * 9.0
	for s: float in [-1.0, 1.0]:
		VfxForge.stamp(self, Vector2(s * (4.0 + open), -5.0 - open * 0.4), "nut", "steel")
