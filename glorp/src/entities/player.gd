class_name Player
extends CharacterBody2D

const PROJECTILE_SCENE: PackedScene = preload("res://src/entities/projectile.tscn")
const INTERACT_RANGE: float = 42.0
const DASH_SPEED: float = 340.0
const DASH_DURATION: float = 0.18
const DASH_INVULN: float = 0.28
const BASE_ATTACK_CD: float = 0.34
const BASE_ATTACK_RANGE: float = 44.0
const BASE_DASH_CD: float = 1.8

var _sprite: Sprite2D = null
var _main_hand_sprite: Sprite2D = null
var _off_hand_sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _has_texture: bool = false
var _anim_frames: Dictionary = {}

var _cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _durations: Array[float] = [BASE_ATTACK_CD, BASE_DASH_CD, 1.0, 1.0, 1.0]
var _invuln_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _flash_timer: float = 0.0
var _anim_time: float = 0.0
var _action_anim_name: String = ""
var _action_anim_timer: float = 0.0
var _action_anim_duration: float = 0.24
var _squash_scale: Vector2 = Vector2.ONE

var _swing_timer: float = 0.0
var _swing_duration: float = 0.22
var _swing_parity: float = 1.0
var _swing_aim_dir: Vector2 = Vector2.RIGHT
var _is_two_hand: bool = false
var _main_is_weapon: bool = true
var _off_is_weapon: bool = false
var _has_main_tex: bool = false
var _has_off_tex: bool = false

var _vitals_emit_timer: float = 0.0
var _lmb_held: bool = false
var _facing: Vector2 = Vector2.RIGHT
var _facing_left: bool = false
var _respawning: bool = false
var _last_shield_drawn: float = 0.0

var _warcry_timer: float = 0.0
var _warcry_duration: float = 6.0
var _whirlwind_timer: float = 0.0
var _whirlwind_pulse_timer: float = 0.0
var _whirlwind_hits_left: int = 0
var _whirlwind_dmg_mult: float = 1.0
var _whirlwind_radius: float = 52.0
var _whirlwind_angle: float = 0.0
var _last_warcry_drawn: bool = false
var _last_whirlwind_drawn: bool = false

var passives: PlayerPassives = PlayerPassives.new(self)
## Punto de mira forzado (tests o mando). INF = usar el ratón.
var aim_override: Vector2 = Vector2.INF
var _last_buffed_drawn: bool = false
var _stealth_timer: float = 0.0
var _forced_time: float = 0.0
var _forced_duration: float = 0.2
var _forced_from: Vector2 = Vector2.ZERO
var _forced_to: Vector2 = Vector2.ZERO
var _forced_arc: float = 0.0
var _forced_on_arrive: Callable = Callable()


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	_ensure_nodes()
	_load_animations()
	_refresh_equipped_weapons()
	_sync_skill_durations()

	if not EventBus.equipment_changed.is_connected(_on_equipment_changed):
		EventBus.equipment_changed.connect(_on_equipment_changed)
	if not EventBus.skill_slots_changed.is_connected(_on_skill_slots_changed):
		EventBus.skill_slots_changed.connect(_on_skill_slots_changed)
	EventBus.zone_changed.connect(_on_zone_changed)
	add_child(ArcaneOrbs.new())


func _exit_tree() -> void:
	if EventBus.equipment_changed.is_connected(_on_equipment_changed):
		EventBus.equipment_changed.disconnect(_on_equipment_changed)
	if EventBus.skill_slots_changed.is_connected(_on_skill_slots_changed):
		EventBus.skill_slots_changed.disconnect(_on_skill_slots_changed)


func _on_zone_changed(_zone_id: String, _zone_name: String) -> void:
	_cancel_force_move()


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)
	if _off_hand_sprite == null:
		_off_hand_sprite = Sprite2D.new()
		_off_hand_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_off_hand_sprite.z_index = 0
		_off_hand_sprite.visible = false
		add_child(_off_hand_sprite)
	if _main_hand_sprite == null:
		_main_hand_sprite = Sprite2D.new()
		_main_hand_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_main_hand_sprite.z_index = 1
		_main_hand_sprite.visible = false
		add_child(_main_hand_sprite)
	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 6.0
		_collision.shape = shape
		_collision.position = Vector2(0.0, -2.0)
		add_child(_collision)


func _load_animations() -> void:
	_anim_frames.clear()
	var names: Array[String] = ["idle", "walk", "attack", "dash", "cast"]
	for anim_name: String in names:
		var list: Array[Texture2D] = []
		var raw: Array = PixelArtFactory.get_animation_frames("adventurer", anim_name)
		for f: Variant in raw:
			if f is Texture2D:
				list.append(f as Texture2D)
		_anim_frames[anim_name] = list

	var idle_list: Array[Texture2D] = _get_anim_list("idle")
	if idle_list.is_empty():
		var fallback: Texture2D = PixelArtFactory.get_sprite("warrior")
		if fallback != null:
			idle_list.append(fallback)
			_anim_frames["idle"] = idle_list

	_has_texture = not idle_list.is_empty()
	if _sprite != null and _has_texture:
		var tex: Texture2D = idle_list[0]
		_sprite.texture = tex
		_sprite.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)
	queue_redraw()


func _get_anim_list(anim_name: String) -> Array[Texture2D]:
	var list: Array[Texture2D] = []
	if _anim_frames.has(anim_name):
		var raw: Variant = _anim_frames[anim_name]
		if raw is Array:
			for f: Variant in (raw as Array):
				if f is Texture2D:
					list.append(f as Texture2D)
	return list


func _on_equipment_changed() -> void:
	_refresh_equipped_weapons()
	_sync_skill_durations()


func _on_skill_slots_changed() -> void:
	_sync_skill_durations()
	for i: int in range(5):
		EventBus.skill_cooldown_updated.emit(i, _cooldowns[i], _durations[i])


func _refresh_equipped_weapons() -> void:
	if _main_hand_sprite == null or _off_hand_sprite == null:
		return

	var main_item: ItemInstance = GameState.equipment.get_item(GameEnums.EquipSlot.MAIN_HAND)
	var off_item: ItemInstance = GameState.equipment.get_item(GameEnums.EquipSlot.OFF_HAND)

	_is_two_hand = (
		main_item != null
		and main_item.base_data != null
		and main_item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND
	)

	var main_tex: Texture2D = null
	if main_item != null and main_item.base_data != null:
		main_tex = PixelArtFactory.get_item_icon(main_item.base_data.icon_id)
		_main_is_weapon = (
			main_item.base_data.category == GameEnums.ItemCategory.WEAPON
			and main_item.base_data.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
		)
	else:
		_main_is_weapon = true

	_has_main_tex = main_tex != null
	_main_hand_sprite.texture = main_tex
	_main_hand_sprite.visible = _has_main_tex
	var main_s: float = 1.10 if _is_two_hand else 0.85
	_main_hand_sprite.scale = Vector2(main_s, main_s)
	_main_hand_sprite.offset = Vector2(0.0, -3.0) if _main_is_weapon else Vector2.ZERO

	var off_tex: Texture2D = null
	if not _is_two_hand and off_item != null and off_item.base_data != null:
		off_tex = PixelArtFactory.get_item_icon(off_item.base_data.icon_id)
		_off_is_weapon = (
			off_item.base_data.category == GameEnums.ItemCategory.WEAPON
			and off_item.base_data.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
		)
	else:
		_off_is_weapon = false

	_has_off_tex = off_tex != null
	_off_hand_sprite.texture = off_tex
	_off_hand_sprite.visible = _has_off_tex
	var off_s: float = 0.82 if _off_is_weapon else 0.78
	_off_hand_sprite.scale = Vector2(off_s, off_s)
	_off_hand_sprite.offset = Vector2(0.0, -3.0) if _off_is_weapon else Vector2.ZERO


func _sync_skill_durations() -> void:
	_durations[0] = _effective_cooldown(BASE_ATTACK_CD, true)
	_durations[1] = _effective_cooldown(BASE_DASH_CD, false)
	for active_idx: int in range(3):
		var slot_idx: int = 2 + active_idx
		var skill_id: String = GameState.skill_tree.get_equipped_skill_id(active_idx)
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(skill_id) if skill_id != "" else null
		if node != null:
			_durations[slot_idx] = _effective_cooldown(node.cooldown, false)
		else:
			_durations[slot_idx] = 1.0


func _effective_cooldown(base_cd: float, is_attack_speed_scaled: bool = false) -> float:
	var stats: ComputedStats = GameState.computed_stats
	var cdr: float = stats.cooldown_reduction if stats != null else 0.0
	var cd: float = base_cd * (1.0 - clampf(cdr, 0.0, 0.5))
	if is_attack_speed_scaled:
		var atk_spd: float = stats.attack_speed if stats != null else 1.0
		if _warcry_timer > 0.0:
			atk_spd *= 1.25
		atk_spd *= passives.attack_speed_mult()
		cd = cd / maxf(0.5, atk_spd)
	return maxf(0.14, cd)


func get_phys_damage_mult() -> float:
	var mult: float = GameState.get_blood_fury_damage_mult()
	if _warcry_timer > 0.0:
		mult *= 1.35
	return mult


func _effective_mana_cost(base_cost: float) -> float:
	if base_cost <= 0.0:
		return 0.0
	var eff_rank: int = GameState.get_tag_rank("mana_efficiency")
	var mult: float = maxf(0.28, 1.0 - 0.18 * float(eff_rank))
	return base_cost * mult


func _trigger_action_anim(anim_name: String, duration: float, squash: Vector2) -> void:
	_action_anim_name = anim_name
	_action_anim_duration = maxf(0.08, duration)
	_action_anim_timer = _action_anim_duration
	_squash_scale = squash


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not _has_texture:
		var body_col: Color = Color(1.0, 0.35, 0.35, 1.0) if _flash_timer > 0.0 else Color("#5FA8FF")
		draw_rect(Rect2(Vector2(-5.0, -14.0), Vector2(10.0, 14.0)), body_col)

	if _warcry_timer > 0.0:
		var wc_pulse: float = 0.52 + 0.28 * sin(_anim_time * 7.5)
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.52))
		draw_circle(Vector2.ZERO, 13.5, Color(0.95, 0.34, 0.16, 0.16 * wc_pulse))
		draw_arc(Vector2.ZERO, 14.0 + sin(_anim_time * 6.0) * 1.2, 0.0, TAU, 24, Color(1.0, 0.65, 0.26, 0.65 * wc_pulse), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _whirlwind_timer > 0.0:
		draw_arc(Vector2(0.0, -6.0), _whirlwind_radius * 0.52, _whirlwind_angle, _whirlwind_angle + PI * 1.45, 20, Color(0.95, 0.38, 0.24, 0.55), 2.4)
		draw_arc(Vector2(0.0, -6.0), _whirlwind_radius * 0.42, _whirlwind_angle + PI, _whirlwind_angle + PI * 2.2, 16, Color(1.0, 0.85, 0.52, 0.48), 1.5)

	# Avisos de pasivas activas
	if passives.clearcast:
		for k: int in range(3):
			var ca: float = _anim_time * 3.0 + TAU * float(k) / 3.0
			draw_rect(Rect2(Vector2(cos(ca) * 9.0 - 1.0, sin(ca) * 3.0 - 24.0), Vector2(2.0, 2.0)), Color("#74C7FF"))
	for k: int in range(passives.frenzy_stacks):
		draw_rect(Rect2(Vector2(-9.0 + float(k) * 4.0, 5.0), Vector2(2.5, 2.5)), Color("#FF5A3C"))
	if passives.ambush_timer > 0.0:
		draw_arc(Vector2(0.0, 1.0), 9.0, _anim_time * 4.0, _anim_time * 4.0 + PI, 12, Color("#48E59B"), 1.4)

	if GameState.current_shield > 0.0:
		var pulse: float = 0.55 + 0.25 * sin(_anim_time * 5.0)
		draw_arc(Vector2(0.0, -7.0), 12.0, 0.0, TAU, 24, Color(1.0, 0.95, 0.68, pulse), 1.4)
		draw_circle(Vector2(0.0, -7.0), 11.5, Color(1.0, 0.96, 0.72, 0.12))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_lmb_held = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_lmb_held = false


func _is_ui_blocking() -> bool:
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("is_ui_blocking_attack"):
		return bool(wr.call("is_ui_blocking_attack"))
	return false


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if _is_ui_blocking():
		_lmb_held = false
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_lmb_held = true
				_try_cast_primary()
			else:
				_lmb_held = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_try_cast_active_slot(0)
		return

	if event.is_action_pressed("attack_primary"):
		_try_cast_primary()
	elif event.is_action_pressed("dash"):
		_try_cast_dash()
	elif event.is_action_pressed("attack_secondary"):
		_try_cast_active_slot(0)
	elif event.is_action_pressed("skill_special"):
		_try_cast_active_slot(1)
	elif event.is_action_pressed("skill_slot_3"):
		_try_cast_active_slot(2)
	elif event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("belt_1"):
		_use_belt(0)
	elif event.is_action_pressed("belt_2"):
		_use_belt(1)
	elif event.is_action_pressed("belt_3"):
		_use_belt(2)
	elif event.is_action_pressed("belt_4"):
		_use_belt(3)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_anim_time += delta
	_tick_cooldowns(delta)
	_tick_passive_regen(delta)
	passives.tick(delta)
	_stealth_timer = maxf(0.0, _stealth_timer - delta)

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _action_anim_timer > 0.0:
		_action_anim_timer = maxf(0.0, _action_anim_timer - delta)
	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
	if _warcry_timer > 0.0:
		_warcry_timer = maxf(0.0, _warcry_timer - delta)
	if _whirlwind_timer > 0.0:
		_tick_whirlwind(delta)

	_squash_scale = _squash_scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))

	var tint: Color = Color.WHITE
	if _flash_timer > 0.0:
		tint = Color(2.1, 0.45, 0.45, 1.0)
	elif _dash_timer > 0.0:
		tint = Color(0.88, 1.0, 1.0, 0.72)
	elif _warcry_timer > 0.0:
		tint = Color(1.16, 0.96, 0.88, 1.0)
	if _stealth_timer > 0.0:
		tint = Color(0.62, 0.70, 0.95, 0.38)

	var ui_blocked: bool = _is_ui_blocking()
	if ui_blocked:
		_lmb_held = false

	# Held primary attack (mouse button outside UI or J key)
	if not ui_blocked and (_lmb_held or Input.is_key_pressed(KEY_J)):
		_try_cast_primary()

	var input_vec: Vector2 = Vector2.ZERO if ui_blocked else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity = _dash_dir * DASH_SPEED
	else:
		var spd: float = GameState.computed_stats.move_speed if GameState.computed_stats != null else 110.0
		velocity = input_vec * spd * passives.move_speed_mult()
		if input_vec.length_squared() > 0.01:
			_facing = input_vec.normalized()

	if _forced_time > 0.0:
		velocity = Vector2.ZERO
		_tick_force_move(delta)
	else:
		move_and_slide()

	var is_moving: bool = input_vec.length_squared() > 0.01 and _dash_timer <= 0.0
	var aim_dir: Vector2 = _get_aim_dir()
	if absf(aim_dir.x) > 0.08:
		_facing_left = aim_dir.x < 0.0

	var bob: float = sin(_anim_time * 11.0) * 1.1 if is_moving else sin(_anim_time * 3.2) * 0.35
	bob -= _jump_height()
	_update_character_animation(is_moving, bob, tint)
	_update_weapon_visuals(bob, tint)

	var warcry_active: bool = _warcry_timer > 0.0
	var whirl_active: bool = _whirlwind_timer > 0.0
	var buffed: bool = passives.clearcast or passives.frenzy_stacks > 0 or passives.ambush_timer > 0.0
	if buffed or _last_buffed_drawn or GameState.current_shield > 0.0 or _last_shield_drawn > 0.0 or warcry_active or _last_warcry_drawn or whirl_active or _last_whirlwind_drawn or not _has_texture:
		_last_shield_drawn = GameState.current_shield
		_last_buffed_drawn = buffed
		_last_warcry_drawn = warcry_active
		_last_whirlwind_drawn = whirl_active
		queue_redraw()


func _update_character_animation(is_moving: bool, bob: float, tint: Color) -> void:
	if _sprite == null:
		return

	_sprite.modulate = tint
	_sprite.flip_h = _facing_left
	_sprite.scale = _squash_scale

	if not _has_texture:
		return

	var chosen_name: String = "idle"
	var frames: Array[Texture2D] = []
	var frame_idx: int = 0

	if _dash_timer > 0.0:
		chosen_name = "dash"
		frames = _get_anim_list(chosen_name)
		if not frames.is_empty():
			frame_idx = int(floor(_anim_time * 12.0)) % frames.size()
	elif _action_anim_timer > 0.0 and (_action_anim_name == "attack" or _action_anim_name == "cast"):
		chosen_name = _action_anim_name
		frames = _get_anim_list(chosen_name)
		if not frames.is_empty():
			var progress: float = clampf(1.0 - (_action_anim_timer / maxf(0.01, _action_anim_duration)), 0.0, 0.999)
			frame_idx = int(floor(progress * float(frames.size())))
	elif is_moving:
		chosen_name = "walk"
		frames = _get_anim_list(chosen_name)
		if not frames.is_empty():
			frame_idx = int(floor(_anim_time * 10.0)) % frames.size()
	else:
		chosen_name = "idle"
		frames = _get_anim_list(chosen_name)
		if not frames.is_empty():
			frame_idx = int(floor(_anim_time * 5.0)) % frames.size()

	if frames.is_empty():
		frames = _get_anim_list("idle")
		if not frames.is_empty():
			frame_idx = int(floor(_anim_time * 5.0)) % frames.size()

	if not frames.is_empty():
		var tex: Texture2D = frames[clampi(frame_idx, 0, frames.size() - 1)]
		_sprite.texture = tex
		var base_y: float = -float(tex.get_height()) * 0.5 + 2.0
		_sprite.position = Vector2(0.0, base_y + bob)


func _update_weapon_visuals(bob: float, tint: Color) -> void:
	var side: float = -1.0 if _facing_left else 1.0

	if _main_hand_sprite != null and _has_main_tex:
		_main_hand_sprite.modulate = tint
		_main_hand_sprite.flip_h = _facing_left
		var rest_x: float = side * (7.5 if _is_two_hand else 6.5)
		var rest_y: float = (-5.5 if _main_is_weapon else -7.0) + bob
		var main_pos: Vector2 = Vector2(rest_x, rest_y)
		var main_rot: float = side * (0.24 + sin(_anim_time * 3.0) * 0.05)

		if _whirlwind_timer > 0.0:
			var orbit_dir: Vector2 = Vector2(cos(_whirlwind_angle), sin(_whirlwind_angle))
			main_pos = Vector2(0.0, -6.0) + orbit_dir * 11.5
			main_rot = _whirlwind_angle + PI * 0.5
		elif _swing_timer > 0.0:
			var t: float = clampf(1.0 - (_swing_timer / maxf(0.01, _swing_duration)), 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 2.4)
			var arc_start: float = -1.20 * _swing_parity
			var arc_end: float = 1.45 * _swing_parity
			main_rot = side * lerpf(arc_start, arc_end, ease_t)
			var lunge: float = sin(t * PI) * (6.5 if _is_two_hand else 5.0)
			main_pos += _swing_aim_dir * lunge + Vector2(0.0, -1.5 * sin(t * PI))
		elif _action_anim_timer > 0.0 and _action_anim_name == "cast":
			var cast_t: float = clampf(1.0 - (_action_anim_timer / maxf(0.01, _action_anim_duration)), 0.0, 1.0)
			main_rot = side * (-0.52 + sin(cast_t * PI * 3.0) * 0.08)
			main_pos += Vector2(side * 1.5, -2.5 * sin(cast_t * PI))

		_main_hand_sprite.position = main_pos
		_main_hand_sprite.rotation = main_rot

	if _off_hand_sprite != null and _has_off_tex:
		_off_hand_sprite.modulate = tint
		_off_hand_sprite.flip_h = _facing_left
		var off_x: float = -side * 6.8
		var off_y: float = (-5.5 if _off_is_weapon else -6.5) + bob
		var off_rot: float = -side * (0.28 if _off_is_weapon else 0.06)
		if _swing_timer > 0.0 and _off_is_weapon:
			var ot: float = clampf(1.0 - (_swing_timer / maxf(0.01, _swing_duration)), 0.0, 1.0)
			off_rot -= side * sin(ot * PI) * 0.45
		_off_hand_sprite.position = Vector2(off_x, off_y)
		_off_hand_sprite.rotation = off_rot


func _tick_cooldowns(delta: float) -> void:
	for i: int in range(5):
		if _cooldowns[i] > 0.0:
			_cooldowns[i] = maxf(0.0, _cooldowns[i] - delta)
			EventBus.skill_cooldown_updated.emit(i, _cooldowns[i], _durations[i])


func _tick_passive_regen(delta: float) -> void:
	var stats: ComputedStats = GameState.computed_stats
	if stats == null:
		return
	var changed: bool = false
	if GameState.current_hp > 0.0 and GameState.current_hp < stats.max_hp:
		GameState.current_hp = minf(stats.max_hp, GameState.current_hp + stats.hp_regen * delta)
		changed = true
	if GameState.current_mana < stats.max_mana:
		GameState.current_mana = minf(stats.max_mana, GameState.current_mana + stats.mana_regen * delta)
		changed = true

	_vitals_emit_timer += delta
	if changed and _vitals_emit_timer >= 0.14:
		_vitals_emit_timer = 0.0
		EventBus.player_vitals_changed.emit(
			GameState.current_hp,
			stats.max_hp,
			GameState.current_mana,
			stats.max_mana,
			GameState.current_shield
		)


func get_aim_point() -> Vector2:
	return aim_override if aim_override.is_finite() else get_global_mouse_position()


func _get_aim_dir() -> Vector2:
	var mouse_pos: Vector2 = get_aim_point()
	var d: Vector2 = mouse_pos - (global_position + Vector2(0.0, -6.0))
	if d.length_squared() > 4.0:
		return d.normalized()
	return _facing


func _get_world_root() -> Node:
	return get_tree().get_first_node_in_group("world_root")


func spawn_projectile(
	origin: Vector2,
	dir: Vector2,
	speed: float,
	dmg: float,
	dmg_type: int,
	sprite_id: String,
	lifetime: float,
	piercing: bool,
	is_crit: bool,
	leech: float
) -> Projectile:
	var proj: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	if proj == null:
		return null
	var wr: Node = _get_world_root()
	var parent_layer: Node = get_parent()
	if wr != null and wr.has_method("get_effects_layer"):
		var fx: Variant = wr.call("get_effects_layer")
		if fx is Node:
			parent_layer = fx as Node
	if parent_layer == null:
		proj.queue_free()
		return null
	parent_layer.add_child(proj)
	proj.setup(origin, dir, speed, dmg, dmg_type, true, sprite_id, lifetime, piercing)
	proj.configure_player_bonus(is_crit, leech)
	if wr != null and wr.has_method("get_current_zone"):
		var z: Variant = wr.call("get_current_zone")
		if z is RefCounted:
			proj.world_zone = z as RefCounted
	return proj


func _compute_weapon_hit(
	stats: ComputedStats,
	dmg_type: int,
	bonus_crit: float = 0.0,
	scale_mult: float = 1.0
) -> Dictionary:
	var phys_mult: float = get_phys_damage_mult()
	var crit_p: float = clampf(stats.crit_chance + bonus_crit, 0.0, 0.95)
	var is_crit: bool = randf() < crit_p
	var base_dmg: float = randf_range(stats.min_damage, stats.max_damage)
	if dmg_type == GameEnums.DamageType.PHYSICAL:
		base_dmg *= phys_mult
	base_dmg += stats.white_damage * 0.22 + stats.dark_damage * 0.35 + stats.tech_damage * 0.30
	base_dmg *= scale_mult
	if is_crit:
		base_dmg *= stats.crit_multiplier
	return {"damage": base_dmg, "is_crit": is_crit}


func _pick_weapon_projectile_sprite(w_dmg_type: int, icon_id: String) -> String:
	if icon_id.find("shuriken") >= 0:
		return "proj_shuriken"
	match w_dmg_type:
		GameEnums.DamageType.WHITE_MAGIC:
			if icon_id.find("hammer") >= 0 or icon_id.find("mace") >= 0 or icon_id.find("holy") >= 0:
				return "proj_holy"
			return "proj_arcane"
		GameEnums.DamageType.DARK_MAGIC:
			return "proj_void"
		GameEnums.DamageType.BIZARRE_TECH:
			return "proj_tech"
		_:
			return "proj_arcane"


func _dist_point_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var len_sq: float = ab.length_squared()
	if len_sq <= 0.0001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	var closest: Vector2 = a + ab * t
	return p.distance_to(closest)


# Slot 0: Ataque de Arma (LMB / J) — Soporta los 7 estilos de arma
func _try_cast_primary() -> void:
	if _cooldowns[0] > 0.0:
		return

	var cd: float = _effective_cooldown(BASE_ATTACK_CD, true)
	_durations[0] = cd
	_cooldowns[0] = cd
	EventBus.skill_cooldown_updated.emit(0, cd, cd)

	var aim: Vector2 = _get_aim_dir()
	_facing = aim
	_swing_aim_dir = aim
	_swing_duration = clampf(cd * 0.72, 0.16, 0.26)
	_swing_timer = _swing_duration
	_swing_parity = -_swing_parity

	var w_summary: Dictionary = GameState.equipment.get_weapon_summary()
	var w_dmg_type: int = int(w_summary.get("damage_type", GameEnums.DamageType.PHYSICAL))
	var attack_style: int = int(w_summary.get("attack_style", GameEnums.WeaponAttackStyle.SWING))
	var main_item: ItemInstance = GameState.equipment.get_item(GameEnums.EquipSlot.MAIN_HAND)
	var w_icon_id: String = str(w_summary.get("icon_id", ""))
	if w_icon_id == "" and main_item != null and main_item.base_data != null:
		w_icon_id = main_item.base_data.icon_id

	var effect_col: Color = Color("#F4F8FF") if w_dmg_type == GameEnums.DamageType.PHYSICAL else GameEnums.damage_type_color(w_dmg_type)
	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	var wr: Node = _get_world_root()
	var stats: ComputedStats = GameState.computed_stats
	if stats == null:
		return

	match attack_style:
		GameEnums.WeaponAttackStyle.THRUST:
			_trigger_action_anim("attack", clampf(cd * 0.72, 0.16, 0.24), Vector2(1.24, 0.84))
			SoundManager.play_sfx("thrust", 0.08, -6.5)
			var thrust_len: float = 64.0
			var end_pt: Vector2 = origin + aim * thrust_len
			if wr != null and wr.has_method("spawn_beam_effect"):
				wr.call("spawn_beam_effect", origin + aim * 4.0, end_pt, effect_col)
			elif wr != null and wr.has_method("spawn_slash_arc"):
				wr.call("spawn_slash_arc", origin + aim * 18.0, aim, 20.0, effect_col)
			var t_hit: bool = false
			var t_crit: bool = false
			var t_first: Node2D = null
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var enemy: Node2D = node as Node2D
				if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
					continue
				var e_pos: Vector2 = enemy.global_position + Vector2(0.0, -6.0)
				var e_rad: float = 12.0 if enemy.is_in_group("boss") else 7.0
				if _dist_point_to_segment(e_pos, origin, end_pt) <= 9.0 + e_rad:
					var hit_t: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.12, 1.08)
					var dmg_t: float = float(hit_t["damage"])
					var crit_t: bool = bool(hit_t["is_crit"])
					var dealt_t: float = float(enemy.call("take_damage", dmg_t, w_dmg_type, crit_t))
					t_hit = true
					if crit_t:
						t_crit = true
					if t_first == null:
						t_first = enemy
					if dealt_t > 0.0 and stats.life_leech > 0.0:
						apply_leech(dealt_t * stats.life_leech)
			if t_hit:
				if wr != null and wr.has_method("add_shake"):
					wr.call("add_shake", 2.6 if t_crit else 1.4)
				if t_first != null and stats.tech_proc_chance > 0.0 and randf() < stats.tech_proc_chance:
					trigger_chain_lightning(t_first, maxf(6.0, stats.tech_damage * 0.9 + 5.0), 2 + GameState.get_tag_rank("chain_mastery"))

		GameEnums.WeaponAttackStyle.PROJECTILE:
			_trigger_action_anim("attack", clampf(cd * 0.72, 0.16, 0.24), Vector2(1.08, 0.94))
			var p_spr: String = _pick_weapon_projectile_sprite(w_dmg_type, w_icon_id)
			var is_shuriken: bool = (p_spr == "proj_shuriken")
			SoundManager.play_sfx("shuriken" if is_shuriken else "shoot", 0.08, -7.0)
			var hit_p: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 1.0)
			spawn_projectile(
				origin + aim * 9.0,
				aim,
				260.0 if is_shuriken else 245.0,
				float(hit_p["damage"]),
				w_dmg_type,
				p_spr,
				0.95,
				false,
				bool(hit_p["is_crit"]),
				stats.life_leech
			)
			if wr != null and wr.has_method("spawn_burst"):
				wr.call("spawn_burst", origin + aim * 8.0, effect_col, 9.0)

		GameEnums.WeaponAttackStyle.BURST_SHOT:
			_trigger_action_anim("attack", clampf(cd * 0.78, 0.18, 0.26), Vector2(0.86, 1.14))
			SoundManager.play_sfx("shotgun", 0.06, -6.5)
			var base_ang: float = aim.angle()
			var pellet_count: int = 5
			var half_spread: float = deg_to_rad(38.0) * 0.5
			var b_spr: String = "proj_magma" if w_dmg_type == GameEnums.DamageType.PHYSICAL else _pick_weapon_projectile_sprite(w_dmg_type, w_icon_id)
			for i: int in range(pellet_count):
				var frac: float = float(i) / float(pellet_count - 1)
				var ang: float = base_ang + lerpf(-half_spread, half_spread, frac)
				var p_dir: Vector2 = Vector2(cos(ang), sin(ang))
				var hit_b: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 0.42)
				spawn_projectile(
					origin + p_dir * 8.0,
					p_dir,
					235.0,
					float(hit_b["damage"]),
					w_dmg_type,
					b_spr,
					0.48,
					false,
					bool(hit_b["is_crit"]),
					stats.life_leech
				)
			if wr != null and wr.has_method("spawn_burst"):
				wr.call("spawn_burst", origin + aim * 10.0, effect_col, 15.0)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 2.2)

		GameEnums.WeaponAttackStyle.BEAM:
			_trigger_action_anim("cast", clampf(cd * 0.78, 0.18, 0.26), Vector2(0.92, 1.12))
			SoundManager.play_sfx("beam", 0.06, -6.5)
			var beam_len: float = 190.0
			var beam_half_w: float = 7.0
			var beam_end: Vector2 = origin + aim * beam_len
			var beam_col: Color = Color("#74C7FF") if w_dmg_type == GameEnums.DamageType.PHYSICAL else GameEnums.damage_type_color(w_dmg_type)
			if wr != null and wr.has_method("spawn_beam_effect"):
				wr.call("spawn_beam_effect", origin + aim * 6.0, beam_end, beam_col)
			var bm_first: Node2D = null
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var enemy: Node2D = node as Node2D
				if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
					continue
				var e_pos: Vector2 = enemy.global_position + Vector2(0.0, -6.0)
				var e_rad: float = 12.0 if enemy.is_in_group("boss") else 6.0
				if _dist_point_to_segment(e_pos, origin, beam_end) <= beam_half_w + e_rad:
					var hit_bm: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 1.05)
					var dealt_bm: float = float(enemy.call("take_damage", float(hit_bm["damage"]), w_dmg_type, bool(hit_bm["is_crit"])))
					if bm_first == null:
						bm_first = enemy
					if dealt_bm > 0.0 and stats.life_leech > 0.0:
						apply_leech(dealt_bm * stats.life_leech)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 1.8)
			if bm_first != null and stats.tech_proc_chance > 0.0 and randf() < stats.tech_proc_chance:
				trigger_chain_lightning(bm_first, maxf(6.0, stats.tech_damage * 0.9 + 5.0), 2 + GameState.get_tag_rank("chain_mastery"))

		GameEnums.WeaponAttackStyle.BOOMERANG:
			_trigger_action_anim("attack", clampf(cd * 0.72, 0.16, 0.24), Vector2(1.12, 0.90))
			SoundManager.play_sfx("boomerang", 0.06, -6.5)
			var hit_br: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 0.85)
			var b_proj: Projectile = spawn_projectile(
				origin + aim * 9.0,
				aim,
				218.0,
				float(hit_br["damage"]),
				w_dmg_type,
				"proj_boomerang",
				2.0,
				true,
				bool(hit_br["is_crit"]),
				stats.life_leech
			)
			if b_proj != null:
				b_proj.configure_boomerang(self, 0.36)

		GameEnums.WeaponAttackStyle.NOVA_SLAM:
			_trigger_action_anim("attack", clampf(cd * 0.80, 0.18, 0.28), Vector2(1.26, 0.78))
			SoundManager.play_sfx("slam", 0.06, -5.5)
			var slam_r: float = 56.0
			if wr != null and wr.has_method("spawn_burst"):
				wr.call("spawn_burst", origin, effect_col, slam_r)
				wr.call("spawn_burst", origin, Color("#FFD966"), slam_r * 0.62)
			var s_first: Node2D = null
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var enemy: Node2D = node as Node2D
				if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
					continue
				var offset: Vector2 = enemy.global_position - global_position
				var dist: float = offset.length()
				var hit_r: float = slam_r + (12.0 if enemy.is_in_group("boss") else 6.0)
				if dist <= hit_r:
					var push_dir: Vector2 = offset / dist if dist > 0.001 else aim
					if enemy.has_method("apply_knockback"):
						enemy.call("apply_knockback", push_dir * 190.0)
					var hit_ns: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 1.15)
					var dealt_ns: float = float(enemy.call("take_damage", float(hit_ns["damage"]), w_dmg_type, bool(hit_ns["is_crit"])))
					if s_first == null:
						s_first = enemy
					if dealt_ns > 0.0 and stats.life_leech > 0.0:
						apply_leech(dealt_ns * stats.life_leech)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 3.4)
			if s_first != null and stats.tech_proc_chance > 0.0 and randf() < stats.tech_proc_chance:
				trigger_chain_lightning(s_first, maxf(6.0, stats.tech_damage * 0.9 + 5.0), 2 + GameState.get_tag_rank("chain_mastery"))

		_:
			# SWING clásico
			_trigger_action_anim("attack", clampf(cd * 0.78, 0.18, 0.28), Vector2(1.16, 0.88))
			SoundManager.play_sfx("swing", 0.08, -7.0)
			var range_px: float = BASE_ATTACK_RANGE + (8.0 if _is_two_hand else 0.0)
			if wr != null and wr.has_method("spawn_slash_arc"):
				wr.call("spawn_slash_arc", origin, aim, range_px * 0.85, effect_col)
			var any_hit: bool = false
			var any_crit: bool = false
			var first_struck: Node2D = null
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var enemy: Node2D = node as Node2D
				if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
					continue
				var offset: Vector2 = enemy.global_position - global_position
				var dist: float = offset.length()
				var hit_radius: float = range_px + (12.0 if enemy.is_in_group("boss") else 6.0)
				if dist > hit_radius:
					continue
				var dot_val: float = offset.normalized().dot(aim) if dist > 0.001 else 1.0
				if dot_val < 0.12 and dist > 20.0:
					continue
				var hit_s: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 1.0)
				var base_dmg: float = float(hit_s["damage"])
				var is_crit: bool = bool(hit_s["is_crit"])
				var dealt: float = float(enemy.call("take_damage", base_dmg, w_dmg_type, is_crit))
				any_hit = true
				if is_crit:
					any_crit = true
				if first_struck == null:
					first_struck = enemy
				if dealt > 0.0 and stats.life_leech > 0.0:
					apply_leech(dealt * stats.life_leech)
			if any_hit:
				if wr != null and wr.has_method("add_shake"):
					wr.call("add_shake", 2.4 if any_crit else 1.1)
				if first_struck != null and stats.tech_proc_chance > 0.0 and randf() < stats.tech_proc_chance:
					var extra_jumps: int = GameState.get_tag_rank("chain_mastery")
					trigger_chain_lightning(first_struck, maxf(6.0, stats.tech_damage * 0.9 + 5.0), 2 + extra_jumps)


# Slot 1: Impulso Cinético (Shift / Space)
func _try_cast_dash() -> void:
	if _cooldowns[1] > 0.0 or _forced_time > 0.0:
		return

	var cd: float = _effective_cooldown(BASE_DASH_CD, false)
	_durations[1] = cd
	_cooldowns[1] = cd
	EventBus.skill_cooldown_updated.emit(1, cd, cd)

	var start_pos: Vector2 = global_position + Vector2(0.0, -6.0)
	var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dash_dir = move_vec.normalized() if move_vec.length_squared() > 0.01 else _get_aim_dir()
	_facing = _dash_dir
	_dash_timer = DASH_DURATION
	_invuln_timer = maxf(_invuln_timer, DASH_INVULN)
	_squash_scale = Vector2(1.24, 0.80)
	SoundManager.play_sfx("dash", 0.08, -7.5)

	var stats: ComputedStats = GameState.computed_stats
	var white_attr: float = float(stats.attributes.white_magic) if stats != null else 5.0
	GameState.add_shield(10.0 + white_attr * 2.2)

	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", start_pos, Color("#FFF3A8"), 18.0)

	# Sinergia capstone Ninja: Emboscada Letal libera un tajo sombrío al hacer Dash
	var ambush_rank: int = GameState.get_tag_rank("shadow_ambush")
	if ambush_rank > 0:
		var ambush_r: float = 48.0
		var ambush_dmg: float = 14.0
		if stats != null:
			ambush_dmg = (14.0 + stats.dark_damage * 1.15 + stats.physical_damage * 0.60 * get_phys_damage_mult()) * (1.0 + 0.30 * float(ambush_rank - 1))
		if wr != null and wr.has_method("spawn_slash_arc"):
			wr.call("spawn_slash_arc", start_pos, _dash_dir, ambush_r * 0.72, Color("#B46BFF"))
			wr.call("spawn_slash_arc", start_pos, -_dash_dir, ambush_r * 0.68, Color("#48E59B"))
		if wr != null and wr.has_method("spawn_burst"):
			wr.call("spawn_burst", start_pos, Color("#B46BFF"), ambush_r * 0.75)
		SoundManager.play_sfx("swing", 0.12, -9.0)
		for enemy_node: Node in get_tree().get_nodes_in_group("enemies"):
			var enemy: Node2D = enemy_node as Node2D
			if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
				continue
			if enemy.global_position.distance_to(global_position) <= ambush_r + (10.0 if enemy.is_in_group("boss") else 4.0):
				var is_crit: bool = stats != null and randf() < stats.crit_chance
				var final_a_dmg: float = ambush_dmg * (stats.crit_multiplier if is_crit and stats != null else 1.0)
				var dealt_a: float = float(enemy.call("take_damage", final_a_dmg, GameEnums.DamageType.DARK_MAGIC, is_crit))
				if dealt_a > 0.0 and stats != null and stats.life_leech > 0.0:
					apply_leech(dealt_a * stats.life_leech)


# Slots 2, 3, 4: Equipped Active Skills 0, 1, 2 (RMB/K, Q, R)
func _try_cast_active_slot(active_idx: int) -> void:
	var slot_idx: int = 2 + active_idx
	if active_idx < 0 or active_idx >= 3:
		return

	var skill_id: String = GameState.skill_tree.get_equipped_skill_id(active_idx)
	if skill_id == "":
		EventBus.toast_message.emit("Asigna una habilidad en [T] Árboles", Color("#FFD966"))
		return

	if _cooldowns[slot_idx] > 0.0:
		return

	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(skill_id)
	if node == null or not node.is_active:
		EventBus.toast_message.emit("Asigna una habilidad en [T] Árboles", Color("#FFD966"))
		return

	var stats: ComputedStats = GameState.computed_stats
	if stats == null or _forced_time > 0.0:
		return
	var paid: Dictionary = passives.pay_cost(_effective_mana_cost(node.mana_cost))
	if not bool(paid["ok"]):
		EventBus.toast_message.emit("Maná insuficiente", Color("#63B3FF"))
		return

	var ctx := SkillContext.new()
	ctx.player = self
	ctx.world = _get_world_root()
	ctx.node = node
	ctx.stats = stats
	ctx.rank = maxi(1, GameState.get_skill_rank(skill_id))
	ctx.power = float(paid["power"])
	ctx.scale = (1.0 + float(ctx.rank - 1) * 0.25) * ctx.power
	ctx.origin = global_position + Vector2(0.0, -6.0)
	ctx.aim = _get_aim_dir()
	ctx.cursor = get_aim_point()

	if not SkillCaster.cast(ctx):
		passives.refund(paid)
		EventBus.toast_message.emit("Sin objetivo al alcance", Color("#FFD966"))
		return

	_facing = ctx.aim
	if skill_id != "orc_whirlwind":
		_trigger_action_anim("cast", 0.26, Vector2(0.90, 1.16))
	var cd: float = _effective_cooldown(node.cooldown, false)
	_durations[slot_idx] = cd
	_cooldowns[slot_idx] = 0.0 if ctx.refresh_cooldown else cd
	EventBus.skill_cooldown_updated.emit(slot_idx, _cooldowns[slot_idx], cd)


# --- API para handlers de habilidades (src/entities/skills) ---------------------

func is_stealthed() -> bool:
	return _stealth_timer > 0.0


## Sigilo: los enemigos comunes pierden de vista al jugador y no recibe daño.
func enter_stealth(duration: float) -> void:
	_stealth_timer = duration


func break_stealth() -> void:
	_stealth_timer = 0.0


## Desplazamiento forzado (saltos y embestidas). El destino debe venir de last_walkable_*.
func force_move(target: Vector2, duration: float, arc_height: float, on_arrive: Callable) -> void:
	_dash_timer = 0.0
	_forced_from = global_position
	_forced_to = target
	_forced_duration = maxf(0.05, duration)
	_forced_time = _forced_duration
	_forced_arc = arc_height
	_forced_on_arrive = on_arrive
	_invuln_timer = maxf(_invuln_timer, _forced_duration + 0.10)


func _cancel_force_move() -> void:
	_forced_time = 0.0
	_forced_on_arrive = Callable()


func _tick_force_move(delta: float) -> void:
	_forced_time = maxf(0.0, _forced_time - delta)
	global_position = _forced_from.lerp(_forced_to, 1.0 - _forced_time / _forced_duration)
	if _forced_time <= 0.0 and _forced_on_arrive.is_valid():
		var cb: Callable = _forced_on_arrive
		_forced_on_arrive = Callable()
		cb.call()


func _jump_height() -> float:
	if _forced_time <= 0.0:
		return 0.0
	return sin((_forced_time / _forced_duration) * PI) * _forced_arc


## Último punto transitable en línea recta hacia target.
## body_clearance deja margen para el cuerpo del jugador (saltos y embestidas).
func last_walkable_towards(target: Vector2, body_clearance: bool) -> Vector2:
	return _march(global_position, target, 7.0 if body_clearance else 0.0)


func last_walkable_between(from: Vector2, target: Vector2) -> Vector2:
	return _march(from, target, 0.0)


func _march(from: Vector2, target: Vector2, margin: float) -> Vector2:
	var wr: Node = _get_world_root()
	var zone: ZoneData = wr.call("get_current_zone") as ZoneData if wr != null else null
	if zone == null:
		return target
	var best: Vector2 = from
	var steps: int = maxi(1, int(ceil(from.distance_to(target) / 4.0)))
	for i: int in range(1, steps + 1):
		var p: Vector2 = from.lerp(target, float(i) / float(steps))
		var here: Vector2i = zone.world_to_tile(p)
		if not zone.is_walkable(here.x, here.y):
			break
		var free: bool = true
		if margin > 0.0:
			for off: Vector2 in [Vector2(margin, -2.0), Vector2(-margin, -2.0), Vector2(0.0, margin - 2.0), Vector2(0.0, -margin - 2.0)]:
				var t: Vector2i = zone.world_to_tile(p + off)
				free = free and zone.is_walkable(t.x, t.y)
		if free:
			best = p
	return best


func fx_burst(pos: Vector2, color: Color, radius: float) -> void:
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", pos, color, radius)


func fx_beam(from: Vector2, to: Vector2, color: Color) -> void:
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_beam_effect"):
		wr.call("spawn_beam_effect", from, to, color)


func fx_lightning(points: Array[Vector2]) -> void:
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_chain_lightning"):
		wr.call("spawn_chain_lightning", points)


# --- Torbellino y Grito de Guerra (estados que viven en el jugador) -------------

func start_whirlwind(radius: float, dmg_mult: float) -> void:
	_whirlwind_timer = 0.96
	_whirlwind_hits_left = 4
	_whirlwind_pulse_timer = 0.0
	_whirlwind_dmg_mult = dmg_mult
	_whirlwind_radius = radius
	_trigger_action_anim("attack", 0.96, Vector2(1.16, 0.90))


func start_warcry() -> void:
	_warcry_timer = _warcry_duration


func _tick_whirlwind(delta: float) -> void:
	_whirlwind_timer = maxf(0.0, _whirlwind_timer - delta)
	_whirlwind_angle += delta * 22.0
	_whirlwind_pulse_timer -= delta
	if _whirlwind_pulse_timer <= 0.0 and _whirlwind_hits_left > 0:
		_whirlwind_pulse_timer = 0.24
		_whirlwind_hits_left -= 1
		_do_whirlwind_pulse()


func _do_whirlwind_pulse() -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	var wr: Node = _get_world_root()
	var d1: Vector2 = Vector2(cos(_whirlwind_angle), sin(_whirlwind_angle))
	if wr != null and wr.has_method("spawn_slash_arc"):
		wr.call("spawn_slash_arc", origin, d1, _whirlwind_radius * 0.85, Color("#E85A3C"))
		wr.call("spawn_slash_arc", origin, -d1, _whirlwind_radius * 0.78, Color("#FFB347"))
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", origin, Color("#E85A3C"), _whirlwind_radius * 0.72)
	if _whirlwind_hits_left < 3:
		SoundManager.play_sfx("swing", 0.14, -9.5)

	var stats: ComputedStats = GameState.computed_stats
	var phys_mult: float = get_phys_damage_mult()
	var base_dmg: float = 16.0
	if stats != null:
		base_dmg = (12.0 + stats.physical_damage * 0.92 + stats.min_damage * 0.35) * _whirlwind_dmg_mult * phys_mult

	var hit_any: bool = false
	for enemy_node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = enemy_node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		var dist: float = offset.length()
		if dist <= _whirlwind_radius + (12.0 if enemy.is_in_group("boss") else 6.0):
			var push_dir: Vector2 = offset / dist if dist > 0.001 else d1
			if enemy.has_method("apply_knockback"):
				enemy.call("apply_knockback", push_dir * 82.0)
			var is_crit: bool = stats != null and randf() < stats.crit_chance
			var dmg: float = base_dmg * (stats.crit_multiplier if is_crit and stats != null else 1.0)
			var dealt: float = float(enemy.call("take_damage", dmg, GameEnums.DamageType.PHYSICAL, is_crit))
			hit_any = true
			if dealt > 0.0 and stats != null and stats.life_leech > 0.0:
				apply_leech(dealt * stats.life_leech)

	if hit_any and wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 1.7)


func trigger_chain_lightning(origin_target: Node2D, dmg: float, max_jumps: int) -> void:
	if origin_target == null or not is_instance_valid(origin_target):
		return
	var wr: Node = _get_world_root()
	var points: Array[Vector2] = [global_position + Vector2(0.0, -8.0), origin_target.global_position + Vector2(0.0, -8.0)]
	var visited: Dictionary = {}
	visited[origin_target.get_instance_id()] = true
	var cur_pos: Vector2 = origin_target.global_position

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for _jump: int in range(max_jumps):
		var best: Node2D = null
		var best_dist: float = 86.0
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
		points.append(best.global_position + Vector2(0.0, -8.0))
		cur_pos = best.global_position
		best.call("take_damage", dmg, GameEnums.DamageType.BIZARRE_TECH, false)

	if wr != null and wr.has_method("spawn_chain_lightning"):
		wr.call("spawn_chain_lightning", points)


func apply_leech(heal_amount: float) -> void:
	var stats: ComputedStats = GameState.computed_stats
	if stats == null or heal_amount <= 0.0:
		return
	if GameState.current_hp >= stats.max_hp:
		return
	GameState.current_hp = minf(stats.max_hp, GameState.current_hp + heal_amount)
	EventBus.player_vitals_changed.emit(
		GameState.current_hp,
		stats.max_hp,
		GameState.current_mana,
		stats.max_mana,
		GameState.current_shield
	)


func _use_belt(belt_idx: int) -> void:
	var prev_hp: float = GameState.current_hp
	var prev_mana: float = GameState.current_mana
	if GameState.use_belt_slot(belt_idx):
		var hp_gain: int = int(round(GameState.current_hp - prev_hp))
		var mp_gain: int = int(round(GameState.current_mana - prev_mana))
		if hp_gain > 0:
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "+%d Vida" % hp_gain, Color("#7CFF9E"))
		elif mp_gain > 0:
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "+%d Maná" % mp_gain, Color("#63B3FF"))


func _try_interact() -> void:
	var best_inter: Node2D = null
	var best_inter_dist: float = INTERACT_RANGE
	for node: Node in get_tree().get_nodes_in_group("interactables"):
		var inter: Node2D = node as Node2D
		if inter == null or not is_instance_valid(inter):
			continue
		if "kind" in inter and "opened" in inter:
			if int(inter.get("kind")) == WorldInteractable.Kind.CHEST and bool(inter.get("opened")):
				continue
		var d: float = global_position.distance_to(inter.global_position)
		if d <= best_inter_dist:
			best_inter_dist = d
			best_inter = inter

	var best_drop: Node2D = null
	var best_drop_dist: float = INTERACT_RANGE
	for node: Node in get_tree().get_nodes_in_group("loot_drops"):
		var drop: Node2D = node as Node2D
		if drop == null or not is_instance_valid(drop):
			continue
		var d2: float = global_position.distance_to(drop.global_position)
		if d2 <= best_drop_dist:
			best_drop_dist = d2
			best_drop = drop

	if best_inter != null and (best_drop == null or best_inter_dist <= best_drop_dist):
		best_inter.call("activate", self)
	elif best_drop != null:
		best_drop.call("try_pickup")


func receive_damage(raw_amount: float, damage_type: int) -> void:
	if _invuln_timer > 0.0 or _respawning or is_stealthed():
		return
	if passives.try_dodge():
		_invuln_timer = 0.18
		_cooldowns[1] = 0.0
		EventBus.skill_cooldown_updated.emit(1, 0.0, _durations[1])
		EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "¡Esquiva!", Color("#48E59B"))
		return
	_invuln_timer = 0.18
	_flash_timer = 0.14
	_squash_scale = Vector2(1.18, 0.84)
	var shield_before: float = GameState.current_shield
	var taken: float = GameState.damage_player(raw_amount * passives.incoming_mult(), damage_type)
	if taken <= 0.0:
		return
	passives.after_damaged(shield_before)
	SoundManager.play_sfx("player_hurt", 0.08, -6.0)

	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_floating_text"):
		wr.call("spawn_floating_text", global_position + Vector2(0.0, -18.0), "-%d" % int(round(taken)), Color("#FF5E5E"), false)
	else:
		EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "-%d" % int(round(taken)), Color("#FF5E5E"))
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 2.4)

	if GameState.current_hp <= 0.0 and passives.try_last_stand():
		_invuln_timer = 1.5
	elif GameState.current_hp <= 0.0:
		_respawning = true
		GameState.full_heal()
		_invuln_timer = 1.0
		EventBus.toast_message.emit("¡Caíste! Resurgiste en Petrichor", Color("#FF8C42"))
		EventBus.zone_transition_requested.emit("hub", "default")
		_respawning = false
