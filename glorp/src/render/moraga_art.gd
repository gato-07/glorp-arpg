class_name MoragaArt
extends RefCounted
## Pixel art de Moraga (gato blanco cocinero, serio, con mancha atigrada gris en la cabeza
## y toque discreto de glorp) y los muebles de su cocina en el lobby.

const SPRITES: Array[String] = [
	"npc_moraga",
	"prop_stove",
	"prop_pantry",
	"prop_kitchen_board",
	"prop_round_table",
	"prop_stool",
]
## Moraga: fotogramas de cada animación. Los muebles que no salen aquí tienen uno.
const ANIMS: Dictionary = {"idle": 16, "talk": 8, "special": 14, "cook": 12, "serve": 10}
const PROP_FRAMES: Dictionary = {"prop_stove": 6}
const PORTRAIT_SIZE: int = 72
const PORTRAIT_FRAMES: int = 24

# --- Medidas editables de Moraga (el diseño puede evolucionar) ---------------
const MORAGA_W: int = 48
const MORAGA_H: int = 48
const MORAGA_CX: float = 24.0
const MORAGA_FOOT_Y: int = 45
const MORAGA_HEAD_CY: float = 15.0
const MORAGA_HEAD_RX: float = 6.8
const MORAGA_HEAD_RY: float = 5.6
const MORAGA_TORSO_Y0: int = 21
const MORAGA_TORSO_Y1: int = 42
const MORAGA_APRON_Y0: int = 23
const MORAGA_APRON_Y1: int = 41
const TAIL_STEPS: int = 16
const TAIL_RINGS: float = 3.6

# --- Paleta con nombre de Moraga y su cocina ---------------------------------
const INK: Color = Color("#14121d")
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

## Pelaje blanco con sombra fría para que lea blanco limpio y no gris sucio.
const FUR: Array[Color] = [
	Color("#8890a4"), Color("#b8c0d2"), Color("#dce2ec"), Color("#f2f4f8"), Color("#ffffff"),
]
const FUR_SOFT: Array[Color] = [
	Color("#8890a4"), Color("#b8c0d2"), Color("#dce2ec"), Color("#f2f4f8"),
]
## Gris cálido atigrado, con sus rayas oscuras: manchita centrada en la cabeza y toda la cola.
const PATCH: Array[Color] = [
	Color("#544b44"), Color("#756a60"), Color("#968a7e"), Color("#b8ac9f"),
]
const PATCH_STRIPE: Color = Color("#30271f")
const PATCH_STRIPE_SOFT: Color = Color("#4a3e35")
const EAR_INNER: Array[Color] = [Color("#9a6574"), Color("#cf93a0"), Color("#ebbcc4")]
const NOSE: Color = Color("#c46f7e")
const NOSE_DARK: Color = Color("#7d3e4c")
const EYE_IRIS: Color = Color("#e8b644")
const EYE_BRIGHT: Color = Color("#fff3bd")
const EYE_LID: Color = Color("#5a6176")

## Delantal azul pizarra oscuro: contrasta con el pelaje blanco y el glorp verde.
const APRON: Array[Color] = [
	Color("#1a2233"), Color("#2a3752"), Color("#3e5173"), Color("#597199"), Color("#7d97bd"),
]
const APRON_TRIM: Array[Color] = [Color("#8c7e69"), Color("#c2b399"), Color("#ebe2cc")]
const NECKERCHIEF: Array[Color] = [Color("#541922"), Color("#872934"), Color("#ba4348"), Color("#df7268")]
## Toque discreto de glorp mágico (broche en el delantal y destellos al cocinar).
const GLORP: Array[Color] = [Color("#16694a"), Color("#29b879"), Color("#63f0a8"), Color("#d6ffe8")]

## Materiales de mobiliario y utensilios (en línea con NpcArt).
const WOOD_D: Color = Color("#3d2618")
const WOOD: Color = Color("#6b4428")
const WOOD_L: Color = Color("#966339")
const WOOD_HI: Color = Color("#bf8854")
const WOOD_RAMP: Array[Color] = [Color("#2b1910"), WOOD_D, WOOD, WOOD_L, WOOD_HI]

const IRON_DD: Color = Color("#1e222c")
const IRON_D: Color = Color("#2e3442")
const IRON: Color = Color("#4f5869")
const IRON_L: Color = Color("#8894a8")
const IRON_HI: Color = Color("#bcc7d6")
const IRON_RAMP: Array[Color] = [IRON_DD, IRON_D, IRON, IRON_L, IRON_HI]

const BRASS_D: Color = Color("#6b4a1b")
const BRASS: Color = Color("#c2923a")
const BRASS_L: Color = Color("#f4d069")
const BRASS_RAMP: Array[Color] = [BRASS_D, BRASS, BRASS_L]
const COPPER_D: Color = Color("#6e311d")
const COPPER: Color = Color("#b85832")
const COPPER_L: Color = Color("#e88c58")
const COPPER_RAMP: Array[Color] = [COPPER_D, COPPER, COPPER_L]
const IRON_PAN_RAMP: Array[Color] = [IRON_DD, IRON_D, IRON]
const FIRE_RAMP: Array[Color] = [Color("#c4361d"), Color("#f07824"), Color("#ffd15c")]
const BACKDROP_RAMP: Array[Color] = [
	Color("#100d18"), Color("#1b1524"), Color("#2f1f26"), Color("#542f22"), Color("#8a4e26"),
]
const STONE_D: Color = Color("#343946")
const STONE: Color = Color("#565e6e")
const STONE_L: Color = Color("#7e8799")
const CERAMIC_D: Color = Color("#9aa0ad")
const CERAMIC: Color = Color("#d8dde6")
const CERAMIC_HI: Color = Color("#f7f9fc")
const CLOTH_D: Color = Color("#651b2d")
const CLOTH: Color = Color("#9c2d3f")
const CLOTH_L: Color = Color("#c94b57")
const FIRE_R: Color = Color("#c4361d")
const FIRE_O: Color = Color("#f07824")
const FIRE_Y: Color = Color("#ffd15c")
const FIRE_W: Color = Color("#fff6cc")
const STEAM: Color = Color("#dfe8f0")


static func has_sprite(sprite_id: String) -> bool:
	return SPRITES.has(sprite_id)


static func build_sprite(sprite_id: String) -> Image:
	var frames: Array[Image] = build_animation(sprite_id, "idle")
	return frames[0] if not frames.is_empty() else _img(16, 16)


static func build_animation(sprite_id: String, anim_name: String) -> Array[Image]:
	var out: Array[Image] = []
	if sprite_id == "npc_moraga":
		var anim: String = anim_name if ANIMS.has(anim_name) else "idle"
		var n: int = int(ANIMS[anim])
		for i: int in range(n):
			out.append(_moraga(anim, i))
		return out
	var count: int = int(PROP_FRAMES.get(sprite_id, 1))
	for i: int in range(count):
		out.append(_draw_prop(sprite_id, i))
	return out


static func _draw_prop(sprite_id: String, f: int) -> Image:
	match sprite_id:
		"prop_stove":
			return _stove(f)
		"prop_pantry":
			return _pantry()
		"prop_kitchen_board":
			return _kitchen_board()
		"prop_round_table":
			return _round_table()
		"prop_stool":
			return _stool()
	return _img(16, 16)


# --- Primitivas con tramado (mismo lenguaje que NpcArt) ----------------------

static func _img(w: int, h: int) -> Image:
	return PixelBrush.canvas(w, h)


static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelBrush.px(img, x, y, c)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)


static func _l(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	PixelBrush.line(img, Vector2(float(x0), float(y0)), Vector2(float(x1), float(y1)), c, 1)


static func _blend(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var dst: Color = img.get_pixel(x, y)
	if dst.a <= 0.01:
		img.set_pixel(x, y, c)
	else:
		var out_a: float = c.a + dst.a * (1.0 - c.a)
		var rgb: Color = dst.lerp(c, c.a)
		img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, out_a))


static func _tone(ramp: Array[Color], t: float, x: int, y: int) -> Color:
	var v: float = clampf(t, 0.0, 0.999) * float(ramp.size())
	var i: int = int(v)
	if v - float(i) > (float(BAYER[(y & 3) * 4 + (x & 3)]) + 0.5) / 16.0:
		i += 1
	return ramp[mini(i, ramp.size() - 1)]


## Elipse sombreada desde arriba a la izquierda con tramado Bayer.
static func _ball(img: Image, cx: float, cy: float, rx: float, ry: float, ramp: Array[Color], gain: float = 1.0) -> void:
	var y0: int = maxi(0, floori(cy - ry))
	var y1: int = mini(img.get_height() - 1, ceili(cy + ry))
	var x0: int = maxi(0, floori(cx - rx))
	var x1: int = mini(img.get_width() - 1, ceili(cx + rx))
	for y: int in range(y0, y1 + 1):
		var v: float = (float(y) - cy) / ry
		for x: int in range(x0, x1 + 1):
			var u: float = (float(x) - cx) / rx
			var d: float = u * u + v * v
			if d <= 1.0:
				var light: float = 0.44 - u * 0.28 - v * 0.40 + sqrt(1.0 - d) * 0.24
				img.set_pixel(x, y, _tone(ramp, light * gain, x, y))


## Tela con caída y pliegues suaves.
static func _cloth(img: Image, cx: float, y0: int, y1: int, half0: float, half1: float, ramp: Array[Color], folds: float, sway: float = 0.0) -> void:
	for y: int in range(y0, y1 + 1):
		var t: float = float(y - y0) / float(maxi(1, y1 - y0))
		var half: float = lerpf(half0, half1, pow(t, 0.85))
		var c: float = cx + sway * t
		for x: int in range(roundi(c - half), roundi(c + half) + 1):
			var u: float = (float(x) - c) / maxf(1.0, half)
			var light: float = 0.50 - u * 0.28 + 0.18 * sin(u * folds + 0.5) * (0.4 + t) - 0.10 * t
			_p(img, x, y, _tone(ramp, light, x, y))


static func _done(img: Image) -> Image:
	PixelBrush.outline(img, INK)
	return img


# --- Moraga (sprite en mundo) ------------------------------------------------

static func _moraga(anim: String, f: int) -> Image:
	var img: Image = _img(MORAGA_W, MORAGA_H)
	var n: int = int(ANIMS[anim])
	var ph: float = TAU * float(f) / float(n)
	var breath: int = int(round(0.5 - 0.5 * cos(ph)))
	var blink: bool = false
	var ear_twitch: bool = false
	var mouth_open: bool = false
	var look_x: int = 0
	var look_y: int = 0
	var sway: float = 0.6 * sin(ph)
	var glint: bool = false

	match anim:
		"idle":
			blink = f in [5, 6]
			ear_twitch = f in [11, 12]
			glint = f in [3, 4, 11]
		"talk":
			breath = [0, 1, 1, 0, 0, 1, 0, 0][f]
			mouth_open = f in [1, 2, 4, 6]
			blink = f == 6
			ear_twitch = f == 3
			sway = 0.7 * sin(ph)
			glint = f % 4 == 1
		"special":
			# Gesto único que vuelve al reposo en el último fotograma.
			breath = [0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0][f]
			blink = f in [1, 11]
			ear_twitch = f in [4, 5]
			look_x = 1 if f >= 3 and f <= 10 else 0
			sway = 0.5 * sin(ph)
			glint = f >= 4 and f <= 9
		"cook":
			breath = [0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 0, 0][f]
			blink = f == 9
			look_x = -1
			look_y = 1
			sway = 0.9 * sin(ph)
			glint = f % 3 == 0
		"serve":
			# Levanta y presenta un plato; acaba sereno en el fotograma 9.
			breath = [0, 1, 1, 0, 0, 0, 0, 0, 0, 0][f]
			blink = f == 7
			ear_twitch = f == 4
			sway = 0.4 * sin(ph)
			glint = f >= 4 and f <= 8

	var cx: float = MORAGA_CX
	var y_off: int = breath

	# Orden de capas: cola detrás -> cuerpo y pies fijos -> delantal -> cabeza -> mancha -> brazos y acción
	_draw_tail(img, cx, MORAGA_FOOT_Y - 7, ph, anim, f)
	_draw_body(img, cx, y_off, MORAGA_FOOT_Y)
	_draw_apron(img, cx, y_off, sway, glint)
	_draw_head(img, cx, MORAGA_HEAD_CY + float(y_off), blink, mouth_open, ear_twitch, look_x, look_y)
	_draw_head_patch(img, cx, MORAGA_HEAD_CY + float(y_off), ear_twitch)
	_draw_arms_and_action(img, cx, y_off, anim, f, ph)

	_done(img)
	# Vapor y destellos traslúcidos después del contorno para que no queden rígidos.
	_draw_moraga_fx(img, cx, y_off, anim, f)
	return img


static func _draw_tail(img: Image, cx: float, base_y: int, ph: float, anim: String, _f: int) -> void:
	# Cola erguida a la izquierda del cuerpo; ondula suavemente sin acercarse al borde.
	# Lleva el mismo atigrado que la manchita: anillos que siguen la curva y se mueven con ella.
	var wag_amp: float = 2.0 if anim == "cook" else (1.7 if anim == "talk" else 1.4)
	var wag: float = sin(ph) * wag_amp
	var curl: float = cos(ph) * 1.1
	# Al cocinar la lleva baja, para que la punta no asome entre la comida de la sartén.
	var low: bool = anim == "cook"
	var rise: float = 0.5 if low else 12.5
	var bow: float = -1.5 if low else 2.0
	if low:
		curl *= 0.7
		wag *= 0.6
	# Cada píxel toma el punto más cercano de la curva; así los anillos quedan perpendiculares a ella.
	var nearest: Dictionary = {}
	for i: int in range(TAIL_STEPS + 1):
		var t: float = float(i) / float(TAIL_STEPS)
		var sx: float = cx - 6.0 - (9.0 * t if low else 7.6 * sin(t * 1.85)) + wag * t * t
		var sy: float = float(base_y) - rise * t - bow * sin(t * PI) + curl * t
		var rad: float = 2.4 - 0.3 * t
		for y: int in range(ceili(sy - rad), floori(sy + rad) + 1):
			for x: int in range(ceili(sx - rad), floori(sx + rad) + 1):
				var off: Vector2 = Vector2(float(x) - sx, float(y) - sy)
				var d: float = off.length_squared()
				var key: Vector2i = Vector2i(x, y)
				if d <= rad * rad and (not nearest.has(key) or d < float(nearest[key][0])):
					nearest[key] = [d, t, off / rad]
	for key: Vector2i in nearest:
		var t: float = float(nearest[key][1])
		var n: Vector2 = nearest[key][2]
		# Anillos contados desde la punta, que siempre acaba oscura.
		if fposmod((1.0 - t) * TAIL_RINGS, 1.0) < 0.36:
			_p(img, key.x, key.y, PATCH_STRIPE)
		else:
			_p(img, key.x, key.y, _tone(PATCH, 0.72 - n.x * 0.22 - n.y * 0.16, key.x, key.y))


static func _draw_body(img: Image, cx: float, y_off: int, foot_y: int) -> void:
	var cxi: int = roundi(cx)
	# Pies fijos en el centro del borde inferior: nunca se desplazan entre animaciones.
	for side: int in [-1, 1]:
		var fx: int = cxi + side * 4 - (2 if side < 0 else 1)
		_r(img, fx, foot_y - 3, 4, 4, FUR[2])
		_r(img, fx, foot_y - 3, 2, 2, FUR[4] if side < 0 else FUR[3])
		_r(img, fx, foot_y, 4, 1, FUR[0])
		# Dedos redondeados de pata felina
		_p(img, fx + 1, foot_y - 1, FUR[1])
		_p(img, fx + 2, foot_y - 1, FUR[1])
		# Pantorrilla que une pata y torso sin salto
		_r(img, fx + (1 if side < 0 else 0), foot_y - 6, 3, 4, FUR[2 if side < 0 else 1])
		_p(img, fx + (1 if side < 0 else 0), foot_y - 5, FUR[3])

	# Torso felino erguido y hombros blancos
	_ball(img, cx, float(MORAGA_TORSO_Y0 + 8 + y_off), 7.6, 8.8, FUR, 1.06)
	_ball(img, cx, float(MORAGA_TORSO_Y0 + 2 + y_off), 7.4, 3.8, FUR, 1.08)
	# Cuello
	_r(img, cxi - 3, MORAGA_TORSO_Y0 - 2 + y_off, 6, 3, FUR[2])
	_r(img, cxi - 3, MORAGA_TORSO_Y0 - 2 + y_off, 2, 3, FUR[3])


static func _draw_apron(img: Image, cx: float, y_off: int, sway: float, glint: bool) -> void:
	var cxi: int = roundi(cx)
	var y0: int = MORAGA_APRON_Y0 + y_off
	var y1: int = MORAGA_APRON_Y1 + y_off

	# Falda del delantal con pliegues
	_cloth(img, cx, y0 + 5, y1, 6.2, 7.6, APRON, 7.5, sway * 0.5)
	# Peto superior
	_cloth(img, cx, y0, y0 + 6, 4.2, 5.2, APRON, 4.0, sway * 0.2)
	# Dobladillo inferior y ribete crema
	_r(img, cxi - 7, y1, 15, 1, APRON_TRIM[1])
	_r(img, cxi - 7, y1, 7, 1, APRON_TRIM[2])
	_r(img, cxi - 4, y0, 9, 1, APRON_TRIM[2])

	# Tirantes sobre los hombros
	_r(img, cxi - 5, y0 - 2, 1, 5, APRON_TRIM[2])
	_r(img, cxi + 4, y0 - 2, 1, 5, APRON_TRIM[1])
	# Cinturón del delantal
	_r(img, cxi - 6, y0 + 6, 13, 2, APRON_TRIM[1])
	_r(img, cxi - 6, y0 + 6, 7, 1, APRON_TRIM[2])
	_r(img, cxi - 6, y0 + 7, 13, 1, APRON_TRIM[0])
	# Bolsillo frontal
	_r(img, cxi - 4, y0 + 10, 9, 5, APRON[1])
	_r(img, cxi - 4, y0 + 10, 9, 1, APRON_TRIM[1])
	_r(img, cxi - 4, y0 + 14, 9, 1, APRON[0])
	# Cuchara de madera asomando del bolsillo
	_r(img, cxi + 2, y0 + 8, 2, 3, WOOD_L)
	_p(img, cxi + 2, y0 + 8, WOOD_HI)

	# Pañuelo de cocinero anudado al cuello
	_r(img, cxi - 4, y0 - 2, 9, 2, NECKERCHIEF[1])
	_r(img, cxi - 4, y0 - 2, 5, 1, NECKERCHIEF[2])
	_r(img, cxi - 1, y0 - 1, 3, 2, NECKERCHIEF[2])
	_p(img, cxi, y0, NECKERCHIEF[3])
	_r(img, cxi - 2, y0 + 1, 2, 2, NECKERCHIEF[1])
	_r(img, cxi + 1, y0 + 1, 2, 2, NECKERCHIEF[0])

	# Detalle mágico discreto de glorp: gota verde engarzada en latón en el cinturón
	_r(img, cxi - 1, y0 + 6, 3, 2, BRASS_D)
	_p(img, cxi, y0 + 6, GLORP[3] if glint else GLORP[2])
	_p(img, cxi, y0 + 7, GLORP[1])
	_p(img, cxi - 1, y0 + 6, BRASS_L)


static func _draw_head(img: Image, cx: float, cy: float, blink: bool, mouth_open: bool, ear_twitch: bool, look_x: int, look_y: int) -> void:
	var cxi: int = roundi(cx)
	var cyi: int = roundi(cy)

	# Orejas puntiagudas (sin gorro: la cabeza queda completamente libre)
	for side: int in [-1, 1]:
		var tilt: int = -1 if (side < 0 and ear_twitch) else 0
		var base_x: int = cxi + side * 5
		for row: int in range(6):
			var w: int = maxi(1, 5 - row)
			var ex: int = base_x - (w / 2) + (tilt if row >= 3 else 0)
			var ey: int = cyi - 5 - row
			_r(img, ex, ey, w, 1, FUR[3 if side < 0 else 2])
			if row >= 1 and row <= 3 and w >= 3:
				_r(img, ex + 1, ey, w - 2, 1, EAR_INNER[2 if side < 0 else 1])

	# Cráneo y mejillas felinas
	_ball(img, cx, cy, MORAGA_HEAD_RX, MORAGA_HEAD_RY, FUR, 1.12)
	_ball(img, cx - 3.6, cy + 1.8, 3.6, 2.8, FUR, 1.10)
	_ball(img, cx + 3.6, cy + 1.8, 3.6, 2.8, FUR, 0.96)

	# Ojos serios, entornados, sin sonrisa
	var ey: int = cyi + look_y
	for side: int in [-1, 1]:
		var ex: int = cxi + (-4 if side < 0 else 2) + look_x
		if blink:
			_r(img, ex, ey + 1, 3, 1, EYE_LID)
		else:
			# Párpado superior recto y bajo -> gesto serio
			_r(img, ex, ey - 1, 3, 1, EYE_LID)
			_r(img, ex, ey, 3, 2, EYE_IRIS)
			_p(img, ex + 1, ey, INK)
			_p(img, ex + 1, ey + 1, INK)
			_p(img, ex, ey, EYE_BRIGHT)
			_r(img, ex, ey + 2, 3, 1, FUR[1])

	# Hocico, nariz y boca seria (línea recta; se abre solo al hablar)
	_p(img, cxi, cyi + 2, NOSE)
	_p(img, cxi + 1, cyi + 2, NOSE_DARK)
	_r(img, cxi - 1, cyi + 4, 3, 1, FUR[0])
	if mouth_open:
		_r(img, cxi - 1, cyi + 4, 3, 2, Color("#4a2530"))
		_p(img, cxi, cyi + 4, NOSE_DARK)

	# Bigotes discretos en los bordes de las mejillas
	_p(img, cxi - 7, cyi + 1, FUR[0])
	_p(img, cxi - 7, cyi + 3, FUR[0])
	_p(img, cxi + 7, cyi + 1, FUR[0])
	_p(img, cxi + 7, cyi + 3, FUR[0])


static func _draw_head_patch(img: Image, cx: float, cy: float, _ear_twitch: bool) -> void:
	# Manchita gris romana rayada, pequeña, redondeada y centrada en lo alto de la cabeza,
	# dejando blanca la frente sobre los ojos y las dos orejas.
	var cxi: int = roundi(cx)
	var cyi: int = roundi(cy)
	for y: int in range(cyi - 6, cyi - 2):
		for dx: int in range(-5, 6):
			var hu: float = float(dx) / MORAGA_HEAD_RX
			var hv: float = (float(y) - cy) / MORAGA_HEAD_RY
			if hu * hu + hv * hv > 1.0:
				continue
			var pu: float = float(dx) / 4.2
			var pv: float = (float(y) - (cy - 4.4)) / 2.2
			if pu * pu + pv * pv <= 1.0:
				_p(img, cxi + dx, y, _tone(PATCH, 0.70 - pu * 0.16 - pv * 0.25, cxi + dx, y))
	# Tres rayitas atigradas: la central más larga y una a cada lado.
	_r(img, cxi, cyi - 5, 1, 3, PATCH_STRIPE)
	for side: int in [-1, 1]:
		_p(img, cxi + side * 2, cyi - 5, PATCH_STRIPE)
		_p(img, cxi + side * 2, cyi - 4, PATCH_STRIPE)


static func _draw_arms_and_action(img: Image, cx: float, y_off: int, anim: String, f: int, ph: float) -> void:
	var cxi: int = roundi(cx)
	var sh_y: int = MORAGA_TORSO_Y0 + 3 + y_off

	match anim:
		"idle":
			# Izquierda en la cintura; derecha sosteniendo el cucharón de madera listo.
			_paw_arm(img, cxi - 7, sh_y, cxi - 9, sh_y + 8)
			var ladle_bob: int = 1 if sin(ph) > 0.35 else 0
			_paw_arm(img, cxi + 7, sh_y, cxi + 10, sh_y + 7 - ladle_bob)
			_draw_ladle(img, cxi + 11, sh_y + 7 - ladle_bob, 0)

		"talk":
			# Gesto firme con el cucharón al hablar, sin perder compostura.
			var lift: int = [0, 2, 4, 3, 1, 0, 2, 1][f]
			_paw_arm(img, cxi - 7, sh_y, cxi - 9, sh_y + 8)
			_paw_arm(img, cxi + 7, sh_y, cxi + 11, sh_y + 6 - lift)
			_draw_ladle(img, cxi + 12, sh_y + 6 - lift, -1 if lift >= 3 else 0)

		"special":
			# Alza el cucharón y evoca un chispazo breve de glorp verde, serio, volviendo al reposo.
			var lift: int = [0, 1, 3, 5, 6, 6, 6, 6, 5, 4, 3, 2, 1, 0][f]
			_paw_arm(img, cxi - 7, sh_y, cxi - 9, sh_y + 8 - mini(3, lift / 2))
			_paw_arm(img, cxi + 7, sh_y, cxi + 10, sh_y + 7 - lift)
			_draw_ladle(img, cxi + 11, sh_y + 7 - lift, 0)
			if f >= 4 and f <= 9:
				var bob: int = 1 if f in [5, 6, 7] else 0
				var ox: float = float(cxi + 11)
				var oy: float = float(sh_y - 7 - lift - bob)
				_ball(img, ox, oy, 2.4, 2.4, GLORP, 1.15)
				_p(img, roundi(ox) - 1, roundi(oy) - 1, GLORP[3])

		"cook":
			# Saltea con sartén de hierro a la izquierda y remueve con el cucharón a la derecha.
			var toss: int = [0, 0, 1, 2, 2, 1, 0, 0, -1, 0, 1, 0][f]
			var stir_x: int = [0, 1, 2, 1, 0, -1, -2, -1, 0, 1, 1, 0][f]
			var pan_x: int = cxi - 11
			var pan_y: int = sh_y + 6 - toss
			_paw_arm(img, cxi - 7, sh_y, pan_x + 2, pan_y + 2)
			# Sartén de hierro con borde brillante
			_r(img, pan_x - 5, pan_y, 12, 3, IRON_D)
			_r(img, pan_x - 4, pan_y + 2, 10, 2, IRON_DD)
			_r(img, pan_x - 5, pan_y, 12, 1, IRON_HI)
			_r(img, pan_x + 7, pan_y + 1, 4, 1, IRON)
			# Ingredientes salteando en la sartén
			var jump: int = [0, 0, 1, 4, 5, 3, 1, 0, 0, 1, 2, 1][f]
			_r(img, pan_x - 3, pan_y - 1 - jump, 3, 2, Color("#cf4332"))
			_r(img, pan_x + 1, pan_y - 1 - (jump / 2), 3, 2, Color("#f2c144"))
			_p(img, pan_x, pan_y - 2 - jump, GLORP[2])
			# Brazo derecho removiendo hacia la sartén
			_paw_arm(img, cxi + 7, sh_y, cxi + 4 + stir_x, sh_y + 5)
			_l(img, cxi + 4 + stir_x, sh_y + 5, pan_x + 1 + stir_x / 2, pan_y, WOOD_L)
			_p(img, pan_x + 1 + stir_x / 2, pan_y - 1, WOOD_HI)

		"serve":
			# La fuente va vacía: el plato pedido lo pone la escena. Latón para que destaque del pelaje.
			var lift: int = [0, 1, 3, 5, 7, 7, 7, 7, 6, 5][f]
			var px: int = cxi + 2
			var py: int = sh_y + 7 - lift
			_paw_arm(img, cxi - 7, sh_y, px - 6, py + 3)
			_paw_arm(img, cxi + 7, sh_y, px + 6, py + 3)
			# Fuente de latón y cerámica bien recortada contra el pecho blanco
			_r(img, px - 7, py + 1, 15, 2, BRASS_D)
			_r(img, px - 8, py, 17, 1, BRASS_L)
			_r(img, px - 6, py + 1, 13, 1, BRASS)


static func _paw_arm(img: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	_l(img, x0, y0, x1, y1, FUR[2])
	_l(img, x0, y0 + 1, x1, y1 + 1, FUR[1])
	_l(img, x0, y0 - 1, x1, y1 - 1, FUR[3])
	_ball(img, float(x1), float(y1), 2.1, 2.0, FUR, 1.04)


static func _draw_ladle(img: Image, x: int, y: int, tilt: int) -> void:
	_l(img, x, y + 3, x + tilt, y - 9, WOOD)
	_l(img, x - 1, y + 2, x + tilt - 1, y - 8, WOOD_L)
	_ball(img, float(x + tilt), float(y - 10), 2.4, 1.8, WOOD_RAMP, 1.08)


static func _draw_moraga_fx(img: Image, cx: float, y_off: int, anim: String, f: int) -> void:
	var cxi: int = roundi(cx)
	var sh_y: int = MORAGA_TORSO_Y0 + 3 + y_off
	if anim == "cook":
		# Vapor ascendente sobre la sartén (bucle limpio de 12 fotogramas)
		for k: int in range(3):
			var step: int = (f + k * 4) % 12
			var sx: int = cxi - 14 + k * 3 + roundi(sin(TAU * float(step) / 12.0) * 1.5)
			var sy: int = sh_y + 1 - step
			var alpha: float = 0.78 * (1.0 - float(step) / 12.0)
			if sy >= 2 and alpha > 0.12:
				_blend(img, sx, sy, Color(STEAM, alpha))
				_blend(img, sx + 1, sy, Color(STEAM, alpha * 0.75))
				_blend(img, sx, sy - 1, Color(STEAM, alpha * 0.45))
		if f % 2 == 0:
			_blend(img, cxi - 11 + (f % 4), sh_y + 1 - (f % 3), Color(FIRE_Y, 0.88))
		if f in [3, 4, 9, 10]:
			_blend(img, cxi - 13, sh_y - 2, Color(GLORP[2], 0.82))
	elif anim == "serve" and f >= 3:
		var lift: int = [0, 1, 3, 5, 7, 7, 7, 7, 6, 5][f]
		var top_y: int = sh_y + 2 - lift
		for k: int in range(2):
			var rise: int = (f + k * 3) % 6
			var sx: int = cxi + (-2 if k == 0 else 5) + (1 if rise % 2 == 0 else 0)
			var sy: int = top_y - rise
			if sy >= 2:
				_blend(img, sx, sy, Color(STEAM, 0.72 - float(rise) * 0.08))
				_blend(img, sx + 1, sy - 1, Color(STEAM, 0.48 - float(rise) * 0.06))
		if f in [5, 6, 7]:
			_blend(img, cxi + 11, top_y - 1, Color(GLORP[3], 0.82))
			_blend(img, cxi - 7, top_y - 2, Color(FIRE_W, 0.78))
	elif anim == "special" and f >= 4 and f <= 9:
		var ox: int = cxi + 11
		var oy: int = sh_y - 13
		for dx: int in range(-3, 4):
			for dy: int in range(-3, 4):
				var d2: int = dx * dx + dy * dy
				if d2 >= 5 and d2 <= 10:
					_blend(img, ox + dx, oy + dy, Color(GLORP[2], 0.30))


# --- Retrato 72x72 (24 fotogramas) -------------------------------------------

## Busto de 72×72 para el diálogo; f avanza a ~8 fps, de 0 a 23.
static func build_portrait(f: int, talking: bool) -> Image:
	var fr: int = posmod(f, PORTRAIT_FRAMES)
	var img: Image = _img(PORTRAIT_SIZE, PORTRAIT_SIZE)
	var ph: float = TAU * float(fr) / float(PORTRAIT_FRAMES)
	var b: int = int(round(0.5 - 0.5 * cos(ph)))
	if talking:
		b = [0, 1, 1, 0, 1, 0][fr % 6]

	# Fondo de cocina: resplandor cálido de fogón abajo-izquierda y penumbra de piedra
	var glow_r: float = 55.0 + 2.5 * sin(ph * 3.0)
	_portrait_backdrop(img, Vector2(10.0, 56.0), glow_r, BACKDROP_RAMP)

	# Estante y sartén colgada al fondo a la derecha
	_r(img, 50, 15, 22, 3, WOOD_D)
	_r(img, 50, 15, 22, 1, WOOD)
	_r(img, 59, 6, 7, 9, Color("#1a3e38"))
	_r(img, 60, 7, 5, 7, Color("#24594d"))
	_r(img, 60, 7, 1, 6, Color("#8ce0c8"))
	_r(img, 61, 10 + (fr / 6) % 2, 3, 3, GLORP[2])
	_p(img, 61, 10 + (fr / 6) % 2, GLORP[3])
	_r(img, 59, 5, 7, 2, WOOD_L)
	# Sartén de cobre colgada bajo el estante
	_r(img, 63, 18, 2, 9, IRON_D)
	_ball(img, 64.0, 31.0, 6.0, 6.0, COPPER_RAMP, 0.85)
	_ball(img, 64.0, 31.0, 3.8, 3.8, IRON_PAN_RAMP, 0.80)

	# Rincón del fogón a la izquierda con ascua viva
	_r(img, 0, 52, 14, 20, STONE_D)
	_r(img, 0, 52, 14, 2, IRON)
	_r(img, 2, 57, 9, 11, Color("#1f0c0a"))
	var flick: int = [0, 1, 2, 1, 0, 2, 1, 0][fr % 8]
	_ball(img, 6.0, 65.0, 4.2, 4.5, FIRE_RAMP, 1.0)
	_r(img, 5, 61 - flick / 2, 3, 4, FIRE_Y)
	_p(img, 6, 62, FIRE_W)

	# Hombros, cuello y delantal con tirantes curvados de forma natural
	_ball(img, 36.0, float(71 + b), 32.0, 20.0, FUR, 0.94)
	_cloth(img, 36.0, 52 + b, 71, 14.0, 22.0, APRON, 6.5, 0.0)
	for row: int in range(20):
		var y: int = 52 + b + row
		var spread: int = row / 6
		_r(img, 21 - spread, y, 3, 1, APRON_TRIM[2 if row < 12 else 1])
		_p(img, 23 - spread, y, APRON_TRIM[0])
		_r(img, 48 + spread, y, 3, 1, APRON_TRIM[1 if row < 12 else 0])
		_p(img, 48 + spread, y, APRON_TRIM[0])
	_r(img, 23, 56 + b, 26, 2, APRON_TRIM[2])
	_r(img, 23, 58 + b, 26, 1, APRON_TRIM[0])
	# Pañuelo rojo de cocinero
	_ball(img, 36.0, float(53 + b), 11.0, 4.4, NECKERCHIEF, 1.05)
	_r(img, 32, 54 + b, 8, 5, NECKERCHIEF[2])
	_r(img, 34, 55 + b, 4, 2, NECKERCHIEF[3])
	_l(img, 33, 58 + b, 29, 64 + b, NECKERCHIEF[1])
	_l(img, 34, 58 + b, 30, 64 + b, NECKERCHIEF[2])
	_l(img, 39, 58 + b, 43, 64 + b, NECKERCHIEF[0])
	_l(img, 38, 58 + b, 42, 64 + b, NECKERCHIEF[1])
	# Broche discreto de glorp en el peto
	_ball(img, 36.0, float(64 + b), 3.6, 3.6, BRASS_RAMP, 1.05)
	var glow_g: float = 1.25 if (fr % 8) < 3 else 1.0
	_ball(img, 36.0, float(64 + b), 2.3, 2.3, GLORP, glow_g)
	_p(img, 35, 63 + b, GLORP[3])

	var look: int = 0
	if not talking:
		look = 1 if fr in [3, 4, 5, 6] else (-1 if fr in [13, 14, 15] else 0)
	var open: int = [0, 1, 2, 1, 0, 2][fr % 6] if talking else 0
	draw_face(img, 36, 35 + b, fr in [8, 9, 20], look, open, -1 if fr in [16, 17] else 0, true)

	# Vapor suave que sube del fogón por la izquierda
	for k: int in range(3):
		var step: int = (fr + k * 8) % 24
		var sx: int = 4 + k * 3 + roundi(sin(TAU * float(step) / 24.0) * 2.0)
		var sy: int = 50 - step * 2
		var a: float = 0.44 * (1.0 - float(step) / 24.0)
		if sy >= 2 and a > 0.08:
			_blend(img, sx, sy, Color(STEAM, a))
			_blend(img, sx + 1, sy, Color(STEAM, a * 0.7))
			_blend(img, sx, sy + 1, Color(STEAM, a * 0.5))

	return img


## Cara de cerca, sin fondo: la del retrato y la de MoragaLoungeArt. `open` es cuánto abre la boca
## y `warm`, el reflejo del fogón en la mejilla.
static func draw_face(img: Image, cx: int, cy: int, blink: bool, look: int, open: int, ear_t: int, warm: bool) -> void:
	var fx: float = float(cx)
	# Orejas que nacen del propio cráneo (su base queda tapada por la cabeza en curva continua)
	_portrait_ear(img, fx, float(cy), -1, ear_t)
	_portrait_ear(img, fx, float(cy), 1, 0)

	# Cabeza felina blanca (volumétrica con mejillas marcadas)
	_ball(img, fx, float(cy), 16.5, 14.5, FUR, 1.12)
	_ball(img, fx - 10.0, float(cy + 4), 8.5, 7.2, FUR, 1.10)
	_ball(img, fx + 10.0, float(cy + 4), 8.5, 7.2, FUR, 0.96)
	_ball(img, fx, float(cy + 9), 9.5, 6.2, FUR, 1.06)
	# Reflejo cálido muy sutil del fogón en el borde inferior izquierdo de la mejilla
	if warm:
		for y: int in range(cy + 6, cy + 12):
			_blend(img, cx - 16, y, Color(FIRE_O, 0.22))
			_blend(img, cx - 15, y, Color(FIRE_Y, 0.14))

	# Manchita atigrada gris romana pequeña y redondeada en lo alto de la cabeza (frente blanca)
	_portrait_head_patch(img, fx, float(cy))

	# Ojos felinos serios, entornados, con parpadeo
	for side: int in [0, 1]:
		var ex: int = cx + (-11 if side == 0 else 5) + look
		var ey: int = cy - 2
		# Ceja seria inclinada suavemente hacia el entrecejo
		_l(img, ex - 1, ey - (3 if side == 0 else 2), ex + 6, ey - (2 if side == 0 else 3), EYE_LID)
		if blink:
			_r(img, ex, ey + 2, 7, 1, INK)
			_r(img, ex, ey + 1, 7, 1, EYE_LID)
			continue
		# Párpado superior grueso y recto (mirada seria y entornada)
		_r(img, ex - 1, ey - 1, 8, 2, EYE_LID)
		_r(img, ex - 1, ey, 8, 1, INK)
		# Iris ámbar-dorado con esclerótica discreta y pupila vertical felina
		_r(img, ex, ey + 1, 6, 3, EYE_IRIS)
		_p(img, ex + (0 if side == 0 else 5), ey + 2, Color("#f2f0e4"))
		_r(img, ex + 1, ey + 1, 4, 2, EYE_BRIGHT)
		_r(img, ex + 2 + (1 if look > 0 else 0), ey + 1, 2, 3, INK)
		_p(img, ex + 1, ey + 1, Color.WHITE)
		_r(img, ex, ey + 4, 6, 1, FUR[1])

	# Hocico, almohadillas suaves, nariz y boca seria (sin sonrisa; se abre al hablar)
	_ball(img, fx - 3.5, float(cy + 8), 3.6, 2.4, FUR, 1.06)
	_ball(img, fx + 3.5, float(cy + 8), 3.6, 2.4, FUR, 0.98)
	_r(img, cx - 2, cy + 5, 5, 2, NOSE)
	_r(img, cx - 1, cy + 7, 3, 1, NOSE_DARK)
	_p(img, cx - 1, cy + 5, Color("#ebbcc4"))
	_r(img, cx, cy + 8, 1, 2, FUR[0])
	_r(img, cx - 4, cy + 10, 9, 1, Color("#564d5e"))
	_p(img, cx - 5, cy + 11, FUR[0])
	_p(img, cx + 5, cy + 11, FUR[0])
	if open > 0:
		_r(img, cx - 2, cy + 11, 5, open, Color("#3d1a26"))
		if open >= 2:
			_r(img, cx - 1, cy + 12, 3, 1, NOSE_DARK)
		_r(img, cx - 2, cy + 11 + open, 5, 1, FUR[0])

	# Bigotes felinos nítidos
	for side: int in [-1, 1]:
		var wx0: int = cx + side * 10
		var wx1: int = cx + side * 20
		_l(img, wx0, cy + 6, wx1, cy + 5, FUR[0])
		_l(img, wx0, cy + 8, wx1, cy + 8, FUR[0])
		_l(img, wx0, cy + 10, wx1 - side * 2, cy + 11, FUR[1])


static func _portrait_backdrop(img: Image, glow: Vector2, radius: float, ramp: Array[Color]) -> void:
	for y: int in range(PORTRAIT_SIZE):
		for x: int in range(PORTRAIT_SIZE):
			var d: float = Vector2(float(x), float(y)).distance_to(glow) / radius
			img.set_pixel(x, y, _tone(ramp, 0.94 * (1.0 - d), x, y))


## Oreja felina que nace dentro del cráneo y continúa su curva exterior sin escalones ni huecos.
static func _portrait_ear(img: Image, head_cx: float, head_cy: float, side: int, tilt: int) -> void:
	# Base ancha hundida dentro de la elipse de la cabeza (y = head_cy - 5) hasta la punta (y = head_cy - 24).
	var y_base: int = roundi(head_cy) - 5
	var h: int = 19
	for row: int in range(h):
		var t: float = float(row) / float(h - 1)
		var y: int = y_base - row
		# Borde exterior: nace en el contorno lateral del cráneo (|dx| = 15.5) y sube suavemente hacia la punta (|dx| = 13)
		var outer_mag: float = lerpf(15.6, 13.0, pow(t, 0.85)) + 0.8 * sin(t * PI)
		# Borde interior: nace en la coronilla (|dx| = 5.0) y converge hacia la punta (|dx| = 11.8)
		var inner_mag: float = lerpf(5.0, 11.8, pow(t, 0.92))
		var shift: float = float(tilt) * maxf(0.0, (t - 0.35) / 0.65)
		var x_outer: float = head_cx + float(side) * outer_mag + shift
		var x_inner: float = head_cx + float(side) * inner_mag + shift
		var x0: int = roundi(minf(x_outer, x_inner))
		var x1: int = roundi(maxf(x_outer, x_inner))
		var span: int = maxi(1, x1 - x0)
		for x: int in range(x0, x1 + 1):
			var u: float = (float(x - x0) / float(span)) * 2.0 - 1.0
			var light: float = (0.76 if side < 0 else 0.54) - u * 0.24 + (1.0 - t) * 0.12
			_p(img, x, y, _tone(FUR, light, x, y))
		# Interior rosado triangular suave, centrado dentro del pabellón de la oreja
		if row >= 5 and row <= 15 and span >= 5:
			var margin_out: int = 2
			var margin_in: int = 2
			var ix0: int = x0 + (margin_out if side < 0 else margin_in)
			var ix1: int = x1 - (margin_in if side < 0 else margin_out)
			for x: int in range(ix0, ix1 + 1):
				var it: float = float(row - 5) / 10.0
				var c: Color = EAR_INNER[2 if (it < 0.45 and (x < (ix0 + ix1) / 2)) else (1 if it < 0.78 else 0)]
				_p(img, x, y, c)
		# Contorno exterior limpio solo en los tramos visibles sobre el fondo oscuro
		if row >= 3:
			_p(img, x0 - 1, y, INK)
			_p(img, x1 + 1, y, INK)
	# Remate superior del contorno en la punta de la oreja
	var tip_x: int = roundi(head_cx + float(side) * 12.4 + float(tilt))
	_p(img, tip_x, y_base - h, INK)
	_p(img, tip_x + side, y_base - h, INK)


static func _portrait_head_patch(img: Image, cx: float, cy: float) -> void:
	# Manchita gris romana rayada, redondeada y centrada en lo alto de la cabeza, entre las orejas;
	# la frente sobre ambos ojos queda limpia y blanca.
	var cxi: int = roundi(cx)
	var cyi: int = roundi(cy)
	for y: int in range(cyi - 15, cyi - 5):
		for dx: int in range(-11, 12):
			var hu: float = float(dx) / 16.2
			var hv: float = (float(y) - cy) / 14.2
			if hu * hu + hv * hv > 1.0:
				continue
			var pu: float = float(dx) / 9.0
			var pv: float = (float(y) - (cy - 11.4)) / 4.6
			# Borde en mechoncitos, igual a ambos lados; nunca baja como flequillo sobre las cejas
			var tuft: float = 0.14 * cos(float(dx) * 0.85) + 0.08 * cos(float(dx) * 1.7)
			if pu * pu + pv * pv <= 1.0 + tuft:
				_p(img, cxi + dx, y, _tone(PATCH, 0.68 - pu * 0.18 - pv * 0.26, cxi + dx, y))

	# Cinco rayas atigradas: una central y dos a cada lado que se curvan hacia el entrecejo.
	_r(img, cxi, cyi - 14, 1, 7, PATCH_STRIPE)
	var curves: Array[Array] = [
		[Vector2i(4, -13), Vector2i(4, -11), Vector2i(3, -8)],
		[Vector2i(8, -11), Vector2i(7, -10), Vector2i(6, -9)],
	]
	for side: int in [-1, 1]:
		for curve: Array in curves:
			for shade: int in [1, 0]:
				for s: int in range(curve.size() - 1):
					var a: Vector2i = curve[s] as Vector2i
					var b: Vector2i = curve[s + 1] as Vector2i
					_l(img, cxi + side * (a.x + shade), cyi + a.y, cxi + side * (b.x + shade), cyi + b.y,
						PATCH_STRIPE_SOFT if shade == 1 else PATCH_STRIPE)


# --- Muebles de la cocina ----------------------------------------------------

## Cocina de leña con caldero humeante y fuego animado (52×48, 6 fotogramas).
static func _stove(f: int) -> Image:
	var img: Image = _img(52, 48)
	var ph: float = TAU * float(f) / 6.0

	# Chimenea de hierro a la derecha
	_r(img, 39, 4, 7, 21, IRON_D)
	_r(img, 40, 4, 2, 21, IRON)
	_r(img, 40, 4, 1, 21, IRON_L)
	_r(img, 38, 3, 9, 2, IRON)
	_r(img, 38, 3, 9, 1, IRON_HI)
	_r(img, 38, 12, 9, 2, BRASS_D)
	_r(img, 39, 12, 7, 1, BRASS)

	# Cuerpo principal de piedra y ladrillo (centrado, base en y=45, contorno en y=46)
	_r(img, 5, 25, 42, 21, STONE)
	_r(img, 5, 25, 4, 21, STONE_L)
	_r(img, 42, 25, 5, 21, STONE_D)
	_r(img, 5, 43, 42, 3, STONE_D)
	for row: int in [30, 36, 42]:
		_r(img, 6, row, 40, 1, STONE_D)
	for bx: int in [14, 28, 38]:
		_r(img, bx, 25, 1, 5, STONE_D)
	for bx: int in [34, 42]:
		_r(img, bx, 31, 1, 5, STONE_D)

	# Plancha superior de hierro forjado
	_r(img, 3, 22, 46, 4, IRON_D)
	_r(img, 3, 22, 46, 2, IRON)
	_r(img, 4, 22, 44, 1, IRON_HI)
	for rx: int in [6, 15, 35, 44]:
		_p(img, rx, 24, BRASS_L)

	# Hogar abierto a la izquierda con fuego animado
	_r(img, 9, 30, 18, 13, IRON_DD)
	_r(img, 8, 29, 20, 2, IRON)
	_r(img, 9, 29, 18, 1, IRON_L)
	_r(img, 8, 31, 2, 12, IRON_D)
	_r(img, 26, 31, 2, 12, IRON_D)
	_r(img, 11, 39, 14, 3, WOOD_D)
	_r(img, 12, 40, 12, 1, FIRE_R)
	var flames: Array[Array] = [
		[12, 6, 17, 8, 22, 5],
		[12, 7, 16, 9, 21, 6],
		[13, 5, 18, 7, 22, 7],
		[11, 8, 17, 6, 21, 8],
		[12, 6, 16, 8, 23, 6],
		[13, 7, 18, 9, 21, 5],
	]
	var fl: Array = flames[f % 6]
	for k: int in range(3):
		var fx: int = int(fl[k * 2])
		var fh: int = int(fl[k * 2 + 1])
		_r(img, fx - 2, 40 - fh, 5, fh, FIRE_R)
		_r(img, fx - 1, 41 - fh, 3, maxi(2, fh - 1), FIRE_O)
		_r(img, fx, 42 - fh, 2, maxi(1, fh - 3), FIRE_Y)
		if fh >= 7:
			_p(img, fx, 39, FIRE_W)
	for gx: int in [12, 16, 20, 24]:
		_r(img, gx, 31, 1, 11, IRON_DD)
	_r(img, 10, 37, 16, 1, IRON_D)

	# Leñero a la derecha con troncos apilados
	_r(img, 31, 31, 12, 11, Color("#1c1518"))
	_r(img, 30, 30, 14, 1, WOOD_D)
	for ly: int in [33, 36, 39]:
		for lx: int in [33, 37, 40]:
			_r(img, lx - 1, ly - 1, 3, 3, WOOD)
			_p(img, lx, ly, WOOD_HI)
			_p(img, lx + 1, ly + 1, WOOD_D)

	# Caldero grande de hierro sobre la plancha
	_ball(img, 22.0, 17.5, 11.5, 7.2, IRON_RAMP, 0.95)
	_r(img, 10, 13, 25, 3, IRON)
	_r(img, 11, 12, 23, 1, IRON_HI)
	_r(img, 8, 14, 2, 4, IRON_D)
	_p(img, 8, 14, IRON_L)
	_r(img, 35, 14, 2, 4, IRON_D)
	_p(img, 36, 14, IRON)
	# Caldo burbujeante en la boca del caldero
	for x: int in range(13, 32):
		var u: float = (float(x) - 22.0) / 9.5
		if u * u <= 1.0:
			_r(img, x, 11, 1, 2, GLORP[1] if (x + f) % 3 != 0 else GLORP[2])
	var b1x: int = 16 + (f * 3) % 12
	var b2x: int = 28 - (f * 2) % 10
	_r(img, b1x, 10 - (f % 2), 2, 2, GLORP[2])
	_p(img, b1x, 10 - (f % 2), GLORP[3])
	_p(img, b2x, 10, GLORP[3])
	# Mango de cucharón sobresaliendo del caldero
	_l(img, 26, 11, 32, 4, WOOD_L)
	_l(img, 27, 11, 33, 4, WOOD)
	_p(img, 32, 4, WOOD_HI)

	_done(img)
	# Vapor ascendente del caldero tras el contorno
	for k: int in range(3):
		var step: int = (f + k * 2) % 6
		var sx: int = 15 + k * 5 + roundi(sin(ph + float(k)) * 1.5)
		var sy: int = 9 - step
		var a: float = 0.74 - float(step) * 0.08
		if sy >= 1 and a > 0.12:
			_blend(img, sx, sy, Color(STEAM, a))
			_blend(img, sx + 1, sy, Color(STEAM, a * 0.75))
			_blend(img, sx, sy - 1, Color(STEAM, a * 0.45))
	return img


## Alacena de madera con tarros, especias y comida (40×46).
static func _pantry() -> Image:
	var img: Image = _img(40, 46)
	_r(img, 5, 7, 30, 35, WOOD)
	_r(img, 5, 7, 3, 35, WOOD_L)
	_r(img, 32, 7, 3, 35, WOOD_D)
	_r(img, 6, 41, 4, 3, WOOD_D)
	_r(img, 30, 41, 4, 3, WOOD_D)
	_r(img, 6, 41, 1, 3, WOOD)
	_r(img, 3, 5, 34, 3, WOOD_L)
	_r(img, 3, 5, 34, 1, WOOD_HI)
	_r(img, 4, 7, 32, 1, WOOD_D)
	# Olla de cobre y manojo de hierbas encima de la alacena
	_ball(img, 12.0, 3.8, 3.5, 1.8, COPPER_RAMP, 1.0)
	_r(img, 25, 3, 7, 2, GLORP[0])
	_r(img, 26, 2, 5, 2, GLORP[1])
	_p(img, 27, 2, GLORP[2])

	# Estantes abiertos con fondo oscuro
	_r(img, 8, 9, 24, 16, Color("#1f161a"))
	_r(img, 8, 16, 24, 2, WOOD_L)
	_r(img, 8, 17, 24, 1, WOOD_D)
	_r(img, 8, 24, 24, 2, WOOD_L)
	_r(img, 8, 25, 24, 1, WOOD_D)

	# Estante superior: tarros y cuencos
	_r(img, 10, 11, 4, 5, GLORP[1])
	_p(img, 10, 11, GLORP[3])
	_r(img, 10, 10, 4, 1, WOOD_HI)
	_r(img, 16, 10, 4, 6, BRASS)
	_r(img, 16, 11, 2, 4, BRASS_L)
	_r(img, 16, 9, 4, 1, CERAMIC)
	_r(img, 22, 11, 3, 5, CLOTH)
	_p(img, 22, 11, CLOTH_L)
	_r(img, 22, 10, 3, 1, WOOD_L)
	_r(img, 26, 13, 5, 3, CERAMIC_D)
	_r(img, 26, 13, 5, 1, CERAMIC_HI)
	_r(img, 27, 11, 4, 2, CERAMIC)

	# Estante medio: queso curado, hogaza y cebolla
	_r(img, 10, 20, 7, 4, Color("#d49e2a"))
	_r(img, 10, 19, 7, 2, Color("#f5cc58"))
	_p(img, 12, 21, Color("#8a5c14"))
	_p(img, 15, 22, Color("#8a5c14"))
	_ball(img, 21.5, 22.0, 3.6, 2.4, WOOD_RAMP, 1.05)
	_r(img, 27, 19, 3, 4, Color("#6b3370"))
	_p(img, 27, 20, Color("#a35ca8"))
	_p(img, 28, 18, GLORP[1])

	# Armario inferior de doble puerta con paneles y tiradores de latón
	_r(img, 8, 27, 11, 14, WOOD_D)
	_r(img, 9, 28, 9, 12, WOOD)
	_r(img, 9, 28, 2, 12, WOOD_L)
	_r(img, 9, 28, 9, 1, WOOD_L)
	_r(img, 21, 27, 11, 14, WOOD_D)
	_r(img, 22, 28, 9, 12, WOOD)
	_r(img, 22, 28, 2, 12, WOOD_L)
	_r(img, 22, 28, 9, 1, WOOD_L)
	_r(img, 19, 26, 2, 16, WOOD_D)
	_r(img, 16, 33, 2, 2, BRASS_L)
	_r(img, 22, 33, 2, 2, BRASS_L)
	return _done(img)


## Pizarra y panel de utensilios de cocina (32×34).
static func _kitchen_board() -> Image:
	var img: Image = _img(32, 34)
	_r(img, 4, 3, 2, 29, WOOD)
	_r(img, 4, 3, 1, 29, WOOD_L)
	_r(img, 26, 3, 2, 29, WOOD_D)
	_r(img, 26, 3, 1, 29, WOOD)
	_r(img, 3, 31, 4, 1, WOOD_D)
	_r(img, 25, 31, 4, 1, WOOD_D)
	_r(img, 3, 2, 26, 2, WOOD_L)
	_r(img, 3, 2, 26, 1, WOOD_HI)
	_r(img, 5, 17, 22, 2, WOOD_D)

	# Pizarra superior con carta del día
	_r(img, 6, 4, 20, 13, Color("#1f262e"))
	_r(img, 7, 5, 18, 11, Color("#27303a"))
	_r(img, 9, 6, 14, 1, Color("#d8e0e6"))
	_r(img, 9, 9, 9, 1, Color("#a8b4be"))
	_r(img, 20, 9, 3, 1, Color("#e8c878"))
	_r(img, 9, 11, 11, 1, Color("#a8b4be"))
	_r(img, 9, 13, 7, 1, Color("#88c4a4"))
	_r(img, 19, 13, 4, 1, Color("#a8b4be"))

	# Barra de hierro con ganchos y utensilios colgantes
	_r(img, 6, 19, 20, 1, IRON_L)
	for hx: int in [10, 16, 22]:
		_p(img, hx, 20, BRASS_L)
	_r(img, 10, 20, 1, 4, IRON)
	_ball(img, 10.5, 26.5, 3.4, 3.4, COPPER_RAMP, 1.05)
	_ball(img, 10.5, 26.5, 2.0, 2.0, IRON_PAN_RAMP, 0.9)
	_r(img, 16, 20, 1, 7, IRON_L)
	_ball(img, 16.5, 28.5, 2.2, 2.0, IRON_RAMP, 1.0)
	_r(img, 22, 20, 1, 3, WOOD_L)
	_r(img, 20, 23, 4, 6, IRON_L)
	_r(img, 20, 23, 1, 6, IRON_HI)
	_r(img, 23, 23, 1, 6, IRON)
	_p(img, 21, 24, IRON_DD)
	return _done(img)


## Mesa REDONDA en perspectiva 3/4 (60×38), pata central y tablero despejado para apoyar platos.
static func _round_table() -> Image:
	var img: Image = _img(60, 38)
	var cx: float = 29.5
	var top_cy: float = 14.5
	var rx: float = 26.5
	var ry: float = 11.2

	# Pata central torneada y pies en cruz apoyados en y=35 (contorno en y=36)
	_l(img, 29, 30, 18, 34, WOOD_D)
	_l(img, 29, 31, 18, 35, WOOD_D)
	_l(img, 29, 29, 19, 33, WOOD)
	_l(img, 30, 30, 41, 34, WOOD_D)
	_l(img, 30, 31, 41, 35, WOOD_D)
	_l(img, 30, 29, 40, 33, WOOD)
	_r(img, 28, 31, 4, 4, WOOD)
	_r(img, 28, 31, 2, 4, WOOD_L)
	_r(img, 27, 34, 6, 1, WOOD_D)
	_r(img, 26, 24, 8, 9, WOOD_D)
	_r(img, 27, 24, 5, 9, WOOD)
	_r(img, 27, 25, 2, 8, WOOD_L)
	_r(img, 25, 28, 10, 2, WOOD_D)
	_r(img, 26, 28, 8, 1, WOOD_L)
	_r(img, 26, 31, 8, 1, BRASS_D)
	_r(img, 27, 31, 5, 1, BRASS)

	# Canto grueso del tablero redondo (profundidad 3/4)
	for dy: int in range(4, 0, -1):
		var col: Color = WOOD_D if dy >= 3 else WOOD
		for y: int in range(roundi(top_cy - ry) + dy, roundi(top_cy + ry) + dy + 1):
			var v: float = (float(y - dy) - top_cy) / ry
			if absf(v) > 1.0:
				continue
			var half: float = rx * sqrt(1.0 - v * v)
			for x: int in range(roundi(cx - half), roundi(cx + half) + 1):
				var u: float = (float(x) - cx) / rx
				var c: Color = col if u > -0.35 else (WOOD if dy >= 3 else WOOD_L)
				_p(img, x, y, c)

	# Faldón de mantel bordado colgando por el borde frontal (deja libre todo el centro)
	for x: int in range(16, 44):
		var u: float = (float(x) - cx) / rx
		var edge_y: int = roundi(top_cy + ry * sqrt(maxf(0.0, 1.0 - u * u)))
		var drop: int = 3 if ((x / 4) % 2 == 0) else 2
		_r(img, x, edge_y + 1, 1, drop, CLOTH if u < 0.25 else CLOTH_D)
		_p(img, x, edge_y + drop, BRASS if (x % 3 == 0) else CLOTH_D)

	# Tablero elíptico liso de madera cálida (sin ruido visual para que los platos destaquen)
	for y: int in range(roundi(top_cy - ry), roundi(top_cy + ry) + 1):
		var v: float = (float(y) - top_cy) / ry
		if absf(v) > 1.0:
			continue
		var half: float = rx * sqrt(1.0 - v * v)
		for x: int in range(roundi(cx - half), roundi(cx + half) + 1):
			var u: float = (float(x) - cx) / rx
			var d: float = sqrt(u * u + v * v)
			var shade: float = -0.35 * u - 0.45 * v
			var col: Color = WOOD_HI if shade > 0.34 else (WOOD_L if shade > -0.20 else WOOD)
			if d > 0.85 and d < 0.92:
				col = BRASS if shade > -0.10 else BRASS_D
			elif d >= 0.92:
				col = WOOD_HI if v < 0.0 else WOOD_D
			elif (y % 4 == 0) and d < 0.82:
				# Juntas limpias de tablones horizontales
				col = WOOD if col == WOOD_L else (WOOD_L if col == WOOD_HI else WOOD_D)
			_p(img, x, y, col)

	return _done(img)


## Taburete bajo redondo de madera (14×12).
static func _stool() -> Image:
	var img: Image = _img(14, 12)
	_r(img, 3, 6, 2, 4, WOOD_D)
	_r(img, 3, 6, 1, 4, WOOD)
	_r(img, 9, 6, 2, 4, WOOD_D)
	_r(img, 6, 6, 2, 4, WOOD)
	_p(img, 6, 6, WOOD_L)
	_r(img, 4, 8, 6, 1, WOOD_D)
	PixelBrush.disc(img, 6.5, 5.0, 4.8, 2.0, WOOD_D)
	PixelBrush.disc(img, 6.5, 4.2, 4.8, 1.9, WOOD)
	PixelBrush.disc(img, 6.0, 3.8, 3.4, 1.2, WOOD_L)
	_r(img, 4, 3, 3, 1, WOOD_HI)
	return _done(img)
