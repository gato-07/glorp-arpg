class_name Player
extends CharacterBody2D

const INTERACT_RANGE: float = 42.0
const DASH_SPEED: float = 340.0
const DASH_DURATION: float = 0.18
const DASH_INVULN: float = 0.28
const BASE_ATTACK_RANGE: float = 44.0
const BASE_DASH_CD: float = 1.8
## El golpe cae en HeroMotion.STRIKE_AT de la animación y nunca más tarde de esto tras pulsar.
const MAX_WINDUP: float = 0.16
const MIN_SWING: float = 0.20
## Parte del intervalo entre ataques que ocupa el gesto; el resto es recuperación en guardia.
const SWING_SHARE: float = 0.70
## Una pulsación durante la recuperación se guarda este tiempo.
const ATTACK_BUFFER: float = 0.22
## Empuje de un golpe a un ataque por segundo; un arma rápida empuja menos.
const PUSH_AT_ONE: float = 165.0
## Empuje que ya aplica Enemy.take_damage por su cuenta.
const HIT_PUSH: float = 82.0
const STEP_SPEED: float = 92.0
const PUSH_BRAKE: float = 780.0
const DEATH_TIME: float = 1.25
const COOP_DOWN_TIME: float = 6.0
const HURT_TIME: float = 0.22
const MAIN: int = GameEnums.EquipSlot.MAIN_HAND
const OFF: int = GameEnums.EquipSlot.OFF_HAND
## Casilla del HUD que lleva la espera del arma 2 (la 0 es la del arma 1; las demás, de _cooldowns).
const OFF_WAIT_SLOT: int = FIRST_SKILL + SkillTreeState.ACTIVE_SLOT_COUNT
const FIRST_SKILL: int = 2
## Con alguna habilidad en Mayús+tecla, el Impulso de Mayús espera esto por si llega la combinación.
const SHIFT_WAIT: float = 0.15

var _sprite: Sprite2D = null
var _main_hand_sprite: Sprite2D = null
var _off_hand_sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _has_texture: bool = false
var _anim_frames: Dictionary = {}

## 0 arma 1, 1 Impulso y, desde FIRST_SKILL, los doce huecos de habilidad.
var _cooldowns: Array[float] = filled(OFF_WAIT_SLOT, 0.0)
var _durations: Array[float] = filled(OFF_WAIT_SLOT, 1.0)
var _dash_hold: float = 0.0
## La espera sigue a la habilidad al reordenar ranuras: id por ranura y esperas de las desequipadas.
var _slot_skill_ids: Array[String] = ["", "", "", "", "", "", "", "", "", "", "", ""]
var _parked_cooldowns: Dictionary = {}
var _invuln_timer: float = 0.0
var _dash_timer: float = 0.0
var _mire_mult: float = 1.0
var _mire_until: int = 0
var _dash_dir: Vector2 = Vector2.RIGHT
var _flash_timer: float = 0.0
var _anim_time: float = 0.0
var _idle_time: float = 0.0
var _walk_phase: float = 0.0
var _last_step: int = 0
var _hurt_timer: float = 0.0
var _death_timer: float = 0.0
var _echo_timer: float = 0.0
var _recoil: Vector2 = Vector2.ZERO
var _shown_anim: String = "idle"
var _seated: bool = false
var _eating: bool = false
var _seat_left: bool = false
var _seat_from: Vector2 = Vector2.ZERO
var _seat_time: float = 0.0
var _shown_frame: int = 0
var _attack_anim: String = "attack"
var _trail: HeroTrail = null
## Espera propia del arma 2; la del arma 1 es _cooldowns[0].
var _off_wait: float = 0.0
var _off_total: float = 0.7
var _action_anim_name: String = ""
var _action_anim_timer: float = 0.0
var _action_anim_duration: float = 0.24
var _squash_scale: Vector2 = Vector2.ONE

## Ataque en curso: segundos hasta el contacto (< 0 = nada pendiente) y arma con la que empezó.
var _windup: float = -1.0
var _windup_item: ItemInstance = null
## Mano del último ataque (MAIN u OFF) y lo que ese golpe retrasó a la otra.
var _attack_slot: int = MAIN
var _given_gap: float = 0.0
var _buffer_left: float = 0.0
var _buffer_slot: int = MAIN
## Impulso corto sobre el cuerpo: paso adelante o retroceso del arma.
var _body_push: Vector2 = Vector2.ZERO

var _swing_timer: float = 0.0
var _swing_duration: float = 0.22
var _swing_parity: float = 1.0
var _parity: Dictionary = {MAIN: 1.0, OFF: -1.0}
var _swing_aim_dir: Vector2 = Vector2.RIGHT
var _is_two_hand: bool = false
var _main_is_weapon: bool = true
var _off_is_weapon: bool = false
var _has_main_tex: bool = false
var _has_off_tex: bool = false
## Hacia dónde apunta el dibujo del arma en su icono: en diagonal salvo armas de fuego.
var _main_is_gun: bool = false
var _off_is_gun: bool = false
var _main_spins: bool = false
var _off_spins: bool = false
## Mano que mueve el gesto en curso y si su arma ha salido volando (búmeran).
var _swing_slot: int = MAIN
var _swing_flies: bool = false

const NO_MANA_WAIT: float = 1.0
var _no_mana_wait: float = 0.0
var _vitals_emit_timer: float = 0.0
var _lmb_held: bool = false
var _rmb_held: bool = false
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
var _whirlwind_pull: bool = false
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
## En una sala, segundos que faltan para levantarse tras caer.
var _down_left: float = 0.0
## Tren que lo lleva (ScrapExpress): manda en su posición. null = a pie.
var _ride: Node2D = null
## Altura a la que se ve el cuerpo mientras va subido a algo.
var _lift: float = 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | BreakableField.LAYER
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


static func filled(count: int, value: float) -> Array[float]:
	var out: Array[float] = []
	out.resize(count)
	out.fill(value)
	return out


func _exit_tree() -> void:
	if EventBus.equipment_changed.is_connected(_on_equipment_changed):
		EventBus.equipment_changed.disconnect(_on_equipment_changed)
	if EventBus.skill_slots_changed.is_connected(_on_skill_slots_changed):
		EventBus.skill_slots_changed.disconnect(_on_skill_slots_changed)


func _on_zone_changed(_zone_id: String, _zone_name: String) -> void:
	_ride = null
	_set_lift(0.0)
	_cancel_force_move()
	cancel_attack()
	_body_push = Vector2.ZERO
	_whirlwind_timer = 0.0
	_trail.clear()


func _ensure_nodes() -> void:
	if _trail == null:
		_trail = HeroTrail.new()
		add_child(_trail)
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
	for anim_name: String in HeroMotion.ANIMS:
		_anim_frames[anim_name] = PixelArtFactory.get_hero_frames(GameState.appearance, anim_name)
	for anim_name: String in HeroMotion.ACTIONS:
		_anim_frames[anim_name + "_run"] = PixelArtFactory.get_hero_frames(GameState.appearance, anim_name + "_run")
	_has_texture = not (_anim_frames["idle"] as Array).is_empty()
	if _sprite != null and _has_texture:
		_show_frame("idle", 0)
	_warm_gestures()
	queue_redraw()


## Vuelve a dibujar al personaje si su apariencia cambió con la partida en marcha.
func refresh_appearance() -> void:
	_load_animations()


# Los gestos de cada tipo de arma se dibujan al empuñarla, no todos al empezar.
func _frames_of(anim_name: String) -> Array:
	if not _anim_frames.has(anim_name):
		_anim_frames[anim_name] = PixelArtFactory.get_hero_frames(GameState.appearance, anim_name)
	return _anim_frames[anim_name]


func _show_frame(anim_name: String, idx: int) -> void:
	var frames: Array = _frames_of(anim_name)
	_shown_anim = anim_name
	_shown_frame = clampi(idx, 0, frames.size() - 1)
	var tex: Texture2D = frames[_shown_frame] as Texture2D
	if _sprite.texture != tex:
		_sprite.texture = tex
		# Pivote en los pies: inclinación y aplastado no lo despegan del suelo
		_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)


func _on_equipment_changed() -> void:
	_refresh_equipped_weapons()
	_sync_skill_durations()


func _on_skill_slots_changed() -> void:
	_move_cooldowns_with_skills()
	_sync_skill_durations()
	for i: int in range(_cooldowns.size()):
		EventBus.skill_cooldown_updated.emit(i, _cooldowns[i], _durations[i])


func _move_cooldowns_with_skills() -> void:
	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		if _slot_skill_ids[i] != "" and _cooldowns[FIRST_SKILL + i] > 0.0:
			_parked_cooldowns[_slot_skill_ids[i]] = _cooldowns[FIRST_SKILL + i]
	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		var id: String = GameState.skill_tree.get_equipped_skill_id(i)
		_slot_skill_ids[i] = id
		_cooldowns[FIRST_SKILL + i] = float(_parked_cooldowns.get(id, 0.0))
		_parked_cooldowns.erase(id)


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
		main_tex = PixelArtFactory.get_instance_icon(main_item)
		_main_is_weapon = (
			main_item.base_data.category == GameEnums.ItemCategory.WEAPON
			and main_item.base_data.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
		)
	else:
		_main_is_weapon = true

	_has_main_tex = main_tex != null
	_main_hand_sprite.texture = main_tex
	_main_hand_sprite.visible = _has_main_tex
	var main_s: float = main_hand_scale(_is_two_hand)
	_main_hand_sprite.scale = Vector2(main_s, main_s)
	var main_icon: String = main_item.base_data.icon_id if main_item != null and main_item.base_data != null else ""
	_main_is_gun = main_item != null and main_item.base_data != null and main_item.base_data.firearm != ""
	_main_spins = _spins(main_icon)

	var off_tex: Texture2D = null
	if not _is_two_hand and off_item != null and off_item.base_data != null:
		off_tex = PixelArtFactory.get_instance_icon(off_item)
		_off_is_weapon = (
			off_item.base_data.category == GameEnums.ItemCategory.WEAPON
			and off_item.base_data.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
		)
	else:
		_off_is_weapon = false

	_off_is_gun = _off_is_weapon and off_item.base_data.firearm != ""
	_off_spins = _off_is_weapon and _spins(off_item.base_data.icon_id)
	_has_off_tex = off_tex != null
	_off_hand_sprite.texture = off_tex
	_off_hand_sprite.visible = _has_off_tex
	var off_s: float = off_hand_scale(_off_is_weapon)
	_off_hand_sprite.scale = Vector2(off_s, off_s)
	_warm_gestures()


static func _spins(icon_id: String) -> bool:
	return icon_id.contains("shuriken") or icon_id.contains("boomerang")


# Deja listos los gestos de lo que lleva en las manos, para no dibujar en pleno combate.
func _warm_gestures() -> void:
	if _anim_frames.is_empty():
		return
	for slot: int in [MAIN, OFF]:
		if GameState.equipment.attack_slot(slot) == slot:
			for anim: String in WeaponFamily.gestures(WeaponFamily.of(_weapon_in(slot)), slot == OFF):
				_frames_of(anim)
				_frames_of(anim + "_run")


static func main_hand_scale(two_hand: bool) -> float:
	return 1.10 if two_hand else 0.85


static func off_hand_scale(weapon: bool) -> float:
	return 0.82 if weapon else 0.78


func _sync_skill_durations() -> void:
	_durations[0] = attack_interval()
	_off_total = attack_interval(OFF)
	_durations[1] = _effective_cooldown(BASE_DASH_CD)
	for active_idx: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		var slot_idx: int = FIRST_SKILL + active_idx
		var skill_id: String = GameState.skill_tree.get_equipped_skill_id(active_idx)
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(skill_id) if skill_id != "" else null
		if node != null:
			_durations[slot_idx] = _effective_cooldown(node.cooldown)
		else:
			_durations[slot_idx] = 1.0


func _effective_cooldown(base_cd: float) -> float:
	var stats: ComputedStats = GameState.computed_stats
	var cdr: float = stats.cooldown_reduction if stats != null else 0.0
	return maxf(0.14, base_cd * (1.0 - clampf(cdr, 0.0, StatCalculator.MAX_COOLDOWN_REDUCTION)))


## Segundos entre ataques básicos de esa mano usada sola. La reducción de espera es solo de las habilidades; Grito de
## Guerra y Festín de Cráneos pasan por la misma curva que el equipo.
func attack_interval(slot: int = MAIN) -> float:
	return _interval(GameState.hand_stats(slot))


func _interval(stats: ComputedStats) -> float:
	if stats == null:
		return 1.0
	var fury: float = passives.attack_speed_mult() * (1.25 if _warcry_timer > 0.0 else 1.0)
	return 1.0 / StatCalculator.attack_rate(stats.attack_speed_base, stats.attack_speed_extra, fury)


## Suelo pegajoso (miel de la Reina de Ámbar): frena mientras se pisa. Se renueva en cada paso.
func mire(mult: float) -> void:
	_mire_mult = clampf(mult, 0.35, 1.0)
	_mire_until = Engine.get_physics_frames() + 3


## Velocidad al andar ahora mismo, con las mejoras temporales dentro de la misma curva.
func walk_speed() -> float:
	return _free_speed() * (_mire_mult if Engine.get_physics_frames() < _mire_until else 1.0)


func _free_speed() -> float:
	var stats: ComputedStats = GameState.computed_stats
	if stats == null:
		return StatCalculator.BASE_MOVE
	var haste: float = passives.move_speed_mult()
	return stats.move_speed if haste == 1.0 else StatCalculator.move_rate(stats.move_extra, haste)


func get_phys_damage_mult() -> float:
	var mult: float = GameState.get_blood_fury_damage_mult()
	if _warcry_timer > 0.0:
		mult *= 1.25
	return mult


func _effective_mana_cost(base_cost: float) -> float:
	return SkillTuning.paid_cost(base_cost, GameState.get_tag_rank("mana_efficiency"))


func _trigger_action_anim(anim_name: String, duration: float, squash: Vector2) -> void:
	_action_anim_name = _attack_anim if anim_name == "attack" else anim_name
	_action_anim_duration = maxf(0.08, duration)
	_action_anim_timer = _action_anim_duration
	_squash_scale = squash


func _draw() -> void:
	# Subido a algo, la sombra y los avisos van con el cuerpo
	draw_set_transform(Vector2(0.0, 1.0 - _lift), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_set_transform(Vector2(0.0, -_lift), 0.0, Vector2.ONE)

	if not _has_texture:
		var body_col: Color = Color(1.0, 0.35, 0.35, 1.0) if _flash_timer > 0.0 else Color("#5FA8FF")
		draw_rect(Rect2(Vector2(-5.0, -14.0), Vector2(10.0, 14.0)), body_col)

	if _warcry_timer > 0.0:
		draw_warcry(self, _anim_time, _warcry_timer)

	if _whirlwind_timer > 0.0:
		OrcSkills.draw_whirlwind(self, _whirlwind_radius, _whirlwind_angle, _anim_time, _whirlwind_pull)

	# Avisos de pasivas activas
	if passives.clearcast:
		var motes: int = 3 * (1 + passives.arcane.clearcast_bank)
		for k: int in range(motes):
			var ca: float = _anim_time * 3.0 + TAU * float(k) / float(motes)
			draw_rect(Rect2(Vector2(cos(ca) * 9.0 - 1.0, sin(ca) * 3.0 - 24.0), Vector2(2.0, 2.0)), Color("#74C7FF"))
	for k: int in range(passives.frenzy_stacks):
		draw_rect(Rect2(Vector2(-9.0 + float(k) * 4.0, 5.0), Vector2(2.5, 2.5)), Color("#FF5A3C"))
	if passives.ambush_timer > 0.0:
		draw_arc(Vector2(0.0, 1.0), 9.0, _anim_time * 4.0, _anim_time * 4.0 + PI, 12, Color("#48E59B"), 1.4)

	if GameState.current_shield > 0.0:
		draw_shield(self, _anim_time)


## Auras que también dibuja la figura de un compañero.
static func draw_warcry(ci: CanvasItem, time: float, left: float) -> void:
	var f: int = int(time * 10.0)
	VfxForge.ring(ci, Vector2(0.0, 1.0), 13.0 + float(f % 2), 2.0, Color(1.0, 0.55, 0.22, clampf(left * 2.0, 0.0, 0.8)), 2, f)
	VfxForge.flames(ci, Vector2(0.0, 1.0), 9.0, 7.0, VfxForge.RAMPS["ember"], f, clampf(left, 0.0, 0.75))


static func draw_shield(ci: CanvasItem, time: float) -> void:
	var pulse: float = 0.55 + 0.25 * sin(time * 5.0)
	ci.draw_arc(Vector2(0.0, -7.0), 12.0, 0.0, TAU, 24, Color(1.0, 0.95, 0.68, pulse), 1.4)
	ci.draw_circle(Vector2(0.0, -7.0), 11.5, Color(1.0, 0.96, 0.72, 0.12))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_attack()


func _release_attack() -> void:
	_lmb_held = false
	_rmb_held = false
	_buffer_left = 0.0
	_dash_hold = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_lmb_held = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
			_rmb_held = false


func _is_ui_blocking() -> bool:
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("is_ui_blocking_attack"):
		return bool(wr.call("is_ui_blocking_attack"))
	return false


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or _respawning or _is_ui_blocking():
		_release_attack()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_lmb_held = true
				_press_primary()
			else:
				_lmb_held = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_held = mb.pressed
			if mb.pressed:
				_press_secondary()
		else:
			_press_skill(mb)
		return

	if _press_skill(event):
		return

	if event.is_action_pressed("attack_primary"):
		_press_primary()
	elif event.is_action_pressed("dash"):
		if SkillKeys.shift_may_combine(event):
			_dash_hold = SHIFT_WAIT
		else:
			_try_cast_dash()
	elif event.is_action_released("dash") and _dash_hold > 0.0:
		_dash_hold = 0.0
		_try_cast_dash()
	elif event.is_action_pressed("attack_secondary"):
		_press_secondary()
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


# Lanza la habilidad de esa tecla o botón, si es de alguna.
func _press_skill(event: InputEvent) -> bool:
	var slot: int = SkillKeys.slot_of(event)
	if slot < 0:
		return false
	_dash_hold = 0.0 # era Mayús+tecla, no el Impulso
	if not _seated:
		_try_cast_active_slot(slot)
	return true


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_anim_time += delta
	if _death_timer > 0.0:
		_tick_death(delta)
		return
	if _down_left > 0.0:
		_down_left -= delta
		if _down_left <= 0.0:
			revive((_get_world_root() as WorldRoot).get_spawn_point())
		return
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
	if _seated and _forced_time <= 0.0:
		_tick_seated(delta)
		return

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
		_release_attack()
	_tick_attack(delta)
	if not ui_blocked:
		_tick_held()
		if _dash_hold > 0.0:
			_dash_hold -= delta
			if _dash_hold <= 0.0:
				_try_cast_dash()

	var riding: bool = is_riding()
	if not riding and _lift > 0.0:
		_set_lift(move_toward(_lift, 0.0, 110.0 * delta))
	var input_vec: Vector2 = Vector2.ZERO if ui_blocked or riding else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity = _dash_dir * DASH_SPEED
		Scenery.area(global_position + _dash_dir * 9.0, 7.0) # el Impulso se lleva lo que pille
	else:
		velocity = input_vec * walk_speed() + _body_push
		if input_vec.length_squared() > 0.01:
			_facing = input_vec.normalized()

	_body_push = _body_push.move_toward(Vector2.ZERO, PUSH_BRAKE * delta)

	if _forced_time > 0.0:
		velocity = Vector2.ZERO
		_tick_force_move(delta)
	elif riding:
		velocity = Vector2.ZERO
		_body_push = Vector2.ZERO
	else:
		move_and_slide()

	var is_moving: bool = input_vec.length_squared() > 0.01 and _dash_timer <= 0.0
	var aim_dir: Vector2 = _get_aim_dir()
	if absf(aim_dir.x) > 0.08:
		_facing_left = aim_dir.x < 0.0

	_update_character_animation(delta, input_vec if is_moving else Vector2.ZERO, tint)
	_update_weapon_visuals(tint)

	var warcry_active: bool = _warcry_timer > 0.0
	var whirl_active: bool = _whirlwind_timer > 0.0
	var buffed: bool = passives.clearcast or passives.frenzy_stacks > 0 or passives.ambush_timer > 0.0
	if buffed or _last_buffed_drawn or GameState.current_shield > 0.0 or _last_shield_drawn > 0.0 or warcry_active or _last_warcry_drawn or whirl_active or _last_whirlwind_drawn or not _has_texture:
		_last_shield_drawn = GameState.current_shield
		_last_buffed_drawn = buffed
		_last_warcry_drawn = warcry_active
		_last_whirlwind_drawn = whirl_active
		queue_redraw()


func _update_character_animation(delta: float, move_vec: Vector2, tint: Color) -> void:
	if _sprite == null:
		return
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_recoil = _recoil.move_toward(Vector2.ZERO, delta * 30.0)

	var side: float = -1.0 if _facing_left else 1.0
	var is_moving: bool = move_vec != Vector2.ZERO
	var spinning: bool = _whirlwind_timer > 0.0
	_advance_walk(delta, move_vec, side)

	_sprite.modulate = tint
	_sprite.flip_h = cos(_whirlwind_angle) < 0.0 if spinning else _facing_left
	_sprite.scale = _squash_scale
	_sprite.position = Vector2(0.0, -_jump_height()) + _recoil
	# Inclinación: se vuelca hacia donde avanza, más cuanto más rápido
	var tilt: float = clampf(velocity.x / 130.0, -1.0, 1.0) * 0.06
	if _dash_timer > 0.0 or _forced_time > 0.0:
		tilt = clampf((_dash_dir.x if _dash_timer > 0.0 else signf(_forced_to.x - _forced_from.x)), -1.0, 1.0) * 0.17
	_sprite.rotation = lerpf(_sprite.rotation, tilt, clampf(delta * 16.0, 0.0, 1.0))
	if not _has_texture:
		return

	_idle_time = 0.0 if is_moving or _action_anim_timer > 0.0 else _idle_time + delta
	var walk_idx: int = int(_walk_phase * 8.0) % 8
	if _dash_timer > 0.0:
		_show_frame("dash", HeroMotion.action_frame("dash", 1.0 - _dash_timer / DASH_DURATION))
		_leave_echo(delta)
	elif _forced_time > 0.0:
		_show_frame("dash", HeroMotion.loop_frame("dash", _anim_time))
		_leave_echo(delta)
	elif spinning:
		_show_frame("attack_run" if is_moving else "attack", HeroMotion.run_frame(2, walk_idx) if is_moving else 2)
	elif _action_anim_timer > 0.0 and HeroMotion.names().has(_action_anim_name):
		var idx: int = HeroMotion.action_frame(_action_anim_name, 1.0 - _action_anim_timer / maxf(0.01, _action_anim_duration))
		if is_moving:
			_show_frame(_action_anim_name + "_run", HeroMotion.run_frame(idx, walk_idx))
		else:
			_show_frame(_action_anim_name, idx)
	elif _hurt_timer > 0.0:
		_show_frame("hurt", HeroMotion.action_frame("hurt", 1.0 - _hurt_timer / HURT_TIME))
	elif is_moving:
		_show_frame("walk", walk_idx)
	else:
		_show_frame("idle", HeroMotion.loop_frame("idle", _idle_time))


# El paso avanza con la velocidad real y retrocede si camina de espaldas a donde mira.
func _advance_walk(delta: float, move_vec: Vector2, side: float) -> void:
	if move_vec == Vector2.ZERO or _dash_timer > 0.0 or _forced_time > 0.0:
		_walk_phase = 0.0
		_last_step = 0
		return
	var dir: float = -1.0 if move_vec.x * side < -0.3 else 1.0
	_walk_phase = fposmod(_walk_phase + dir * delta * velocity.length() / (110.0 * HeroMotion.duration("walk")), 1.0)
	var foot: int = int(_walk_phase * 2.0)
	if foot != _last_step:
		_last_step = foot
		_trail.step(global_position + Vector2(side * (3.0 if foot == 0 else -1.0), 0.0), -move_vec)
		if _jump_height() <= 0.0:
			SoundManager.steps.hero(StepBook.ground_of(GameState.current_zone_id), is_stealthed())


func _leave_echo(delta: float) -> void:
	_echo_timer -= delta
	if _echo_timer <= 0.0 and _sprite.texture != null:
		_echo_timer = 0.035
		_trail.echo(_sprite.texture, global_position + _sprite.position, _sprite.flip_h, HeroArt.option_swatch("eyes", int(GameState.appearance.get("eyes", 0))))


# Orienta un icono de arma para que su filo apunte a `angle`. El puño del icono queda en la mano.
func _aim_weapon(spr: Sprite2D, hand: Vector2, angle: float, centered: bool) -> void:
	var left: bool = cos(angle) < 0.0
	var drawn: float = -PI * 0.25
	spr.flip_h = left
	if left:
		drawn = PI - drawn
	spr.rotation = angle - drawn
	var grip: Vector2 = Vector2.ZERO
	if not centered:
		grip = spr.texture.get_size() * Vector2(0.28, -0.28)
	spr.offset = Vector2(-grip.x if left else grip.x, grip.y)
	spr.position = hand


func _update_weapon_visuals(tint: Color) -> void:
	var left: bool = _sprite.flip_h
	var side: float = -1.0 if left else 1.0
	var flip := Vector2(side, 1.0)
	var lifted: Vector2 = _sprite.position
	var stride: float = sin(_walk_phase * TAU)
	# En reposo el arma descansa sobre el hombro y se mece con el paso
	var rest: float = 0.30 + stride * 0.10 if _main_is_gun else -PI * 0.36 + stride * 0.16 + sin(_idle_time * 2.6) * 0.04
	var off_rest: float = 0.45 - stride * 0.10 if _off_is_gun else -PI * 0.62 - stride * 0.16
	var acting: int = _swing_slot if _swing_timer > 0.0 and _whirlwind_timer <= 0.0 else -1
	# La otra arma acompaña el gesto en vez de quedarse quieta
	var sway: float = sin((1.0 - _swing_timer / maxf(0.01, _swing_duration)) * PI) if acting >= 0 else 0.0
	if acting == OFF and not _main_is_gun:
		rest -= sway * 0.5
	elif acting == MAIN and not _off_is_gun:
		off_rest += sway * 1.4

	if _has_main_tex:
		var hand: Vector2 = HeroMotion.hand_offset(_shown_anim, _shown_frame, true) * flip + lifted
		var angle: float = PI - rest if left else rest
		if _whirlwind_timer > 0.0:
			angle = _whirlwind_angle
			hand = Vector2(side, -9.0) + lifted + Vector2.from_angle(angle) * 7.0
		elif acting != MAIN and _action_anim_timer > 0.0 and _action_anim_name == "cast":
			angle = -PI * 0.5 + side * 0.30
		elif acting != MAIN and (_dash_timer > 0.0 or _forced_time > 0.0):
			angle = PI - 0.35 if not left else 0.35
		_place_weapon(_main_hand_sprite, MAIN, acting, hand, angle, side, tint)
	if _has_off_tex:
		var hand: Vector2 = HeroMotion.hand_offset(_shown_anim, _shown_frame, false) * flip + lifted
		_place_weapon(_off_hand_sprite, OFF, acting, hand, PI - off_rest if left else off_rest, side, tint)


# Coloca el arma de una mano: en reposo donde dicen `hand` y `angle`; si es la que ataca, según el
# gesto de su tipo (WeaponMotion).
func _place_weapon(spr: Sprite2D, slot: int, acting: int, hand: Vector2, angle: float, side: float, tint: Color) -> void:
	var is_weapon: bool = _main_is_weapon if slot == MAIN else _off_is_weapon
	var spins: bool = _main_spins if slot == MAIN else _off_spins
	spr.modulate = tint
	spr.self_modulate.a = 1.0
	spr.z_index = 1 if slot == MAIN and acting != OFF or acting == slot else 0
	if not is_weapon:
		spr.flip_h = _sprite.flip_h
		spr.offset = Vector2.ZERO
		spr.rotation = _sprite.rotation if slot == OFF else 0.0
		spr.position = hand + (Vector2(0.0, -1.0) if slot == OFF else Vector2.ZERO)
		return
	if acting == slot:
		var t: float = clampf(1.0 - _swing_timer / maxf(0.01, _swing_duration), 0.0, 1.0)
		var chest: Vector2 = Vector2(side * (1.0 if slot == MAIN else -2.0), -9.0) + _sprite.position
		var pose: Vector3 = WeaponMotion.at(_attack_anim.trim_suffix("_off"), t, _swing_aim_dir, side, _swing_parity, hand, chest)
		if spins:
			pose.z += t * TAU * 1.5
		# Al final del gesto el arma vuelve sola a la mano
		var settle: float = smoothstep(0.70, 1.0, t)
		hand = Vector2(pose.x, pose.y).lerp(hand, settle)
		angle = lerp_angle(pose.z, angle, settle)
		if _swing_flies:
			spr.self_modulate.a = 0.0
		# Por detrás de la cabeza cuando el filo pasa por la espalda
		if sin(angle) < -0.55 and cos(angle) * side < 0.2:
			spr.z_index = 0
	_aim_weapon(spr, hand, angle, spins)


# Cae, suelta las armas y, al acabar, resurge en el lobby.
func _tick_death(delta: float) -> void:
	_death_timer = maxf(0.0, _death_timer - delta)
	var t: float = 1.0 - _death_timer / DEATH_TIME
	velocity = Vector2.ZERO
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_squash_scale = _squash_scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))
	_sprite.scale = _squash_scale
	_sprite.rotation = 0.0
	_sprite.position = Vector2.ZERO
	_sprite.modulate = Color(2.1, 0.45, 0.45, 1.0) if _flash_timer > 0.0 else Color.WHITE.lerp(Color(0.62, 0.62, 0.78), t)
	_show_frame("death", HeroMotion.action_frame("death", t))
	var side: float = -1.0 if _sprite.flip_h else 1.0
	var fall: float = clampf(t * 2.6, 0.0, 1.0)
	for spr: Sprite2D in [_main_hand_sprite, _off_hand_sprite]:
		var dir: float = side if spr == _main_hand_sprite else -side
		spr.modulate = _sprite.modulate
		spr.offset = Vector2.ZERO
		spr.position = Vector2(dir * lerpf(7.0, 15.0, fall), -9.0 * (1.0 - fall * fall) - sin(fall * PI) * 7.0 + 1.0)
		spr.rotation = dir * fall * TAU * 0.92
	if _death_timer <= 0.0:
		_finish_death()


func _finish_death() -> void:
	if Net.is_online():
		# El grupo sigue: se levanta en la entrada de la zona. Si caen todos, NetWorld los devuelve.
		_down_left = COOP_DOWN_TIME
		EventBus.toast_message.emit("Caíste. Te levantas en la entrada en %d s" % int(COOP_DOWN_TIME), Color("#FF8C42"))
		return
	_reset_after_death()
	EventBus.toast_message.emit("¡Caíste! Resurgiste en Petrichor", Color("#FF8C42"))
	EventBus.zone_transition_requested.emit("hub", "respawn")


func _reset_after_death() -> void:
	GameState.full_heal()
	_invuln_timer = 1.0
	_hurt_timer = 0.0
	_idle_time = 0.0
	_death_timer = 0.0
	_down_left = 0.0
	_respawning = false


## Fuera de combate, desde el golpe mortal hasta levantarse.
func is_down() -> bool:
	return _respawning


func revive(at: Vector2) -> void:
	global_position = at
	_reset_after_death()
	_invuln_timer = 2.0


## Lo que un compañero necesita para dibujarme; el orden lo define RemotePlayer.
func net_pose() -> PackedFloat32Array:
	var flags: int = 0
	for f: Array in [
		[_sprite.flip_h, RemotePlayer.F_FLIP], [is_stealthed(), RemotePlayer.F_HIDDEN], [_respawning, RemotePlayer.F_DOWN],
		[_whirlwind_timer > 0.0, RemotePlayer.F_WHIRL], [_warcry_timer > 0.0, RemotePlayer.F_WARCRY],
		[GameState.current_shield > 0.0, RemotePlayer.F_SHIELD], [_dash_timer > 0.0 or _forced_time > 0.0, RemotePlayer.F_DASH],
		[_whirlwind_pull, RemotePlayer.F_PULL], [_main_hand_sprite.z_index == 0, RemotePlayer.F_MAIN_BEHIND],
		[_seated, RemotePlayer.F_SEATED], [_off_hand_sprite.z_index == 1, RemotePlayer.F_OFF_FRONT],
		[_main_hand_sprite.self_modulate.a < 0.5, RemotePlayer.F_MAIN_GONE], [_off_hand_sprite.self_modulate.a < 0.5, RemotePlayer.F_OFF_GONE],
	]:
		if bool(f[0]):
			flags |= int(f[1])
	var m: Color = _sprite.modulate
	var out := PackedFloat32Array([
		global_position.x, global_position.y, float(HeroMotion.names().find(_shown_anim)), float(_shown_frame), float(flags),
		_sprite.position.x, _sprite.position.y, _sprite.rotation, _sprite.scale.x, _sprite.scale.y, m.r, m.g, m.b, m.a,
	])
	for spr: Sprite2D in [_main_hand_sprite, _off_hand_sprite]:
		out.append_array([spr.position.x, spr.position.y, spr.rotation, 1.0 if spr.flip_h else 0.0, spr.offset.x, spr.offset.y])
	var max_hp: float = GameState.computed_stats.max_hp
	out.append_array([_whirlwind_angle, _whirlwind_radius, 0.0 if _respawning else GameState.current_hp / maxf(1.0, max_hp)])
	return out


func _tick_cooldowns(delta: float) -> void:
	for i: int in range(_cooldowns.size()):
		if _cooldowns[i] > 0.0:
			_cooldowns[i] = maxf(0.0, _cooldowns[i] - delta)
			EventBus.skill_cooldown_updated.emit(i, _cooldowns[i], _durations[i])
	if _off_wait > 0.0:
		_off_wait = maxf(0.0, _off_wait - delta)
		EventBus.skill_cooldown_updated.emit(OFF_WAIT_SLOT, _off_wait, _off_total)
	for id: String in _parked_cooldowns:
		_parked_cooldowns[id] = maxf(0.0, float(_parked_cooldowns[id]) - delta)


## Como mucho un aviso cada NO_MANA_WAIT segundos, aunque se mantenga o se machaque la tecla.
func _warn_no_mana() -> void:
	if _no_mana_wait > 0.0:
		return
	_no_mana_wait = NO_MANA_WAIT
	EventBus.toast_message.emit("Maná insuficiente", Color("#63B3FF"))


func _tick_passive_regen(delta: float) -> void:
	_no_mana_wait = maxf(0.0, _no_mana_wait - delta)
	var stats: ComputedStats = GameState.computed_stats
	if stats == null:
		return
	var changed: bool = false
	if GameState.current_hp > 0.0 and GameState.current_hp < stats.max_hp:
		GameState.current_hp = minf(stats.max_hp, GameState.current_hp + stats.hp_regen * passives.regen_share() * delta)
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
	leech: float,
	flair: int = 0 # WeaponFlair.code_of del arma que dispara
) -> Projectile:
	var proj: Projectile = Projectile.new()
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
	proj.wear(WeaponFlair.with_crit(flair, is_crit))
	proj.setup(origin, dir, speed, dmg, dmg_type, true, sprite_id, lifetime, piercing)
	proj.configure_player_bonus(is_crit, leech)
	if wr != null and wr.has_method("get_current_zone"):
		var z: Variant = wr.call("get_current_zone")
		if z is RefCounted:
			proj.world_zone = z as RefCounted
	NetFx.emit_shot(proj)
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
	var blow: ComputedStats = GameState.hand_stats(_attack_slot)
	var base_dmg: float = randf_range(blow.min_damage, blow.max_damage) # la escuela de magia ya va dentro
	if dmg_type == GameEnums.DamageType.PHYSICAL:
		base_dmg *= phys_mult
	base_dmg *= scale_mult
	if is_crit:
		base_dmg *= stats.crit_multiplier
	return {"damage": base_dmg, "is_crit": is_crit}


func _pick_weapon_projectile_sprite(w_dmg_type: int, icon_id: String, data: ItemData = null) -> String:
	if data != null and data.ammo != "":
		return "proj_" + data.ammo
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


# --- Ataque con las armas: arma 1 (clic izquierdo / J) y arma 2 (clic derecho / K) ---
# Pulsar empieza el gesto; el golpe sale en _strike() al llegar al contacto. Cada mano tiene su
# espera; con dos armas, un golpe además hace esperar un poco a la otra (StatCalculator.dual_gap).

func _press_primary() -> void:
	_press_attack(MAIN)


## Arma 2 o, si no hay, la primera habilidad.
func _press_secondary() -> void:
	if GameState.equipment.attack_slot(OFF) >= 0:
		_press_attack(OFF)
	else:
		_try_cast_active_slot(0)


func _press_attack(button: int) -> void:
	var slot: int = GameState.equipment.attack_slot(button)
	if not _try_attack(slot):
		_buffer_left = ATTACK_BUFFER
		_buffer_slot = slot


# Botones mantenidos y pulsación guardada. Con los dos a la vez va primero la mano que no atacó.
func _tick_held() -> void:
	var wanted: Array[int] = []
	if _lmb_held or Input.is_key_pressed(KEY_J):
		wanted.append(GameState.equipment.attack_slot(MAIN))
	if _rmb_held or Input.is_key_pressed(KEY_K):
		wanted.append(GameState.equipment.attack_slot(OFF))
	if _buffer_left > 0.0:
		wanted.append(_buffer_slot)
	var other: int = OFF if _attack_slot == MAIN else MAIN
	if not (wanted.has(other) and _try_attack(other)) and wanted.has(_attack_slot):
		_try_attack(_attack_slot)


func _try_cast_primary() -> bool:
	return _try_attack(GameState.equipment.attack_slot(MAIN))


## Empieza un ataque con esa mano. Devuelve false si todavía no puede.
func _try_attack(slot: int) -> bool:
	if GameState.equipment.attack_slot(slot) != slot or _attack_wait(slot) > 0.0:
		return false
	if _windup >= 0.0 or _dash_timer > 0.0 or _forced_time > 0.0 or _seated or _respawning:
		return false
	if GameState.computed_stats == null:
		return false
	_buffer_left = 0.0
	_attack_slot = slot

	var cd: float = attack_interval(slot)
	_set_attack_wait(slot, cd, cd)
	var free: float = cd
	_given_gap = 0.0
	if GameState.equipment.is_dual_wielding():
		var other: int = OFF if slot == MAIN else MAIN
		var gap: float = _hand_gap(slot, other)
		free = minf(cd, gap)
		if gap > _attack_wait(other):
			_given_gap = gap - _attack_wait(other)
			_set_attack_wait(other, gap, maxf(gap, attack_interval(other)))

	var aim: Vector2 = _get_aim_dir()
	_facing = aim
	_swing_aim_dir = aim
	_swing_duration = clampf(free * SWING_SHARE, MIN_SWING, MAX_WINDUP / HeroMotion.STRIKE_AT)
	_swing_timer = _swing_duration
	_swing_slot = slot
	_swing_flies = false
	_windup = _swing_duration * HeroMotion.STRIKE_AT
	_windup_item = GameState.equipment.get_item(slot)

	var family: String = WeaponFamily.of(_weapon_in(slot))
	var gestures: Array[String] = WeaponFamily.gestures(family, slot == OFF)
	# Cada mano alterna sus tajos; con dos armas salen cruzados
	_parity[slot] = -float(_parity[slot]) if gestures.size() > 1 else 1.0
	_swing_parity = _parity[slot]
	_attack_anim = gestures[0 if _swing_parity > 0.0 else gestures.size() - 1]
	_trigger_action_anim("attack", _swing_duration, Vector2(0.92, 1.08))
	if WeaponFamily.steps_in(family):
		_step_forward(aim)
	return true


# Lo que tarda en poder golpear `other` tras un golpe de `slot`.
func _hand_gap(slot: int, other: int) -> float:
	var stats: ComputedStats = GameState.computed_stats
	var total: float = (stats.min_damage + stats.max_damage) * 0.5 / _interval(stats)
	return StatCalculator.dual_gap(_hand_pace(slot), _hand_pace(other), total)


func _hand_pace(slot: int) -> Vector2:
	var stats: ComputedStats = GameState.hand_stats(slot)
	return Vector2((stats.min_damage + stats.max_damage) * 0.5, _interval(stats))


func _attack_wait(slot: int) -> float:
	return _off_wait if slot == OFF else _cooldowns[0]


func _set_attack_wait(slot: int, left: float, total: float) -> void:
	if slot == OFF:
		_off_wait = left
		_off_total = total
	else:
		_cooldowns[0] = left
		_durations[0] = total
	EventBus.skill_cooldown_updated.emit(OFF_WAIT_SLOT if slot == OFF else 0, left, total)


func _tick_attack(delta: float) -> void:
	_buffer_left = maxf(0.0, _buffer_left - delta)
	if _windup < 0.0:
		return
	_windup -= delta
	if _windup > 0.0001:
		return
	_windup = -1.0
	# Con otra arma en la mano, el gesto que empezó la anterior no vale.
	if _windup_item == GameState.equipment.get_item(_attack_slot):
		_strike()
	_windup_item = null


## Corta el gesto. Si el golpe no había salido no sale, y se puede atacar otra vez.
func cancel_attack() -> void:
	_buffer_left = 0.0
	if _windup >= 0.0:
		_windup = -1.0
		_windup_item = null
		_set_attack_wait(_attack_slot, 0.0, attack_interval(_attack_slot))
		if _given_gap > 0.0:
			var other: int = OFF if _attack_slot == MAIN else MAIN
			_set_attack_wait(other, maxf(0.0, _attack_wait(other) - _given_gap), attack_interval(other))
	if _swing_timer > 0.0:
		_swing_timer = 0.0
		_action_anim_timer = 0.0


# Paso corto hacia el golpe, salvo que ya tenga a alguien pegado.
func _step_forward(aim: Vector2) -> void:
	if SkillContext.nearest_enemy(get_tree(), global_position + aim * 8.0, 12.0) == null:
		_body_push = aim * STEP_SPEED


## Empuje del arma de esa mano: cuanto más lenta, más desplaza.
func weapon_push(slot: int = MAIN) -> float:
	return clampf(PUSH_AT_ONE * attack_interval(slot), 60.0, 190.0)


# Lleva el empuje fijo de take_damage al que le toca al arma.
func _shove(enemy: Node2D, dir: Vector2, strength: float) -> void:
	if enemy.has_method("apply_knockback") and SkillContext.is_alive(enemy):
		enemy.call("apply_knockback", dir * (strength - HIT_PUSH))


# El contacto: daño, sonido y efectos de los 7 estilos.
func _strike() -> void:
	var stats: ComputedStats = GameState.computed_stats
	if stats == null:
		return
	var aim: Vector2 = _get_aim_dir()
	_facing = aim
	_swing_aim_dir = aim
	var push: float = weapon_push(_attack_slot)
	var w_summary: Dictionary = GameState.equipment.get_hand_summary(_attack_slot)
	var w_dmg_type: int = int(w_summary.get("damage_type", GameEnums.DamageType.PHYSICAL))
	var attack_style: int = int(w_summary.get("attack_style", GameEnums.WeaponAttackStyle.SWING))
	var weapon: ItemData = _weapon_in(_attack_slot)
	var family: String = WeaponFamily.of(weapon)
	var w_icon_id: String = weapon.icon_id if weapon != null else ""
	var code: int = WeaponFlair.code_of(GameState.equipment.get_item(_attack_slot)) if weapon != null else 0
	var flair: WeaponFlair = WeaponFlair.of(code, w_dmg_type)
	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	var wr: Node = _get_world_root()
	if weapon != null and ProjectileTuning.FIREARMS.has(weapon.firearm):
		AttackSound.weapon(weapon.id, family, w_dmg_type, flair.pitch, flair.second)
		_fire_gun(weapon.firearm, origin, aim, w_dmg_type, push, code)
		WeaponFx.play(self, family, origin + aim * float(ProjectileTuning.FIREARMS[weapon.firearm]["muzzle"]), aim, 24.0, w_dmg_type, false, code)
		return
	AttackSound.weapon(weapon.id if weapon != null else "", family, w_dmg_type, flair.pitch, flair.second)
	AttackSound.blow = AttackSound.blow_of(family)
	_deal(attack_style, weapon, family, w_icon_id, origin, aim, push, stats, w_dmg_type, code, flair, wr)
	AttackSound.blow = ""


## Reparte el golpe según el estilo del arma.
func _deal(attack_style: int, weapon: ItemData, family: String, w_icon_id: String, origin: Vector2, aim: Vector2, push: float, stats: ComputedStats, w_dmg_type: int, code: int, flair: WeaponFlair, wr: Node) -> void:
	match attack_style:
		GameEnums.WeaponAttackStyle.THRUST:
			_squash_scale = Vector2(1.24, 0.84)
			var thrust_len: float = 64.0
			var end_pt: Vector2 = origin + aim * thrust_len
			Scenery.line(origin, end_pt, 9.0)
			WeaponFx.play(self, family, origin, aim, thrust_len, w_dmg_type, false, code)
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
					_shove(enemy, aim, push)
					WeaponFx.hit(self, e_pos, aim, w_dmg_type, WeaponFlair.with_crit(code, crit_t))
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
					trigger_chain_lightning(t_first, _proc_damage(stats), 2 + GameState.get_tag_rank("chain_mastery"))

		GameEnums.WeaponAttackStyle.PROJECTILE:
			_squash_scale = Vector2(1.08, 0.94)
			var p_spr: String = _pick_weapon_projectile_sprite(w_dmg_type, w_icon_id, weapon)
			var is_shuriken: bool = p_spr == "proj_shuriken" or p_spr == "proj_kunai"
			var hit_p: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 1.0)
			var shot: Projectile = spawn_projectile(
				origin + aim * 9.0,
				aim,
				260.0 if is_shuriken else 245.0,
				float(hit_p["damage"]),
				w_dmg_type,
				p_spr,
				0.95,
				false,
				bool(hit_p["is_crit"]),
				stats.life_leech,
				code
			)
			if shot != null:
				shot.push = push - HIT_PUSH
			WeaponFx.play(self, family, origin + aim * 13.0, aim, 14.0, w_dmg_type, false, code)

		GameEnums.WeaponAttackStyle.BURST_SHOT:
			_squash_scale = Vector2(0.86, 1.14)
			var base_ang: float = aim.angle()
			var pellet_count: int = 5
			var half_spread: float = deg_to_rad(38.0) * 0.5
			var b_spr: String = _pick_weapon_projectile_sprite(w_dmg_type, w_icon_id, weapon)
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
					stats.life_leech,
					code
				)
			WeaponFx.play(self, family, origin + aim * 13.0, aim, 20.0, w_dmg_type, false, code)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 2.2)

		GameEnums.WeaponAttackStyle.BEAM:
			_squash_scale = Vector2(0.92, 1.12)
			var beam_len: float = 190.0
			var beam_half_w: float = 7.0
			var beam_end: Vector2 = origin + aim * beam_len
			Scenery.line(origin, beam_end, beam_half_w)
			var beam_col: Color = flair.ink[1]
			if wr != null and wr.has_method("spawn_beam_effect"):
				wr.call("spawn_beam_effect", origin + aim * 6.0, beam_end, beam_col)
			WeaponFx.play(self, family, origin + aim * 12.0, aim, beam_len - 12.0, w_dmg_type, false, code)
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
					WeaponFx.hit(self, e_pos, aim, w_dmg_type, WeaponFlair.with_crit(code, bool(hit_bm["is_crit"])))
					_shove(enemy, aim, push)
					if bm_first == null:
						bm_first = enemy
					if dealt_bm > 0.0 and stats.life_leech > 0.0:
						apply_leech(dealt_bm * stats.life_leech)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 1.8)
			if bm_first != null and stats.tech_proc_chance > 0.0 and randf() < stats.tech_proc_chance:
				trigger_chain_lightning(bm_first, _proc_damage(stats), 2 + GameState.get_tag_rank("chain_mastery"))

		GameEnums.WeaponAttackStyle.BOOMERANG:
			_squash_scale = Vector2(1.12, 0.90)
			_swing_flies = true
			WeaponFx.play(self, family, origin, aim, 16.0, w_dmg_type, false, code)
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
				stats.life_leech,
				code
			)
			if b_proj != null:
				b_proj.configure_boomerang(self, 0.36)
				b_proj.push = push * 0.6 - HIT_PUSH

		GameEnums.WeaponAttackStyle.NOVA_SLAM:
			_squash_scale = Vector2(1.26, 0.78)
			var slam_r: float = 56.0
			Scenery.area(global_position, slam_r)
			if wr != null and wr.has_method("spawn_burst"):
				wr.call("spawn_burst", origin, flair.ink[1], slam_r)
			WeaponFx.play(self, family, origin + Vector2(0.0, 5.0), aim, slam_r, w_dmg_type, false, code)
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
					var hit_ns: Dictionary = _compute_weapon_hit(stats, w_dmg_type, 0.0, 1.15)
					var dealt_ns: float = float(enemy.call("take_damage", float(hit_ns["damage"]), w_dmg_type, bool(hit_ns["is_crit"])))
					WeaponFx.hit(self, enemy.global_position + Vector2(0.0, -6.0), push_dir, w_dmg_type, WeaponFlair.with_crit(code, bool(hit_ns["is_crit"])))
					_shove(enemy, push_dir, push * 1.25)
					if s_first == null:
						s_first = enemy
					if dealt_ns > 0.0 and stats.life_leech > 0.0:
						apply_leech(dealt_ns * stats.life_leech)
			if wr != null and wr.has_method("add_shake"):
				wr.call("add_shake", 3.4)
			if s_first != null and stats.tech_proc_chance > 0.0 and randf() < stats.tech_proc_chance:
				trigger_chain_lightning(s_first, _proc_damage(stats), 2 + GameState.get_tag_rank("chain_mastery"))

		_:
			# SWING clásico
			_squash_scale = Vector2(1.16, 0.88)
			var range_px: float = BASE_ATTACK_RANGE + (8.0 if _is_two_hand else 0.0)
			Scenery.swing(global_position, aim, range_px)
			WeaponFx.play(self, family, origin, aim, range_px * 0.85, w_dmg_type, _swing_parity * (-1.0 if aim.x < 0.0 else 1.0) < 0.0, code)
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
				_shove(enemy, offset.normalized() if dist > 0.001 else aim, push)
				WeaponFx.hit(self, enemy.global_position + Vector2(0.0, -6.0), aim, w_dmg_type, WeaponFlair.with_crit(code, is_crit))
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
					trigger_chain_lightning(first_struck, _proc_damage(stats), 2 + extra_jumps)


# Arco Tesla del golpe de arma: pesa como el golpe, porque también sale menos veces.
func _proc_damage(stats: ComputedStats) -> float:
	return (stats.tech_damage * 0.9 + 5.0) * StatCalculator.ATTACK_WEIGHT


# Arma de esa mano; null = puños.
func _weapon_in(slot: int) -> ItemData:
	var item: ItemInstance = GameState.equipment.get_item(slot)
	return item.base_data if item != null and item.base_data != null and ItemScaling.is_attack_weapon(item.base_data) else null


# Pistola, rifle, escopeta o cañón: las cifras de cada una están en ProjectileTuning.FIREARMS.
func _fire_gun(kind: String, origin: Vector2, aim: Vector2, dmg_type: int, push: float, code: int) -> void:
	var stats: ComputedStats = GameState.computed_stats
	var gun: Dictionary = ProjectileTuning.FIREARMS[kind]
	var count: int = int(gun["count"])
	var spread: float = deg_to_rad(float(gun["spread"]))
	# La boca no asoma al otro lado de un muro ni de quien esté pegado
	var tip: Vector2 = last_walkable_between(global_position, global_position + aim * float(gun["muzzle"])) + (origin - global_position)
	for enemy: Node2D in SkillContext.enemies_in(get_tree(), global_position, float(gun["muzzle"])):
		if (enemy.global_position - global_position).dot(aim) > 0.0:
			tip = origin + aim * 3.0
			break
	for i: int in range(count):
		var dir: Vector2 = aim
		if count > 1:
			# Abanico repartido con un temblor pequeño, para que no parezca una regla
			dir = aim.rotated(lerpf(-0.5, 0.5, float(i) / float(count - 1)) * spread + randf_range(-0.03, 0.03))
		var hit: Dictionary = _compute_weapon_hit(stats, dmg_type, float(gun["crit"]), float(gun["damage"]))
		var shot: Projectile = spawn_projectile(
			tip, dir, float(gun["speed"]), float(hit["damage"]), dmg_type,
			str(gun["sprite"]), float(gun["life"]), bool(gun["pierce"]), bool(hit["is_crit"]), stats.life_leech, code)
		if shot != null:
			shot.push = push / sqrt(float(count)) - HIT_PUSH
			shot.blast_radius = float(gun["blast"])
	_squash_scale = Vector2(0.86, 1.12)
	_body_push = -aim * float(gun["recoil"])
	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", float(gun["shake"]))


# Slot 1: Impulso Cinético (Shift / Space)
func _try_cast_dash() -> void:
	leave_ride() # Impulso baja del tren, aunque aún esté en espera
	if _cooldowns[1] > 0.0 or _forced_time > 0.0:
		return
	cancel_attack()
	_body_push = Vector2.ZERO

	var cd: float = _effective_cooldown(BASE_DASH_CD)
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
	_echo_timer = 0.0
	_trail.burst(global_position, _dash_dir)
	SoundManager.play_sfx("dash", 0.08, -7.5)

	var stats: ComputedStats = GameState.computed_stats
	# El Impulso protege, pero no en cada zancada
	if passives.dash_shield_cd <= 0.0:
		passives.dash_shield_cd = PlayerPassives.DASH_SHIELD_WAIT
		var white_attr: float = float(stats.attributes.white_magic) if stats != null else 5.0
		GameState.add_shield(8.0 + white_attr)

	var wr: Node = _get_world_root()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", start_pos, Color("#FFF3A8"), 18.0)

	passives.on_dash()

	# Sinergia capstone Ninja: Emboscada Letal libera un tajo sombrío al hacer Dash
	var ambush_rank: int = GameState.get_tag_rank("shadow_ambush")
	if ambush_rank > 0:
		var ambush_r: float = 48.0
		var ambush_dmg: float = 14.0
		if stats != null:
			ambush_dmg = (14.0 + stats.dark_damage * 1.15 + stats.physical_damage * 0.60 * get_phys_damage_mult()) * (1.0 + 0.30 * float(ambush_rank - 1))
		NinjaSkills.ambush_cut(self, ambush_r, ambush_dmg)


# Desde FIRST_SKILL: habilidades equipadas 0..11 (teclas en SkillKeys)
func _try_cast_active_slot(active_idx: int) -> void:
	var slot_idx: int = FIRST_SKILL + active_idx
	if active_idx < 0 or active_idx >= SkillKeys.slot_count():
		return

	var skill_id: String = GameState.skill_tree.get_equipped_skill_id(active_idx)
	if skill_id == "":
		EventBus.toast_message.emit("Asigna una habilidad en [T] Árboles", Color("#FFD966"))
		return

	if _cooldowns[slot_idx] > 0.0:
		# Maestrías con segunda activación (Reflejo Quebrado)
		passives.arcane.try_recast(skill_id)
		return

	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(skill_id)
	if node == null or not node.is_active:
		EventBus.toast_message.emit("Asigna una habilidad en [T] Árboles", Color("#FFD966"))
		return

	var stats: ComputedStats = GameState.computed_stats
	if stats == null or _forced_time > 0.0:
		return
	if passives.try_recast(skill_id):
		return
	var paid: Dictionary = passives.pay_cost(_effective_mana_cost(node.mana_cost))
	if not bool(paid["ok"]):
		_warn_no_mana()
		return

	var ctx := SkillContext.new()
	ctx.player = self
	ctx.world = _get_world_root()
	ctx.node = node
	ctx.stats = stats
	ctx.rank = maxi(1, GameState.get_skill_rank(skill_id))
	ctx.power = float(paid["power"])
	ctx.scale = (1.0 + float(ctx.rank - 1) * 0.25) * ctx.power * node.damage_multiplier
	ctx.origin = global_position + Vector2(0.0, -6.0)
	ctx.aim = _get_aim_dir()
	ctx.cursor = get_aim_point()

	if not SkillCaster.cast(ctx):
		passives.refund(paid)
		EventBus.toast_message.emit("Sin objetivo al alcance", Color("#FFD966"))
		return

	_facing = ctx.aim
	if skill_id != "orc_whirlwind" and ctx.pose != "":
		_trigger_action_anim(ctx.pose, ctx.pose_time, ctx.pose_squash)
	var cd: float = _effective_cooldown(node.cooldown)
	_durations[slot_idx] = cd
	var wait: float = SkillTuning.final_wait(cd, ctx.cooldown_cut, passives.arcane.after_cast(paid))
	_cooldowns[slot_idx] = minf(wait, SkillTuning.REFRESH_WAIT) if ctx.refresh_cooldown else wait
	_slot_skill_ids[active_idx] = skill_id
	EventBus.skill_cooldown_updated.emit(slot_idx, _cooldowns[slot_idx], cd)
	SpellTwin.note_cast(ctx)


# --- API para handlers de habilidades (src/entities/skills) ---------------------

func is_stealthed() -> bool:
	return _stealth_timer > 0.0 or _respawning


## Sigilo: los enemigos comunes pierden de vista al jugador y no recibe daño.
func enter_stealth(duration: float) -> void:
	_stealth_timer = duration


func break_stealth() -> void:
	_stealth_timer = 0.0


func is_dashing() -> bool:
	return _dash_timer > 0.0


## Deja listo el Impulso.
## Paso de la Muerte: el Impulso recién gastado vuelve en `seconds`.
func hasten_dash(seconds: float) -> void:
	_cooldowns[1] = minf(_cooldowns[1], seconds)
	_durations[1] = seconds
	EventBus.skill_cooldown_updated.emit(1, _cooldowns[1], seconds)


func reset_dash() -> void:
	_cooldowns[1] = 0.0
	EventBus.skill_cooldown_updated.emit(1, 0.0, _durations[1])


## Fotograma actual del cuerpo, para reflejos y estelas.
func current_texture() -> Texture2D:
	return _sprite.texture if _sprite != null else null


func is_facing_left() -> bool:
	return _facing_left


## Traslado instantáneo. El destino debe venir de last_walkable_*.
func teleport(target: Vector2) -> void:
	_ride = null
	_cancel_force_move()
	cancel_attack()
	_dash_timer = 0.0
	velocity = Vector2.ZERO
	global_position = target
	_invuln_timer = maxf(_invuln_timer, 0.15)


## Desplazamiento forzado (saltos y embestidas). El destino debe venir de last_walkable_*.
func force_move(target: Vector2, duration: float, arc_height: float, on_arrive: Callable) -> void:
	_ride = null
	cancel_attack()
	_body_push = Vector2.ZERO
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
		if _forced_arc > 0.0:
			Scenery.thump(global_position, 18.0)
		cb.call()


func _jump_height() -> float:
	if _forced_time <= 0.0:
		return _lift
	return _lift + sin((_forced_time / _forced_duration) * PI) * _forced_arc


# --- Subido a algo que se mueve (Expreso Errante) ---------------------------------

func board(ride: Node2D) -> void:
	_cancel_force_move()
	_dash_timer = 0.0
	_body_push = Vector2.ZERO
	velocity = Vector2.ZERO
	_ride = ride


func is_riding() -> bool:
	return is_instance_valid(_ride) and not _ride.is_queued_for_deletion()


func is_aboard(ride: Node2D) -> bool:
	return is_instance_valid(_ride) and _ride == ride


## Un paso del viaje. En marcha nada lo hiere, igual que en un salto.
func ride_along(at: Vector2, height: float, moving: bool) -> void:
	global_position = at
	_set_lift(height)
	if moving:
		_invuln_timer = maxf(_invuln_timer, 0.1)


## Se baja donde esté, siempre con sitio para el cuerpo.
func leave_ride() -> void:
	if not is_instance_valid(_ride):
		return
	_ride = null
	if is_inside_tree():
		global_position = footing(global_position)


func _set_lift(height: float) -> void:
	if _lift != height:
		_lift = height
		z_index = 1 if height > 0.0 else 0 # por delante de lo que lo lleva
		queue_redraw()


# --- Mesa de Moraga ---------------------------------------------------------------

## Salta al taburete y se queda sentado, sin armas en la mano, hasta stand_up().
func sit_down(at: Vector2, face_left: bool) -> void:
	if _seated:
		return
	_seated = true
	_seat_left = face_left
	_seat_from = global_position
	_whirlwind_timer = 0.0
	_stow_weapons(true)
	force_move(at, 0.26, 12.0, Callable())


func set_eating(on: bool) -> void:
	_eating = on and _seated
	_seat_time = 0.0


func is_seated() -> bool:
	return _seated


## Vuelve de un salto a donde estaba antes de sentarse.
func stand_up() -> void:
	if not _seated:
		return
	leave_seat()
	force_move(_seat_from, 0.22, 9.0, Callable())


## Deja el asiento sin moverse: al cambiar de zona ya no hay a dónde volver.
func leave_seat() -> void:
	if not _seated:
		return
	_seated = false
	_eating = false
	_cancel_force_move()
	_stow_weapons(false)


func _stow_weapons(stowed: bool) -> void:
	_main_hand_sprite.visible = _has_main_tex and not stowed
	_off_hand_sprite.visible = _has_off_tex and not stowed


func _tick_seated(delta: float) -> void:
	velocity = Vector2.ZERO
	_release_attack()
	_seat_time += delta
	_facing_left = _seat_left
	_sprite.flip_h = _seat_left
	_sprite.modulate = Color.WHITE
	_sprite.scale = _squash_scale
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0.0
	var anim: String = "eat" if _eating else "sit"
	_show_frame(anim, HeroMotion.loop_frame(anim, _seat_time))


## Último punto transitable en línea recta hacia target.
## body_clearance deja margen para el cuerpo del jugador (saltos y embestidas).
func last_walkable_towards(target: Vector2, body_clearance: bool) -> Vector2:
	return _march(global_position, target, 7.0 if body_clearance else 0.0)


func last_walkable_between(from: Vector2, target: Vector2) -> Vector2:
	return _march(from, target, 0.0)


## Hueco más cercano a un punto pisable donde cabe el cuerpo, sin cruzar muros.
func footing(at: Vector2) -> Vector2:
	var zone: ZoneData = _zone()
	if zone == null or _has_room(zone, at, 7.0):
		return at
	for r: float in [4.0, 8.0, 12.0, 16.0]:
		for k: int in range(8):
			var p: Vector2 = at + Vector2.from_angle(TAU * float(k) / 8.0) * r
			if _has_room(zone, p, 7.0) and last_walkable_between(at, p) == p:
				return p
	return at


func _zone() -> ZoneData:
	var wr: Node = _get_world_root()
	return wr.call("get_current_zone") as ZoneData if wr != null else null


static func _has_room(zone: ZoneData, p: Vector2, margin: float) -> bool:
	for off: Vector2 in [Vector2(margin, -2.0), Vector2(-margin, -2.0), Vector2(0.0, margin - 2.0), Vector2(0.0, -margin - 2.0)]:
		var t: Vector2i = zone.world_to_tile(p + off)
		if not zone.is_walkable(t.x, t.y):
			return false
	return true


func _march(from: Vector2, target: Vector2, margin: float) -> Vector2:
	var zone: ZoneData = _zone()
	if zone == null:
		return target
	var best: Vector2 = from
	var steps: int = maxi(1, int(ceil(from.distance_to(target) / 4.0)))
	for i: int in range(1, steps + 1):
		var p: Vector2 = from.lerp(target, float(i) / float(steps))
		var here: Vector2i = zone.world_to_tile(p)
		if not zone.is_walkable(here.x, here.y):
			break
		if margin <= 0.0 or _has_room(zone, p, margin):
			best = p
	return best


## Fija la espera de una habilidad, esté equipada o guardada.
func set_skill_cooldown(skill_id: String, seconds: float) -> void:
	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		if GameState.skill_tree.get_equipped_skill_id(i) == skill_id:
			_cooldowns[FIRST_SKILL + i] = maxf(0.0, seconds)
			EventBus.skill_cooldown_updated.emit(FIRST_SKILL + i, _cooldowns[FIRST_SKILL + i], _durations[FIRST_SKILL + i])
			return
	_parked_cooldowns[skill_id] = maxf(0.0, seconds)


## Espera completa de una habilidad con la reducción actual.
func full_skill_cooldown(skill_id: String) -> float:
	return _effective_cooldown(SkillTreeDatabase.get_node(skill_id).cooldown)


## Resta segundos a la espera de todas las habilidades.
func cut_skill_cooldowns(seconds: float) -> void:
	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		if _cooldowns[FIRST_SKILL + i] > 0.0:
			_cooldowns[FIRST_SKILL + i] = maxf(0.0, _cooldowns[FIRST_SKILL + i] - seconds)
			EventBus.skill_cooldown_updated.emit(FIRST_SKILL + i, _cooldowns[FIRST_SKILL + i], _durations[FIRST_SKILL + i])
	for id: String in _parked_cooldowns:
		_parked_cooldowns[id] = maxf(0.0, float(_parked_cooldowns[id]) - seconds)


## Pose propia de una habilidad. Con swing, el arma acompaña el gesto hacia dir.
func play_skill_pose(anim: String, duration: float, squash: Vector2, swing: bool = false, dir: Vector2 = Vector2.RIGHT) -> void:
	if _respawning or _whirlwind_timer > 0.0:
		return
	if swing:
		_attack_anim = anim
		_swing_slot = MAIN
		_swing_flies = false
		_swing_aim_dir = dir
		_swing_duration = duration
		_swing_timer = duration
	_trigger_action_anim(anim, duration, squash)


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

func start_whirlwind(radius: float, dmg_mult: float, pull: bool = false) -> void:
	_whirlwind_pull = pull
	_whirlwind_hits_left = 5 if pull else 4
	_whirlwind_timer = 0.24 * float(_whirlwind_hits_left)
	_whirlwind_pulse_timer = 0.0
	_whirlwind_dmg_mult = dmg_mult
	_whirlwind_radius = radius
	_trigger_action_anim("attack", _whirlwind_timer, Vector2(1.16, 0.90))


func start_warcry(duration: float = 6.0) -> void:
	_warcry_duration = duration
	_warcry_timer = duration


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
	VfxForge.play("dust", global_position, {"ramp": "dust", "radius": _whirlwind_radius * 0.9, "amount": 7, "life": 0.36, "ground": true})
	if _whirlwind_hits_left < 3:
		SoundManager.play_sfx("sk_whirl_spin", 0.10, -8.0)

	var stats: ComputedStats = GameState.computed_stats
	var phys_mult: float = get_phys_damage_mult()
	var base_dmg: float = 16.0
	if stats != null:
		base_dmg = (12.0 + stats.physical_damage * 1.23) * _whirlwind_dmg_mult * phys_mult

	var hit_any: bool = false
	Scenery.area(global_position, _whirlwind_radius)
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
			if _whirlwind_pull and not enemy.is_in_group("boss"):
				enemy.set("_knockback", -push_dir * minf(170.0, dist * 5.0))
			VfxForge.play("drops", enemy.global_position + Vector2(0.0, -6.0), {"ramp": "blood", "aim": d1.orthogonal(), "radius": 16.0, "amount": 5, "life": 0.3})
			hit_any = true
			if dealt > 0.0 and stats != null and stats.life_leech > 0.0:
				apply_leech(dealt * stats.life_leech)

	if hit_any and wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", 1.7)


## Devuelve los enemigos alcanzados por los saltos (sin contar origin_target).
func trigger_chain_lightning(origin_target: Node2D, dmg: float, max_jumps: int) -> Array[Node2D]:
	var struck: Array[Node2D] = []
	if origin_target == null or not is_instance_valid(origin_target):
		return struck
	var points: Array[Vector2] = [global_position + Vector2(0.0, -8.0), origin_target.global_position + Vector2(0.0, -8.0)]
	var visited: Dictionary = {}
	visited[origin_target.get_instance_id()] = true
	var cur_pos: Vector2 = origin_target.global_position

	var blow: String = AttackSound.blow
	AttackSound.blow = "" # el arco suena a arco aunque salte de un golpe de arma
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
		struck.append(best)
		best.call("take_damage", dmg, GameEnums.DamageType.BIZARRE_TECH, false)
	AttackSound.blow = blow

	EngineerSkills.arc_fx(points)
	passives.on_tesla_arc(points.size() - 1)
	return struck


## Toda la curación continua (robo de vida, auras, suelos, tótem, almas) entra por aquí y comparte
## un tope por segundo: da igual a cuántos enemigos golpees. Devuelve la Vida ganada de verdad.
func apply_leech(heal_amount: float) -> float:
	var stats: ComputedStats = GameState.computed_stats
	if stats == null or heal_amount <= 0.0 or GameState.current_hp <= 0.0:
		return 0.0
	heal_amount = minf(heal_amount * passives.arcane.heal_mult(), passives.heal_room * stats.max_hp)
	var gained: float = minf(heal_amount, maxf(0.0, stats.max_hp - GameState.current_hp))
	var spilled: float = heal_amount - gained
	if not passives.overheal(spilled):
		spilled = 0.0
	passives.heal_room = maxf(0.0, passives.heal_room - (gained + spilled) / stats.max_hp)
	if gained > 0.0:
		_gain_hp(gained)
	return gained


## Curación única de una habilidad con espera larga: no pasa por el tope por segundo.
func heal_burst(ratio: float) -> void:
	_gain_hp(GameState.computed_stats.max_hp * ratio)


func _gain_hp(amount: float) -> void:
	var stats: ComputedStats = GameState.computed_stats
	GameState.current_hp = minf(stats.max_hp, GameState.current_hp + amount)
	EventBus.player_vitals_changed.emit(
		GameState.current_hp,
		stats.max_hp,
		GameState.current_mana,
		stats.max_mana,
		GameState.current_shield
	)


func _use_belt(belt_idx: int) -> void:
	var item: ItemInstance = GameState.inventory.get_item(belt_idx)
	var data: ItemData = item.base_data if item != null else null
	if GameState.use_belt_slot(belt_idx) and data != null:
		if data.heal_hp > 0.0:
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "+%d Vida poco a poco" % roundi(data.heal_hp), Color("#7CFF9E"))
		elif data.restore_mana > 0.0:
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "+%d Maná poco a poco" % roundi(data.restore_mana), Color("#63B3FF"))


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
	if raw_amount <= 0.0: # Mal de Ojo: el golpe no llega
		passives.show_miss()
		return
	if passives.try_guard():
		_invuln_timer = 0.25
		return
	if passives.try_decoy(raw_amount, damage_type):
		_invuln_timer = 0.35
		return
	raw_amount = passives.cap_hit(raw_amount, damage_type)
	if passives.try_dodge():
		_invuln_timer = 0.18
		_cooldowns[1] = 0.0
		EventBus.skill_cooldown_updated.emit(1, 0.0, _durations[1])
		EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -18.0), "¡Esquiva!", Color("#48E59B"))
		return
	_invuln_timer = 0.18
	_flash_timer = 0.14
	_squash_scale = Vector2(1.18, 0.84)
	_hurt_timer = HURT_TIME
	_recoil = Vector2(1.0 if _facing_left else -1.0, 0.0) * 3.0
	var shield_before: float = GameState.current_shield
	var taken: float = GameState.damage_player(raw_amount * passives.incoming_mult(), damage_type)
	if taken <= 0.0:
		return
	# Cuanto más duele, más respiro deja: dos impactos a la vez no se suman.
	var weight: float = taken / GameState.computed_stats.max_hp
	_invuln_timer = 0.55 if weight >= 0.20 else (0.35 if weight >= 0.08 else 0.18)
	passives.fight_timer = PlayerPassives.FIGHT_TIME
	passives.hold_undying(taken)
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
		EventBus.player_died.emit()
		_death_timer = DEATH_TIME
		leave_ride()
		_set_lift(0.0)
		_cancel_force_move()
		cancel_attack()
		_body_push = Vector2.ZERO
		_dash_timer = 0.0
		_whirlwind_timer = 0.0
		_action_anim_timer = 0.0
		_swing_timer = 0.0
		_release_attack()
