class_name MinimapOverlay
extends Control

const MAP_WIDTH: float = 140.0
const MAP_HEIGHT: float = 110.0
const HEADER_HEIGHT: float = 14.0
## Franja de abajo con lo pendiente de la zona.
const GOAL_HEIGHT: float = 11.0
const REDRAW_INTERVAL: float = 0.08
## Mapa grande: segunda pulsación de Tab. Cabe por encima del HUD (273 px).
const LARGE_SIZE: Vector2 = Vector2(312.0, 254.0)
const LARGE_POS: Vector2 = Vector2(164.0, 12.0)

const WALL_COL: Color = Color(0.68, 0.64, 0.56, 0.80)
const PATH_COL: Color = Color(0.46, 0.39, 0.30, 0.70)
const ACCENT_COL: Color = Color(0.26, 0.96, 0.90, 0.72)
const FLOOR_COL: Color = Color(0.22, 0.25, 0.34, 0.60)
## Lo recordado de otras expediciones y aún no visto en esta se dibuja más apagado.
const RECALLED: float = 0.55
const GAP_COL: Color = Color(0.10, 0.20, 0.32, 0.55)

var zone_ref: ZoneData = null
var player_ref: Node2D = null
## Lo que se sabe de la zona en esta expedición; null fuera del mundo.
var memory: ZoneMemory = null

var _timer: float = 0.0
var _pulse: float = 0.0
var _frame: StyleBox
var _title_label: Label
var _goal_label: Label
var _large: bool = false
var _corner_pos: Vector2 = Vector2.ZERO
# Un píxel por casilla explorada; solo se repinta el entorno del jugador cuando descubre algo
var _map_img: Image = null
var _map_tex: ImageTexture = null
var _map_zone: ZoneData = null
var _map_version: int = -1


func _ready() -> void:
	# El marco va sin fondo: debajo se sigue viendo la zona
	_frame = PanelFrameArt.panel_box()
	(_frame as StyleBoxTexture).draw_center = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(MAP_WIDTH, MAP_HEIGHT)
	size = Vector2(MAP_WIDTH, MAP_HEIGHT)

	_title_label = _make_label(8, UiTheme.BRASS_BRIGHT)
	_title_label.position = Vector2(6.0, 3.0)
	_title_label.text = "Mapa"
	_goal_label = _make_label(7, UiTheme.TEXT_PARCHMENT)
	_goal_label.add_theme_constant_override("line_spacing", 0) # con dos líneas no pisa el marco
	_goal_label.position = Vector2(6.0, MAP_HEIGHT - GOAL_HEIGHT - 1.0)

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)


func _make_label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(MAP_WIDTH - 12.0, 12.0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.clip_text = true
	add_child(l)
	return l


func _goal_height() -> float:
	return GOAL_HEIGHT * float(_goal_label.text.count("\n") + 1) if _goal_label.text != "" else 0.0


## Tab: oculto, esquina, grande, oculto.
func cycle() -> void:
	if not visible:
		_corner_pos = position
		_set_large(false)
		visible = true
	elif not _large:
		_set_large(true)
	else:
		_set_large(false)
		visible = false


func is_large() -> bool:
	return _large


func _set_large(on: bool) -> void:
	if on == _large:
		return
	_large = on
	custom_minimum_size = LARGE_SIZE if on else Vector2(MAP_WIDTH, MAP_HEIGHT)
	size = custom_minimum_size
	position = LARGE_POS if on else _corner_pos
	_title_label.size.x = size.x - 12.0
	_goal_label.size.x = size.x - 12.0
	_update_title()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta * 4.5
	_timer += delta
	if _timer >= REDRAW_INTERVAL:
		_timer = 0.0
		_update_title()
		queue_redraw()


func _update_title() -> void:
	var goal: String = memory.objective() if memory != null else ""
	# En la esquina no cabe entero: lo de la caverna baja a otra línea
	if not _large and goal.contains(" · Caverna"):
		goal = goal.replace(" · Caverna", "\nCaverna")
	_goal_label.text = goal
	_goal_label.position.y = size.y - _goal_height() - 1.0
	if zone_ref == null:
		_title_label.text = "Mapa"
		return
	if "display_name" in zone_ref and String(zone_ref.display_name) != "":
		_title_label.text = String(zone_ref.display_name)
	elif "id" in zone_ref:
		_title_label.text = String(zone_ref.id).capitalize()
	else:
		_title_label.text = "Mapa"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.036, 0.040, 0.066, 0.80))
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))

	if zone_ref == null:
		return

	var zw: int = _get_zone_width()
	var zh: int = _get_zone_height()
	if zw <= 0 or zh <= 0:
		return

	var inner := Rect2(4.0, HEADER_HEIGHT + 3.0, size.x - 8.0, size.y - HEADER_HEIGHT - 8.0 - _goal_height())
	var fit: float = minf(inner.size.x / float(zw), inner.size.y / float(zh))
	# De medio en medio píxel: en el mapa grande las zonas mayores deben verse enteras
	var cell: float = clampf(floorf(fit * 2.0) * 0.5, 1.0, 5.0) if _large else clampf(floorf(fit), 2.0, 4.0)

	var player_tile := Vector2i(int(zw * 0.5), int(zh * 0.5))
	var has_player: bool = (player_ref != null and is_instance_valid(player_ref))
	if has_player:
		player_tile = zone_ref.world_to_tile(player_ref.global_position)

	# Centrado en el jugador sin enseñar más allá del borde del mapa
	var origin_x: float = _scroll_origin(inner.position.x, inner.size.x, zw, cell, player_tile.x)
	var origin_y: float = _scroll_origin(inner.position.y, inner.size.y, zh, cell, player_tile.y)

	_refresh_map(player_tile)
	var shown: Rect2 = inner.intersection(Rect2(origin_x, origin_y, float(zw) * cell, float(zh) * cell))
	draw_texture_rect_region(_map_tex, shown, Rect2((shown.position - Vector2(origin_x, origin_y)) / cell, shown.size / cell))

	# Cofres vistos y sin abrir (dorado)
	for ch: Vector2i in zone_ref.chests:
		if zone_ref.is_seen(ch.x, ch.y) and not Net.world.opened_chests().has(zone_ref.chest_key(ch)):
			var cp := _tile_center(origin_x, origin_y, ch, cell)
			if inner.has_point(cp):
				draw_rect(Rect2(cp.x - 1.5, cp.y - 1.5, 3.0, 3.0), Color("#FFD94A"), true)

	# Portals (Void Violet dot)
	for portal_var in zone_ref.portals:
		var ptile: Vector2i = _extract_tile(portal_var)
		if ptile.x < 0 or ptile.y < 0:
			continue
		var pp := _pinned(_tile_center(origin_x, origin_y, ptile, cell), inner)
		draw_rect(Rect2(pp.x - 2.0, pp.y - 2.0, 5.0, 5.0), Color(0.10, 0.04, 0.16, 0.9), true)
		draw_rect(Rect2(pp.x - 1.0, pp.y - 1.0, 3.0, 3.0), UiTheme.VOID_VIOLET, true)

	# Waypoint (Tesla Cyan diamond)
	var wp_tile: Vector2i = zone_ref.waypoint_tile
	if wp_tile.x >= 0 and wp_tile.y >= 0:
		var wp_pos := _pinned(_tile_center(origin_x, origin_y, wp_tile, cell), inner)
		var pts := PackedVector2Array([
			wp_pos + Vector2(0.0, -3.5),
			wp_pos + Vector2(3.5, 0.0),
			wp_pos + Vector2(0.0, 3.5),
			wp_pos + Vector2(-3.5, 0.0),
		])
		draw_colored_polygon(pts, UiTheme.TESLA_CYAN)

	# Alijo del Bastión
	if zone_ref.stash_tile.x >= 0:
		var sp := _pinned(_tile_center(origin_x, origin_y, zone_ref.stash_tile, cell), inner)
		draw_texture(StashArt.mark(), (sp - StashArt.mark().get_size() * 0.5).round())

	# Lugares de interés ya descubiertos; apagados si no les queda nada
	if memory != null:
		for i: int in range(zone_ref.pois.size()):
			if bool(memory.pois[i]["found"]):
				var spent: bool = int(memory.pois[i]["stage"]) == PoiDirector.DONE
				var mark: Texture2D = PoiArt.mark(str(zone_ref.pois[i]["kind"]), Color("#8A8798") if spent else PoiCatalog.color(zone_ref.pois[i]))
				var at := _pinned(_tile_center(origin_x, origin_y, zone_ref.pois[i]["tile"] as Vector2i, cell), inner)
				draw_texture(mark, (at - mark.get_size() * 0.5).round())
	var gate: Node2D = get_tree().get_first_node_in_group("town_portal") as Node2D
	if gate != null:
		var gp := _pinned(_tile_center(origin_x, origin_y, zone_ref.world_to_tile(gate.global_position), cell), inner)
		draw_rect(Rect2(gp.x - 2.0, gp.y - 3.0, 5.0, 7.0), Color("#DFF2FF"), true)
		draw_rect(Rect2(gp.x - 1.0, gp.y - 2.0, 3.0, 5.0), Color("#2F7FE8"), true)

	# Boca de la caverna, o de la planta siguiente: solo si ya se ha visto
	var mouth: Vector2i = zone_ref.cave_tile
	if mouth.x >= 0 and zone_ref.is_explored(mouth.x, mouth.y):
		var icon: Texture2D = CaveMouth.mark(Color("#8A8798") if memory != null and memory.cave == ZoneMemory.Cave.EXPLORED else Color("#FFF0C8"))
		var mp := _pinned(_tile_center(origin_x, origin_y, mouth, cell), inner)
		draw_texture(icon, (mp - icon.get_size() * 0.5).round())

	# Jefe o guardián: aspa roja o dorada, gris cuando ya ha caído. Bajo tierra hay que encontrarlo
	var boss_tile: Vector2i = zone_ref.boss_spawn if zone_ref.boss_spawn.x >= 0 else zone_ref.guardian_tile
	if boss_tile.x >= 0 and (not zone_ref.underground or zone_ref.is_explored(boss_tile.x, boss_tile.y)):
		var bp := _pinned(_tile_center(origin_x, origin_y, boss_tile, cell), inner)
		var cross: Color = Color("#77747F") if memory != null and memory.chief_dead() else (Color("#FF4C5E") if zone_ref.boss_spawn.x >= 0 else Enemy.GUARDIAN_GOLD)
		draw_rect(Rect2(bp.x - 3.0, bp.y - 3.0, 6.0, 6.0), Color(cross.darkened(0.3), 0.40), true)
		draw_line(bp + Vector2(-2.5, -2.5), bp + Vector2(2.5, 2.5), cross, 1.0)
		draw_line(bp + Vector2(-2.5, 2.5), bp + Vector2(2.5, -2.5), cross, 1.0)

	# Player marker (gold pulsing beacon)
	if has_player:
		var pl_pos := _tile_center(origin_x, origin_y, player_tile, cell)
		pl_pos.x = clampf(pl_pos.x, inner.position.x + 2.0, inner.end.x - 2.0)
		pl_pos.y = clampf(pl_pos.y, inner.position.y + 2.0, inner.end.y - 2.0)
		var ring_alpha: float = 0.48 + 0.35 * sin(_pulse)
		draw_rect(Rect2(pl_pos.x - 2.0, pl_pos.y - 2.0, 5.0, 5.0), Color(0.94, 0.79, 0.45, ring_alpha), false, 1.0)
		draw_rect(Rect2(pl_pos.x - 1.0, pl_pos.y - 1.0, 3.0, 3.0), Color("#6CFF6E"), true)
		draw_rect(Rect2(pl_pos.x, pl_pos.y, 1.0, 1.0), Color("#FFFDF0"), true)

	for ally: Dictionary in Net.allies():
		var spot: Vector2 = _pinned(_tile_center(origin_x, origin_y, zone_ref.world_to_tile(ally["pos"]), cell), inner)
		draw_rect(Rect2(spot.x - 2.0, spot.y - 2.0, 5.0, 5.0), Color(0.02, 0.02, 0.04, 0.90), true)
		draw_rect(Rect2(spot.x - 1.0, spot.y - 1.0, 3.0, 3.0), Color("#73737A") if ally["down"] else ally["color"], true)


func _get_zone_width() -> int:
	return zone_ref.width if zone_ref != null else 0


func _get_zone_height() -> int:
	return zone_ref.height if zone_ref != null else 0


func _scroll_origin(from: float, span: float, tiles: int, cell: float, focus: int) -> float:
	var total: float = float(tiles) * cell
	if total <= span:
		return from + floorf((span - total) * 0.5)
	return from + clampf(floorf(span * 0.5) - floorf(float(focus) * cell), floorf(span - total), 0.0)


## Lo que queda fuera del recuadro se pega al borde: así siempre se sabe hacia dónde está.
func _pinned(p: Vector2, inner: Rect2) -> Vector2:
	return Vector2(clampf(p.x, inner.position.x + 3.0, inner.end.x - 3.0), clampf(p.y, inner.position.y + 3.0, inner.end.y - 3.0))


func _refresh_map(player_tile: Vector2i) -> void:
	var full: bool = _map_zone != zone_ref or _map_tex == null
	if not full and _map_version == zone_ref.explored_version:
		return
	# Si se exploró con el mapa cerrado no basta con el entorno del jugador
	var area := Rect2i(0, 0, zone_ref.width, zone_ref.height)
	if not full and zone_ref.explored_version - _map_version < 60:
		area = area.intersection(Rect2i(player_tile - Vector2i(12, 12), Vector2i(25, 25)))
	if full:
		_map_zone = zone_ref
		_map_img = Image.create_empty(zone_ref.width, zone_ref.height, false, Image.FORMAT_RGBA8)
	_map_version = zone_ref.explored_version
	for ty: int in range(area.position.y, area.end.y):
		for tx: int in range(area.position.x, area.end.x):
			if zone_ref.is_explored(tx, ty):
				var c: Color = _tile_color(zone_ref.get_tile(tx, ty))
				if not zone_ref.is_seen(tx, ty):
					c.a *= RECALLED
				_map_img.set_pixel(tx, ty, c)
	if full:
		_map_tex = ImageTexture.create_from_image(_map_img)
	else:
		_map_tex.update(_map_img)


func _tile_color(tile_val: int) -> Color:
	match tile_val:
		ZoneData.TileType.FLOOR:
			return FLOOR_COL
		ZoneData.TileType.PATH:
			return PATH_COL
		ZoneData.TileType.WALL:
			return WALL_COL
		ZoneData.TileType.ACCENT:
			return ACCENT_COL
		ZoneData.TileType.GAP:
			return GAP_COL
	return Color(0.0, 0.0, 0.0, 0.0)


func _tile_center(ox: float, oy: float, tile: Vector2i, cell: float) -> Vector2:
	return Vector2(ox, oy) + (Vector2(tile) + Vector2(0.5, 0.5)) * cell


func _extract_tile(raw: Variant) -> Vector2i:
	if raw is Dictionary:
		var d: Dictionary = raw
		if d.has("tile"):
			return _to_vec2i(d["tile"])
		if d.has("pos"):
			return zone_ref.world_to_tile(d["pos"] as Vector2) if d["pos"] is Vector2 else _to_vec2i(d["pos"])
	return Vector2i(-1, -1)


func _to_vec2i(raw: Variant) -> Vector2i:
	if raw is Vector2i:
		return raw as Vector2i
	if raw is Vector2:
		var v: Vector2 = raw as Vector2
		return Vector2i(int(round(v.x)), int(round(v.y)))
	return Vector2i(-1, -1)
