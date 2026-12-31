class_name FoeRails
extends RefCounted
## Enemigos de Vías Anegadas (drowned_rails): estación humilde e inundada de glorp verdoso,
## faroles, señales ferroviarias, relojes y raíles oxidados. Posturas como en MinionArt.

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"volt_leech_rails": Vector2i(40, 36),
	"coil_drone_rails": Vector2i(36, 34),
	"bone_sentinel_rails": Vector2i(46, 44),
	"void_acolyte_rails": Vector2i(36, 38),
}
const NAMES: Dictionary = {
	"volt_leech_rails": "Sanguijuela de Riel",
	"coil_drone_rails": "Semáforo Errante",
	"bone_sentinel_rails": "Guardabarreras",
	"void_acolyte_rails": "Farolero Anegado",
}
const RAISE: Dictionary = {
	"volt_leech_rails": 1.0,
	"coil_drone_rails": 2.0,
	"bone_sentinel_rails": 1.0,
	"void_acolyte_rails": 2.0,
}
const SHOTS: Dictionary = {
	"proj_rails_sig": Vector2i(12, 12),
	"proj_rails_bell": Vector2i(14, 10),
}
const STYLE: Dictionary = {
	"tone": Color("#6fe8c2"),
	"tell": Color("#f6be48"),
	"charge": Color(0.85, 1.9, 1.65),
	"champion": Color(0.88, 1.0, 0.96),
	"guardian": Color(0.98, 0.94, 0.84),
	"shots": {"proj_void": "proj_rails_sig", "proj_tech": "proj_rails_bell"},
}

static var _steel: Array[Color] = [Color("#252d34"), Color("#4b5862"), Color("#7c8e99"), Color("#bac9d1")]
static var _rust: Array[Color] = [Color("#4a2417"), Color("#824628"), Color("#b86b3d"), Color("#e2a46d")]
static var _coat: Array[Color] = [Color("#152528"), Color("#264348"), Color("#3e696c"), Color("#6c9c98")]
static var _brass: Array[Color] = [Color("#5c3f19"), Color("#9e7228"), Color("#d8a944"), Color("#f8e28c")]
static var _algae: Array[Color] = [Color("#16302a"), Color("#285547"), Color("#468268"), Color("#7eb896")]
static var _sig: Array[Color] = [Color("#1c584a"), Color("#3da68a"), Color("#6fe8c2"), Color("#e4fff5")]
static var _amber: Array[Color] = [Color("#7c3e12"), Color("#cf7e22"), Color("#f6be48"), Color("#fff4bc")]
static var _dial: Array[Color] = [Color("#6e6553"), Color("#aba086"), Color("#ded5bc"), Color("#faf5e6")]
static var _dead_sig: Array[Color] = [Color("#1c2c2a"), Color("#2e4542"), Color("#48645e"), Color("#6a847c")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_rails_sig", "proj_rails_bell":
			return _shot(id)
		"volt_leech_rails":
			return _leech(p)
		"coil_drone_rails":
			return _drone(p)
		"bone_sentinel_rails":
			return _sentinel(p)
		"void_acolyte_rails":
			return _acolyte(p)
	return _leech(p)


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


static func _clamp_px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 1 and y >= 1 and x < img.get_width() - 1 and y < img.get_height() - 1:
		img.set_pixel(x, y, c)


static func _lamp_pal(dead: bool) -> Array[Color]:
	return _dead_sig if dead else _sig


## Sanguijuela de Riel (40x36, línea de agua en y=32). Cuerpo verdoso zunchado con abrazaderas
## oxidadas, collar de manómetro en el cuello y boca de embudo metálico.
static func _leech(p: Dictionary) -> Image:
	var img: Image = B.canvas(40, 36)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var sub: float = _f(p, "sub")
	var flop: float = _f(p, "flop")
	var rise: float = _f(p, "rise")
	var arc: float = _f(p, "arc")
	var lean: float = _f(p, "lean")
	var dead: bool = _f(p, "dying") > 0.0
	var lamp: Array[Color] = _lamp_pal(dead)
	var warn: Array[Color] = _dead_sig if dead else _amber
	var wl: float = 32.0
	var wave: float = sin(t * TAU)

	if sub > 0.5:
		# Sombra verdosa serpenteando bajo el agua y un pequeño farol-periscopio asomando
		for k: int in range(9):
			var v: float = float(k) / 8.0
			var q := Vector2(31.0 - v * 22.0, wl - 3.0 + sin(t * TAU - v * 5.0) * 1.6)
			B.disc(img, q.x, q.y, 3.2 - v * 1.6, 2.0 - v * 0.9, Color(_algae[1], 0.48))
			if k == 2 or k == 5:
				B.rect(img, roundi(q.x), roundi(q.y) - 2, 2, 2, Color(_rust[2], 0.65))
		var px_h: int = roundi(32.0)
		var py_h: int = roundi(wl - 6.0 + wave * 0.8)
		B.rect(img, px_h - 1, py_h, 3, 4, _brass[1])
		B.rect(img, px_h - 2, py_h - 1, 5, 1, _rust[2])
		B.px(img, px_h, py_h + 1, lamp[3] if int(t * 8.0) % 2 == 0 else lamp[2])
		for side: int in [-1, 1]:
			for k: int in range(6 + roundi(move * 4.0)):
				if (k + int(t * 8.0)) % 4 == 0:
					continue
				var y: float = wl - 2.5 + float(side) * (1.0 + float(k) * 0.4)
				_clamp_px(img, roundi(34.0 - float(k) * 2.4), roundi(y), Color("#9be0ca", 0.78 - 0.06 * float(k)))
		return img

	var spine: Array[Vector2] = []
	for k: int in range(12):
		var v: float = float(k) / 11.0
		var up := Vector2(12.5 + lean * 0.4 + v * 9.0 + sin(v * 5.0 + t * TAU) * 1.3 - wind * 2.8 * v, wl - 1.0 - v * (15.5 + wind * 2.6) + hurt * 2.8 * v)
		var fly := Vector2(7.0 + v * 22.0, wl - rise - 6.5 - (v - 0.5) * -arc * 9.5 - sin(v * PI) * 2.6)
		var flat := Vector2(7.0 + lean * 0.6 + v * 21.5, wl - 2.4 - absf(sin(v * 6.0 + t * TAU)) * 1.6)
		var q: Vector2 = up.lerp(fly, clampf(rise / 6.0, 0.0, 1.0)).lerp(flat, flop)
		spine.append(q)

	# Cresta dorsal de eslabones de hierro oxidado
	for k: int in range(2, 10, 2):
		var dir: Vector2 = (spine[k + 1] - spine[k - 1]).normalized()
		var n := Vector2(dir.y, -dir.x)
		var tip: Vector2 = spine[k] + n * (4.2 if k != 6 else 5.0)
		B.line(img, spine[k] + n * 1.5, tip, _rust[2 if k % 4 == 0 else 1], 1)
		_clamp_px(img, roundi(tip.x), roundi(tip.y), _rust[3])

	# Anillos del cuerpo: piel de alga y abrazaderas de acero con farolillos
	for k: int in range(12):
		var v: float = float(k) / 11.0
		var r: float = 2.3 + sin(v * PI * 0.72) * 2.9 + (0.6 if k % 2 == 0 else 0.0)
		var pal: Array[Color] = _steel if k in [3, 6] else _algae
		B.blob(img, spine[k].x, spine[k].y, r, r * (0.76 if flop > 0.5 else 1.0), pal, 0.08)
		if k in [2, 5, 9]:
			var hot: bool = wind + strike > 0.35 or fposmod(t * 2.0 - v, 1.0) < 0.4
			B.rect(img, roundi(spine[k].x) - 1, roundi(spine[k].y) - 1, 2, 2, (warn[2] if wind > 0.5 else lamp[2]) if hot else lamp[1])
			if hot:
				_clamp_px(img, roundi(spine[k].x) - 1, roundi(spine[k].y) - 1, lamp[3])

	# Collarín de latón con manómetro en el cuello (separado del embudo bucal)
	var neck: Vector2 = spine[7]
	B.blob(img, neck.x, neck.y, 3.6, 3.5, _brass, 0.1)
	B.disc(img, neck.x, neck.y, 1.9, 1.9, _dial[2])
	B.px(img, roundi(neck.x), roundi(neck.y) - 1, B.INK)

	# Boca: embudo de válvula de latón con dientes brillantes
	var m: Vector2 = spine[11]
	var face: Vector2 = (spine[11] - spine[9]).normalized()
	if wind > 0.0 or (rise < 1.0 and flop < 0.5):
		face = Vector2(0.92, -0.28 + wind * 0.36).normalized()
	var mouth: Vector2 = m + face * 2.8
	var mr: float = 2.6 + wind * 0.9 + strike * 1.4 + hurt * 0.8
	B.disc(img, mouth.x, mouth.y, mr + 1.1, mr + 0.8, _brass[1])
	B.disc(img, mouth.x, mouth.y, mr + 0.4, mr + 0.2, _brass[3])
	B.disc(img, mouth.x, mouth.y, mr - 0.3, mr - 0.6, Color("#122624"))
	for i: int in range(6):
		var a: float = float(i) * TAU / 6.0 + t * 1.6
		_clamp_px(img, roundi(mouth.x - 0.5 + cos(a) * (mr - 0.5)), roundi(mouth.y - 0.5 + sin(a) * (mr - 0.8)), lamp[3] if i % 2 == 0 else _steel[3])

	# Ojos de señal bajo una pequeña visera oxidada
	for side: int in [-1, 1]:
		var e: Vector2 = m + Vector2(-1.2 + float(side) * 1.6, -3.2)
		if int(p.get("eyes", 0)) == 2:
			_clamp_px(img, roundi(e.x), roundi(e.y), B.INK)
		elif int(p.get("eyes", 0)) == 1:
			_clamp_px(img, roundi(e.x), roundi(e.y), _rust[1])
		else:
			_clamp_px(img, roundi(e.x), roundi(e.y), warn[3] if wind + strike > 0.4 else lamp[3])

	if rise < 1.0 and flop < 0.5:
		img.fill_rect(Rect2i(0, roundi(wl), 40, 4), Color.TRANSPARENT)
	B.outline(img)

	if rise < 1.0 and flop < 0.5 and not dead:
		for i: int in range(18):
			if (i + int(t * 8.0)) % 5 == 0:
				continue
			var a: float = float(i) * TAU / 18.0
			_clamp_px(img, roundi(14.0 + cos(a) * 8.5), roundi(wl + sin(a) * 2.0), Color("#8fd8c2"))
	if rise > 1.0 and not dead:
		# Gotas que escurren durante el salto
		for i: int in range(4):
			var q: Vector2 = spine[2 + i * 2]
			_clamp_px(img, roundi(q.x), roundi(q.y + 3.0 + float((i + int(t * 8.0)) % 3)), lamp[2])
	if wind + strike > 0.3 and not dead:
		for i: int in range(4):
			var q: Vector2 = spine[(i * 3 + int(t * 7.0)) % 12]
			var a: float = float(i) * 1.7 + t * 8.0
			var e: Vector2 = q + Vector2(cos(a), sin(a)) * 5.0
			_clamp_px(img, roundi(e.x), roundi(e.y), warn[3] if i % 2 == 0 else lamp[2])
			_clamp_px(img, roundi(e.x + cos(a + 1.0) * 2.0), roundi(e.y + sin(a + 1.0) * 2.0), lamp[3])
	return img


## Semáforo Errante (36x34). Farol ferroviario con tejadillo, brazos de señal que aletean
## y campana de estación colgando debajo.
static func _drone(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 34)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var lamp: Array[Color] = _lamp_pal(dead)
	var warn: Array[Color] = _dead_sig if dead else _amber
	var cx: float = 18.0 + _f(p, "lean") - wind * 1.1 - strike * 1.3 + move * 0.5
	var cy: float = 16.5 + sin(t * TAU) * 1.1
	var tilt: float = move * 1.4 + wind * 0.6 - strike * 1.4 - hurt * 1.8

	# Campana de latón y cadena colgando debajo con retraso de péndulo
	var swing: float = -move * 2.2 + cos(t * TAU) * 0.9 + strike * 2.4 + hurt * 2.0
	var chain_top := Vector2(cx, cy + 5.5)
	var bell := Vector2(cx + swing * 0.8, cy + 8.5)
	B.line(img, chain_top, bell, _steel[1])
	B.blob(img, bell.x, bell.y + 0.8, 2.7, 2.1, _brass, 0.12)
	B.rect(img, roundi(bell.x) - 3, roundi(bell.y) + 2, 6, 1, _brass[3])
	_clamp_px(img, roundi(bell.x + swing * 0.2), roundi(bell.y) + 3, _steel[3])

	# Brazos de señal ferroviaria a los lados: baten al volar y se levantan en horizontal al cargar
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var flap: float = sin(t * TAU * 2.0 + (0.4 if side > 0 else 0.0)) * (2.6 + move * 1.6) * (1.0 - wind)
		var root := Vector2(cx + fs * 5.0, cy - 2.0 + fs * -tilt * 0.3)
		var tip := root + Vector2(fs * (7.2 - wind * 0.4), -1.5 + flap - wind * 3.2 + strike * 2.2 + hurt * 1.8)
		tip.x = clampf(tip.x, 3.0, 32.5)
		tip.y = clampf(tip.y, 3.0, 29.5)
		B.line(img, root, tip, _rust[1 if side > 0 else 2], 3)
		B.line(img, root + Vector2(0.0, -1.0), tip + Vector2(0.0, -1.0), _rust[3 if side < 0 else 2], 1)
		var stripe: Vector2 = root.lerp(tip, 0.62)
		B.rect(img, roundi(stripe.x) - 1, roundi(stripe.y) - 1, 2, 3, _dial[3])
		B.disc(img, root.x, root.y, 1.5, 1.5, _brass[2])

	# Caja del farol: jaula vertical de hierro y tejadillo de estación
	var x0: int = roundi(cx) - 5
	var y0: int = roundi(cy) - 6
	B.rect(img, x0, y0, 10, 12, _steel[1])
	B.rect(img, x0, y0, 2, 12, _steel[2])
	B.rect(img, x0 + 8, y0, 2, 12, _steel[0])
	B.rect(img, x0, y0 + 10, 10, 2, _brass[1])
	B.rect(img, x0 + 1, y0 + 10, 8, 1, _brass[2])

	# Tejadillo a dos aguas con chimenea-anilla arriba
	var rx: int = roundi(cx + tilt * 0.3)
	B.rect(img, rx - 7, y0 - 1, 14, 2, _coat[2])
	B.rect(img, rx - 5, y0 - 3, 10, 2, _coat[1])
	B.rect(img, rx - 3, y0 - 4, 6, 1, _coat[3])
	B.rect(img, rx - 1, y0 - 6, 3, 2, _brass[2])
	B.px(img, rx, y0 - 7, _brass[3])
	# Algas húmedas en la esquina del techo
	B.rect(img, rx - 6, y0 + 1, 2, 2, _algae[2])
	B.px(img, rx - 6, y0 + 3, _algae[1])

	# Doble lente de señal: verde arriba (ojo), ámbar abajo (aviso)
	var lx: float = cx + 0.8 + tilt * 0.4
	var ly1: float = cy - 2.2
	var ly2: float = cy + 2.5
	B.disc(img, lx, ly1, 3.2, 2.8, _brass[0])
	B.disc(img, lx, ly1, 2.3, 2.1, lamp[1] if not dead else _dead_sig[0])
	match eyes:
		1:
			B.rect(img, roundi(lx) - 2, roundi(ly1) - 2, 5, 4, _steel[1])
			B.rect(img, roundi(lx) - 2, roundi(ly1) + 1, 5, 1, _steel[0])
		2:
			B.line(img, Vector2(lx - 2.0, ly1 - 1.5), Vector2(lx + 1.5, ly1 + 1.5), warn[2] if not dead else _rust[2])
			B.line(img, Vector2(lx - 2.0, ly1 + 1.5), Vector2(lx + 1.5, ly1 - 1.5), warn[2] if not dead else _rust[2])
		_:
			B.disc(img, lx + 0.4, ly1, 1.5 + wind * 0.5, 1.4 + wind * 0.5, lamp[2])
			B.px(img, roundi(lx), roundi(ly1) - 1, lamp[3])
			if wind > 0.0:
				B.rect(img, roundi(lx) - 3, roundi(ly1) - 3, 6, 1, _steel[3]) # visera baja
	# Lente inferior de aviso
	B.disc(img, lx, ly2, 2.1, 1.9, _brass[0])
	var aw: bool = wind + strike > 0.25 or fposmod(t * 2.0, 1.0) < 0.25
	B.disc(img, lx, ly2, 1.4, 1.3, warn[3] if wind + strike > 0.5 else (warn[2] if aw else warn[0]))
	B.outline(img)

	if dead:
		return img
	# Destellos de gas húmedo y descarga del semáforo
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 11.0, cy - 5.0)
			var mid := Vector2(cx + float(side) * 5.0, cy - 9.0 + fposmod(t * 17.0, 2.5))
			B.line(img, from, mid, lamp[2])
			B.line(img, mid, Vector2(lx, ly1 - 2.0), warn[3])
	elif strike > 0.1:
		var m := Vector2(cx + 6.5, cy)
		var r: float = 1.5 + strike * 4.0
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.75, 0.65), Vector2(0.75, -0.65), Vector2(0.2, 0.9), Vector2(0.2, -0.9)]:
			var end: Vector2 = m + d * r
			if end.x < 34.5 and end.y > 1.5 and end.y < 32.5:
				B.line(img, m, end, lamp[2] if d.y == 0.0 else warn[2])
		B.disc(img, m.x, m.y, 1.2 + strike * 0.8, 1.2 + strike * 0.8, lamp[3])
	else:
		var a: float = t * TAU
		_clamp_px(img, roundi(cx + cos(a) * 11.0), roundi(cy - 1.0 + sin(a) * 7.0), lamp[2])
		_clamp_px(img, roundi(cx - cos(a) * 10.0), roundi(cy + 1.0 - sin(a) * 6.0), warn[2])
	return img


## Guardabarreras (46x44, suelo en y=42). Autómata ferroviario con gabán empapado, gorra de
## revisor, palanca-mazo de cambios y escudo de reloj de estación con franjas de paso a nivel.
static func _sentinel(p: Dictionary) -> Image:
	var img: Image = B.canvas(46, 44)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var open: float = _f(p, "open")
	var block: float = _f(p, "block")
	var dead: bool = _f(p, "dying") > 0.0
	var guard: float = _f(p, "guard", 1.0) * (1.0 - open)
	var lamp: Array[Color] = _lamp_pal(dead)
	var warn: Array[Color] = _dead_sig if dead else _amber
	var g: float = 41.0
	var step: float = sin(t * TAU)
	var cx: float = 20.5 + _f(p, "lean") - wind * 2.0 + strike * 3.5 - open * 1.0 + step * 0.6 * move
	var dy: float = absf(cos(t * TAU)) * -1.0 * move + wind * 1.0 + strike * 2.0 + open * 3.0 + sin(t * TAU) * 0.5 * (1.0 - move) + hurt

	# Botas de agua y perneras de acero oxidado
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
		var foot := Vector2(20.5 + fs * (4.2 + strike * 1.8 + open) + cos(ph * TAU) * 2.0 * move, g - 1.5 - up)
		var hip := Vector2(cx + fs * 2.8, 29.0 + dy)
		var knee: Vector2 = (hip + foot) * 0.5 + Vector2(1.4 + open, 0.0)
		B.line(img, hip, knee, _steel[1], 3)
		B.line(img, knee, foot, _steel[0 if side > 0 else 1], 3)
		B.px(img, roundi(knee.x), roundi(knee.y), _rust[2])
		B.rect(img, roundi(foot.x) - 2, roundi(foot.y) - 1, 5, 2, _coat[0])
		B.rect(img, roundi(foot.x) - 2, roundi(foot.y) - 1, 4, 1, _rust[2])

	# Palanca-mazo de aguja ferroviaria (contrapeso de hierro y señal)
	var sr := Vector2(cx - 5.5, 19.0 + dy)
	var hand: Vector2 = sr + Vector2(-2.0, 8.0 + cos(t * TAU) * 0.8).lerp(Vector2(-3.0, -7.5), wind).lerp(Vector2(13.5, 9.0), strike).lerp(Vector2(4.0, 12.0), open)
	var ang: float = lerpf(lerpf(lerpf(1.9, -1.85, wind), 0.72, strike), 1.12, open)
	hand += Vector2(-1.5, -3.0) * hurt
	var head: Vector2 = hand + Vector2(cos(ang), sin(ang)) * 8.5
	head.x = clampf(head.x, 6.5, 39.5)
	head.y = clampf(head.y, 6.5, g - 4.5)
	B.line(img, hand, head, _steel[0], 2)
	B.line(img, hand, head, _steel[2], 1)
	B.disc(img, head.x, head.y, 4.2, 4.0, _rust[0])
	B.blob(img, head.x, head.y, 3.5, 3.4, _rust, 0.1)
	B.rect(img, roundi(head.x) - 2, roundi(head.y) - 1, 5, 2, _dial[3])
	B.line(img, sr, hand, _coat[1], 3)
	B.rect(img, roundi(hand.x) - 1, roundi(hand.y) - 1, 3, 3, _steel[2])

	# Gabán empapado abierto al frente, dejando ver el pecho-farol
	B.blob(img, cx, 25.5 + dy, 6.8, 6.2, _coat)
	B.rect(img, roundi(cx) - 6, roundi(28.0 + dy), 12, 3, _coat[0])
	B.rect(img, roundi(cx) - 5, roundi(27.0 + dy), 10, 1, _brass[1])
	# Costillas-reja de farol en el pecho
	B.rect(img, roundi(cx) - 3, roundi(19.0 + dy), 7, 7, Color("#0c1c1c"))
	B.disc(img, cx + 0.5, 22.5 + dy, 2.3 + open * 1.1, 2.5 + open * 0.9, lamp[2])
	if open > 0.5 or wind > 0.5 or fposmod(t * 2.0, 1.0) < 0.35:
		B.disc(img, cx + 0.5, 22.5 + dy, 1.5, 1.6, lamp[3])
	for gx: int in [-2, 0, 2]:
		B.rect(img, roundi(cx) + gx, roundi(19.0 + dy), 1, 7, _steel[1])
	# Hombreras con musgo y charretera de latón
	B.rect(img, roundi(cx) - 7, roundi(16.5 + dy), 14, 3, _coat[2])
	B.rect(img, roundi(cx) - 7, roundi(16.5 + dy), 4, 2, _brass[2])
	B.rect(img, roundi(cx) + 3, roundi(16.5 + dy), 4, 2, _brass[1])
	B.px(img, roundi(cx) - 6, roundi(18.5 + dy), _algae[2])

	# Cabeza: farol bajo gorra de plato de estación
	var hd := Vector2(cx + 1.0 - hurt * 1.5 + open * 2.0, 11.2 + dy + open * 1.4 - strike)
	B.blob(img, hd.x, hd.y + 0.5, 4.4, 4.2, _steel, 0.08)
	# Visor de los ojos
	B.rect(img, roundi(hd.x) - 3, roundi(hd.y) - 1, 7, 3, Color("#0d1a1c"))
	if int(p.get("eyes", 0)) == 2:
		B.line(img, hd + Vector2(-2.0, -1.0), hd + Vector2(0.0, 1.0), warn[2])
		B.line(img, hd + Vector2(2.0, 1.0), hd + Vector2(4.0, -1.0), warn[2])
	elif int(p.get("eyes", 0)) == 1:
		B.rect(img, roundi(hd.x) - 2, roundi(hd.y), 5, 1, lamp[0])
	else:
		for ex: int in [-2, 2]:
			B.rect(img, roundi(hd.x) + ex, roundi(hd.y) - 1, 2, 2, warn[3] if wind + strike > 0.45 else lamp[3])
	# Gorra de revisor con visera y chapa de latón
	B.blob(img, hd.x - 0.5, hd.y - 3.6, 5.8, 2.4, _coat, 0.15)
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 2, 10, 2, _coat[0])
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 3, 9, 1, _brass[2])
	B.rect(img, roundi(hd.x), roundi(hd.y) - 5, 2, 2, _brass[3])

	# Escudo: señal de paso a nivel con esfera de reloj incrustada (la aguja gira con t)
	var sh: Vector2 = Vector2(cx + 9.0, 23.5 + dy) + Vector2(-8.5, 4.5) * wind * 0.6 + Vector2(-12.0, 5.5) * strike + Vector2(-9.5, 10.5) * open
	sh += Vector2(-2.0, 0.0) * block * 1.4
	sh.y = minf(sh.y, g - 9.0)
	var w: int = roundi(lerpf(4.0, 6.5, guard))
	var sx: int = roundi(sh.x)
	var sy: int = roundi(sh.y)
	B.line(img, Vector2(cx + 5.0, 18.5 + dy), sh, _coat[2], 3)
	B.rect(img, sx - w - 1, sy - 9, w * 2 + 2, 18, _rust[0])
	B.rect(img, sx - w, sy - 8, w * 2, 16, _steel[1] if block < 0.5 else Color.WHITE)
	B.rect(img, sx - w, sy - 8, w * 2, 2, _rust[2])
	B.rect(img, sx - w, sy + 6, w * 2, 2, _rust[2])
	# Franjas de aviso amarillas en el borde del escudo
	for sy_off: int in [-6, 5]:
		for k: int in range(0, w * 2 - 1, 3):
			B.rect(img, sx - w + k, sy + sy_off, 2, 1, warn[2])
	# Esfera de reloj de estación en el centro
	var cr: float = maxf(2.6, float(w) - 1.4)
	B.disc(img, sh.x, sh.y, cr + 1.0, 5.8, _brass[1])
	B.disc(img, sh.x, sh.y, cr, 4.8, _dial[2] if block < 0.5 else Color.WHITE)
	var tick_a: float = -PI * 0.5 + floorf(t * 8.0) * TAU / 8.0
	B.line(img, sh, sh + Vector2(cos(tick_a) * 2.4, sin(tick_a) * 3.4), B.INK)
	B.line(img, sh, sh + Vector2(2.0, 0.8), B.INK)
	B.outline(img)

	if strike > 0.6 and not dead:
		for i: int in range(8):
			var a: float = lerpf(-1.8, 0.55, float(i) / 7.0)
			var ax: int = roundi(cx + 2.0 + cos(a) * 16.0)
			var ay: int = roundi(21.0 + dy + sin(a) * 15.0)
			_clamp_px(img, ax, ay, lamp[3] if i % 2 == 0 else warn[3])
			if i > 3:
				_clamp_px(img, ax + 1, ay, warn[2])
	if block > 0.4:
		for d: Vector2 in [Vector2(1.0, -0.55), Vector2(1.2, 0.1), Vector2(0.9, 0.65)]:
			var p0: Vector2 = sh + d * 6.5
			var p1: Vector2 = sh + d * 9.5
			if p1.x < 44.5 and p1.y > 1.5 and p1.y < 42.5:
				B.line(img, p0, p1, warn[3])
	if open > 0.5 and not dead:
		for i: int in range(3):
			var a: float = t * TAU + float(i) * TAU / 3.0
			_clamp_px(img, roundi(hd.x + cos(a) * 7.0), roundi(hd.y - 7.0 + sin(a) * 2.0), warn[3])
	return img


## Farolero Anegado (36x38, base en y=35). Impermeable goteando agua verdosa, sombrero
## suroeste ancho y gancho de latón con farol oscilante.
static func _acolyte(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 38)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var lamp: Array[Color] = _lamp_pal(dead)
	var warn: Array[Color] = _dead_sig if dead else _amber
	var wave: float = sin(t * TAU)
	var bob: float = wave * 0.9 - strike * 1.4 + wind * 0.8
	var lean: float = _f(p, "lean") + move * 1.4 - wind * 1.0 + strike * 1.8
	var cx: float = 15.0
	var sway: float = -move * 2.4 + cos(t * TAU) * 1.0 + hurt * 2.4 - strike * 2.2
	var g: float = 33.5 + bob
	var top := Vector2(cx, g - 15.0)
	var sh := Vector2(cx + lean, g - 13.4)

	# Reloj de bolsillo orbitando en reposo
	var orb_a: float = t * TAU + 0.5
	var orb := Vector2(cx + cos(orb_a) * 11.5, g - 13.5 + sin(orb_a) * 3.4)
	var calm: bool = wind + strike + hurt <= 0.0 and not dead
	if calm and sin(orb_a) < 0.0:
		_pocket_watch(img, orb)

	# Impermeable ancho con bajo empapado en algas y agua verdosa
	for i: int in range(15):
		var v: float = float(i) / 14.0
		var y: int = roundi(top.y + float(i))
		var mid: float = cx + lean * (1.0 - v) + sway * v * v
		var half: float = 3.8 + v * 3.6 + wind * 0.5 * v
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var rag: float = sin(float(x) * 1.6 + t * TAU * 2.0) * 1.1
			if float(i) > 13.0 + rag:
				continue
			var c: Color = _coat[1]
			var fold: int = posmod(roundi(float(x) - mid), 4)
			if x >= x1 - 1 or (fold == 3 and v > 0.3):
				c = _coat[0]
			elif x <= x0 + 1 or (fold == 1 and v > 0.35 and x < mid):
				c = _coat[2]
			if float(i) > 11.5 + rag:
				c = _algae[2 if x % 2 == 0 else 1]
			_clamp_px(img, x, y, c)
		if i > 2 and i < 12 and i % 3 == 0:
			_clamp_px(img, roundi(mid + 0.8), y, _brass[2])

	# Brazos y gancho de farolero en la mano derecha
	var hl: Vector2 = (sh + Vector2(-3.2, 6.2 + wave * 0.5)).lerp(sh + Vector2(-2.0, 0.5), wind).lerp(sh + Vector2(3.5, 2.0), strike) + Vector2(-2.5, -3.5) * hurt
	var hr: Vector2 = (sh + Vector2(5.2, 5.5 - wave * 0.5)).lerp(sh + Vector2(6.5, -2.0), wind).lerp(sh + Vector2(8.5, 1.0), strike) + Vector2(2.5, -3.5) * hurt
	# Gancho y farol
	var tilt: float = 0.14 - wind * 0.18 + strike * 0.34 + hurt * 0.25
	var up := Vector2(sin(tilt), -cos(tilt))
	var staff_top: Vector2 = hr + up * 11.0
	var staff_bot: Vector2 = hr - up * 9.0
	staff_bot.y = minf(staff_bot.y, g - 1.0)
	staff_top.y = maxf(staff_top.y, 4.5)
	staff_top.x = minf(staff_top.x, 26.5)
	B.line(img, staff_bot, staff_top, _brass[1], 2)
	B.line(img, staff_bot, staff_top, _brass[2], 1)
	var crook: Vector2 = staff_top + Vector2(3.2, 0.5)
	B.line(img, staff_top, crook, _brass[2], 1)
	var lpos: Vector2 = crook + Vector2(cos(t * TAU) * 0.7 - move * 0.8 + strike * 1.2, 4.5)
	lpos.x = clampf(lpos.x, 6.0, 29.0)
	lpos.y = clampf(lpos.y, 8.0, 28.0)
	B.line(img, crook, lpos + Vector2(0.0, -2.0), _steel[2])
	var lx: int = roundi(lpos.x)
	var ly: int = roundi(lpos.y)
	B.rect(img, lx - 2, ly - 2, 5, 6, _brass[1])
	B.rect(img, lx - 3, ly - 2, 7, 1, _rust[2])
	B.rect(img, lx - 1, ly - 1, 3, 4, lamp[2] if wind < 0.5 else warn[2])
	if not dead:
		B.rect(img, lx, ly, 1, 2, lamp[3] if wind < 0.5 else warn[3])

	for a: Array in [[sh + Vector2(-3.0, 0.5), hl, 0], [sh + Vector2(3.5, 0.5), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _coat[int(a[2]) + 1], 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _coat[int(a[2])])
		B.rect(img, roundi(to.x), roundi(to.y) - 1, 2, 2, _brass[2])

	# Esclavina impermeable en los hombros
	B.blob(img, sh.x, sh.y + 0.2, 5.8, 2.7, _coat, 0.1)
	B.line(img, sh + Vector2(-4.0, 1.5), sh + Vector2(4.0, 1.5), _brass[2])

	# Cabeza: sombrero suroeste amarillo-ocre gastado y rostro de sombra con ojos de señal
	var hd := Vector2(sh.x + 0.4 - hurt, sh.y - 4.8 + hurt * 0.8)
	B.blob(img, hd.x, hd.y + 0.5, 4.4, 4.2, _coat)
	B.disc(img, hd.x + 0.8, hd.y + 1.0, 3.0, 2.8, Color("#0c181a"))
	var ex: int = roundi(hd.x) - 1
	var ey: int = roundi(hd.y) + 1
	match eyes:
		1:
			B.rect(img, ex, ey, 4, 1, lamp[0])
		2:
			_clamp_px(img, ex, ey - 1, warn[3])
			_clamp_px(img, ex + 3, ey, warn[3])
		_:
			var hot: Color = warn[3] if wind + strike > 0.5 else lamp[2]
			B.rect(img, ex, ey - 1, 1, 2, hot)
			B.rect(img, ex + 3, ey - 1, 1, 2, hot)
			_clamp_px(img, ex, ey - 1, lamp[3])
			_clamp_px(img, ex + 3, ey - 1, lamp[3])
	# Sombrero impermeable de ala caída hacia atrás
	B.blob(img, hd.x - 0.5, hd.y - 3.0, 5.0, 2.8, _amber, -0.15)
	B.line(img, hd + Vector2(-7.0 + sway * 0.2, -1.0), hd + Vector2(5.5, -2.2), _amber[1], 2)
	B.line(img, hd + Vector2(-6.5 + sway * 0.2, -2.0), hd + Vector2(5.0, -3.0), _amber[2], 1)

	if calm and sin(orb_a) >= 0.0:
		_pocket_watch(img, orb)
	B.outline(img)

	if dead:
		return img
	# Gotas cayendo del bajo del impermeable
	var drop_y: int = roundi(g) - 1 + int(fposmod(t * 2.0, 1.0) * 2.0)
	_clamp_px(img, roundi(cx - 2.0 + sway * 0.6), drop_y, lamp[2])
	if wind > 0.0:
		var r: float = 2.0 + wind * 2.8
		B.disc(img, lpos.x, lpos.y, r, r, Color(lamp[2], 0.85))
		B.disc(img, lpos.x, lpos.y, r * 0.5, r * 0.5, lamp[3])
		for i: int in range(5):
			var a: float = float(i) * TAU / 5.0 + t * 8.0
			_clamp_px(img, roundi(lpos.x + cos(a) * (6.5 - wind * 2.5)), roundi(lpos.y + sin(a) * (6.5 - wind * 2.5)), warn[3])
	elif strike > 0.1:
		var r: float = 2.5 + (1.0 - strike) * 3.8
		for i: int in range(8):
			var a: float = float(i) * TAU / 8.0
			_clamp_px(img, roundi(lpos.x + cos(a) * r), roundi(lpos.y + sin(a) * r), lamp[3] if i % 2 == 0 else warn[2])
	return img


static func _pocket_watch(img: Image, at: Vector2) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	B.rect(img, x - 1, y - 1, 3, 3, _brass[2])
	_clamp_px(img, x, y, _dial[3])
	_clamp_px(img, x, y - 2, _brass[3])


static func _shot(id: String) -> Image:
	var size: Vector2i = SHOTS[id]
	var img: Image = B.canvas(size.x, size.y)
	if id == "proj_rails_sig":
		B.disc(img, 6.0, 6.0, 4.0, 4.0, _brass[1])
		B.disc(img, 6.0, 6.0, 3.0, 3.0, _sig[1])
		B.disc(img, 6.0, 6.0, 2.0, 2.0, _sig[2])
		B.px(img, 5, 5, _sig[3])
	else:
		for i: int in range(6):
			var r: float = maxf(0.8, 2.6 * (1.0 - float(i) / 6.0))
			B.disc(img, 9.0 - float(i), 5.0, r, r, _sig[2] if i > 2 else _amber[2])
		B.disc(img, 9.5, 5.0, 2.6, 2.6, _amber[2])
		B.disc(img, 9.8, 5.0, 1.4, 1.4, _sig[3])
	B.outline(img)
	return img
