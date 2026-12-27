class_name WeaponFx
extends Node2D
## Estela de cada tipo de arma (WeaponFamily) y marca del golpe. La forma la da el arma; el color y
## cómo se deshace, el tipo de daño. Se anuncia sola a los compañeros (NetFx, "weapon").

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

static var _alive: int = 0

var kind: String = "light"
var dir: Vector2 = Vector2.RIGHT
var radius: float = 30.0
var damage_type: int = 0
var flip: bool = false
var ink: Array = INKS[0]
var elapsed: float = 0.0
var _salt: int = 0
var _step: int = -1


## `near` es cualquier nodo del mundo; la estela va a la capa de efectos.
static func play(near: Node, p_kind: String, at: Vector2, p_dir: Vector2, p_radius: float, p_type: int, p_flip: bool = false) -> void:
	if not near.is_inside_tree():
		return
	NetFx.emit("weapon", [p_kind, at, p_dir, p_radius, p_type, p_flip])
	var world: WorldRoot = near.get_tree().get_first_node_in_group("world_root") as WorldRoot
	if world == null or _alive >= MAX_ALIVE:
		return
	var fx := WeaponFx.new()
	fx.kind = p_kind
	fx.dir = p_dir.normalized() if p_dir.length_squared() > 0.001 else Vector2.RIGHT
	fx.radius = p_radius
	fx.damage_type = p_type
	fx.flip = p_flip
	fx.ink = INKS[p_type]
	fx._salt = randi() & 0xFFFF
	fx.position = at.round()
	fx.z_index = 22
	_alive += 1
	world.get_effects_layer().add_child(fx)
	if p_kind in ["wand", "staff", "beam"] or (p_kind == "slam" and p_type != GameEnums.DamageType.PHYSICAL):
		LightField.flash(near, at, 70.0 if p_kind == "slam" or p_kind == "staff" else 44.0, fx.ink[1], 0.16)


static func hit(near: Node, at: Vector2, p_dir: Vector2, p_type: int) -> void:
	play(near, "hit", at, p_dir, 12.0, p_type)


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
	var n: int = maxi(1, ceili(a.distance_to(b) / maxf(1.0, s * 0.8)))
	for i: int in range(n + 1):
		_px(a.lerp(b, float(i) / float(n)), s, col)


func _glint(p: Vector2, arm: float) -> void:
	_line(p - Vector2(arm, 0.0), p + Vector2(arm, 0.0), 1.0, ink[1])
	_line(p - Vector2(0.0, arm), p + Vector2(0.0, arm), 1.0, ink[1])
	_px(p, 2.0, ink[2])


func _draw() -> void:
	var u: float = clampf(elapsed / float(LIFE[kind]), 0.0, 1.0)
	var side: Vector2 = dir.orthogonal()
	match kind:
		"light":
			_crescent(u, 1.10, 3, radius)
			_motes(u, 5, radius, 1.0)
		"heavy":
			# Hoja ancha, eco por dentro y polvo que levanta al pasar
			_crescent(u, 1.45, 8, radius)
			if u > 0.15:
				_crescent((u - 0.15) / 0.85, 1.25, 2, radius * 0.66)
			_motes(u, 9, radius, 1.4)
			for i: int in range(7):
				var a: float = lerpf(-1.3, 1.3, float(i) / 6.0)
				var p: Vector2 = dir.rotated(a) * (radius * (0.75 + 0.35 * u))
				_px(p + Vector2(0.0, 7.0 - 5.0 * u), 3.0 if u < 0.5 else 2.0, Color(DUST, 0.6 * (1.0 - u)))
		"stab":
			# Aguja: una línea fina que se vacía desde atrás
			var tip: Vector2 = dir * radius * minf(1.0, 0.7 + u)
			_line(dir * radius * maxf(0.15, u), tip, 2.0, ink[1])
			_line(dir * radius * maxf(0.45, u), tip, 1.0, ink[2])
			if u < 0.6:
				_glint(tip, 5.0 - 5.0 * u)
			_motes(u, 4, radius, 0.7)
		"lance":
			_lance(u, side)
		"slam":
			_slam(u)
		"pistol", "rifle":
			# El humo sale por los lados del cañón; en las largas, además, un aro
			for s: float in [-1.0, 1.0]:
				_px(side * s * (3.0 + 7.0 * u) + dir * 2.0, 2.0, Color(SMOKE, 0.7 * (1.0 - u)))
			if kind == "rifle":
				_hoop(dir * (4.0 + 14.0 * u), 3.0 + 6.0 * u, 1.0, Color(ink[1] as Color, 1.0 - u))
		"blast":
			for i: int in range(12):
				var far: float = radius * (0.4 + 1.1 * _rnd(i)) * sqrt(u)
				var p: Vector2 = dir.rotated(lerpf(-0.55, 0.55, _rnd(i + 20))) * far + Vector2(0.0, -7.0 * u)
				var s: float = 5.0 if u < 0.35 else (4.0 if u < 0.7 else 2.0)
				_px(p, s, Color(SMOKE if i % 3 != 0 else ink[1] as Color, 0.65 * (1.0 - u)))
			_motes(u, 7, radius, 1.2)
		"throw":
			# Rayas de velocidad que se quedan atrás
			for i: int in range(3):
				var off: Vector2 = side * (float(i) - 1.0) * 4.0
				var from: float = 14.0 * u + float(absi(i - 1)) * -4.0
				_line(off + dir * from, off + dir * (from + 12.0 * (1.0 - u)), 1.0, ink[2 if i == 1 else 1])
		"boomerang":
			# Remolino alrededor de la mano que lo suelta
			for k: int in range(2):
				for i: int in range(12):
					var a: float = dir.angle() + float(k) * PI + (float(i) * 0.16 + u * 5.0) * (-1.0 if dir.x < 0.0 else 1.0)
					var p := Vector2(cos(a), sin(a) * FLAT) * radius * (0.6 + 0.6 * u)
					_px(p, 2.0 if i > 6 and u < 0.6 else 1.0, Color(ink[2 if i > 9 else 1] as Color, (1.0 - u) * float(i + 2) / 12.0))
		"wand":
			_glint(dir * 3.0 * u, 7.0 * (1.0 - u))
			for i: int in range(5):
				var a: float = TAU * float(i) / 5.0 + dir.angle()
				_px(Vector2.from_angle(a) * (3.0 + 11.0 * sqrt(u)), 2.0 if u < 0.5 else 1.0, ink[2 if u < 0.3 else 1])
			_motes(u, 3, radius, 0.6)
		"staff":
			# Sello que se abre de cara al disparo y puntas que lo siguen
			_hoop(Vector2.ZERO, 6.0 + 12.0 * sqrt(u), 2.0 if u < 0.6 else 1.0, Color(ink[1] as Color, 1.0 - u * u))
			_hoop(dir * 5.0 * u, 3.0 + 6.0 * sqrt(u), 1.0, Color(ink[2] as Color, 1.0 - u))
			for i: int in range(3):
				var tip: Vector2 = dir * (8.0 + float(i) * 7.0 + 12.0 * u)
				if u < 0.8 - 0.2 * float(i):
					for s: float in [-1.0, 1.0]:
						_line(tip, tip - dir * 4.0 + side * s * (5.0 - float(i)), 1.0, ink[1])
			_motes(u, 7, radius, 1.0)
		"beam":
			for i: int in range(4):
				var at_u: float = float(i) / 4.0
				_hoop(dir * radius * at_u, (4.0 + 5.0 * u) * (1.0 - 0.12 * float(i)), 2.0 if u < 0.4 else 1.0, Color(ink[1 if i > 0 else 2] as Color, 1.0 - u))
			# Chispas que el arma se traga
			for i: int in range(8):
				var a: float = TAU * _rnd(i)
				_px(Vector2.from_angle(a) * 16.0 * maxf(0.0, 1.0 - u * 1.4), 2.0 if i % 2 == 0 else 1.0, ink[2])
		"hit":
			_mark(u, side)


# Media luna: `thick` píxeles en el centro, afilada en las puntas. El tipo de daño muerde el dibujo.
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
		match damage_type:
			GameEnums.DamageType.BIZARRE_TECH:
				if (i / 4) % 3 == 2: # tramos cortados, como un letrero
					continue
			GameEnums.DamageType.DARK_MAGIC:
				w += int(3.0 * _rnd(i / 2)) # borde interior deshilachado
			GameEnums.DamageType.WHITE_MAGIC:
				_px(ray * (r + 4.0), 1.0, Color(ink[1] as Color, 0.8 * part)) # segundo filo, de luz
		for n: int in range(w):
			_px(ray * (r - float(n) * 1.5), 2.0, ink[2 if n == 0 else (1 if n < w - 1 or w < 3 else 0)])


# Lo que se desprende: chispas que caen, destellos que suben, jirones o cuadros que saltan.
func _motes(u: float, count: int, r: float, size: float) -> void:
	for i: int in range(count):
		var spread: float = 1.2 if kind == "light" or kind == "heavy" else 0.35
		var p: Vector2 = dir.rotated(lerpf(-spread, spread, _rnd(i + 50))) * r * (0.55 + 0.5 * _rnd(i + 70) + 0.25 * u)
		match damage_type:
			GameEnums.DamageType.WHITE_MAGIC:
				p.y -= 12.0 * u
				if u < 0.75:
					_line(p - Vector2(0.0, 1.5 * size), p + Vector2(0.0, 1.5 * size), 1.0, ink[1])
					_line(p - Vector2(size, 0.0), p + Vector2(size, 0.0), 1.0, ink[2])
			GameEnums.DamageType.DARK_MAGIC:
				p.x += sin(u * 7.0 + float(i)) * 3.0
				_line(p, p + Vector2(0.0, 5.0 * size * (1.0 - u)), 1.0, ink[0 if i % 2 == 0 else 1])
			GameEnums.DamageType.BIZARRE_TECH:
				p = (p / 4.0).round() * 4.0
				if (_step + i) % 3 != 0:
					_px(p, 2.0 if u < 0.6 else 1.0, ink[1 if i % 2 == 0 else 2])
			_:
				p += dir * 9.0 * u + Vector2(0.0, 9.0 * u * u)
				_px(p, 1.0 if u > 0.5 else size, ink[2 if u < 0.4 else 1])


# Aro de canto: perpendicular a la mira, visto de lado.
func _hoop(at: Vector2, r: float, s: float, col: Color) -> void:
	var side: Vector2 = dir.orthogonal()
	for i: int in range(maxi(10, int(r * 2.4))):
		var a: float = TAU * float(i) / float(maxi(10, int(r * 2.4)))
		_px(at + side * cos(a) * r + dir * sin(a) * r * 0.35, s, col)


func _lance(u: float, side: Vector2) -> void:
	var tip: Vector2 = dir * radius * minf(1.0, 0.6 + u * 1.6)
	var back: float = radius * maxf(0.1, (u - 0.2) * 1.2)
	var n: int = maxi(1, int((tip.length() - back) / 2.0))
	for i: int in range(n + 1):
		var k: float = float(i) / float(n)
		var p: Vector2 = dir * lerpf(back, tip.length(), k)
		var half: float = roundf(5.0 * k * (1.0 - u)) * (1.0 if k < 0.8 else (1.0 - k) * 5.0)
		if damage_type == GameEnums.DamageType.BIZARRE_TECH and (i / 3) % 3 == 2:
			continue
		if damage_type == GameEnums.DamageType.DARK_MAGIC:
			half += _rnd(i) * 2.0
		for s: float in [-1.0, 1.0]:
			_line(p, p + side * s * half, 2.0, ink[1])
			_px(p + side * s * half, 1.0, ink[0])
		_px(p, 2.0, ink[2])
	# Anillo de aire que deja atrás
	_hoop(dir * radius * (0.45 + 0.2 * u), 4.0 + 7.0 * u, 1.0, Color(ink[2] as Color, 1.0 - u))
	_motes(u, 7, radius, 1.2)


# Esquirlas del tipo de daño que saltan del suelo; la onda y las grietas las pone CombatFx.
func _slam(u: float) -> void:
	for i: int in range(10):
		var a: float = TAU * float(i) / 10.0 + _rnd(i) * 0.3
		var foot := Vector2(cos(a), sin(a) * FLAT) * radius * (0.25 + 0.75 * minf(1.0, u * 1.8))
		var tall: float = (9.0 + 9.0 * _rnd(i + 9)) * sin(minf(1.0, u * 1.25) * PI)
		if tall < 1.0:
			continue
		match damage_type:
			GameEnums.DamageType.PHYSICAL:
				_line(foot, foot - Vector2(0.0, tall * 0.6), 2.0, DUST)
				_px(foot - Vector2(0.0, tall), 2.0, ink[1])
			GameEnums.DamageType.BIZARRE_TECH:
				var knee: Vector2 = foot + Vector2(3.0 if i % 2 == 0 else -3.0, -tall * 0.5)
				_line(foot, knee, 1.0, ink[1])
				_line(knee, foot - Vector2(0.0, tall), 1.0, ink[2])
			_:
				_line(foot, foot - Vector2(0.0, tall), 2.0, ink[1])
				_line(foot, foot - Vector2(0.0, tall * 0.6), 1.0, ink[2 if damage_type == GameEnums.DamageType.WHITE_MAGIC else 0])


# Marca sobre lo golpeado: corte, cruz de luz, garra que se cierra o cuadro que chispea.
func _mark(u: float, side: Vector2) -> void:
	var r: float = radius * (0.5 + 0.5 * minf(1.0, u * 3.0))
	match damage_type:
		GameEnums.DamageType.WHITE_MAGIC:
			_line(Vector2(0.0, -r), Vector2(0.0, r), 1.0 if u > 0.4 else 2.0, ink[1])
			_line(Vector2(-r * 0.6, -r * 0.2), Vector2(r * 0.6, -r * 0.2), 1.0 if u > 0.4 else 2.0, ink[1])
			_px(Vector2(0.0, -r * 0.2), 3.0, ink[2])
		GameEnums.DamageType.DARK_MAGIC:
			for i: int in range(3):
				var a: float = TAU * float(i) / 3.0 + dir.angle()
				var out: Vector2 = Vector2.from_angle(a) * radius * 1.1 * (1.0 - u)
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
			_line(-cut * r * (1.0 - u), cut * r, 1.0 if u > 0.4 else 2.0, ink[2])
