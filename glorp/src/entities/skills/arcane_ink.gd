class_name ArcaneInk
extends RefCounted
## Tinta de píxel de los árboles arcanos: anillos, discos, líneas y sellos sobre la rejilla del
## juego y con la perspectiva 3/4. Las formas se calculan una vez y se pintan en una sola orden.

const SQ: float = 0.55  ## Aplastado del suelo en 3/4
const TURNS: int = 16   ## Giros horneados de cada sello

const PALETTE: Dictionary = {
	"k": Color("#14121D"), "W": Color("#FFFBE0"), "y": Color("#FFE27A"), "g": Color("#E0A93A"), "b": Color("#8A5A1E"),
	"c": Color("#5CD6F5"), "r": Color("#FF8A6A"), "i": Color("#EFFFFF"), "a": Color("#A6E9FF"), "s": Color("#74C7FF"),
	"d": Color("#3B7FD6"), "n": Color("#1E3A7A"), "p": Color("#FFD9F0"), "h": Color("#FF63A5"), "v": Color("#B46BFF"),
	"u": Color("#7A35C0"), "q": Color("#37194F"), "o": Color("#FF8A3C"), "f": Color("#FFC45A"), "m": Color("#8A4A34"),
	"e": Color("#3A2430"), "t": Color("#E9C39A"), "l": Color("#C8372D"),
}

const STAMPS: Dictionary = {
	"hammer": [
		"......kkkkkk..",
		".....kgyyyygk.",
		".....kyWWWWyk.",
		".kkkkkyWyyWyk.",
		"kbbgbgyWyyWyk.",
		"kbbgbgyWyyWyk.",
		".kkkkkyWyyWyk.",
		".....kyWWWWyk.",
		".....kgyyyygk.",
		"......kkkkkk..",
	],
	"hammer_m": [
		"........kkkkkk..",
		".......kgyyyygk.",
		"......kcyWWWWyrk",
		"......kyWWccWWyk",
		".kkkkkkyWcWWcWyk",
		"kbgbgbgyWcWWcWyk",
		"kbgbgbgyWcWWcWyk",
		".kkkkkkyWcWWcWyk",
		"......kyWWccWWyk",
		"......kcyWWWWyrk",
		".......kgyyyygk.",
		"........kkkkkk..",
	],
	"bolt": [
		".....d.....",
		"....dsd....",
		".n..sas.n..",
		".ndsaiasd..",
		"nsaaiiiiiad",
		".ndsaiasd..",
		".n..sas.n..",
		"....dsd....",
		".....d.....",
	],
	"bolt_m": [
		"......f......",
		".....dsd.....",
		"..n..sas..n..",
		"..ndsaiasdf..",
		"fnsaaiiiiiiad",
		"..ndsaiasdf..",
		"..n..sas..n..",
		".....dsd.....",
		"......f......",
	],
	"shard": [
		"..dd...",
		".dsaad.",
		"dsaiiia",
		".dsaad.",
		"..dd...",
	],
	"glass": [
		".g..",
		"gcg.",
		"gccg",
		"grrg",
		".gg.",
	],
	"lance": [
		"...........qq........",
		".....qqqqqqquuqq.....",
		"qq.quuuuuuvvvvvuuqq..",
		".quuvvvvvvpppppppvvuq",
		"qq.quuuuuuvvvvvuuqq..",
		".....qqqqqqquuqq.....",
		"...........qq........",
	],
	"lance_m": [
		"......q.....quq........",
		".....qhqqqqquhuqqq.....",
		"qq.quhuuuuuvhhhvvuuqq..",
		".quuvvvvvvpppWWWpppvvhq",
		"qq.quhuuuuuvhhhvvuuqq..",
		".....qhqqqqquhuqqq.....",
		"......q.....quq........",
	],
	"curse_agony": [
		".kkkkkkk.",
		"kvpppppvk",
		"kpkkpkkpk",
		"kpkkpkkpk",
		"kvppkppvk",
		".kpppppk.",
		".kpkpkpk.",
		"..kkkkk..",
	],
	"curse_entropy": [
		"....kkk..",
		"...kiiak.",
		"...kiak..",
		"..kiakk..",
		"..kkk.kk.",
		".kkkkkaak",
		"kgyyyygkk",
		".kkbbkk..",
		"..kbbk...",
		"...kk....",
	],
	"curse_seam": [
		".kk...kk.",
		"khhk.khhk",
		".khhkhhk.",
		"..khWhk..",
		"..kWWWk..",
		"..khWhk..",
		".khhkhhk.",
		"khhk.khhk",
		".kk...kk.",
	],
	"curse_eye": [
		"..kkkkk..",
		".kWWWWWk.",
		"kWyyyyyWk",
		"kWykkkyWk",
		"kWykkkyWk",
		"kWyyyyyWk",
		".kWWWWWk.",
		"..kkkkk..",
	],
	"curse_tithe": [
		"....k....",
		"...klk...",
		"...klk...",
		"..kllrk..",
		".klllrrk.",
		".kllllrk.",
		".klllllk.",
		"..klllk..",
		"...kkk...",
	],
	"skull": [
		"..uuuuu..",
		".uvvvvvu.",
		"uvpppppvu",
		"uvqqpqqvu",
		"uvqhpqhvu",
		"uvppqppvu",
		".uvpppvu.",
		"..upqpu..",
		"..u.u.u..",
	],
	"soul": [
		"...pp...",
		"..pWWp..",
		".vpWWpv.",
		".vqWqWv.",
		".vppppv.",
		".uvppvu.",
		"..uvvu..",
		"...uv...",
		"....u...",
	],
	"meteor": [
		"....kkkkkk....",
		"..kkemmmmekk..",
		".keemmffmmeek.",
		".kemffoofmmek.",
		"kemmfoWofommek",
		"kemfooooommmek",
		"kmmmfoofmffmek",
		"kemmmffmfoofek",
		"kemmmmmmmoomek",
		".kemffmmmmmek.",
		".keemoommmeek.",
		"..kkeemmeekk..",
		"....kkkkkk....",
	],
	"rock": [
		".kk.",
		"kmfk",
		"kemk",
		".kk.",
	],
	"lock": [
		"...kkkkk...",
		"..kgyyygk..",
		".kgk...kgk.",
		".kgk...kgk.",
		"kkkkkkkkkkk",
		"kgyyyyyyygk",
		"kyWWkkkWWyk",
		"kyWWkkkWWyk",
		"kyyWWkWWyyk",
		"kgyyyyyyygk",
		"kkkkkkkkkkk",
	],
	"link_a": [
		".kkk.",
		"kgygk",
		"ky.yk",
		"kgygk",
		".kkk.",
	],
	"link_b": [
		".k.",
		"kbk",
		"kgk",
		"kbk",
		".k.",
	],
	"plate": [
		"..kkk..",
		".kgggk.",
		"kgyyygk",
		"kgyWygk",
		"kgyyygk",
		"kgccagk",
		"kgcaagk",
		"kgccagk",
		"kgrrrgk",
		"kgrrrgk",
		".kgggk.",
		"..kkk..",
	],
	"scroll": [
		"kkkkkkkkkkkkk",
		"kbtttttttttbk",
		".ktbbbbbbbtk.",
		".kttttttttk..",
		".ktbbbbbttk..",
		".kttttttttk..",
		".ktbbbbtltk..",
		".kttttllllk..",
		".ktbbttlltk..",
		".kttttttttk..",
		"kbtttttttttbk",
		"kkkkkkkkkkkkk",
	],
	"paper": [
		"tt.",
		"tbt",
		".tt",
	],
	"flake": [
		"...a.a...",
		"....i....",
		".a..i..a.",
		"..i.i.i..",
		"a..iii..a",
		"..i.i.i..",
		".a..i..a.",
		"....i....",
		"...a.a...",
	],
	"crystal": [
		"...i...",
		"..iia..",
		"..iaa..",
		".iiaas.",
		".iaaas.",
		".iaasd.",
		"iiaassd",
		"iaaasdd",
		".aassd.",
	],
	"cross": [
		"..yWy..",
		"..yWy..",
		"yyyWyyy",
		"WWWWWWW",
		"yyyWyyy",
		"..yWy..",
		"..yWy..",
		"..yWy..",
		"..yWy..",
	],
	"claw": [
		".....pp.......",
		"...hhp........",
		"..hvp...pp....",
		".uvp..hhp.....",
		".uv..hvp...pp.",
		"uv..uvp..hhp..",
		"u...uv..hvp...",
		"...uv..uvp....",
		"...u...uv.....",
		"......uv......",
	],
	"spike": [
		"...h.",
		"..vh.",
		"..vv.",
		".uvv.",
		".uuv.",
		"quuvq",
		"qquuq",
	],
	"mask": [
		"k.........k",
		"hk.......kh",
		"hhkkkkkkkhh",
		".khvvvvvhk.",
		".kvvvvvvvk.",
		".kvWWvWWvk.",
		".kvhWvWhvk.",
		"..kvvvvvk..",
		"..kvkvkvk..",
		"...kkkkk...",
	],
	"candle": [
		"..f..",
		".fWf.",
		".oyo.",
		"..k..",
		".kWk.",
		".kyk.",
		".kyk.",
		"kbbbk",
	],
}

## Runa de cada habilidad: se dibuja píxel a píxel al cargarla.
const GLYPHS: Dictionary = {
	"cleric_aegis": ["#########", "#...#...#", "#..###..#", "#.#####.#", "#..###..#", "#...#...#", ".#..#..#.", "..#...#..", "...###..."],
	"cleric_hammer": [".#######.", ".#######.", ".#######.", "....#....", "....#....", "....#....", "....#....", "...###...", "....#...."],
	"cleric_judgment": ["#...#...#", ".#..#..#.", "..#.#.#..", "....#....", "....#....", "#...#...#", ".#..#..#.", "..#####..", "....#...."],
	"cleric_sanctuary": ["....#....", "...#.#...", "..#.#.#..", ".#.###.#.", "#.##.##.#", ".#.###.#.", "..#.#.#..", "...#.#...", "....#...."],
	"cleric_guard": ["....#....", "....#....", ".#..#..#.", ".#..#..#.", ".#..#..#.", ".#######.", "....#....", "....#....", "...###..."],
	"cleric_chains": [".###.....", "#...#....", "#..###...", "#.##..#..", ".##...##.", "..#..##.#", "...###..#", "....#...#", ".....###."],
	"mage_bolt": ["......##.", ".....##..", "....##...", "...#####.", "..#####..", "....##...", "...##....", "..##.....", ".##......"],
	"mage_nova": ["....#....", ".#..#..#.", "..#...#..", "...###...", "##.#.#.##", "...###...", "..#...#..", ".#..#..#.", "....#...."],
	"mage_meteor": [".......##", ".....###.", "....###..", "..####...", ".##..##..", "##....#..", "##....#..", ".##..##..", "..####..."],
	"mage_blizzard": ["#...#...#", ".#..#..#.", "..#.#.#..", "...###...", "#########", "...###...", "..#.#.#..", ".#..#..#.", "#...#...#"],
	"mage_blink": ["....#....", "...##....", "..#.#.#..", ".#..##.#.", "#...#...#", ".#.##..#.", "..#.#.#..", "....##...", "....#...."],
	"mage_singularity": ["..#####..", ".#.....#.", "#..###..#", "#.#...#.#", "#.#.#.#.#", "#.#.##..#", "#..#....#", ".#....##.", "..####..."],
	"warlock_lance": ["......###", ".......##", "......#.#", ".....#...", "#...#....", ".#.#.....", "..#......", ".#.#.....", "#...#...."],
	"warlock_entropy": [".#..#..#.", "#...#...#", "....#....", "..#####..", "###.#.###", "..#####..", "....#....", "#...#...#", ".#..#..#."],
	"warlock_agony": [".#######.", "#.......#", "#.##.##.#", "#.##.##.#", "#...#...#", ".#.....#.", "..#.#.#..", "..#.#.#..", "...#.#..."],
	"warlock_tentacle": ["..###....", ".#...#...", ".....#...", "....#..#.", "..##..#.#", ".#....#..", ".#...#...", "..###....", ".#######."],
	"warlock_debt": ["#########", ".#.....#.", ".#.###.#.", ".#.....#.", ".#.###.#.", ".#...#.#.", ".#..###..", ".#...#.#.", "#########"],
	"warlock_avatar": ["#.......#", "##.....##", "#.#...#.#", "#..###..#", "##.#.#.##", ".#.###.#.", "..#.#.#..", "....#....", "....#...."],
	"cleric_bell": ["....#....", "...###...", "..#####..", "..#####..", "..#####..", ".#######.", "#########", "....#....", ".#..#..#."],
	"cleric_choir": ["..#...#..", ".###.###.", "..#...#..", "....#....", "..#.#.#..", ".#.....#.", "#..###..#", ".#.....#.", "..#...#.."],
	"mage_prism": ["....#....", "...#.#...", "..#...#..", ".#.....##", "#########", ".......##", "......#.#", ".....#..#", "....#...."],
	"mage_twin": [".##...##.", ".##...##.", "....#....", "####.####", "####.####", ".##...##.", ".##...##.", ".#.#.#.#.", "##.#.#.##"],
	"warlock_seam": ["#.......#", ".#.....#.", "..##.##..", "...###...", "#.#.#.#.#", "...###...", "..##.##..", ".#.....#.", "#.......#"],
	"warlock_tithe": ["....#....", "...###...", "..#####..", "..#####..", "...###...", "#.......#", "##.....##", ".#######.", "...###..."],
	"warlock_maw": ["#.#.#.#.#", "#########", ".#######.", ".........", ".........", ".........", ".#######.", "#########", "#.#.#.#.#"],
}

static var _rings: Dictionary = {}
static var _discs: Dictionary = {}
static var _baked: Dictionary = {}
static var _glyphs: Dictionary = {}


## Azar estable: la misma chispa cae siempre en el mismo sitio.
static func rnd(i: int, salt: int = 0) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)


static func ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


static func dot(ci: CanvasItem, p: Vector2, size: float, color: Color) -> void:
	ci.draw_rect(Rect2((p - Vector2(size, size) * 0.5).round(), Vector2(size, size)), color)


# Cada par de puntos es un píxel de lado `px`: draw_multiline los pinta todos de una vez.
static func _cells(cells: Array, px: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Vector2i in cells:
		var y: float = (float(c.y) + 0.5) * float(px)
		out.append(Vector2(float(c.x * px), y))
		out.append(Vector2(float((c.x + 1) * px), y))
	return out


## Anillo tumbado en el suelo. dashes > 0 lo parte en trazos; phase (0..3) los hace girar.
static func ring(ci: CanvasItem, center: Vector2, radius: float, color: Color, px: int = 2, dashes: int = 0, phase: int = 0, squash: float = SQ) -> void:
	var r: int = clampi(int(radius), 1, 160)
	var key: String = "%d/%d/%d/%d/%.2f" % [r, px, dashes, posmod(phase, 4), squash]
	if not _rings.has(key):
		var seen: Dictionary = {}
		var cells: Array = []
		var steps: int = maxi(12, int(TAU * float(r) / float(px)) * 2)
		for i: int in range(steps):
			var f: float = float(i) / float(steps)
			if dashes > 0 and fposmod(f * float(dashes) + float(posmod(phase, 4)) * 0.25, 1.0) > 0.58:
				continue
			var a: float = f * TAU
			var c := Vector2i(int(floor(cos(a) * float(r) / float(px))), int(floor(sin(a) * float(r) * squash / float(px))))
			if not seen.has(c):
				seen[c] = true
				cells.append(c)
		_rings[key] = _cells(cells, px)
	_multi(ci, center, _rings[key] as PackedVector2Array, color, px)


## Disco tumbado con trama de ajedrez (dither) o macizo.
static func disc(ci: CanvasItem, center: Vector2, radius: float, color: Color, solid: bool = false, px: int = 2) -> void:
	var r: int = clampi(int(radius / 2.0) * 2, 2, 160)
	var key: String = "%d/%s/%d" % [r, solid, px]
	if not _discs.has(key):
		var pts := PackedVector2Array()
		var rows: int = int(float(r) * SQ / float(px))
		for y: int in range(-rows, rows + 1):
			var f: float = float(y) / maxf(1.0, float(rows))
			var half: int = int(float(r) * sqrt(maxf(0.0, 1.0 - f * f)) / float(px))
			var yy: float = (float(y) + 0.5) * float(px)
			if solid:
				pts.append(Vector2(float(-half * px), yy))
				pts.append(Vector2(float(half * px), yy))
				continue
			for x: int in range(-half, half):
				if posmod(x + y, 2) == 0:
					pts.append(Vector2(float(x * px), yy))
					pts.append(Vector2(float((x + 1) * px), yy))
		_discs[key] = pts
	_multi(ci, center, _discs[key] as PackedVector2Array, color, px)


static func _multi(ci: CanvasItem, at: Vector2, pts: PackedVector2Array, color: Color, px: int) -> void:
	if pts.is_empty() or color.a <= 0.01:
		return
	ci.draw_set_transform(at.round(), 0.0, Vector2.ONE)
	ci.draw_multiline(pts, color, float(px))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Arco parcial del suelo (runas y relojes que se van trazando).
static func arc(ci: CanvasItem, center: Vector2, radius: float, from: float, to: float, color: Color, px: int = 2) -> void:
	var steps: int = maxi(2, int(absf(to - from) * radius / float(px)) + 1)
	var cells: Array = []
	var last := Vector2i(9999, 9999)
	for i: int in range(steps + 1):
		var a: float = lerpf(from, to, float(i) / float(steps))
		var c := Vector2i(int(floor(cos(a) * radius / float(px))), int(floor(sin(a) * radius * SQ / float(px))))
		if c != last:
			cells.append(c)
			last = c
	_multi(ci, center, _cells(cells, px), color, px)


## Línea escalonada, sin suavizar.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, px: int = 2) -> void:
	path(ci, PackedVector2Array([a, b]), color, px)


static func path(ci: CanvasItem, points: PackedVector2Array, color: Color, px: int = 2) -> void:
	var cells: Array = []
	var last := Vector2i(9999, 9999)
	for k: int in range(points.size() - 1):
		var d: Vector2 = points[k + 1] - points[k]
		var n: int = maxi(1, int(ceil(maxf(absf(d.x), absf(d.y)) / float(px))))
		for i: int in range(n + 1):
			var p: Vector2 = points[k] + d * (float(i) / float(n))
			var c := Vector2i(int(floor(p.x / float(px))), int(floor(p.y / float(px))))
			if c != last:
				cells.append(c)
				last = c
	_multi(ci, Vector2.ZERO, _cells(cells, px), color, px)


## Rayo quebrado entre dos puntos: grietas, zarcillos y descargas.
static func crack(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, wobble: float, salt: int, px: int = 2) -> void:
	var pts := PackedVector2Array([a])
	var side: Vector2 = (b - a).orthogonal().normalized()
	var n: int = maxi(2, int(a.distance_to(b) / 10.0))
	for i: int in range(1, n):
		pts.append(a.lerp(b, float(i) / float(n)) + side * (rnd(i, salt) - 0.5) * 2.0 * wobble)
	pts.append(b)
	path(ci, pts, color, px)


## Partículas que saltan del centro y caen. k = avance 0..1.
static func debris(ci: CanvasItem, center: Vector2, count: int, spread: float, up: float, colors: Array, size: float, k: float, salt: int = 0) -> void:
	for i: int in range(count):
		var stop: float = 0.72 + 0.28 * rnd(i, salt + 5)
		if k >= stop:
			continue
		var a: float = TAU * (float(i) + rnd(i, salt)) / float(count)
		var d: float = spread * (0.40 + 0.60 * rnd(i, salt + 1)) * ease_out(k)
		var h: float = up * (0.45 + 0.55 * rnd(i, salt + 2)) * 4.0 * k * (1.0 - k)
		dot(ci, center + Vector2(cos(a) * d, sin(a) * d * SQ - h), size if k < stop * 0.6 else maxf(1.0, size - 1.0), colors[i % colors.size()] as Color)


## Motas que convergen hacia un punto. k = avance 0..1.
static func gather(ci: CanvasItem, center: Vector2, count: int, radius: float, colors: Array, k: float, salt: int = 0) -> void:
	for i: int in range(count):
		var ph: float = clampf(k * 1.5 - rnd(i, salt) * 0.5, 0.0, 1.0)
		if ph <= 0.0 or ph >= 1.0:
			continue
		var a: float = TAU * float(i) / float(count) + rnd(i, salt + 3) + ph * 1.4
		dot(ci, center + Vector2(cos(a), sin(a) * 0.8) * radius * (1.0 - ph * ph), 2.0 if ph < 0.7 else 1.0, colors[i % colors.size()] as Color)


## Sello de píxel art centrado en p. turn: ángulo, redondeado a 1/16 de vuelta.
static func stamp(ci: CanvasItem, id: String, p: Vector2, angle: float = 0.0, tint: Color = Color.WHITE, mirror: bool = false) -> void:
	var turn: int = posmod(int(round(angle / TAU * float(TURNS))), TURNS)
	var tex: Texture2D = stamp_texture(id, turn, mirror)
	ci.draw_texture(tex, (p - tex.get_size() * 0.5).round(), tint)


static func stamp_texture(id: String, turn: int = 0, mirror: bool = false) -> Texture2D:
	var key: String = "%s/%d/%s" % [id, turn, mirror]
	if not _baked.has(key):
		var img: Image = SkillSprites.from_rows(STAMPS[id] as Array, PALETTE)
		if mirror:
			img.flip_y()
		_baked[key] = ImageTexture.create_from_image(img if turn == 0 else _rotated(img, TAU * float(turn) / float(TURNS)))
	return _baked[key] as Texture2D


static func _rotated(src: Image, angle: float) -> Image:
	var side: int = int(ceil(Vector2(src.get_size()).length())) + 1
	var out: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	var half: Vector2 = Vector2(src.get_size()) * 0.5
	var mid := Vector2(side, side) * 0.5
	for y: int in range(side):
		for x: int in range(side):
			var s: Vector2 = (Vector2(float(x) + 0.5, float(y) + 0.5) - mid).rotated(-angle) + half
			var c := Vector2i(int(floor(s.x)), int(floor(s.y)))
			if c.x >= 0 and c.y >= 0 and c.x < src.get_width() and c.y < src.get_height():
				out.set_pixelv(Vector2i(x, y), src.get_pixelv(c))
	return out


## Runa de la habilidad trazada hasta `shown` (0..1); fly > 0 la deshace en chispas hacia arriba.
static func glyph(ci: CanvasItem, id: String, p: Vector2, shown: float, color: Color, px: int = 1, fly: float = 0.0) -> void:
	if not _glyphs.has(id):
		var cells: Array = []
		var rows: Array = GLYPHS[id] as Array
		for y: int in range(rows.size()):
			var row: String = rows[y] as String
			for x: int in range(row.length()):
				var cx: int = x if y % 2 == 0 else row.length() - 1 - x
				if row[cx] == "#":
					cells.append(Vector2i(cx - 4, y - 4))
		_glyphs[id] = cells
	var all: Array = _glyphs[id] as Array
	var n: int = int(ceil(float(all.size()) * clampf(shown, 0.0, 1.0)))
	var out: Array = all.slice(0, n)
	if fly > 0.0:
		out = []
		for i: int in range(n):
			if rnd(i, 9) < fly:
				continue
			var c: Vector2i = all[i] as Vector2i
			out.append(c + Vector2i(int(round((rnd(i, 4) - 0.5) * 8.0 * fly)), -int(round(rnd(i, 7) * 9.0 * fly))))
	_multi(ci, p, _cells(out, px), color, px)
