class_name Enemy
extends CharacterBody2D

signal died(enemy: Enemy, world_pos: Vector2)

const PROJECTILE_SCENE: PackedScene = preload("res://src/entities/projectile.tscn")

var enemy_type: String = "spore_crawler"
var is_champion: bool = false
var enemy_level: int = 1
var max_hp: float = 40.0
var hp: float = 40.0
var move_speed: float = 50.0
var attack_damage: float = 8.0
var attack_type: int = GameEnums.DamageType.PHYSICAL
var xp_reward: int = 20

var _aggro_range: float = 140.0
var _attack_cooldown: float = 1.2
var _attack_timer: float = 0.4
var _windup_timer: float = 0.0
var _pending_shot_dir: Vector2 = Vector2.RIGHT
var _flash_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _orbit_sign: float = 1.0
var _anim_time: float = 0.0
var _action_anim_timer: float = 0.0
var _action_anim_name: String = "attack"
var _dead: bool = false
var _configured: bool = false
var _status_drawn: bool = false
var _has_texture: bool = false
var status: StatusEffects = StatusEffects.new(self)

var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _frames_idle: Array[Texture2D] = []
var _frames_walk: Array[Texture2D] = []
var _frames_action: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_orbit_sign = -1.0 if randf() < 0.5 else 1.0
	_anim_time = randf_range(0.0, TAU)
	_ensure_nodes()
	if not _configured:
		setup(enemy_type, enemy_level, is_champion)
	else:
		_apply_visuals()


func setup(p_type: String, p_level: int = 1, p_champion: bool = false) -> void:
	enemy_type = p_type
	enemy_level = maxi(1, p_level)
	is_champion = p_champion
	_dead = false
	_windup_timer = 0.0
	_flash_timer = 0.0
	_knockback = Vector2.ZERO
	status.clear()

	var lvl: float = float(enemy_level)
	match enemy_type:
		"void_acolyte":
			max_hp = 32.0 + lvl * 12.0
			move_speed = 44.0
			attack_damage = 9.0 + lvl * 3.5
			attack_type = GameEnums.DamageType.DARK_MAGIC
			xp_reward = 28 + enemy_level * 8
			_aggro_range = 165.0
			_attack_cooldown = 2.05
		"coil_drone":
			max_hp = 34.0 + lvl * 13.0
			move_speed = 62.0
			attack_damage = 8.0 + lvl * 3.0
			attack_type = GameEnums.DamageType.BIZARRE_TECH
			xp_reward = 30 + enemy_level * 8
			_aggro_range = 170.0
			_attack_cooldown = 1.65
		_:
			enemy_type = "spore_crawler"
			max_hp = 38.0 + lvl * 14.0
			move_speed = 54.0
			attack_damage = 7.0 + lvl * 3.0
			attack_type = GameEnums.DamageType.PHYSICAL
			xp_reward = 20 + enemy_level * 6
			_aggro_range = 140.0
			_attack_cooldown = 1.05

	if is_champion:
		max_hp *= 2.2
		attack_damage *= 1.3
		xp_reward = int(round(float(xp_reward) * 2.4))

	hp = max_hp
	_attack_timer = randf_range(0.25, 0.8)
	_configured = true
	if is_node_ready():
		_ensure_nodes()
		_apply_visuals()


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -7.0)
		add_child(_sprite)
	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 6.5
		_collision.shape = shape
		_collision.position = Vector2(0.0, -2.0)
		add_child(_collision)


func _load_anim_frames(anim_name: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var raw: Array = PixelArtFactory.get_animation_frames(enemy_type, anim_name)
	for f: Variant in raw:
		if f is Texture2D:
			result.append(f as Texture2D)
	return result


func _apply_visuals() -> void:
	if _sprite == null:
		return
	_action_anim_name = "cast" if enemy_type == "void_acolyte" else "attack"
	_frames_idle = _load_anim_frames("idle")
	_frames_walk = _load_anim_frames("walk")
	_frames_action = _load_anim_frames(_action_anim_name)

	if _frames_idle.is_empty():
		var fallback: Texture2D = PixelArtFactory.get_sprite(enemy_type)
		if fallback != null:
			_frames_idle.append(fallback)
	if _frames_walk.is_empty():
		_frames_walk = _frames_idle.duplicate()
	if _frames_action.is_empty():
		_frames_action = _frames_idle.duplicate()

	_has_texture = not _frames_idle.is_empty()
	if _has_texture:
		var tex: Texture2D = _frames_idle[0]
		_sprite.texture = tex
		_sprite.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)
	if is_champion:
		scale = Vector2(1.18, 1.18)
		_sprite.modulate = Color(0.75, 0.90, 1.18, 1.0)
	else:
		scale = Vector2.ONE
		_sprite.modulate = Color.WHITE
	queue_redraw()


func _update_animation(moving: bool, acting: bool) -> void:
	if _sprite == null or not _has_texture:
		return
	var frames: Array[Texture2D] = _frames_idle
	var fps: float = 4.5
	if acting and not _frames_action.is_empty():
		frames = _frames_action
		fps = 10.0
	elif moving and not _frames_walk.is_empty():
		frames = _frames_walk
		fps = 8.0
	if frames.is_empty():
		return
	var idx: int = int(floor(_anim_time * fps)) % frames.size()
	_sprite.texture = frames[idx]


func apply_knockback(impulse: Vector2) -> void:
	var scale_mult: float = 0.55 if is_champion else 1.0
	_knockback += impulse * scale_mult


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0.0, 0.0, 0.0, 0.36))
	if is_champion:
		var pulse: float = 0.28 + 0.14 * sin(_anim_time * 4.5)
		draw_circle(Vector2.ZERO, 10.5, Color(0.32, 0.65, 1.0, pulse))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not _has_texture:
		var body_col: Color = Color("#6DE26B")
		if enemy_type == "void_acolyte":
			body_col = Color("#A855F7")
		elif enemy_type == "coil_drone":
			body_col = Color("#38E8D8")
		if _flash_timer > 0.0:
			body_col = Color.WHITE
		draw_rect(Rect2(Vector2(-5.0, -12.0), Vector2(10.0, 11.0)), body_col)

	if hp < max_hp or is_champion:
		var bar_w: float = 20.0 if is_champion else 16.0
		var bar_h: float = 3.0
		var top_y: float = -20.0
		draw_rect(Rect2(Vector2(-bar_w * 0.5 - 1.0, top_y - 1.0), Vector2(bar_w + 2.0, bar_h + 2.0)), Color(0.04, 0.03, 0.06, 0.9))
		var ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var fill_col: Color = Color("#4DA3FF") if is_champion else Color("#E84855")
		draw_rect(Rect2(Vector2(-bar_w * 0.5, top_y), Vector2(bar_w * ratio, bar_h)), fill_col)
	if status.any_active():
		status.draw_on(self, -20.0, 8.0, _anim_time)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if status.any_active():
		status.tick(delta)
		if _dead:
			return
		_status_drawn = true
		queue_redraw()
	elif _status_drawn:
		_status_drawn = false
		queue_redraw()
	if _sprite != null:
		_sprite.self_modulate = status.tint()
	_knockback = _knockback.move_toward(Vector2.ZERO, 220.0 * delta)
	if status.is_frozen():
		velocity = _knockback
		move_and_slide()
		return
	# Ralentizado: todo el comportamiento (pasos, ataques, animación) corre más lento.
	var time_scale: float = status.time_scale()
	delta *= time_scale
	_anim_time += delta

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _sprite != null:
			if _flash_timer > 0.0:
				_sprite.modulate = Color(2.5, 2.5, 2.5, 1.0)
			elif _windup_timer > 0.0:
				_sprite.modulate = Color(1.5, 0.8, 1.8, 1.0) if enemy_type == "void_acolyte" else Color(0.8, 1.8, 2.0, 1.0)
			elif is_champion:
				_sprite.modulate = Color(0.75, 0.90, 1.18, 1.0)
			else:
				_sprite.modulate = Color.WHITE

	_attack_timer = maxf(0.0, _attack_timer - delta)
	if _action_anim_timer > 0.0:
		_action_anim_timer = maxf(0.0, _action_anim_timer - delta)

	if _windup_timer > 0.0:
		_windup_timer -= delta
		if _sprite != null and _flash_timer <= 0.0:
			_sprite.modulate = Color(1.6, 0.75, 2.0, 1.0) if enemy_type == "void_acolyte" else Color(0.7, 2.0, 2.0, 1.0)
		_update_animation(false, true)
		velocity = _knockback
		move_and_slide()
		if _windup_timer <= 0.0:
			_fire_projectile(_pending_shot_dir)
			_action_anim_timer = 0.22
			if _sprite != null:
				_sprite.modulate = Color(0.75, 0.90, 1.18, 1.0) if is_champion else Color.WHITE
		queue_redraw()
		return

	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player_node == null:
		velocity = _knockback
		move_and_slide()
		return

	var to_player: Vector2 = player_node.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.RIGHT

	if _sprite != null and absf(dir.x) > 0.1:
		_sprite.flip_h = dir.x < 0.0

	var move_dir: Vector2 = Vector2.ZERO
	var player_hidden: bool = player_node.has_method("is_stealthed") and bool(player_node.call("is_stealthed"))
	if dist <= _aggro_range and not player_hidden:
		match enemy_type:
			"spore_crawler":
				if dist > 15.0:
					move_dir = dir
				if dist <= 22.0 and _attack_timer <= 0.0:
					_attack_timer = _attack_cooldown
					_action_anim_timer = 0.28
					_knockback += dir * 48.0
					if player_node.has_method("receive_damage"):
						player_node.call("receive_damage", attack_damage, attack_type)
					else:
						GameState.damage_player(attack_damage, attack_type)
			"void_acolyte":
				if dist < 76.0:
					move_dir = -dir
				elif dist > 118.0:
					move_dir = dir
				else:
					move_dir = Vector2(-dir.y, dir.x) * _orbit_sign * 0.65
				if dist <= 150.0 and _attack_timer <= 0.0:
					_attack_timer = _attack_cooldown
					_windup_timer = 0.30
					_pending_shot_dir = dir
			"coil_drone":
				var tangent: Vector2 = Vector2(-dir.y, dir.x) * _orbit_sign
				if dist < 68.0:
					move_dir = (-dir * 0.6 + tangent * 0.8).normalized()
				elif dist > 106.0:
					move_dir = (dir * 0.75 + tangent * 0.45).normalized()
				else:
					move_dir = tangent
				if dist <= 158.0 and _attack_timer <= 0.0:
					_attack_timer = _attack_cooldown
					_windup_timer = 0.18
					_pending_shot_dir = dir

	var is_moving: bool = move_dir.length_squared() > 0.01
	_update_animation(is_moving, _action_anim_timer > 0.0)
	var bob_y: float = sin(_anim_time * 7.0) * 1.2 if is_moving else 0.0
	if _sprite != null:
		var base_y: float = -float(_sprite.texture.get_height()) * 0.5 + 2.0 if _sprite.texture != null else -7.0
		if enemy_type == "coil_drone":
			base_y -= 2.5 + sin(_anim_time * 5.0) * 1.5
		_sprite.position.y = base_y + bob_y

	velocity = move_dir * move_speed * time_scale + _knockback
	move_and_slide()
	if is_champion:
		queue_redraw()


func _fire_projectile(dir: Vector2) -> void:
	var proj: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	if proj == null:
		return
	var parent_layer: Node = _get_effects_layer()
	if parent_layer == null:
		proj.queue_free()
		return
	parent_layer.add_child(proj)
	var sprite_id: String = "proj_void" if enemy_type == "void_acolyte" else "proj_tech"
	var speed: float = 112.0 if enemy_type == "void_acolyte" else 156.0
	proj.setup(
		global_position + Vector2(0.0, -6.0),
		dir,
		speed,
		attack_damage,
		attack_type,
		false,
		sprite_id,
		1.8,
		false
	)
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("get_current_zone"):
		var z: Variant = wr.call("get_current_zone")
		if z is RefCounted:
			proj.world_zone = z as RefCounted


func _get_effects_layer() -> Node:
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("get_effects_layer"):
		var layer: Variant = wr.call("get_effects_layer")
		if layer is Node:
			return layer as Node
	return get_parent()


func take_damage(amount: float, damage_type: int, is_crit: bool = false, source: int = PlayerPassives.SRC_DIRECT) -> float:
	if _dead or amount <= 0.0:
		return 0.0
	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		var hit: Dictionary = passives.modify_hit(self, amount, is_crit, source)
		amount = float(hit["amount"])
		is_crit = bool(hit["crit"])
	var final_dmg: float = maxf(1.0, amount)
	hp = maxf(0.0, hp - final_dmg)
	_flash_timer = 0.11
	SoundManager.play_sfx("crit" if is_crit else "hit", 0.12, -8.5)

	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player_node != null:
		var push_dir: Vector2 = (global_position - player_node.global_position).normalized()
		if push_dir.length_squared() > 0.01:
			_knockback = push_dir * (48.0 if is_champion else 82.0)

	_show_damage(final_dmg, Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type), is_crit)
	if passives != null:
		passives.on_hit_landed(is_crit, source)
		if hp > 0.0 and hp <= max_hp * PlayerPassives.execute_threshold():
			hp = 0.0
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -26.0), "¡Segado!", Color("#FF63A5"))
		if hp > 0.0:
			passives.after_hit(self, final_dmg, damage_type, is_crit, source)
	queue_redraw()
	if hp <= 0.0:
		_die()
	return final_dmg


## Daño en el tiempo: sin empuje, sin crítico y sin activar efectos de golpe.
func take_dot_damage(amount: float, _damage_type: int, color: Color) -> void:
	if _dead or amount <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	_show_damage(amount, color, false)
	queue_redraw()
	if hp <= 0.0:
		_die()


func _show_damage(amount: float, color: Color, is_crit: bool) -> void:
	var txt: String = ("%d!" if is_crit else "%d") % maxi(1, int(round(amount)))
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_floating_text"):
		wr.call("spawn_floating_text", global_position + Vector2(0.0, -16.0), txt, color, is_crit)
	else:
		EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -16.0), txt, color)


func _die() -> void:
	if _dead:
		return
	_dead = true
	var death_pos: Vector2 = global_position
	SoundManager.play_sfx("die_" + enemy_type, 0.14, -4.5)
	if is_champion:
		SoundManager.play_sfx("die_champion", 0.06, -4.0)
	GameState.gain_xp(xp_reward)
	EventBus.enemy_killed_by_player.emit(death_pos)
	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		passives.on_kill(self)
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_death_fx"):
		var burst_col: Color = Color("#4DA3FF") if is_champion else GameEnums.damage_type_color(attack_type)
		wr.call("spawn_death_fx", enemy_type, death_pos + Vector2(0.0, -6.0), burst_col, _knockback.normalized(), is_champion)
	died.emit(self, death_pos)
	queue_free()
