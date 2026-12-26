class_name RoomArt
extends RefCounted
## Pixel art procedural del círculo cooperativo del Bastión: plataforma circular de piedra y latón
## con cuatro pedestales alrededor de un núcleo de glorp que late (48x42 px, 8 fotogramas).
## En reposo los pedestales permanecen apagados; en sala cada uno enciende su fanal con el color
## asignado al jugador en esa plaza.

const SPRITE_ID: String = "coop_altar"
const FRAME_COUNT: int = 8
const WIDTH: int = 48
const HEIGHT: int = 42
const MAX_COLOR_CACHE: int = 24

const INK: Color = Color("#14121d")
const STONE_DD: Color = Color("#1f2530")
const STONE_D: Color = Color("#343d4a")
const STONE: Color = Color("#515d6d")
const STONE_L: Color = Color("#768496")
const STONE_HI: Color = Color("#9aa8b8")

const BRASS_D: Color = Color("#6b4a1b")
const BRASS: Color = Color("#c2923a")
const BRASS_L: Color = Color("#f4d069")
const BRASS_HI: Color = Color("#fff4c4")

# Núcleo de glorp en reposo (apagado/latente) y activo (energizado)
const GLORP_IDLE_D: Color = Color("#163834")
const GLORP_IDLE: Color = Color("#245e56")
const GLORP_IDLE_L: Color = Color("#3d8f82")
const GLORP_IDLE_HI: Color = Color("#6ec2b4")

const GLORP_ON_D: Color = Color("#15755e")
const GLORP_ON: Color = Color("#2fd9a4")
const GLORP_ON_L: Color = Color("#7cffcf")
const GLORP_ON_HI: Color = Color("#e8fff7")
const GLORP_IDLE_RAMP: Array[Color] = [GLORP_IDLE_D, GLORP_IDLE, GLORP_IDLE_L, GLORP_IDLE_HI]
const GLORP_ON_RAMP: Array[Color] = [GLORP_ON_D, GLORP_ON, GLORP_ON_L, GLORP_ON_HI]

# Cristales apagados de los pedestales vacíos
const OFF_D: Color = Color("#202633")
const OFF_M: Color = Color("#363f52")
const OFF_L: Color = Color("#56627a")

# Posiciones de los cuatro sitiales en perspectiva 3/4: [0..1] detrás, [2..3] delante.
const PEDESTALS: Array[Vector2i] = [
	Vector2i(11, 21), # Plaza 0 (anfitrión, fondo izquierda)
	Vector2i(36, 21), # Plaza 1 (fondo derecha)
	Vector2i(9, 34),  # Plaza 2 (frente izquierda)
	Vector2i(38, 34), # Plaza 3 (frente derecha)
]

static var _color_cache: Dictionary = {}
static var _cache_order: Array[String] = []
static var _crown_tex: Texture2D = null


static func has_sprite(sprite_id: String) -> bool:
	return sprite_id == SPRITE_ID


static func build_animation(_sprite_id: String, _anim_name: String = "idle") -> Array[Image]:
	var empty: Array[Color] = []
	return build_frames_for_colors(empty)


static func build_frames_for_colors(slot_colors: Array[Color]) -> Array[Image]:
	var frames: Array[Image] = []
	for i: int in range(FRAME_COUNT):
		frames.append(_build_frame(i, slot_colors))
	return frames


static func get_frames_for_colors(slot_colors: Array[Color]) -> Array[Texture2D]:
	var key: String = color_signature(slot_colors)
	if _color_cache.has(key):
		var cached: Array = _color_cache[key] as Array
		var out: Array[Texture2D] = []
		out.assign(cached)
		return out

	var built: Array[Texture2D] = []
	for img: Image in build_frames_for_colors(slot_colors):
		built.append(ImageTexture.create_from_image(img))
	_color_cache[key] = built
	_cache_order.append(key)
	if _cache_order.size() > MAX_COLOR_CACHE:
		var old_key: String = _cache_order.pop_front() as String
		_color_cache.erase(old_key)
	return built


static func color_signature(slot_colors: Array[Color]) -> String:
	if slot_colors.is_empty():
		return "off"
	var parts: PackedStringArray = PackedStringArray()
	var count: int = mini(slot_colors.size(), 4)
	for i: int in range(count):
		parts.append(slot_colors[i].to_html(false))
	return ",".join(parts)


## Pequeña corona en pixel art (10x8 px) para señalar al anfitrión en el panel.
static func crown_icon() -> Texture2D:
	if _crown_tex != null:
		return _crown_tex
	var img: Image = PixelBrush.canvas(10, 8)
	# Puntas
	_p(img, 1, 2, BRASS_HI)
	_p(img, 4, 1, BRASS_HI)
	_p(img, 5, 1, BRASS_HI)
	_p(img, 8, 2, BRASS_HI)
	# Cuerpo de la corona
	_r(img, 1, 3, 2, 3, BRASS_L)
	_r(img, 4, 2, 2, 4, BRASS_L)
	_r(img, 7, 3, 2, 3, BRASS)
	_r(img, 2, 4, 6, 2, BRASS)
	_r(img, 1, 5, 8, 1, BRASS_D)
	# Gema central
	_p(img, 4, 4, GLORP_ON_L)
	_p(img, 5, 4, GLORP_ON)
	PixelBrush.outline(img, INK)
	_crown_tex = ImageTexture.create_from_image(img)
	return _crown_tex


static func _build_frame(f: int, slot_colors: Array[Color]) -> Image:
	var img: Image = PixelBrush.canvas(WIDTH, HEIGHT)
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)
	var active: bool = not slot_colors.is_empty()

	# 1) Plataforma circular escalonada en perspectiva 3/4 (centro 23.5, 27.5)
	_draw_dais(img, active, pulse, slot_colors)

	# 2) Pedestales traseros (plazas 0 y 1), detrás del núcleo
	for idx: int in [0, 1]:
		var lit: bool = idx < slot_colors.size()
		_draw_pedestal(img, PEDESTALS[idx], lit, slot_colors[idx] if lit else Color.TRANSPARENT, f, idx)

	# 3) Cuenca central y núcleo de glorp latiente
	_draw_core_basin(img, active, f, pulse)

	# 4) Pedestales delanteros (plazas 2 y 3), delante del borde inferior de la cuenca
	for idx: int in [2, 3]:
		var lit: bool = idx < slot_colors.size()
		_draw_pedestal(img, PEDESTALS[idx], lit, slot_colors[idx] if lit else Color.TRANSPARENT, f, idx)

	# Contorno nítido alrededor de la piedra y el latón sólidos
	PixelBrush.outline(img, INK)

	# 5) Brillos aditivos suaves y motas tras el contorno (calidad CodexArt)
	_draw_glows_and_motes(img, active, f, ph, pulse, slot_colors)
	return img


static func _draw_dais(img: Image, active: bool, pulse: float, slot_colors: Array[Color]) -> void:
	var cx: float = 23.5
	var cy: float = 28.0
	# Faldón inferior del escalón de piedra (profundidad 3/4)
	_ellipse(img, cx, cy + 2.0, 21.0, 10.0, STONE_DD)
	_ellipse(img, cx, cy + 1.0, 21.0, 10.0, STONE_D)
	# Superficie principal de la losa circular
	_ellipse(img, cx, cy, 20.0, 9.2, STONE)
	_ellipse(img, cx, cy - 0.5, 18.5, 8.2, STONE_L)
	_ellipse(img, cx, cy, 17.5, 7.6, STONE)
	# Aro de latón incrustado en el suelo
	_ellipse_ring(img, cx, cy, 14.5, 16.2, 6.2, 7.2, BRASS_D, BRASS, BRASS_L)
	# Interior oscuro alrededor de la cuenca
	_ellipse(img, cx, cy, 13.8, 5.8, STONE_D)
	_ellipse(img, cx, cy, 12.2, 5.0, STONE_DD)

	# Cuatro canales rúnicos radiales desde el núcleo hacia cada sitial
	var center := Vector2(23.5, 27.5)
	for i: int in range(4):
		var target := Vector2(float(PEDESTALS[i].x), float(PEDESTALS[i].y) - 1.0)
		var lit: bool = i < slot_colors.size()
		var col: Color = STONE_D
		if lit:
			var r: Array[Color] = PixelBrush.ramp(slot_colors[i], 0.9)
			col = r[3] if pulse > 0.55 else r[2]
		elif active:
			col = GLORP_IDLE
		PixelBrush.line(img, center, target, col, 1)

	# Remaches cardinales de latón en el aro
	for pt: Vector2i in [Vector2i(23, 20), Vector2i(24, 20), Vector2i(23, 35), Vector2i(24, 35), Vector2i(8, 28), Vector2i(39, 28)]:
		_p(img, pt.x, pt.y, BRASS_L)


static func _draw_core_basin(img: Image, active: bool, f: int, pulse: float) -> void:
	# Base octogonal / circular de la cuenca central
	_r(img, 17, 25, 14, 5, STONE_D)
	_r(img, 18, 24, 12, 5, STONE)
	_r(img, 18, 24, 3, 5, STONE_L)
	_r(img, 27, 24, 3, 5, STONE_DD)
	# Collarín de latón que abraza la cuba
	_r(img, 16, 22, 16, 3, BRASS_D)
	_r(img, 17, 22, 14, 1, BRASS_L)
	_r(img, 17, 23, 14, 1, BRASS)
	# Depósito interior con glorp líquido en el fondo
	_r(img, 19, 21, 10, 2, GLORP_ON_D if active else GLORP_IDLE_D)
	_r(img, 20, 21, 8, 1, GLORP_ON if active else GLORP_IDLE)

	# Brazos de latón traseros que sostienen el núcleo
	_r(img, 17, 17, 2, 5, BRASS_D)
	_p(img, 17, 17, BRASS_L)
	_r(img, 29, 17, 2, 5, BRASS_D)
	_p(img, 30, 17, BRASS)

	# Núcleo de glorp flotante que late (más vivo y elástico en sala; calmo en reposo)
	var bob: float = sin(TAU * float(f) / float(FRAME_COUNT))
	var cy: float = 15.5 + (bob * 1.4 if active else bob * 0.5)
	var beat: float = sin(TAU * float(f) / float(FRAME_COUNT) * 2.0)
	var rx: float = (5.4 + beat * 0.7) if active else (4.6 + beat * 0.25)
	var ry: float = (5.0 - beat * 0.5) if active else (4.4 - beat * 0.2)
	var ramp: Array[Color] = GLORP_ON_RAMP if active else GLORP_IDLE_RAMP
	PixelBrush.blob(img, 23.5, cy, rx, ry, ramp, 0.18 if active else -0.05)

	# Nervio viscoso brillante dentro del núcleo
	var ix: int = 22 + (1 if f in [2, 3, 4] else 0)
	var iy: int = roundi(cy) - 2
	_r(img, ix - 1, iy, 2, 2, ramp[3])
	_p(img, ix + 2, iy + 3, ramp[2])
	if active and pulse > 0.5:
		_p(img, 23, roundi(cy), GLORP_ON_HI)
		_p(img, 24, roundi(cy) - 1, GLORP_ON_HI)

	# Pinza frontal de latón que sujeta la base del globo (profundidad 3/4)
	_r(img, 22, 20, 4, 2, BRASS_D)
	_r(img, 22, 20, 4, 1, BRASS_L)
	_p(img, 23, 21, BRASS_HI)


static func _draw_pedestal(img: Image, base: Vector2i, lit: bool, col: Color, f: int, idx: int) -> void:
	var x: int = base.x
	var y: int = base.y
	# Base escalonada del sitial (9 px de ancho)
	_r(img, x - 4, y - 1, 9, 2, STONE_DD)
	_r(img, x - 4, y - 2, 9, 1, STONE_D)
	_r(img, x - 3, y - 3, 7, 2, STONE)
	_p(img, x - 3, y - 3, STONE_HI)
	# Fuste de piedra con ranura vertical
	_r(img, x - 2, y - 8, 5, 5, STONE)
	_r(img, x - 2, y - 8, 1, 5, STONE_L)
	_r(img, x + 2, y - 8, 1, 5, STONE_D)
	# Ranura central del fuste
	if lit:
		var ramp: Array[Color] = PixelBrush.ramp(col, 0.9)
		_r(img, x, y - 7, 1, 3, ramp[2])
		_p(img, x, y - 6, ramp[3])
	else:
		_r(img, x, y - 7, 1, 3, STONE_DD)
	# Copa de latón en lo alto del pedestal
	_r(img, x - 3, y - 10, 7, 2, BRASS_D)
	_r(img, x - 3, y - 10, 7, 1, BRASS_L if lit else BRASS)
	_p(img, x - 2, y - 10, BRASS_HI if lit else BRASS_L)

	# Cristal / fanal superior
	if lit:
		var ramp: Array[Color] = PixelBrush.ramp(col, 0.95)
		var lift: int = 1 if ((f + idx * 2) % 4) < 2 else 0
		var cy: int = y - 13 - lift
		# Rombo cristalino luminoso del color del jugador
		_r(img, x - 1, cy - 1, 3, 3, ramp[1])
		_p(img, x, cy - 2, ramp[3])
		_p(img, x - 1, cy - 1, ramp[2])
		_p(img, x, cy, ramp[3])
		_p(img, x, cy + 2, ramp[0])
	else:
		# Cristal apagado descansando en la copa
		_r(img, x - 1, y - 12, 3, 2, OFF_M)
		_p(img, x, y - 13, OFF_L)
		_p(img, x + 1, y - 11, OFF_D)


static func _draw_glows_and_motes(img: Image, active: bool, f: int, ph: float, pulse: float, slot_colors: Array[Color]) -> void:
	# Halo del núcleo de glorp
	var core_col: Color = GLORP_ON if active else GLORP_IDLE_L
	var core_str: float = (0.30 + 0.14 * pulse) if active else (0.10 + 0.04 * pulse)
	var core_rx: float = (8.5 + pulse * 1.5) if active else 5.5
	var core_ry: float = (7.5 + pulse * 1.2) if active else 4.5
	_blend_glow(img, 23.5, 15.5, core_rx, core_ry, core_col, core_str)

	# Motas de glorp ascendiendo del núcleo cuando está activo
	if active:
		var m1_y: int = 11 - ((f + 1) % 8)
		var m1_x: int = 21 + roundi(sin(ph) * 2.0)
		var m2_y: int = 12 - ((f + 5) % 8)
		var m2_x: int = 26 + roundi(cos(ph) * 2.0)
		_blend_px(img, m1_x, m1_y, Color(GLORP_ON_HI, 0.85))
		_blend_px(img, m1_x, m1_y + 1, Color(GLORP_ON, 0.42))
		_blend_px(img, m2_x, m2_y, Color(GLORP_ON_L, 0.78))
		_blend_px(img, m2_x, m2_y + 1, Color(GLORP_ON, 0.36))

	# Halo y chispa individual en cada pedestal encendido
	var count: int = mini(slot_colors.size(), 4)
	for i: int in range(count):
		var p: Vector2i = PEDESTALS[i]
		var col: Color = slot_colors[i]
		var p_pulse: float = 0.5 + 0.5 * sin(ph + float(i) * 1.3)
		_blend_glow(img, float(p.x), float(p.y - 13), 5.0 + p_pulse * 1.0, 5.0 + p_pulse * 1.0, col, 0.34 + 0.12 * p_pulse)
		var spark_y: int = p.y - 16 - ((f + i * 2) % 5)
		var spark_x: int = p.x + roundi(sin(ph + float(i)) * 1.0)
		_blend_px(img, spark_x, spark_y, Color(col.lightened(0.5), 0.85))


static func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var y0: int = maxi(0, floori(cy - ry))
	var y1: int = mini(img.get_height() - 1, ceili(cy + ry))
	var x0: int = maxi(0, floori(cx - rx))
	var x1: int = mini(img.get_width() - 1, ceili(cx + rx))
	for y: int in range(y0, y1 + 1):
		var dy: float = (float(y) + 0.5 - cy) / ry
		for x: int in range(x0, x1 + 1):
			var dx: float = (float(x) + 0.5 - cx) / rx
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, col)


static func _ellipse_ring(
	img: Image, cx: float, cy: float,
	rx_in: float, rx_out: float, ry_in: float, ry_out: float,
	dark: Color, mid: Color, light: Color
) -> void:
	var y0: int = maxi(0, floori(cy - ry_out))
	var y1: int = mini(img.get_height() - 1, ceili(cy + ry_out))
	var x0: int = maxi(0, floori(cx - rx_out))
	var x1: int = mini(img.get_width() - 1, ceili(cx + rx_out))
	for y: int in range(y0, y1 + 1):
		var dy_o: float = (float(y) + 0.5 - cy) / ry_out
		var dy_i: float = (float(y) + 0.5 - cy) / ry_in
		for x: int in range(x0, x1 + 1):
			var dx_o: float = (float(x) + 0.5 - cx) / rx_out
			var dx_i: float = (float(x) + 0.5 - cx) / rx_in
			if dx_o * dx_o + dy_o * dy_o <= 1.0 and dx_i * dx_i + dy_i * dy_i >= 1.0:
				var c: Color = light if (dy_o < -0.25 and dx_o < 0.25) else (dark if dy_o > 0.35 else mid)
				img.set_pixel(x, y, c)


static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelBrush.px(img, x, y, c)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)


static func _blend_px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var dst: Color = img.get_pixel(x, y)
	if dst.a <= 0.01:
		img.set_pixel(x, y, c)
	else:
		var out_a: float = c.a + dst.a * (1.0 - c.a)
		var out_rgb: Color = dst.lerp(c, c.a)
		img.set_pixel(x, y, Color(out_rgb.r, out_rgb.g, out_rgb.b, out_a))


static func _blend_glow(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, strength: float) -> void:
	var y0: int = maxi(0, floori(cy - ry))
	var y1: int = mini(img.get_height() - 1, ceili(cy + ry))
	var x0: int = maxi(0, floori(cx - rx))
	var x1: int = mini(img.get_width() - 1, ceili(cx + rx))
	for y: int in range(y0, y1 + 1):
		var dy: float = (float(y) - cy) / ry
		for x: int in range(x0, x1 + 1):
			var dx: float = (float(x) - cx) / rx
			var d2: float = dx * dx + dy * dy
			if d2 < 1.0:
				var a: float = (1.0 - d2) * strength
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))
