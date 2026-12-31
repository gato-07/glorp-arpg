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


## Margen alrededor de la pantalla en el que los props siguen visibles y animados
const VIEW_MARGIN: float = 96.0
const VIEW_CHECK: float = 0.25
## Los altos apoyan el pie muy por debajo de la pantalla y aún asoman la copa.
const VIEW_BELOW: float = 24.0
## Transparencia de un prop alto que tapa a un jugador, o a un enemigo o botín.
const VEIL_PLAYER: float = 0.38
const VEIL_FOE: float = 0.60
const VEIL_CHECK: float = 0.08
const VEIL_SPEED: float = 3.2
const SWAY: Shader = preload("res://src/render/tree_sway.gdshader")

var _floor_sprite: Sprite2D = null
var _wall_body: StaticBody2D = null
var _spawned_props: Array[Node2D] = []
var _animated_props: Array[_AnimatedPropEntry] = []
var _glow_nodes: Array[_PropGlow] = []
var _anim_time: float = 0.0
var _water_body: StaticBody2D = null
var _active_props: Array[_AnimatedPropEntry] = []
var _active_glows: Array[_PropGlow] = []
var _view_timer: float = 0.0
var _view_center: Vector2 = Vector2.INF
## Luces fijas de la zona, para LightField y FxParticles.
var _sources: Array[LightSources.Source] = []

## Llama animada sobre el dibujo: [ancho, alto, fila de la base en el dibujo, colores].
const FLAMES: Dictionary = {
	"prop_brazier": [12, 17, 12, "fire"],
	"prop_cave_torch": [8, 14, 13, "fire"],
	"prop_skull_lantern": [6, 9, 4, "fire"],
	"prop_frost_brazier": [12, 13, 13, "frost"],
}


class _Flame:
	extends RefCounted

	var sprite: Sprite2D = null
	var frames: Array[Texture2D] = []
	var phase: float = 0.0


## Prop alto que se vuelve translúcido cuando hay alguien detrás.
class _Tall:
	extends RefCounted

	var sprite: Sprite2D = null
	var cover: Rect2 = Rect2()
	var goal: float = 1.0


static var _sway_material: ShaderMaterial = null

var _talls: Array[_Tall] = []
var _active_talls: Array[_Tall] = []
var _veil_timer: float = 0.0
var _collecting: bool = false
var _flames: Array[_Flame] = []
var _active_flames: Array[_Flame] = []


func light_sources() -> Array[LightSources.Source]:
	return _sources


func _process(delta: float) -> void:
	if _spawned_props.is_empty():
		return

	if _collecting:
		_collecting = PropVariants.collect()
	_anim_time += delta
	_view_timer -= delta
	_update_view()
	_update_veils(delta)

	for entry: _AnimatedPropEntry in _active_props:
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

	for flame: _Flame in _active_flames:
		if is_instance_valid(flame.sprite):
			flame.sprite.texture = flame.frames[FlameArt.frame(flame.phase, _anim_time)]

	for glow: _PropGlow in _active_glows:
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


## Oculta los props fuera de pantalla y deja en las listas activas solo lo que hay que animar.
func _update_view() -> void:
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var center: Vector2 = view.get_center()
	if _view_timer > 0.0 and center.distance_squared_to(_view_center) < 1024.0:
		return
	_view_timer = VIEW_CHECK
	_view_center = center
	view = view.grow(VIEW_MARGIN).grow_side(SIDE_BOTTOM, VIEW_BELOW)
	for prop: Node2D in _spawned_props:
		if is_instance_valid(prop):
			prop.visible = view.has_point(prop.position)
	_active_props.clear()
	for entry: _AnimatedPropEntry in _animated_props:
		if is_instance_valid(entry.sprite) and entry.sprite.visible:
			_active_props.append(entry)
	_active_flames.clear()
	for flame: _Flame in _flames:
		if is_instance_valid(flame.sprite) and flame.sprite.is_visible_in_tree():
			_active_flames.append(flame)
	_active_talls.clear()
	for tall: _Tall in _talls:
		if is_instance_valid(tall.sprite) and tall.sprite.visible:
			_active_talls.append(tall)
	# Los halos pintados solo quedan para quien apaga la capa de luz
	_active_glows.clear()
	var painted: bool = LightField.quality() == LightField.OFF
	for glow: _PropGlow in _glow_nodes:
		if is_instance_valid(glow):
			glow.visible = painted
			if painted and (glow.get_parent() as Node2D).visible:
				_active_glows.append(glow)


func _update_veils(delta: float) -> void:
	_veil_timer -= delta
	if _veil_timer <= 0.0:
		_veil_timer = VEIL_CHECK
		for tall: _Tall in _active_talls:
			tall.goal = 1.0
		if not _active_talls.is_empty():
			for group: String in ["enemies", "loot_drops"]:
				_veil_for(group, VEIL_FOE)
			for group: String in ["player", "remote_players"]:
				_veil_for(group, VEIL_PLAYER)
	for tall: _Tall in _active_talls:
		if is_instance_valid(tall.sprite) and tall.sprite.modulate.a != tall.goal:
			tall.sprite.modulate.a = move_toward(tall.sprite.modulate.a, tall.goal, delta * VEIL_SPEED)


func _veil_for(group: String, alpha: float) -> void:
	for n: Node in get_tree().get_nodes_in_group(group):
		var body: Node2D = n as Node2D
		if body == null or not body.visible:
			continue
		var at: Vector2 = body.global_position
		for tall: _Tall in _active_talls:
			if tall.cover.has_point(at) and is_instance_valid(tall.sprite) and at.y < tall.sprite.global_position.y:
				tall.goal = minf(tall.goal, alpha)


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
	sprite.material = FloorSurface.material_for(zone)
	add_child(sprite)
	_floor_sprite = sprite

	_build_wall_colliders(zone)
	_spawn_props(zone, props_container)
	if DisplayServer.get_name() != "headless":
		PropVariants.warm_rest()
		_collecting = true


func _exit_tree() -> void:
	PropVariants.finish()


func _clear() -> void:
	_anim_time = 0.0
	_animated_props.clear()
	_glow_nodes.clear()
	_active_props.clear()
	_active_glows.clear()
	_flames.clear()
	_active_flames.clear()
	_talls.clear()
	_active_talls.clear()
	_sources = []
	_view_timer = 0.0

	if _floor_sprite != null and is_instance_valid(_floor_sprite):
		_floor_sprite.queue_free()
	_floor_sprite = null

	if _wall_body != null and is_instance_valid(_wall_body):
		_wall_body.queue_free()
	_wall_body = null
	if _water_body != null and is_instance_valid(_water_body):
		_water_body.queue_free()
	_water_body = null

	for prop_node: Node2D in _spawned_props:
		if prop_node != null and is_instance_valid(prop_node):
			prop_node.queue_free()
	_spawned_props.clear()


## Solo se da colisión a los muros que tocan suelo, fusionados en rectángulos. El agua y los fosos van
## en un cuerpo aparte ("low_obstacle") que los proyectiles ignoran.
func _build_wall_colliders(zone: ZoneData) -> void:
	_wall_body = _make_body("WallBody")
	_water_body = _make_body("WaterBody")
	_water_body.add_to_group("low_obstacle")

	var w: int = zone.width
	var h: int = zone.height
	# 0 suelo, 1 muro, 2 foso; `edge` marca los que tocan suelo
	var kind: PackedByteArray = PackedByteArray()
	kind.resize(w * h)
	var edge: PackedByteArray = PackedByteArray()
	edge.resize(w * h)
	for i: int in range(w * h):
		match zone.tiles[i]:
			ZoneData.TileType.WALL, ZoneData.TileType.VOID:
				kind[i] = 1
			ZoneData.TileType.GAP:
				kind[i] = 2
	for y: int in range(1, h - 1):
		for x: int in range(1, w - 1):
			if kind[y * w + x] == 0:
				for dy: int in range(-w, w + 1, w):
					for dx: int in range(-1, 2):
						edge[y * w + x + dy + dx] = 1

	for y: int in range(h):
		for x: int in range(w):
			var i: int = y * w + x
			if kind[i] == 0 or edge[i] == 0:
				continue
			var a: Rect2i = _grow_rect(kind, w, h, x, y, true)
			var b: Rect2i = _grow_rect(kind, w, h, x, y, false)
			var best: Rect2i = a if _pending_in(edge, w, a) >= _pending_in(edge, w, b) else b
			_add_rect_shape(_wall_body if kind[i] == 1 else _water_body, best)
			for ry: int in range(best.position.y, best.end.y):
				for rx: int in range(best.position.x, best.end.x):
					edge[ry * w + rx] = 0


func _make_body(body_name: String) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	return body


## Rectángulo de un mismo material desde (x, y): primero a lo ancho o primero a lo alto.
func _grow_rect(kind: PackedByteArray, w: int, h: int, x: int, y: int, wide_first: bool) -> Rect2i:
	var k: int = kind[y * w + x]
	var rw: int = 1
	var rh: int = 1
	if wide_first:
		while x + rw < w and kind[y * w + x + rw] == k:
			rw += 1
		while y + rh < h and _row_is(kind, w, x, y + rh, rw, k):
			rh += 1
	else:
		while y + rh < h and kind[(y + rh) * w + x] == k:
			rh += 1
		while x + rw < w and _column_is(kind, w, x + rw, y, rh, k):
			rw += 1
	return Rect2i(x, y, rw, rh)


func _row_is(kind: PackedByteArray, w: int, x: int, y: int, count: int, k: int) -> bool:
	for i: int in range(count):
		if kind[y * w + x + i] != k:
			return false
	return true


func _column_is(kind: PackedByteArray, w: int, x: int, y: int, count: int, k: int) -> bool:
	for i: int in range(count):
		if kind[(y + i) * w + x] != k:
			return false
	return true


func _pending_in(edge: PackedByteArray, w: int, r: Rect2i) -> int:
	var n: int = 0
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			n += edge[y * w + x]
	return n


func _add_rect_shape(body: StaticBody2D, r: Rect2i) -> void:
	var ts: float = float(ZoneData.TILE_SIZE)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(r.size) * ts
	var owner_id: int = body.create_shape_owner(body)
	body.shape_owner_set_transform(owner_id, Transform2D(0.0, (Vector2(r.position) + Vector2(r.size) * 0.5) * ts))
	body.shape_owner_add_shape(owner_id, shape)


func _spawn_props(zone: ZoneData, props_container: Node2D) -> void:
	if props_container == null:
		return

	var shadow_tex: Texture2D = PixelArtFactory.get_sprite("shadow")

	var picks: Array[PropVariants.Pick] = PropVariants.assign(zone)
	PropVariants.warm(picks)

	for i: int in range(zone.props.size()):
		var entry: Dictionary = zone.props[i]
		var pick: PropVariants.Pick = picks[i]
		var tile: Vector2i = entry.get("tile", Vector2i.ZERO) as Vector2i
		var prop_id: String = str(entry.get("prop_id", "prop_crystal"))
		var own: bool = PropVariants.has(prop_id)
		var is_animated_type: bool = (
			own
			or prop_id == "prop_brazier"
			or prop_id == "prop_pylon"
			or prop_id == "prop_forge"
			or prop_id == "prop_ice_spire"
			or prop_id == "prop_lamp"
			or prop_id == "prop_orrery"
			or BiomeArt.has_sprite(prop_id)
		)
		var frames: Array[Texture2D] = []
		var tex: Texture2D = null

		if is_animated_type:
			frames = PixelArtFactory.get_animation_frames(pick.sprite_id(), "idle")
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
		if own:
			var foot: float = float(PropVariants.option(prop_id, pick.variant, "foot", float(tex.get_height()) * (0.5 - offset_ratio)))
			prop_sprite.offset.y = foot - float(tex.get_height()) * 0.5
		prop_sprite.flip_h = pick.flip
		prop_sprite.self_modulate = pick.tone
		prop_sprite.z_index = 0

		if prop_id.begins_with("decal_"):
			# Dibujo de suelo: bajo entidades y sin sombra
			prop_sprite.offset = Vector2.ZERO
			prop_sprite.z_index = -5
			if frames.size() > 1:
				var decal_entry: _AnimatedPropEntry = _AnimatedPropEntry.new()
				decal_entry.sprite = prop_sprite
				decal_entry.frames = frames
				decal_entry.fps = BiomeArt.fps_of(prop_id, 5.0)
				_animated_props.append(decal_entry)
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
		elif BiomeArt.has_sprite(prop_id):
			shadow.scale = Vector2(float(tex.get_width()) / 22.0, 0.95)
			shadow.visible = prop_id != "prop_lily" and prop_id != "prop_sunken_gear"
		elif solid.x > 0.0:
			shadow.scale = Vector2(solid.x / 14.0, 1.0)
		shadow.scale = PropVariants.option(prop_id, pick.variant, "shadow", shadow.scale) as Vector2
		prop_sprite.add_child(shadow)
		if own:
			_dress_tall(prop_sprite, pick)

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
					anim_entry.fps = BiomeArt.fps_of(prop_id, 6.5)
			anim_entry.fps = float(PropVariants.option(prop_id, pick.variant, "fps", anim_entry.fps))
			anim_entry.phase_frames = fposmod(phase_seed, float(frames.size()))
			var initial_idx: int = int(floor(anim_entry.phase_frames)) % frames.size()
			anim_entry.current_idx = initial_idx
			prop_sprite.texture = frames[initial_idx]
			_animated_props.append(anim_entry)

		_attach_prop_glows(prop_sprite, prop_id, float(tex.get_height()), phase_seed)
		var source: LightSources.Source = LightSources.of_prop(prop_id, prop_sprite.position, float(tex.get_height()), phase_seed)
		if source != null:
			var light: Vector2 = PropVariants.option(prop_id, pick.variant, "light", Vector2.INF) as Vector2
			if light != Vector2.INF:
				source.tip = prop_sprite.position + _from_pixel(prop_sprite, light)
				source.at = Vector2(source.tip.x, maxf(source.tip.y, prop_sprite.position.y - 12.0))
			_sources.append(source)
		var flame: Array = PropVariants.option(prop_id, pick.variant, "flame", FLAMES.get(prop_id, [])) as Array
		if not flame.is_empty():
			_attach_flame(prop_sprite, flame, phase_seed)

		props_container.add_child(prop_sprite)
		_spawned_props.append(prop_sprite)


## Punto del dibujo (en píxeles) respecto a la base del prop, contando el volteo.
func _from_pixel(prop: Sprite2D, at: Vector2) -> Vector2:
	var out: Vector2 = at - prop.texture.get_size() * 0.5
	return Vector2(-out.x if prop.flip_h else out.x, out.y + prop.offset.y)


func _dress_tall(prop: Sprite2D, pick: PropVariants.Pick) -> void:
	if bool(PropVariants.option(pick.prop_id, pick.variant, "sway", false)):
		if _sway_material == null:
			_sway_material = ShaderMaterial.new()
			_sway_material.shader = SWAY
		prop.material = _sway_material
	if not bool(PropVariants.option(pick.prop_id, pick.variant, "tall", false)):
		return
	var tall := _Tall.new()
	tall.sprite = prop
	tall.cover = PropVariants.cover(pick.prop_id, pick.variant)
	tall.cover.position += prop.position
	_talls.append(tall)


func _attach_flame(prop: Sprite2D, data: Array, phase: float) -> void:
	var flame := _Flame.new()
	flame.frames = FlameArt.frames(int(data[0]), int(data[1]), str(data[3]))
	flame.phase = phase
	flame.sprite = Sprite2D.new()
	flame.sprite.texture = flame.frames[0]
	flame.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var top: float = prop.offset.y - float(prop.texture.get_height()) * 0.5
	flame.sprite.position = Vector2(0.0, roundf(top) + float(data[2]) - float(data[1]) * 0.5)
	if data.size() > 4:
		flame.sprite.position.x = _from_pixel(prop, Vector2(float(data[4]), 0.0)).x
	prop.add_child(flame.sprite)
	_flames.append(flame)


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

		"prop_volt_bulb":
			_add_glow(prop_sprite, "BulbFloorGlow", Color(0.52, 0.78, 0.16), Color(0.86, 1.0, 0.44), 34.0, 0.26, 3.6, 0.22, phase_seed, true, Vector2.ZERO)
		"prop_rod":
			_add_glow(prop_sprite, "RodFloorGlow", Color(0.46, 0.74, 0.18), Color(0.90, 1.0, 0.56), 40.0, 0.24, 7.5, 0.26, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "RodHalo", Color(0.70, 0.94, 0.26), Color(0.97, 1.0, 0.82), 12.0, 0.20, 9.0, 0.30, phase_seed, false, Vector2(0.0, -tex_height * 0.80))
		"prop_dynamo":
			_add_glow(prop_sprite, "DynamoFloorGlow", Color(0.42, 0.72, 0.20), Color(0.88, 1.0, 0.50), 60.0, 0.30, 4.0, 0.18, phase_seed, true, Vector2.ZERO)
		"prop_skull_lantern":
			_add_glow(prop_sprite, "SkullFloorGlow", Color(0.96, 0.58, 0.18), Color(1.0, 0.88, 0.56), 40.0, 0.28, 5.0, 0.14, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "SkullHalo", Color(1.0, 0.66, 0.24), Color(1.0, 0.94, 0.70), 11.0, 0.18, 6.0, 0.18, phase_seed, false, Vector2(0.0, -tex_height * 0.66))
		"prop_ribcage":
			_add_glow(prop_sprite, "RibFloorGlow", Color(0.92, 0.52, 0.16), Color(1.0, 0.84, 0.50), 48.0, 0.26, 4.2, 0.24, phase_seed, true, Vector2.ZERO)

		"prop_frost_brazier":
			_add_glow(prop_sprite, "FrostBrazierFloor", Color(0.88, 0.44, 0.18), Color(0.68, 0.92, 1.0), 38.0, 0.26, 4.6, 0.18, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "FrostBrazierHalo", Color(1.0, 0.52, 0.20), Color(1.0, 0.90, 0.62), 13.0, 0.20, 6.2, 0.22, phase_seed, false, Vector2(0.0, -tex_height * 0.62))
		"prop_ice_ember":
			_add_glow(prop_sprite, "IceEmberFloor", Color(0.32, 0.68, 0.94), Color(1.0, 0.66, 0.30), 40.0, 0.28, 3.8, 0.20, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "IceEmberCore", Color(1.0, 0.54, 0.20), Color(1.0, 0.92, 0.68), 11.0, 0.22, 5.2, 0.24, phase_seed, false, Vector2(0.0, -tex_height * 0.50))
		"prop_frozen_chimney":
			_add_glow(prop_sprite, "ChimneyFloor", Color(0.45, 0.68, 0.88), Color(0.86, 0.95, 1.0), 42.0, 0.16, 2.6, 0.12, phase_seed, true, Vector2.ZERO)
		"prop_ash_cairn":
			_add_glow(prop_sprite, "CairnFloor", Color(0.90, 0.46, 0.20), Color(0.82, 0.92, 1.0), 28.0, 0.18, 3.2, 0.16, phase_seed, true, Vector2.ZERO)
		"prop_dead_signal":
			_add_glow(prop_sprite, "SignalFloor", Color(0.32, 0.72, 0.60), Color(0.94, 0.82, 0.44), 34.0, 0.22, 7.2, 0.34, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "SignalLamp", Color(0.44, 0.86, 0.72), Color(1.0, 0.94, 0.72), 12.0, 0.24, 8.8, 0.38, phase_seed, false, Vector2(0.0, -tex_height * 0.76))
		"prop_glass_lamp", "prop_fulgurite":
			_add_glow(prop_sprite, "GlassFloor", Color(0.20, 0.76, 0.74), Color(0.80, 1.0, 0.96), 38.0, 0.24, 2.6, 0.16, phase_seed, true, Vector2.ZERO)
		"prop_wax_candles", "prop_amber_block":
			_add_glow(prop_sprite, "WaxFloor", Color(0.98, 0.60, 0.14), Color(1.0, 0.90, 0.56), 38.0, 0.26, 3.4, 0.16, phase_seed, true, Vector2.ZERO)
		"prop_paper_lantern":
			_add_glow(prop_sprite, "LanternFloor", Color(0.94, 0.68, 0.30), Color(1.0, 0.92, 0.70), 42.0, 0.24, 2.0, 0.10, phase_seed, true, Vector2.ZERO)
		"prop_cave_shroom":
			_add_glow(prop_sprite, "CaveShroomFloor", Color(0.24, 0.78, 0.56), Color(0.68, 1.0, 0.86), 34.0, 0.26, 2.8, 0.16, phase_seed, true, Vector2.ZERO)
		"prop_cave_crystal":
			_add_glow(prop_sprite, "CaveCrystalFloor", Color(0.24, 0.64, 0.96), Color(0.82, 0.98, 1.0), 36.0, 0.26, 3.2, 0.14, phase_seed, true, Vector2.ZERO)
		"prop_cave_torch":
			_add_glow(prop_sprite, "CaveTorchFloor", Color(0.96, 0.54, 0.16), Color(1.0, 0.88, 0.52), 48.0, 0.34, 6.2, 0.20, phase_seed, true, Vector2.ZERO)
			_add_glow(prop_sprite, "CaveTorchFlame", Color(1.0, 0.60, 0.20), Color(1.0, 0.95, 0.68), 14.0, 0.24, 7.8, 0.24, phase_seed, false, Vector2(0.0, -tex_height * 0.74))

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
