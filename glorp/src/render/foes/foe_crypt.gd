class_name FoeCrypt
extends RefCounted
## Enemigos de la Catedral de la Bobina Oscura (dungeon_boss): piedra obsidiana violeta,
## vidrieras, oro eclesiástico, bobinas oscuras y vacío. Familia de void_acolyte y boss_archon.

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"coil_drone_crypt": Vector2i(36, 36),
	"spore_crawler_crypt": Vector2i(38, 36),
	"bone_sentinel_crypt": Vector2i(46, 44),
}
const NAMES: Dictionary = {
	"coil_drone_crypt": "Incensario Oscuro",
	"spore_crawler_crypt": "Gárgola de Nave",
	"bone_sentinel_crypt": "Custodio de Vidriera",
}
const RAISE: Dictionary = {
	"coil_drone_crypt": 3.0,
	"spore_crawler_crypt": 1.0,
	"bone_sentinel_crypt": 1.0,
}
const SHOTS: Dictionary = {
	"proj_crypt_bolt": Vector2i(14, 10),
}
const STYLE: Dictionary = {
	"tone": Color("#b25cff"),
	"tell": Color("#4ef2ff"),
	"charge": Color(1.65, 0.85, 2.1),
	"champion": Color(0.92, 0.88, 1.08),
	"guardian": Color(1.0, 0.90, 0.98),
	"shots": {"proj_tech": "proj_crypt_bolt"},
}

static var _obs: Array[Color] = [Color("#1c1230"), Color("#39245c"), Color("#634292"), Color("#9e74cc")]
static var _robe: Array[Color] = [Color("#280f24"), Color("#4d1c42"), Color("#7c3068"), Color("#b85a98")]
static var _gold: Array[Color] = [Color("#5e3e12"), Color("#a8741e"), Color("#e0ae3e"), Color("#fff09c")]
static var _void: Array[Color] = [Color("#541a94"), Color("#8f3de6"), Color("#c47cff"), Color("#f2d8ff")]
static var _cyan: Array[Color] = [Color("#105a6e"), Color("#1ea8c2"), Color("#4ef2ff"), Color("#e0ffff")]
static var _glass: Array[Color] = [Color("#6a143c"), Color("#b82664"), Color("#f05490"), Color("#ffc4dc")]
static var _dead_v: Array[Color] = [Color("#241834"), Color("#3a2850"), Color("#543e6e"), Color("#745a90")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_crypt_bolt":
			return _shot(id)
		"coil_drone_crypt":
			return _drone(p)
		"spore_crawler_crypt":
			return _crawler(p)
		"bone_sentinel_crypt":
			return _sentinel(p)
	return _drone(p)


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


static func _clamp_px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 1 and y >= 1 and x < img.get_width() - 1 and y < img.get_height() - 1:
		img.set_pixel(x, y, c)


## Incensario Oscuro (36x36). Botafumeiro gótico flotante de obsidiana y oro, suspendido de
## un halo-bobina con cadenas, agujas laterales y ventana ojival luminosa en el vientre.
static func _drone(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 36)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var vc: Array[Color] = _dead_v if dead else _void
	var cc: Array[Color] = _dead_v if dead else _cyan
	var cx: float = 17.5 + _f(p, "lean") - wind * 1.2 - strike * 1.6 + move * 0.5
	var cy: float = 19.0 + sin(t * TAU) * 1.1
	var tilt: float = move * 1.4 + wind * 0.6 - strike * 1.4 - hurt * 1.8

	# Borla dorada y estela de humo violeta colgando debajo
	var swing: float = -move * 2.4 + cos(t * TAU) * 0.9 + strike * 2.4 + hurt * 2.0
	var tail_top := Vector2(cx, cy + 5.5)
	var tassel := Vector2(cx + swing * 0.85, cy + 9.4)
	B.line(img, tail_top, tassel, _gold[1])
	B.rect(img, roundi(tassel.x) - 1, roundi(tassel.y) - 1, 3, 3, _robe[2])
	_clamp_px(img, roundi(tassel.x), roundi(tassel.y) - 1, _gold[3])
	if not dead:
		_clamp_px(img, roundi(tassel.x + swing * 0.4), mini(33, roundi(tassel.y) + 2), vc[2])

	# Halo de bobina flotante arriba y cadenas doradas hacia el chapitel
	var halo_y: float = cy - 11.4 - wind * 1.0 + hurt * 0.8
	var hx: float = cx + tilt * 0.7
	for i: int in range(12):
		var a: float = float(i) * TAU / 12.0 + t * TAU
		var px_h: int = roundi(hx + cos(a) * 6.5)
		var py_h: int = roundi(halo_y + sin(a) * 2.0)
		_clamp_px(img, px_h, py_h, cc[2] if i % 3 == 0 else _gold[2])
	for sx: float in [-4.5, 0.0, 4.5]:
		B.line(img, Vector2(hx + sx, halo_y + 1.5), Vector2(cx + sx * 0.7, cy - 5.5), _gold[1 if sx != 0.0 else 2])

	# Púas de bobina oscura a ambos lados
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var base := Vector2(cx + fs * 5.8, cy - 0.5 + fs * -tilt * 0.4)
		var tip := base + Vector2(fs * 4.5, -5.5 - wind * 1.5 + strike * 1.8)
		B.line(img, base, tip, _obs[2 if side < 0 else 1], 2)
		B.line(img, base + Vector2(0.0, 2.0), base + Vector2(fs * 3.5, 3.0), _gold[1])
		_clamp_px(img, roundi(tip.x), roundi(tip.y) - 1, cc[3] if not dead else _obs[2])

	# Cuerpo del incensario: aguja superior, copa facetada y aro dorado
	var x0: int = roundi(cx)
	var y0: int = roundi(cy)
	# Chapitel gótico arriba
	for row: int in range(6):
		var hw: int = 1 + row
		B.rect(img, x0 - hw, y0 - 10 + row, hw * 2 + 1, 1, _obs[2 if row < 3 else 1])
		_clamp_px(img, x0 - hw, y0 - 10 + row, _obs[3])
	B.px(img, x0, y0 - 11, _gold[3])
	# Vaso principal de obsidiana
	B.blob(img, cx, cy, 6.2, 5.4, _obs, 0.1)
	B.rect(img, x0 - 6, y0 - 4, 13, 2, _gold[1])
	B.rect(img, x0 - 5, y0 - 4, 11, 1, _gold[3])
	B.rect(img, x0 - 4, y0 + 4, 9, 1, _gold[2])
	# Ranuras de vidriera a los lados
	for side: int in [-4, 4]:
		B.rect(img, x0 + side, y0 - 1, 1, 3, _glass[2] if not dead else _obs[0])

	# Ventana ojival central (ojo del incensario)
	var lx: float = cx + 0.8 + tilt * 0.4
	var ex: int = roundi(lx)
	B.rect(img, ex - 2, y0 - 2, 5, 5, _gold[0])
	B.rect(img, ex - 1, y0 - 3, 3, 1, _gold[2])
	match eyes:
		1:
			B.rect(img, ex - 2, y0 - 1, 5, 3, _obs[1])
			B.rect(img, ex - 2, y0 + 1, 5, 1, _gold[1])
		2:
			B.rect(img, ex - 1, y0 - 2, 3, 4, Color("#120820"))
			B.line(img, Vector2(ex - 1, y0 - 2), Vector2(ex + 1, y0 + 1), _glass[3])
			B.line(img, Vector2(ex - 1, y0 + 1), Vector2(ex + 1, y0 - 2), _glass[3])
		_:
			B.rect(img, ex - 1, y0 - 2, 3, 4, vc[1] if not dead else _obs[0])
			B.rect(img, ex - 1, y0 - 1, 3, 2, cc[2] if wind + strike > 0.35 else vc[2])
			_clamp_px(img, ex, y0 - 1, cc[3] if not dead else vc[2])
			if wind > 0.0:
				B.rect(img, ex - 2, y0 - 2, 5, 1, _gold[3])
	B.outline(img)

	if dead:
		return img
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 10.0, cy - 7.0)
			var mid := Vector2(cx + float(side) * 4.5, cy - 11.0 + fposmod(t * 17.0, 2.5))
			B.line(img, from, mid, cc[2])
			B.line(img, mid, Vector2(lx, cy - 3.0), cc[3])
	elif strike > 0.1:
		var m := Vector2(cx + 7.2, cy)
		var r: float = 1.6 + strike * 4.0
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.75, 0.65), Vector2(0.75, -0.65), Vector2(0.15, 0.9), Vector2(0.15, -0.9)]:
			var end: Vector2 = m + d * r
			if end.x < 34.5 and end.y > 1.5 and end.y < 34.5:
				B.line(img, m, end, cc[2] if d.y == 0.0 else vc[2])
		B.disc(img, m.x, m.y, 1.2 + strike * 0.8, 1.2 + strike * 0.8, cc[3])
	else:
		var a: float = t * TAU
		_clamp_px(img, roundi(cx + cos(a) * 11.5), roundi(cy + sin(a) * 7.0), cc[2])
		_clamp_px(img, roundi(cx - cos(a) * 11.0), roundi(cy - sin(a) * 6.0), vc[3])
	return img


## Gárgola de Nave (38x36, suelo en y=34). Bestia cuadrúpeda de piedra obsidiana con alas
## picudas de vidriera sobre el lomo, cuernos dorados y fauces con colmillos. Nada de setas.
static func _crawler(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 36)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var vc: Array[Color] = _dead_v if dead else _void
	var cc: Array[Color] = _dead_v if dead else _cyan
	var hop: float = strike * 4.0 + absf(sin(t * TAU)) * move
	var squash: float = wind * 2.2 + hurt - strike * 1.4 + (cos(t * TAU * 2.0) * 0.5 if move > 0.0 else sin(t * TAU) * 0.5)
	var cx: float = 17.5 + _f(p, "lean") - wind * 2.0 + strike * 3.2
	var g: float = 33.0 - hop
	var lit: bool = (wind > 0.55 or strike > 0.3) and not dead

	# Cola de piedra arqueada atrás (se balancea distinto en cada fase)
	var tail_root := Vector2(cx - 5.5, g - 8.0 + squash * 0.4)
	var tail_mid := tail_root + Vector2(-4.2 + cos(t * TAU) * 1.1, -2.5 + sin(t * TAU) * 1.4)
	var tail_tip := tail_mid + Vector2(-1.4 + cos(t * TAU) * 0.8, -3.4)
	tail_tip.x = maxf(2.5, tail_tip.x)
	B.line(img, tail_root, tail_mid, _obs[1], 2)
	B.line(img, tail_mid, tail_tip, _obs[2], 1)
	_clamp_px(img, roundi(tail_tip.x), roundi(tail_tip.y), _gold[2])

	# Cuatro patas con garras y rodillas doradas
	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			var root := Vector2(cx + float(side) * 4.5, g - 6.5 + squash * 0.4)
			var foot := Vector2(cx + float(side) * (5.8 + float(i) * 4.0) + cos(ph * TAU) * 1.6 * move + hurt * float(side) * 1.4, minf(32.5, g - 1.0 - float(i) * 1.2 - up + strike * 1.5))
			var knee := Vector2(lerpf(root.x, foot.x, 0.62) + float(side), root.y - 2.2 - up * 0.4 + squash * 0.4)
			B.line(img, root, knee, _obs[1], 2)
			B.line(img, knee, foot, _obs[2 if side < 0 else 1], 2)
			_clamp_px(img, roundi(knee.x), roundi(knee.y), _gold[2])
			_clamp_px(img, roundi(foot.x), roundi(foot.y), _obs[3])

	# Alas góticas plegadas con paneles de vidriera (silueta picuda y arquitectónica)
	var wing_lift: float = -wind * 2.5 + strike * 2.8 - sin(t * TAU) * 0.8
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var sh := Vector2(cx + fs * 2.5, g - 11.5 + squash * 0.8)
		var apex := sh + Vector2(fs * (7.8 + strike * 1.2), -8.8 + wing_lift)
		var edge := sh + Vector2(fs * (9.2 + strike * 0.8), -2.5 + wing_lift * 0.5)
		var inner := sh + Vector2(fs * 4.6, -4.0 + wing_lift * 0.4)
		apex.x = clampf(apex.x, 3.0, 34.5)
		edge.x = clampf(edge.x, 3.0, 34.5)
		# Membrana de vidriera con destello móvil
		for step_w: int in range(6):
			var u: float = float(step_w) / 5.0
			var a_pt: Vector2 = sh.lerp(apex, u)
			var b_pt: Vector2 = inner.lerp(edge, u)
			var glint: bool = ((step_w + int(t * 8.0)) % 6 == 0) and not dead
			var glass_c: Color = (_glass[2] if step_w % 2 == 0 else vc[2]) if not lit else cc[2]
			if glint and not lit:
				glass_c = _glass[3] if step_w % 2 == 0 else vc[3]
			if dead:
				glass_c = _obs[1]
			B.line(img, a_pt, b_pt, glass_c, 2)
		# Nervios de obsidiana y filo dorado
		B.line(img, sh, apex, _obs[3 if side < 0 else 2], 2)
		B.line(img, apex, edge, _obs[2 if side < 0 else 1], 2)
		B.line(img, apex, inner, _gold[2], 1)
		_clamp_px(img, roundi(apex.x), roundi(apex.y), _gold[3])

	# Lomo y cristal de bobina entre los hombros
	B.blob(img, cx, g - 8.2 + squash * 0.5, 7.6 + squash * 0.3, 5.4 - squash * 0.3, _obs, 0.08)
	B.rect(img, roundi(cx) - 1, roundi(g - 15.0 + squash * 0.8), 3, 4, cc[2] if lit else vc[2])
	_clamp_px(img, roundi(cx), roundi(g - 15.5 + squash * 0.8), cc[3] if not dead else _obs[3])

	# Cabeza fiera adelantada, cuernos curvos dorados y boca con colmillos
	var hx: float = cx + 2.8 + strike * 1.5 - hurt * 1.2
	var hy: float = g - 9.8 + squash * 0.7 - strike * 0.8
	# Cuernos
	for side: int in [-1, 1]:
		var h0 := Vector2(hx + float(side) * 3.0, hy - 3.0)
		var h1 := h0 + Vector2(float(side) * 2.2 - strike * 0.8, -4.0)
		B.line(img, h0, h1, _gold[1], 2)
		_clamp_px(img, roundi(h1.x), roundi(h1.y), _gold[3])
	B.blob(img, hx, hy, 5.2, 4.4, _obs, 0.14)
	# Boca
	var ex: int = roundi(hx)
	var ey: int = roundi(hy)
	var open: int = 2 + roundi(strike * 2.6) + (1 if hurt > 0.7 else 0)
	B.rect(img, ex - 2, ey + 2, 6, open, Color("#180820"))
	if open > 2 and not dead:
		B.rect(img, ex - 1, ey + 2, 4, open - 1, vc[2] if not lit else cc[2])
	for tx: int in [ex - 2, ex, ex + 3]:
		_clamp_px(img, tx, ey + 2, Color("#fff4e0"))
	# Ojos bajo cejas pétreas
	for ox: int in [-3, 1]:
		match eyes:
			1:
				B.rect(img, ex + ox, ey, 2, 1, _obs[0])
			2:
				_clamp_px(img, ex + ox, ey - 1, B.INK)
				_clamp_px(img, ex + ox + 1, ey, _glass[3])
			_:
				B.rect(img, ex + ox, ey - 1, 2, 2, B.INK)
				_clamp_px(img, ex + ox + (1 if ox < 0 else 0), ey - 1, cc[3] if lit else cc[2])
				_clamp_px(img, ex + ox + (1 if ox < 0 else 0), ey, vc[2])
	B.outline(img)

	if lit:
		for i: int in range(5):
			var a: float = float(i) * 1.25 + t * 5.0
			_clamp_px(img, roundi(cx + cos(a) * (10.5 + strike * 2.5)), roundi(hy - 4.0 + sin(a) * 6.0), cc[3] if i % 2 == 0 else vc[3])
	return img


## Custodio de Vidriera (46x44, suelo en y=42). Caballero de obsidiana con mitra gótica,
## tabardo púrpura, núcleo de vacío en el pecho, maza-bobina y escudo ojival de vidriera.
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
	var vc: Array[Color] = _dead_v if dead else _void
	var cc: Array[Color] = _dead_v if dead else _cyan
	var g: float = 41.0
	var step: float = sin(t * TAU)
	var cx: float = 20.5 + _f(p, "lean") - wind * 2.0 + strike * 3.5 - open * 1.0 + step * 0.6 * move
	var dy: float = absf(cos(t * TAU)) * -1.0 * move + wind * 1.0 + strike * 2.0 + open * 3.0 + sin(t * TAU) * 0.5 * (1.0 - move) + hurt

	# Grebas de obsidiana con rodilleras doradas
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
		var foot := Vector2(20.5 + fs * (4.2 + strike * 1.8 + open) + cos(ph * TAU) * 2.0 * move, g - 1.5 - up)
		var hip := Vector2(cx + fs * 2.8, 29.0 + dy)
		var knee: Vector2 = (hip + foot) * 0.5 + Vector2(1.4 + open, 0.0)
		B.line(img, hip, knee, _obs[1], 3)
		B.line(img, knee, foot, _obs[2 if side < 0 else 1], 3)
		_clamp_px(img, roundi(knee.x), roundi(knee.y), _gold[3])
		B.rect(img, roundi(foot.x) - 2, roundi(foot.y) - 1, 5, 2, _obs[0])
		B.rect(img, roundi(foot.x) - 2, roundi(foot.y) - 1, 4, 1, _gold[2])

	# Maza-bobina de catedral en el brazo atrasado
	var sr := Vector2(cx - 5.5, 19.0 + dy)
	var hand: Vector2 = sr + Vector2(-2.0, 8.0 + cos(t * TAU) * 0.8).lerp(Vector2(-3.0, -7.5), wind).lerp(Vector2(13.5, 9.0), strike).lerp(Vector2(4.0, 12.0), open)
	var ang: float = lerpf(lerpf(lerpf(1.9, -1.85, wind), 0.72, strike), 1.12, open)
	hand += Vector2(-1.5, -3.0) * hurt
	var head: Vector2 = hand + Vector2(cos(ang), sin(ang)) * 8.5
	head.x = clampf(head.x, 6.5, 39.5)
	head.y = clampf(head.y, 6.5, g - 4.5)
	B.line(img, hand, head, _gold[1], 2)
	B.disc(img, head.x, head.y, 4.2, 4.2, _obs[0])
	B.blob(img, head.x, head.y, 3.4, 3.4, _obs, 0.12)
	# Anillos de bobina y chispa giratoria en la maza
	B.disc(img, head.x, head.y, 1.8, 1.8, cc[2] if wind + strike > 0.35 else vc[2])
	for i: int in range(4):
		var fa: float = ang + float(i) * PI * 0.5 + t * TAU * (0.25 if not dead else 0.0)
		_clamp_px(img, roundi(head.x + cos(fa) * 3.6), roundi(head.y + sin(fa) * 3.6), cc[3] if i == 0 and not dead else _gold[3])
	B.line(img, sr, hand, _obs[1], 3)
	B.rect(img, roundi(hand.x) - 1, roundi(hand.y) - 1, 3, 3, _gold[2])

	# Tabardo púrpura bajo la coraza y núcleo de vacío levitando en el pecho
	B.rect(img, roundi(cx) - 4, roundi(26.0 + dy), 9, 8, _robe[1])
	B.rect(img, roundi(cx) - 3, roundi(26.0 + dy), 2, 7, _robe[2])
	B.rect(img, roundi(cx), roundi(27.0 + dy), 1, 6, _gold[2])
	B.blob(img, cx, 22.0 + dy, 6.4, 5.4, _obs, 0.1)
	B.rect(img, roundi(cx) - 5, roundi(26.0 + dy), 11, 2, _gold[1])
	# Núcleo de vacío incrustado (muy brillante cuando queda abierto)
	B.disc(img, cx + 0.5, 21.8 + dy, 2.5 + open * 1.1, 2.8 + open * 1.0, vc[1])
	B.disc(img, cx + 0.5, 21.8 + dy, 1.6 + open * 0.8, 1.8 + open * 0.7, cc[2] if open > 0.5 or wind > 0.4 else vc[2])
	if (open > 0.5 or fposmod(t * 2.0, 1.0) < 0.35) and not dead:
		B.disc(img, cx + 0.5, 21.8 + dy, 1.0, 1.0, cc[3])
	# Hombreras puntiagudas con reborde de oro
	B.rect(img, roundi(cx) - 7, roundi(16.5 + dy), 15, 2, _obs[2])
	B.rect(img, roundi(cx) - 7, roundi(16.5 + dy), 14, 1, _gold[2])
	B.px(img, roundi(cx) - 7, roundi(15.5 + dy), _gold[3])
	B.px(img, roundi(cx) + 7, roundi(15.5 + dy), _gold[3])

	# Yelmo-mitra gótico con cuernos de bobina y hendidura luminosa
	var hd := Vector2(cx + 1.0 - hurt * 1.5 + open * 2.0, 11.4 + dy + open * 1.4 - strike)
	B.blob(img, hd.x, hd.y, 4.4, 4.4, _obs, 0.14)
	# Punta de mitra
	for r: int in range(5):
		var hw: int = maxi(0, 3 - r / 2)
		B.rect(img, roundi(hd.x) - hw, roundi(hd.y) - 4 - r, hw * 2 + 1, 1, _obs[2 if r < 3 else 3])
	B.rect(img, roundi(hd.x), roundi(hd.y) - 8, 1, 5, _gold[3])
	# Visor vertical y ojos
	B.rect(img, roundi(hd.x) - 2, roundi(hd.y) - 1, 6, 3, Color("#10061e"))
	if int(p.get("eyes", 0)) == 2:
		B.line(img, hd + Vector2(-2.0, -1.0), hd + Vector2(0.0, 1.0), _glass[3])
		B.line(img, hd + Vector2(2.0, 1.0), hd + Vector2(4.0, -1.0), _glass[3])
	elif int(p.get("eyes", 0)) == 1:
		B.rect(img, roundi(hd.x) - 1, roundi(hd.y), 4, 1, vc[0])
	else:
		var ec: Color = cc[3] if wind + strike > 0.45 else cc[2]
		B.rect(img, roundi(hd.x) - 1, roundi(hd.y) - 1, 1, 2, ec)
		B.rect(img, roundi(hd.x) + 2, roundi(hd.y) - 1, 1, 2, ec)

	# Escudo ojival de vidriera gótica emplomada en la mano delantera
	var sh: Vector2 = Vector2(cx + 9.0, 23.5 + dy) + Vector2(-8.5, 4.5) * wind * 0.6 + Vector2(-12.0, 5.5) * strike + Vector2(-9.5, 10.5) * open
	sh += Vector2(-2.0, 0.0) * block * 1.4
	sh.y = minf(sh.y, g - 9.0)
	var w: int = roundi(lerpf(4.0, 6.2, guard))
	var sx: int = roundi(sh.x)
	var sy: int = roundi(sh.y)
	B.line(img, Vector2(cx + 5.0, 18.5 + dy), sh, _obs[2], 3)
	# Silueta ojival con mosaico de rombos emplomados (violeta real, rubí oscuro y cian)
	for row: int in range(-9, 10):
		var shrink: int = 0
		if row < -4:
			shrink = (-4 - row)
		elif row > 4:
			shrink = (row - 4)
		var hw: int = maxi(1, w - shrink)
		var y: int = sy + row
		B.rect(img, sx - hw, y, hw * 2 + 1, 1, _obs[0])
		if hw > 1:
			for dx: int in range(-hw + 1, hw):
				var pane: Color = Color.WHITE
				if block <= 0.5:
					if dead:
						pane = _obs[1]
					elif absi(dx) + absi(row) <= 3:
						pane = _glass[2] if dx <= 0 else _glass[1]
					elif (dx < 0) == (row < 0):
						pane = vc[1] if dx < 0 else vc[0]
					else:
						pane = cc[1] if row < 0 else _robe[2]
					if not dead and (dx == -hw + 1 and row == -3):
						pane = vc[3]
				_clamp_px(img, sx + dx, y, pane)
		_clamp_px(img, sx - hw, y, _gold[2])
		_clamp_px(img, sx + hw, y, _gold[1])
	# Cruz dorada emplomada sobre la vidriera con gema central pulsante
	B.rect(img, sx, sy - 7, 1, 15, _gold[3] if block < 0.5 else Color.WHITE)
	B.rect(img, sx - w + 1, sy - 1, w * 2 - 1, 2, _gold[2] if block < 0.5 else Color.WHITE)
	_clamp_px(img, sx, sy - 1, cc[3] if (not dead and int(t * 8.0) % 2 == 0) else _glass[3])
	B.outline(img)

	if strike > 0.6 and not dead:
		for i: int in range(8):
			var a: float = lerpf(-1.8, 0.55, float(i) / 7.0)
			var ax: int = roundi(cx + 2.0 + cos(a) * 16.0)
			var ay: int = roundi(21.0 + dy + sin(a) * 15.0)
			_clamp_px(img, ax, ay, cc[3] if i % 2 == 0 else vc[3])
			if i > 3:
				_clamp_px(img, ax + 1, ay, vc[2])
	if block > 0.4:
		for d: Vector2 in [Vector2(1.0, -0.55), Vector2(1.2, 0.1), Vector2(0.9, 0.65)]:
			var p0: Vector2 = sh + d * 6.5
			var p1: Vector2 = sh + d * 9.5
			if p1.x < 44.5 and p1.y > 1.5 and p1.y < 42.5:
				B.line(img, p0, p1, cc[3])
	if open > 0.5 and not dead:
		for i: int in range(3):
			var a: float = t * TAU + float(i) * TAU / 3.0
			_clamp_px(img, roundi(hd.x + cos(a) * 7.0), roundi(hd.y - 9.0 + sin(a) * 2.0), cc[3] if i % 2 == 0 else _gold[3])
	return img


static func _shot(_id: String) -> Image:
	var img: Image = B.canvas(14, 10)
	for i: int in range(6):
		var r: float = maxf(0.8, 2.6 * (1.0 - float(i) / 6.0))
		B.disc(img, 9.0 - float(i), 5.0, r, r, _void[2] if i > 2 else _cyan[2])
	B.disc(img, 9.6, 5.0, 2.4, 2.4, _cyan[2])
	B.disc(img, 10.0, 5.0, 1.3, 1.3, _cyan[3])
	B.px(img, 7, 3, _gold[3])
	B.px(img, 7, 7, _gold[3])
	B.outline(img)
	return img
