class_name MealScene
extends Control
## Viñeta animada de la cocina de Moraga sincronizada con MealJingle.
## Se superpone centrada en 640x360 sin pausar el árbol y consume toda entrada mientras vive.

signal finished()

const VIEW_FALLBACK: Vector2 = Vector2(640.0, 360.0)
const CARD_SIZE: Vector2 = Vector2(380.0, 210.0)
const FRAME_PAD: float = 3.0
const STAGE_SIZE: Vector2 = Vector2(CARD_SIZE.x - FRAME_PAD * 2.0, CARD_SIZE.y - FRAME_PAD * 2.0)
const PIXEL_SCALE: int = 3
const DISH_SCALE: int = 2
const SKIP_GUARD: float = 0.4
const GLORP_GREEN: Color = Color("#4FE39A")
const GLORP_BRIGHT: Color = Color("#A8FFD0")
## Platos con luz propia: color del resplandor sobre la mesa y de las migas.
const DISH_LIGHT: Dictionary = {
	"dish_beans": Color("#4FE39A"),
	"dish_potage": Color("#4FE39A"),
	"dish_sunflower": Color("#FFC940"),
	"dish_scramble": Color("#FFC940"),
}

# Puntos de apoyo en el escenario (coordenadas locales del interior 374x204, anclados por la base)
const STOVE_BASE: Vector2 = Vector2(304.0, 152.0)
const MORAGA_COOK_BASE: Vector2 = Vector2(288.0, 174.0)
const MORAGA_SERVE_BASE: Vector2 = Vector2(268.0, 178.0)
const TABLE_BASE: Vector2 = Vector2(182.0, 190.0)
const STOOL_BASE: Vector2 = Vector2(88.0, 176.0)
const HERO_BASE: Vector2 = Vector2(92.0, 170.0)

var _stage: _MealStage
var _music: AudioStreamPlayer
var _playing: bool = false
var _finished_emitted: bool = false
var _elapsed: float = 0.0
var _dish_id: String = MealCatalog.HOUSE_DISH
var _dish_name: String = "Plato de la Casa"
var _sfx_fired: Dictionary = {}

# Texturas cacheadas al iniciar cada reproducción
var _hero_sit: Array[Texture2D] = []
var _hero_eat: Array[Texture2D] = []
var _moraga_idle: Array[Texture2D] = []
var _moraga_cook: Array[Texture2D] = []
var _moraga_serve: Array[Texture2D] = []
var _moraga_special: Array[Texture2D] = []
var _stove_frames: Array[Texture2D] = []
var _table_tex: Texture2D = null
var _stool_tex: Texture2D = null
var _dish_tex: Texture2D = null


class _MealStage:
	extends Control

	var owner_scene: MealScene = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip_contents = true

	func _draw() -> void:
		if owner_scene != null:
			owner_scene._draw_stage(self)


func _ready() -> void:
	visible = false
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 60

	_stage = _MealStage.new()
	_stage.owner_scene = self
	add_child(_stage)

	_music = AudioStreamPlayer.new()
	_music.name = "MealJinglePlayer"
	_music.bus = "Music"
	add_child(_music)

	_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _stage != null:
		_layout()


func play(dish: Dictionary, stream: AudioStreamWAV) -> void:
	_dish_id = str(dish.get("id", MealCatalog.HOUSE_DISH))
	_dish_name = str(dish.get("name", "Plato de la Casa"))
	_load_textures()

	_elapsed = 0.0
	_sfx_fired.clear()
	_finished_emitted = false
	_playing = true

	_layout()
	visible = true
	set_process(true)

	if _music != null:
		_music.stop()
		_music.stream = stream
		if stream != null:
			_music.play()

	queue_redraw()
	if _stage != null:
		_stage.queue_redraw()


func skip() -> void:
	if not _playing:
		return
	_finish()


func _finish() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	_playing = false
	visible = false
	set_process(false)
	if _music != null:
		_music.stop()
	finished.emit()


func _load_textures() -> void:
	var appearance: Dictionary = GameState.appearance if GameState != null else HeroArt.default_appearance()
	_hero_sit = PixelArtFactory.get_hero_frames(appearance, "sit")
	_hero_eat = PixelArtFactory.get_hero_frames(appearance, "eat")
	_moraga_idle = PixelArtFactory.get_animation_frames("npc_moraga", "idle")
	_moraga_cook = PixelArtFactory.get_animation_frames("npc_moraga", "cook")
	_moraga_serve = PixelArtFactory.get_animation_frames("npc_moraga", "serve")
	_moraga_special = PixelArtFactory.get_animation_frames("npc_moraga", "special")
	_stove_frames = PixelArtFactory.get_animation_frames("prop_stove", "idle")
	_table_tex = PixelArtFactory.get_sprite("prop_round_table")
	_stool_tex = PixelArtFactory.get_sprite("prop_stool")
	_dish_tex = PixelArtFactory.get_item_icon(_dish_id)


func _card_rect() -> Rect2:
	var view: Vector2 = size if size.x >= CARD_SIZE.x and size.y >= CARD_SIZE.y else VIEW_FALLBACK
	var pos: Vector2 = ((view - CARD_SIZE) * 0.5).floor()
	return Rect2(pos, CARD_SIZE)


func _layout() -> void:
	if _stage == null:
		return
	var card: Rect2 = _card_rect()
	_stage.position = card.position + Vector2(FRAME_PAD, FRAME_PAD)
	_stage.size = STAGE_SIZE


# --- Entrada y reloj ----------------------------------------------------------

# Consume toda entrada de teclado y ratón mientras la viñeta esté visible.
func _input(event: InputEvent) -> void:
	if not visible or not _playing:
		return
	var vp: Viewport = get_viewport()
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if vp != null:
			vp.set_input_as_handled()
		if key.pressed and not key.echo and _elapsed >= SKIP_GUARD:
			var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
				skip()
	elif event is InputEventMouse:
		if vp != null:
			vp.set_input_as_handled()
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and _elapsed >= SKIP_GUARD:
				skip()


func _process(delta: float) -> void:
	if not visible or not _playing:
		return
	_elapsed += maxf(0.0, delta)
	_tick_sfx()
	if _elapsed >= MealJingle.LENGTH:
		_finish()
		return
	queue_redraw()
	if _stage != null:
		_stage.queue_redraw()


func _tick_sfx() -> void:
	var t_toss: float = float(MealJingle.BEATS["toss"])
	var t_serve: float = float(MealJingle.BEATS["serve"])
	var t_eat: float = float(MealJingle.BEATS["eat"])
	var t_fin: float = float(MealJingle.BEATS["finale"])
	_once_sfx("sizzle_a", 0.06, "cook_sizzle", 0.05, -10.0)
	_once_sfx("sizzle_b", 0.92, "cook_sizzle", 0.08, -9.0)
	_once_sfx("toss", t_toss, "swing", 0.04, -9.0)
	_once_sfx("serve_hit", t_serve, "equip", 0.03, -6.0)
	_once_sfx("serve_glorp", t_serve + 0.03, "emerald_chime", 0.02, -11.0)
	var eat_span: float = maxf(0.4, t_fin - t_eat)
	for i: int in range(4):
		_once_sfx("bite_%d" % i, t_eat + eat_span * (0.12 + float(i) * 0.22), "meal_bite", 0.10, -8.0)
	_once_sfx("moraga_nod", t_fin + 0.08, "voice_cook", 0.03, -10.0)


func _once_sfx(tag: String, at: float, sfx_id: String, jitter: float, db: float) -> void:
	if _elapsed < at or _sfx_fired.has(tag):
		return
	_sfx_fired[tag] = true
	if SoundManager != null and SoundManager.has_method("play_sfx"):
		SoundManager.play_sfx(sfx_id, jitter, db)


# --- Dibujo del marco y fondo oscurecido --------------------------------------

func _draw() -> void:
	if not visible:
		return
	var view: Vector2 = size if size.x >= CARD_SIZE.x and size.y >= CARD_SIZE.y else VIEW_FALLBACK
	var fade: float = clampf(_elapsed / 0.14, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.025, 0.028, 0.045, 0.74 * fade))

	var card: Rect2 = _card_rect()
	var tl: Vector2 = card.position
	var br: Vector2 = card.end

	# Sombra y marco estilo UiTheme / UiArt
	draw_rect(Rect2(tl + Vector2(4.0, 5.0), card.size), Color(0.0, 0.0, 0.0, 0.45 * fade))
	draw_rect(card.grow(2.0), UiArt.INK)
	draw_rect(card.grow(1.0), UiTheme.BRASS_BORDER)
	draw_rect(card, UiTheme.BRASS_DARK)
	draw_rect(card.grow(-2.0), Color("#120e16"))

	# Herrajes en las esquinas y cimera superior (sobre el borde de la viñeta)
	var corner_tex: Texture2D = UiArt.corner()
	for c: Array in [
		[tl, Vector2(1.0, 1.0)],
		[Vector2(br.x, tl.y), Vector2(-1.0, 1.0)],
		[Vector2(tl.x, br.y), Vector2(1.0, -1.0)],
		[br, Vector2(-1.0, -1.0)],
	]:
		draw_set_transform(c[0] as Vector2, 0.0, c[1] as Vector2)
		draw_texture(corner_tex, Vector2(-7.0, -7.0))
		draw_rect(Rect2(-1.0, 0.0, 3.0, 1.0), GLORP_GREEN)
		draw_rect(Rect2(0.0, -1.0, 1.0, 3.0), GLORP_GREEN)
	draw_set_transform(Vector2.ZERO)
	draw_texture(UiArt.crest(), Vector2(floorf(tl.x + card.size.x * 0.5) - 30.0, tl.y - 8.0))

	if _elapsed >= SKIP_GUARD:
		var font: Font = get_theme_default_font()
		var hint: String = "E / Clic para saltar"
		var pos := Vector2(tl.x, br.y + 13.0)
		draw_string_outline(font, pos, hint, HORIZONTAL_ALIGNMENT_RIGHT, card.size.x - 4.0, 8, 3, UiArt.INK)
		draw_string(font, pos, hint, HORIZONTAL_ALIGNMENT_RIGHT, card.size.x - 4.0, 8, Color(UiTheme.TEXT_MUTED, 0.85))


# --- Dibujo del escenario interior (374x204) ----------------------------------

func _draw_stage(c: Control) -> void:
	var t: float = _elapsed
	var t_toss: float = float(MealJingle.BEATS["toss"])
	var t_serve: float = float(MealJingle.BEATS["serve"])
	var t_eat: float = float(MealJingle.BEATS["eat"])
	var t_fin: float = float(MealJingle.BEATS["finale"])

	# Pequeña sacudida de cámara al servir el plato
	var shake := Vector2.ZERO
	if t >= t_serve and t < t_serve + 0.22:
		var k: float = 1.0 - (t - t_serve) / 0.22
		var amp: float = roundf(3.0 * k)
		shake = Vector2(amp if int(t * 50.0) % 2 == 0 else -amp, roundf(2.0 * k))

	_draw_kitchen_backdrop(c, t, shake)

	# 1. Cocina (fondo derecho, animada; se ajusta para no salirse sea cual sea su ancho real)
	var stove_tex: Texture2D = _anim_frame(_stove_frames, int(t * 7.0), true)
	var stove_w: float = float(stove_tex.get_width() * PIXEL_SCALE) if stove_tex != null else 156.0
	var stove_base := Vector2(roundf(minf(STOVE_BASE.x, STAGE_SIZE.x - 4.0 - stove_w * 0.5)), STOVE_BASE.y) + shake
	_draw_grounded(c, stove_tex, stove_base, PIXEL_SCALE)
	_draw_hearth_embers(c, stove_tex, stove_base, t)

	# 2. Moraga (cocina junto a la lumbre, se acerca para servir, observa y asiente)
	var moraga_base: Vector2 = _moraga_pos(t, t_toss, t_serve) + shake
	var moraga_tex: Texture2D = _moraga_frame(t, t_toss, t_serve, t_eat, t_fin)
	_draw_shadow(c, moraga_base, 36.0, 10.0)
	_draw_grounded(c, moraga_tex, moraga_base, PIXEL_SCALE)
	if t < t_toss:
		_draw_pan_toss_bits(c, moraga_tex, moraga_base, t)

	# 3. Mesa redonda (centro en primer plano)
	var table_base: Vector2 = TABLE_BASE + shake
	_draw_shadow(c, table_base + Vector2(0.0, -3.0), 74.0, 16.0)
	_draw_grounded(c, _table_tex, table_base, PIXEL_SCALE)

	# 4. Taburete y héroe a la izquierda mirando a la mesa
	var stool_base: Vector2 = STOOL_BASE + shake
	_draw_shadow(c, stool_base, 22.0, 7.0)
	_draw_grounded(c, _stool_tex, stool_base, PIXEL_SCALE)

	var hero_hop: float = 0.0
	if t >= t_serve and t < t_serve + 0.22:
		hero_hop = -roundf(sin(((t - t_serve) / 0.22) * PI) * 4.0)
	elif t >= t_fin and t < t_fin + 0.30:
		hero_hop = -roundf(sin(((t - t_fin) / 0.30) * PI) * 5.0)
	var hero_base: Vector2 = HERO_BASE + Vector2(0.0, hero_hop) + shake
	var hero_tex: Texture2D = _hero_frame(t, t_eat, t_fin)
	_draw_grounded(c, hero_tex, hero_base, PIXEL_SCALE, HeroArt.H - HeroArt.GROUND)

	# 5. Plato (vuela en "toss", cae con golpe/vapor/glorp en "serve", se vacía en "eat")
	var table_top_y: float = _table_surface_y(table_base)
	var dish_rest_base := Vector2(table_base.x - 14.0, table_top_y + 12.0)
	_draw_dish_sequence(c, t, t_toss, t_serve, t_eat, t_fin, moraga_tex, moraga_base, dish_rest_base)

	# 6. Efectos de servido, migas de comida y remate triunfal
	if t >= t_serve and t < t_serve + 0.75:
		_draw_serve_burst(c, dish_rest_base - Vector2(0.0, 22.0), (t - t_serve) / 0.75)
	if t >= t_serve and t < t_fin - 0.15:
		var steam_fade: float = clampf(1.0 - maxf(0.0, t - t_eat) / maxf(0.2, t_fin - t_eat), 0.15, 1.0)
		_draw_steam(c, dish_rest_base - Vector2(0.0, 26.0), t - t_serve, steam_fade)
	if t >= t_eat and t < t_fin:
		_draw_eat_crumbs(c, dish_rest_base - Vector2(18.0, 24.0), t - t_eat)
	if t >= t_fin:
		_draw_finale_sparkles(c, hero_base - Vector2(0.0, 48.0), dish_rest_base - Vector2(0.0, 12.0), t - t_fin)
		_draw_dish_banner(c, t - t_fin)


func _draw_kitchen_backdrop(c: Control, t: float, shake: Vector2) -> void:
	var w: float = STAGE_SIZE.x
	var h: float = STAGE_SIZE.y
	var wall_h: float = 114.0

	# Pared de piedra cálida de taberna
	c.draw_rect(Rect2(0.0, 0.0, w, wall_h), Color("#1d1720"))
	for row: int in range(6):
		var y: float = float(row) * 18.0 + shake.y
		var off: float = 15.0 if row % 2 == 1 else 0.0
		c.draw_rect(Rect2(0.0, y, w, 1.0), Color("#120e16"))
		for col: int in range(13):
			var x: float = float(col) * 32.0 - off + shake.x
			var tone: Color = Color("#261e28") if (row + col) % 3 != 0 else Color("#2c222b")
			c.draw_rect(Rect2(x + 1.0, y + 1.0, 30.0, 16.0), tone)
			c.draw_rect(Rect2(x + 1.0, y + 1.0, 30.0, 1.0), Color(0.24, 0.19, 0.23, 0.6))

	# Resplandor cálido del fogón sobre la pared derecha
	var flicker: float = 0.88 + 0.12 * sin(t * 17.0)
	var hearth := Vector2(304.0, 96.0) + shake
	for r: Array in [[96.0, 0.10], [66.0, 0.16], [40.0, 0.22]]:
		c.draw_circle(hearth, float(r[0]), Color(1.0, 0.52, 0.16, float(r[1]) * flicker))

	# Estante de madera con cacharros en la pared izquierda (por debajo de la banda final)
	var sy: float = 60.0 + shake.y
	c.draw_rect(Rect2(18.0 + shake.x, sy, 126.0, 5.0), Color("#3d2618"))
	c.draw_rect(Rect2(18.0 + shake.x, sy, 126.0, 2.0), Color("#6b4428"))
	c.draw_rect(Rect2(28.0 + shake.x, sy + 5.0, 6.0, 7.0), Color("#2a1911"))
	c.draw_rect(Rect2(124.0 + shake.x, sy + 5.0, 6.0, 7.0), Color("#2a1911"))
	# Tarro verde de glorp y tarros de especias sobre el estante
	c.draw_rect(Rect2(34.0 + shake.x, sy - 14.0, 12.0, 14.0), Color("#1d3a36"))
	c.draw_rect(Rect2(36.0 + shake.x, sy - 11.0, 8.0, 9.0), GLORP_GREEN)
	c.draw_rect(Rect2(37.0 + shake.x, sy - 16.0, 6.0, 2.0), Color("#8a5c36"))
	c.draw_rect(Rect2(56.0 + shake.x, sy - 11.0, 10.0, 11.0), Color("#7a4626"))
	c.draw_rect(Rect2(72.0 + shake.x, sy - 15.0, 9.0, 15.0), Color("#5c3244"))
	c.draw_rect(Rect2(92.0 + shake.x, sy - 9.0, 14.0, 9.0), Color("#b88636"))
	# Ollas de cobre colgadas bajo el estante
	for px: float in [44.0, 76.0, 108.0]:
		c.draw_rect(Rect2(px + shake.x, sy + 5.0, 2.0, 8.0), Color("#14121d"))
		c.draw_circle(Vector2(px + 1.0 + shake.x, sy + 18.0), 7.0, Color("#8a4f28"))
		c.draw_circle(Vector2(px - 1.0 + shake.x, sy + 16.0), 3.0, Color("#cc7c40"))

	# Zócalo de madera
	c.draw_rect(Rect2(0.0, wall_h - 8.0 + shake.y, w, 8.0), Color("#3d2618"))
	c.draw_rect(Rect2(0.0, wall_h - 8.0 + shake.y, w, 2.0), Color("#6b4428"))
	c.draw_rect(Rect2(0.0, wall_h - 1.0 + shake.y, w, 1.0), UiArt.INK)

	# Suelo de tablones de taberna
	c.draw_rect(Rect2(0.0, wall_h + shake.y, w, h - wall_h + 6.0), Color("#2c201b"))
	for i: int in range(6):
		var py: float = wall_h + float(i) * 16.0 + shake.y
		c.draw_rect(Rect2(0.0, py, w, 1.0), Color("#1a1312"))
		c.draw_rect(Rect2(0.0, py + 1.0, w, 2.0), Color("#3a2a22"))
		var joint: float = fposmod(float(i * 97 + 42), w)
		c.draw_rect(Rect2(joint + shake.x, py, 1.0, 16.0), Color("#1a1312"))
	# Halo cálido del fuego en el suelo
	c.draw_circle(Vector2(276.0, 166.0) + shake, 78.0, Color(1.0, 0.60, 0.22, 0.08 * flicker))


func _draw_shadow(c: Control, base: Vector2, rx: float, ry: float) -> void:
	var pts := PackedVector2Array()
	for i: int in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(roundf(base.x + cos(a) * rx), roundf(base.y - 2.0 + sin(a) * ry)))
	c.draw_colored_polygon(pts, Color(0.04, 0.03, 0.06, 0.42))


# Dibuja cualquier textura anclada por su base horizontalmente centrada, usando su tamaño real.
func _draw_grounded(c: Control, tex: Texture2D, base: Vector2, scale_i: int, foot_pad: int = 0) -> void:
	if tex == null:
		return
	var sz: Vector2 = tex.get_size() * float(scale_i)
	var pos := Vector2(roundf(base.x - sz.x * 0.5), roundf(base.y - (tex.get_height() - float(foot_pad)) * float(scale_i)))
	c.draw_texture_rect(tex, Rect2(pos, sz), false)


func _table_surface_y(table_base: Vector2) -> float:
	var h: float = float(_table_tex.get_height() * PIXEL_SCALE) if _table_tex != null else 114.0
	return roundf(table_base.y - h * 0.50)


func _anim_frame(frames: Array[Texture2D], idx: int, loop: bool) -> Texture2D:
	if frames.is_empty():
		return null
	var i: int = posmod(idx, frames.size()) if loop else clampi(idx, 0, frames.size() - 1)
	return frames[i]


func _moraga_pos(t: float, t_toss: float, t_serve: float) -> Vector2:
	if t < t_toss:
		return MORAGA_COOK_BASE
	if t < t_serve:
		var u: float = clampf((t - t_toss) / maxf(0.01, t_serve - t_toss), 0.0, 1.0)
		var smooth: float = u * u * (3.0 - 2.0 * u)
		return MORAGA_COOK_BASE.lerp(MORAGA_SERVE_BASE, smooth).round()
	return MORAGA_SERVE_BASE


func _moraga_frame(t: float, t_toss: float, t_serve: float, t_eat: float, t_fin: float) -> Texture2D:
	if t < t_toss:
		return _anim_frame(_moraga_cook, int(t * 10.0), true)
	if t < t_serve:
		var u: float = clampf((t - t_toss) / maxf(0.01, t_serve - t_toss), 0.0, 1.0)
		var half: int = maxi(1, _moraga_serve.size() / 2)
		return _anim_frame(_moraga_serve, int(u * float(half)), false)
	if t < t_eat:
		var u: float = clampf((t - t_serve) / maxf(0.01, t_eat - t_serve), 0.0, 1.0)
		var half: int = _moraga_serve.size() / 2
		return _anim_frame(_moraga_serve, half + int(u * float(maxi(1, _moraga_serve.size() - half))), false)
	if t < t_fin:
		return _anim_frame(_moraga_idle, int((t - t_eat) * 7.0), true)
	return _anim_frame(_moraga_special, int((t - t_fin) * 10.0), false)


func _hero_frame(t: float, t_eat: float, t_fin: float) -> Texture2D:
	if t >= t_eat and t < t_fin:
		var idx: int = HeroMotion.loop_frame("eat", t - t_eat)
		return _anim_frame(_hero_eat, idx, true)
	var idx: int = HeroMotion.loop_frame("sit", t)
	return _anim_frame(_hero_sit, idx, true)


# --- Plato y partículas de la secuencia ---------------------------------------

func _draw_hearth_embers(c: Control, stove_tex: Texture2D, stove_base: Vector2, t: float) -> void:
	var h: float = float(stove_tex.get_height() * PIXEL_SCALE) if stove_tex != null else 120.0
	var top_y: float = stove_base.y - h * 0.72
	for i: int in range(6):
		var phase: float = fposmod(t * (0.9 + 0.18 * float(i)) + float(i) * 0.21, 1.0)
		var x: float = roundf(stove_base.x - 24.0 + float(i) * 9.0 + sin(t * 5.0 + float(i) * 2.1) * 5.0)
		var y: float = roundf(top_y - phase * 42.0)
		var col: Color = Color("#fff09c") if phase < 0.35 else Color("#ff7c2b")
		col.a = (1.0 - phase) * 0.85
		c.draw_rect(Rect2(x, y, 3.0, 3.0), col)


func _draw_pan_toss_bits(c: Control, moraga_tex: Texture2D, moraga_base: Vector2, t: float) -> void:
	var h: float = float(moraga_tex.get_height() * PIXEL_SCALE) if moraga_tex != null else 120.0
	var origin := Vector2(moraga_base.x - 16.0, moraga_base.y - h * 0.56)
	var colors: Array[Color] = [Color("#f08a3c"), GLORP_GREEN, Color("#fff09c"), Color("#d65448"), Color("#a8c860")]
	# El ritmo de salteado acelera hacia el lanzamiento
	var rate: float = 2.4 + t * 0.9
	for i: int in range(5):
		var u: float = fposmod(t * rate + float(i) * 0.20, 1.0)
		var x: float = roundf(origin.x + (float(i) - 2.0) * 7.0 + sin(u * PI) * float((i % 2) * 2 - 1) * 4.0)
		var y: float = roundf(origin.y - sin(u * PI) * (24.0 + float(i % 3) * 8.0))
		c.draw_rect(Rect2(x - 1.0, y - 1.0, 5.0, 5.0), UiArt.INK)
		c.draw_rect(Rect2(x, y, 3.0, 3.0), colors[i])


func _draw_dish_sequence(
	c: Control, t: float, t_toss: float, t_serve: float, t_eat: float, t_fin: float,
	moraga_tex: Texture2D, moraga_base: Vector2, rest_base: Vector2
) -> void:
	if _dish_tex == null or t < t_toss:
		return

	var dish_sz: Vector2 = _dish_tex.get_size() * float(DISH_SCALE)

	if t < t_serve:
		# Vuelo parabólico del plato desde la sartén de Moraga hasta la mesa sin cortar el techo
		var u: float = clampf((t - t_toss) / maxf(0.01, t_serve - t_toss), 0.0, 1.0)
		var mh: float = float(moraga_tex.get_height() * PIXEL_SCALE) if moraga_tex != null else 120.0
		var launch := Vector2(moraga_base.x - 12.0, moraga_base.y - mh * 0.56)
		var arc: float = 54.0
		var pos: Vector2 = launch.lerp(rest_base, u)
		pos.y -= sin(u * PI) * arc
		pos = pos.round()
		# Estela de destellos en el aire
		for k: int in range(1, 5):
			var ku: float = maxf(0.0, u - float(k) * 0.055)
			var tp: Vector2 = launch.lerp(rest_base, ku)
			tp.y -= sin(ku * PI) * arc + dish_sz.y * 0.45
			var s: float = maxf(2.0, 5.0 - float(k))
			c.draw_rect(Rect2(tp.round(), Vector2(s, s)), Color(GLORP_BRIGHT, 0.72 - float(k) * 0.14))
		_draw_grounded(c, _dish_tex, pos, DISH_SCALE)
		return

	# Plato apoyado en la mesa: fuente base + comida que se va vaciando a bocados
	var bounce: float = 0.0
	if t < t_serve + 0.18:
		bounce = -roundf(absf(sin(((t - t_serve) / 0.18) * PI)) * 5.0)
	var base: Vector2 = rest_base + Vector2(0.0, bounce)

	# Bandeja / plato debajo para que al vaciarse quede limpio sobre la mesa
	_draw_platter(c, base, dish_sz.x * 0.42)

	var remain: float = 1.0
	if t >= t_eat:
		var eat_u: float = clampf((t - t_eat) / maxf(0.01, t_fin - t_eat), 0.0, 1.0)
		# 4 bocados bien marcados hasta vaciar el plato antes del remate
		var step: int = mini(4, int(floor(eat_u * 4.2)))
		remain = [1.0, 0.74, 0.46, 0.20, 0.0][step]

	if remain > 0.0 and DISH_LIGHT.has(_dish_id):
		var pulse: float = (0.75 + 0.25 * sin(t * 4.0)) * remain
		for ring: Array in [[42.0, 0.10], [30.0, 0.16]]:
			c.draw_circle(base - Vector2(0.0, dish_sz.y * 0.45), float(ring[0]), Color(DISH_LIGHT[_dish_id] as Color, float(ring[1]) * pulse))

	if remain > 0.0:
		var src_h: float = roundf(float(_dish_tex.get_height()) * remain)
		var src_y: float = float(_dish_tex.get_height()) - src_h
		var draw_h: float = src_h * float(DISH_SCALE)
		var dst_pos := Vector2(roundf(base.x - dish_sz.x * 0.5), roundf(base.y - draw_h))
		var src_rect := Rect2(0.0, src_y, float(_dish_tex.get_width()), src_h)
		c.draw_texture_rect_region(_dish_tex, Rect2(dst_pos, Vector2(dish_sz.x, draw_h)), src_rect)
	else:
		# Plato vacío con un destello limpio de satisfecho
		var glint: float = 0.5 + 0.5 * sin(t * 10.0)
		var gx: float = roundf(base.x + 8.0)
		var gy: float = roundf(base.y - 6.0)
		c.draw_rect(Rect2(gx - 3.0, gy, 7.0, 1.0), Color(UiTheme.AETHER_GOLD, 0.45 + 0.5 * glint))
		c.draw_rect(Rect2(gx, gy - 3.0, 1.0, 7.0), Color(UiTheme.AETHER_GOLD, 0.45 + 0.5 * glint))


func _draw_platter(c: Control, base: Vector2, rx: float) -> void:
	var ry: float = maxf(6.0, roundf(rx * 0.30))
	var center := Vector2(roundf(base.x), roundf(base.y - 4.0))
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i: int in range(18):
		var a: float = TAU * float(i) / 18.0
		outer.append(Vector2(roundf(center.x + cos(a) * rx), roundf(center.y + sin(a) * ry)))
		inner.append(Vector2(roundf(center.x + cos(a) * (rx - 4.0)), roundf(center.y + sin(a) * (ry - 2.0))))
	c.draw_colored_polygon(outer, UiArt.INK)
	c.draw_colored_polygon(inner, Color("#cfc2a4"))


func _draw_serve_burst(c: Control, center: Vector2, u: float) -> void:
	var alpha: float = clampf(1.0 - u, 0.0, 1.0)
	# Halo y chispas de glorp verde al golpear la mesa
	c.draw_circle(center, roundf(14.0 + u * 48.0), Color(GLORP_GREEN, 0.36 * alpha))
	c.draw_arc(center, roundf(12.0 + u * 58.0), 0.0, TAU, 24, Color(GLORP_BRIGHT, 0.90 * alpha), 2.0)
	for i: int in range(12):
		var ang: float = TAU * float(i) / 12.0 + 0.2
		var dist: float = 16.0 + u * (44.0 + float(i % 3) * 14.0)
		var pt := Vector2(roundf(center.x + cos(ang) * dist), roundf(center.y + sin(ang) * dist * 0.72))
		var col: Color = GLORP_BRIGHT if i % 2 == 0 else GLORP_GREEN
		col.a = alpha
		if i % 3 == 0:
			c.draw_rect(Rect2(pt.x - 3.0, pt.y, 7.0, 1.0), col)
			c.draw_rect(Rect2(pt.x, pt.y - 3.0, 1.0, 7.0), col)
			c.draw_rect(Rect2(pt.x - 1.0, pt.y - 1.0, 3.0, 3.0), Color(Color.WHITE, alpha))
		else:
			c.draw_rect(Rect2(pt, Vector2(4.0, 4.0)), col)


func _draw_steam(c: Control, origin: Vector2, local_t: float, fade: float) -> void:
	for i: int in range(4):
		var phase: float = fposmod(local_t * 0.85 + float(i) * 0.25, 1.0)
		var x: float = roundf(origin.x + (float(i) - 1.5) * 11.0 + sin(local_t * 4.5 + float(i) * 1.7) * 5.0)
		var y: float = roundf(origin.y - phase * 46.0)
		var a: float = sin(phase * PI) * 0.55 * fade
		var col := Color(0.86, 0.98, 0.90, a)
		c.draw_rect(Rect2(x, y, 5.0, 4.0), col)
		c.draw_rect(Rect2(x + 2.0, y - 3.0, 4.0, 3.0), Color(col.r, col.g, col.b, a * 0.7))


func _draw_eat_crumbs(c: Control, origin: Vector2, local_t: float) -> void:
	var cols: Array[Color] = [Color("#f0c274"), Color("#d66844"), GLORP_GREEN, Color("#ffe9b0")]
	if DISH_LIGHT.has(_dish_id):
		cols[0] = DISH_LIGHT[_dish_id]
		cols[3] = (DISH_LIGHT[_dish_id] as Color).lightened(0.4)
	for i: int in range(4):
		var phase: float = fposmod(local_t * 2.4 + float(i) * 0.25, 1.0)
		var vx: float = -22.0 + float(i) * 15.0
		var x: float = roundf(origin.x + vx * phase)
		var y: float = roundf(origin.y - sin(phase * PI) * 18.0 + phase * 10.0)
		c.draw_rect(Rect2(x, y, 3.0, 3.0), Color(cols[i], 1.0 - phase))


func _draw_finale_sparkles(c: Control, hero_center: Vector2, plate_center: Vector2, local_t: float) -> void:
	var anchors: Array[Vector2] = [
		hero_center + Vector2(-28.0, -18.0),
		hero_center + Vector2(24.0, -24.0),
		hero_center + Vector2(-20.0, 8.0),
		hero_center + Vector2(28.0, 4.0),
		plate_center + Vector2(-22.0, -14.0),
		plate_center + Vector2(24.0, -12.0),
	]
	for i: int in range(anchors.size()):
		var pulse: float = 0.5 + 0.5 * sin(local_t * 11.0 + float(i) * 1.4)
		var arm: float = roundf(2.0 + pulse * 4.0)
		var pt: Vector2 = anchors[i].round() + Vector2(0.0, -roundf(sin(local_t * 3.0 + float(i)) * 3.0))
		var col: Color = UiTheme.AETHER_GOLD if i % 2 == 0 else GLORP_BRIGHT
		col.a = 0.45 + 0.55 * pulse
		c.draw_rect(Rect2(pt.x - arm, pt.y, arm * 2.0 + 1.0, 1.0), col)
		c.draw_rect(Rect2(pt.x, pt.y - arm, 1.0, arm * 2.0 + 1.0), col)
		c.draw_rect(Rect2(pt.x - 1.0, pt.y - 1.0, 3.0, 3.0), Color(Color.WHITE, col.a))


func _draw_dish_banner(c: Control, local_t: float) -> void:
	var pop: float = clampf(local_t / 0.16, 0.0, 1.0)
	var ease_out: float = 1.0 - (1.0 - pop) * (1.0 - pop)
	var w: float = STAGE_SIZE.x
	var h: float = 34.0
	var y: float = roundf(lerpf(-h, 8.0, ease_out))

	# Cinta oscura con ribete de latón y brillo de glorp
	c.draw_rect(Rect2(14.0, y, w - 28.0, h), Color(0.04, 0.035, 0.06, 0.88 * ease_out))
	c.draw_rect(Rect2(14.0, y, w - 28.0, 1.0), Color(UiTheme.BRASS_BORDER, ease_out))
	c.draw_rect(Rect2(14.0, y + h - 1.0, w - 28.0, 1.0), Color(GLORP_GREEN, 0.85 * ease_out))
	c.draw_texture(UiArt.flourish(), Vector2(roundf((w - 200.0) * 0.5), y + h - 6.0), Color(1.0, 1.0, 1.0, ease_out))

	var font: Font = get_theme_default_font()
	var title: String = _dish_name
	var title_pos := Vector2(18.0, y + 22.0)
	c.draw_string_outline(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER, w - 36.0, 14, 4, Color(UiArt.INK, ease_out))
	c.draw_string(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER, w - 36.0, 14, Color(UiTheme.AETHER_GOLD, ease_out))
