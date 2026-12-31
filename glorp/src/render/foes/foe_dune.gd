class_name FoeDune
extends RefCounted
## Habitantes de las Dunas de Vidrio: arenisca, vidrio fundido y cacharros enterrados. Posturas como en
## MinionArt; el escarabajo suma roll (hecho bola) y open (volcado).

const B := preload("res://src/render/pixel_brush.gd")
const K := preload("res://src/render/foes/foe_kit.gd")

const SPRITES: Dictionary = {
	"glass_scarab_dune": Vector2i(42, 34), "spore_crawler_dune": Vector2i(48, 36),
	"coil_drone_dune": Vector2i(38, 42), "bone_sentinel_dune": Vector2i(48, 46),
}
const NAMES: Dictionary = {
	"glass_scarab_dune": "Escarabajo de Vidrio", "spore_crawler_dune": "Ermitaño de Ánfora",
	"coil_drone_dune": "Obelisco Errante", "bone_sentinel_dune": "Coloso de Arenisca",
}
const RAISE: Dictionary = {"spore_crawler_dune": 4.0, "coil_drone_dune": 9.0, "bone_sentinel_dune": 3.0}
const SHOTS: Dictionary = {"proj_shard": Vector2i(14, 9)}
const STYLE: Dictionary = {
	"tone": Color("#4fe0d2"), "tell": Color("#7df2e2"), "charge": Color(0.9, 1.9, 1.8),
	"champion": Color(0.90, 1.00, 1.14), "guardian": Color(1.06, 0.98, 0.90),
	"shots": {"proj_tech": "proj_shard", "proj_void": "proj_shard"},
}

static var _glass: Array[Color] = [Color("#0e5866"), Color("#1f9c9c"), Color("#5be2d4"), Color("#dcfff6")]
static var _sand: Array[Color] = [Color("#7e4356"), Color("#c17a78"), Color("#e8ab92"), Color("#ffdcba")]
static var _stone: Array[Color] = [Color("#6a4d5c"), Color("#a6877f"), Color("#d6bda2"), Color("#f8ead0")]
static var _clay: Array[Color] = [Color("#7a3226"), Color("#b9583a"), Color("#e08852"), Color("#ffc48a")]
static var _crab: Array[Color] = [Color("#8a3f5c"), Color("#d4738a"), Color("#f6a8ac"), Color("#ffe0d4")]
static var _gold: Array[Color] = [Color("#7a4a1c"), Color("#c08a2e"), Color("#f0c452"), Color("#fff2b0")]
static var _flash: Array[Color] = [Color("#5be2d4"), Color("#dcfff6"), Color.WHITE, Color.WHITE]
static var _dull: Array[Color] = [Color("#2c4650"), Color("#49707a"), Color("#6f979c"), Color("#9cbcbc")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_shard":
			return _shard_shot()
		"glass_scarab_dune":
			return _scarab(p)
		"spore_crawler_dune":
			return _hermit(p)
		"coil_drone_dune":
			return _obelisk(p)
	return _statue(p)


static func _shard_shot() -> Image:
	var img: Image = B.canvas(14, 9)
	K.poly(img, PackedVector2Array([Vector2(1, 4.5), Vector2(6, 1), Vector2(13, 4.5), Vector2(6, 8)]), _glass[1])
	K.poly(img, PackedVector2Array([Vector2(1, 4.5), Vector2(6, 1), Vector2(13, 4.5)]), _glass[2])
	B.line(img, Vector2(4, 4), Vector2(11, 4), _glass[3])
	B.outline(img, Color("#0a3f4a"))
	return img


## Caparazón de vidrio con un rayo atrapado dentro. Se hace bola para embestir y acaba patas arriba.
static func _scarab(p: Dictionary) -> Image:
	var img: Image = B.canvas(42, 34)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var glass: Array[Color] = _dull if dead else _glass
	var bolt: Color = _dull[3] if dead else Color("#fff6b0")
	if K.f(p, "open") > 0.5:
		return _scarab_flipped(img, p, glass, bolt)
	var ball: float = maxf(K.f(p, "roll"), maxf(clampf(wind * 1.25 - 0.25, 0.0, 1.0), strike))
	if ball > 0.7:
		# Bola: el dibujo del caparazón gira entero
		var spin: float = t * TAU if K.f(p, "roll") > 0.0 else -wind * 0.9 + strike * 2.0
		var c := Vector2(20.0 - wind * 2.0 + strike * 2.0 + (sin(t * 40.0) if wind > 0.9 else 0.0), 20.5)
		B.blob(img, c.x, c.y, 11.6, 11.4, glass)
		for i: int in range(3):
			var a: float = spin + float(i) * TAU / 3.0
			for k: int in range(9):
				var q: Vector2 = c + Vector2.from_angle(a + float(k) * 0.10) * (2.0 + float(k) * 1.05)
				B.rect(img, roundi(q.x), roundi(q.y), 2, 1, glass[0])
			var foot: Vector2 = c + Vector2.from_angle(a + 0.6) * 9.0
			B.rect(img, roundi(foot.x) - 1, roundi(foot.y) - 1, 3, 3, _sand[2])
			B.px(img, roundi(foot.x), roundi(foot.y), _sand[0])
		for k: int in range(5):
			var a: float = spin * 1.0 + float(k) * 1.25
			B.px(img, roundi(c.x + cos(a) * 4.0), roundi(c.y + sin(a) * 4.0), bolt)
		B.disc(img, c.x - 4.0, c.y - 5.0, 2.4, 1.8, glass[3]) # el brillo no gira
		B.outline(img)
		if K.f(p, "roll") > 0.0 or strike > 0.4:
			for i: int in range(6):
				var v: float = fposmod(t * 2.0 + float(i) * 0.37, 1.0)
				B.rect(img, roundi(c.x - 12.0 - v * 7.0), roundi(31.0 - v * 5.0 - float(i % 3)), 2 if v < 0.5 else 1, 1, _sand[3 if i % 2 == 0 else 2])
		else:
			for i: int in range(4):
				B.px(img, roundi(c.x + cos(float(i) * 1.6 + t * 9.0) * 14.0), roundi(c.y + sin(float(i) * 1.6 + t * 9.0) * 13.0), glass[3])
		return img

	var bob: float = sin(t * TAU * 2.0) * 0.6 * move + sin(t * TAU) * 0.5 * (1.0 - move)
	var cx: float = 18.5 + K.f(p, "lean") - ball * 1.5 - hurt
	var g: float = 32.0
	var body := Vector2(cx, g - 10.0 + bob + ball * 1.5 + hurt)
	# Seis patas en trípode
	for side: int in [1, 0]:
		for i: int in range(3):
			var ph: float = t + (0.5 if (i + side) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			var root := Vector2(body.x - 6.0 + float(i) * 6.0, body.y + 4.0 - float(side))
			var foot := Vector2(body.x - 10.0 + float(i) * 10.0 + cos(ph * TAU) * 2.0 * move + float(side) * 2.0, g - 1.0 - up - float(side) * 2.0)
			foot = foot.lerp(root + Vector2(0.0, 2.0), ball)
			K.leg(img, root, foot, 1.0 + float(side), _sand[0 if side == 1 else 1], _sand[3], 1 if side == 1 else 2)
	# Vientre y cabeza de arenisca con cuerno
	B.blob(img, body.x, body.y + 3.0, 10.0, 4.0, _sand)
	var hd: Vector2 = body + Vector2(12.0 - ball * 6.0, 2.0 + ball * 2.0 + hurt)
	B.blob(img, hd.x, hd.y, 4.6, 4.2, _sand)
	B.line(img, hd + Vector2(2.0, -2.0), hd + Vector2(6.0, -6.0), _sand[2], 2)
	B.line(img, hd + Vector2(6.0, -6.0), hd + Vector2(5.0, -9.0), _sand[3])
	for d: float in [0.0, 2.0]:
		B.line(img, hd + Vector2(3.0, 2.0 + d), hd + Vector2(6.0 - sin(t * TAU) * 0.6, 3.0 + d * 0.4), _sand[0])
	# Cúpula de vidrio con costura, rayo dentro y borde fundido
	B.blob(img, body.x - 1.0, body.y - 1.0, 11.6, 9.0, glass)
	B.rect(img, 0, roundi(body.y) + 4, 42, 1, Color.TRANSPARENT)
	B.blob(img, body.x, body.y + 4.5, 10.0, 2.6, _sand)
	for x: int in range(-11, 11):
		B.px(img, roundi(body.x) + x, roundi(body.y + 3.0 - absf(float(x)) * 0.06), _gold[2 if x < 2 else 1])
	B.line(img, body + Vector2(1.0, -10.0), body + Vector2(4.0, 2.0), glass[0])
	var flick: bool = fposmod(t * 2.0, 1.0) < 0.6 or wind > 0.0
	var a0: Vector2 = body + Vector2(-7.0, -2.0)
	for q: Vector2 in [Vector2(-4.0, -5.0), Vector2(-3.0, -1.0), Vector2(0.0, -4.0)]:
		B.line(img, a0, body + q, bolt if flick else glass[2])
		a0 = body + q
	B.rect(img, roundi(body.x) - 7, roundi(body.y) - 7, 4, 1, glass[3])
	B.rect(img, roundi(body.x) - 8, roundi(body.y) - 6, 2, 1, glass[3])
	K.eyes(img, roundi(hd.x), roundi(hd.y) - 2, 3, int(p.get("eyes", 0)), Color("#7dfff0"), _sand[0], wind > 0.0)
	B.outline(img)
	return img


static func _scarab_flipped(img: Image, p: Dictionary, glass: Array[Color], bolt: Color) -> Image:
	var t: float = K.f(p, "t")
	var dead: bool = K.f(p, "dying") > 0.0
	var cx: float = 20.0 + K.f(p, "lean")
	var rock: float = sin(t * TAU) * 1.2
	# La cúpula abajo, la panza arriba y las patas pataleando
	B.blob(img, cx, 25.0, 12.0, 7.4, glass)
	B.rect(img, 0, 32, 42, 2, Color.TRANSPARENT)
	B.line(img, Vector2(cx - 7.0, 27.0), Vector2(cx - 2.0, 29.0), bolt)
	B.rect(img, roundi(cx) - 9, 25, 3, 1, glass[3])
	B.blob(img, cx + rock * 0.4, 20.5, 10.4, 4.4, _sand)
	for i: int in range(3):
		B.line(img, Vector2(cx - 5.0 + float(i) * 5.0, 18.0), Vector2(cx - 5.0 + float(i) * 5.0, 23.0), _sand[0])
	for i: int in range(6):
		var fs: float = -1.0 if i < 3 else 1.0
		var ph: float = t * TAU * 2.0 + float(i) * 1.9
		var root := Vector2(cx + fs * (2.0 + float(i % 3) * 3.0), 18.0)
		var foot: Vector2 = root + Vector2(fs * (2.0 + float(i % 3) * 1.5) + (0.0 if dead else cos(ph) * 2.4), -8.0 - (0.0 if dead else sin(ph) * 2.0) + float(i % 3))
		B.line(img, root, (root + foot) * 0.5 + Vector2(fs * 2.0, 1.0), _sand[1], 2)
		B.line(img, (root + foot) * 0.5 + Vector2(fs * 2.0, 1.0), foot, _sand[2])
		B.px(img, roundi(foot.x), roundi(foot.y), _sand[3])
	var hd := Vector2(cx + 12.0, 22.0 + rock * 0.5)
	B.blob(img, hd.x, hd.y, 4.4, 4.0, _sand)
	B.line(img, hd + Vector2(2.0, 2.0), hd + Vector2(6.0, 5.0), _sand[2], 2)
	K.eyes(img, roundi(hd.x) - 1, roundi(hd.y) - 1, 3, 2, Color("#7dfff0"), _sand[0], false)
	B.outline(img)
	if not dead:
		K.dizzy(img, Vector2(cx, 5.0), t, _gold[3])
	return img


## Cangrejo ermitaño con un ánfora rota por casa. Pinza grande delante.
static func _hermit(p: Dictionary) -> Image:
	var img: Image = B.canvas(48, 36)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var g: float = 34.0
	var hop: float = strike * 2.0 + absf(sin(t * TAU)) * move
	var cx: float = 21.0 + K.f(p, "lean") - wind * 2.5 + strike * 4.0
	var tilt: float = sin(t * TAU) * (1.4 * move + 0.5) + wind * 2.0 - strike * 3.0 + hurt * 3.0

	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			K.leg(img, Vector2(cx + float(side) * 4.0, g - 6.0 - hop), Vector2(cx + float(side) * (8.0 + float(i) * 4.0) + cos(ph * TAU) * 1.6 * move, g - 1.0 - up - float(i) * 1.4), 1.5, _crab[0 if i == 1 else 1], _crab[3], 2 - i)

	# Ánfora casi en pie, algo vencida: pie estrecho, panza, cuello, labio y dos asas
	var base := Vector2(cx - 5.0, g - 5.0 - hop)
	var slant: float = -3.0 - tilt * 1.1
	var widths: Array[float] = [3.0, 4.2, 5.4, 6.5, 7.4, 8.1, 8.6, 8.9, 9.0, 8.9, 8.6, 8.0, 7.2, 6.2, 5.0, 3.8, 3.0, 2.8, 2.8, 2.9, 3.2, 4.8, 5.0]
	for side: float in [-1.0, 1.0]:
		var hold := Vector2(base.x + slant * 0.86 + side * 2.6, base.y - 20.0)
		B.line(img, hold, hold + Vector2(side * 5.0, 0.0), _clay[2 if side < 0.0 else 1], 2)
		B.line(img, hold + Vector2(side * 5.0, 0.0), hold + Vector2(side * 5.0, 7.0), _clay[1 if side < 0.0 else 0], 2)
	for i: int in range(widths.size()):
		var v: float = float(i) / float(widths.size() - 1)
		var mid: float = base.x + slant * v
		for x: int in range(roundi(mid - widths[i]), roundi(mid + widths[i]) + 1):
			var u: float = (float(x) - mid) / widths[i]
			var k: int = 3 if u > -0.66 and u < -0.38 else (2 if u < 0.12 else (1 if u < 0.68 else 0))
			var c: Color = _clay[k]
			if i == 5 or i == 12:
				c = _glass[clampi(k, 1, 3)]
			elif i >= 7 and i <= 10 and posmod(x - roundi(mid) + (i - 7), 5) < 2:
				c = _sand[3] if k > 0 else _sand[1]
			B.px(img, x, roundi(base.y) - i, c)
	# Mordisco en el labio y una raja
	var lip := Vector2(base.x + slant, base.y - 22.0)
	B.rect(img, roundi(lip.x) + 1, roundi(lip.y), 3, 2, Color.TRANSPARENT)
	B.line(img, lip + Vector2(2.0, 3.0), lip + Vector2(4.0, 9.0), _clay[0])

	# Cuerpo que asoma
	var face := Vector2(cx + 5.0, g - 8.5 - hop + wind * 1.2 + hurt)
	B.blob(img, face.x, face.y, 6.4, 4.8, _crab, 0.1)
	for i: int in range(2):
		var stalk := Vector2(face.x - 0.5 + float(i) * 4.0, face.y - 3.0)
		var eye: Vector2 = stalk + Vector2(sin(t * TAU + float(i)) * 0.6 + 0.6, -4.0 + wind * 1.5 + hurt * 2.0)
		B.line(img, stalk, eye, _crab[1])
		if int(p.get("eyes", 0)) == 1:
			B.rect(img, roundi(eye.x) - 1, roundi(eye.y), 3, 1, _crab[0])
		else:
			B.rect(img, roundi(eye.x) - 1, roundi(eye.y) - 1, 3, 3, Color("#fff6de") if wind + strike < 0.4 else Color("#8ffff0"))
			B.px(img, roundi(eye.x) + (0 if int(p.get("eyes", 0)) == 2 else 1), roundi(eye.y), B.INK)
	B.rect(img, roundi(face.x) + 1, roundi(face.y) + 1, 4, 1, _crab[0])
	# Pinza grande: se abre al avisar y cierra al golpear
	var sh: Vector2 = face + Vector2(4.0, 1.0)
	var claw: Vector2 = (sh + Vector2(5.0, 1.0 + sin(t * TAU) * 0.8)).lerp(sh + Vector2(2.0, -10.0), wind).lerp(sh + Vector2(9.0, -1.0), strike) + Vector2(1.0, -5.0) * hurt
	claw.x = minf(claw.x, 41.0)
	var gape: float = 1.4 + wind * 2.6 - strike * 1.2
	B.line(img, sh, claw, _crab[1], 3)
	B.blob(img, claw.x, claw.y, 4.0, 3.6, _crab, 0.12)
	B.line(img, claw + Vector2(1.0, -1.0), claw + Vector2(4.4, -2.0 - gape), _crab[2], 2)
	B.line(img, claw + Vector2(1.0, 1.0), claw + Vector2(4.4, 0.6 + gape * 0.4), _crab[1], 2)
	B.px(img, roundi(claw.x + 5.0), roundi(claw.y - 2.0 - gape), _sand[3])
	B.outline(img)
	if strike > 0.5:
		for d: Vector2 in [Vector2(6.0, -5.0), Vector2(7.0, 1.0), Vector2(5.0, 5.0)]:
			B.line(img, claw + d * 0.8, claw + d * 1.1, _gold[3])
	if not dead and move > 0.0:
		K.motes(img, Vector2(cx - 8.0, g - 1.0), t, 3, 5.0, 4.0, _sand[3], _sand[2])
	return img


## Punta de obelisco que flota, con un ojo de vidrio y esquirlas en órbita.
static func _obelisk(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 42)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var glass: Array[Color] = _dull if dead else _glass
	var c := Vector2(18.5 + K.f(p, "lean") - wind * 1.5 - strike * 2.0, 20.0 + sin(t * TAU) * 1.2 + (6.0 if dead else 0.0))
	var skew: float = move * 1.6 + wind - strike * 2.0 - hurt * 2.4
	# Esquirlas: las de detrás primero
	var spread: float = 13.0 - wind * 4.0 + strike * 4.0 + hurt * 2.0
	for back: bool in [true, false]:
		if not back:
			# Fuste: caras de luz y sombra, remate piramidal y base partida
			for y: int in range(-15, 11):
				var v: float = float(y + 15) / 25.0
				var half: float = 1.0 + float(y + 15) * 0.95 if y < -9 else lerpf(5.6, 7.6, v)
				var mid: float = c.x - skew * (v - 0.5) * 1.6
				var jag: int = 2 if y == 10 else (1 if y == 9 else 0)
				for x: int in range(roundi(mid - half), roundi(mid + half) + 1):
					if jag > 0 and posmod(x * 3 + jag, 5) < jag * 2:
						continue
					var u: float = (float(x) - mid) / half
					var k: int = 3 if u < -0.62 else (2 if u < 0.22 else (1 if u < 0.80 else 0))
					if y < -9:
						B.px(img, x, roundi(c.y) + y, _gold[k])
					else:
						B.px(img, x, roundi(c.y) + y, _stone[k])
			for y: int in [-8, 7]:
				B.rect(img, roundi(c.x - skew * 0.3) - 6, roundi(c.y) + y, 12, 1, _gold[1])
			# Surcos que se encienden de abajo arriba
			for i: int in range(3):
				var lit: bool = wind > float(i) * 0.33 or fposmod(t * 2.0 - float(i) * 0.33, 1.0) < 0.3
				B.rect(img, roundi(c.x) - 4 + i * 3, roundi(c.y) + 4, 2, 2, glass[2 if lit else 0])
			var e := Vector2(c.x + 0.5 + move * 0.6, c.y - 2.0)
			B.disc(img, e.x, e.y, 5.0, 4.0, _stone[0])
			match int(p.get("eyes", 0)):
				1:
					B.rect(img, roundi(e.x) - 4, roundi(e.y), 8, 1, glass[1])
				2:
					B.line(img, e + Vector2(-3.0, -2.0), e + Vector2(2.0, 1.0), glass[2])
					B.line(img, e + Vector2(-3.0, 1.0), e + Vector2(2.0, -2.0), glass[2])
				_:
					B.disc(img, e.x, e.y, 4.2, 3.0 - wind * 0.6, glass[2])
					B.disc(img, e.x + 0.8, e.y, 1.6 + wind, 2.4 - wind * 0.4, B.INK if wind + strike < 0.5 else Color.WHITE)
					B.px(img, roundi(e.x) - 2, roundi(e.y) - 2, glass[3])
		for i: int in range(5):
			var a: float = t * TAU + float(i) * TAU / 5.0
			if (sin(a) < 0.0) != back:
				continue
			var q: Vector2 = c + Vector2(cos(a) * spread, sin(a) * 4.4 + 2.0 - wind * 2.0)
			if dead:
				q = c + Vector2(cos(float(i) * 1.3) * 13.0, 11.0 + float(i % 2) * 2.0)
			K.poly(img, PackedVector2Array([q + Vector2(0.0, -4.0), q + Vector2(2.4, 0.0), q + Vector2(0.0, 4.0), q + Vector2(-2.4, 0.0)]), glass[1 if back else 2])
			B.line(img, q + Vector2(-1.0, -1.0), q + Vector2(-1.0, 1.0), glass[3 if not back else 2])
	B.outline(img)
	if dead:
		return img
	# Arena que se le escurre por debajo
	for i: int in range(4):
		var v: float = fposmod(t * 2.0 + float(i) * 0.27, 1.0)
		B.px(img, roundi(c.x - 3.0 + float(i) * 2.0 - move * v * 3.0), roundi(c.y + 12.0 + v * 7.0), _sand[3 if v < 0.5 else 2])
	if strike > 0.1:
		var m := Vector2(c.x + 9.0, c.y - 2.0)
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.7, 0.6), Vector2(0.7, -0.6)]:
			B.line(img, m, m + d * (2.0 + strike * 6.0), _glass[3])
	return img


## Estatua a medio romper: nemes de rayas, escudo de vidrio fundido y un trozo de columna por maza.
static func _statue(p: Dictionary) -> Image:
	var img: Image = B.canvas(48, 46)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var open: float = K.f(p, "open")
	var block: float = K.f(p, "block")
	var dead: bool = K.f(p, "dying") > 0.0
	var glass: Array[Color] = _dull if dead else _glass
	var g: float = 44.0
	var cx: float = 21.0 + K.f(p, "lean") - wind * 2.0 + strike * 4.0 + sin(t * TAU) * 0.6 * move
	var dy: float = -absf(cos(t * TAU)) * move + wind + strike * 2.0 + open * 3.0 + sin(t * TAU) * 0.5 * (1.0 - move) + hurt

	# Piernas: dos bloques
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
		var fx: int = roundi(21.0 + fs * (5.0 + strike * 2.0 + open) + cos(ph * TAU) * 1.8 * move)
		var hip: int = roundi(31.0 + dy)
		B.rect(img, fx - 3, hip, 6, roundi(g - up) - hip, _stone[1])
		B.rect(img, fx - 3, hip, 2, roundi(g - up) - hip, _stone[2])
		B.rect(img, fx + 2, hip, 1, roundi(g - up) - hip, _stone[0])
		B.rect(img, fx - 4, roundi(g - up) - 3, 9, 3, _stone[2 if side < 0 else 1])

	# Maza: tambor de columna con acanaladuras
	var sr := Vector2(cx - 8.0, 21.0 + dy)
	var hand: Vector2 = sr + Vector2(-2.0, 9.0).lerp(Vector2(-3.0, -9.0), wind).lerp(Vector2(17.0, 9.0), strike).lerp(Vector2(4.0, 14.0), open) + Vector2(-2.0, -4.0) * hurt
	var ang: float = lerpf(lerpf(lerpf(2.0, -1.8, wind), 0.7, strike), 1.0, open)
	var d := Vector2.from_angle(ang)
	var n: Vector2 = d.orthogonal()
	var head: Vector2 = hand + d * 7.0
	head.y = minf(head.y, g - 5.0)
	K.poly(img, PackedVector2Array([head - n * 5.0 - d * 4.0, head + n * 5.0 - d * 4.0, head + n * 5.0 + d * 5.0, head - n * 5.0 + d * 5.0]), _stone[2])
	for k: float in [-4.0, -1.0, 2.0]:
		B.line(img, head + n * k - d * 3.0, head + n * k + d * 4.0, _stone[1])
	B.line(img, head - n * 5.0 + d * 4.4, head + n * 5.0 + d * 4.4, _gold[2], 2)
	B.line(img, sr, hand, _stone[1], 4)
	B.line(img, sr + Vector2(-1.0, 0.0), hand + Vector2(-1.0, 0.0), _stone[2], 2)
	B.rect(img, roundi(hand.x) - 2, roundi(hand.y) - 2, 5, 5, _stone[2])

	# Torso en trapecio, con faldellín dorado y una grieta de vidrio que late
	for y: int in range(16):
		var half: float = lerpf(9.6, 6.0, float(y) / 15.0)
		for x: int in range(roundi(cx - half), roundi(cx + half) + 1):
			var u: float = (float(x) - cx) / half
			B.px(img, x, roundi(18.0 + dy) + y, _stone[3 if u < -0.72 and y < 9 else (2 if u < -0.05 else (1 if u < 0.7 else 0))])
	B.rect(img, roundi(cx) - 8, roundi(31.0 + dy), 16, 3, _gold[1])
	B.rect(img, roundi(cx) - 8, roundi(31.0 + dy), 11, 1, _gold[3])
	K.poly(img, PackedVector2Array([Vector2(cx - 3.0, 33.0 + dy), Vector2(cx + 3.0, 33.0 + dy), Vector2(cx, 40.0 + dy)]), _gold[2])
	var crack: Color = glass[3] if open > 0.5 or fposmod(t, 1.0) < 0.5 else glass[2]
	var from := Vector2(cx - 5.0, 19.0 + dy)
	for q: Vector2 in [Vector2(-1.0, 23.0), Vector2(-3.0, 26.0), Vector2(1.0, 30.0)]:
		var to := Vector2(cx + q.x, q.y + dy)
		B.line(img, from, to, crack, 2 if open > 0.5 else 1)
		from = to

	# Cabeza con nemes
	var hd := Vector2(cx + 1.0 - hurt * 1.5 + open * 2.5, 11.0 + dy + open * 1.5 - strike)
	for y: int in range(-7, 10):
		var half: float = 4.0 + float(y + 7) * 0.62 if y < 0 else 8.2 - absf(float(y) - 4.0) * 0.2
		for x: int in range(roundi(hd.x - half), roundi(hd.x + half) + 1):
			B.px(img, x, roundi(hd.y) + y, _gold[2] if posmod(y + 8, 3) != 0 else _glass[0])
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 3, 9, 10, _stone[2])
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 3, 2, 10, _stone[3])
	B.rect(img, roundi(hd.x) + 3, roundi(hd.y) - 3, 2, 10, _stone[1])
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 4, 9, 1, _gold[3])
	B.rect(img, roundi(hd.x) + 1, roundi(hd.y) + 1, 2, 2, _stone[0])
	B.rect(img, roundi(hd.x) - 1, roundi(hd.y) + 5, 4, 1 + roundi(strike), _stone[0])
	K.eyes(img, roundi(hd.x) - 2, roundi(hd.y) - 1, 4, int(p.get("eyes", 0)), glass[2], _stone[0], wind > 0.0)

	# Escudo: un disco irregular de vidrio con aro
	var sh: Vector2 = Vector2(cx + 11.0, 25.0 + dy) + Vector2(-9.0, 5.0) * wind * 0.6 + Vector2(-16.0, 6.0) * strike + Vector2(-14.0, 11.0) * open - Vector2(3.0, 0.0) * block
	sh.y = minf(sh.y, g - 9.0)
	var w: float = lerpf(4.6, 7.4, 1.0 - open)
	B.line(img, Vector2(cx + 8.0, 21.0 + dy), sh, _stone[1], 3)
	B.disc(img, sh.x, sh.y, w + 1.4, 11.0, _gold[1])
	B.blob(img, sh.x, sh.y, w, 9.6, glass if block < 0.5 else _flash)
	B.line(img, sh + Vector2(-w * 0.5, 3.0), sh + Vector2(w * 0.2, -6.0), glass[3])
	B.line(img, sh + Vector2(-w * 0.1, 5.0), sh + Vector2(w * 0.5, -2.0), glass[3])
	B.outline(img)
	if strike > 0.6:
		for i: int in range(9):
			var a: float = lerpf(-1.9, 0.6, float(i) / 8.0)
			B.rect(img, roundi(cx + 2.0 + cos(a) * 19.0), roundi(22.0 + dy + sin(a) * 18.0), 2 if i > 4 else 1, 1, _sand[3] if i % 2 == 0 else Color.WHITE)
	if block > 0.4:
		for q: Vector2 in [Vector2(1.0, -0.6), Vector2(1.2, 0.1), Vector2(0.9, 0.7)]:
			B.line(img, sh + q * 7.0, sh + q * 10.0, _glass[3])
	if open > 0.5 and not dead:
		K.dizzy(img, hd + Vector2(0.0, -9.0), t, _gold[3])
	return img
