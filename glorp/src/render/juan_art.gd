class_name JuanArt
extends RefCounted
## Pixel art de Juan (un hombre absolutamente normal en el Bastión: polo liso, vaqueros,
## zapatillas y pelo corto) y su silla plegable. Mismo lenguaje y proporciones que NpcArt y MoragaArt.

const SPRITES: Array[String] = [
	"npc_juan",
	"prop_folding_chair",
]
const ANIMS: Dictionary = {"idle": 16, "talk": 8, "special": 14}
const PORTRAIT_SIZE: int = 72
const PORTRAIT_FRAMES: int = 24

const W: int = 44
const H: int = 48
const CX: float = 22.0
const FOOT_Y: int = 45

const INK: Color = Color("#14121d")
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

## Piel oscura rica y cálida, con contraste limpio y rostro muy legible a 1x y en retrato.
const SKIN: Array[Color] = [
	Color("#21110d"), Color("#3b1f16"), Color("#572f20"), Color("#764430"), Color("#995f44"),
]
const HAIR: Array[Color] = [
	Color("#0d0b12"), Color("#181520"), Color("#272333"),
]
## Polo liso de algodón terracota suave: cotidiano y con buen contraste sobre la piedra fría.
const POLO: Array[Color] = [
	Color("#4d1e1a"), Color("#763028"), Color("#9e4336"), Color("#c05e4c"), Color("#d9806e"),
]
## Vaqueros clásicos azul índigo.
const JEANS: Array[Color] = [
	Color("#17233a"), Color("#24375a"), Color("#36507d"), Color("#4d6d9e"), Color("#6d8ebf"),
]
## Zapatillas corrientes blancas y gris claro.
const SHOE: Array[Color] = [
	Color("#5d6676"), Color("#98a2b2"), Color("#d6dde8"), Color("#f5f7fb"),
]
const BELT: Color = Color("#341f14")
const BELT_HI: Color = Color("#573522")
const SILVER: Array[Color] = [Color("#545e6e"), Color("#8e9aad"), Color("#cfd8e3"), Color("#f4f8fc")]
const CREAM: Color = Color("#ede5d2")
const EYE_WHITE: Color = Color("#ded8cc")
const LIP_DARK: Color = Color("#2e1512")
const LIP_MID: Color = Color("#532921")
const LIP_LIGHT: Color = Color("#723e31")

## Fondo de atardecer tranquilo en el patio del Bastión (oscuro y cálido como los demás retratos, sin magia).
const BACKDROP: Array[Color] = [
	Color("#0d1018"), Color("#141925"), Color("#1f2736"), Color("#333945"), Color("#594f40"),
]

## Silla plegable de aluminio y lona azul corriente + termo.
const CHAIR_CANVAS: Array[Color] = [Color("#18304d"), Color("#284c78"), Color("#3f6ea6"), Color("#6595cc")]
const THERMOS: Array[Color] = [Color("#284a3c"), Color("#3c7059"), Color("#5c9e80")]


static func has_sprite(sprite_id: String) -> bool:
	return SPRITES.has(sprite_id)


static func build_sprite(sprite_id: String) -> Image:
	var frames: Array[Image] = build_animation(sprite_id, "idle")
	return frames[0] if not frames.is_empty() else _img(16, 16)


static func build_animation(sprite_id: String, anim_name: String) -> Array[Image]:
	var out: Array[Image] = []
	if sprite_id == "npc_juan":
		var anim: String = anim_name if ANIMS.has(anim_name) else "idle"
		var n: int = int(ANIMS[anim])
		for i: int in range(n):
			out.append(_juan(anim, i))
		return out
	if sprite_id == "prop_folding_chair":
		out.append(_folding_chair())
		return out
	return out


# --- Primitivas (mismo lenguaje que NpcArt / MoragaArt) ----------------------

static func _img(w: int, h: int) -> Image:
	return PixelBrush.canvas(w, h)


static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelBrush.px(img, x, y, c)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)


static func _l(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	PixelBrush.line(img, Vector2(float(x0), float(y0)), Vector2(float(x1), float(y1)), c, 1)


static func _tone(ramp: Array[Color], t: float, x: int, y: int, dither: float = 1.0) -> Color:
	var v: float = clampf(t, 0.0, 0.999) * float(ramp.size())
	var i: int = int(v)
	var threshold: float = lerpf(0.5, (float(BAYER[(y & 3) * 4 + (x & 3)]) + 0.5) / 16.0, dither)
	if v - float(i) > threshold:
		i += 1
	return ramp[mini(i, ramp.size() - 1)]


static func _ball(img: Image, cx: float, cy: float, rx: float, ry: float, ramp: Array[Color], gain: float = 1.0, dither: float = 0.65) -> void:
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
				var light: float = 0.42 - u * 0.28 - v * 0.36 + sqrt(1.0 - d) * 0.24
				img.set_pixel(x, y, _tone(ramp, light * gain, x, y, dither))


static func _cloth(img: Image, cx: float, y0: int, y1: int, half0: float, half1: float, ramp: Array[Color], folds: float, dither: float = 0.45) -> void:
	for y: int in range(y0, y1 + 1):
		var t: float = float(y - y0) / float(maxi(1, y1 - y0))
		var half: float = lerpf(half0, half1, t)
		for x: int in range(roundi(cx - half), roundi(cx + half) + 1):
			var u: float = (float(x) - cx) / maxf(1.0, half)
			var light: float = 0.54 - u * 0.26 + 0.10 * sin(u * folds + 0.4) - 0.10 * t
			_p(img, x, y, _tone(ramp, light, x, y, dither))


static func _done(img: Image) -> Image:
	PixelBrush.outline(img, INK)
	return img


# --- Sprite en el mundo (44×48) ----------------------------------------------

static func _juan(anim: String, f: int) -> Image:
	var img: Image = _img(W, H)
	var n: int = int(ANIMS[anim])
	var ph: float = TAU * float(f) / float(n)
	var breath: int = int(round(0.5 - 0.5 * cos(ph)))
	var blink: bool = false
	var look_x: int = 0
	var mouth_open: bool = false
	var talk_hand: int = 0
	var watch_check: float = 0.0
	var wave: float = 0.0
	var wave_sway: int = 0

	match anim:
		"idle":
			blink = f in [6, 7]
			look_x = [0, 0, 0, 0, 1, 1, 1, 0, 0, 0, 0, -1, -1, 0, 0, 0][f]
			talk_hand = 1 if f in [9, 10, 11] else 0
		"talk":
			breath = [0, 1, 1, 0, 0, 1, 0, 0][f]
			mouth_open = f in [1, 2, 4, 6]
			blink = f == 5
			talk_hand = [0, 1, 2, 3, 2, 1, 2, 1][f]
		"special":
			# Mira el reloj de pulsera un momento y luego saluda tranquilo con la mano.
			breath = [0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0][f]
			blink = f in [2, 11]
			watch_check = [0.0, 0.5, 1.0, 1.0, 0.9, 0.4, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][f]
			wave = [0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 0.7, 1.0, 1.0, 1.0, 1.0, 0.6, 0.2, 0.0][f]
			wave_sway = [0, 0, 0, 0, 0, 0, 0, -1, 1, -1, 1, 0, 0, 0][f]
			look_x = -1 if watch_check > 0.5 else 0

	var cxi: int = roundi(CX)
	var y: int = breath

	# 1) Zapatillas (fijas en el suelo, sin saltos entre animaciones)
	_draw_sneakers(img, cxi)
	# 2) Vaqueros (cintura a tobillos)
	_draw_jeans(img, cxi, y)
	# 3) Polo liso y cuello con botones
	_draw_polo(img, cxi, y)
	# 4) Cabeza, pelo corto y rostro legible
	_draw_head(img, cxi, y, blink, look_x, mouth_open, watch_check > 0.5)
	# 5) Brazos, reloj de pulsera y gesto
	_draw_arms(img, cxi, y, talk_hand, watch_check, wave, wave_sway)

	return _done(img)


static func _draw_sneakers(img: Image, cxi: int) -> void:
	for side: int in [-1, 1]:
		var sx: int = cxi + (-6 if side < 0 else 1)
		_r(img, sx, FOOT_Y - 3, 5, 3, SHOE[2 if side < 0 else 1])
		_r(img, sx, FOOT_Y - 3, 3, 2, SHOE[3 if side < 0 else 2])
		_r(img, sx + (0 if side < 0 else 4), FOOT_Y - 2, 1, 2, SHOE[2])
		_r(img, sx + 1, FOOT_Y - 2, 2, 1, SHOE[0])
		_r(img, sx, FOOT_Y, 5, 1, Color("#232734"))


static func _draw_jeans(img: Image, cxi: int, y: int) -> void:
	var waist_y: int = 30 + y
	_cloth(img, float(cxi), waist_y, 35 + y, 5.4, 5.6, JEANS, 3.6, 0.35)
	for side: int in [-1, 1]:
		var lx: int = cxi + (-5 if side < 0 else 1)
		for row: int in range(34 + y, FOOT_Y - 2):
			var t: float = float(row - (34 + y)) / 9.0
			var c_hi: Color = JEANS[3] if side < 0 else JEANS[2]
			var c_mid: Color = JEANS[2] if side < 0 else JEANS[1]
			var c_sh: Color = JEANS[1] if side < 0 else JEANS[0]
			_p(img, lx, row, c_hi if t < 0.72 else c_mid)
			_p(img, lx + 1, row, c_hi if (row == 38 + y) else c_mid)
			_p(img, lx + 2, row, c_mid)
			_p(img, lx + 3, row, c_sh)
		_r(img, lx, FOOT_Y - 4, 4, 1, JEANS[0])
	_r(img, cxi, waist_y + 2, 1, 4, JEANS[0])
	_p(img, cxi - 4, waist_y + 2, JEANS[4])
	_p(img, cxi + 4, waist_y + 2, JEANS[3])
	# Cinturón marrón con hebilla plateada
	_r(img, cxi - 5, waist_y, 11, 2, BELT)
	_r(img, cxi - 4, waist_y, 3, 1, BELT_HI)
	_r(img, cxi - 1, waist_y, 3, 2, SILVER[2])
	_p(img, cxi, waist_y, SILVER[3])


static func _draw_polo(img: Image, cxi: int, y: int) -> void:
	var top_y: int = 18 + y
	var bot_y: int = 30 + y
	_cloth(img, float(cxi), top_y, bot_y, 6.6, 5.6, POLO, 4.4, 0.30)
	_ball(img, float(cxi), float(top_y + 1), 7.0, 2.8, POLO, 1.02, 0.30)
	_r(img, cxi - 5, bot_y - 1, 11, 1, POLO[1])
	# Cuello y solapas del polo
	_r(img, cxi - 3, top_y - 2, 7, 2, SKIN[2])
	_r(img, cxi - 2, top_y - 1, 5, 1, SKIN[1])
	_r(img, cxi - 4, top_y - 1, 3, 2, POLO[3])
	_r(img, cxi + 2, top_y - 1, 3, 2, POLO[2])
	_p(img, cxi - 3, top_y + 1, POLO[4])
	_p(img, cxi + 3, top_y + 1, POLO[3])
	# Tapeta central con dos botones pequeños
	_r(img, cxi - 1, top_y, 3, 5, POLO[1])
	_p(img, cxi, top_y + 1, CREAM)
	_p(img, cxi, top_y + 3, CREAM)
	# Bolsillo discreto en el pecho
	_r(img, cxi + 2, top_y + 4, 3, 3, POLO[1])
	_r(img, cxi + 2, top_y + 4, 3, 1, POLO[3])


static func _draw_head(img: Image, cxi: int, y: int, blink: bool, look_x: int, mouth_open: bool, looking_down: bool) -> void:
	var cy: float = 11.2 + float(y)
	var cyi: int = roundi(cy)
	_r(img, cxi - 5, cyi - 1, 1, 3, SKIN[2])
	_r(img, cxi + 5, cyi - 1, 1, 3, SKIN[1])
	_ball(img, float(cxi), cy, 4.8, 5.5, SKIN, 1.05, 0.30)
	# Pelo corto pulcro
	for row: int in range(cyi - 6, cyi - 1):
		var dy: float = float(row) - cy
		for dx: int in range(-5, 6):
			var d: float = (float(dx) / 4.9) * (float(dx) / 4.9) + (dy / 5.6) * (dy / 5.6)
			if d <= 1.0 and (row <= cyi - 4 or absi(dx) >= 4):
				_p(img, cxi + dx, row, _tone(HAIR, 0.55 - float(dx) * 0.08 - dy * 0.06, cxi + dx, row, 0.35))
	_r(img, cxi - 2, cyi - 3, 4, 1, SKIN[4])

	# Ojos tranquilos y legibles
	var ey: int = cyi + (1 if looking_down else 0)
	var lx: int = clampi(look_x, -1, 1)
	for side: int in [-1, 1]:
		var ex: int = cxi + (-3 if side < 0 else 1)
		_r(img, ex, ey - 2, 2, 1, HAIR[0])
		if blink:
			_r(img, ex, ey, 2, 1, SKIN[0])
		else:
			_p(img, ex + (0 if lx >= 0 else 1), ey, EYE_WHITE)
			_p(img, ex + (1 if lx >= 0 else 0), ey, INK)
	# Nariz y boca serena
	_p(img, cxi, cyi + 1, SKIN[4])
	_p(img, cxi, cyi + 2, SKIN[1])
	if mouth_open:
		_r(img, cxi - 1, cyi + 3, 3, 2, LIP_DARK)
		_p(img, cxi, cyi + 3, EYE_WHITE)
	else:
		_r(img, cxi - 1, cyi + 3, 3, 1, LIP_DARK)
		_p(img, cxi, cyi + 4, LIP_LIGHT)


static func _draw_arms(img: Image, cxi: int, y: int, talk_hand: int, watch_check: float, wave: float, wave_sway: int) -> void:
	var sh_y: int = 19 + y
	# Brazo izquierdo: mano descansando cerca del bolsillo con reloj de pulsera (o mirando la hora)
	var l_elbow_x: int = cxi - 8
	var l_elbow_y: int = sh_y + 6 - roundi(watch_check * 1.0)
	var l_hand_x: int = cxi - 6 + roundi(watch_check * 4.0)
	var l_hand_y: int = sh_y + 11 - roundi(watch_check * 6.0)
	_r(img, cxi - 9, sh_y, 3, 4, POLO[3])
	_r(img, cxi - 9, sh_y + 3, 3, 1, POLO[1])
	_l(img, cxi - 8, sh_y + 4, l_elbow_x, l_elbow_y, SKIN[3])
	_l(img, cxi - 7, sh_y + 4, l_elbow_x + 1, l_elbow_y, SKIN[2])
	_l(img, l_elbow_x, l_elbow_y, l_hand_x, l_hand_y, SKIN[3])
	_l(img, l_elbow_x + 1, l_elbow_y, l_hand_x + 1, l_hand_y, SKIN[2])
	var wx: int = roundi(lerpf(float(l_elbow_x), float(l_hand_x), 0.68))
	var wy: int = roundi(lerpf(float(l_elbow_y), float(l_hand_y), 0.68))
	_r(img, wx, wy, 2, 1, SILVER[2])
	_p(img, wx, wy, SILVER[3])
	_r(img, l_hand_x, l_hand_y, 2, 2, SKIN[3])

	# Brazo derecho: relajado, gesticulando con naturalidad o saludando
	_r(img, cxi + 6, sh_y, 3, 4, POLO[2])
	_r(img, cxi + 6, sh_y + 3, 3, 1, POLO[0])
	if wave > 0.05:
		var r_elbow_x: int = cxi + 9
		var r_elbow_y: int = sh_y + 5 - roundi(wave * 3.0)
		var r_hand_x: int = cxi + 11 + roundi(wave * 2.0) + wave_sway
		var r_hand_y: int = sh_y + 10 - roundi(wave * 15.0)
		_l(img, cxi + 7, sh_y + 4, r_elbow_x, r_elbow_y, SKIN[2])
		_l(img, cxi + 8, sh_y + 4, r_elbow_x + 1, r_elbow_y, SKIN[1])
		_l(img, r_elbow_x, r_elbow_y, r_hand_x, r_hand_y, SKIN[3])
		_l(img, r_elbow_x + 1, r_elbow_y, r_hand_x + 1, r_hand_y, SKIN[2])
		_r(img, r_hand_x - 1, r_hand_y - 2, 3, 3, SKIN[3])
		_p(img, r_hand_x, r_hand_y - 2, SKIN[4])
	else:
		var lift: int = talk_hand * 2
		var r_elbow_x: int = cxi + 8
		var r_elbow_y: int = sh_y + 6 - mini(2, lift / 2)
		var r_hand_x: int = cxi + 7 + (3 if talk_hand >= 2 else (1 if talk_hand == 1 else 0))
		var r_hand_y: int = sh_y + 11 - lift
		_l(img, cxi + 7, sh_y + 4, r_elbow_x, r_elbow_y, SKIN[2])
		_l(img, cxi + 8, sh_y + 4, r_elbow_x + 1, r_elbow_y, SKIN[1])
		_l(img, r_elbow_x, r_elbow_y, r_hand_x, r_hand_y, SKIN[2])
		_l(img, r_elbow_x + 1, r_elbow_y, r_hand_x + 1, r_hand_y, SKIN[1])
		_r(img, r_hand_x, r_hand_y, 2, 2, SKIN[3 if talk_hand >= 2 else 2])
		if talk_hand >= 2:
			_p(img, r_hand_x + 2, r_hand_y, SKIN[3])


# --- Retrato 72×72 (24 fotogramas) -------------------------------------------

static func build_portrait(f: int, talking: bool) -> Image:
	var fr: int = posmod(f, PORTRAIT_FRAMES)
	var img: Image = _img(PORTRAIT_SIZE, PORTRAIT_SIZE)
	var ph: float = TAU * float(fr) / float(PORTRAIT_FRAMES)
	var b: int = int(round(0.5 - 0.5 * cos(ph)))
	if talking:
		b = [0, 1, 1, 0, 1, 0][fr % 6]

	# Fondo tranquilo del Bastión al anochecer con una farola cálida a la izquierda
	var glow: float = 52.0 + 1.8 * sin(ph * 2.0)
	_portrait_backdrop(img, Vector2(10.0, 16.0), glow, BACKDROP)
	# Murete de piedra discreto al fondo
	_r(img, 0, 46, 72, 26, Color("#171c28"))
	_r(img, 0, 46, 72, 2, Color("#2a3244"))
	for bx: int in range(6, 72, 16):
		_r(img, bx, 48, 1, 11, Color("#10131c"))
		_r(img, bx + 8, 59, 1, 13, Color("#10131c"))
	_r(img, 0, 58, 72, 1, Color("#10131c"))
	# Farola corriente del Bastión
	_r(img, 9, 18, 2, 30, Color("#242936"))
	_r(img, 7, 10, 6, 8, Color("#3a3228"))
	_r(img, 8, 11, 4, 6, Color("#f0c66c"))
	_r(img, 9, 12, 2, 4, Color("#fff3c4"))
	_r(img, 6, 9, 8, 1, Color("#574c3c"))

	# Hombros naturales con pendiente suave (polo liso terracota)
	_ball(img, 36.0, float(77 + b), 36.0, 23.0, POLO, 0.92, 0.32)
	# Tapeta del polo y dos botones pequeños
	_r(img, 33, 57 + b, 6, 15, POLO[1])
	_r(img, 34, 57 + b, 4, 15, POLO[2])
	_r(img, 35, 61 + b, 2, 2, CREAM)
	_r(img, 35, 66 + b, 2, 2, CREAM)

	# Cuello proporcionado con sombra limpia bajo la mandíbula
	_r(img, 30, 46 + b, 12, 12, SKIN[1])
	_ball(img, 36.0, float(53 + b), 6.2, 6.0, SKIN, 0.90, 0.25)
	_r(img, 30, 47 + b, 12, 3, SKIN[0])

	# Solapas limpias del cuello del polo abrazando el cuello
	for row: int in range(7):
		var span: int = 8 - row
		_r(img, 26 + row / 2, 54 + b + row, span, 1, POLO[3 if row < 4 else 2])
		_r(img, 46 - span - row / 2, 54 + b + row, span, 1, POLO[2 if row < 4 else 1])
	_l(img, 26, 54 + b, 33, 60 + b, POLO[4])
	_l(img, 45, 54 + b, 39, 60 + b, POLO[3])

	# Orejas
	_ball(img, 21.5, float(34 + b), 2.8, 4.6, SKIN, 0.96, 0.25)
	_p(img, 21, 34 + b, SKIN[0])
	_ball(img, 50.5, float(34 + b), 2.8, 4.6, SKIN, 0.72, 0.25)
	_p(img, 51, 34 + b, SKIN[0])

	# Cabeza y mandíbula limpias, con sombreado suave sin manchas bajo los ojos
	_ball(img, 36.0, float(31 + b), 13.8, 16.2, SKIN, 1.04, 0.28)
	_ball(img, 36.0, float(40 + b), 10.2, 9.2, SKIN, 1.02, 0.22)

	# Pelo corto pulcro con entrada natural y ligero degradado en sienes
	for y: int in range(13 + b, 31 + b):
		var dy: float = (float(y) - float(30 + b)) / 16.5
		for x: int in range(21, 52):
			var dx: float = (float(x) - 36.0) / 14.2
			var d: float = dx * dx + dy * dy
			if d > 1.02:
				continue
			var crown: bool = y <= 22 + b + int(1.8 * absf(dx))
			var temple: bool = y <= 30 + b and absf(dx) >= 0.82
			if crown or temple:
				var light: float = 0.58 - dx * 0.24 - dy * 0.20
				_p(img, x, y, _tone(HAIR, light, x, y, 0.35))
	_r(img, 24, 22 + b, 24, 1, SKIN[1])

	# Cejas y ojos tranquilos y expresivos
	var blink: bool = fr in [8, 9, 20]
	var look: int = 0
	if not talking:
		look = 1 if fr in [4, 5, 6, 7] else (-1 if fr in [14, 15, 16] else 0)
	for side: int in [0, 1]:
		var ex: int = 26 if side == 0 else 40
		var ey: int = 32 + b
		_r(img, ex, ey - 4, 6, 2, HAIR[0])
		_r(img, ex + 1, ey - 4, 4, 1, HAIR[1])
		if blink:
			_r(img, ex, ey + 1, 6, 1, SKIN[0])
			_r(img, ex + 1, ey, 4, 1, SKIN[1])
			continue
		_r(img, ex, ey - 1, 6, 1, INK)
		_r(img, ex, ey, 6, 3, EYE_WHITE)
		var ix: int = ex + 2 + clampi(look, -1, 1)
		_r(img, ix, ey, 2, 3, Color("#1f110d"))
		_p(img, ix, ey + 1, INK)
		_p(img, ix, ey, Color("#f7f4ee"))
		_r(img, ex + 1, ey + 3, 4, 1, SKIN[1])

	# Nariz proporcionada con brillo cálido en el puente
	_r(img, 35, 33 + b, 2, 5, SKIN[4])
	_r(img, 34, 37 + b, 4, 2, SKIN[3])
	_p(img, 35, 37 + b, SKIN[4])
	_r(img, 33, 38 + b, 1, 1, SKIN[1])
	_r(img, 38, 38 + b, 1, 1, SKIN[1])
	_r(img, 34, 39 + b, 4, 1, SKIN[0])

	# Boca serena y amable (se abre al hablar)
	var open: int = [0, 1, 2, 1, 0, 2][fr % 6] if talking else 0
	_r(img, 31, 43 + b, 10, 1, LIP_MID)
	_r(img, 32, 42 + b, 8, 1, LIP_MID)
	if open > 0:
		_r(img, 32, 43 + b, 8, open + 1, Color("#261012"))
		_r(img, 33, 43 + b, 6, 1, EYE_WHITE)
		_r(img, 32, 44 + b + open, 8, 1, LIP_LIGHT)
	else:
		_r(img, 31, 43 + b, 10, 1, LIP_DARK)
		_p(img, 30, 42 + b, SKIN[1])
		_p(img, 41, 42 + b, SKIN[1])
		_r(img, 33, 44 + b, 6, 1, LIP_LIGHT)

	return img


static func _portrait_backdrop(img: Image, glow: Vector2, radius: float, ramp: Array[Color]) -> void:
	for y: int in range(PORTRAIT_SIZE):
		for x: int in range(PORTRAIT_SIZE):
			var d: float = Vector2(float(x), float(y)).distance_to(glow) / radius
			img.set_pixel(x, y, _tone(ramp, 0.92 * (1.0 - d * 0.85), x, y, 0.85))


# --- Silla plegable + termo (26×28) ------------------------------------------

static func _folding_chair() -> Image:
	var img: Image = _img(26, 28)
	# Patas plegables de aluminio en X con tacos oscuros
	_l(img, 4, 25, 15, 16, SILVER[2])
	_l(img, 16, 25, 5, 16, SILVER[1])
	_p(img, 4, 26, INK)
	_p(img, 16, 26, INK)
	# Montantes traseros del respaldo
	_r(img, 4, 5, 2, 12, SILVER[2])
	_r(img, 15, 5, 2, 12, SILVER[1])
	# Respaldo de lona azul con dos franjas discretas
	_r(img, 6, 5, 9, 8, CHAIR_CANVAS[2])
	_r(img, 6, 5, 9, 2, CHAIR_CANVAS[3])
	_r(img, 6, 9, 9, 1, CHAIR_CANVAS[1])
	_r(img, 6, 12, 9, 1, CHAIR_CANVAS[0])
	# Reposabrazos laterales de plástico gris
	_r(img, 3, 13, 3, 2, SILVER[3])
	_r(img, 15, 13, 3, 2, SILVER[2])
	# Asiento de lona azul en perspectiva 3/4
	_r(img, 4, 15, 13, 4, CHAIR_CANVAS[1])
	_r(img, 5, 15, 11, 2, CHAIR_CANVAS[2])
	_r(img, 6, 15, 9, 1, CHAIR_CANVAS[3])
	_r(img, 4, 18, 13, 1, CHAIR_CANVAS[0])
	# Termo cotidiano en el suelo al lado de la silla
	_r(img, 20, 19, 4, 7, THERMOS[1])
	_r(img, 20, 19, 2, 7, THERMOS[2])
	_r(img, 23, 19, 1, 7, THERMOS[0])
	_r(img, 20, 17, 4, 2, SILVER[2])
	_r(img, 20, 17, 2, 1, SILVER[3])
	return _done(img)
