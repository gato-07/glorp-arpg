class_name BossEntity
extends CharacterBody2D

signal boss_killed(boss_pos: Vector2)

const PROJECTILE_SCENE: PackedScene = preload("res://src/entities/projectile.tscn")
const ACTIVATE_RANGE: float = 175.0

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
var _phase2_toast: String = "¡El Arconte desata el Pulso Crono-Abisal!"

var _activated: bool = false
var _phase2: bool = false
var _dead: bool = false
var _anim_time: float = 0.0
var _attack_timer: float = 1.2
var _attack_index: int = 0
var _windup_timer: float = 0.0
var _cast_anim_timer: float = 0.0
var _pending_attack: int = -1
var _flash_timer: float = 0.0

var _hazards: Array[Dictionary] = []
var _queued_actions: Array[Dictionary] = []
var _lunge_timer: float = 0.0
var _lunge_dir: Vector2 = Vector2.RIGHT

var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _has_texture: bool = false
var status: StatusEffects = StatusEffects.new(self, true)
var _frames_idle: Array[Texture2D] = []
var _frames_walk: Array[Texture2D] = []
var _frames_cast: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 1
	_ensure_nodes()
	_apply_visuals()


func setup(p_level: int = 3, p_boss_type: String = "boss_archon") -> void:
	boss_level = maxi(1, p_level)
	boss_type = p_boss_type if p_boss_type != "" else "boss_archon"
	_configure_boss_archetype()
	hp = max_hp
	_activated = false
	_phase2 = false
	_dead = false
	_hazards.clear()
	_queued_actions.clear()
	status.clear()
	_attack_timer = 1.15
	_attack_index = 0
	_windup_timer = 0.0
	_cast_anim_timer = 0.0
	_pending_attack = -1
	_lunge_timer = 0.0
	if is_node_ready():
		_ensure_nodes()
		_apply_visuals()


func _configure_boss_archetype() -> void:
	var lvl: float = float(boss_level)
	match boss_type:
		"boss_matriarch":
			boss_name = "Matriarca Fúngica"
			boss_subtitle = "Reina del Páramo de Esporas"
			max_hp = 920.0 + lvl * 110.0
			move_speed = 38.0
			xp_reward = 220
			_aura_color = Color("#7CFF9E")
			_phase2_color = Color("#FF7AE0")
			_phase2_toast = "¡%s libera su Frenesí de Esporas!" % boss_name
		"boss_colossus":
			boss_name = "Coloso de Escoria"
			boss_subtitle = "Guardián de la Forja Cenicienta"
			max_hp = 1280.0 + lvl * 145.0
			move_speed = 30.0
			xp_reward = 290
			_aura_color = Color("#FF7A2E")
			_phase2_color = Color("#FF3D1F")
			_phase2_toast = "¡%s fractura la Forja en Erupción!" % boss_name
		"boss_seraph":
			boss_name = "Serafín Criogénico"
			boss_subtitle = "Heraldo del Páramo Cristalino"
			max_hp = 1600.0 + lvl * 175.0
			move_speed = 42.0
			xp_reward = 360
			_aura_color = Color("#63D8FF")
			_phase2_color = Color("#C9F2FF")
			_phase2_toast = "¡%s despierta las Prisiones Astrales!" % boss_name
		_:
			boss_type = "boss_archon"
			boss_name = "Arconte Crono-Viscoso"
			boss_subtitle = "Señor de la Bobina Oscura"
			max_hp = 2050.0 + lvl * 220.0
			move_speed = 34.0
			xp_reward = 460
			_aura_color = Color("#5CE1D6")
			_phase2_color = Color("#C24BFF")
			_phase2_toast = "¡%s desata el Pulso Crono-Abisal!" % boss_name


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


func _load_anim_frames(anim_name: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var raw: Array = PixelArtFactory.get_animation_frames(boss_type, anim_name)
	for f: Variant in raw:
		if f is Texture2D:
			result.append(f as Texture2D)
	return result


func _apply_visuals() -> void:
	if _sprite == null:
		return
	_frames_idle = _load_anim_frames("idle")
	_frames_walk = _load_anim_frames("walk")
	_frames_cast = _load_anim_frames("cast")

	if _frames_idle.is_empty():
		var fallback: Texture2D = PixelArtFactory.get_sprite(boss_type)
		if fallback != null:
			_frames_idle.append(fallback)
	if _frames_walk.is_empty():
		_frames_walk = _frames_idle.duplicate()
	if _frames_cast.is_empty():
		_frames_cast = _frames_idle.duplicate()

	_has_texture = not _frames_idle.is_empty()
	if _has_texture:
		var tex: Texture2D = _frames_idle[0]
		_sprite.texture = tex
		_sprite.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 4.0)
	queue_redraw()


func _update_animation(moving: bool, casting: bool) -> void:
	if _sprite == null or not _has_texture:
		return
	var frames: Array[Texture2D] = _frames_idle
	var fps: float = 4.0
	if casting and not _frames_cast.is_empty():
		frames = _frames_cast
		fps = 9.0
	elif moving and not _frames_walk.is_empty():
		frames = _frames_walk
		fps = 6.0
	if frames.is_empty():
		return
	var idx: int = int(floor(_anim_time * fps)) % frames.size()
	_sprite.texture = frames[idx]


func _phase_tint() -> Color:
	if not _phase2:
		return Color.WHITE
	match boss_type:
		"boss_matriarch":
			return Color(1.22, 0.90, 1.18, 1.0)
		"boss_colossus":
			return Color(1.30, 0.85, 0.72, 1.0)
		"boss_seraph":
			return Color(0.92, 1.18, 1.32, 1.0)
		_:
			return Color(1.22, 0.82, 1.28, 1.0)


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.52))
	draw_circle(Vector2.ZERO, 14.0, Color(0.0, 0.0, 0.0, 0.44))
	var base_a: Color = _phase2_color if _phase2 else _aura_color
	var pulse_a: float = 0.28 + 0.12 * sin(_anim_time * 4.0) if _phase2 else 0.20 + 0.10 * sin(_anim_time * 3.0)
	draw_circle(Vector2.ZERO, 18.0, Color(base_a.r, base_a.g, base_a.b, pulse_a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not _has_texture:
		var body_col: Color = Color.WHITE if _flash_timer > 0.0 else (_phase2_color if _phase2 else _aura_color)
		draw_rect(Rect2(Vector2(-12.0, -28.0), Vector2(24.0, 28.0)), body_col)

	if status.any_active():
		status.draw_on(self, -34.0, 14.0, _anim_time)

	for h: Dictionary in _hazards:
		var wpos: Vector2 = h["pos"] as Vector2
		var elapsed: float = float(h["elapsed"])
		var duration: float = float(h["duration"])
		var radius: float = float(h["radius"])
		var hcol: Color = h["color"] as Color
		var t: float = clampf(elapsed / maxf(0.01, duration), 0.0, 1.0)
		var lpos: Vector2 = to_local(wpos)
		draw_circle(lpos, radius, Color(hcol.r, hcol.g, hcol.b, 0.10 + t * 0.18))
		draw_arc(lpos, radius, 0.0, TAU, 28, Color(hcol.r, hcol.g, hcol.b, 0.88), 1.6)
		draw_circle(lpos, radius * t, Color(hcol.r, hcol.g, hcol.b, 0.18 + t * 0.28))


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if status.any_active():
		status.tick(delta)
		if _dead:
			return
	if _sprite != null:
		_sprite.self_modulate = status.tint()
	_anim_time += delta
	if _cast_anim_timer > 0.0:
		_cast_anim_timer = maxf(0.0, _cast_anim_timer - delta)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _sprite != null:
			_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0) if _flash_timer > 0.0 else _phase_tint()

	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	_update_hazards(delta, player_node)
	_update_queued_actions(delta, player_node)

	# La ralentización afecta al movimiento y a la cadencia, no a los peligros ya lanzados.
	var time_scale: float = status.time_scale()
	delta *= time_scale

	if player_node == null:
		queue_redraw()
		return

	var to_player: Vector2 = player_node.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.RIGHT

	if not _activated:
		_update_animation(false, false)
		if dist <= ACTIVATE_RANGE:
			_activate()
		else:
			queue_redraw()
			return

	if _sprite != null and absf(dir.x) > 0.15:
		_sprite.flip_h = dir.x < 0.0

	if _lunge_timer > 0.0:
		_lunge_timer = maxf(0.0, _lunge_timer - delta)
		velocity = _lunge_dir * 205.0
		move_and_slide()
		_update_animation(true, true)
		if dist <= 28.0:
			var lunge_dmg: float = 14.0 + float(boss_level) * 2.5
			if player_node.has_method("receive_damage"):
				player_node.call("receive_damage", lunge_dmg, GameEnums.DamageType.PHYSICAL)
			else:
				GameState.damage_player(lunge_dmg, GameEnums.DamageType.PHYSICAL)
			_lunge_timer = 0.0
		queue_redraw()
		return

	if _windup_timer > 0.0:
		_windup_timer -= delta
		if _sprite != null and _flash_timer <= 0.0:
			var wcol: Color = _phase2_color if _pending_attack == 0 else _aura_color
			_sprite.modulate = wcol.lerp(Color.WHITE, 0.35) * 1.45
		_update_animation(false, true)
		velocity = Vector2.ZERO
		move_and_slide()
		if _windup_timer <= 0.0:
			_execute_pending_attack(dir, player_node)
			_cast_anim_timer = 0.34
			if _sprite != null:
				_sprite.modulate = _phase_tint()
		queue_redraw()
		return

	var move_dir: Vector2 = Vector2.ZERO
	if dist > 118.0:
		move_dir = dir
	elif dist < 62.0:
		move_dir = -dir * 0.72
	else:
		move_dir = Vector2(-dir.y, dir.x) * sin(_anim_time * 0.9) * 0.68

	velocity = move_dir * (move_speed * (1.28 if _phase2 else 1.0)) * time_scale
	move_and_slide()
	_update_animation(move_dir.length_squared() > 0.01, _cast_anim_timer > 0.0)

	if _sprite != null:
		var base_y: float = -float(_sprite.texture.get_height()) * 0.5 + 4.0 if _sprite.texture != null else -14.0
		_sprite.position.y = base_y + sin(_anim_time * 3.2) * 2.2

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		var pattern_count: int = 3 if _phase2 else 2
		_pending_attack = _attack_index % pattern_count
		_attack_index += 1
		_windup_timer = 0.34 if _pending_attack == 0 else 0.28
		var base_cd: float = 2.4 if _pending_attack == 0 else 2.85
		_attack_timer = base_cd * (0.76 if _phase2 else 1.0)

	queue_redraw()


func _activate() -> void:
	if _activated:
		return
	_activated = true
	SoundManager.play_sfx("boss_roar", 0.04, -4.0)
	EventBus.boss_spawned.emit(boss_name, boss_subtitle, hp, max_hp)
	EventBus.toast_message.emit("¡%s ha despertado!" % boss_name, _aura_color)


func _execute_pending_attack(dir: Vector2, player_node: Node2D) -> void:
	match boss_type:
		"boss_matriarch":
			match _pending_attack:
				0:
					_matriarch_spiral(dir)
				1:
					_matriarch_pustules(player_node.global_position)
				_:
					_matriarch_lunge(dir)
		"boss_colossus":
			match _pending_attack:
				0:
					_colossus_triple_magma_fan()
				1:
					_colossus_leap_slam(player_node.global_position)
				_:
					_colossus_molten_cross()
		"boss_seraph":
			match _pending_attack:
				0:
					_seraph_prism_burst()
				1:
					_seraph_ice_star(dir.angle())
				_:
					_seraph_astral_teleport(player_node.global_position)
		_:
			match _pending_attack:
				0:
					_archon_void_fan(dir)
				1:
					_archon_tesla_rings(player_node.global_position)
				_:
					_archon_chrono_pulse()
	_pending_attack = -1


# -----------------------------------------------------------------------------
# 1. Matriarca Fúngica
# -----------------------------------------------------------------------------
func _matriarch_spiral(dir: Vector2) -> void:
	var count: int = 12 if _phase2 else 8
	var start_ang: float = dir.angle()
	var dmg: float = 11.0 + float(boss_level) * 2.1
	for i: int in range(count):
		var ang: float = start_ang + (TAU / 8.0) * float(i)
		_queued_actions.append({
			"delay": float(i) * 0.055,
			"kind": "proj",
			"dir": Vector2(cos(ang), sin(ang)),
			"speed": 108.0 if _phase2 else 94.0,
			"damage": dmg,
			"dmg_type": GameEnums.DamageType.DARK_MAGIC,
			"sprite": "proj_spore",
		})


func _matriarch_pustules(player_pos: Vector2) -> void:
	var count: int = 3
	var dmg: float = 20.0 + float(boss_level) * 2.2
	for i: int in range(count):
		var offset: Vector2 = Vector2.ZERO
		if i > 0:
			var ang: float = randf_range(0.0, TAU)
			offset = Vector2(cos(ang), sin(ang)) * randf_range(28.0, 54.0)
		_add_hazard(player_pos + offset, 30.0, 0.92, dmg, GameEnums.DamageType.DARK_MAGIC, Color("#7CFF9E"))


func _matriarch_lunge(dir: Vector2) -> void:
	_lunge_dir = dir
	_lunge_timer = 0.36
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -8.0), Color("#FF7AE0"), 26.0)
	_matriarch_pustules(global_position)


# -----------------------------------------------------------------------------
# 2. Coloso de Escoria
# -----------------------------------------------------------------------------
func _colossus_triple_magma_fan() -> void:
	var dmg: float = 13.0 + float(boss_level) * 2.4
	for volley: int in range(3):
		_queued_actions.append({
			"delay": float(volley) * 0.22,
			"kind": "magma_fan",
			"damage": dmg,
			"speed": 118.0 if _phase2 else 104.0,
		})


func _colossus_leap_slam(player_pos: Vector2) -> void:
	var dmg: float = 26.0 + float(boss_level) * 2.8
	_add_hazard(player_pos, 52.0, 1.0, dmg, GameEnums.DamageType.PHYSICAL, Color("#FF6B2E"))


func _colossus_molten_cross() -> void:
	var dmg: float = 13.0 + float(boss_level) * 2.4
	var base_ang: float = (PI * 0.25) if ((_attack_index & 1) == 0) else 0.0
	for arm: int in range(4):
		var ang: float = base_ang + (TAU / 4.0) * float(arm)
		var arm_dir: Vector2 = Vector2(cos(ang), sin(ang))
		for k: int in range(3):
			_queued_actions.append({
				"delay": float(k) * 0.09,
				"kind": "proj",
				"dir": arm_dir,
				"speed": 92.0 + float(k) * 26.0,
				"damage": dmg,
				"dmg_type": GameEnums.DamageType.PHYSICAL,
				"sprite": "proj_magma",
			})
		_add_hazard(global_position + arm_dir * 62.0, 28.0, 0.90, 20.0 + float(boss_level) * 2.0, GameEnums.DamageType.PHYSICAL, Color("#FF3D1F"))


# -----------------------------------------------------------------------------
# 3. Serafín Criogénico
# -----------------------------------------------------------------------------
func _seraph_prism_burst() -> void:
	var dmg: float = 12.0 + float(boss_level) * 2.4
	for i: int in range(5):
		_queued_actions.append({
			"delay": float(i) * 0.11,
			"kind": "aimed_proj",
			"speed": 158.0 if _phase2 else 142.0,
			"damage": dmg,
			"dmg_type": GameEnums.DamageType.WHITE_MAGIC,
			"sprite": "proj_ice",
		})


func _seraph_ice_star(base_ang: float) -> void:
	var dmg: float = 12.0 + float(boss_level) * 2.2
	for wave: int in range(2):
		var offset_ang: float = base_ang + (PI / 6.0) * float(wave)
		for i: int in range(6):
			var ang: float = offset_ang + (TAU / 6.0) * float(i)
			_queued_actions.append({
				"delay": float(wave) * 0.28,
				"kind": "proj",
				"dir": Vector2(cos(ang), sin(ang)),
				"speed": 122.0 if _phase2 else 108.0,
				"damage": dmg,
				"dmg_type": GameEnums.DamageType.WHITE_MAGIC,
				"sprite": "proj_ice",
			})


func _seraph_astral_teleport(player_pos: Vector2) -> void:
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -10.0), Color("#7CE8FF"), 30.0)

	var dest: Vector2 = _pick_teleport_pos(player_pos)
	global_position = dest
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -10.0), Color("#C9F2FF"), 30.0)

	var dmg: float = 22.0 + float(boss_level) * 2.5
	for i: int in range(3):
		var ang: float = (TAU / 3.0) * float(i) + randf_range(-0.3, 0.3)
		var off: Vector2 = Vector2.ZERO if i == 0 else Vector2(cos(ang), sin(ang)) * 42.0
		_add_hazard(player_pos + off, 28.0, 0.92, dmg, GameEnums.DamageType.WHITE_MAGIC, Color("#7CE8FF"))


func _pick_teleport_pos(player_pos: Vector2) -> Vector2:
	var wr: Node = _get_world_root()
	var z: ZoneData = null
	if wr != null and wr.has_method("get_current_zone"):
		var zv: Variant = wr.call("get_current_zone")
		if zv is ZoneData:
			z = zv as ZoneData
	for _attempt: int in range(12):
		var ang: float = randf_range(0.0, TAU)
		var dist: float = randf_range(88.0, 128.0)
		var cand: Vector2 = player_pos + Vector2(cos(ang), sin(ang)) * dist
		if z == null:
			return cand
		var tile: Vector2i = z.world_to_tile(cand)
		if z.is_walkable(tile.x, tile.y):
			return z.tile_to_world(tile)
	return global_position


# -----------------------------------------------------------------------------
# 4. Arconte Crono-Viscoso
# -----------------------------------------------------------------------------
func _archon_void_fan(dir: Vector2) -> void:
	var base_angle: float = dir.angle()
	var count: int = 9 if _phase2 else 7
	var spread: float = 0.20 if _phase2 else 0.22
	var half: float = float(count - 1) * 0.5
	var dmg: float = 14.0 + float(boss_level) * 2.6
	for i: int in range(count):
		var ang: float = base_angle + (float(i) - half) * spread
		_spawn_proj(Vector2(cos(ang), sin(ang)), 122.0 if _phase2 else 108.0, dmg, GameEnums.DamageType.DARK_MAGIC, "proj_void")


func _archon_tesla_rings(player_pos: Vector2) -> void:
	var ring_count: int = 4 if _phase2 else 3
	var dmg: float = 25.0 if _phase2 else 19.0
	for i: int in range(ring_count):
		var offset: Vector2 = Vector2.ZERO
		if i > 0:
			var ang: float = randf_range(0.0, TAU)
			offset = Vector2(cos(ang), sin(ang)) * randf_range(34.0, 58.0)
		_add_hazard(player_pos + offset, 28.0 + (4.0 if _phase2 else 0.0), 0.90, dmg, GameEnums.DamageType.BIZARRE_TECH, Color("#42F5E6"))


func _archon_chrono_pulse() -> void:
	var dmg: float = 13.0 + float(boss_level) * 2.4
	for i: int in range(12):
		var ang: float = (TAU / 12.0) * float(i)
		var is_tech: bool = (i & 1) == 0
		_spawn_proj(
			Vector2(cos(ang), sin(ang)),
			106.0,
			dmg,
			GameEnums.DamageType.BIZARRE_TECH if is_tech else GameEnums.DamageType.DARK_MAGIC,
			"proj_tech" if is_tech else "proj_void"
		)
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -10.0), Color("#B46BFF"), 38.0)
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 3.6)


# -----------------------------------------------------------------------------
# Phase 2 Transitions
# -----------------------------------------------------------------------------
func _trigger_phase_two() -> void:
	if _phase2:
		return
	_phase2 = true
	_cast_anim_timer = 0.55
	SoundManager.play_sfx("boss_roar", 0.04, -3.5)
	EventBus.toast_message.emit(_phase2_toast, _phase2_color)
	EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -28.0), "¡FASE 2!", _phase2_color)

	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", global_position + Vector2(0.0, -10.0), _phase2_color, 38.0)
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 4.8)

	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var to_p: Vector2 = (player_node.global_position - global_position).normalized() if player_node != null else Vector2.RIGHT

	match boss_type:
		"boss_matriarch":
			if wr != null and wr.has_method("spawn_enemy"):
				wr.call("spawn_enemy", "spore_crawler", global_position + Vector2(-34.0, -18.0), boss_level, false)
				wr.call("spawn_enemy", "spore_crawler", global_position + Vector2(34.0, 18.0), boss_level, false)
			_matriarch_lunge(to_p)
		"boss_colossus":
			_colossus_molten_cross()
			if wr != null and wr.has_method("spawn_enemy"):
				wr.call("spawn_enemy", "coil_drone", global_position + Vector2(0.0, -34.0), boss_level, false)
		"boss_seraph":
			if player_node != null:
				_seraph_astral_teleport(player_node.global_position)
		_:
			_archon_chrono_pulse()
			if wr != null and wr.has_method("spawn_enemy"):
				wr.call("spawn_enemy", "coil_drone", global_position + Vector2(-36.0, -20.0), boss_level, false)
				wr.call("spawn_enemy", "coil_drone", global_position + Vector2(36.0, 20.0), boss_level, false)


func _add_hazard(pos: Vector2, radius: float, duration: float, dmg: float, dmg_type: int, color: Color) -> void:
	_hazards.append({
		"pos": pos,
		"elapsed": 0.0,
		"duration": duration,
		"radius": radius,
		"damage": dmg,
		"dmg_type": dmg_type,
		"color": color,
	})


func _update_queued_actions(delta: float, player_node: Node2D) -> void:
	if _queued_actions.is_empty():
		return
	var i: int = _queued_actions.size() - 1
	while i >= 0:
		var act: Dictionary = _queued_actions[i]
		var rem: float = float(act["delay"]) - delta
		if rem <= 0.0:
			var kind: String = str(act.get("kind", "proj"))
			match kind:
				"proj":
					_spawn_proj(
						act["dir"] as Vector2,
						float(act["speed"]),
						float(act["damage"]),
						int(act["dmg_type"]),
						str(act["sprite"])
					)
				"aimed_proj":
					var p_dir: Vector2 = (player_node.global_position - global_position).normalized() if player_node != null else Vector2.RIGHT
					if p_dir.length_squared() < 0.001:
						p_dir = Vector2.RIGHT
					_spawn_proj(
						p_dir,
						float(act["speed"]),
						float(act["damage"]),
						int(act["dmg_type"]),
						str(act["sprite"])
					)
				"magma_fan":
					var aim: Vector2 = (player_node.global_position - global_position).normalized() if player_node != null else Vector2.RIGHT
					var base_a: float = aim.angle()
					var spd: float = float(act["speed"])
					var d_val: float = float(act["damage"])
					for k: int in range(3):
						var ang: float = base_a + (float(k) - 1.0) * 0.28
						_spawn_proj(Vector2(cos(ang), sin(ang)), spd, d_val, GameEnums.DamageType.PHYSICAL, "proj_magma")
			_queued_actions.remove_at(i)
		else:
			act["delay"] = rem
			_queued_actions[i] = act
		i -= 1


func _update_hazards(delta: float, player_node: Node2D) -> void:
	if _hazards.is_empty():
		return
	var wr: Node = _get_world_root()
	var i: int = _hazards.size() - 1
	while i >= 0:
		var h: Dictionary = _hazards[i]
		var elapsed: float = float(h["elapsed"]) + delta
		var duration: float = float(h["duration"])
		if elapsed >= duration:
			var hpos: Vector2 = h["pos"] as Vector2
			var radius: float = float(h["radius"])
			var dmg: float = float(h["damage"])
			var dmg_type: int = int(h.get("dmg_type", GameEnums.DamageType.BIZARRE_TECH))
			var hcol: Color = h.get("color", Color("#42F5E6")) as Color
			if wr != null and wr.has_method("spawn_burst"):
				wr.call("spawn_burst", hpos, hcol, radius)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 4.0 if radius >= 48.0 else 2.5)
			if player_node != null and player_node.global_position.distance_to(hpos) <= radius:
				if player_node.has_method("receive_damage"):
					player_node.call("receive_damage", dmg, dmg_type)
				else:
					GameState.damage_player(dmg, dmg_type)
			_hazards.remove_at(i)
		else:
			h["elapsed"] = elapsed
			_hazards[i] = h
		i -= 1


func _get_world_root() -> Node:
	return get_tree().get_first_node_in_group("world_root")


func _spawn_proj(dir: Vector2, speed: float, dmg: float, dmg_type: int, sprite_id: String) -> void:
	var proj: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	if proj == null:
		return
	var wr: Node = _get_world_root()
	var layer: Node = get_parent()
	if wr != null and wr.has_method("get_effects_layer"):
		var fx: Variant = wr.call("get_effects_layer")
		if fx is Node:
			layer = fx as Node
	if layer == null:
		proj.queue_free()
		return
	layer.add_child(proj)
	proj.setup(
		global_position + Vector2(0.0, -10.0),
		dir,
		speed,
		dmg,
		dmg_type,
		false,
		sprite_id,
		2.6,
		false
	)
	if wr != null and wr.has_method("get_current_zone"):
		var z: Variant = wr.call("get_current_zone")
		if z is RefCounted:
			proj.world_zone = z as RefCounted


func take_damage(amount: float, damage_type: int, is_crit: bool = false, source: int = PlayerPassives.SRC_DIRECT) -> float:
	if _dead or amount <= 0.0:
		return 0.0
	if not _activated:
		_activate()

	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		var hit: Dictionary = passives.modify_hit(self, amount, is_crit, source)
		amount = float(hit["amount"])
		is_crit = bool(hit["crit"])
	var final_dmg: float = maxf(1.0, amount)
	_flash_timer = 0.09
	SoundManager.play_sfx("crit" if is_crit else "hit", 0.10, -7.5)
	if passives != null:
		passives.on_hit_landed(is_crit, source)
		if hp > final_dmg:
			passives.after_hit(self, final_dmg, damage_type, is_crit, source)
	_lose_hp(final_dmg, Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type), is_crit)
	return final_dmg


## Daño en el tiempo: sin crítico y sin activar efectos de golpe.
func take_dot_damage(amount: float, _damage_type: int, color: Color) -> void:
	if not _dead and amount > 0.0:
		_lose_hp(amount, color, false)


func _lose_hp(amount: float, color: Color, is_crit: bool) -> void:
	hp = maxf(0.0, hp - amount)
	EventBus.boss_hp_changed.emit(hp, max_hp)
	var txt: String = ("%d!" if is_crit else "%d") % maxi(1, int(round(amount)))
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_floating_text"):
		wr.call("spawn_floating_text", global_position + Vector2(0.0, -26.0), txt, color, is_crit)
	else:
		EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -26.0), txt, color)

	if hp > 0.0 and not _phase2 and hp <= max_hp * 0.5:
		_trigger_phase_two()
	if hp <= 0.0:
		_die()


func _die() -> void:
	if _dead:
		return
	_dead = true
	_hazards.clear()
	_queued_actions.clear()
	var death_pos: Vector2 = global_position
	SoundManager.play_sfx("boss_die", 0.03, -3.5)
	GameState.gain_xp(xp_reward)
	EventBus.enemy_killed_by_player.emit(death_pos)
	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		passives.on_kill(self)
	EventBus.boss_hp_changed.emit(0.0, max_hp)
	EventBus.boss_defeated.emit(boss_name)
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", death_pos + Vector2(0.0, -10.0), Color("#FFD94A"), 46.0)
		wr.call("spawn_burst", death_pos + Vector2(0.0, -10.0), _phase2_color, 34.0)
	if wr != null and wr.has_method("spawn_boss_death_fx"):
		wr.call("spawn_boss_death_fx", death_pos + Vector2(0.0, -10.0), boss_type, _phase2_color)
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 6.8)
	boss_killed.emit(death_pos)
	queue_free()
