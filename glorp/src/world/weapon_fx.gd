class_name WeaponFx
extends Node2D
## Estela de cada tipo de arma (WeaponFamily) y marca del golpe. La forma la da la familia; el color,
## las motas, el filo y el remate, la firma del arma (WeaponFlair). Se anuncia sola a los compañeros
## (NetFx, "weapon").

const LIFE: Dictionary = {
	"light": 0.17, "heavy": 0.32, "stab": 0.13, "lance": 0.24, "slam": 0.36, "pistol": 0.14, "rifle": 0.24,
	"blast": 0.38, "throw": 0.16, "boomerang": 0.26, "wand": 0.22, "staff": 0.34, "beam": 0.26, "hit": 0.22,
}
## [sombra, cuerpo, brillo] por tipo de daño.
const INKS: Dictionary = {
	GameEnums.DamageType.PHYSICAL: [Color("#6a7488"), Color("#cdd6e2"), Color("#ffffff")],
	GameEnums.DamageType.WHITE_MAGIC: [Color("#c98f2c"), Color("#ffe27a"), Color("#fffdf0")],
	GameEnums.DamageType.DARK_MAGIC: [Color("#43186e"), Color("#a35cff"), Color("#efd6ff")],
	GameEnums.DamageType.BIZARRE_TECH: [Color("#0f6f7c"), Color("#42f5e6"), Color("#eafffc")],
}
const DUST: Color = Color("#8d7f6c")
const SMOKE: Color = Color("#8b8794")
const FPS: float = 30.0
const MAX_ALIVE: int = 40
## Aplastado de lo que se dibuja sobre el suelo.
const FLAT: float = 0.6
## Golpes por fotograma con luz y partículas propias, y con marca: barrer a veinte no debe pesar.
const MAX_LIT_HITS: int = 3
const MAX_HITS: int = 10
## gesto -> [radio de la luz, partículas]. Lo que dispara ya suma la de su proyectil o su fogonazo.
const GLOW: Dictionary = {
	"light": [42.0, 2], "heavy": [58.0, 4], "stab": [34.0, 1], "lance": [48.0, 2], "slam": [74.0, 5], "throw": [28.0, 1],
	"boomerang": [30.0, 2], "wand": [30.0, 2], "staff": [46.0, 4], "beam": [52.0, 3], "hit": [32.0, 3],
}

static var _alive: int = 0
static var _hit_frame: int = -1
static var _hits: int = 0

var kind: String = "light"
var dir: Vector2 = Vector2.RIGHT
var radius: float = 30.0
var damage_type: int = 0
var flip: bool = false
var ink: Array = INKS[0]
var flair: WeaponFlair = null
var crit: bool = false
var elapsed: float = 0.0
var _salt: int = 0
var _step: int = -1


## `near` es cualquier nodo del mundo; la estela va a la capa de efectos. code: WeaponFlair.code_of.
static func play(near: Node, p_kind: String, at: Vector2, p_dir: Vector2, p_radius: float, p_type: int, p_flip: bool = false, code: int = 0) -> void:
	if not near.is_inside_tree():
		return
	NetFx.emit("weapon", [p_kind, at, p_dir, p_radius, p_type, p_flip, code])
	show_fx(near, p_kind, at, p_dir, p_radius, p_type, p_flip, code)


## Lo mismo, sin avisar a nadie: para lo que cada equipo ya ve por su cuenta.
static func show_fx(near: Node, p_kind: String, at: Vector2, p_dir: Vector2, p_radius: float, p_type: int, p_flip: bool = false, code: int = 0, lit: bool = true) -> void:
	var world: WorldRoot = near.get_tree().get_first_node_in_group("world_root") as WorldRoot
	if world == null or _alive >= MAX_ALIVE:
		return
	var fx := WeaponFx.new()
	fx.kind = p_kind
	fx.dir = p_dir.normalized() if p_dir.length_squared() > 0.001 else Vector2.RIGHT
	fx.radius = p_radius
	fx.damage_type = p_type
	fx.flip = p_flip
	fx.flair = WeaponFlair.of(code, p_type)
	fx.ink = fx.flair.ink
	fx.crit = (code & WeaponFlair.CRIT) != 0
	fx._salt = randi() & 0xFFFF
	fx.position = at.round()
	fx.z_index = 22
	_alive += 1
	world.get_effects_layer().add_child(fx)
	if lit:
		fx._light(near)


## Marca sobre un cuerpo golpeado.
static func hit(near: Node, at: Vector2, p_dir: Vector2, p_type: int, code: int = 0) -> void:
	if _count_hit() <= MAX_HITS:
		play(near, "hit", at, p_dir, 12.0, p_type, false, code)


## La marca de un proyectil: cada equipo la pone al ver llegar el suyo. Su luz ya la da el proyectil.
static func shot_hit(near: Node, at: Vector2, p_dir: Vector2, p_type: int, code: int) -> void:
	if _count_hit() <= MAX_HITS:
		show_fx(near, "hit", at, p_dir, 10.0, p_type, false, code, false)


static func _count_hit() -> int:
	var now: int = Engine.get_process_frames()
	if now != _hit_frame:
		_hit_frame = now
		_hits = 0
	_hits += 1
	return _hits


# Luz en el color del arma y unas pocas partículas. El acero solo destella; lo mágico alumbra.
func _light(near: Node) -> void:
	if not GLOW.has(kind) or (kind == "hit" and _hits > MAX_LIT_HITS):
		return
	var power: float = (1.5 if crit else 1.0) * (1.15 if flair.heavy and kind == "hit" else 1.0)
	var alpha: float = 0.9 if damage_type != GameEnums.DamageType.PHYSICAL or flair.matter == "ember" else 0.4
	var at: Vector2 = position
	match kind:
		"light", "heavy", "stab", "lance":
			at += dir * radius * 0.7
	LightField.flash(near, at, float(GLOW[kind][0]) * power, Color(ink[1] as Color, minf(1.0, alpha * power)), 0.12 if kind == "hit" else 0.17)
	flair.scatter(at, int(GLOW[kind][1]) + (3 if crit else 0) + flair.rarity / 2, 85.0 * power, dir if kind != "slam" else Vector2.ZERO)


## Número fijo de este efecto.
func salt() -> int:
	return _salt


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_alive -= 1


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= float(LIFE[kind]):
		queue_free()
	elif int(elapsed * FPS) != _step:
		_step = int(elapsed * FPS)
		queue_redraw()


# Número 0..1 estable para la pieza i de este efecto.
func _rnd(i: int) -> float:
	return float(hash([_salt, i]) & 0xFFFF) / 65535.0


func _px(p: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2((p - Vector2(s, s) * 0.5).round(), Vector2(s, s)), col)


func _line(a: Vector2, b: Vector2, s: float, col: Color) -> void:
	FlairArt.line(self, a, b, s, col)


func _glint(p: Vector2, arm: float) -> void:
	FlairArt.plus(self, p, arm, ink[1], ink[2])


func _draw() -> void:
	var u: float = clampf(elapsed / float(LIFE[kind]), 0.0, 1.0)
	var side: Vector2 = dir.orthogonal()
	var long: float = radius * flair.reach
	match kind:
		"light":
			_blade(u, 1.10, 3 + flair.width, long)
			_motes(u, flair.motes, long, 1.0)
		"heavy":
			# Hoja ancha, eco por dentro y polvo que levanta al pasar
			_blade(u, 1.45, 7 + flair.width, long)
			if u > 0.15:
				arc((u - 0.15) / 0.85, 1.25, 2, radius * 0.66, ink)
			_motes(u, flair.motes, long, 1.4)
			for i: int in range(7):
				var a: float = lerpf(-1.3, 1.3, float(i) / 6.0)
				var p: Vector2 = dir.rotated(a) * (radius * (0.75 + 0.35 * u))
				_px(p + Vector2(0.0, 7.0 - 5.0 * u), 3.0 if u < 0.5 else 2.0, Color(DUST, 0.6 * (1.0 - u)))
		"stab":
			_stab(u, side, long)
		"lance":
			_lance(u, side, long)
		"slam":
			_slam(u)
			_motes(u, flair.motes, radius, 1.2)
		"pistol", "rifle":
			# El humo sale por los lados del cañón; en las largas, además, un aro
			for s: float in [-1.0, 1.0]:
				_px(side * s * (3.0 + 7.0 * u) + dir * 2.0, 2.0, Color(SMOKE, 0.7 * (1.0 - u)))
			if kind == "rifle":
				_hoop(dir * (4.0 + 14.0 * u), 3.0 + 6.0 * u, 1.0, Color(ink[1] as Color, 1.0 - u))
			_motes(u, mini(flair.motes, 6), radius * 0.6, 0.8)
		"blast":
			for i: int in range(12):
				var far: float = radius * (0.4 + 1.1 * _rnd(i)) * sqrt(u)
				var p: Vector2 = dir.rotated(lerpf(-0.55, 0.55, _rnd(i + 20))) * far + Vector2(0.0, -7.0 * u)
				var s: float = 5.0 if u < 0.35 else (4.0 if u < 0.7 else 2.0)
				_px(p, s, Color(SMOKE if i % 3 != 0 else ink[1] as Color, 0.65 * (1.0 - u)))
			_motes(u, flair.motes, radius, 1.2)
		"throw":
			# Rayas de velocidad que se quedan atrás
			var lines: int = 2 if flair.finish == "fork" else 3
			for i: int in range(lines):
				var row: float = float(i) - float(lines - 1) * 0.5
				var off: Vector2 = side * row * 4.0
				var from: float = 14.0 * u - absf(row) * 4.0
				_line(off + dir * from, off + dir * (from + 12.0 * (1.0 - u)), 1.0, ink[2 if absf(row) < 0.9 else 1])
			_motes(u, flair.motes, radius, 0.8)
		"boomerang":
			# Remolino alrededor de la mano que lo suelta
			for k: int in range(2):
				for i: int in range(12):
					if flair.edge == "dashed" and i % 4 == 3:
						continue
					var a: float = dir.angle() + float(k) * PI + (float(i) * 0.16 + u * 5.0) * (-1.0 if dir.x < 0.0 else 1.0)
					var p := Vector2(cos(a), sin(a) * FLAT) * radius * flair.reach * (0.6 + 0.6 * u)
					_px(p, 2.0 if i > 6 and u < 0.6 else 1.0, Color(ink[2 if i > 9 else 1] as Color, (1.0 - u) * float(i + 2) / 12.0))
					if flair.edge == "teeth" and i % 3 == 0:
						_px(p * 1.18, 1.0, Color(ink[2] as Color, 1.0 - u))
			_motes(u, flair.motes, radius, 0.9)
		"wand":
			_glint(dir * 3.0 * u, 7.0 * (1.0 - u))
			var rays: int = 4 + flair.grain % 3
			for i: int in range(rays):
				var a: float = TAU * float(i) / float(rays) + dir.angle()
				_px(Vector2.from_angle(a) * (3.0 + 11.0 * sqrt(u)), 2.0 if u < 0.5 else 1.0, ink[2 if u < 0.3 else 1])
			_motes(u, flair.motes, radius, 0.8)
		"staff":
			# Sello que se abre de cara al disparo y puntas que lo siguen
			_hoop(Vector2.ZERO, 6.0 + 12.0 * sqrt(u), 2.0 if u < 0.6 else 1.0, Color(ink[1] as Color, 1.0 - u * u))
			_hoop(dir * 5.0 * u, 3.0 + 6.0 * sqrt(u), 1.0, Color(ink[2] as Color, 1.0 - u))
			for i: int in range(3):
				var tip: Vector2 = dir * (8.0 + float(i) * 7.0 + 12.0 * u)
				if u < 0.8 - 0.2 * float(i):
					for s: float in [-1.0, 1.0]:
						_line(tip, tip - dir * 4.0 + side * s * (5.0 - float(i)), 1.0, ink[1])
			_motes(u, flair.motes, radius, 1.0)
		"beam":
			for i: int in range(4):
				var at_u: float = float(i) / 4.0
				_hoop(dir * radius * at_u, (4.0 + 5.0 * u) * (1.0 - 0.12 * float(i)), 2.0 if u < 0.4 else 1.0, Color(ink[1 if i > 0 else 2] as Color, 1.0 - u))
			# Chispas que el arma se traga, y motas a lo largo del chorro
			for i: int in range(8):
				var a: float = TAU * _rnd(i)
				_px(Vector2.from_angle(a) * 16.0 * maxf(0.0, 1.0 - u * 1.4), 2.0 if i % 2 == 0 else 1.0, ink[2])
			for i: int in range(flair.motes):
				var p: Vector2 = dir * radius * _rnd(i + 50) + side * (6.0 * _rnd(i + 70) - 3.0)
				FlairArt.fleck(self, flair, p, p + dir * 14.0, side * (1.0 if i % 2 == 0 else -1.0), u, i, _rnd(i + 90), 1.0)
		"hit":
			_mark(u, side)
	if kind != "hit":
		_finish(u)
	if flair.detail != "":
		FlairArt.unique(self, flair, u)


# El remate, en la punta de lo que acaba de pasar.
func _finish(u: float) -> void:
	var size: float = (7.0 if flair.heavy else 5.0) + float(flair.rarity) * 0.7
	var late: float = (u - 0.30) / 0.70
	match kind:
		"light", "heavy":
			var way: Vector2 = dir.rotated((-1.0 if flip else 1.0) * (1.05 if kind == "light" else 1.35))
			FlairArt.finish(self, flair, way * radius * flair.reach, way.orthogonal() * (-1.0 if flip else 1.0), late, size)
		"stab", "lance":
			FlairArt.finish(self, flair, dir * radius * flair.reach, dir, late, size)
		"beam":
			FlairArt.finish(self, flair, dir * radius, -dir, u, size + 2.0)
		"slam":
			FlairArt.finish(self, flair, Vector2(0.0, -3.0), dir, u, size * 2.2)
		_:
			FlairArt.finish(self, flair, dir * 12.0, dir, late, size)


# El tajo de esta arma: una media luna, o varias uñas paralelas.
func _blade(u: float, sweep: float, thick: int, r: float) -> void:
	if flair.edge == "claws":
		for i: int in range(6 if flair.detail != "" else 4):
			var late: float = u - 0.05 * float(i)
			if late > 0.0:
				arc(late, sweep * (1.0 - 0.05 * float(i)), 1, r + 2.0 - 5.0 * float(i), ink)
	else:
		_crescent(u, sweep, maxi(1, thick), r)


## Media luna lisa y fina: ecos y uñas.
func arc(u: float, sweep: float, thick: int, r: float, colors: Array) -> void:
	if r < 6.0:
		return
	var turn: float = -1.0 if flip else 1.0
	var head: float = minf(1.0, 0.35 + u * 2.4)
	var tail: float = clampf((u - 0.25) * 1.34, 0.0, 1.0)
	var steps: int = clampi(int(r * sweep * 1.1), 10, 60)
	for i: int in range(steps + 1):
		var k: float = float(i) / float(steps)
		if k > head or k < tail:
			continue
		var ray: Vector2 = dir.rotated(turn * lerpf(-sweep, sweep, k))
		for n: int in range(thick):
			_px(ray * (r - float(n) * 1.5), 2.0 if n > 0 or k > tail + 0.2 else 1.0, colors[2 if n == 0 else 1])


# Media luna: `thick` píxeles en el centro, afilada en las puntas. El filo del arma muerde el dibujo.
func _crescent(u: float, sweep: float, thick: int, r: float) -> void:
	var turn: float = -1.0 if flip else 1.0
	var head: float = minf(1.0, 0.35 + u * 2.4)
	var tail: float = clampf((u - 0.25) * 1.34, 0.0, 1.0)
	var steps: int = clampi(int(r * sweep * 1.1), 14, 70)
	for i: int in range(steps + 1):
		var k: float = float(i) / float(steps)
		if k > head or k < tail:
			continue
		var part: float = (k - tail) / maxf(0.05, head - tail)
		var w: int = maxi(1, roundi(float(thick) * sin(part * PI * 0.88 + 0.12)))
		var ray: Vector2 = dir.rotated(turn * lerpf(-sweep, sweep, k))
		var far: float = r
		match flair.edge:
			"dashed":
				if (i / 4) % 3 == 2: # tramos cortados, como un letrero
					continue
			"frayed":
				w += int(3.0 * _rnd(i / 2)) # borde interior deshilachado
			"double":
				_px(ray * (r + 4.0), 1.0, Color(ink[1] as Color, 0.8 * part)) # segundo filo, de luz
			"teeth":
				if i % 4 < 2: # diente de sierra hacia fuera
					_px(ray * (r + (3.0 if i % 4 == 0 else 2.0)), 2.0, ink[1])
			"beads":
				if i % 6 > 3: # vértebra, tendón, vértebra
					w = 1
					far -= 1.5
				else:
					w += 1
			"wave":
				far += sin(k * 19.0) * 2.0
			"thorn":
				if i % 9 == 4 and part > 0.15:
					_line(ray * r, ray.rotated(turn * 0.10) * (r + 8.0), 2.0, ink[0])
					_px(ray.rotated(turn * 0.10) * (r + 8.0), 1.0, ink[2])
		if w < 5:
			for n: int in range(w):
				_px(ray * (far - float(n) * 1.5), 2.0, ink[2 if n == 0 else (1 if n < w - 1 or w < 3 else 0)])
		else: # hoja ancha: el cuerpo, con menos piezas y más gruesas
			var deep: float = float(w - 1) * 1.5
			_px(ray * (far - deep), 2.0, ink[0])
			var at: float = 2.0
			while at < deep - 1.0:
				_px(ray * (far - at), 3.0, ink[1])
				at += 2.5
			_px(ray * far, 2.0, ink[2])
		if flair.second >= 0 and i % 3 != 2: # hilo del daño añadido
			_px(ray * (far - float(w) * 1.5 - 2.0), 1.0, Color(flair.accent, 0.35 + 0.65 * part))


# Lo que se desprende, según la materia del arma.
func _motes(u: float, count: int, r: float, size: float) -> void:
	for i: int in range(count):
		var wide: float = 1.2 if kind == "light" or kind == "heavy" else (PI if kind == "slam" or kind == "wand" else 0.35)
		var way: Vector2 = dir.rotated(lerpf(-wide, wide, _rnd(i + 50)))
		var p: Vector2 = way * r * (0.55 + 0.5 * _rnd(i + 70) + 0.10 * u)
		if kind == "slam":
			p.y *= FLAT
		FlairArt.fleck(self, flair, p, dir * r * 0.45 if kind != "slam" else Vector2.ZERO, way, u, i, _rnd(i + 90), size)


# Aro de canto: perpendicular a la mira, visto de lado.
func _hoop(at: Vector2, r: float, s: float, col: Color) -> void:
	var side: Vector2 = dir.orthogonal()
	var n: int = maxi(10, int(r * 2.4))
	for i: int in range(n):
		var a: float = TAU * float(i) / float(n)
		_px(at + side * cos(a) * r + dir * sin(a) * r * 0.35, s, col)


# Aguja: una línea fina que se vacía desde atrás.
func _stab(u: float, side: Vector2, long: float) -> void:
	var tip: Vector2 = dir * long * minf(1.0, 0.7 + u)
	var from: Vector2 = dir * long * maxf(0.15, u)
	match flair.edge:
		"double":
			for s: float in [-1.0, 1.0]:
				_line(from + side * s * 3.0, tip, 1.0, Color(ink[1] as Color, 0.75))
			_line(from, tip, 1.0 if flair.width < 0 else 2.0, ink[2])
		"frayed":
			_line(from, tip, 2.0, ink[1])
			for i: int in range(5):
				var p: Vector2 = from.lerp(tip, float(i) / 5.0)
				_line(p, p - dir * 4.0 + side * (4.0 if i % 2 == 0 else -4.0) * (1.0 - u), 1.0, ink[0])
		_:
			_line(from, tip, 2.0, ink[1])
	_line(dir * long * maxf(0.45, u), tip, 1.0, ink[2])
	if flair.second >= 0:
		_line(from - side * 2.0, tip - dir * 8.0 - side * 2.0, 1.0, flair.accent)
	if u < 0.6:
		_glint(tip, 5.0 - 5.0 * u)
	_motes(u, flair.motes, long, 0.9)


func _lance(u: float, side: Vector2, long: float) -> void:
	var tip: Vector2 = dir * long * minf(1.0, 0.6 + u * 1.6)
	var back: float = long * maxf(0.1, (u - 0.2) * 1.2)
	var n: int = maxi(1, ceili((tip.length() - back) / 1.9))
	for i: int in range(n + 1):
		var k: float = float(i) / float(n)
		var p: Vector2 = dir * lerpf(back, tip.length(), k)
		var half: float = roundf((5.0 + float(flair.width)) * k * (1.0 - u)) * (1.0 if k < 0.8 else (1.0 - k) * 5.0)
		if flair.edge == "dashed" and (i / 3) % 3 == 2:
			continue
		if flair.edge == "frayed":
			half += _rnd(i) * 2.0
		for s: float in [-1.0, 1.0]:
			_line(p, p + side * s * half, 2.0, ink[1])
			_px(p + side * s * half, 1.0, flair.accent if flair.second >= 0 and i % 2 == 0 else ink[0])
		_px(p, 2.0, ink[2])
	# Anillo de aire que deja atrás
	_hoop(dir * long * (0.45 + 0.2 * u), 4.0 + 7.0 * u, 1.0, Color(ink[2] as Color, 1.0 - u))
	_motes(u, flair.motes, long, 1.2)


# Lo que salta del suelo; la onda y las grietas las pone CombatFx.
func _slam(u: float) -> void:
	for i: int in range(10):
		var a: float = TAU * float(i) / 10.0 + _rnd(i) * 0.3
		var foot := Vector2(cos(a), sin(a) * FLAT) * radius * (0.25 + 0.75 * minf(1.0, u * 1.8))
		var tall: float = (9.0 + 9.0 * _rnd(i + 9)) * sin(minf(1.0, u * 1.25) * PI)
		if tall < 1.0:
			continue
		var top: Vector2 = foot - Vector2(0.0, tall)
		var mid: Color = flair.accent if flair.second >= 0 and i % 3 == 1 else ink[1]
		match flair.matter:
			"clean", "spark", "splinter": # cascotes
				_line(foot, foot - Vector2(0.0, tall * 0.6), 2.0, flair.fleck[2])
				_px(top, 2.0, mid)
			"arc":
				var knee: Vector2 = foot + Vector2(3.0 if i % 2 == 0 else -3.0, -tall * 0.5)
				_line(foot, knee, 1.0, mid)
				_line(knee, top, 1.0, ink[2])
			"ember": # lenguas de fuego que lamen y dejan hollín
				var lick := Vector2(sin(u * 9.0 + float(i)) * 3.0, 0.0)
				_line(foot, foot - Vector2(0.0, tall * 0.55), 3.0, flair.fleck[1])
				_line(foot - Vector2(0.0, tall * 0.4), top + lick, 2.0, mid)
				_line(foot - Vector2(3.0, -1.0), foot + Vector2(3.0, 1.0), 1.0, Color(FlairArt.SOOT, 1.0 - u))
			"drip", "bubble": # salpicadura
				_px(top + Vector2(cos(a) * 5.0 * u, 0.0), 2.0, flair.fleck[1])
				_line(foot, foot - Vector2(cos(a) * -2.0, tall * 0.35), 2.0, mid)
				_px(foot - Vector2(cos(a) * -4.0, tall * 0.65), 1.0, ink[2])
				_line(foot - Vector2(3.0, 0.0), foot + Vector2(3.0, 0.0), 1.0, Color(flair.fleck[1] as Color, 1.0 - u))
			"void", "soul": # jirones que se doblan hacia el centro
				var bend: Vector2 = -Vector2(cos(a), sin(a) * FLAT) * 7.0 * u
				_line(foot, foot - Vector2(0.0, tall * 0.5) + bend * 0.4, 3.0, flair.fleck[2] if flair.matter == "void" else ink[0])
				_line(foot - Vector2(0.0, tall * 0.5) + bend * 0.4, top + bend, 1.0, mid)
			_: # agujas de cristal o de luz
				_line(foot, top, 2.0, mid)
				_line(foot, foot - Vector2(0.0, tall * 0.6), 1.0, ink[2])


# Marca sobre lo golpeado: la forma, del tipo de daño y el filo; lo que salta, de la materia. Con
# crítico o arma pesada, mayor.
func _mark(u: float, side: Vector2) -> void:
	var big: float = (1.45 if crit else 1.0) * (1.15 if flair.heavy else 1.0)
	var r: float = radius * big * (0.5 + 0.5 * minf(1.0, u * 3.0))
	var thick: float = 1.0 if u > 0.4 else 2.0
	match damage_type:
		GameEnums.DamageType.WHITE_MAGIC:
			_line(Vector2(0.0, -r), Vector2(0.0, r), thick, ink[1])
			_line(Vector2(-r * 0.6, -r * 0.2), Vector2(r * 0.6, -r * 0.2), thick, ink[1])
			_px(Vector2(0.0, -r * 0.2), 3.0, ink[2])
		GameEnums.DamageType.DARK_MAGIC:
			for i: int in range(3):
				var a: float = TAU * float(i) / 3.0 + dir.angle()
				var out: Vector2 = Vector2.from_angle(a) * radius * big * 1.1 * (1.0 - u)
				_line(out, out.rotated(0.7) * 0.5, 2.0 if u < 0.5 else 1.0, ink[1])
				_px(out, 2.0, ink[2])
		GameEnums.DamageType.BIZARRE_TECH:
			for i: int in range(4):
				var c: Vector2 = Vector2(r * 0.7, r * 0.7).rotated(PI * 0.5 * float(i))
				_line(c, c * Vector2(0.4, 1.0), 1.0, ink[1])
				_line(c, c * Vector2(1.0, 0.4), 1.0, ink[1])
			_px(Vector2(_rnd(_step) - 0.5, _rnd(_step + 9) - 0.5) * 10.0, 2.0, ink[2])
		_:
			var cut: Vector2 = (dir + side * (1.0 if _salt % 2 == 0 else -1.0)).normalized()
			if flair.edge == "wave" or (flair.matter == "splinter" and flair.width >= 2): # contundente: abolladura, no corte
				for i: int in range(6):
					var way := Vector2.from_angle(TAU * float(i) / 6.0 + cut.angle())
					_line(way * r * maxf(0.35, u), way * r, thick, ink[2 if i % 2 == 0 else 1])
			else:
				var lanes: int = 3 if flair.edge == "claws" else 1
				for i: int in range(lanes):
					var off: Vector2 = cut.orthogonal() * (float(i) - float(lanes - 1) * 0.5) * 4.0
					_line(off - cut * r * (1.0 - u), off + cut * r, thick, ink[2])
	if crit:
		# Cuatro puntas largas: se nota sin tapar al golpeado
		for i: int in range(4):
			var way := Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i))
			_line(way * r * (0.7 + 0.5 * u), way * r * 1.35, thick, flair.accent if flair.second >= 0 else ink[2])
	for i: int in range(mini(flair.motes, 7) + (3 if crit else 0)):
		var way: Vector2 = dir.rotated(lerpf(-1.4, 1.4, _rnd(i + 30)))
		FlairArt.fleck(self, flair, way * r * (0.4 + 0.4 * _rnd(i + 40)), Vector2.ZERO, way, u, i, _rnd(i + 90), 1.0)
