class_name ZoneRenderer
extends Node2D


class _PropGlow:
	extends Node2D

	var outer_color: Color = Color(1.0, 0.72, 0.28, 1.0)
	var inner_color: Color = Color(1.0, 0.90, 0.56, 1.0)
	var glow_radius: float = 34.0
	var base_alpha: float = 0.24
	var pulse_speed: float = 4.2
	var pulse_amp: float = 0.12
	var pulse_phase: float = 0.0
	var flicker_mode: bool = false

	func _init(
		p_outer: Color,
		p_inner: Color,
		p_radius: float,
		p_alpha: float,
		p_speed: float,
		p_amp: float,
		p_phase: float,
		p_flicker: bool,
		use_floor_layer: bool
	) -> void:
		outer_color = p_outer
		inner_color = p_inner
		glow_radius = p_radius
		base_alpha = p_alpha
		pulse_speed = p_speed
		pulse_amp = p_amp
		pulse_phase = p_phase
		flicker_mode = p_flicker

		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

		if use_floor_layer:
			z_as_relative = false
			z_index = -1
		else:
			z_as_relative = true
			z_index = 1

		modulate = Color(1.0, 1.0, 1.0, base_alpha)

	func _draw() -> void:
		var steps: int = 6
		for i: int in range(steps):
			var frac: float = 1.0 - float(i) / float(steps)
			var r: float = glow_radius * frac
			var t: float = 1.0 - frac
			var col: Color = outer_color.lerp(inner_color, t * t)
			col.a = 0.13 + 0.16 * t
			draw_circle(Vector2.ZERO, r, col)


class _AnimatedPropEntry:
	extends RefCounted

	var sprite: Sprite2D = null
	var frames: Array[Texture2D] = []
	var fps: float = 7.0
	var phase_frames: float = 0.0
	var current_idx: int = -1


var _floor_sprite: Sprite2D = null
var _wall_body: StaticBody2D = null
var _spawned_props: Array[Node2D] = []
var _animated_props: Array[_AnimatedPropEntry] = []
var _glow_nodes: Array[_PropGlow] = []
var _anim_time: float = 0.0


func _process(delta: float) -> void:
	if _animated_props.is_empty() and _glow_nodes.is_empty():
		return

	_anim_time += delta

	for entry: _AnimatedPropEntry in _animated_props:
		if entry.sprite == null or not is_instance_valid(entry.sprite):
			continue
		var count: int = entry.frames.size()
		if count <= 1:
			continue
		var idx: int = int(floor(_anim_time * entry.fps + entry.phase_frames)) % count
		if idx < 0:
			idx += count
		if idx != entry.current_idx:
			entry.current_idx = idx
			entry.sprite.texture = entry.frames[idx]

	for glow: _PropGlow in _glow_nodes:
		if glow == null or not is_instance_valid(glow):
			continue
		var wave: float = 0.0
		if glow.flicker_mode:
			wave = (
				sin(_anim_time * glow.pulse_speed + glow.pulse_phase) * 0.62
				+ sin(_anim_time * (glow.pulse_speed * 2.13) + glow.pulse_phase * 1.7) * 0.38
			)
		else:
			wave = sin(_anim_time * glow.pulse_speed + glow.pulse_phase)

		var alpha_val: float = maxf(0.05, glow.base_alpha * (1.0 + wave * glow.pulse_amp))
		var scale_val: float = 1.0 + wave * (glow.pulse_amp * 0.45)
		glow.modulate.a = alpha_val
		glow.scale = Vector2(scale_val, scale_val)


func build_zone(zone: ZoneData, props_container: Node2D) -> void:
	_clear()
	if zone == null:
		return

	var floor_tex: ImageTexture = PixelArtFactory.build_zone_floor_texture(zone)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "FloorSprite"
	sprite.texture = floor_tex
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = -10
	add_child(sprite)
	_floor_sprite = sprite

	_build_wall_colliders(zone)
	_spawn_props(zone, props_container)


func _clear() -> void:
	_anim_time = 0.0
	_animated_props.clear()
	_glow_nodes.clear()

	if _floor_sprite != null and is_instance_valid(_floor_sprite):
		_floor_sprite.queue_free()
	_floor_sprite = null

	if _wall_body != null and is_instance_valid(_wall_body):
		_wall_body.queue_free()
	_wall_body = null

	for prop_node: Node2D in _spawned_props:
		if prop_node != null and is_instance_valid(prop_node):
			prop_node.queue_free()
	_spawned_props.clear()


func _build_wall_colliders(zone: ZoneData) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "WallBody"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_wall_body = body

	var ts: float = float(ZoneData.TILE_SIZE)

	for y: int in range(zone.height):
		var run_start: int = -1
		for x: int in range(zone.width):
			var solid_edge: bool = _is_solid_adjacent_to_walkable(zone, x, y)
			if solid_edge:
				if run_start == -1:
					run_start = x
			elif run_start != -1:
				_add_wall_run_shape(body, run_start, x - run_start, y, ts)
				run_start = -1
		if run_start != -1:
			_add_wall_run_shape(body, run_start, zone.width - run_start, y, ts)


func _add_wall_run_shape(
	body: StaticBody2D,
	start_x: int,
	run_len: int,
	tile_y: int,
	tile_size: float
) -> void:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(float(run_len) * tile_size, tile_size)

	var col: CollisionShape2D = CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(
		(float(start_x) + float(run_len) * 0.5) * tile_size,
		(float(tile_y) + 0.5) * tile_size
	)
	body.add_child(col)


func _is_solid_adjacent_to_walkable(zone: ZoneData, x: int, y: int) -> bool:
	var t: int = zone.get_tile(x, y)
	if t != ZoneData.TileType.WALL and t != ZoneData.TileType.VOID:
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			if zone.is_walkable(x + dx, y + dy):
				return true
	return false


func _spawn_props(zone: ZoneData, props_container: Node2D) -> void:
	if props_container == null:
		return

	var shadow_tex: Texture2D = PixelArtFactory.get_sprite("shadow")

	for entry: Dictionary in zone.props:
		var tile: Vector2i = entry.get("tile", Vector2i.ZERO) as Vector2i
		var prop_id: String = str(entry.get("prop_id", "prop_crystal"))
		var is_animated_type: bool = (
			prop_id == "prop_brazier"
			or prop_id == "prop_pylon"
			or prop_id == "prop_forge"
			or prop_id == "prop_ice_spire"
			or prop_id == "prop_lamp"
			or prop_id == "prop_orrery"
		)
		var frames: Array[Texture2D] = []
		var tex: Texture2D = null

		if is_animated_type:
			frames = PixelArtFactory.get_animation_frames(prop_id, "idle")
			if not frames.is_empty():
				tex = frames[0]

		if tex == null:
			tex = PixelArtFactory.get_sprite(prop_id)
		if tex == null:
			continue

		var phase_seed: float = _tile_phase(tile)
		var prop_sprite: Sprite2D = Sprite2D.new()
		prop_sprite.texture = tex
		prop_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		prop_sprite.position = zone.tile_to_world(tile)
		var offset_ratio: float = 0.42
		match prop_id:
			"prop_arch":
				offset_ratio = 0.44
			"prop_forge":
				offset_ratio = 0.43
			"prop_ice_spire":
				offset_ratio = 0.46
		prop_sprite.offset = Vector2(0.0, -float(tex.get_height()) * offset_ratio)
		prop_sprite.z_index = 0

		if prop_id.begins_with("decal_"):
			# Dibujo de suelo: bajo entidades y sin sombra
			prop_sprite.offset = Vector2.ZERO
			prop_sprite.z_index = -5
			props_container.add_child(prop_sprite)
			_spawned_props.append(prop_sprite)
			continue

		var solid: Vector2 = entry.get("solid", Vector2.ZERO) as Vector2
		if solid != Vector2.ZERO and _wall_body != null:
			var solid_shape := RectangleShape2D.new()
			solid_shape.size = solid
			var solid_col := CollisionShape2D.new()
			solid_col.shape = solid_shape
			solid_col.position = prop_sprite.position + Vector2(0.0, -solid.y * 0.5 + 2.0)
			_wall_body.add_child(solid_col)

		var shadow: Sprite2D = Sprite2D.new()
		shadow.name = "Shadow"
		shadow.texture = shadow_tex
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shadow.show_behind_parent = true
		shadow.offset = Vector2(0.0, 2.0)
		if prop_id == "prop_arch":
			shadow.scale = Vector2(1.75, 0.9)
		elif prop_id == "prop_forge":
			shadow.scale = Vector2(1.45, 0.95)
		elif prop_id == "prop_ice_spire":
			shadow.scale = Vector2(1.15, 0.85)
		elif solid.x > 0.0:
			shadow.scale = Vector2(solid.x / 14.0, 1.0)
		prop_sprite.add_child(shadow)

		if is_animated_type and frames.size() > 1:
			var anim_entry: _AnimatedPropEntry = _AnimatedPropEntry.new()
			anim_entry.sprite = prop_sprite
			anim_entry.frames = frames
			match prop_id:
				"prop_brazier":
					anim_entry.fps = 7.0
				"prop_pylon":
					anim_entry.fps = 6.5
				"prop_forge":
					anim_entry.fps = 6.0
				"prop_ice_spire":
					anim_entry.fps = 5.0
				"prop_orrery":
					anim_entry.fps = 4.0
				_:
					anim_entry.fps = 6.5
			anim_entry.phase_frames = fposmod(phase_seed, float(frames.size()))
			var initial_idx: int = int(floor(anim_entry.phase_frames)) % frames.size()
			anim_entry.current_idx = initial_idx
			prop_sprite.texture = frames[initial_idx]
			_animated_props.append(anim_entry)

		_attach_prop_glows(prop_sprite, prop_id, float(tex.get_height()), phase_seed)

		props_container.add_child(prop_sprite)
		_spawned_props.append(prop_sprite)


func _attach_prop_glows(
	prop_sprite: Sprite2D,
	prop_id: String,
	tex_height: float,
	phase_seed: float
) -> void:
	match prop_id:
		"prop_brazier":
			var floor_glow: _PropGlow = _PropGlow.new(
				Color(0.96, 0.48, 0.12, 1.0),
				Color(1.0, 0.80, 0.34, 1.0),
				38.0,
				0.30,
				5.4,
				0.18,
				phase_seed,
				true,
				true
			)
			floor_glow.name = "BrazierFloorGlow"
			prop_sprite.add_child(floor_glow)
			_glow_nodes.append(floor_glow)

			var flame_halo: _PropGlow = _PropGlow.new(
				Color(1.0, 0.54, 0.14, 1.0),
				Color(1.0, 0.90, 0.54, 1.0),
				14.0,
				0.16,
				6.8,
				0.20,
				phase_seed * 1.3,
				true,
				false
			)
			flame_halo.name = "BrazierFlameHalo"
			flame_halo.position = Vector2(0.0, -tex_height * 0.56)
			prop_sprite.add_child(flame_halo)
			_glow_nodes.append(flame_halo)

		"prop_pylon":
			var pylon_floor: _PropGlow = _PropGlow.new(
				Color(0.10, 0.66, 1.0, 1.0),
				Color(0.56, 0.96, 1.0, 1.0),
				36.0,
				0.28,
				4.2,
				0.14,
				phase_seed,
				false,
				true
			)
			pylon_floor.name = "PylonFloorGlow"
			prop_sprite.add_child(pylon_floor)
			_glow_nodes.append(pylon_floor)

			var coil_halo: _PropGlow = _PropGlow.new(
				Color(0.18, 0.82, 1.0, 1.0),
				Color(0.76, 1.0, 1.0, 1.0),
				13.0,
				0.18,
				6.2,
				0.18,
				phase_seed * 1.5,
				true,
				false
			)
			coil_halo.name = "PylonCoilHalo"
			coil_halo.position = Vector2(0.0, -tex_height * 0.62)
			prop_sprite.add_child(coil_halo)
			_glow_nodes.append(coil_halo)

		"prop_lamp":
			_add_glow(prop_sprite, "LampFloorGlow", Color(0.92, 0.62, 0.22), Color(1.0, 0.88, 0.56), 44.0, 0.24, 2.2, 0.08, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "LampHalo", Color(1.0, 0.72, 0.30), Color(1.0, 0.95, 0.72), 11.0, 0.20, 3.4, 0.10, phase_seed, false, Vector2(0.0, -tex_height * 0.72))

		"prop_orrery":
			_add_glow(prop_sprite, "OrreryFloorGlow", Color(0.18, 0.72, 0.86), Color(0.92, 0.88, 0.60), 46.0, 0.22, 1.8, 0.12, phase_seed, true, Vector2.ZERO)

		"prop_arch":
			var arch_shimmer: _PropGlow = _PropGlow.new(
				Color(0.62, 0.38, 0.95, 1.0),
				Color(1.0, 0.82, 0.44, 1.0),
				44.0,
				0.18,
				1.6,
				0.08,
				phase_seed,
				false,
				true
			)
			arch_shimmer.name = "ArchShimmer"
			prop_sprite.add_child(arch_shimmer)
			_glow_nodes.append(arch_shimmer)

		"prop_forge":
			var forge_floor: _PropGlow = _PropGlow.new(
				Color(0.98, 0.36, 0.06, 1.0),
				Color(1.0, 0.78, 0.28, 1.0),
				58.0,
				0.36,
				4.6,
				0.18,
				phase_seed,
				true,
				true
			)
			forge_floor.name = "ForgeFloorGlow"
			prop_sprite.add_child(forge_floor)
			_glow_nodes.append(forge_floor)

			var forge_embers: _PropGlow = _PropGlow.new(
				Color(1.0, 0.48, 0.10, 1.0),
				Color(1.0, 0.92, 0.58, 1.0),
				22.0,
				0.24,
				7.2,
				0.22,
				phase_seed * 1.4,
				true,
				false
			)
			forge_embers.name = "ForgeEmberHalo"
			forge_embers.position = Vector2(0.0, -tex_height * 0.44)
			prop_sprite.add_child(forge_embers)
			_glow_nodes.append(forge_embers)

		"prop_ice_spire":
			var ice_floor: _PropGlow = _PropGlow.new(
				Color(0.14, 0.58, 0.98, 1.0),
				Color(0.76, 0.98, 1.0, 1.0),
				52.0,
				0.32,
				2.8,
				0.14,
				phase_seed,
				false,
				true
			)
			ice_floor.name = "IceSpireFloorGlow"
			prop_sprite.add_child(ice_floor)
			_glow_nodes.append(ice_floor)

			var ice_gleam: _PropGlow = _PropGlow.new(
				Color(0.32, 0.84, 1.0, 1.0),
				Color(0.92, 1.0, 1.0, 1.0),
				19.0,
				0.22,
				4.4,
				0.18,
				phase_seed * 1.6,
				false,
				false
			)
			ice_gleam.name = "IceSpireGleamHalo"
			ice_gleam.position = Vector2(0.0, -tex_height * 0.68)
			prop_sprite.add_child(ice_gleam)
			_glow_nodes.append(ice_gleam)


func _add_glow(
	parent: Sprite2D,
	glow_name: String,
	outer: Color,
	inner: Color,
	radius: float,
	alpha: float,
	speed: float,
	amp: float,
	phase: float,
	on_floor: bool,
	offset: Vector2
) -> void:
	var glow: _PropGlow = _PropGlow.new(outer, inner, radius, alpha, speed, amp, phase, false, on_floor)
	glow.name = glow_name
	glow.position = offset
	parent.add_child(glow)
	_glow_nodes.append(glow)


func _tile_phase(tile: Vector2i) -> float:
	var hash_val: int = absi(tile.x * 73856093 ^ tile.y * 19349663)
	return fposmod(float(hash_val % 997) * 0.173, TAU * 2.0)
