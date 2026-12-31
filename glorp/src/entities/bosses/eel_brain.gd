class_name EelBrain
extends BossBrain
## Anguila Madre: zambullida bajo el jugador, barrido de cola, suelo electrificado y rayo en
## cadena. El cuerpo la sigue por el agua tramo a tramo.

const SEGMENTS: int = 10
const GAP: float = 9.0
const EMERGE_RADIUS: float = 38.0
const EMERGE_FUSE: float = 0.80
const CHASE_TIME: float = 0.55
const CHASE_SPEED: float = 230.0
const TAIL_RADIUS: float = 80.0
const TAIL_SPREAD: float = 1.15

var _path: PackedVector2Array = PackedVector2Array()
var _submerged: float = 0.0
var _time: float = 0.0
var _stage: String = ""
var _stage_time: float = 0.0
var _dives_left: int = 0
var _dive_from: Vector2 = Vector2.ZERO
var _dive_to: Vector2 = Vector2.ZERO
var _sweep_time: float = 0.0
var _sweep_dir: float = 0.0
var _bolt_at: float = -9.0


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"dive":
			_dives_left = 2 if boss._phase2 else 1
			_chase()
		"tail":
			_sweep_dir = dir.angle()
			boss.sfx("boss_eel_coil", -7.0)
			boss._add_hazard(boss.global_position, TAIL_RADIUS, 0.62, hit(2.5), GameEnums.DamageType.PHYSICAL, Color("#5CF2E0"), {"shape": "cone", "dir": _sweep_dir, "spread": TAIL_SPREAD, "shake": 3.2})
			if boss._phase2 or boss.global_position.distance_to(player_pos) > TAIL_RADIUS:
				# La cola levanta una ola de chispas para quien se queda lejos
				for i: int in range(5 if boss._phase2 else 3):
					var a: float = _sweep_dir + (float(i) - (2.0 if boss._phase2 else 1.0)) * 0.30
					boss.queue_proj(0.62, Vector2.from_angle(a), 118.0, hit(1.0), GameEnums.DamageType.BIZARRE_TECH, "proj_tech")
		"flood":
			boss.sfx("boss_eel_flood", -7.0)
			_electrify(player_pos, 6 if boss._phase2 else 4, 0.95)
		"chain":
			boss.sfx("boss_eel_charge", -7.0)
			_chain(dir.angle(), player_pos)
			if boss._phase2:
				_chain(dir.angle() + (0.75 if randf() < 0.5 else -0.75), player_pos)


# Persigue bajo el agua y marca dónde va a salir.
func _chase() -> void:
	_stage = "chase"
	_stage_time = CHASE_TIME
	_dives_left -= 1
	boss.hold_gesture(CHASE_TIME + EMERGE_FUSE)
	boss.set_busy(true)
	boss.sfx("boss_dive", -5.0)
	boss.wave(Color("#BFF5EA"), 30.0)


func tick(delta: float, player: Node2D) -> void:
	_time += delta
	_sweep_time = maxf(0.0, _sweep_time - delta)
	var want: float = 1.0 if _stage != "" else 0.0
	_submerged = move_toward(_submerged, want, delta * 4.0)
	match _stage:
		"chase":
			_stage_time -= delta
			if player != null:
				var to: Vector2 = boss.safe_spot(player.global_position)
				boss.global_position = boss.global_position.move_toward(to, CHASE_SPEED * delta)
			if _stage_time <= 0.0:
				_stage = "rise"
				_stage_time = EMERGE_FUSE
				_dive_from = boss.global_position
				_dive_to = boss.safe_spot(player.global_position if player != null else boss.global_position)
				boss._add_hazard(_dive_to, EMERGE_RADIUS, EMERGE_FUSE, hit(2.7), GameEnums.DamageType.PHYSICAL, Color("#5CF2E0"), {"emerge": true, "shake": 4.6})
		"rise":
			_stage_time -= delta
			boss.global_position = _dive_from.lerp(_dive_to, clampf((1.0 - _stage_time / EMERGE_FUSE) * 2.0, 0.0, 1.0))
	_follow()


func on_blast(blown: Array[Dictionary]) -> void:
	var zapped: bool = false
	for h: Dictionary in blown:
		if h.has("emerge"):
			boss.global_position = _dive_to
			_stage = ""
			_submerged = 0.25
			boss.sfx("boss_eel_emerge", -3.0)
			_electrify_ring(_dive_to, 4 if boss._phase2 else 2)
			if _dives_left > 0:
				_chase()
			else:
				boss.set_busy(false)
				boss.release_now()
		elif str(h["shape"]) == "cone":
			_sweep_time = 0.30
			boss.sfx("boss_eel_tail", -5.0)
		elif str(h["shape"]) == "line":
			var d := Vector2.from_angle(float(h["dir"]))
			boss.lightning([h["pos"] as Vector2, (h["pos"] as Vector2) + d * float(h["len"])] as Array[Vector2])
			# El primer tramo es el rayo; los demás, chispazos detrás
			if _time - _bolt_at > 0.6:
				_bolt_at = _time
				boss.sfx("boss_eel_bolt", -7.0)
			else:
				zapped = true
		else:
			zapped = true
	if zapped:
		boss.sfx("boss_eel_zap", -9.0)


func _pool(at: Vector2, radius: float, fuse: float, linger: float) -> void:
	boss._add_hazard(at, radius, fuse, hit(1.9), GameEnums.DamageType.BIZARRE_TECH, Color("#FFE95A") if boss._phase2 else Color("#5CF2E0"), {"linger": linger, "tick_damage": hit(0.6)})


func _electrify_ring(at: Vector2, count: int) -> void:
	var base: float = randf() * TAU
	for i: int in range(count):
		_pool(at + Vector2.from_angle(base + TAU * float(i) / float(count)) * 52.0, 22.0, 0.75, 1.5)


# Un charco bajo el jugador y el resto alrededor, separados para que siempre quede paso.
func _electrify(player_pos: Vector2, count: int, fuse: float) -> void:
	var placed: Array[Vector2] = [player_pos]
	for _try: int in range(60):
		if placed.size() >= count:
			break
		var cand: Vector2 = player_pos + Vector2.from_angle(randf() * TAU) * randf_range(56.0, 112.0)
		if placed.all(func(q: Vector2) -> bool: return q.distance_to(cand) >= 62.0):
			placed.append(cand)
	for q: Vector2 in placed:
		_pool(q, 25.0, fuse, 2.0)


# El rayo salta en zigzag hacia el jugador; cada tramo se enciende un poco después del anterior.
func _chain(angle: float, player_pos: Vector2) -> void:
	var from: Vector2 = boss.global_position
	var hops: int = 6 if boss._phase2 else 5
	var step: float = clampf(from.distance_to(player_pos) * 1.35 / float(hops), 30.0, 56.0)
	for i: int in range(hops):
		var bend: float = 0.62 if i % 2 == 0 else -0.62
		if i == 0:
			bend = 0.31
		boss._add_hazard(from, step * 0.5, 0.72 + 0.09 * float(i), hit(2.3), GameEnums.DamageType.BIZARRE_TECH, Color("#FFE95A"), {"shape": "line", "dir": angle + bend, "len": step, "half": 9.0, "shake": 1.6})
		from += Vector2.from_angle(angle + bend) * step


func on_phase_two() -> void:
	boss.summon("volt_leech", Vector2(-44.0, 12.0))
	boss.summon("volt_leech", Vector2(44.0, -12.0))


func net_state() -> Array:
	return [_submerged, _sweep_time, _sweep_dir]


func net_apply(data: Array) -> void:
	if data.size() == 3 and data.all(func(v: Variant) -> bool: return v is float and is_finite(v)):
		_submerged = data[0]
		_sweep_time = data[1]
		_sweep_dir = data[2]


func puppet_tick(delta: float) -> void:
	_time += delta
	_sweep_time = maxf(0.0, _sweep_time - delta)
	_follow()


# --- Cuerpo ---------------------------------------------------------------------

func _follow() -> void:
	var at: Vector2 = boss.global_position
	if not boss._activated:
		return
	if _path.is_empty():
		# Al despertar está enroscada: un arco a su espalda, lejos del jugador
		var back: float = -1.0 if boss.aim_at(boss.get_player()).x >= 0.0 else 1.0
		for i: int in range(40):
			var v: float = float(i) / 39.0
			_path.append(at + Vector2(back * v * 96.0, sin(v * 5.0) * 15.0))
		_path.reverse()
	if _path[_path.size() - 1].distance_to(at) >= 2.0:
		_path.append(at)
		if _path.size() > 120:
			_path = _path.slice(_path.size() - 100)


func segment_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	var need: float = 15.0
	var walked: float = 0.0
	var prev: Vector2 = boss.global_position
	for i: int in range(_path.size() - 1, -1, -1):
		var d: float = prev.distance_to(_path[i])
		while walked + d >= need and d > 0.001 and out.size() < SEGMENTS:
			var q: Vector2 = prev.lerp(_path[i], (need - walked) / d)
			var side: Vector2 = (prev - _path[i]).normalized().orthogonal()
			var k: float = float(out.size())
			out.append(q + side * sin(_time * 3.2 - k * 0.8) * (1.0 + k * 0.35))
			need += GAP
		walked += d
		prev = _path[i]
		if out.size() >= SEGMENTS:
			break
	if _sweep_time > 0.0:
		# Latigazo: el cuerpo entero cruza el abanico
		var u: float = 1.0 - _sweep_time / 0.30
		var weight: float = sin(u * PI)
		for k: int in range(out.size()):
			var a: float = _sweep_dir + lerpf(-TAIL_SPREAD, TAIL_SPREAD, clampf(u * 1.3 - float(k) * 0.03, 0.0, 1.0))
			out[k] = out[k].lerp(boss.global_position + Vector2.from_angle(a) * (10.0 + float(k + 1) * 7.0), weight)
	return out


func draw_under(canvas: Node2D) -> void:
	if not boss._activated:
		return
	var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames("boss_eel_segment", "idle" + (BossMotion.SUFFIX_P2 if boss._second_look else ""))
	var pts: PackedVector2Array = segment_points()
	var glow: Color = boss.aura_now()
	if _submerged > 0.2:
		# Bajo el agua: una sombra larga y la estela en uve que abre al avanzar
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		canvas.draw_circle(Vector2.ZERO, 26.0 * _submerged, Color(0.02, 0.06, 0.12, 0.5))
		for i: int in range(3):
			var w: float = fposmod(_time * 1.6 + float(i) / 3.0, 1.0)
			canvas.draw_arc(Vector2.ZERO, 10.0 + 26.0 * w, 0.0, TAU, 26, Color(glow.lerp(Color.WHITE, 0.5), 0.8 * (1.0 - w) * _submerged), 2.0)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k: int in range(pts.size() - 1, -1, -1):
		var tex: Texture2D = frames[clampi(int(float(k) / float(SEGMENTS - 1) * 4.0), 0, 4)]
		var sz: Vector2 = tex.get_size()
		var bob: float = sin(_time * 4.0 - float(k) * 0.9)
		# Hundirse es dejar de ver las filas de abajo mientras el lomo baja
		var down: float = clampf(_submerged * 1.25 - float(k) * 0.02 + (0.12 + 0.10 * bob), 0.0, 1.0)
		var rows: float = roundf((sz.y - 2.0) * (1.0 - down))
		var at: Vector2 = (pts[k] - boss.global_position).round()
		canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
		canvas.draw_arc(Vector2.ZERO, 9.0 - float(k) * 0.35 + bob, 0.0, TAU, 14, Color(glow, 0.40 - 0.02 * float(k)), 1.6)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if rows >= 2.0:
			canvas.draw_texture_rect_region(tex, Rect2(at + Vector2(-sz.x * 0.5, -rows), Vector2(sz.x, rows)), Rect2(0.0, 0.0, sz.x, rows))
