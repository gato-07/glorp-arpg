class_name CombatFx
extends RefCounted
## Dibujo de los golpes en pixel art nítido: tajos en media luna, estocadas con punta,
## impactos sísmicos, rayos con núcleo y chispas, e impactos direccionales locales.
## `layer` es la capa de efectos del mundo; todo tiene tope y se borra solo y al cambiar de zona.

const GROUP_FX: String = "combat_fx"
const GROUP_IMPACT: String = "combat_fx_impact"
const MAX_ACTIVE: int = 80
const MAX_IMPACTS: int = 24
const THRUST_MAX_LEN: float = 96.0
const SLAM_MIN_RADIUS: float = 34.0
const FLAT: float = 0.62
const INK: Color = Color("#14121D")

static var _seq: int = 0


static func _next_salt() -> int:
	_seq = (_seq + 1) % 9973
	return _seq


static func _rnd(seed_i: int, k: int) -> float:
	return fposmod(sin(float(seed_i * 37 + k * 101) * 12.9898) * 43758.5453, 1.0)


# De blanco a apagado pasando por el color del golpe.
static func _ramp(color: Color) -> Array:
	return [color.lerp(Color.WHITE, 0.75), color.lerp(Color.WHITE, 0.25), color, color.darkened(0.45)]


static func _can_spawn(layer: Node2D, is_impact: bool = false) -> bool:
	if layer == null or not layer.is_inside_tree():
		return false
	var tree: SceneTree = layer.get_tree()
	if tree == null:
		return false
	if tree.get_node_count_in_group(GROUP_FX) >= MAX_ACTIVE:
		return false
	if is_impact and tree.get_node_count_in_group(GROUP_IMPACT) >= MAX_IMPACTS:
		return false
	return true


static func _px(ci: CanvasItem, p: Vector2, w: float, h: float, col: Color) -> void:
	ci.draw_rect(Rect2(p.round(), Vector2(w, h)), col)


static func _line(ci: CanvasItem, a: Vector2, b: Vector2, size: float, col: Color) -> void:
	var n: int = maxi(1, int(ceil(a.distance_to(b) / maxf(1.0, size * 0.8))))
	var off := Vector2(size, size) * 0.5
	for i: int in range(n + 1):
		ci.draw_rect(Rect2((a.lerp(b, float(i) / float(n)) - off).round(), Vector2(size, size)), col)


static func _star(ci: CanvasItem, p: Vector2, r: float, core: Color, rim: Color, diag: bool = true) -> void:
	var arm: float = maxf(2.0, roundf(r))
	_px(ci, p - Vector2(arm, 1.0), arm * 2.0, 2.0, rim)
	_px(ci, p - Vector2(1.0, arm), 2.0, arm * 2.0, rim)
	var half: float = maxf(1.0, roundf(arm * 0.55))
	if diag:
		var dlen: float = maxf(1.0, roundf(arm * 0.55))
		for d: Vector2 in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
			_line(ci, p, p + d * dlen, 1.0, rim)
	_px(ci, p - Vector2(half, maxf(1.0, half * 0.5)), half * 2.0, maxf(2.0, half), core)
	_px(ci, p - Vector2(maxf(1.0, half * 0.5), half), maxf(2.0, half), half * 2.0, core)


static func _ring(ci: CanvasItem, center: Vector2, r: float, size: float, col: Color, squash: float = 1.0, dash: int = 0, phase: int = 0) -> void:
	if r <= 0.5 or col.a <= 0.01:
		return
	var n: int = clampi(int(r * 4.5 / maxf(1.0, size)), 10, 96)
	var off := Vector2(size, size) * 0.5
	for i: int in range(n):
		if dash > 0 and posmod(i + phase, dash * 2) >= dash:
			continue
		var a: float = TAU * float(i) / float(n)
		ci.draw_rect(Rect2((center + Vector2(cos(a) * r, sin(a) * r * squash) - off).round(), Vector2(size, size)), col)


static func _crack(ci: CanvasItem, a: Vector2, b: Vector2, seed_i: int, width: float, glow: Color, alpha: float) -> void:
	var segs: int = maxi(2, int(a.distance_to(b) / 7.0))
	var d: Vector2 = b - a
	if d.length_squared() < 1.0:
		return
	var side: Vector2 = d.normalized().orthogonal()
	var prev: Vector2 = a
	for i: int in range(1, segs + 1):
		var u: float = float(i) / float(segs)
		var p: Vector2 = a.lerp(b, u) + (side * (_rnd(seed_i, i) - 0.5) * 6.5 if i < segs else Vector2.ZERO)
		var w: float = maxf(1.0, roundf(width * (1.0 - u * 0.68)))
		_line(ci, prev, p, w, Color(INK, 0.90 * alpha))
		if glow.a > 0.01 and w >= 2.0:
			_line(ci, prev, p, maxf(1.0, w - 2.0), Color(glow.r, glow.g, glow.b, glow.a * alpha))
		prev = p


class _FxNode:
	extends Node2D

	var kind: String = ""
	var life: float = 0.25
	var age: float = 0.0
	var fps: float = 24.0
	var color: Color = Color.WHITE
	var dir: Vector2 = Vector2.RIGHT
	var to_local: Vector2 = Vector2.ZERO
	var radius: float = 30.0
	var weight: float = 0.5
	var is_crit: bool = false
	var points: PackedVector2Array = PackedVector2Array()
	var salt: int = 0
	var flip_sweep: float = 1.0

	var _step: int = -1
	var _under: _UnderNode = null

	class _UnderNode:
		extends Node2D

		func _draw() -> void:
			(get_parent() as _FxNode).draw_under(self)

	func _ready() -> void:
		add_to_group(CombatFx.GROUP_FX)
		if kind == "impact":
			add_to_group(CombatFx.GROUP_IMPACT)
		EventBus.zone_changed.connect(_on_zone_changed)
		if kind == "slam":
			_under = _UnderNode.new()
			_under.z_as_relative = false
			_under.z_index = -1
			add_child(_under)
		_step = 0
		queue_redraw()
		if _under != null:
			_under.queue_redraw()

	func _on_zone_changed(_id: String, _name: String) -> void:
		queue_free()

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			queue_free()
			return
		var s: int = int(age * fps)
		if s != _step:
			_step = s
			queue_redraw()
			if _under != null:
				_under.queue_redraw()

	func _q() -> float:
		return clampf(age / maxf(0.01, life), 0.0, 1.0)

	func _draw() -> void:
		match kind:
			"slash":
				_draw_slash()
			"thrust":
				_draw_thrust()
			"beam":
				_draw_beam()
			"slam":
				_draw_slam()
			"burst":
				_draw_burst()
			"chain":
				_draw_chain()
			"impact":
				_draw_impact()

	func draw_under(ci: CanvasItem) -> void:
		if kind != "slam":
			return
		var q: float = _q()
		var grow: float = minf(1.0, q * 5.0)
		var fade: float = clampf((1.0 - q) * 2.4, 0.0, 1.0)
		var glow_a: float = clampf(1.0 - q * 2.2, 0.0, 1.0)
		var glow := Color(color.lightened(0.35), glow_a)
		# Centro hundido + grietas radiales que se apagan
		var cr: float = radius * 0.34 * grow
		for i: int in range(14):
			var a: float = float(i) * 2.399
			var d: float = cr * sqrt(float(i) / 14.0)
			CombatFx._px(ci, Vector2(cos(a) * d, sin(a) * d * CombatFx.FLAT) - Vector2(2.0, 1.0), 4.0, 2.0, Color(CombatFx.INK, 0.55 * fade))
		var cracks: int = clampi(int(radius / 7.0), 6, 10)
		for i: int in range(cracks):
			var a: float = TAU * float(i) / float(cracks) + (CombatFx._rnd(salt, i) - 0.5) * 0.45
			var reach: float = radius * grow * (0.76 + 0.24 * CombatFx._rnd(salt, i + 11))
			var dv := Vector2(cos(a), sin(a) * CombatFx.FLAT)
			CombatFx._crack(ci, dv * 4.0, dv * reach, salt + i, 5.0, glow, fade)

	# Media luna pixelada: filo blanco brillante, cuerpo de color que se afina en las puntas y estela que se deshace.
	func _draw_slash() -> void:
		var q: float = _q()
		var base_ang: float = dir.angle()
		var sweep: float = 1.24
		var head: float = clampf(q * 2.5, 0.22, 1.0)
		var tail: float = clampf((q - 0.24) * 1.42, 0.0, 1.0)
		var fade: float = clampf((1.0 - q) * 2.8, 0.0, 1.0)
		var bright: Color = color.lerp(Color.WHITE, 0.78)
		var mid: Color = color
		var deep: Color = color.darkened(0.42)
		var max_thick: float = clampf(radius * 0.20, 4.0, 8.0)
		var steps: int = clampi(int(radius * 1.45), 18, 56)

		# Estela residual detrás de la media luna que se deshace en píxeles sueltos
		for i: int in range(steps + 1):
			var u: float = float(i) / float(steps)
			if u > head or u < maxf(0.0, tail - 0.35):
				continue
			var ang: float = base_ang + flip_sweep * lerpf(-sweep, sweep, u)
			var dv := Vector2(cos(ang), sin(ang))
			if u < tail:
				var wake_t: float = (tail - u) / 0.35
				if CombatFx._rnd(salt + _step * 3, i) > wake_t * 1.15:
					var drift: float = wake_t * 6.0
					var p_wake: Vector2 = dv * (radius - drift + (CombatFx._rnd(salt, i + 40) - 0.5) * 5.0)
					CombatFx._px(self, p_wake - Vector2.ONE, 2.0 if wake_t < 0.5 else 1.0, 2.0 if wake_t < 0.5 else 1.0, Color(deep, fade * 0.65))
				continue
			var local_u: float = clampf((u - tail) / maxf(0.08, head - tail), 0.0, 1.0)
			var profile: float = sin(local_u * PI)
			var thick: int = maxi(1, int(round(max_thick * (0.25 + 0.85 * profile) * (1.0 - q * 0.45))))
			var rad_out: float = radius * (0.94 + 0.12 * q)
			for k: int in range(thick):
				var r_k: float = rad_out - float(k) * 2.0
				var col_k: Color = Color.WHITE if k == 0 and local_u > 0.30 else (bright if k == 0 else (mid if k < thick - 1 else deep))
				if q > 0.62 and (i + k + _step) % 2 == 0 and k > 0:
					continue
				CombatFx._px(self, dv * r_k - Vector2.ONE, 2.0, 2.0, Color(col_k, fade))

		# Punta viva de la media luna + chispas que se desprenden del filo
		if q < 0.65:
			var tip_ang: float = base_ang + flip_sweep * lerpf(-sweep, sweep, head)
			var tip_pos: Vector2 = Vector2(cos(tip_ang), sin(tip_ang)) * radius * (0.94 + 0.12 * q)
			CombatFx._star(self, tip_pos, 4.0 * (1.0 - q * 0.6), Color.WHITE, bright, false)
		for i: int in range(10):
			var u_s: float = CombatFx._rnd(salt, i) * head
			if u_s < tail * 0.5:
				continue
			var ang_s: float = base_ang + flip_sweep * lerpf(-sweep, sweep, u_s)
			var dv_s := Vector2(cos(ang_s), sin(ang_s))
			var tan_s := Vector2(-dv_s.y, dv_s.x) * flip_sweep
			var sp_pos: Vector2 = dv_s * (radius + (CombatFx._rnd(salt, i + 17) - 0.3) * 10.0 * q) - tan_s * (6.0 * q)
			var sz: float = 2.0 if q < 0.45 and i % 2 == 0 else 1.0
			CombatFx._px(self, sp_pos, sz, sz, Color(bright if i % 2 == 0 else mid, fade))

	# Estocada con punta afilada, cuerpo cónico y ondas cortadas al aire.
	func _draw_thrust() -> void:
		var q: float = _q()
		var vec: Vector2 = to_local
		var total_len: float = maxf(8.0, vec.length())
		var fwd: Vector2 = vec / total_len
		var side: Vector2 = fwd.orthogonal()
		var fade: float = clampf((1.0 - q) * 2.5, 0.0, 1.0)
		var bright: Color = color.lerp(Color.WHITE, 0.72)
		var deep: Color = color.darkened(0.38)
		var reach: float = total_len * minf(1.0, 0.45 + q * 2.6)
		var tail_start: float = total_len * maxf(0.0, (q - 0.25) * 1.15)
		var tip: Vector2 = fwd * reach

		# Cuerpo de la estocada: más grueso cerca de la punta, ahusado hacia la empuñadura
		var steps: int = clampi(int(total_len / 2.0), 10, 48)
		for i: int in range(steps + 1):
			var d: float = lerpf(tail_start, reach, float(i) / float(steps))
			var u: float = d / maxf(1.0, reach)
			var half_w: float = (1.0 + 3.2 * pow(u, 1.3)) * (1.0 - maxf(0.0, u - 0.78) / 0.22) * (1.0 - q * 0.45)
			var p: Vector2 = fwd * d
			if half_w >= 1.2:
				CombatFx._line(self, p - side * half_w, p + side * half_w, 2.0, Color(deep, fade * 0.85))
				CombatFx._line(self, p - side * (half_w * 0.65), p + side * (half_w * 0.65), 2.0, Color(color, fade))
			CombatFx._px(self, p - Vector2.ONE, 2.0, 2.0, Color(Color.WHITE if u > 0.45 else bright, fade))

		# Punta en lanza / rombo brillante
		if q < 0.78:
			var spear_len: float = clampf(total_len * 0.22, 8.0, 15.0) * (1.0 - q * 0.35)
			var spear_w: float = 4.5 * (1.0 - q * 0.35)
			var base_p: Vector2 = tip - fwd * spear_len
			var tip_front: Vector2 = tip + fwd * 4.0
			CombatFx._line(self, base_p - side * spear_w, tip_front, 2.0, Color(bright, fade))
			CombatFx._line(self, base_p + side * spear_w, tip_front, 2.0, Color(bright, fade))
			CombatFx._line(self, base_p, tip_front, 2.0, Color(Color.WHITE, fade))
			CombatFx._star(self, tip_front, 5.0 * (1.0 - q * 0.5), Color.WHITE, bright, false)

		# Anillo de aire cortado pegado a la base viva del golpe y chispas hacia delante
		if q < 0.65:
			var collar_d: float = maxf(total_len * 0.36, tail_start + 4.0)
			var collar_pos: Vector2 = fwd * minf(collar_d, reach - 6.0)
			var collar_a: float = clampf((0.65 - q) * 2.2, 0.0, 1.0)
			var collar_w: float = (5.0 + 8.0 * q) * (1.0 - q * 0.25)
			CombatFx._line(self, collar_pos - side * collar_w - fwd * 4.0, collar_pos - side * 2.0, 2.0, Color(bright, collar_a * 0.85))
			CombatFx._line(self, collar_pos + side * collar_w - fwd * 4.0, collar_pos + side * 2.0, 2.0, Color(bright, collar_a * 0.85))
		for i: int in range(8):
			var spread: float = (CombatFx._rnd(salt, i) - 0.5) * 14.0
			var ahead: float = (0.35 + 0.80 * CombatFx._rnd(salt, i + 9)) * total_len + q * 16.0
			CombatFx._px(self, fwd * ahead + side * spread * (0.4 + q), 2.0 if i % 2 == 0 else 1.0, 1.0, Color(Color.WHITE if i % 3 == 0 else bright, fade))

	# Rayo pixelado con halo, cuerpo, núcleo blanco ardiente y chispas a lo largo.
	func _draw_beam() -> void:
		var q: float = _q()
		var vec: Vector2 = to_local
		var total_len: float = maxf(8.0, vec.length())
		var fwd: Vector2 = vec / total_len
		var side: Vector2 = fwd.orthogonal()
		var fade: float = clampf((1.0 - q) * 2.4, 0.0, 1.0)
		var pulse: float = 1.0 if _step % 2 == 0 else 0.78
		var shrink: float = 1.0 - q * 0.65
		var outer_w: float = maxf(2.0, roundf(9.0 * shrink * pulse))
		var mid_w: float = maxf(2.0, roundf(5.0 * shrink))
		var bright: Color = color.lerp(Color.WHITE, 0.65)

		CombatFx._line(self, Vector2.ZERO, vec, outer_w, Color(color.darkened(0.25), 0.45 * fade))
		CombatFx._line(self, Vector2.ZERO, vec, mid_w, Color(color, 0.88 * fade))
		if q < 0.82:
			CombatFx._line(self, Vector2.ZERO, vec, maxf(1.0, roundf(2.0 * shrink)), Color(1.0, 1.0, 1.0, fade))

		# Destello en origen y destino
		if q < 0.75:
			CombatFx._star(self, Vector2.ZERO, 7.0 * shrink, Color.WHITE, bright, true)
			CombatFx._star(self, vec, 9.0 * shrink, Color.WHITE, bright, true)

		# Chispas y micro-arcos que saltan a lo largo del haz
		var spark_n: int = clampi(int(total_len / 11.0), 8, 20)
		for i: int in range(spark_n):
			var u: float = CombatFx._rnd(salt + _step * 5, i)
			var sgn: float = 1.0 if i % 2 == 0 else -1.0
			var off_d: float = (3.0 + 13.0 * CombatFx._rnd(salt + _step * 3, i + 20)) * (0.45 + q)
			var p0: Vector2 = vec * u
			var p1: Vector2 = p0 + side * sgn * off_d + fwd * (CombatFx._rnd(salt, i + 5) - 0.5) * 7.0
			if i % 2 == 0 and q < 0.7:
				CombatFx._line(self, p0, p1, 1.0, Color(bright, fade))
			CombatFx._px(self, p1, 2.0 if i % 2 == 0 and q < 0.6 else 1.0, 2.0 if i % 2 == 0 and q < 0.6 else 1.0, Color(Color.WHITE if i % 2 == 0 else color, fade))

	# Impacto sísmico: onda expansiva al radio real, polvo rodante y piedras que rebotan.
	func _draw_slam() -> void:
		var q: float = _q()
		var wave_q: float = clampf(q * 1.9, 0.0, 1.0)
		var ease_w: float = 1.0 - pow(1.0 - wave_q, 2.6)
		var r_now: float = radius * (0.22 + 0.78 * ease_w)
		var wave_a: float = clampf((1.0 - wave_q) * 2.4, 0.0, 1.0)
		var bright: Color = color.lerp(Color.WHITE, 0.65)

		# Destello inicial en el centro
		if q < 0.16:
			CombatFx._star(self, Vector2(0.0, -2.0), radius * 0.42 * (1.0 - q * 3.0), Color.WHITE, bright, true)
		# Onda sísmica en el área exacta de daño
		if wave_q < 1.0:
			CombatFx._ring(self, Vector2.ZERO, r_now, 3.0, Color(color, wave_a), CombatFx.FLAT, 0, 0)
			CombatFx._ring(self, Vector2.ZERO, maxf(2.0, r_now - 3.0), 2.0, Color(bright, wave_a * 0.9), CombatFx.FLAT, 3, _step)
			CombatFx._ring(self, Vector2.ZERO, r_now * 0.72, 2.0, Color(color.darkened(0.2), wave_a * 0.65), CombatFx.FLAT, 2, -_step)

		# Polvo que rueda hacia el borde (cúmulos redondeados en cruz de píxeles)
		var dust_n: int = clampi(int(radius / 5.5), 8, 14)
		var dust_q: float = clampf(q * 1.35, 0.0, 1.0)
		if dust_q < 1.0:
			var dust_a: float = clampf((1.0 - dust_q) * 2.0, 0.0, 0.85)
			for i: int in range(dust_n):
				var a: float = TAU * float(i) / float(dust_n) + CombatFx._rnd(salt, i) * 0.45
				var d: float = radius * (0.35 + 0.68 * (1.0 - pow(1.0 - dust_q, 2.2)))
				var p := Vector2(cos(a) * d, sin(a) * d * CombatFx.FLAT - 4.0 * dust_q)
				var sz: float = maxf(2.0, roundf((5.0 + 3.0 * CombatFx._rnd(salt, i + 6)) * (1.0 - dust_q * 0.45)))
				var half_s: float = floorf(sz * 0.5)
				CombatFx._px(self, p - Vector2(sz * 0.5, half_s * 0.5), sz, maxf(2.0, half_s), Color(0.55, 0.47, 0.38, dust_a * 0.85))
				CombatFx._px(self, p - Vector2(half_s * 0.5, sz * 0.5), maxf(2.0, half_s), sz, Color(0.68, 0.59, 0.48, dust_a * 0.90))
				if sz >= 4.0:
					CombatFx._px(self, p - Vector2(half_s * 0.5, half_s * 0.5), maxf(1.0, half_s - 1.0), maxf(1.0, half_s - 1.0), Color(0.86, 0.79, 0.67, dust_a))

		# Piedras en parábola con sombra y contorno oscuro
		var rock_n: int = clampi(int(radius / 6.0), 7, 12)
		for i: int in range(rock_n):
			var a: float = TAU * float(i) / float(rock_n) + CombatFx._rnd(salt, i + 30) * 0.65
			var fly: float = clampf(q * 1.55, 0.0, 1.0)
			var dist_r: float = radius * (0.42 + 0.58 * CombatFx._rnd(salt, i + 45)) * fly
			var ground := Vector2(cos(a) * dist_r, sin(a) * dist_r * CombatFx.FLAT)
			var up: float = sin(fly * PI) * (15.0 + 18.0 * CombatFx._rnd(salt, i + 60))
			if q > 0.78 and (_step + i) % 2 == 0:
				continue
			var r_sz: float = 3.0 if i % 2 == 0 else 2.0
			CombatFx._px(self, ground - Vector2(r_sz * 0.5, 0.0), r_sz + 1.0, 1.0, Color(0.0, 0.0, 0.0, 0.35))
			var rp: Vector2 = ground - Vector2(0.0, up + 2.0)
			CombatFx._px(self, rp - Vector2.ONE, r_sz + 2.0, r_sz + 2.0, CombatFx.INK)
			CombatFx._px(self, rp, r_sz, r_sz, Color("#7d5a40"))
			CombatFx._px(self, rp, maxf(1.0, r_sz - 1.0), 1.0, Color("#c99d70"))

	# Estallido pequeño (impulso, cofre, invocaciones): anillo pixelado + estrella + chispas.
	func _draw_burst() -> void:
		var q: float = _q()
		var ease_q: float = 1.0 - pow(1.0 - q, 2.4)
		var r_now: float = maxf(4.0, radius * (0.30 + 0.70 * ease_q))
		var fade: float = clampf((1.0 - q) * 2.2, 0.0, 1.0)
		var bright: Color = color.lerp(Color.WHITE, 0.65)
		if q < 0.35:
			CombatFx._star(self, Vector2.ZERO, maxf(4.0, radius * 0.45) * (1.0 - q * 1.8), Color.WHITE, bright, false)
		CombatFx._ring(self, Vector2.ZERO, r_now, 2.0, Color(color, fade), CombatFx.FLAT, 0, 0)
		CombatFx._ring(self, Vector2.ZERO, r_now * 0.72, 1.0, Color(bright, fade * 0.8), CombatFx.FLAT, 2, _step)
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0 + CombatFx._rnd(salt, i) * 0.5
			var p := Vector2(cos(a), sin(a) * CombatFx.FLAT) * (r_now * (0.8 + 0.4 * CombatFx._rnd(salt, i + 7)))
			CombatFx._px(self, p, 2.0 if q < 0.5 else 1.0, 2.0 if q < 0.5 else 1.0, Color(bright if i % 2 == 0 else color, fade))

	# Cadena de rayos pixelada con núcleo blanco y estrellas en cada salto.
	func _draw_chain() -> void:
		if points.size() < 2:
			return
		var q: float = _q()
		var fade: float = clampf((1.0 - q) * 2.6, 0.0, 1.0)
		var glow := Color(0.20, 0.96, 0.92, 0.65 * fade)
		var core := Color(0.92, 1.0, 1.0, fade)
		for i: int in range(points.size() - 1):
			var a: Vector2 = points[i]
			var b: Vector2 = points[i + 1]
			var segs: int = maxi(3, int(a.distance_to(b) / 14.0))
			var perp: Vector2 = (b - a).orthogonal().normalized()
			var prev: Vector2 = a
			for s: int in range(1, segs + 1):
				var t: float = float(s) / float(segs)
				var jitter: float = (CombatFx._rnd(salt + _step * 11 + i * 17, s) - 0.5) * 14.0 if s < segs else 0.0
				var nxt: Vector2 = a.lerp(b, t) + perp * jitter
				CombatFx._line(self, prev, nxt, 3.0 if q < 0.55 else 2.0, glow)
				CombatFx._line(self, prev, nxt, 1.0, core)
				prev = nxt
			CombatFx._star(self, b, 5.0 * (1.0 - q * 0.6), core, glow, i % 2 == 0)

	# Impacto local de golpe directo: destello en estrella, esquirlas direccionales y onda corta en los fuertes.
	func _draw_impact() -> void:
		var q: float = _q()
		var w: float = clampf(weight, 0.15, 1.0)
		var fade: float = clampf((1.0 - q) * 2.6, 0.0, 1.0)
		var fwd: Vector2 = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
		var bright: Color = Color("#FFFBE0") if is_crit else color.lerp(Color.WHITE, 0.72)
		var rim: Color = Color("#FFD94A") if is_crit else color
		var heavy: bool = is_crit or w >= 0.45

		# Destello en estrella en los primeros fotogramas
		if q < 0.52:
			var star_r: float = lerpf(5.0, 13.0, w) * (1.35 if is_crit else 1.0) * (1.0 - q * 1.15)
			CombatFx._star(self, Vector2.ZERO, star_r, Color.WHITE, rim, heavy)
		# Aspa rápida de crítico
		if is_crit and q < 0.42:
			var sl: float = lerpf(10.0, 18.0, w) * (0.4 + 0.8 * minf(1.0, q * 4.0))
			var d1: Vector2 = fwd.rotated(0.55)
			var d2: Vector2 = fwd.rotated(-0.55)
			CombatFx._line(self, -d1 * sl * 0.5, d1 * sl, 2.0, Color(Color.WHITE, fade))
			CombatFx._line(self, -d2 * sl * 0.4, d2 * sl * 0.8, 1.0, Color(rim, fade))

		# Esquirlas direccionales en cono en la dirección del golpe
		var shard_n: int = int(round(lerpf(3.0, 6.0, w))) + (2 if is_crit else 0)
		var ease_q: float = 1.0 - pow(1.0 - q, 2.1)
		for i: int in range(shard_n):
			var spread_ang: float = (CombatFx._rnd(salt, i) - 0.5) * (1.25 if i < shard_n - 2 else 2.6)
			var sd: Vector2 = fwd.rotated(spread_ang)
			var reach: float = lerpf(12.0, 28.0, w) * (0.55 + 0.75 * CombatFx._rnd(salt, i + 13)) * (1.22 if is_crit else 1.0)
			var p_now: Vector2 = sd * (reach * ease_q) + Vector2(0.0, 10.0 * q * q)
			var p_prev: Vector2 = sd * (reach * maxf(0.0, ease_q - 0.24)) + Vector2(0.0, 6.0 * q * q)
			var col_s: Color = Color.WHITE if q < 0.25 and i % 2 == 0 else (bright if i % 2 == 0 else rim)
			if q < 0.6:
				CombatFx._line(self, p_prev, p_now, 1.0, Color(rim, fade * 0.75))
			var sz: float = 2.0 if (is_crit or w > 0.55) and q < 0.55 and i % 2 == 0 else 1.0
			CombatFx._px(self, p_now, sz, sz, Color(col_s, fade))

		# Onda corta en golpes fuertes y críticos
		if heavy:
			var ring_q: float = clampf(q * 1.45, 0.0, 1.0)
			if ring_q < 1.0:
				var ring_r: float = lerpf(10.0, 22.0, w) * (1.25 if is_crit else 1.0) * (0.25 + 0.75 * (1.0 - pow(1.0 - ring_q, 2.5)))
				var ring_a: float = clampf((1.0 - ring_q) * 2.2, 0.0, 1.0)
				CombatFx._ring(self, fwd * 2.0, ring_r, 2.0 if is_crit else 1.0, Color(rim, ring_a), 0.78, 0, 0)
				if is_crit:
					CombatFx._ring(self, fwd * 2.0, ring_r * 0.68, 1.0, Color(Color.WHITE, ring_a * 0.85), 0.78, 2, _step)


static func chain_lightning(layer: Node2D, points: Array[Vector2]) -> void:
	if points.size() < 2 or not _can_spawn(layer):
		return
	var fx := _FxNode.new()
	fx.kind = "chain"
	fx.life = 0.20
	fx.fps = 24.0
	fx.salt = _next_salt()
	var origin: Vector2 = points[0].round()
	fx.global_position = origin
	var local_pts := PackedVector2Array()
	for p: Vector2 in points:
		local_pts.append(p - origin)
	fx.points = local_pts
	layer.add_child(fx)
	for i: int in range(1, mini(points.size(), 6)):
		LightField.flash(layer, points[i - 1], 58.0, Color("#48e8f0"), 0.26, points[i] - points[i - 1])
		FxParticles.burst("spark", points[i], 3, FxParticles.TESLA, 70.0)


static func slash_arc(layer: Node2D, origin: Vector2, dir: Vector2, radius: float, color: Color) -> void:
	if not _can_spawn(layer):
		return
	var fx := _FxNode.new()
	fx.kind = "slash"
	fx.life = 0.24
	fx.fps = 28.0
	fx.salt = _next_salt()
	fx.flip_sweep = 1.0 if _seq % 2 == 0 else -1.0
	fx.global_position = origin.round()
	fx.dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	fx.radius = maxf(10.0, radius)
	fx.color = color
	layer.add_child(fx)
	LightField.flash(layer, fx.global_position + fx.dir * radius * 0.6, radius * 1.6, Color(color, 0.55), 0.18)


static func thrust(layer: Node2D, from_pos: Vector2, to_pos: Vector2, color: Color) -> void:
	if not _can_spawn(layer):
		return
	var fx := _FxNode.new()
	fx.kind = "thrust"
	fx.life = 0.20
	fx.fps = 28.0
	fx.salt = _next_salt()
	fx.global_position = from_pos.round()
	fx.to_local = to_pos - from_pos
	fx.color = color
	layer.add_child(fx)
	LightField.flash(layer, from_pos, 44.0, Color(color, 0.55), 0.16, to_pos - from_pos)


static func slam(layer: Node2D, world_pos: Vector2, color: Color, radius: float) -> void:
	if not _can_spawn(layer):
		return
	var fx := _FxNode.new()
	fx.kind = "slam"
	fx.life = 0.62
	fx.fps = 20.0
	fx.salt = _next_salt()
	fx.global_position = world_pos.round()
	fx.radius = maxf(16.0, radius)
	fx.color = color
	layer.add_child(fx)
	LightField.flash(layer, world_pos, radius * 2.2, Color(color, 1.0), 0.45)
	FxParticles.burst("ember", world_pos, 7, _ramp(color), radius * 1.6)
	FxParticles.burst("dust", world_pos, 6, FxParticles.DUST, radius * 2.0)


static func burst(layer: Node2D, world_pos: Vector2, color: Color, radius: float) -> void:
	if radius >= SLAM_MIN_RADIUS:
		slam(layer, world_pos, color, radius)
		return
	if not _can_spawn(layer):
		return
	var fx := _FxNode.new()
	fx.kind = "burst"
	fx.life = 0.26
	fx.fps = 22.0
	fx.salt = _next_salt()
	fx.global_position = world_pos.round()
	fx.radius = maxf(6.0, radius)
	fx.color = color
	layer.add_child(fx)
	LightField.flash(layer, world_pos, radius * 2.0 + 14.0, Color(color, 0.7), 0.24)
	FxParticles.burst("mote", world_pos, 4, _ramp(color), radius * 2.4)


static func beam(layer: Node2D, from_pos: Vector2, to_pos: Vector2, color: Color) -> void:
	if from_pos.distance_to(to_pos) <= THRUST_MAX_LEN:
		thrust(layer, from_pos, to_pos, color)
		return
	if not _can_spawn(layer):
		return
	var fx := _FxNode.new()
	fx.kind = "beam"
	fx.life = 0.22
	fx.fps = 26.0
	fx.salt = _next_salt()
	fx.global_position = from_pos.round()
	fx.to_local = to_pos - from_pos
	fx.color = color
	layer.add_child(fx)
	# El haz alumbra todo su recorrido, no solo las puntas
	LightField.flash(layer, from_pos, 76.0, Color(color, 0.95), 0.28, to_pos - from_pos)
	LightField.flash(layer, to_pos, 88.0, Color(color, 0.8), 0.30)
	FxParticles.burst("spark", to_pos, 6, _ramp(color), 90.0, from_pos - to_pos)


## Impacto local de golpe directo (no se anuncia por red): estrella, esquirlas direccionales y onda corta.
static func impact(layer: Node2D, pos: Vector2, dir: Vector2, weight: float, color: Color, is_crit: bool) -> void:
	if not _can_spawn(layer, true):
		return
	var fx := _FxNode.new()
	fx.kind = "impact"
	fx.life = 0.28 if is_crit else lerpf(0.18, 0.25, clampf(weight, 0.0, 1.0))
	fx.fps = 28.0
	fx.salt = _next_salt()
	fx.global_position = pos.round()
	fx.dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	fx.weight = clampf(weight, 0.15, 1.0)
	fx.color = color
	fx.is_crit = is_crit
	layer.add_child(fx)
	LightField.flash(layer, pos, lerpf(34.0, 60.0, fx.weight) * (1.25 if is_crit else 1.0), Color(color, 0.50 if not is_crit else 0.80), 0.15)
	FxParticles.burst("spark", pos, 3 + int(fx.weight * 4.0) + (3 if is_crit else 0), _ramp(Color("#FFD94A") if is_crit else color), lerpf(70.0, 130.0, fx.weight), fx.dir)
