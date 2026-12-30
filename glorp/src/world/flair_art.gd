class_name FlairArt
extends RefCounted
## Dibujos de WeaponFlair: motas, filos sueltos, remates, dibujo propio de los Únicos, proyectiles
## mágicos y sus rastros. Solo pinta sobre el CanvasItem que se le pasa; no guarda estado.

const INK: Color = Color("#17141f")
const SOOT: Color = Color("#4a2c26")
const FLAT: float = 0.6

## Sellos: '#' tinta, d/b/s sombra, cuerpo y brillo, f/g motas, o sombra de las motas.
const STAMPS: Dictionary = {
	"skull": [".bbb.", "bsssb", "b#s#b", ".sbs.", ".b.b."],
	"crown": ["f..f..f", "f.fff.f", "fffffff", "ogfgfgo"],
	"fish": ["......bb....", "f..bbbbbb...", "ffbbsbbbs#b.", ".fbbbsbbbbbb", "ffbbbbbbbb..", "f..ddbbd...."],
	"flake": ["...s...", ".s.b.s.", "..bsb..", "sbsssbs", "..bsb..", ".s.b.s.", "...s..."],
	"eye": ["..ffffff..", ".fgg##ggf.", "fggg##gggf", ".fgg##ggf.", "..ffffff.."],
}
## Proyectiles mirando a la derecha.
const SHOTS: Dictionary = {
	"dart": ["..dd......", "dddbbdd...", ".dbbssbbd.", "dbbssssssb", ".dbbssbbd.", "dddbbdd...", "..dd......"],
	"volt": ["....s......", "..b..b...s.", "...bssb.b..", "s.bssssb...", ".bsssssssbs", "...bssssb..", "..b.bssb...", ".s...b..b..", ".......s..."],
	"page": [".########..", "#fffffffo#.", "#foooooffo#", "#fffffffff#", "#fooobofff#", "#fffffffff#", ".#oo######.", "..##......."],
	"dawn": ["......f....", ".f..bbb..f.", "...bssbb...", "f.bssssbf..", "ffbssssssbf", "f.bssssbf..", "...bssbb...", ".f..bbb..f.", "......f...."],
	"staple": ["##########.", "#ffffffffb#", "#fo#######.", "#fo#.......", "#fo#######.", "#ffffffffb#", "##########."],
	"astro": ["...bbbbb...", "..b..f..b..", ".b..sss..b.", "b..sssss..b", "bfsssssssfb", "b..sssss..b", ".b..sss..b.", "..b..f..b..", "...bbbbb..."],
	"wave": [".b..b...s...", "..b..b...s..", "...b..b..ss.", "...b..b...s.", "...b..b...ss", "...b..b...s.", "...b..b..ss.", "..b..b...s..", ".b..b...s..."],
	"flake": ["....f.f....", "..s..s..s..", "...b.s.b...", "f...bsb...f", ".sssssssss.", "f...bsb...f", "...b.s.b...", "..s..s..s..", "....f.f...."],
	"aurora": ["f...........", ".ff..bbb....", "..ggbssbb...", "ffggssssbb..", ".gggsssssbbf", "ffggssssbb..", "..ggbssbb...", ".ff..bbb....", "f..........."],
	"voidstar": ["......s......", "......bs.....", ".....#bs#....", ".....#bb#....", "..###fggf##..", ".sbbbg##gbb..", "ssbbbg##gbbbs", "..bbbg##gbbs.", "..##fggf###..", "....#bb#.....", "....#sb#.....", ".....sb......", "......s......"],
	"saw": ["....b.bb.....", ".b.dbbbbd.b..", "..dbbssbbdb..", ".dbbs##sbbd..", "bbbs#ff#sbbb.", ".bbs#ff#sbbb.", "bbbbs##sbbb..", ".dbbbssbbbdb.", "..dbbbbbbd...", ".b.dbbbbd.b..", "....bb.b....."],
	"moon": ["....#####....", "..##bbbbb##..", ".#bbbdddbs#..", "#bbd####.#s#.", "#bd#......##.", "#bd#.........", "#bd#......##.", "#bbd####.#s#.", ".#bbbdddbs#..", "..##bbbbb##..", "....#####...."],
	"sickle": ["..######.....", ".#ssssss##...", "#sffffbbss#..", "#f####ffbbs#.", ".#....##fbs#.", "........#fb#.", "........#fb#.", ".......#oo#..", "......#oo#...", ".....#oo#....", "......##....."],
	"plasma": ["..s......b...", "...bb..bb..s.", "..bssbbssb...", ".bs..ss..sb..", "s.b.s##s.b...", "..bss##ssbs..", "..b.s##s.b..s", ".bs..ss..sb..", "..bssbbssb...", ".s.bb..bb....", "...b......s.."],
}

static var _shots: Dictionary = {}


static func px(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	ci.draw_rect(Rect2((p - Vector2(s, s) * 0.5).round(), Vector2(s, s)), col)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, s: float, col: Color) -> void:
	if a.x == b.x or a.y == b.y: # recta: un solo rectángulo
		var from: Vector2 = (a.min(b) - Vector2(s, s) * 0.5).round()
		ci.draw_rect(Rect2(from, (a.max(b) - Vector2(s, s) * 0.5).round() - from + Vector2(s, s)), col)
		return
	var n: int = clampi(ceili(a.distance_to(b) / maxf(1.0, s * 0.8)), 1, 120)
	for i: int in range(n + 1):
		ci.draw_rect(Rect2((a.lerp(b, float(i) / float(n)) - Vector2(s, s) * 0.5).round(), Vector2(s, s)), col)


static func plus(ci: CanvasItem, p: Vector2, arm: float, col: Color, core: Color) -> void:
	line(ci, p - Vector2(arm, 0.0), p + Vector2(arm, 0.0), 1.0, col)
	line(ci, p - Vector2(0.0, arm), p + Vector2(0.0, arm), 1.0, col)
	px(ci, p, 1.0 if arm < 3.0 else 2.0, core)


static func ring(ci: CanvasItem, at: Vector2, r: float, s: float, col: Color, squash: float = 1.0) -> void:
	var n: int = clampi(int(r * 4.0), 8, 90)
	for i: int in range(n):
		var a: float = TAU * float(i) / float(n)
		px(ci, at + Vector2(cos(a), sin(a) * squash) * r, s, col)


static func zigzag(ci: CanvasItem, a: Vector2, b: Vector2, wild: float, seed_i: int, col: Color, core: Color) -> void:
	var n: int = clampi(int(a.distance_to(b) / 7.0), 2, 9)
	var side: Vector2 = (b - a).normalized().orthogonal()
	var from: Vector2 = a
	for i: int in range(1, n + 1):
		var to: Vector2 = b if i == n else a.lerp(b, float(i) / float(n)) + side * wild * (rnd(seed_i, i) * 2.0 - 1.0)
		line(ci, from, to, 2.0, col)
		line(ci, from, to, 1.0, core)
		from = to


static func rnd(seed_i: int, i: int) -> float:
	return float(hash([seed_i, i]) & 0xFFFF) / 65535.0


static func _tone(f: WeaponFlair, c: String) -> Color:
	match c:
		"#":
			return INK
		"d":
			return f.ink[0]
		"b":
			return f.ink[1]
		"s":
			return f.ink[2]
		"f":
			return f.fleck[1]
		"g":
			return f.fleck[0]
	return f.fleck[2]


static func stamp(ci: CanvasItem, f: WeaponFlair, id: String, at: Vector2, alpha: float) -> void:
	var rows: Array = STAMPS[id]
	var from: Vector2 = (at - Vector2(float((rows[0] as String).length()), float(rows.size())) * 0.5).round()
	for y: int in range(rows.size()):
		var row: String = rows[y]
		for x: int in range(row.length()):
			if row[x] != ".":
				ci.draw_rect(Rect2(from + Vector2(x, y), Vector2.ONE), Color(_tone(f, row[x]), alpha))


# --- Motas --------------------------------------------------------------------------

## Una mota de la materia del arma. p: dónde nace; heart: hacia dónde se traga (vacío); way: hacia
## dónde sale despedida; u: 0..1 de su vida.
static func fleck(ci: CanvasItem, f: WeaponFlair, p: Vector2, heart: Vector2, way: Vector2, u: float, i: int, r: float, size: float) -> void:
	# Con daño añadido, una de cada tres lleva el otro color
	var other: bool = f.second >= 0 and i % 3 == 1
	var hi: Color = f.accent.lerp(Color.WHITE, 0.4) if other else f.fleck[0]
	var mid: Color = f.accent if other else f.fleck[1]
	var low: Color = f.accent.darkened(0.4) if other else f.fleck[2]
	match f.matter:
		"clean":
			if u < 0.55:
				line(ci, p, p + way * (5.0 * (1.0 - u)), 1.0, hi)
		"spark":
			p += way * (16.0 * u) * (0.6 + r) + Vector2(0.0, 13.0 * u * u)
			if u < 0.7:
				px(ci, p - way * 2.5, 1.0, mid)
			px(ci, p, size if u < 0.4 else 1.0, hi if u < 0.4 else mid)
		"splinter":
			p += way * 12.0 * u + Vector2(0.0, -9.0 * sin(u * PI) + 11.0 * u * u)
			var arm: Vector2 = Vector2.from_angle(r * TAU + u * 9.0) * (1.6 + r * 1.4)
			line(ci, p - arm, p + arm, 1.0, mid if i % 2 == 0 else hi)
			px(ci, p - arm, 1.0, low)
		"ember":
			p += way * 5.0 * u + Vector2(sin(u * 8.0 + r * 6.0) * 2.0, -17.0 * u * (0.5 + r))
			px(ci, p, 2.0 if u < 0.45 and size >= 1.0 else 1.0, hi if u < 0.3 else (mid if u < 0.7 else SOOT))
		"frost":
			p += way * 6.0 * u + Vector2(0.0, 12.0 * u * u)
			if u < 0.6: # esquirla
				px(ci, p, 2.0, mid)
				px(ci, p - Vector2(0.0, 2.0), 1.0, hi)
				px(ci, p + Vector2(0.0, 2.0), 1.0, low)
			else: # escarcha que se posa
				line(ci, p - Vector2(1.5, 0.0), p + Vector2(1.5, 0.0), 1.0, Color(hi, 2.0 - 2.0 * u))
		"arc":
			if (i + int(u * 9.0)) % 3 != 0:
				var a: Vector2 = way.rotated((r - 0.5) * 2.0)
				var knee: Vector2 = p + a * 3.0 + a.orthogonal() * (2.5 if i % 2 == 0 else -2.5)
				var end: Vector2 = knee + a.rotated(-0.6 if i % 2 == 0 else 0.6) * (5.0 - 3.0 * u)
				line(ci, p, knee, 1.0, mid)
				line(ci, knee, end, 1.0, hi)
		"drip":
			p += way * 8.0 * u + Vector2(0.0, -4.0 * sin(u * PI) + 17.0 * u * u)
			if u < 0.72:
				px(ci, p, 2.0 if size >= 1.0 else 1.0, mid)
				px(ci, p - Vector2(0.0, 2.0), 1.0, hi if i % 2 == 0 else mid)
			else: # salpica
				line(ci, p - Vector2(2.0, 0.0), p + Vector2(2.0, 0.0), 1.0, Color(low, 3.4 - 3.4 * u))
		"void":
			p = p.lerp(heart, u * u)
			px(ci, p, 3.0 if u < 0.5 else 2.0, low)
			px(ci, p + (p - heart).normalized() * 2.0, 1.0, mid if other else f.ink[2 if i % 2 == 0 else 1])
		"cross":
			p += Vector2(0.0, -9.0 * u)
			if (i + int(u * 8.0)) % 4 != 0 and u < 0.85:
				plus(ci, p, maxf(1.0, roundf((2.0 + r) * size * (1.0 - u * 0.6))), mid, hi)
		"soul":
			p += Vector2(sin(u * 6.0 + r * 6.0) * 3.0, -15.0 * u)
			var a: float = 1.0 - u * u
			px(ci, p, 2.0, Color(hi, a))
			for k: int in range(1, 4):
				px(ci, p + Vector2(sin(u * 6.0 + r * 6.0 - float(k) * 0.7) * 2.0, float(k) * 2.0), 1.0, Color(mid if other else f.ink[1] as Color, a))
		"paper":
			p += way * 9.0 * u + Vector2(sin(u * 9.0 + r * 6.0) * 4.0, -5.0 * u + 9.0 * u * u)
			var flat: bool = (int(u * 8.0) + i) % 2 == 0
			ci.draw_rect(Rect2(p.round(), Vector2(4.0, 2.0) if flat else Vector2(2.0, 4.0)), low)
			ci.draw_rect(Rect2(p.round(), Vector2(3.0, 2.0) if flat else Vector2(2.0, 3.0)), hi if i % 2 == 0 else mid)
		"bubble":
			p += way * 4.0 * u + Vector2(sin(u * 5.0 + r * 6.0) * 2.0, -12.0 * u)
			if u < 0.8:
				var br: float = 1.5 + float(i % 2)
				ring(ci, p, br, 1.0, mid)
				px(ci, p + Vector2(-br * 0.5, -br * 0.5), 1.0, Color.WHITE)
			else:
				for k: int in range(4):
					px(ci, p + Vector2.from_angle(PI * 0.5 * float(k) + 0.7) * 4.0, 1.0, hi)


# --- Remate del gesto -----------------------------------------------------------------

## Lo que cierra el gesto en la punta. u: 0..1 desde que llega.
static func finish(ci: CanvasItem, f: WeaponFlair, at: Vector2, dir: Vector2, u: float, size: float) -> void:
	if u <= 0.0 or u >= 1.0:
		return
	var side: Vector2 = dir.orthogonal()
	var hi: Color = f.ink[2]
	var mid: Color = f.ink[1]
	match f.finish:
		"star":
			plus(ci, at, roundf(size * (1.0 - u)), mid, hi)
			if size > 5.0 and u < 0.5:
				for k: int in range(4):
					px(ci, at + Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(k)) * size * 0.45, 1.0, hi)
		"ring":
			ring(ci, at, 2.0 + size * sqrt(u), 1.0, Color(mid, 1.0 - u), 0.7)
			if f.heavy:
				ring(ci, at, 1.0 + size * 0.55 * sqrt(u), 1.0, Color(hi, 1.0 - u), 0.7)
		"hook":
			# La punta se enrosca hacia abajo
			for k: int in range(int(size * 1.6 * (1.0 - u)) + 1):
				var a: float = float(k) / (size * 1.6) * 2.6
				px(ci, at + (dir * sin(a) + Vector2(0.0, 1.0 - cos(a))) * size * 0.6, 1.0 if k > int(size * 0.6) else 2.0, mid if k > 2 else hi)
		"fork":
			for s: float in [-1.0, 1.0]:
				var way: Vector2 = (dir + side * s * 0.8).normalized()
				line(ci, at + way * size * u * 0.7, at + way * size * minf(1.0, 0.5 + u), 1.0, hi if u < 0.4 else mid)
		"cross":
			var r: float = size * (0.7 + 0.5 * u)
			if u < 0.8:
				line(ci, at - Vector2(0.0, r), at + Vector2(0.0, r * 0.8), 2.0 if u < 0.35 else 1.0, mid)
				line(ci, at - Vector2(r * 0.6, r * 0.25), at + Vector2(r * 0.6, -r * 0.25), 1.0, hi)
		"splash":
			for k: int in range(5):
				var a: float = lerpf(-2.7, -0.4, float(k) / 4.0)
				var p: Vector2 = at + Vector2(cos(a), sin(a)) * size * 1.1 * sqrt(u) + Vector2(0.0, size * 1.3 * u * u)
				px(ci, p, 2.0 if u < 0.55 else 1.0, f.fleck[k % 2])
		"sun":
			var r: float = maxf(1.0, size * 0.4 * (1.0 - u))
			ci.draw_circle(at.round(), r, mid)
			px(ci, at, maxf(1.0, r), hi)
			for k: int in range(8):
				if (k + int(u * 6.0)) % 2 == 0:
					var way := Vector2.from_angle(TAU * float(k) / 8.0)
					line(ci, at + way * (r + 2.0), at + way * (r + 1.0 + size * 0.45), 1.0, f.fleck[1])


# --- Únicos -------------------------------------------------------------------------

## Dibujo propio de cada Único. fx trae el gesto (kind, dir, radius, flip) y el origen es el suyo;
## en "hit" es el cuerpo golpeado.
static func unique(fx: WeaponFx, f: WeaponFlair, u: float) -> void:
	var hit: bool = fx.kind == "hit"
	var fade: float = minf(1.0, 2.2 - 2.2 * u)
	var side: Vector2 = fx.dir.orthogonal()
	var turn: float = -1.0 if fx.flip else 1.0
	match f.detail:
		"seal":
			# Único sin nombre propio: cuatro rombos en órbita
			for k: int in range(4):
				var p: Vector2 = _spot(fx) + Vector2.from_angle(TAU * float(k) / 4.0 + u * 2.5) * (5.0 + 6.0 * u)
				line(fx, p - Vector2(0.0, 1.0), p + Vector2(0.0, 1.0), 1.0, Color(f.ink[2] as Color, fade))
				line(fx, p - Vector2(1.0, 0.0), p + Vector2(1.0, 0.0), 1.0, Color(f.ink[1] as Color, fade))
		"spine":
			# Espinas que brotan de la herida y gotean savia
			for k: int in range(3 if hit else 0):
				var way: Vector2 = fx.dir.rotated((float(k) - 1.0) * 0.7)
				var long: float = 13.0 * minf(1.0, u * 4.0) * (1.0 - 0.6 * u)
				line(fx, way * 2.0, way * long, 2.0, f.fleck[2])
				line(fx, way * 3.0, way * (long + 3.0), 1.0, f.ink[1])
		"chrono":
			# El mismo pinchazo, tres veces a destiempo, y un reloj en la punta
			if not hit:
				for k: int in range(2):
					var late: float = u - 0.18 * float(k + 1)
					if late > 0.0 and late < 0.6:
						var way: Vector2 = fx.dir.rotated((0.17 if k == 0 else -0.17) * turn)
						line(fx, way * fx.radius * (0.25 + late), way * fx.radius * 0.92, 1.0, f.fleck[1] if k == 0 else f.ink[1])
			var at: Vector2 = Vector2.ZERO if hit else fx.dir * fx.radius
			for k: int in range(8):
				var a: float = TAU * float(k) / 8.0
				px(fx, at + Vector2.from_angle(a) * 9.0, 1.0 if k % 2 == 1 else 2.0, Color(f.fleck[1] as Color, fade))
			line(fx, at, at + Vector2.from_angle(floorf(u * 6.0) * PI * 0.25 - PI * 0.5) * 6.0, 1.0, Color(f.fleck[0] as Color, fade))
		"gears":
			if hit:
				return
			for k: int in range(2):
				var p: Vector2 = fx.dir.rotated(0.5 if k == 0 else -0.42) * (9.0 + 27.0 * sqrt(u)) + Vector2(0.0, 12.0 * u * u - 6.0 * sin(u * PI))
				_gear(fx, p, 4.0 if k == 0 else 3.0, u * 5.0 * (1.0 if k == 0 else -1.0), Color(f.fleck[1] as Color, fade), Color(f.fleck[2] as Color, fade))
			if u < 0.55:
				for k: int in range(3):
					var way: Vector2 = fx.dir.rotated(lerpf(-0.6, 0.6, rnd(fx.salt(), k)))
					zigzag(fx, way * 6.0, way * (24.0 + 14.0 * rnd(fx.salt(), k + 5)), 6.0, fx.salt() + k + int(u * 12.0) * 7, f.ink[1], f.ink[2])
		"crimson":
			if hit:
				# Dos tajos rojos en aspa
				for s: float in [-1.0, 1.0]:
					var cut: Vector2 = (fx.dir + side * s).normalized() * 13.0
					line(fx, -cut * (1.0 - u), cut, 2.0 if u < 0.4 else 1.0, f.fleck[1])
			elif u > 0.12:
				fx.arc((u - 0.12) / 0.88, 1.35, 3, fx.radius * 0.80, [f.fleck[2], f.fleck[1], f.fleck[0]])
		"echo":
			# Las estrellas vuelven del eco: siluetas que retroceden hacia quien las lanzó
			for k: int in range(3):
				var late: float = u - 0.12 * float(k)
				if late > 0.0:
					_star4(fx, -fx.dir * (24.0 * late + 4.0 * float(k)) if hit else fx.dir * 24.0 * (1.0 - late), 5.0 - float(k), late * 6.0, Color(f.fleck[1 if k > 0 else 0] as Color, fade * (1.0 - 0.25 * float(k))))
		"horizon":
			# Una línea helada de lado a lado y estrellas de seis puntas sobre ella
			var at: Vector2 = Vector2(0.0, 5.0) if hit else fx.dir * 6.0
			var wide: float = (12.0 if hit else 25.0) * minf(1.0, u * 3.5)
			line(fx, at - Vector2(wide, 0.0), at + Vector2(wide, 0.0), 1.0, Color(f.ink[1] as Color, fade))
			line(fx, at - Vector2(wide * 0.6, -2.0), at + Vector2(wide * 0.6, 2.0), 1.0, Color(f.fleck[1] as Color, fade * 0.7))
			for s: float in ([0.0] if hit else [-0.72, 0.72]):
				stamp(fx, f, "flake", at + Vector2(wide * s, -5.0 - 7.0 * u), fade)
		"choir":
			# Las almas salen de donde pega la hoja y suben cantando
			var n: int = 1 if hit else 4
			for k: int in range(n):
				var born := Vector2.ZERO if hit else Vector2(lerpf(-0.75, 0.75, float(k) / 3.0) * fx.radius, (float(k % 2) - 0.5) * 18.0)
				var p: Vector2 = born + Vector2(sin(u * 7.0 + float(k) * 2.0) * 3.0, -8.0 - 20.0 * u)
				stamp(fx, f, "skull", p, fade)
				for j: int in range(3):
					px(fx, p + Vector2(sin(u * 7.0 + float(k) * 2.0 - float(j)) * 2.0, 4.0 + float(j) * 2.0), 1.0, Color(f.ink[1] as Color, fade * 0.7))
		"vitrail":
			# Ventanas ojivales de colores que se levantan y se rompen
			if hit:
				return
			for k: int in range(3):
				var at := Vector2((float(k) - 1.0) * fx.radius * 0.62, 6.0 - 8.0 * float(k % 2))
				var tall: float = (17.0 if k == 1 else 13.0) * minf(1.0, u * 4.0)
				var glass: Color = [Color("#ff6a5c"), Color("#ffd24a"), Color("#5cb8ff")][k]
				if u < 0.55:
					_lancet(fx, at, tall, glass, f.ink[0], f.ink[2])
				else:
					for j: int in range(6):
						var way := Vector2.from_angle(rnd(k, j) * TAU)
						px(fx, at - Vector2(0.0, tall * 0.5) + way * (4.0 + 22.0 * (u - 0.55)) + Vector2(0.0, 40.0 * (u - 0.55) * (u - 0.55)), 2.0, Color([glass, f.ink[2]][j % 2] as Color, fade))
		"jitter":
			# Un aro que no se está quieto
			var at: Vector2 = Vector2.ZERO if hit else fx.dir * 9.0
			var r: float = 7.0 + 9.0 * u
			var step: int = int(u * 9.0)
			var from: Vector2 = Vector2.INF
			for k: int in range(11):
				var a: float = TAU * float(k % 10) / 10.0
				var to: Vector2 = at + Vector2.from_angle(a) * (r + (rnd(step, k % 10) - 0.5) * 8.0)
				if from != Vector2.INF:
					line(fx, from, to, 1.0, Color(f.ink[1 if k % 2 == 0 else 2] as Color, fade))
				from = to
		"noon":
			# Un sol pequeño que recorre el tajo y quema a su paso
			var at: Vector2 = Vector2(0.0, -3.0) if hit else fx.dir.rotated(turn * lerpf(-0.9, 0.9, minf(1.0, u * 1.6))) * fx.radius
			var r: float = 5.0 * (1.0 - 0.7 * u)
			for k: int in range(8):
				var way := Vector2.from_angle(TAU * float(k) / 8.0 + u * 1.5)
				line(fx, at + way * (r + 2.0), at + way * (r + (6.0 if k % 2 == 0 else 4.0)), 1.0, Color(f.ink[1] as Color, fade))
			fx.draw_circle(at.round(), r, f.ink[1])
			fx.draw_circle(at.round(), r * 0.6, f.ink[2])
		"crown":
			# La corona del primer rey, sobre la última vértebra o sobre quien la prueba
			stamp(fx, f, "crown", (Vector2(0.0, -15.0) if hit else fx.dir.rotated(turn * 1.0) * fx.radius) + Vector2(0.0, -4.0 * sin(minf(1.0, u * 1.5) * PI)), fade)
		"rod":
			# Cae un rayo sobre el blanco: nunca es del que dispara
			if hit:
				if u < 0.65:
					zigzag(fx, Vector2(5.0, -58.0), Vector2(0.0, 2.0), 8.0, fx.salt() + int(u * 6.0), f.ink[1], f.ink[2])
				ring(fx, Vector2(0.0, 6.0), 3.0 + 12.0 * u, 1.0, Color(f.ink[1] as Color, fade), FLAT)
			else:
				for s: float in [-1.0, 1.0]:
					zigzag(fx, side * s * 3.0, side * s * (5.0 + 11.0 * u) - fx.dir * 7.0, 4.0, fx.salt() + int(u * 7.0), f.ink[1], f.ink[2])
		"jaws":
			# Dos filas de dientes que se cierran sobre el plato
			if not hit:
				return
			var at := Vector2.ZERO
			var gap: float = 10.0 * pow(1.0 - minf(1.0, u * 2.4), 2.0)
			for s: float in [-1.0, 1.0]:
				for k: int in range(5):
					var x: float = (float(k) - 2.0) * 5.0
					var y: float = s * (gap + 5.0 - absf(float(k) - 2.0) * 0.9)
					for j: int in range(5):
						var w: float = 4.0 - float(j)
						if w > 0.0:
							fx.draw_rect(Rect2((at + Vector2(x - w * 0.5, y - s * float(j) * 1.0)).round(), Vector2(w, 1.0)), Color(f.ink[2] if j > 0 else f.fleck[1], fade))
		"basilisk":
			# El ojo se abre donde han entrado las zarpas
			if hit:
				if u < 0.85:
					stamp(fx, f, "eye", Vector2(0.0, -15.0), fade)
			else:
				for k: int in range(2):
					fx.arc(maxf(0.0, u - 0.08 * float(k)), 0.95, 1, fx.radius - 21.0 - 5.0 * float(k), [f.fleck[2], f.fleck[1], f.fleck[0]])
		"fish":
			# Su Majestad salta. Se agradece la reverencia
			var at: Vector2 = (Vector2(0.0, -8.0) if hit else fx.dir * fx.radius * 0.95) + Vector2(0.0, -13.0 * sin(u * PI))
			if hit:
				stamp(fx, f, "fish", at, fade)
				stamp(fx, f, "crown", at + Vector2(3.0, -5.0), fade)
			for k: int in range(7):
				var a: float = lerpf(-2.9, -0.24, float(k) / 6.0)
				px(fx, (Vector2(0.0, 4.0) if hit else fx.dir * fx.radius) + Vector2(cos(a), sin(a)) * 15.0 * sqrt(u) + Vector2(0.0, 13.0 * u * u), 2.0 if k % 2 == 0 else 1.0, Color("#8fd6ee", fade))
		"aurora":
			# Media esfera sobre el horizonte y cortinas de luz que no terminan de caer
			var at: Vector2 = Vector2(0.0, -4.0) if hit else fx.dir * 8.0 + Vector2(0.0, -4.0)
			var rose := Color("#ff8cb0")
			var mint := Color("#8cf0c4")
			for k: int in range(29):
				var x: float = float(k) - 14.0
				var foot: float = 6.0 + 2.5 * sin(x * 0.42 + u * 5.0)
				var tall: float = (9.0 + 3.0 * sin(x * 0.75 - u * 7.0)) * minf(1.0, u * 4.0) * (1.0 - absf(x) / 22.0)
				var tone: Color = rose.lerp(mint, 0.5 + 0.5 * sin(x * 0.22 + 1.0))
				for part: int in range(3): # se deshace hacia arriba
					fx.draw_rect(Rect2((at + Vector2(x, -foot - tall * float(part + 1) / 3.0)).round(), Vector2(1.0, ceilf(tall / 3.0))), Color(tone, (0.8 - 0.25 * float(part)) * fade))
			for y: int in range(5):
				var half: float = sqrt(25.0 - float(y * y))
				fx.draw_rect(Rect2((at + Vector2(-half, -float(y))).round(), Vector2(half * 2.0, 1.0)), Color(f.ink[2 if y < 3 else 1] as Color, fade))
			line(fx, at + Vector2(-14.0, 1.0), at + Vector2(14.0, 1.0), 1.0, Color(f.ink[1] as Color, fade))
		"singular":
			# Disco negro con la luz doblada alrededor, en la punta del rayo
			var at: Vector2 = Vector2.ZERO if hit else fx.dir * 8.0
			var r: float = 6.0 * (1.0 - u * 0.6)
			for k: int in range(9):
				var a: float = TAU * float(k) / 9.0 + u * 4.0
				px(fx, at + Vector2.from_angle(a) * (r + 13.0 * (1.0 - u)), 2.0 if k % 3 == 0 else 1.0, Color(f.ink[1] as Color, fade))
			ring(fx, at, r + 2.0, 1.0, Color(f.ink[2] as Color, fade))
			line(fx, at - Vector2(r + 8.0, 0.0), at + Vector2(r + 8.0, 0.0), 1.0, Color(f.ink[1] as Color, fade))
			fx.draw_circle(at.round(), r, INK)


# Punto donde se ve el remate de cada gesto.
static func _spot(fx: WeaponFx) -> Vector2:
	match fx.kind:
		"hit":
			return Vector2.ZERO
		"light", "heavy", "stab", "lance":
			return fx.dir * fx.radius * 0.95
		"slam":
			return Vector2(0.0, -4.0)
	return fx.dir * 8.0


static func _gear(ci: CanvasItem, at: Vector2, r: float, spin: float, col: Color, dark: Color) -> void:
	for k: int in range(8):
		px(ci, at + Vector2.from_angle(TAU * float(k) / 8.0 + spin) * (r + 1.0), 2.0, dark)
	ci.draw_circle(at.round(), r, col)
	ci.draw_circle(at.round(), r * 0.4, INK)


static func _star4(ci: CanvasItem, at: Vector2, r: float, spin: float, col: Color) -> void:
	for k: int in range(4):
		var a: float = TAU * float(k) / 4.0 + spin
		line(ci, at + Vector2.from_angle(a) * r, at + Vector2.from_angle(a + PI * 0.25) * r * 0.35, 1.0, col)
		line(ci, at + Vector2.from_angle(a + PI * 0.25) * r * 0.35, at + Vector2.from_angle(a + PI * 0.5) * r, 1.0, col)


static func _lancet(ci: CanvasItem, foot: Vector2, tall: float, glass: Color, frame: Color, shine: Color) -> void:
	for y: int in range(int(tall)):
		var half: float = 4.0
		var left: float = tall - float(y)
		if left < 7.0:
			half = roundf(4.0 * sqrt(left / 7.0))
		var row: Vector2 = foot - Vector2(half, float(y))
		ci.draw_rect(Rect2(row.round(), Vector2(half * 2.0, 1.0)), Color(glass, 0.62))
		ci.draw_rect(Rect2(row.round(), Vector2.ONE), shine if y % 5 == 0 else frame)
		ci.draw_rect(Rect2((foot + Vector2(half, -float(y))).round(), Vector2.ONE), frame)
	ci.draw_rect(Rect2((foot - Vector2(0.0, tall)).round(), Vector2(1.0, tall)), frame)


# --- Proyectiles --------------------------------------------------------------------

## Dibujo del proyectil de esa firma, o null si vale el de siempre.
static func shot_texture(f: WeaponFlair) -> Texture2D:
	if not SHOTS.has(f.shot):
		return null
	var key: String = f.shot + (f.ink[1] as Color).to_html(false)
	if not _shots.has(key):
		var rows: Array = SHOTS[f.shot]
		var wide: int = 0
		for r: String in rows:
			wide = maxi(wide, r.length())
		var img: Image = Image.create(wide, rows.size(), false, Image.FORMAT_RGBA8)
		for y: int in range(rows.size()):
			var row: String = rows[y]
			for x: int in range(row.length()):
				if row[x] != ".":
					img.set_pixel(x, y, _tone(f, row[x]))
		_shots[key] = ImageTexture.create_from_image(img)
	return _shots[key]


## Rastro. back: hacia atrás en el espacio del nodo; up: arriba del mundo en ese mismo espacio.
static func trail(ci: CanvasItem, f: WeaponFlair, back: Vector2, up: Vector2, flown: float, time: float, start: float) -> void:
	var side: Vector2 = back.orthogonal()
	var n: int = 5 + f.rarity / 2
	var gap: float = 3.4 + float(f.grain % 5) * 0.25
	var beat: int = int(time * 24.0)
	var last: Vector2 = back * start * 0.5
	for i: int in range(n):
		var far: float = start + float(i) * gap
		if far > flown:
			break
		var p: Vector2 = back * far
		var a: float = 1.0 - float(i) / float(n)
		var mid: Color = Color(f.accent if f.second >= 0 and i % 3 == 1 else f.fleck[1] as Color, a)
		var body := Color(f.ink[1] as Color, a)
		match f.matter:
			"ember":
				p += up * (float(i) * 1.3) + side * sin(time * 26.0 + float(i) * 1.7) * 1.5
				px(ci, p, 3.0 if i == 0 else (2.0 if i < 3 else 1.0), body if i < 2 else mid)
			"frost":
				p += -up * float(i) * 0.9 + side * (2.0 if i % 2 == 0 else -2.0)
				px(ci, p, 2.0 if i < 3 else 1.0, mid)
				px(ci, p + up * 2.0, 1.0, Color(f.ink[2] as Color, a))
			"arc":
				p += side * (rnd(beat, i) - 0.5) * 7.0
				line(ci, last, p, 1.0, body if i % 2 == 0 else mid)
			"drip":
				p += -up * float(i * i) * 0.45
				px(ci, p, 2.0 if i < 3 else 1.0, mid)
			"void":
				p += side * sin(time * 18.0 + float(i)) * 1.5
				px(ci, p, maxf(1.0, 4.0 - float(i)), Color(f.fleck[2] as Color, a))
				px(ci, p + side * (3.0 - 0.4 * float(i)) * (1.0 if (i + beat / 3) % 2 == 0 else -1.0), 1.0, body)
			"cross":
				if (i + beat / 3) % 2 == 0:
					plus(ci, p + side * (float(i % 3) - 1.0) * 2.0, 2.0 if i < 3 else 1.0, mid, Color(f.ink[2] as Color, a))
				else:
					px(ci, p, 1.0, body)
			"soul":
				px(ci, p + side * sin(time * 16.0 + float(i) * 0.9) * 3.0, 2.0 if i < 3 else 1.0, body if i % 2 == 0 else mid)
			"paper":
				if i % 2 == 0:
					p += side * sin(time * 12.0 + float(i)) * 3.0
					ci.draw_rect(Rect2(p, Vector2(3.0, 2.0) if (beat / 3 + i) % 2 == 0 else Vector2(2.0, 3.0)), mid)
			"bubble":
				ring(ci, p + up * float(i), 1.5, 1.0, mid)
			"splinter":
				line(ci, p, p + back * 2.0 + side * (1.0 if i % 2 == 0 else -1.0), 1.0, mid)
			"spark":
				px(ci, p + side * (rnd(beat, i) - 0.5) * 5.0, 1.0 if i > 1 else 2.0, mid)
			_:
				line(ci, p, p + back * 2.0, 1.0, Color(body, a * 0.7))
		last = p
