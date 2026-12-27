class_name WorldRoot
extends Node2D

## Taburetes respecto a la base de la mesa: dos a los lados y dos detrás.
const SEATS: Array[Vector2] = [Vector2(-38, -6), Vector2(38, -6), Vector2(-13, -33), Vector2(13, -33)]
const PLAYER_SCENE: PackedScene = preload("res://src/entities/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://src/entities/enemy.tscn")
const BOSS_SCENE: PackedScene = preload("res://src/entities/boss.tscn")
const TURRET_SCENE: PackedScene = preload("res://src/entities/turret.tscn")
const SHADOW_CLONE_SCENE: PackedScene = preload("res://src/entities/shadow_clone.tscn")
const LOOT_DROP_SCENE: PackedScene = preload("res://src/entities/loot_drop.tscn")
const HUD_PATH: String = "res://src/ui/hud.tscn"
## Enemigos lejanos: se duermen pasada SLEEP_DIST y despiertan por debajo de WAKE_DIST (px).
## Media diagonal de pantalla son 367 px, así que nunca se ve a uno despertar.
const SLEEP_DIST: float = 700.0
const WAKE_DIST: float = 620.0
const SLEEP_CHECK: float = 0.2
## Con un jefe despierto más cerca que esto no se abre el portal al Bastión.
const BOSS_BLOCK: float = 560.0

## En lugar del índice de un lugar de interés: este enemigo es el guardián de la zona.
const GUARDIAN: int = -2

var current_zone: ZoneData = null
## Lo que se conserva entre zonas hasta la siguiente salida del Bastión.
var expedition: Expedition = Expedition.new()
var pois: PoiDirector = null

var _zone_renderer: ZoneRenderer = null
var _y_sort_world: Node2D = null
var _ambient_particles: _AmbientParticles = null
var _effects_layer: Node2D = null
var _death_fx: DeathFx = null
var _player: Player = null
var _camera: Camera2D = null
var _hud: CanvasLayer = null

var _dynamic_entities: Array[Node] = []
var _shake_strength: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _shake_kick: Vector2 = Vector2.ZERO
var _shake_phase: float = 0.0
var _last_reveal_tile: Vector2i = Vector2i(-999, -999)
var _transition_queued: bool = false
var _transition: ZoneTransition = null
var _hazards: ZoneHazards = null
var _dark: CaveDark = null
var _sleep_timer: float = 0.0
var _spawn_point: Vector2 = Vector2.ZERO
var _portal_cast: PortalCast = null
var _portal_node: TownPortal = null
## Un cofre se está abriendo porque lo abrió un compañero: no hay que volver a avisar.
var _chest_echo: bool = false


class _AmbientParticles:
	extends Node2D

	var _particles: Array[Dictionary] = []
	var _zone_kind: int = GameEnums.ZoneType.HUB
	var _center_pos: Vector2 = Vector2.ZERO
	var _bounds_size: Vector2 = Vector2(520.0, 320.0)
	var _time: float = 0.0

	func _ready() -> void:
		z_index = 18

	func set_view(center: Vector2, view_size: Vector2) -> void:
		_center_pos = center
		if view_size.x > 16.0 and view_size.y > 16.0:
			_bounds_size = view_size + Vector2(64.0, 64.0)

	func configure(zone_type: int, view_center: Vector2, view_size: Vector2) -> void:
		_zone_kind = zone_type
		set_view(view_center, view_size)
		_particles.clear()
		var count: int = 38 if zone_type == GameEnums.ZoneType.HUB else (46 if zone_type == GameEnums.ZoneType.OVERWORLD else (52 if zone_type == GameEnums.ZoneType.ASHEN_FOUNDRY or zone_type == GameEnums.ZoneType.CRYSTAL_GLACIER else 42))
		var palette: Array[Color] = []
		match zone_type:
			GameEnums.ZoneType.HUB:
				palette = [Color("#FFF3A8"), Color("#FFD966"), Color("#FFEAA0")]
			GameEnums.ZoneType.OVERWORLD:
				palette = [Color("#42F5E6"), Color("#7CFF9E"), Color("#FFB84D"), Color("#8EE8D8")]
			GameEnums.ZoneType.ASHEN_FOUNDRY:
				palette = [Color("#FF6B2E"), Color("#FFB347"), Color("#FF3D1F"), Color("#8A7C78")]
			GameEnums.ZoneType.CRYSTAL_GLACIER:
				palette = [Color("#A6F0FF"), Color("#E8FAFF"), Color("#63C5FF"), Color("#C4B5FD")]
			GameEnums.ZoneType.VOLT_MARSH:
				palette = [Color("#C8F046"), Color("#8FBF3A"), Color("#5FD0B0"), Color("#F6FFD0")]
			GameEnums.ZoneType.BONE_CLOCKWORK:
				palette = [Color("#E8D9B0"), Color("#C9B78C"), Color("#FFB347"), Color("#A8987A")]
			GameEnums.ZoneType.ASHFROST_PASS:
				palette = [Color("#CFE6F5"), Color("#8EA8BC"), Color("#FF8844"), Color("#B8C4CE")]
			GameEnums.ZoneType.DROWNED_RAILS:
				palette = [Color("#6FC2A8"), Color("#A8D8C8"), Color("#E8B85A"), Color("#4B7C78")]
			_:
				palette = [Color("#42F5E6"), Color("#AFFFF8"), Color("#B46BFF"), Color("#E28EFF")]

		var half_w: float = _bounds_size.x * 0.5
		var half_h: float = _bounds_size.y * 0.5
		for i: int in range(count):
			var col: Color = palette[i % palette.size()]
			var vel: Vector2 = Vector2.ZERO
			var sz: float = 1.2
			var base_a: float = 0.55
			var is_spark: bool = false
			match zone_type:
				GameEnums.ZoneType.HUB:
					vel = Vector2(randf_range(-5.0, 5.0), randf_range(-14.0, -6.0))
					sz = randf_range(1.0, 2.0)
					base_a = randf_range(0.32, 0.68)
				GameEnums.ZoneType.OVERWORLD:
					vel = Vector2(randf_range(6.0, 15.0), randf_range(-8.0, 5.0))
					sz = randf_range(1.1, 2.1)
					base_a = randf_range(0.28, 0.62)
				GameEnums.ZoneType.ASHEN_FOUNDRY:
					is_spark = (i % 4) != 3
					vel = Vector2(randf_range(-10.0, 14.0), randf_range(-42.0, -18.0) if is_spark else randf_range(-14.0, -5.0))
					sz = randf_range(0.9, 1.5) if is_spark else randf_range(1.3, 2.2)
					base_a = randf_range(0.45, 0.88) if is_spark else randf_range(0.24, 0.48)
				GameEnums.ZoneType.CRYSTAL_GLACIER:
					is_spark = (i % 5) == 0
					vel = Vector2(randf_range(-12.0, -3.0), randf_range(8.0, 22.0))
					sz = randf_range(1.0, 1.9) if not is_spark else randf_range(1.1, 1.6)
					base_a = randf_range(0.36, 0.78)
				GameEnums.ZoneType.VOLT_MARSH:
					# Luciérnagas que vagan y alguna chispa
					is_spark = (i % 7) == 0
					vel = Vector2(randf_range(-9.0, 9.0), randf_range(-7.0, 5.0))
					sz = randf_range(1.0, 1.4) if is_spark else randf_range(1.0, 1.9)
					base_a = randf_range(0.34, 0.76)
				GameEnums.ZoneType.BONE_CLOCKWORK:
					# Polvo de hueso que cae y ascuas de latón que suben
					is_spark = (i % 6) == 2
					vel = Vector2(randf_range(-5.0, 5.0), randf_range(-26.0, -12.0) if is_spark else randf_range(5.0, 13.0))
					sz = randf_range(0.8, 1.3) if is_spark else randf_range(0.9, 1.8)
					base_a = randf_range(0.40, 0.75) if is_spark else randf_range(0.18, 0.42)
				GameEnums.ZoneType.ASHFROST_PASS:
					# Copos de ceniza helada que caen en diagonal y alguna brasa viva que sube
					is_spark = (i % 5) == 2
					vel = Vector2(randf_range(-16.0, -6.0), randf_range(-28.0, -14.0) if is_spark else randf_range(8.0, 18.0))
					sz = randf_range(0.9, 1.4) if is_spark else randf_range(1.1, 2.0)
					base_a = randf_range(0.45, 0.85) if is_spark else randf_range(0.26, 0.58)
				GameEnums.ZoneType.DROWNED_RAILS:
					# Niebla húmeda verdosa y destellos de semáforo sobre las vías
					is_spark = (i % 6) == 3
					vel = Vector2(randf_range(4.0, 12.0), randf_range(-6.0, 4.0))
					sz = randf_range(0.9, 1.4) if is_spark else randf_range(1.2, 2.2)
					base_a = randf_range(0.38, 0.78) if is_spark else randf_range(0.20, 0.44)
				_:
					is_spark = (i % 2) == 0
					vel = Vector2(randf_range(-12.0, 12.0), randf_range(-34.0, -16.0) if is_spark else randf_range(-20.0, -9.0))
					sz = randf_range(0.9, 1.5) if is_spark else randf_range(1.2, 2.2)
					base_a = randf_range(0.42, 0.85)
			_particles.append({
				"pos": _center_pos + Vector2(randf_range(-half_w, half_w), randf_range(-half_h, half_h)),
				"vel": vel,
				"phase": randf_range(0.0, TAU),
				"speed": randf_range(1.6, 3.8),
				"size": sz,
				"color": col,
				"alpha": base_a,
				"spark": is_spark,
			})
		queue_redraw()

	func _process(delta: float) -> void:
		if _particles.is_empty():
			return
		_time += delta
		var min_x: float = _center_pos.x - _bounds_size.x * 0.5
		var max_x: float = _center_pos.x + _bounds_size.x * 0.5
		var min_y: float = _center_pos.y - _bounds_size.y * 0.5
		var max_y: float = _center_pos.y + _bounds_size.y * 0.5
		var span_x: float = maxf(1.0, max_x - min_x)
		var span_y: float = maxf(1.0, max_y - min_y)

		for i: int in range(_particles.size()):
			var p: Dictionary = _particles[i]
			var ppos: Vector2 = p["pos"] as Vector2
			var pvel: Vector2 = p["vel"] as Vector2
			var ph: float = float(p["phase"])
			var sway_amp: float = 9.0 if _zone_kind == GameEnums.ZoneType.CRYSTAL_GLACIER else (8.0 if _zone_kind == GameEnums.ZoneType.OVERWORLD else 4.5)
			var sway_x: float = sin(_time * 1.4 + ph) * sway_amp
			ppos += Vector2(pvel.x + sway_x, pvel.y) * delta

			if ppos.x < min_x:
				ppos.x += span_x
			elif ppos.x > max_x:
				ppos.x -= span_x
			if ppos.y < min_y:
				ppos.y += span_y
			elif ppos.y > max_y:
				ppos.y -= span_y
			p["pos"] = ppos
			_particles[i] = p
		queue_redraw()

	func _draw() -> void:
		for p: Dictionary in _particles:
			var ppos: Vector2 = p["pos"] as Vector2
			var col: Color = p["color"] as Color
			var sz: float = float(p["size"])
			var ph: float = float(p["phase"])
			var sp: float = float(p["speed"])
			var base_a: float = float(p["alpha"])
			var is_spark: bool = bool(p["spark"])
			var twinkle: float = 0.55 + 0.45 * sin(_time * sp + ph)
			if is_spark:
				twinkle = 0.28 if sin(_time * 14.0 + ph) < 0.0 else 1.0
			var a: float = base_a * twinkle
			if a <= 0.03:
				continue
			draw_circle(ppos, sz * 2.1, Color(col.r, col.g, col.b, a * 0.24))
			if is_spark:
				draw_rect(Rect2(ppos - Vector2(sz * 0.5, sz * 1.2), Vector2(sz, sz * 2.4)), Color(col.r, col.g, col.b, a))
			else:
				draw_circle(ppos, sz, Color(col.r, col.g, col.b, a))


class _BlastVisual:
	extends Node2D

	var radius: float = 48.0
	var color: Color = Color.WHITE
	var duration: float = 0.34
	var is_arcane: bool = false
	var _elapsed: float = 0.0

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		var cur_r: float = radius * lerpf(0.18, 1.0, ease_t)
		var fade: float = 1.0 - t

		draw_circle(Vector2.ZERO, cur_r, Color(color.r, color.g, color.b, 0.24 * fade))
		draw_arc(Vector2.ZERO, cur_r, 0.0, TAU, 28, Color(color.r, color.g, color.b, 0.90 * fade), 2.2 * (0.5 + 0.5 * fade))
		if is_arcane:
			var inner_r: float = cur_r * 0.66
			draw_arc(Vector2.ZERO, inner_r, 0.0, TAU, 24, Color(0.92, 0.98, 1.0, 0.78 * fade), 1.4)
			for i: int in range(8):
				var ang: float = (TAU / 8.0) * float(i) + t * 0.6
				var p0: Vector2 = Vector2(cos(ang), sin(ang)) * (inner_r * 0.45)
				var p1: Vector2 = Vector2(cos(ang), sin(ang)) * (cur_r * 1.05)
				draw_line(p0, p1, Color(0.88, 0.96, 1.0, 0.65 * fade), 1.2)
		else:
			draw_circle(Vector2.ZERO, cur_r * 0.45, Color(1.0, 1.0, 1.0, 0.20 * fade))


func _ready() -> void:
	add_to_group("world_root")
	RenderingServer.set_default_clear_color(Color("#0E0C16"))

	_zone_renderer = ZoneRenderer.new()
	_zone_renderer.name = "ZoneRenderer"
	add_child(_zone_renderer)

	_hazards = ZoneHazards.new()
	_hazards.name = "ZoneHazards"
	add_child(_hazards)

	_y_sort_world = Node2D.new()
	_y_sort_world.name = "YSortWorld"
	_y_sort_world.y_sort_enabled = true
	add_child(_y_sort_world)

	_ambient_particles = _AmbientParticles.new()
	_ambient_particles.name = "AmbientParticles"
	add_child(_ambient_particles)

	_dark = CaveDark.new()
	_dark.name = "CaveDark"
	add_child(_dark)

	_effects_layer = Node2D.new()
	_effects_layer.name = "EffectsLayer"
	_effects_layer.z_index = 20
	add_child(_effects_layer)

	_death_fx = DeathFx.new()
	_death_fx.name = "DeathFx"
	_death_fx.shake_requested.connect(add_shake)
	add_child(_death_fx)

	_player = PLAYER_SCENE.instantiate() as Player
	_player.name = "Player"
	_y_sort_world.add_child(_player)

	_camera = Camera2D.new()
	_camera.name = "MainCamera"
	_camera.enabled = true
	_camera.position_smoothing_enabled = false
	add_child(_camera)

	pois = PoiDirector.new(self)
	pois.name = "PoiDirector"
	add_child(pois)

	_portal_cast = PortalCast.new()
	_portal_cast.name = "PortalCast"
	_portal_cast.finished.connect(open_town_portal)
	_portal_cast.broken.connect(func() -> void: EventBus.toast_message.emit("Portal interrumpido", Color("#FF8A94")))
	add_child(_portal_cast)

	_transition = ZoneTransition.new()
	_transition.name = "ZoneTransition"
	add_child(_transition)

	if ResourceLoader.exists(HUD_PATH):
		var hud_packed: PackedScene = load(HUD_PATH) as PackedScene
		if hud_packed != null:
			_hud = hud_packed.instantiate() as CanvasLayer
			if _hud != null:
				_hud.name = "HUD"
				add_child(_hud)

	if not EventBus.zone_transition_requested.is_connected(_on_zone_transition_requested):
		EventBus.zone_transition_requested.connect(_on_zone_transition_requested)
	if not EventBus.floating_text_requested.is_connected(_on_floating_text_requested):
		EventBus.floating_text_requested.connect(_on_floating_text_requested)
	if not EventBus.town_portal_requested.is_connected(_on_town_portal_requested):
		EventBus.town_portal_requested.connect(_on_town_portal_requested)

	var start_zone: String = GameState.current_zone_id if GameState.current_zone_id != "" else "hub"
	load_zone(start_zone, "default")


func _exit_tree() -> void:
	if EventBus.zone_transition_requested.is_connected(_on_zone_transition_requested):
		EventBus.zone_transition_requested.disconnect(_on_zone_transition_requested)
	if EventBus.floating_text_requested.is_connected(_on_floating_text_requested):
		EventBus.floating_text_requested.disconnect(_on_floating_text_requested)
	if EventBus.town_portal_requested.is_connected(_on_town_portal_requested):
		EventBus.town_portal_requested.disconnect(_on_town_portal_requested)


func get_player() -> Player:
	return _player


func get_current_zone() -> ZoneData:
	return current_zone


func get_effects_layer() -> Node2D:
	return _effects_layer


func is_ui_blocking_attack() -> bool:
	if _hud != null and _hud.has_method("is_modal_open"):
		return bool(_hud.call("is_modal_open"))
	return false


func add_shake(strength: float, dir: Vector2 = Vector2.ZERO) -> void:
	# Tope estricto y sin suma acumulativa: 30 enemigos a la vez nunca marean la cámara.
	var capped: float = clampf(strength, 0.0, 7.5)
	if capped <= 0.01:
		return
	var take_lead: bool = capped >= _shake_strength * 0.85
	_shake_strength = maxf(_shake_strength, capped)
	if dir.length_squared() > 0.01 and take_lead:
		_shake_dir = dir.normalized()
		_shake_kick = _shake_dir * minf(capped * 0.95, 5.5)
		_shake_phase = 0.0
	elif take_lead:
		_shake_dir = Vector2.ZERO


func _process(delta: float) -> void:
	if current_zone != null and _player != null and is_instance_valid(_player):
		var ptile: Vector2i = current_zone.world_to_tile(_player.global_position)
		if ptile != _last_reveal_tile:
			_last_reveal_tile = ptile
			current_zone.reveal_around(ptile, 9)

	_sleep_timer -= delta
	if _sleep_timer <= 0.0:
		_sleep_timer = SLEEP_CHECK
		_update_enemy_sleep()

	_update_camera(delta)
	if _ambient_particles != null and _camera != null:
		_ambient_particles.set_view(_camera.global_position, get_viewport_rect().size)


## Apaga a los enemigos lejanos y enciende a los que se acercan. Los jefes no duermen; tampoco quien
## arrastre un efecto de daño o de control. En una sala cuenta el jugador más cercano.
func _update_enemy_sleep() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null:
			continue
		var asleep: bool = enemy.process_mode == Node.PROCESS_MODE_DISABLED
		var limit: float = WAKE_DIST if asleep else SLEEP_DIST
		var far: bool = Targets.nearest_sq(get_tree(), enemy.global_position) > limit * limit and not enemy.status.any_active()
		if far != asleep:
			enemy.process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
			enemy.visible = not far


func _compute_camera_target() -> Vector2:
	if _player == null or not is_instance_valid(_player):
		return Vector2.ZERO
	var target: Vector2 = _player.global_position + Vector2(0.0, -6.0)
	if current_zone != null:
		var map_w: float = float(current_zone.width * ZoneData.TILE_SIZE)
		var map_h: float = float(current_zone.height * ZoneData.TILE_SIZE)
		var vp_size: Vector2 = get_viewport_rect().size
		if map_w <= vp_size.x:
			target.x = map_w * 0.5
		else:
			target.x = clampf(target.x, vp_size.x * 0.5, map_w - vp_size.x * 0.5)
		if map_h <= vp_size.y:
			target.y = map_h * 0.5
		else:
			target.y = clampf(target.y, vp_size.y * 0.5, map_h - vp_size.y * 0.5)
	return target


func _update_camera(delta: float) -> void:
	if _camera == null or _player == null or not is_instance_valid(_player):
		return

	var target: Vector2 = _compute_camera_target()
	var weight: float = clampf(delta * 9.0, 0.0, 1.0)
	_camera.global_position = _camera.global_position.lerp(target, weight)

	if _shake_strength > 0.06 or _shake_kick.length_squared() > 0.02:
		_shake_phase += delta * 58.0
		var off: Vector2 = _shake_kick
		if _shake_dir.length_squared() > 0.01:
			var side: Vector2 = _shake_dir.orthogonal()
			off += _shake_dir * (sin(_shake_phase) * _shake_strength * 0.55)
			off += side * (cos(_shake_phase * 1.37) * _shake_strength * 0.25)
		else:
			off += Vector2(
				randf_range(-_shake_strength, _shake_strength),
				randf_range(-_shake_strength, _shake_strength)
			)
		_camera.offset = off.round()
		_shake_kick *= exp(-22.0 * delta)
		_shake_strength *= exp(-18.0 * delta)
	else:
		_shake_strength = 0.0
		_shake_kick = Vector2.ZERO
		_shake_dir = Vector2.ZERO
		_camera.offset = Vector2.ZERO


func _on_zone_transition_requested(target_zone_id: String, spawn_tag: String) -> void:
	# Volver al Bastión tras morir no puede perderse aunque la pantalla aún se esté destapando
	if _transition_queued or (_transition != null and _transition.is_playing() and spawn_tag != "respawn"):
		return
	if spawn_tag == Expedition.PORTAL_TAG and not expedition.portal_links(current_zone.id, target_zone_id):
		return
	if not Expedition.can_enter(current_zone.id, target_zone_id, spawn_tag):
		return
	if Net.world.handle_travel(target_zone_id, spawn_tag):
		return
	depart(target_zone_id, spawn_tag)
	begin_travel(target_zone_id, spawn_tag)


## Reglas de la expedición al salir de una zona. La llama quien manda, una vez por viaje: salir del
## Bastión a pelear estrena mundo, y volver muerto deja sin portal de vuelta.
func depart(target_zone_id: String, spawn_tag: String) -> void:
	if Expedition.starts_with(current_zone.id, target_zone_id, spawn_tag):
		GameState.begin_expedition()
		expedition.portal = {}
		expedition.sync(Net.world.world_seed(), Net.world.world_expedition())
	elif spawn_tag == "respawn":
		expedition.portal = {}


func can_travel() -> bool:
	return not _transition_queued and not _transition.is_playing()


## Corre la cortina y carga la zona. En una sala lo decide NetWorld para todo el grupo a la vez.
func begin_travel(target_zone_id: String, spawn_tag: String) -> void:
	_transition_queued = true
	if get_tree().paused and not _transition.is_playing():
		get_tree().paused = false # alguien entró en la sala con el menú de pausa abierto
	# "respawn" al morir, "default" al viajar desde un punto de control, "from_*" por un portal
	var kind: String = "death" if spawn_tag == "respawn" else ("waypoint" if spawn_tag == "default" else "portal")
	_transition.play(target_zone_id, kind, _perform_zone_transition.bind(target_zone_id, spawn_tag))


func _perform_zone_transition(target_zone_id: String, spawn_tag: String) -> void:
	_transition_queued = false
	load_zone(target_zone_id, spawn_tag)


func load_zone(zone_id: String, spawn_tag: String = "default") -> void:
	_remember_zone()
	expedition.sync(Net.world.world_seed(), Net.world.world_expedition())
	var memory: ZoneMemory = expedition.open_zone(zone_id, Net.world.zone_level(zone_id))
	current_zone = memory.zone
	var returning: bool = memory.visited

	GameState.discover_zone(current_zone.id)
	GameState.current_zone_id = current_zone.id

	Net.world.zone_clearing()
	_portal_cast.stop()
	_clear_dynamic_entities()
	_zone_renderer.build_zone(current_zone, _y_sort_world)

	var spawn_world: Vector2 = _arrival(spawn_tag)
	if _player != null:
		_player.leave_seat()
		_player.global_position = spawn_world
		_player.velocity = Vector2.ZERO
		if _player.is_down():
			_player.revive(spawn_world)
		elif returning and memory.is_wild():
			_player.set("_invuln_timer", 1.5) # puede haber alguien esperando donde lo dejaste
	_spawn_point = current_zone.tile_to_world(_resolve_spawn_tile(current_zone, "default" if spawn_tag == Expedition.PORTAL_TAG else spawn_tag))
	if spawn_tag == Expedition.PORTAL_TAG and current_zone.id != "hub":
		expedition.portal = {} # la vuelta lo gasta
	if _camera != null:
		_camera.global_position = _compute_camera_target()
		_camera.offset = Vector2.ZERO
	if _ambient_particles != null:
		var view_center: Vector2 = _camera.global_position if _camera != null else spawn_world
		_ambient_particles.configure(current_zone.zone_type, view_center, get_viewport_rect().size)

	_spawn_interactables(current_zone)
	pois.build(memory)
	_refresh_portal()
	if not Net.is_client(): # al invitado se los manda el anfitrión
		if returning:
			for f: Dictionary in memory.foes:
				var foe: Enemy = spawn_enemy(str(f["type"]), f["pos"] as Vector2, int(f["level"]), bool(f["champion"]), int(f["poi"]))
				foe.hp = maxf(1.0, foe.max_hp * float(f["health"]))
			pois.resume()
		else:
			_spawn_enemy_packs(current_zone, memory.level)
			if memory.has_guardian() and not memory.guardian_dead:
				spawn_guardian(current_zone.tile_to_world(current_zone.guardian_tile), memory.level)
			pois.populate()
	memory.foes.clear()
	memory.visited = true
	_spawn_boss_if_needed(current_zone, memory.level)
	_restore_loot(memory)
	_hazards.build(current_zone, memory.level)
	_dark.build(current_zone)
	_update_enemy_sleep()

	_last_reveal_tile = current_zone.world_to_tile(spawn_world)
	current_zone.reveal_around(_last_reveal_tile, 9)

	if _hud != null and _hud.has_method("bind_world"):
		_hud.call("bind_world", current_zone, _player, memory)

	EventBus.zone_changed.emit(current_zone.id, current_zone.display_name)
	Net.world.zone_loaded()


# --- Memoria de la expedición -------------------------------------------------------------

func current_memory() -> ZoneMemory:
	return expedition.memory(current_zone.id) if current_zone != null else null


## Apunta cómo queda la zona antes de salir. El jefe no se guarda a medias: o cayó o vuelve entero,
## y con él se van los esbirros que hubiera llamado.
func _remember_zone() -> void:
	var memory: ZoneMemory = current_memory()
	if memory == null or memory.zone != current_zone or not memory.is_wild():
		return
	var minions: Array = []
	for b: Node in get_tree().get_nodes_in_group("boss"):
		minions.append_array(b.get("_minions") as Array)
	memory.foes.clear()
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		var e: Enemy = n as Enemy
		if e == null or e.puppet or e.is_queued_for_deletion() or e.hp <= 0.0 or minions.has(e):
			continue
		memory.foes.append({
			"type": e.enemy_type, "level": e.enemy_level, "champion": e.is_champion, "health": e.hp / maxf(1.0, e.max_hp),
			"pos": e.global_position, "poi": GUARDIAN if e.is_guardian() else int(e.get_meta("poi", -1)),
		})
	var drops: Array[Dictionary] = []
	for n: Node in get_tree().get_nodes_in_group("loot_drops"):
		if not n.is_queued_for_deletion():
			drops.append({"item": n.get("item"), "shards": n.get("shards_amount"), "pos": (n as Node2D).global_position})
	memory.keep_loot(drops)


func _restore_loot(memory: ZoneMemory) -> void:
	for d: Dictionary in memory.loot:
		var drop: LootDrop = LOOT_DROP_SCENE.instantiate() as LootDrop
		if d["item"] != null:
			drop.setup_item(d["item"] as ItemInstance, d["pos"] as Vector2)
		else:
			drop.setup_shards(int(d["shards"]), d["pos"] as Vector2)
		drop.set("_land_offset", Vector2.ZERO) # ya cayó: ni salta ni se desplaza
		_y_sort_world.add_child(drop)
		_dynamic_entities.append(drop)
	memory.loot.clear()


## Lo que un invitado necesita para ver la zona como la tiene el anfitrión.
func net_zone_state() -> Dictionary:
	var opened := PackedInt32Array()
	for i: int in range(current_zone.chests.size()):
		if Net.world.opened_chests().has(current_zone.chest_key(current_zone.chests[i])):
			opened.append(i)
	var memory: ZoneMemory = current_memory()
	return {"chests": opened, "pois": pois.net_state(), "boss_dead": memory.boss_dead, "guardian_dead": memory.guardian_dead, "cave": memory.cave, "cleared": memory.cleared, "portal": expedition.portal}


func net_apply_zone_state(d: Dictionary) -> void:
	var memory: ZoneMemory = current_memory()
	if d.get("chests") is PackedInt32Array:
		for i: int in d["chests"] as PackedInt32Array:
			var chest: WorldInteractable = _chest_node(i)
			if chest != null and not chest.opened:
				Net.world.opened_chests()[str(chest.get_meta("chest_key"))] = true
				chest.setup(WorldInteractable.Kind.CHEST, "Cofre Ancestral", "chest_open")
				chest.opened = true
	if d.get("pois") is Array:
		pois.net_apply(d["pois"] as Array)
	memory.cleared = d.get("cleared") is bool and d["cleared"]
	memory.guardian_dead = d.get("guardian_dead") is bool and d["guardian_dead"]
	if d.get("cave") is int and memory.cave != ZoneMemory.Cave.NONE:
		memory.cave = clampi(d["cave"], ZoneMemory.Cave.UNSEEN, ZoneMemory.Cave.EXPLORED)
	if d.get("boss_dead") is bool and d["boss_dead"] and not memory.boss_dead:
		memory.boss_dead = true
		_spawn_boss_if_needed(current_zone, memory.level)
	set_portal(Expedition.clean_portal(d.get("portal")), false)


# --- Portal al Bastión ----------------------------------------------------------------------

## Motivo por el que ahora no se puede abrir; "" si se puede.
func portal_block() -> String:
	if current_zone == null or ZoneRegistry.tier_of(current_zone.id) == 0:
		return "Ya estás en el Bastión"
	if _player.is_down():
		return "En el suelo no se abren portales"
	if not can_travel() or Net.world.is_leaving():
		return "Ya hay un viaje en marcha"
	return "Con un jefe despierto no hay quien abra un portal" if boss_awake_near(_player.global_position) else ""


func boss_awake_near(at: Vector2) -> bool:
	return get_tree().get_nodes_in_group("boss").any(func(b: Node) -> bool:
		return not b.is_queued_for_deletion() and b.get("_activated") == true and (b as Node2D).global_position.distance_to(at) < BOSS_BLOCK)


func _on_town_portal_requested() -> void:
	if _portal_cast.is_casting():
		return
	var why: String = portal_block()
	if why != "":
		EventBus.toast_message.emit(why, Color("#FF8A94"))
		return
	_portal_cast.start(_player)


## Abre el portal al lado del jugador, ya sin conjuro. En una sala lo decide el anfitrión.
func open_town_portal() -> void:
	var why: String = portal_block()
	if why != "":
		EventBus.toast_message.emit(why, Color("#FF8A94"))
		return
	var here: Vector2 = _player.global_position
	var at: Vector2 = here
	var room: float = -1.0
	# El lado con más sitio: pegado a otra cosa se pelearían por la tecla E
	for off: Vector2 in [Vector2(26, 0), Vector2(-26, 0), Vector2(0, -26), Vector2(0, 26), Vector2(18, 0), Vector2(-18, 0)]:
		var t: Vector2i = current_zone.world_to_tile(here + off)
		if not current_zone.is_walkable(t.x, t.y):
			continue
		var free: float = 40.0
		for n: Node in get_tree().get_nodes_in_group("interactables"):
			if n != _portal_node:
				free = minf(free, (n as Node2D).global_position.distance_to(here + off))
		if free > room:
			room = free
			at = here + off
	Net.world.share_portal({"zone": current_zone.id, "pos": here, "at": at, "owner": Net.my_id()})


## Pone, mueve o quita (con {}) el portal del grupo.
func set_portal(portal: Dictionary, fresh: bool = true) -> void:
	expedition.portal = portal
	_refresh_portal()
	if fresh and _portal_node != null:
		NetFx.local(func() -> void: spawn_burst(_portal_node.global_position + Vector2(0.0, -18.0), Color("#6CB8FF"), 33.0))
		SoundManager.play_sfx("portal", 0.05, -6.5)


func _refresh_portal() -> void:
	if is_instance_valid(_portal_node):
		_portal_node.queue_free()
	_portal_node = null
	if expedition.portal.is_empty():
		return
	var there: String = str(expedition.portal["zone"])
	if current_zone.id != there and current_zone.id != "hub":
		return
	_portal_node = TownPortal.new()
	_portal_node.setup("hub" if current_zone.id == there else there)
	_portal_node.position = expedition.portal["at"] as Vector2 if current_zone.id == there else hub_portal_spot()
	add_zone_node(_portal_node)


## Hueco despejado junto a la plaza del Bastión. Se busca, para no depender de cómo esté amueblado.
func hub_portal_spot() -> Vector2:
	var plaza: Vector2i = current_zone.fountain_tile
	var busy: Array[Vector2i] = [plaza, current_zone.waypoint_tile, current_zone.spawns["default"] as Vector2i]
	for p: Dictionary in current_zone.props + current_zone.portals:
		if not str(p.get("prop_id", "")).begins_with("decal_"):
			busy.append(p["tile"] as Vector2i)
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		if n != _portal_node and not n.is_queued_for_deletion():
			busy.append(current_zone.world_to_tile((n as Node2D).global_position))
	var want: Vector2i = plaza + Vector2i(-3, 4)
	for clearance: float in [2.6, 1.6]:
		var best := Vector2i(-1, -1)
		for y: int in range(plaza.y - 8, plaza.y + 9):
			for x: int in range(plaza.x - 8, plaza.x + 9):
				var t := Vector2i(x, y)
				if not current_zone.is_walkable(x, y) or not current_zone.is_walkable(x, y + 1) or busy.any(func(b: Vector2i) -> bool: return Vector2(b - t).length() < clearance):
					continue
				if best.x < 0 or (t - want).length_squared() < (best - want).length_squared():
					best = t
		if best.x >= 0:
			return current_zone.tile_to_world(best)
	return current_zone.tile_to_world(want)


## Dónde aparece el jugador. Por el portal, exactamente donde lo abrió; sus compañeros, alrededor.
func _arrival(spawn_tag: String) -> Vector2:
	if spawn_tag == Expedition.PORTAL_TAG and not expedition.portal.is_empty():
		if current_zone.id == "hub":
			return hub_portal_spot() + Vector2(0.0, 16.0)
		if current_zone.id == str(expedition.portal["zone"]):
			var at: Vector2 = expedition.portal["pos"] as Vector2
			return at if int(expedition.portal["owner"]) == Net.my_id() else walkable_near(at + Vector2.from_angle(float(Net.my_id() % 8) * TAU / 8.0) * 14.0, at)
	return current_zone.tile_to_world(_resolve_spawn_tile(current_zone, spawn_tag))


func _resolve_spawn_tile(zone: ZoneData, spawn_tag: String) -> Vector2i:
	if zone.spawns.has(spawn_tag):
		return zone.spawns[spawn_tag] as Vector2i
	if zone.spawns.has("default"):
		return zone.spawns["default"] as Vector2i
	return Vector2i(zone.width / 2, zone.height / 2)


func _compute_zone_level(zone_id: String) -> int:
	return Net.world.zone_level(zone_id)


func _zone_tier() -> int:
	return maxi(1, ZoneRegistry.tier_of(current_zone.id)) if current_zone != null else 1


func _clear_dynamic_entities() -> void:
	for node: Node in _dynamic_entities:
		if node != null and is_instance_valid(node):
			node.queue_free()
	_dynamic_entities.clear()

	if _effects_layer != null:
		for child: Node in _effects_layer.get_children():
			child.queue_free()
	if _death_fx != null:
		_death_fx.clear()


func _spawn_interactables(zone: ZoneData) -> void:
	if zone.merchant_tile.x >= 0:
		GameState.merchant.refresh_if_needed()
		_add_interactable(WorldInteractable.Kind.MERCHANT, "Comerciar", "npc_merchant", zone.tile_to_world(zone.merchant_tile))
	if zone.trainer_tile.x >= 0:
		_add_interactable(WorldInteractable.Kind.TRAINER, "Entrenar", "npc_trainer", zone.tile_to_world(zone.trainer_tile))

	if zone.codex_tile.x >= 0:
		_add_interactable(WorldInteractable.Kind.CODEX, "Códice", "codex_altar", zone.tile_to_world(zone.codex_tile))
	if zone.room_tile.x >= 0:
		_add_interactable(WorldInteractable.Kind.ROOM, "Sala cooperativa", "coop_altar", zone.tile_to_world(zone.room_tile))

	if zone.cook_tile.x >= 0:
		_add_interactable(WorldInteractable.Kind.COOK, "Cocinar", "npc_moraga", zone.tile_to_world(zone.cook_tile))
	if zone.table_tile.x >= 0:
		_spawn_table(zone.tile_to_world(zone.table_tile))
	if zone.juan_tile.x >= 0:
		_add_interactable(WorldInteractable.Kind.JUAN, "Encargos", "npc_juan", zone.tile_to_world(zone.juan_tile))

	if zone.waypoint_tile.x >= 0 and zone.waypoint_tile.y >= 0:
		_add_interactable(
			WorldInteractable.Kind.WAYPOINT,
			"Punto de Control",
			"waypoint",
			zone.tile_to_world(zone.waypoint_tile)
		)

	if zone.fountain_tile.x >= 0 and zone.fountain_tile.y >= 0:
		_add_interactable(
			WorldInteractable.Kind.FOUNTAIN,
			"Fuente de Vida",
			"fountain",
			zone.tile_to_world(zone.fountain_tile)
		)

	if zone.dispenser_tile.x >= 0 and zone.dispenser_tile.y >= 0:
		_add_interactable(
			WorldInteractable.Kind.DISPENSER,
			"Dispensador Bizarro (20 Esq.)",
			"dispenser",
			zone.tile_to_world(zone.dispenser_tile)
		)

	if zone.cave_tile.x >= 0:
		var below: String = ZoneRegistry.below(zone.id)
		_spawn_mouth(zone.cave_tile, below, ZoneLinks.tag_from(zone.id))
	for p_dict: Dictionary in zone.portals:
		if zone.underground: # de una caverna se sale por donde se entró, no por un portal
			_spawn_mouth(p_dict["tile"] as Vector2i, str(p_dict["target_zone"]), str(p_dict["target_spawn"]))
			continue
		var ptile: Vector2i = p_dict.get("tile", Vector2i.ZERO) as Vector2i
		var target_z: String = str(p_dict.get("target_zone", "hub"))
		var target_sp: String = str(p_dict.get("target_spawn", "default"))
		var lbl: String = str(p_dict.get("label", "Portal"))
		_add_interactable(
			WorldInteractable.Kind.PORTAL,
			lbl,
			"portal",
			zone.tile_to_world(ptile),
			target_z,
			target_sp
		)

	for ch_tile: Vector2i in zone.chests:
		var chest_key: String = zone.chest_key(ch_tile)
		var already_open: bool = Net.world.opened_chests().has(chest_key)
		var inter: WorldInteractable = _add_interactable(
			WorldInteractable.Kind.CHEST,
			"Cofre Ancestral",
			"chest_open" if already_open else "chest_closed",
			zone.tile_to_world(ch_tile)
		)
		inter.set_meta("chest_key", chest_key)
		inter.set_meta("chest_idx", zone.chests.find(ch_tile))
		if already_open:
			inter.opened = true
		else:
			inter.interacted.connect(_on_chest_opened)


func _spawn_mouth(tile: Vector2i, to: String, tag: String) -> void:
	var mouth := CaveMouth.new()
	mouth.setup(current_zone.id, to, tag)
	mouth.position = current_zone.tile_to_world(tile)
	add_zone_node(mouth)


func _spawn_table(at: Vector2) -> void:
	_add_interactable(WorldInteractable.Kind.TABLE, "Sentarse a comer", "prop_round_table", at)
	var tex: Texture2D = PixelArtFactory.get_sprite("prop_stool")
	for seat: Vector2 in SEATS:
		var stool := Sprite2D.new()
		stool.texture = tex
		stool.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		stool.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 3.0)
		stool.position = at + seat - Vector2(0.0, 1.0) # justo detrás de quien se siente
		_y_sort_world.add_child(stool)
		_dynamic_entities.append(stool)


## Sienta al jugador en el taburete libre más cercano. Falso si la zona no tiene mesa.
func seat_player() -> bool:
	if current_zone == null or current_zone.table_tile.x < 0 or _player.is_down():
		return false
	var table: Vector2 = current_zone.tile_to_world(current_zone.table_tile)
	var best: Vector2 = Vector2.INF
	for seat: Vector2 in SEATS:
		var at: Vector2 = table + seat
		var taken: bool = get_tree().get_nodes_in_group("remote_players").any(func(n: Node) -> bool: return (n as Node2D).global_position.distance_to(at) < 10.0)
		if not taken and _player.global_position.distance_to(at) < _player.global_position.distance_to(best):
			best = at
	if not best.is_finite():
		return false
	_player.sit_down(best, best.x > table.x)
	return true


func _add_interactable(
	kind: int,
	label_txt: String,
	sprite_id: String,
	world_pos: Vector2,
	target_z: String = "",
	target_sp: String = "default"
) -> WorldInteractable:
	var inter: WorldInteractable = WorldInteractable.new()
	inter.global_position = world_pos
	_y_sort_world.add_child(inter)
	inter.setup(kind, label_txt, sprite_id, target_z, target_sp)
	_dynamic_entities.append(inter)
	return inter


func _spawn_enemy_packs(zone: ZoneData, zone_level: int) -> void:
	for pack: Dictionary in zone.enemy_packs:
		var center_tile: Vector2i = pack.get("tile", Vector2i.ZERO) as Vector2i
		var is_champ_pack: bool = bool(pack.get("champion", false))
		var raw_types: Variant = pack.get("enemy_types", [])
		var center_world: Vector2 = zone.tile_to_world(center_tile)

		if raw_types is Array:
			var arr: Array = raw_types as Array
			for i: int in range(arr.size()):
				var etype: String = str(arr[i])
				var ang: float = (TAU / maxf(1.0, float(arr.size()))) * float(i) + randf_range(-0.3, 0.3)
				var dist: float = 0.0 if i == 0 else randf_range(12.0, 26.0)
				var pos: Vector2 = center_world + Vector2(cos(ang), sin(ang)) * dist
				var tile_check: Vector2i = zone.world_to_tile(pos)
				if not zone.is_walkable(tile_check.x, tile_check.y):
					pos = center_world
				var make_champ: bool = is_champ_pack and i == 0
				spawn_enemy(etype, pos, zone_level, make_champ)


func spawn_enemy(
	enemy_type: String,
	world_pos: Vector2,
	level: int,
	is_champion: bool = false,
	poi: int = -1
) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	if enemy == null:
		return null
	enemy.global_position = world_pos
	if poi >= 0:
		enemy.set_meta("poi", poi)
	_y_sort_world.add_child(enemy)
	enemy.setup(enemy_type, level, is_champion)
	if poi == GUARDIAN:
		enemy.make_guardian(ZoneRegistry.guardian_of(current_zone.id))
	ZoneDifficulty.apply(enemy, _zone_tier())
	Net.world.scale_foe(enemy, false)
	enemy.died.connect(_on_enemy_died)
	_dynamic_entities.append(enemy)
	Net.world.register(enemy)
	return enemy


## El guardián de una zona sin jefe: un campeón con ficha propia en ZoneRegistry.
func spawn_guardian(at: Vector2, level: int) -> Enemy:
	return spawn_enemy(str(ZoneRegistry.guardian_of(current_zone.id)["type"]), at, level, true, GUARDIAN)


## Marioneta de un enemigo o jefe que simula el anfitrión.
## d: [id, es jefe, tipo, nivel, campeón, vida máxima, vida, posición, lugar de interés, -1 o GUARDIAN]
func spawn_puppet(d: Array) -> Node2D:
	var foe: Node2D = null
	if bool(d[1]):
		var boss: BossEntity = BOSS_SCENE.instantiate() as BossEntity
		boss.puppet = true
		boss.setup(int(d[3]), str(d[2]))
		boss.boss_killed.connect(_on_boss_killed, CONNECT_DEFERRED)
		foe = boss
	else:
		var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
		enemy.puppet = true
		enemy.setup(str(d[2]), int(d[3]), bool(d[4]))
		if int(d[8]) == GUARDIAN:
			enemy.make_guardian(ZoneRegistry.guardian_of(current_zone.id))
		enemy.died.connect(_on_enemy_died)
		foe = enemy
	foe.set("net_id", int(d[0]))
	if int(d[8]) >= 0:
		foe.set_meta("poi", int(d[8]))
	foe.set("max_hp", maxf(1.0, float(d[5])))
	foe.set("hp", clampf(float(d[6]), 0.0, float(foe.get("max_hp"))))
	foe.position = d[7] as Vector2
	_y_sort_world.add_child(foe)
	_dynamic_entities.append(foe)
	return foe


## Añade algo que se va con la zona.
func add_zone_node(node: Node2D) -> void:
	_y_sort_world.add_child(node)
	_dynamic_entities.append(node)


## Añade un personaje al mundo con el orden de profundidad de los demás.
func add_actor(actor: Node2D) -> void:
	_y_sort_world.add_child(actor)


## Punto de entrada de la zona actual: donde vuelve a levantarse quien cae en una sala.
func get_spawn_point() -> Vector2:
	return _spawn_point


## Disparo enemigo. Cada equipo mueve su copia y solo hiere a su propio jugador.
func spawn_foe_projectile(origin: Vector2, dir: Vector2, speed: float, dmg: float, dmg_type: int, sprite_id: String, lifetime: float) -> void:
	var proj: Projectile = Projectile.new()
	_effects_layer.add_child(proj)
	proj.setup(origin, dir, speed, dmg, dmg_type, false, sprite_id, lifetime, false)
	proj.world_zone = current_zone
	Net.world.foe_event(null, "proj", [origin, dir, speed, dmg, dmg_type, sprite_id, lifetime])


## vel y life ya vienen ajustadas por quien lo lanza.
func spawn_foe_gear(origin: Vector2, vel: Vector2, dmg: float, life: float) -> void:
	var gear := BoneGear.new()
	_effects_layer.add_child(gear)
	gear.life = life
	gear.setup(origin, vel, dmg, current_zone)
	Net.world.foe_event(null, "gear", [origin, vel, dmg, life])


func _spawn_boss_if_needed(zone: ZoneData, zone_level: int) -> void:
	if zone.boss_spawn.x < 0 or zone.boss_spawn.y < 0:
		return
	var b_pos: Vector2 = zone.tile_to_world(zone.boss_spawn)
	if current_memory().boss_dead:
		if zone.id == "dungeon_boss":
			_add_interactable(
				WorldInteractable.Kind.PORTAL,
				"Volver a Petrichor",
				"portal",
				b_pos,
				"hub",
				"default"
			)
		return
	if Net.is_client():
		return

	var b_type: String = zone.boss_type if zone.boss_type != "" else "boss_archon"
	var boss: BossEntity = BOSS_SCENE.instantiate() as BossEntity
	if boss == null:
		return
	boss.global_position = b_pos
	_y_sort_world.add_child(boss)
	boss.setup(maxi(2, zone_level), b_type)
	ZoneDifficulty.apply(boss, _zone_tier(), true)
	Net.world.scale_foe(boss, true)
	# Diferido, igual que el botín de los enemigos: suele morir dentro de una señal de física
	boss.boss_killed.connect(_on_boss_killed, CONNECT_DEFERRED)
	_dynamic_entities.append(boss)
	Net.world.register(boss)


func _get_loot_tree_points() -> Dictionary:
	if GameState.skill_tree == null:
		return {}
	return GameState.skill_tree.get_all_tree_points()


func _on_enemy_died(enemy: Enemy, world_pos: Vector2) -> void:
	if enemy.is_guardian():
		_on_guardian_died(enemy.enemy_level, world_pos)
		return
	var tier: String = "champion" if enemy.is_champion else "normal"
	if enemy.has_meta("poi"): # el premio lo da el lugar que lo llamó, no cada enemigo
		var few: int = LootGenerator.roll_world_shards(tier, false)
		if few > 0:
			_spawn_shards_drop.call_deferred(few, world_pos)
		return
	var tree_pts: Dictionary = _get_loot_tree_points()
	var drops: Array[ItemInstance] = LootGenerator.roll_enemy_drops(tier, LootGenerator.drop_level(enemy.enemy_level, GameState.level, tier), null, tree_pts, _zone_tier())
	_spawn_loot_items.call_deferred(drops, world_pos)

	var has_shard: bool = false
	for it: ItemInstance in drops:
		if it != null and it.base_data != null and it.base_data.id == "glorp_shard":
			has_shard = true
			break
	var amt: int = LootGenerator.roll_world_shards(tier, has_shard)
	if amt > 0:
		_spawn_shards_drop.call_deferred(amt, world_pos)


## Premio seguro, uno por jugador: lo que da LootGenerator para "guardian" y un puñado de Esquirlas.
func _on_guardian_died(level: int, at: Vector2) -> void:
	var memory: ZoneMemory = current_memory()
	if memory == null:
		return
	memory.guardian_dead = true
	var mother: String = ZoneRegistry.parent_of(current_zone.id)
	if mother != "" and expedition.memory(mother) != null and expedition.cave_explored(mother):
		expedition.memory(mother).cave = ZoneMemory.Cave.EXPLORED
	var drops: Array[ItemInstance] = LootGenerator.roll_enemy_drops("guardian", LootGenerator.drop_level(level, GameState.level, "guardian"), null, _get_loot_tree_points(), _zone_tier())
	_spawn_loot_items.call_deferred(drops, at)
	_spawn_shards_drop.call_deferred(LootGenerator.roll_world_shards("guardian", false), at)
	SoundManager.play_sfx("loot_rare", 0.03, -5.0)
	NetFx.local(func() -> void: spawn_tri_ring(at, 52.0))
	add_shake(5.0)
	EventBus.toast_message.emit("%s ha caído" % str(ZoneRegistry.guardian_of(current_zone.id).get("name", "El guardián")), Enemy.GUARDIAN_GOLD)


func _on_boss_killed(boss_pos: Vector2) -> void:
	var zone_id: String = current_zone.id if current_zone != null else "dungeon_boss"
	GameState.defeated_bosses[zone_id] = true # alguna vez: progreso y diálogos
	if current_memory() != null:
		current_memory().boss_dead = true
	GameState.merchant.notify_boss_defeated()
	var boss_type: String = current_zone.boss_type if current_zone != null else "boss_archon"
	spawn_boss_death_fx(boss_pos + Vector2(0.0, -10.0), boss_type, Color("#FFD94A"))
	var tree_pts: Dictionary = _get_loot_tree_points()
	var loot_level: int = LootGenerator.drop_level(_compute_zone_level(zone_id), GameState.level, "boss")
	var drops: Array[ItemInstance] = LootGenerator.roll_enemy_drops("boss", loot_level, null, tree_pts, _zone_tier())
	_spawn_loot_items(drops, boss_pos)
	_drop_quest_item(boss_type, boss_pos)

	if zone_id == "dungeon_boss":
		var portal_pos: Vector2 = boss_pos + Vector2(0.0, -26.0)
		if current_zone != null:
			var pt: Vector2i = current_zone.world_to_tile(portal_pos)
			if not current_zone.is_walkable(pt.x, pt.y):
				portal_pos = boss_pos
		_add_interactable(
			WorldInteractable.Kind.PORTAL,
			"Volver a Petrichor",
			"portal",
			portal_pos,
			"hub",
			"default"
		)
		EventBus.toast_message.emit("¡Victoria! Portal abierto hacia Petrichor", Color("#FFD94A"))
	else:
		_spawn_shards_drop(LootGenerator.roll_world_shards("boss", false), boss_pos)
		EventBus.toast_message.emit("¡Jefe derrotado! Avanza al siguiente portal", Color("#FFD94A"))


## El trofeo que pide el encargo en marcha, si este jefe lo tiene. Cada jugador suelta el suyo.
func _drop_quest_item(boss_type: String, at: Vector2) -> void:
	var id: String = GameState.quests.boss_drop(boss_type)
	var item: ItemInstance = LootGenerator.create_instance(id) if id != "" else null
	if item == null:
		return
	var gold := Color("#FFD94A")
	var drop: LootDrop = drop_item(item, at)
	drop.set("_glow_power", 1.0)
	drop.set("_glow_color", gold)
	NetFx.local(func() -> void:
		spawn_burst(at, gold, 33.0)
		spawn_tri_ring(at, 60.0))
	SoundManager.play_sfx("loot_rare", 0.02, -3.0)
	EventBus.toast_message.emit("Encargo: ha caído %s" % item.display_name, gold)


func _chest_node(index: int) -> WorldInteractable:
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		if int(n.get_meta("chest_idx", -1)) == index and not n.is_queued_for_deletion():
			return n as WorldInteractable
	return null


## Un compañero abrió este cofre: se abre para todos, con el botín de cada uno.
func echo_chest(index: int) -> void:
	var chest: WorldInteractable = _chest_node(index)
	if chest != null and not chest.opened:
		_chest_echo = true
		chest.activate(_player)
		_chest_echo = false


func _on_chest_opened(inter: WorldInteractable) -> void:
	if inter.has_meta("chest_key"):
		var key: String = str(inter.get_meta("chest_key"))
		Net.world.opened_chests()[key] = true
		if not _chest_echo:
			Net.world.share_chest(int(inter.get_meta("chest_idx", -1)))
	var lvl: int = LootGenerator.drop_level(_compute_zone_level(current_zone.id), GameState.level, "chest")
	var tree_pts: Dictionary = _get_loot_tree_points()
	var drops: Array[ItemInstance] = LootGenerator.roll_enemy_drops("chest", lvl, null, tree_pts, _zone_tier())
	_spawn_loot_items(drops, inter.global_position)
	_spawn_shards_drop(LootGenerator.roll_world_shards("chest", false), inter.global_position)
	NetFx.local(func() -> void: spawn_burst(inter.global_position + Vector2(0.0, -6.0), Color("#FFD94A"), 20.0))


func _spawn_loot_items(items: Array[ItemInstance], world_pos: Vector2) -> void:
	for it: ItemInstance in items:
		if it == null:
			continue
		if it.base_data != null and it.base_data.id == "glorp_shard":
			_spawn_shards_drop(it.quantity, world_pos)
			continue
		drop_item(it, world_pos)


func drop_item(it: ItemInstance, world_pos: Vector2) -> LootDrop:
	if it == null:
		return null
	var drop: LootDrop = LOOT_DROP_SCENE.instantiate() as LootDrop
	_y_sort_world.add_child(drop)
	drop.setup_item(it, world_pos)
	_dynamic_entities.append(drop)
	return drop


func drop_shards(amount: int, world_pos: Vector2) -> void:
	_spawn_shards_drop(amount, world_pos)


## Suelta al suelo un objeto del jugador. Devuelve false si no hay dónde dejarlo.
func drop_item_near_player(item: ItemInstance) -> bool:
	if item == null or not is_instance_valid(_player):
		return false
	var drop: LootDrop = LOOT_DROP_SCENE.instantiate() as LootDrop
	if drop == null:
		return false
	_y_sort_world.add_child(drop)
	drop.setup_item(item, _player.global_position)
	drop.wait_for_player_to_leave(current_zone)
	_dynamic_entities.append(drop)
	return true


func _spawn_shards_drop(amount: int, world_pos: Vector2) -> void:
	var drop: LootDrop = LOOT_DROP_SCENE.instantiate() as LootDrop
	if drop == null:
		return
	_y_sort_world.add_child(drop)
	drop.setup_shards(amount, world_pos)
	_dynamic_entities.append(drop)


func _on_floating_text_requested(world_pos: Vector2, text_value: String, color: Color) -> void:
	spawn_floating_text(world_pos, text_value, color, false)


func spawn_floating_text(world_pos: Vector2, text_value: String, color: Color, is_crit: bool = false) -> void:
	if _effects_layer == null:
		return
	var ft: FloatingText = FloatingText.new()
	ft.global_position = world_pos
	_effects_layer.add_child(ft)
	ft.setup(text_value, color, is_crit)


func spawn_chain_lightning(points: Array[Vector2]) -> void:
	if _effects_layer == null or points.size() < 2:
		return
	NetFx.emit("chain", [PackedVector2Array(points)])
	CombatFx.chain_lightning(_effects_layer, points)


func spawn_slash_arc(origin: Vector2, dir: Vector2, radius: float, color: Color) -> void:
	if _effects_layer == null:
		return
	NetFx.emit("slash", [origin, dir, radius, color])
	CombatFx.slash_arc(_effects_layer, origin, dir, radius, color)


func spawn_burst(world_pos: Vector2, color: Color, radius: float) -> void:
	if _effects_layer == null:
		return
	NetFx.emit("burst", [world_pos, color, radius])
	CombatFx.burst(_effects_layer, world_pos, color, radius)


func spawn_death_fx(enemy_type: String, pos: Vector2, color: Color, push_dir: Vector2, is_champion: bool) -> void:
	if _death_fx != null:
		_death_fx.spawn_enemy(enemy_type, pos, color, push_dir, is_champion)


func spawn_boss_death_fx(pos: Vector2, boss_type: String, color: Color) -> void:
	if _death_fx != null:
		_death_fx.spawn_boss(pos, boss_type, color)


func spawn_tri_ring(world_pos: Vector2, radius: float) -> void:
	if _effects_layer == null:
		return
	var colors: Array[Color] = [
		Color("#FFF3A8"), # White Magic
		Color("#B46BFF"), # Dark Magic
		Color("#42F5E6"), # Bizarre Tech
	]
	for idx: int in range(colors.size()):
		var pts: PackedVector2Array = PackedVector2Array()
		var segs: int = 24
		var base_r: float = maxf(10.0, radius * (0.28 + float(idx) * 0.08))
		for i: int in range(segs + 1):
			var ang: float = (TAU / float(segs)) * float(i)
			pts.append(Vector2(cos(ang), sin(ang)) * base_r)
		var ring: Line2D = Line2D.new()
		ring.global_position = world_pos
		ring.points = pts
		ring.width = 2.8 - float(idx) * 0.4
		ring.default_color = colors[idx]
		_effects_layer.add_child(ring)

		var target_scale: float = radius / base_r
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector2(target_scale, target_scale), 0.34 + float(idx) * 0.04)
		tw.tween_property(ring, "modulate:a", 0.0, 0.36 + float(idx) * 0.04)
		tw.chain().tween_callback(ring.queue_free)


## La posición pedida si se puede pisar y se ve desde `from`; si no, lo más lejos que se llegue
## hacia ella. Así nada aparece al otro lado de un muro o del agua.
func walkable_near(want: Vector2, from: Vector2) -> Vector2:
	var best: Vector2 = from
	var steps: int = maxi(1, ceili(from.distance_to(want) / 6.0))
	for i: int in range(1, steps + 1):
		var p: Vector2 = from.lerp(want, float(i) / float(steps))
		var t: Vector2i = current_zone.world_to_tile(p)
		if not current_zone.is_walkable(t.x, t.y):
			break
		best = p
	return best


func _find_walkable_pos(world_pos: Vector2) -> Vector2:
	if current_zone == null:
		return world_pos
	var base_tile: Vector2i = current_zone.world_to_tile(world_pos)
	if current_zone.is_walkable(base_tile.x, base_tile.y):
		return world_pos
	for r: int in range(1, 4):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var cx: int = base_tile.x + dx
				var cy: int = base_tile.y + dy
				if current_zone.is_walkable(cx, cy):
					return current_zone.tile_to_world(Vector2i(cx, cy))
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return world_pos


func spawn_turret(world_pos: Vector2, damage: float, duration: float = 9.0, chain_jumps: int = 0) -> Node2D:
	var turret: Node2D = TURRET_SCENE.instantiate() as Node2D
	if turret == null or _y_sort_world == null:
		return null
	var spawn_pos: Vector2 = _find_walkable_pos(world_pos)
	turret.global_position = spawn_pos
	_y_sort_world.add_child(turret)
	if turret.has_method("setup"):
		turret.call("setup", damage, duration, chain_jumps)
	_dynamic_entities.append(turret)
	return turret


func spawn_shadow_clone(world_pos: Vector2, damage: float, duration: float = 10.0) -> Node2D:
	var clone: Node2D = SHADOW_CLONE_SCENE.instantiate() as Node2D
	if clone == null or _y_sort_world == null:
		return null
	var spawn_pos: Vector2 = _find_walkable_pos(world_pos)
	clone.global_position = spawn_pos
	_y_sort_world.add_child(clone)
	if clone.has_method("setup"):
		clone.call("setup", damage, duration)
	_dynamic_entities.append(clone)
	return clone


func spawn_beam_effect(from_pos: Vector2, to_pos: Vector2, color: Color) -> void:
	if _effects_layer == null:
		return
	NetFx.emit("beam", [from_pos, to_pos, color])
	CombatFx.beam(_effects_layer, from_pos, to_pos, color)


func spawn_aoe_blast(
	world_pos: Vector2,
	radius: float,
	color: Color,
	damage: float,
	dmg_type: int,
	heal_ratio: float = 0.0
) -> void:
	if _effects_layer != null:
		var blast: _BlastVisual = _BlastVisual.new()
		blast.global_position = world_pos
		blast.radius = radius
		blast.color = color
		blast.duration = 0.34
		blast.is_arcane = false
		_effects_layer.add_child(blast)

	spawn_burst(world_pos, color, radius)
	add_shake(2.6)

	var stats: ComputedStats = GameState.computed_stats
	var total_dealt: float = 0.0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		if enemy.global_position.distance_to(world_pos) <= radius:
			var is_crit: bool = stats != null and randf() < stats.crit_chance
			var final_dmg: float = damage * (stats.crit_multiplier if is_crit and stats != null else 1.0)
			var dealt: float = float(enemy.call("take_damage", final_dmg, dmg_type, is_crit))
			total_dealt += dealt

	if heal_ratio > 0.0 and total_dealt > 0.0 and _player != null and is_instance_valid(_player):
		_player.apply_leech(total_dealt * heal_ratio)


func spawn_arcane_nova(world_pos: Vector2, radius: float, color: Color) -> void:
	if _effects_layer != null:
		var nova: _BlastVisual = _BlastVisual.new()
		nova.global_position = world_pos
		nova.radius = radius
		nova.color = color
		nova.duration = 0.38
		nova.is_arcane = true
		_effects_layer.add_child(nova)
	spawn_burst(world_pos, Color("#C4EAFF"), radius)
	add_shake(2.5)
