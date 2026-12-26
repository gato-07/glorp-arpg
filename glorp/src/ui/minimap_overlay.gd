class_name MinimapOverlay
extends Control

const MAP_WIDTH: float = 140.0
const MAP_HEIGHT: float = 110.0
const HEADER_HEIGHT: float = 14.0
const REDRAW_INTERVAL: float = 0.08

var zone_ref: ZoneData = null
var player_ref: Node2D = null

var _timer: float = 0.0
var _pulse: float = 0.0
var _title_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(MAP_WIDTH, MAP_HEIGHT)
	size = Vector2(MAP_WIDTH, MAP_HEIGHT)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.position = Vector2(6.0, 3.0)
	_title_label.size = Vector2(MAP_WIDTH - 12.0, 12.0)
	_title_label.add_theme_font_size_override("font_size", 8)
	_title_label.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_title_label.add_theme_constant_override("shadow_offset_x", 1)
	_title_label.add_theme_constant_override("shadow_offset_y", 1)
	_title_label.clip_text = true
	_title_label.text = "Mapa"
	add_child(_title_label)

	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)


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
	draw_rect(Rect2(Vector2.ZERO, size).grow(1.0), Color(0.03, 0.025, 0.045, 0.85))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.036, 0.040, 0.066, 0.80))
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), UiTheme.BRASS_BORDER, false, 1.0)

	if zone_ref == null:
		return

	var zw: int = _get_zone_width()
	var zh: int = _get_zone_height()
	if zw <= 0 or zh <= 0:
		return

	var inner := Rect2(4.0, HEADER_HEIGHT + 3.0, size.x - 8.0, size.y - HEADER_HEIGHT - 8.0)
	var fit_x: int = int(floor(inner.size.x / float(zw)))
	var fit_y: int = int(floor(inner.size.y / float(zh)))
	var cell: int = clampi(mini(fit_x, fit_y), 2, 4)

	var player_tile := Vector2i(int(zw * 0.5), int(zh * 0.5))
	var has_player: bool = (player_ref != null and is_instance_valid(player_ref))
	if has_player:
		player_tile = zone_ref.world_to_tile(player_ref.global_position)

	var origin_x: float = inner.position.x + floor((inner.size.x - float(zw * cell)) * 0.5)
	var origin_y: float = inner.position.y + floor((inner.size.y - float(zh * cell)) * 0.5)

	if zw * cell > int(inner.size.x):
		origin_x = inner.position.x + floor(inner.size.x * 0.5) - float(player_tile.x * cell)
	if zh * cell > int(inner.size.y):
		origin_y = inner.position.y + floor(inner.size.y * 0.5) - float(player_tile.y * cell)

	var wall_col := Color(0.68, 0.64, 0.56, 0.80)
	var path_col := Color(0.46, 0.39, 0.30, 0.56)
	var accent_col := Color(0.26, 0.96, 0.90, 0.72)
	var floor_col := Color(0.22, 0.25, 0.34, 0.44)

	for ty: int in range(zh):
		var py: float = origin_y + float(ty * cell)
		if py + float(cell) < inner.position.y or py >= inner.end.y:
			continue
		for tx: int in range(zw):
			if not zone_ref.is_explored(tx, ty):
				continue
			var px: float = origin_x + float(tx * cell)
			if px + float(cell) < inner.position.x or px >= inner.end.x:
				continue
			var tile_val: int = zone_ref.get_tile(tx, ty)
			var col: Color = _classify_tile_color(tile_val, wall_col, path_col, accent_col, floor_col)
			if col.a > 0.0:
				draw_rect(Rect2(px, py, float(cell), float(cell)), col, true)

	# Portals (Void Violet dot)
	for portal_var in zone_ref.portals:
		var ptile: Vector2i = _extract_tile(portal_var)
		if ptile.x < 0 or ptile.y < 0:
			continue
		var pp := _tile_center(origin_x, origin_y, ptile, cell)
		if inner.grow(2.0).has_point(pp):
			draw_rect(Rect2(pp.x - 2.0, pp.y - 2.0, 5.0, 5.0), Color(0.10, 0.04, 0.16, 0.9), true)
			draw_rect(Rect2(pp.x - 1.0, pp.y - 1.0, 3.0, 3.0), UiTheme.VOID_VIOLET, true)

	# Waypoint (Tesla Cyan diamond)
	var wp_tile: Vector2i = zone_ref.waypoint_tile
	if wp_tile.x >= 0 and wp_tile.y >= 0:
		var wp_pos := _tile_center(origin_x, origin_y, wp_tile, cell)
		if inner.grow(2.0).has_point(wp_pos):
			var pts := PackedVector2Array([
				wp_pos + Vector2(0.0, -3.5),
				wp_pos + Vector2(3.5, 0.0),
				wp_pos + Vector2(0.0, 3.5),
				wp_pos + Vector2(-3.5, 0.0),
			])
			draw_colored_polygon(pts, UiTheme.TESLA_CYAN)

	# Boss arena marker (Crimson cross)
	var boss_tile: Vector2i = zone_ref.boss_spawn
	if boss_tile.x >= 0 and boss_tile.y >= 0:
		var bp := _tile_center(origin_x, origin_y, boss_tile, cell)
		if inner.grow(2.0).has_point(bp):
			draw_rect(Rect2(bp.x - 3.0, bp.y - 3.0, 6.0, 6.0), Color(0.79, 0.20, 0.27, 0.40), true)
			draw_line(bp + Vector2(-2.5, -2.5), bp + Vector2(2.5, 2.5), Color("#FF4C5E"), 1.0)
			draw_line(bp + Vector2(-2.5, 2.5), bp + Vector2(2.5, -2.5), Color("#FF4C5E"), 1.0)

	# Player marker (gold pulsing beacon)
	if has_player:
		var pl_pos := _tile_center(origin_x, origin_y, player_tile, cell)
		pl_pos.x = clampf(pl_pos.x, inner.position.x + 2.0, inner.end.x - 2.0)
		pl_pos.y = clampf(pl_pos.y, inner.position.y + 2.0, inner.end.y - 2.0)
		var ring_alpha: float = 0.48 + 0.35 * sin(_pulse)
		draw_rect(Rect2(pl_pos.x - 2.0, pl_pos.y - 2.0, 5.0, 5.0), Color(0.94, 0.79, 0.45, ring_alpha), false, 1.0)
		draw_rect(Rect2(pl_pos.x - 1.0, pl_pos.y - 1.0, 3.0, 3.0), Color("#6CFF6E"), true)
		draw_rect(Rect2(pl_pos.x, pl_pos.y, 1.0, 1.0), Color("#FFFDF0"), true)


func _get_zone_width() -> int:
	return zone_ref.width if zone_ref != null else 0


func _get_zone_height() -> int:
	return zone_ref.height if zone_ref != null else 0


func _classify_tile_color(tile_val: int, wall_col: Color, path_col: Color, accent_col: Color, floor_col: Color) -> Color:
	match tile_val:
		ZoneData.TileType.VOID:
			return Color(0.0, 0.0, 0.0, 0.0)
		ZoneData.TileType.FLOOR:
			return floor_col
		ZoneData.TileType.PATH:
			return path_col
		ZoneData.TileType.WALL:
			return wall_col
		ZoneData.TileType.ACCENT:
			return accent_col
		_:
			return Color(0.0, 0.0, 0.0, 0.0)


func _tile_center(ox: float, oy: float, tile: Vector2i, cell: int) -> Vector2:
	return Vector2(ox + float(tile.x * cell) + float(cell) * 0.5, oy + float(tile.y * cell) + float(cell) * 0.5)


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
