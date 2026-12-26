class_name MinionArt
extends RefCounted
## Dibujo de los enemigos comunes. Claves de postura (todas opcionales): t fase 0..1, move, lean,
## wind (aviso 0..1), strike (descarga 0..1), hurt, eyes (0 abiertos, 1 cerrados, 2 dolor), dying.

const B := preload("res://src/render/pixel_brush.gd")

static var _amber: Array[Color] = [Color("#7a371c"), Color("#c76220"), Color("#ee8a34"), Color("#ffc05c")]
static var _teal: Array[Color] = [Color("#2c5a55"), Color("#4a8a7a"), Color("#74bd9f"), Color("#a6e6c2")]
static var _robe: Array[Color] = [Color("#2a1640"), Color("#4e2973"), Color("#7440a6"), Color("#a066d6")]
static var _slate: Array[Color] = [Color("#384a54"), Color("#647c8a"), Color("#9ab8c6"), Color("#d8eef4")]
static var _brass: Array[Color] = [Color("#6e4c23"), Color("#b8862f"), Color("#e8bc55"), Color("#fff0a8")]
static var _leech: Array[Color] = [Color("#1a1c3e"), Color("#34386e"), Color("#5a66a8"), Color("#9ab0e6")]
static var _bone: Array[Color] = [Color("#6e5a50"), Color("#b09a80"), Color("#e2d2ae"), Color("#fff6dc")]


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


## Seta bestial de cuatro patas: se agazapa, salta y muerde. Lienzo 34x32.
static func crawler(p: Dictionary) -> Image:
	var img: Image = B.canvas(34, 32)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var hop: float = strike * 4.0 + (absf(sin(t * TAU)) * 1.0 if move > 0.0 else 0.0)
	var squash: float = wind * 2.2 + hurt * 1.0 - strike * 1.6 + (cos(t * TAU * 2.0) * 0.5 if move > 0.0 else 0.0)
	var cx: float = 16.5 + _f(p, "lean") - wind * 2.0 + strike * 4.0
	var g: float = 30.0 - hop

	# Patas en trote: apoyan en diagonal
	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			var dx: float = cos(ph * TAU) * 1.6 * move
			var root := Vector2(cx + float(side) * 3.0, g - 6.0 + squash * 0.4)
			var foot := Vector2(cx + float(side) * (4.4 + float(i) * 4.4) + dx + hurt * float(side) * 1.5, minf(29.0, g - 1.0 - float(i % 2) - up + strike * 1.5))
			var knee := Vector2((root.x + foot.x) * 0.5 + float(side) * (1.0 + float(i)), root.y - 0.6 - up * 0.4)
			B.line(img, root, knee, _teal[0])
			B.line(img, knee, foot, _teal[1] if side > 0 else _teal[0])

	B.blob(img, cx, g - 6.6 + squash * 0.5, 5.6 + squash * 0.3, 5.0 - squash * 0.35, _teal)
	var ex: int = roundi(cx)
	var ey: int = roundi(g - 7.4 + squash * 0.5)
	# Boca dentada
	var open: int = 1 + roundi(strike * 3.0) + (1 if hurt > 0.8 else 0)
	ey += 1
	B.rect(img, ex - 1, ey + 2, 5, open, Color("#2a0f1c"))
	for tx: int in [ex - 1, ex + 1, ex + 3]:
		B.px(img, tx, ey + 2, Color("#fff4d8"))
	if open > 2:
		B.rect(img, ex, ey + 1 + open, 3, 1, Color("#d8405c"))

	# Láminas y sombrero, con retraso respecto al cuerpo
	var cap_y: float = g - 13.4 + squash * 1.25 - wave * (0.7 if move <= 0.0 else 0.0) - strike * 1.2
	var tip: float = -strike * 2.0 + wind * 0.8 - hurt * 1.2
	B.blob(img, cx + tip * 0.4, cap_y + 3.6, 7.8 + squash * 0.4, 1.9, [Color("#2c1d3c"), Color("#4a3464"), Color("#6a4c8c"), Color("#6a4c8c")])
	B.blob(img, cx - 0.5 + tip, cap_y, 9.2 + squash * 0.6, 5.0 - squash * 0.5, _amber)
	var lit: bool = wind > 0.6 or strike > 0.3
	for s: Vector3 in [Vector3(-4.5, -1.4, 1.5), Vector3(1.2, -3.0, 1.7), Vector3(5.2, -0.4, 1.3), Vector3(-1.2, 1.6, 1.0), Vector3(-7.2, 1.2, 0.8)]:
		B.disc(img, cx + tip + s.x, cap_y + s.y * (1.0 - squash * 0.08), s.z, s.z * 0.85, Color("#ffd75e") if not lit else Color("#fff6b8"))
		B.px(img, roundi(cx + tip + s.x - 0.8), roundi(cap_y + s.y - 0.6), Color("#fff3bc"))

	# Ojos bajo el ala, por encima de todo
	ey = maxi(ey - 1, roundi(cap_y + 4.6))
	for i: int in range(2):
		var x: int = ex - 2 + i * 4
		match eyes:
			1:
				B.rect(img, x, ey + 1, 2, 1, _teal[0])
			2:
				B.px(img, x, ey, B.INK)
				B.px(img, x + 1, ey + 1, B.INK)
				B.px(img, x + 1, ey, Color("#ffe866"))
			_:
				B.rect(img, x, ey, 2, 2, Color("#ffe866") if not lit else Color("#ff7a4a"))
				B.px(img, x + 1, ey + 1, B.INK)
				B.px(img, x + (1 if i == 0 else 0), ey - 1, B.INK)
	B.outline(img)
	if lit:
		for i: int in range(5):
			var a: float = float(i) * 1.25 + t * 5.0
			B.px(img, roundi(cx + cos(a) * (9.0 + strike * 3.0)), roundi(cap_y - 2.0 + sin(a) * 6.0), Color("#ffe375"))
	return img


## Cultista flotante. Lienzo 30x34.
static func acolyte(p: Dictionary) -> Image:
	var img: Image = B.canvas(30, 34)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var bob: float = wave * 0.9 - strike * 1.5 + wind * 1.0
	var lean: float = _f(p, "lean") + move * 1.5 - wind * 1.2 + strike * 2.0
	var cx: float = 14.5
	var sway: float = -move * 3.0 + cos(t * TAU) * 1.1 + hurt * 3.0 - strike * 3.0
	var g: float = 31.0 + bob
	var void_c := Color("#b25cff")
	var pale := Color("#f0ccff")
	var gold := Color("#d9a232")

	var rune_a: float = t * TAU + 0.6
	var rune := Vector2(cx + cos(rune_a) * 11.0, g - 13.0 + sin(rune_a) * 3.6)
	if sin(rune_a) < 0.0 and wind + strike + hurt <= 0.0:
		_rune(img, rune, void_c, pale)

	# Túnica con bajo deshilachado que ondea
	for i: int in range(15):
		var v: float = float(i) / 14.0
		var y: int = roundi(g - 15.0 + float(i))
		var mid: float = cx + lean * (1.0 - v) + sway * v * v
		var half: float = 3.4 + v * 3.4 + wind * 0.6 * v
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var rag: float = sin(float(x) * 1.7 + t * TAU * 2.0) * 1.3
			if float(i) > 12.8 + rag:
				continue
			var c: Color = _robe[1]
			var fold: int = posmod(roundi(float(x) - mid), 4)
			if x >= x1 - 1 or (fold == 3 and v > 0.3):
				c = _robe[0]
			elif x == x0 + 1 or (fold == 1 and v > 0.35 and x < mid):
				c = _robe[2]
			B.px(img, x, y, c)
		if i > 3 and i < 12:
			B.px(img, roundi(mid + 0.5), y, gold if i % 3 != 0 else _robe[0])

	# Mangas y manos
	var sh := Vector2(cx + lean, g - 13.4)
	var rest_l := sh + Vector2(-3.0, 6.0 + wave * 0.6)
	var rest_r := sh + Vector2(4.0, 6.0 - wave * 0.6)
	var hl: Vector2 = rest_l.lerp(sh + Vector2(-2.0, -1.0), wind).lerp(sh + Vector2(4.0, 1.0), strike)
	var hr: Vector2 = rest_r.lerp(sh + Vector2(6.0, -3.0), wind).lerp(sh + Vector2(9.0, 0.0), strike)
	hl += Vector2(-3.0, -4.0) * hurt
	hr += Vector2(3.0, -5.0) * hurt
	for a: Array in [[sh + Vector2(-3.0, 0.0), hl, 0], [sh + Vector2(3.0, 0.0), hr, 1]]:
		var from: Vector2 = a[0]
		var to: Vector2 = a[1]
		B.line(img, from, to, _robe[int(a[2]) + 1], 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _robe[int(a[2])])
		B.rect(img, roundi(to.x) - 1, roundi(to.y) + 1, 3, 1, gold)
		B.rect(img, roundi(to.x), roundi(to.y) - 1, 2, 2, pale)

	B.blob(img, sh.x, sh.y - 0.2, 5.4, 2.6, _robe)
	B.line(img, sh + Vector2(-3.0, 1.0), sh + Vector2(3.0, 1.0), gold)
	# Capucha con la punta colgando hacia atrás
	var hd := Vector2(sh.x + 0.5 - hurt, sh.y - 5.0 + hurt * 0.8)
	var tip: Vector2 = hd + Vector2(-5.0 + sway * 0.4, -3.6 - sway * 0.2 + wind)
	B.line(img, hd + Vector2(-1.0, -4.0), tip, _robe[1], 2)
	B.px(img, roundi(tip.x), roundi(tip.y), gold)
	B.blob(img, hd.x, hd.y, 4.8, 4.9, _robe)
	B.disc(img, hd.x + 0.8, hd.y + 0.8, 3.1, 3.3, Color("#150a22"))
	var ex: int = roundi(hd.x) - 1
	var ey: int = roundi(hd.y)
	if eyes == 1:
		B.rect(img, ex, ey + 1, 4, 1, void_c.darkened(0.5))
	elif eyes == 2:
		B.px(img, ex, ey, pale)
		B.px(img, ex + 3, ey + 1, pale)
	else:
		var hot: Color = pale if wind + strike > 0.5 else void_c
		B.rect(img, ex, ey, 1, 2, hot)
		B.rect(img, ex + 3, ey, 1, 2, hot)
		B.px(img, ex, ey, pale)
		B.px(img, ex + 3, ey, pale)
	if sin(rune_a) >= 0.0 and wind + strike + hurt <= 0.0:
		_rune(img, rune, void_c, pale)
	B.outline(img)

	# Esfera de vacío: crece en el aviso y sale despedida
	if wind > 0.0:
		var o: Vector2 = hr + Vector2(1.0, -4.0)
		B.disc(img, o.x + 0.5, o.y + 0.5, 1.0 + wind * 2.2, 1.0 + wind * 2.2, void_c)
		B.disc(img, o.x + 0.5, o.y + 0.5, 0.4 + wind * 1.1, 0.4 + wind * 1.1, Color.WHITE)
		for i: int in range(6):
			var a: float = float(i) * TAU / 6.0 + t * 9.0
			var r: float = 8.0 - wind * 4.0
			B.px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), pale)
	elif strike > 0.1:
		var o: Vector2 = hr + Vector2(2.0, 0.0)
		var r: float = 2.0 + (1.0 - strike) * 5.0
		for i: int in range(12):
			var a: float = float(i) * TAU / 12.0
			B.px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), pale if i % 2 == 0 else void_c)
	return img


static func _rune(img: Image, at: Vector2, c: Color, core: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	B.rect(img, x - 1, y, 3, 1, c)
	B.rect(img, x, y - 1, 1, 3, c)
	B.px(img, x, y, core)


## Dron Tesla con hélice, párpados de latón y garras colgantes. Lienzo 30x28; flota a 9 px del borde.
static func drone(p: Dictionary) -> Image:
	var img: Image = B.canvas(30, 28)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var cyan := Color("#4ef2ff")
	var cyan_d := Color("#139ab5")
	var cx: float = 14.5 + _f(p, "lean") - wind * 1.5 - strike * 2.0 + move * 0.5
	var cy: float = 17.0 + sin(t * TAU) * 1.2
	var tilt: float = move * 1.6 + wind * 0.8 - strike * 1.5 - hurt * 2.0

	# Garras: péndulo que llega tarde
	var swing: float = -move * 2.2 + cos(t * TAU) * 0.8 + strike * 2.5 + hurt * 2.0
	for i: int in [0, 2]:
		var root := Vector2(cx - 3.0 + float(i) * 3.0, cy + 4.0)
		var knee: Vector2 = root + Vector2(swing * 0.5 + float(i - 1), 2.4)
		B.line(img, root, knee, _slate[0])
		B.line(img, knee, knee + Vector2(swing * 0.4 - float(i - 1) * (1.2 + wind), 2.4), _brass[2])

	# Hélice girando sobre su mástil
	var top := Vector2(cx + tilt * 0.8, cy - 8.0)
	B.line(img, Vector2(cx, cy - 4.0), top, _brass[0])
	var blade: float = 8.0 * absf(cos(t * TAU * 2.0 + 0.3)) + 1.0
	if dead:
		blade = 3.0
	B.line(img, top + Vector2(-blade, tilt * 0.35), top + Vector2(blade, -tilt * 0.35), _slate[2])
	B.line(img, top + Vector2(-blade * 0.5, tilt * 0.2), top + Vector2(blade * 0.5, -tilt * 0.2), _slate[3])
	B.rect(img, roundi(top.x), roundi(top.y) - 1, 1, 2, _brass[3])

	# Bobinas laterales
	for side: int in [-1, 1]:
		var bx: int = roundi(cx + float(side) * 7.0 - 1.5)
		var by: int = roundi(cy - 2.0 + float(side) * -tilt * 0.6)
		B.rect(img, bx, by - 1, 3, 6, _brass[0])
		for k: int in range(3):
			B.rect(img, bx, by - 1 + k * 2, 3, 1, _brass[2 if side < 0 else 1])
		B.px(img, bx + 1, by - 2, cyan if not dead else _slate[0])

	B.blob(img, cx, cy, 6.0, 5.6, _slate)
	B.rect(img, roundi(cx) - 5, roundi(cy) + 3, 10, 1, _brass[1])
	B.px(img, roundi(cx) - 3, roundi(cy) + 3, _brass[3])
	B.px(img, roundi(cx) + 2, roundi(cy) + 3, _brass[3])
	# Lente
	var lx: float = cx + 1.0 + tilt * 0.5
	var lens: Color = cyan_d if not dead else Color("#2a3a44")
	B.disc(img, lx, cy - 0.4, 3.9, 3.7, _brass[0])
	B.disc(img, lx, cy - 0.4, 3.0, 2.9, lens.lerp(Color.WHITE, wind * 0.3))
	var pupil := Vector2(lx + 0.6 + move * 0.4, cy - 0.4)
	match eyes:
		1:
			B.rect(img, roundi(lx) - 3, roundi(cy) - 3, 6, 5, _brass[1])
			B.rect(img, roundi(lx) - 3, roundi(cy) + 1, 6, 1, _brass[0])
		2:
			B.line(img, pupil + Vector2(-2.0, -2.0), pupil + Vector2(1.0, 1.0), cyan if not dead else Color("#d8405c"))
			B.line(img, pupil + Vector2(-2.0, 1.0), pupil + Vector2(1.0, -2.0), cyan if not dead else Color("#d8405c"))
		_:
			B.disc(img, pupil.x, pupil.y, 1.5 + wind * 0.8, 1.5 + wind * 0.8, cyan)
			B.rect(img, roundi(pupil.x) - 1, roundi(pupil.y) - 1, 1 + roundi(wind), 1 + roundi(wind), Color.WHITE)
			# Párpado: ceño fruncido al cargar
			if wind > 0.0:
				B.line(img, Vector2(lx - 3.0, cy - 3.4), Vector2(lx + 2.5, cy - 2.2), _brass[2])
	B.outline(img)

	if dead:
		return img
	var spark: float = t * TAU
	for i: int in range(2):
		var a: float = spark + PI * float(i)
		B.px(img, roundi(cx + cos(a) * 9.5), roundi(cy + sin(a) * 6.5), cyan)
		B.px(img, roundi(cx + cos(a - 0.4) * 9.5), roundi(cy + sin(a - 0.4) * 6.5), cyan_d)
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 7.0, cy - 5.0)
			var mid := Vector2(cx + float(side) * 4.0, cy - 8.0 + fposmod(t * 21.0, 3.0))
			B.line(img, from, mid, cyan)
			B.line(img, mid, Vector2(lx, cy - 3.0), Color.WHITE)
	elif strike > 0.1:
		var m := Vector2(cx + 8.0, cy)
		var r: float = 1.0 + strike * 3.5
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.7, 0.7), Vector2(0.7, -0.7), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
			B.line(img, m, m + d * r, cyan)
		B.disc(img, m.x + 0.5, m.y + 0.5, 1.0 + strike, 1.0 + strike, Color.WHITE)
	return img


## Sanguijuela Voltaica. Lienzo 40x34. sub: 0..1 sumergida; arc: curvatura del salto (-1 sube, 1 cae);
## rise: altura sobre el agua; flop: 0..1 varada tras caer.
static func leech(p: Dictionary) -> Image:
	var img: Image = B.canvas(40, 34)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var sub: float = _f(p, "sub")
	var flop: float = _f(p, "flop")
	var rise: float = _f(p, "rise")
	var arc: float = _f(p, "arc")
	var dead: bool = _f(p, "dying") > 0.0
	var volt := Color("#ffe95a") if not dead else Color("#6a6a58")
	var volt_b := Color("#fffbd8") if not dead else Color("#9a9a86")
	var wl: float = 30.0
	var wave: float = sin(t * TAU)
	if sub > 0.5:
		# Bajo el agua: una sombra que serpentea y las estelas que deja
		for k: int in range(9):
			var v: float = float(k) / 8.0
			var q := Vector2(32.0 - v * 24.0, wl - 3.0 + sin(t * TAU - v * 5.0) * 1.8)
			B.disc(img, q.x, q.y, 3.4 - v * 1.8, 2.2 - v * 1.0, Color(_leech[1], 0.42))
		B.px(img, 33, roundi(wl - 4.0 + wave), Color(volt, 0.9))
		B.px(img, 31, roundi(wl - 4.0 + wave), Color(volt, 0.9))
		for side: int in [-1, 1]:
			for k: int in range(6 + roundi(move * 4.0)):
				if (k + int(t * 8.0)) % 4 == 0:
					continue
				var y: float = wl - 3.0 + float(side) * (1.0 + float(k) * 0.42)
				B.px(img, roundi(35.0 - float(k) * 2.4), roundi(y), Color("#bfeee6", 0.75 - 0.06 * float(k)))
		return img

	# Cuerpo de anillos: enroscado al avisar, estirado al saltar, desparramado al caer
	var spine: Array[Vector2] = []
	for k: int in range(12):
		var v: float = float(k) / 11.0
		var up := Vector2(13.0 + v * 9.0 + sin(v * 5.0 + t * TAU) * 1.4 - wind * 3.0 * v, wl - 1.0 - v * (15.0 + wind * 3.0) + hurt * 3.0 * v)
		var fly := Vector2(7.0 + v * 25.0, wl - rise - 6.0 - (v - 0.5) * -arc * 12.0 - sin(v * PI) * 3.0)
		var flat := Vector2(7.0 + v * 24.0, wl - 2.4 - absf(sin(v * 6.0 + t * TAU)) * 1.8)
		var q: Vector2 = up.lerp(fly, clampf(rise / 6.0, 0.0, 1.0)).lerp(flat, flop)
		spine.append(q)
	for k: int in range(12):
		var v: float = float(k) / 11.0
		var r: float = 2.4 + sin(v * PI * 0.72) * 3.0 + (0.7 if k % 2 == 0 else 0.0)
		B.blob(img, spine[k].x, spine[k].y, r, r * (0.75 if flop > 0.5 else 1.0), _leech, 0.08)
	for k: int in range(1, 11, 3):
		B.rect(img, roundi(spine[k].x) - 1, roundi(spine[k].y) - 1, 2, 2, volt_b if wind + strike > 0.4 else volt)
	# Boca de ventosa, con corona de dientes
	var m: Vector2 = spine[11]
	var face: Vector2 = (spine[11] - spine[9]).normalized()
	if wind > 0.0 or rise < 1.0 and flop < 0.5:
		face = Vector2(0.9, -0.3 + wind * 0.4).normalized()
	var mouth: Vector2 = m + face * 3.0
	var mr: float = 2.6 + wind * 1.0 + strike * 1.6 + hurt
	B.disc(img, mouth.x, mouth.y, mr + 1.0, mr + 0.6, _leech[2])
	B.disc(img, mouth.x, mouth.y, mr, mr - 0.4, Color("#5a1030"))
	for i: int in range(6):
		var a: float = float(i) * TAU / 6.0 + t * 1.5
		B.px(img, roundi(mouth.x - 0.5 + cos(a) * (mr - 0.4)), roundi(mouth.y - 0.5 + sin(a) * (mr - 0.8)), Color("#fff4d8"))
	for side: int in [-1, 1]:
		var e: Vector2 = m + Vector2(-1.0 + float(side) * 1.6, -3.4)
		if int(p.get("eyes", 0)) == 2:
			B.px(img, roundi(e.x), roundi(e.y), B.INK)
		else:
			B.px(img, roundi(e.x), roundi(e.y), volt_b)
	if rise < 1.0 and flop < 0.5:
		img.fill_rect(Rect2i(0, roundi(wl), 40, 4), Color.TRANSPARENT)
	B.outline(img)
	if rise < 1.0 and flop < 0.5 and not dead:
		for i: int in range(20):
			if (i + int(t * 8.0)) % 5 == 0:
				continue
			var a: float = float(i) * TAU / 20.0
			B.px(img, roundi(14.0 + cos(a) * 9.0), roundi(wl + sin(a) * 2.4), Color("#bfeee6"))
	if wind + strike > 0.3 and not dead:
		for i: int in range(5):
			var q: Vector2 = spine[(i * 3 + int(t * 9.0)) % 12]
			var a: float = float(i) * 1.7 + t * 9.0
			var e: Vector2 = q + Vector2(cos(a), sin(a)) * 7.0
			B.line(img, q + Vector2(cos(a), sin(a)) * 4.0, e, volt_b)
			B.line(img, e, e + Vector2(cos(a + 1.1), sin(a + 1.1)) * 4.0, volt)
	return img


## Centinela de Hueso. Lienzo 44x42. guard: 1 escudo al frente, 0 brazos caídos; wind / strike:
## mazazo; open: desequilibrado y vulnerable.
static func sentinel(p: Dictionary) -> Image:
	var img: Image = B.canvas(44, 42)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var open: float = _f(p, "open")
	var dead: bool = _f(p, "dying") > 0.0
	var guard: float = _f(p, "guard", 1.0) * (1.0 - open)
	var ember := Color("#ffb347") if not dead else Color("#5a4a40")
	var g: float = 40.0
	var step: float = sin(t * TAU)
	var cx: float = 19.0 + _f(p, "lean") - wind * 2.0 + strike * 4.0 - open * 1.0 + step * 0.6 * move
	var dy: float = absf(cos(t * TAU)) * -1.0 * move + wind * 1.0 + strike * 2.0 + open * 3.0 + sin(t * TAU) * 0.5 * (1.0 - move) + hurt

	for side: int in [-1, 1]:
		var fs: float = float(side)
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
		var foot := Vector2(19.0 + fs * (4.0 + strike * 2.0 + open) + cos(ph * TAU) * 2.0 * move, g - 1.0 - up)
		var hip := Vector2(cx + fs * 2.4, 29.0 + dy)
		var knee: Vector2 = (hip + foot) * 0.5 + Vector2(1.4 + open, 0.0)
		B.line(img, hip, knee, _bone[1], 2)
		B.line(img, knee, foot, _bone[1], 2)
		B.px(img, roundi(knee.x), roundi(knee.y), _brass[2])
		B.rect(img, roundi(foot.x) - 2, roundi(foot.y) - 1, 5, 2, _brass[1])

	# Mazo de péndulo a la espalda, luego en alto, luego en el suelo
	var sr := Vector2(cx - 5.0, 19.0 + dy)
	var hand: Vector2 = sr + Vector2(-2.0, 8.0).lerp(Vector2(-3.0, -8.0), wind).lerp(Vector2(14.0, 9.0), strike).lerp(Vector2(4.0, 13.0), open)
	var ang: float = lerpf(lerpf(lerpf(1.9, -1.9, wind), 0.75, strike), 1.1, open)
	hand += Vector2(-2.0, -4.0) * hurt
	var head: Vector2 = hand + Vector2(cos(ang), sin(ang)) * 9.0
	head.y = minf(head.y, g - 3.0)
	B.line(img, hand, head, _brass[0], 2)
	B.disc(img, head.x, head.y, 4.4, 4.0, _brass[0])
	B.blob(img, head.x, head.y, 3.6, 3.4, _brass)
	B.line(img, sr, hand, _bone[1], 2)
	B.rect(img, roundi(hand.x) - 1, roundi(hand.y) - 1, 3, 3, _bone[2])

	# Pelvis, columna y costillas con una brasa dentro
	B.rect(img, roundi(cx) - 3, roundi(28.0 + dy), 7, 2, _bone[1])
	B.line(img, Vector2(cx, 18.0 + dy), Vector2(cx, 29.0 + dy), _bone[1], 2)
	B.disc(img, cx + 0.5, 22.0 + dy, 2.4 + open * 1.2, 2.4 + open * 1.2, ember)
	if open > 0.5:
		B.disc(img, cx + 0.5, 22.0 + dy, 1.6, 1.6, Color("#fff6d0"))
	for i: int in range(3):
		var y: float = 18.0 + dy + float(i) * 3.0
		B.line(img, Vector2(cx - 5.0 + float(i) * 0.6, y), Vector2(cx + 5.0 - float(i) * 0.6, y), _bone[2])
	B.rect(img, roundi(cx) - 6, roundi(16.0 + dy), 13, 2, _brass[1])
	B.rect(img, roundi(cx) - 6, roundi(16.0 + dy), 12, 1, _brass[2])

	# Cráneo con visera
	var hd := Vector2(cx + 1.0 - hurt * 1.5 + open * 2.0, 11.0 + dy + open * 1.5 - strike)
	B.blob(img, hd.x, hd.y, 4.8, 4.6, _bone, 0.1)
	B.rect(img, roundi(hd.x) - 2, roundi(hd.y) + 4, 5, 2, _bone[1])
	B.rect(img, roundi(hd.x) - 5, roundi(hd.y) - 3, 10, 2, _brass[1])
	B.rect(img, roundi(hd.x) - 5, roundi(hd.y) - 3, 9, 1, _brass[3])
	B.line(img, hd + Vector2(-0.5, -4.0), hd + Vector2(-2.0, -8.0), _brass[2], 2)
	if int(p.get("eyes", 0)) == 2:
		B.line(img, hd + Vector2(-2.0, 0.0), hd + Vector2(0.0, 2.0), B.INK)
		B.line(img, hd + Vector2(2.0, 2.0), hd + Vector2(4.0, 0.0), B.INK)
	else:
		for ex: int in [-1, 2]:
			B.rect(img, roundi(hd.x) + ex - (1 if ex < 0 else 0), roundi(hd.y) - 1, 2, 3, B.INK)
			B.px(img, roundi(hd.x) + ex, roundi(hd.y), ember if wind + strike < 0.5 else Color("#fff6d0"))

	# Escudo: la esfera de un reloj. Baja al golpear y cuelga cuando queda abierto
	var sh: Vector2 = Vector2(cx + 9.0, 23.0 + dy) + Vector2(-9.0, 5.0) * wind * 0.6 + Vector2(-13.0, 6.0) * strike + Vector2(-12.0, 11.0) * open
	sh += Vector2(-2.0, 0.0) * _f(p, "block") * 1.5
	sh.y = minf(sh.y, g - 7.0)
	var w: float = lerpf(4.0, 6.4, guard)
	B.line(img, Vector2(cx + 5.0, 18.0 + dy), sh, _bone[1], 2)
	B.disc(img, sh.x, sh.y, w + 1.0, 9.4, _brass[0])
	B.blob(img, sh.x, sh.y, w, 8.6, _brass)
	B.disc(img, sh.x, sh.y, w - 1.6, 6.6, _bone[2] if _f(p, "block") < 0.5 else Color.WHITE)
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		B.px(img, roundi(sh.x - 0.5 + cos(a) * (w - 2.4)), roundi(sh.y - 0.5 + sin(a) * 5.6), _bone[0])
	B.line(img, sh, sh + Vector2(0.0, -5.0), _bone[0])
	B.line(img, sh, sh + Vector2(2.0, 1.0), _bone[0])
	B.outline(img)
	if strike > 0.6:
		for i: int in range(9):
			var a: float = lerpf(-1.9, 0.6, float(i) / 8.0)
			B.rect(img, roundi(cx + 2.0 + cos(a) * 17.0), roundi(20.0 + dy + sin(a) * 16.0), 2 if i > 4 else 1, 1, Color("#fff0a8") if i % 2 == 0 else Color.WHITE)
	if _f(p, "block") > 0.4:
		for d: Vector2 in [Vector2(1.0, -0.6), Vector2(1.2, 0.1), Vector2(0.9, 0.7)]:
			B.line(img, sh + d * 7.0, sh + d * 11.0, Color("#fff0a8"))
	if open > 0.5 and not dead:
		# Estrellitas de aturdido
		for i: int in range(3):
			var a: float = t * TAU + float(i) * TAU / 3.0
			B.px(img, roundi(hd.x + cos(a) * 7.0), roundi(hd.y - 7.0 + sin(a) * 2.0), Color("#ffe375"))
	return img
