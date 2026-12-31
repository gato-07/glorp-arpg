class_name FoeFridge
extends RefCounted
## Enemigos de la Cumbre de los Refrigeradores (ashfrost_pass): frigoríficos viejos, enterrados y
## escarchados; latas, puertas, imanes y tubos de cobre. Sin setas.

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"spore_crawler_fridge": Vector2i(38, 36),
	"coil_drone_fridge": Vector2i(38, 38),
	"void_acolyte_fridge": Vector2i(36, 40),
}
const NAMES: Dictionary = {
	"spore_crawler_fridge": "Neverita Mordedora",
	"coil_drone_fridge": "Compresor Errante",
	"void_acolyte_fridge": "Heladero Enterrado",
}
const RAISE: Dictionary = {
	"spore_crawler_fridge": 1.0,
	"coil_drone_fridge": 4.0,
	"void_acolyte_fridge": 5.0,
}
const SHOTS: Dictionary = {
	"proj_freon": Vector2i(12, 12),
	"proj_can": Vector2i(14, 10),
}
const STYLE: Dictionary = {
	"tone": Color("#7fd4ff"),
	"tell": Color("#c8f4ff"),
	"charge": Color(0.85, 1.65, 2.15),
	"champion": Color(0.92, 1.00, 1.12),
	"guardian": Color(0.94, 0.98, 1.04),
	"shots": {"proj_void": "proj_freon", "proj_tech": "proj_can"},
}

static var _enamel: Array[Color] = [Color("#505c56"), Color("#828c82"), Color("#b2bbb0"), Color("#e4ebe2")]
static var _mint: Array[Color] = [Color("#3b5550"), Color("#628078"), Color("#90aea2"), Color("#c8ded2")]
static var _steel: Array[Color] = [Color("#2c3038"), Color("#565c66"), Color("#8a929e"), Color("#c8d0da")]
static var _rust: Array[Color] = [Color("#522618"), Color("#8a4626"), Color("#be6e3c"), Color("#e6a268")]
static var _copper: Array[Color] = [Color("#5a321e"), Color("#9c5832"), Color("#d2844c"), Color("#f6bc80")]
static var _cold: Array[Color] = [Color("#226490"), Color("#52b2e4"), Color("#96e2ff"), Color("#eefcff")]
static var _dull: Array[Color] = [Color("#2a3844"), Color("#465a6a"), Color("#688092"), Color("#8ea4b4")]
static var _snow: Array[Color] = [Color("#5c7894"), Color("#8ca8c2"), Color("#c2dcf0"), Color("#f2faff")]
static var _can: Array[Color] = [Color("#6a1e22"), Color("#b43638"), Color("#e4645a"), Color("#ffb4a2")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_freon", "proj_can":
			return _shot(id)
		"spore_crawler_fridge":
			return _icebox(p)
		"coil_drone_fridge":
			return _compressor(p)
		"void_acolyte_fridge":
			return _monolith(p)
	return _icebox(p)


static func _f(p: Dictionary, k: String) -> float:
	return float(p.get(k, 0.0))


static func _chill(p: Dictionary) -> Array[Color]:
	return _dull if _f(p, "dying") > 0.0 else _cold


static func _mist(img: Image, at: Vector2, t: float, dir_y: float, c: Color) -> void:
	for k: int in range(3):
		var v: float = fposmod(t + float(k) / 3.0, 1.0)
		var x: int = roundi(at.x + sin(v * TAU + float(k)) * 2.0)
		var y: int = roundi(at.y + v * 5.0 * dir_y)
		if x >= 1 and y >= 1 and x < img.get_width() - 1 and y < img.get_height() - 1 and img.get_pixel(x, y).a < 0.1:
			img.set_pixel(x, y, Color(c, 0.78 - v * 0.5))


## Reptador: neverita portátil escarchada sobre cuatro tubos de cobre; la tapa superior muerde.
static func _icebox(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 36)
	var ice: Array[Color] = _chill(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var hop: float = strike * 2.4 + absf(sin(t * TAU)) * move
	var squash: float = wind * 1.6 + hurt * 0.8 - strike * 1.0 + (cos(t * TAU * 2.0) * 0.4 if move > 0.0 else sin(t * TAU) * 0.35)
	var cx: float = 18.0 + _f(p, "lean") * 0.8 - wind * 1.8 + strike * 3.2
	var g: float = 33.0 - hop

	# Patas de tubo de cobre doblado con ventosa de acero
	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 2.6 * move
			var root := Vector2(cx + float(side) * 5.2, g - 6.0 + squash * 0.3)
			var foot := Vector2(
				cx + float(side) * (6.8 + float(i) * 4.4) + cos(ph * TAU) * 1.6 * move + hurt * float(side) * 1.2,
				minf(32.0, g - 1.0 - float(i) * 1.3 - up + strike * 1.2)
			)
			var knee := Vector2(lerpf(root.x, foot.x, 0.6) + float(side) * 1.2, root.y - 1.8 - up * 0.3 + squash * 0.4)
			B.line(img, root, knee, _copper[1], 2)
			B.line(img, knee, foot, _copper[2 if side < 0 else 1], 2)
			B.px(img, roundi(knee.x), roundi(knee.y), _copper[3])
			B.rect(img, roundi(foot.x) - 1, roundi(foot.y) - 1, 2, 2, _steel[2])

	# Caja inferior de la neverita (esmalte viejo con óxido e imanes)
	var bx: int = roundi(cx) - 9
	var by: int = roundi(g - 13.5 + squash * 0.6)
	var bh: int = maxi(8, roundi(9.0 - squash * 0.35))
	B.rect(img, bx, by, 18, bh, _enamel[1])
	B.rect(img, bx, by, 3, bh, _enamel[2])
	B.rect(img, bx + 14, by, 4, bh, _enamel[0])
	B.rect(img, bx, by + bh - 2, 18, 2, _steel[1])
	# Manchas de óxido y tirador cromado
	B.rect(img, bx + 2, by + bh - 4, 3, 2, _rust[1])
	B.rect(img, bx + 12, by + 3, 3, 2, _rust[1])
	B.rect(img, bx + 15, by + 2, 2, 4, _steel[3])
	# Dos imanes de colores en el costado
	B.rect(img, bx + 2, by + 2, 2, 2, _can[2])
	B.rect(img, bx + 5, by + 4, 2, 2, Color("#f4c842"))

	# Boca congelada entre caja y tapa (se abre mucho al morder)
	var jaw: int = 3 + roundi(strike * 3.6) + (1 if hurt > 0.7 else 0) - roundi(wind * 1.0)
	var my: int = by - jaw
	B.rect(img, bx + 1, my, 16, jaw + 1, Color("#0c1c2c"))
	B.rect(img, bx + 2, my + 1, 14, maxi(1, jaw - 1), ice[0 if wind < 0.5 else 1])
	# Lata roja abollada asomando por dentro cuando abre la boca
	if jaw >= 4:
		B.rect(img, bx + 11, my + jaw - 3, 4, 3, _can[1])
		B.rect(img, bx + 11, my + jaw - 3, 1, 3, _can[2])
		B.rect(img, bx + 11, my + jaw - 3, 4, 1, _steel[3])
	# Dientes de carámbano arriba y abajo
	for tx: int in [3, 6, 9, 12]:
		B.px(img, bx + tx, my + 1, ice[3])
		if jaw >= 4:
			B.px(img, bx + tx + 1, my + jaw - 1, ice[2])

	# Ojos luminosos asomando desde el interior helado
	var ey: int = my + 1
	for ox: int in [5, 11]:
		match eyes:
			1:
				B.rect(img, bx + ox, ey + 1, 3, 1, ice[0])
			2:
				B.px(img, bx + ox, ey, ice[3])
				B.px(img, bx + ox + 1, ey + 1, B.INK)
				B.px(img, bx + ox + 2, ey, ice[3])
			_:
				B.rect(img, bx + ox, ey, 2, 2, ice[3] if wind + strike > 0.4 else ice[2])
				B.px(img, bx + ox, ey, Color.WHITE if not dead else ice[3])

	# Tapa superior abisagrada con tirador horizontal, montículo de nieve y escarcha
	var lid_tilt: int = roundi(strike * -1.8 + hurt * -0.8)
	var ly: int = maxi(5, my - 4)
	for x: int in range(18):
		var dy: int = roundi(float(x) / 17.0 * float(lid_tilt))
		var c: Color = _enamel[2] if x < 4 else (_enamel[1] if x < 14 else _enamel[0])
		B.rect(img, bx + x, ly + dy, 1, 4, c)
		B.px(img, bx + x, ly + dy, _enamel[3] if x < 13 else _enamel[1])
		# Junta de goma helada bajo la tapa
		B.px(img, bx + x, ly + dy + 4, ice[2] if wind > 0.4 else _steel[0])
	# Tirador horizontal cromado en el frente de la tapa
	B.rect(img, bx + 11, ly + 2 + lid_tilt, 5, 1, _steel[3])
	# Bisagra atrás
	B.rect(img, bx - 1, ly + 2, 2, 4, _steel[2])
	# Nieve en lo alto de la tapa
	B.blob(img, float(bx) + 7.5, maxf(3.6, float(ly) - 0.8 + float(lid_tilt) * 0.4), 7.0, 2.0, _snow, 0.2)
	B.px(img, bx + 15, ly + lid_tilt + 4, ice[3])
	B.px(img, bx + 15, ly + lid_tilt + 5, ice[2])

	B.outline(img)
	if dead:
		return img
	if wind + strike > 0.25:
		for i: int in range(5):
			var a: float = float(i) * 1.2 + t * 5.0
			B.px(img, roundi(cx + cos(a) * (10.0 + strike * 3.0)), roundi(float(my) + sin(a) * 5.0), ice[3])
	else:
		_mist(img, Vector2(float(bx) + 15.0, float(my) + 2.0), t, 1.0, ice[2])
	return img


## Dron: compresor escarchado con serpentines de cobre a los lados, ventilador arriba y latas colgando.
static func _compressor(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 38)
	var ice: Array[Color] = _chill(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var cx: float = 18.5 + _f(p, "lean") * 0.75 - wind * 1.4 - strike * 1.8 + move * 0.5
	var cy: float = 20.0 + wave * 1.2
	var tilt: float = move * 1.5 + wind * 0.7 - strike * 1.4 - hurt * 1.8

	# Latas abolladas colgando a distinta altura bajo el compresor
	var swing: float = -move * 2.0 + cos(t * TAU) * 0.8 + strike * 2.2 + hurt * 2.0
	for i: int in [0, 1]:
		var root := Vector2(cx + (-4.0 if i == 0 else 3.5), cy + 6.0)
		var drop: float = 5.4 if i == 0 else 4.0
		var can_at := Vector2(root.x + swing * (0.75 if i == 0 else 0.55), minf(33.5, root.y + drop))
		B.line(img, root, can_at, _steel[1])
		var cx_i: int = roundi(can_at.x) - 1
		var cy_i: int = roundi(can_at.y) - 1
		B.rect(img, cx_i, cy_i, 3, 4, _can[1] if i == 0 else Color("#2f6cb0"))
		B.rect(img, cx_i, cy_i, 1, 4, _can[2] if i == 0 else Color("#5ea2e8"))
		B.rect(img, cx_i, cy_i, 3, 1, _steel[3])

	# Tubo evaporador curvado en lo alto + boquilla escarchada (silueta de compresor, no hélice)
	var pipe_x: int = roundi(cx + tilt * 0.45) - 6
	var pipe_y: int = roundi(cy) - 12
	B.rect(img, pipe_x, pipe_y + 2, 3, 6, _copper[1])
	B.rect(img, pipe_x, pipe_y + 2, 1, 6, _copper[2])
	B.rect(img, pipe_x, pipe_y, 10, 3, _copper[2])
	B.rect(img, pipe_x + 2, pipe_y, 8, 1, _copper[3])
	B.rect(img, pipe_x + 8, pipe_y + 1, 3, 5, _copper[0])
	# Rejilla extractora con aspas girando dentro de su aro arriba a la derecha
	var fan_c := Vector2(cx + 2.5 + tilt * 0.45, cy - 9.0)
	B.disc(img, fan_c.x, fan_c.y, 3.8, 2.2, _steel[0])
	var spin: float = 0.0 if dead else t * TAU * 2.0
	var bspan: float = 3.2 * absf(cos(spin)) + 0.8
	B.line(img, fan_c + Vector2(-bspan, 0.0), fan_c + Vector2(bspan, 0.0), _snow[3])
	B.px(img, roundi(fan_c.x), roundi(fan_c.y), _copper[3])

	# Serpentines de cobre en S helados a ambos lados (silueta industrial asimétrica)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var sx: int = roundi(cx + fs * 8.6) - 2
		var sy: int = roundi(cy - 4.0 + fs * -tilt * 0.5)
		for k: int in range(3):
			var col_c: Array[Color] = ice if (wind > 0.45 and k == 1) else _copper
			var jog: int = 1 if (k == 1) else 0
			B.rect(img, sx + side * jog, sy + k * 3, 4, 2, col_c[2 if side < 0 else 1])
			B.px(img, sx + side * jog + (0 if side < 0 else 3), sy + k * 3, col_c[3])
		B.rect(img, sx + (0 if side < 0 else 3), sy, 1, 8, _copper[0])
		B.px(img, sx + 1, sy + 8, ice[3])
		B.px(img, sx + 1, sy + 9, ice[2])

	# Carcasa de compresor en esmalte menta con nieve encima y rejilla abajo
	var x0: int = roundi(cx) - 7
	var y0: int = roundi(cy) - 6
	for y: int in range(13):
		var cut: int = 2 if (y == 0 or y == 12) else (1 if (y == 1 or y == 11) else 0)
		for x: int in range(cut, 14 - cut):
			var c: Color = _mint[2] if x < 4 else (_mint[1] if x < 10 else _mint[0])
			if y < 2:
				c = _snow[3] if x < 9 else _snow[2]
			B.px(img, x0 + x, y0 + y, c)
	# Mancha de óxido y fleje metálico
	B.rect(img, x0 + 2, y0 + 9, 3, 2, _rust[1])
	B.rect(img, x0 + 1, y0 + 9, 12, 1, _steel[2])
	for vx: int in [4, 7, 10]:
		B.rect(img, x0 + vx, y0 + 10, 2, 2, Color("#0c1a24"))
	# Pequeño imán azul en el chasis
	B.rect(img, x0 + 2, y0 + 4, 2, 2, Color("#3c8ce0"))

	# Ojo-termostato helado al frente
	var lx: float = cx + 1.0 + tilt * 0.45
	var ly: float = cy - 0.5
	B.disc(img, lx, ly, 3.8, 3.6, _steel[0])
	B.disc(img, lx, ly, 2.9, 2.8, Color("#102838").lerp(ice[2], wind * 0.4) if not dead else Color("#1e2a34"))
	var pupil := Vector2(lx + 0.5 + move * 0.4, ly)
	match eyes:
		1:
			B.rect(img, roundi(lx) - 3, roundi(ly) - 2, 6, 4, _steel[1])
			B.rect(img, roundi(lx) - 3, roundi(ly) + 1, 6, 1, _steel[0])
		2:
			B.line(img, pupil + Vector2(-2.0, -2.0), pupil + Vector2(1.0, 1.0), ice[2] if not dead else _can[2])
			B.line(img, pupil + Vector2(-2.0, 1.0), pupil + Vector2(1.0, -2.0), ice[2] if not dead else _can[2])
		_:
			B.disc(img, pupil.x, pupil.y, 1.5 + wind * 0.7, 1.5 + wind * 0.7, ice[2])
			B.rect(img, roundi(pupil.x) - 1, roundi(pupil.y) - 1, 1 + roundi(wind), 1 + roundi(wind), ice[3])
			if wind > 0.0:
				B.line(img, Vector2(lx - 2.8, ly - 3.0), Vector2(lx + 2.5, ly - 1.8), _steel[3])

	B.outline(img)
	if dead:
		return img
	_mist(img, Vector2(cx - 2.0, cy + 7.5), t, 1.0, ice[2])
	_mist(img, Vector2(cx + 3.0, cy + 7.5), t + 0.5, 1.0, ice[3])
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 9.0, cy - 3.0)
			var mid := Vector2(cx + float(side) * 4.5, cy - 6.0 + fposmod(t * 17.0, 2.5))
			B.line(img, from, mid, ice[2])
			B.line(img, mid, Vector2(lx, ly - 2.5), ice[3])
	elif strike > 0.1:
		var m := Vector2(cx + 8.5, cy)
		var r: float = 1.6 + strike * 3.8
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.7, 0.6), Vector2(0.7, -0.6), Vector2(0.2, 1.0), Vector2(0.2, -1.0)]:
			B.line(img, m, m + d * r, ice[2])
		B.disc(img, m.x + 0.5, m.y, 1.2 + strike * 0.9, 1.2 + strike * 0.9, ice[3])
	return img


## Acólito: viejo frigorífico vertical flotante sobre vaho helado, con imanes, puerta entreabierta,
## brazos de tubo de cobre y una lata escarchada orbitando a su alrededor.
static func _monolith(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 40)
	var ice: Array[Color] = _chill(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var bob: float = wave * 0.9 - strike * 1.3 + wind * 0.7
	var lean: float = _f(p, "lean") * 0.75 + move * 1.4 - wind * 1.1 + strike * 1.8
	var cx: float = 17.5
	var g: float = 36.8 + bob
	var sway: float = -move * 2.2 + cos(t * TAU) * 0.9 + hurt * 2.0 - strike * 2.2

	# Lata escarchada orbitando (claramente separada de los brazos)
	var orbit: float = t * TAU + 1.35
	var can_orb := Vector2(cx + cos(orbit) * 12.2, g - 20.5 + sin(orbit) * 3.0)
	var calm: bool = wind + strike + hurt <= 0.0 and not dead
	if calm and sin(orbit) < 0.0:
		_orbit_can(img, can_orb)

	# Falda de vaho helado y carámbanos en la base
	for i: int in range(5):
		var v: float = float(i) / 4.0
		var mid: float = cx + sway * (0.4 + v * 0.6)
		var half: float = lerpf(6.0, 3.6, v)
		var y: int = roundi(g - 5.0 + float(i))
		for x: int in range(roundi(mid - half), roundi(mid + half)):
			if (x + i + roundi(t * 8.0)) % 3 == 0 and i > 2:
				continue
			B.px(img, x, y, ice[1] if i < 2 else ice[2])

	# Cuerpo principal: nevera vertical ligeramente inclinada con puerta inferior y congelador arriba
	var body_h: int = 23
	var top_y: float = g - 27.5
	var w_box: int = 13
	for i: int in range(body_h):
		var v: float = float(i) / float(body_h - 1)
		var sx: int = roundi(cx - float(w_box) * 0.5 + lean * (1.0 - v) + sway * v * 0.35)
		var y: int = roundi(top_y) + i
		B.rect(img, sx, y, w_box, 1, _enamel[1])
		B.rect(img, sx, y, 2, 1, _enamel[2])
		B.rect(img, sx + w_box - 3, y, 3, 1, _enamel[0])
		# Junta de la puerta derecha dejando escapar luz helada
		if i > 1 and i < body_h - 2:
			var hot_seam: bool = wind > 0.4 or strike > 0.3 or (i + roundi(t * 12.0)) % 5 == 0
			B.px(img, sx + w_box - 4, y, ice[3] if hot_seam else ice[2])
		# Separación entre congelador (cabeza) y puerta inferior
		if i == 8:
			B.rect(img, sx, y, w_box, 1, _steel[0])
	# Borde superior brillante y montículo de nieve
	var top_x: int = roundi(cx - float(w_box) * 0.5 + lean)
	var ty: int = roundi(top_y)
	B.rect(img, top_x, ty, w_box, 1, _enamel[3])
	B.blob(img, float(top_x) + 6.0, float(ty) - 1.2, 6.8, 2.4, _snow, 0.2)
	# Carámbanos en la visera del techo
	for ix: int in [1, 5, 10]:
		B.rect(img, top_x + ix, ty + 1, 1, 3 if ix != 5 else 2, ice[3])

	# Óxido, tirador metálico e imanes de colores en la puerta inferior
	var mid_x: int = roundi(cx - float(w_box) * 0.5 + lean * 0.45 + sway * 0.15)
	B.rect(img, mid_x + w_box - 6, ty + 11, 1, 6, _steel[3])
	B.rect(img, mid_x + 2, ty + 17, 3, 2, _rust[1])
	B.rect(img, mid_x + 3, ty + 11, 2, 2, _can[2])
	B.rect(img, mid_x + 6, ty + 13, 2, 2, Color("#f4c842"))
	B.rect(img, mid_x + 2, ty + 14, 2, 1, Color("#3c8ce0"))

	# Congelador superior entreabierto: ojos brillando dentro
	var vx: int = top_x + 2
	var vy: int = ty + 3
	B.rect(img, vx, vy, 8, 4, Color("#0b1a2c"))
	match eyes:
		1:
			B.rect(img, vx + 1, vy + 2, 6, 1, ice[0])
		2:
			B.px(img, vx + 2, vy + 1, ice[3])
			B.px(img, vx + 5, vy + 2, ice[3])
		_:
			var ec: Color = ice[3] if wind + strike > 0.4 else ice[2]
			B.rect(img, vx + 2, vy + 1, 1, 2, ec)
			B.rect(img, vx + 5, vy + 1, 1, 2, ec)
			B.px(img, vx + 2, vy + 1, Color.WHITE if not dead else ice[3])
			B.px(img, vx + 5, vy + 1, Color.WHITE if not dead else ice[3])

	# Brazos de tubos de cobre saliendo de los costados
	var sh := Vector2(cx + lean * 0.65, top_y + 10.0)
	var hl: Vector2 = (sh + Vector2(-8.0, 5.0 + wave * 0.6)).lerp(sh + Vector2(-5.0, -2.0), wind).lerp(sh + Vector2(2.0, 1.0), strike) + Vector2(-2.0, -3.5) * hurt
	var hr: Vector2 = (sh + Vector2(9.0, 4.5 - wave * 0.6)).lerp(sh + Vector2(9.0, -3.0), wind).lerp(sh + Vector2(11.5, 0.5), strike) + Vector2(2.0, -4.0) * hurt
	for a: Array in [[sh + Vector2(-6.0, 0.0), hl, 0], [sh + Vector2(6.0, 0.0), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _copper[int(a[2]) + 1], 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _steel[2])
		B.px(img, roundi(to.x), roundi(to.y), ice[3])

	if calm and sin(orbit) >= 0.0:
		_orbit_can(img, can_orb)
	B.outline(img)

	if dead:
		return img
	if wind > 0.0:
		var o: Vector2 = hr + Vector2(1.0, -4.0)
		B.disc(img, o.x, o.y, 1.2 + wind * 2.1, 1.2 + wind * 2.1, ice[1])
		B.disc(img, o.x, o.y, 0.5 + wind * 1.0, 0.5 + wind * 1.0, ice[3])
		for i: int in range(6):
			var a: float = float(i) * TAU / 6.0 + t * 9.0
			var r: float = 6.5 - wind * 3.0
			B.px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), ice[3])
	elif strike > 0.1:
		var o: Vector2 = hr + Vector2(1.5, 0.0)
		var r: float = 2.0 + (1.0 - strike) * 4.5
		for i: int in range(10):
			var a: float = float(i) * TAU / 10.0
			B.px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), ice[3] if i % 2 == 0 else ice[1])
	return img


static func _orbit_can(img: Image, at: Vector2) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	B.rect(img, x - 1, y - 2, 3, 4, _can[1])
	B.rect(img, x - 1, y - 2, 1, 4, _can[2])
	B.rect(img, x - 1, y - 2, 3, 1, _steel[3])
	B.px(img, x + 1, y + 1, _cold[3])


static func _shot(id: String) -> Image:
	var size: Vector2i = SHOTS[id]
	var img: Image = B.canvas(size.x, size.y)
	if id == "proj_freon":
		B.disc(img, 6.0, 6.0, 4.2, 4.2, _cold[0])
		B.disc(img, 6.0, 6.0, 3.0, 3.0, _cold[2])
		B.disc(img, 5.5, 5.5, 1.8, 1.8, _cold[3])
		for q: Vector2i in [Vector2i(3, 3), Vector2i(8, 3), Vector2i(8, 8), Vector2i(3, 8)]:
			B.px(img, q.x, q.y, _snow[3])
	else:
		# Lata escarchada lanzada en horizontal
		B.rect(img, 4, 3, 7, 4, _can[1])
		B.rect(img, 4, 3, 7, 1, _can[2])
		B.rect(img, 4, 6, 7, 1, _can[0])
		B.rect(img, 4, 3, 1, 4, _steel[3])
		B.rect(img, 10, 3, 1, 4, _steel[2])
		B.px(img, 2, 4, _cold[3])
		B.px(img, 1, 5, _cold[2])
	B.outline(img)
	return img
