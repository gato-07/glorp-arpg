class_name HeroView
extends Control
## Retrato animado de un personaje sobre un pedestal, a la mayor escala entera que quepa.

const CYCLE: Dictionary = {"idle": 1.2, "walk": 0.62, "attack": 0.5, "dash": 0.4, "cast": 0.6}

var appearance: Dictionary = {}:
	set(v):
		appearance = v
		_frames = PixelArtFactory.get_hero_frames(v, anim)
		queue_redraw()
var anim: String = "idle":
	set(v):
		if anim != v:
			anim = v
			_t = 0.0
			_frames = PixelArtFactory.get_hero_frames(appearance, v)
var flip: bool = false
var active: bool = true
var pedestal: bool = true

var _frames: Array[Texture2D] = []
var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if active and is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	if _frames.is_empty():
		return
	var tex_size: Vector2 = _frames[0].get_size()
	var room: float = size.y - (14.0 if pedestal else 0.0)
	var zoom: float = maxf(1.0, floorf(minf(size.x / tex_size.x, room / tex_size.y)))
	var feet := Vector2(floorf(size.x * 0.5), floorf(room))
	if pedestal:
		_draw_pedestal(feet, tex_size.x * zoom * 0.42)
	var cycle: float = float(CYCLE.get(anim, 0.6))
	var tex: Texture2D = _frames[int(fposmod(_t, cycle) / cycle * float(_frames.size())) % _frames.size()]
	var s: Vector2 = tex.get_size() * zoom
	var tint: Color = Color.WHITE if active else Color(0.62, 0.60, 0.72)
	if flip:
		draw_set_transform(Vector2(feet.x * 2.0, 0.0), 0.0, Vector2(-1.0, 1.0))
	draw_texture_rect(tex, Rect2(Vector2(feet.x - floorf(s.x * 0.5), feet.y - s.y + zoom), s), false, tint)
	draw_set_transform(Vector2.ZERO)


func _draw_pedestal(c: Vector2, r: float) -> void:
	var rows: int = 7
	for y: int in range(-rows, rows + 1):
		var hw: float = floorf(r * sqrt(1.0 - pow(float(y) / float(rows + 1), 2.0)))
		var row := Rect2(c.x - hw, c.y + float(y), hw * 2.0, 1.0)
		draw_rect(Rect2(row.position + Vector2(0.0, 5.0), row.size), Color("#17111f"))
	for y: int in range(-rows, rows + 1):
		var hw: float = floorf(r * sqrt(1.0 - pow(float(y) / float(rows + 1), 2.0)))
		draw_rect(Rect2(c.x - hw, c.y + float(y), hw * 2.0, 1.0), UiTheme.BRASS_DARK if active else Color("#3a3346"))
		var iw: float = floorf((r - 4.0) * sqrt(maxf(0.0, 1.0 - pow(float(y) / float(rows - 1), 2.0))))
		if absi(y) < rows - 1:
			draw_rect(Rect2(c.x - iw, c.y + float(y), iw * 2.0, 1.0), Color("#2a2036"))
	if active:
		for i: int in range(8):
			var a: float = _t * 0.6 + float(i) * TAU / 8.0
			draw_rect(Rect2((c + Vector2(cos(a) * (r - 9.0), sin(a) * 3.0)).floor(), Vector2(2.0, 1.0)), Color(UiTheme.TESLA_CYAN, 0.55 + 0.4 * sin(a)))
