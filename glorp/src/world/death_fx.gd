class_name DeathFx
extends Node2D
## Partículas pixeladas de muerte. Un solo nodo simula y dibuja todas (sin nodos por partícula),
## con un tope global, y es el único que toca Engine.time_scale.

enum Kind { CHUNK, GLOB, SHRED, SPARK, SMOKE, WISP, INWARD }

const MAX_PARTICLES: int = 900
const MAX_STAINS: int = 40
const MAX_FLASHES: int = 24
const GRAVITY: float = 330.0
## Lo que tarda un jefe en caer del todo.
const BOSS_FALL: float = 2.0
## Límites de micro-pausa de impacto (ms reales) y descanso entre micro-pausas.
const HIT_STOP_MIN_MS: int = 30
const HIT_STOP_MAX_MS: int = 70
const HIT_STOP_COOLDOWN_MS: int = 240


class Particle:
	extends RefCounted

	var kind: int = Kind.CHUNK
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var height: float = 0.0
	var climb: float = 0.0
	var size: int = 2
	var color: Color = Color.WHITE
	var life: float = 1.0
	var total: float = 1.0
	var phase: float = 0.0


class Ring:
	extends RefCounted

	var pos: Vector2 = Vector2.ZERO
	var radius: float = 30.0
	var color: Color = Color.WHITE
	var age: float = 0.0
	var total: float = 0.35
	var thick: int = 2


class Stain:
	extends RefCounted

	var rects: Array[Rect2] = []
	var color: Color = Color.WHITE
	var life: float = 7.0


class Ghost:
	extends RefCounted

	var frames: Array[Texture2D] = []
	var pos: Vector2 = Vector2.ZERO   ## Pies del cuerpo
	var push: Vector2 = Vector2.ZERO
	var flip: bool = false
	var boss: bool = false
	var grow: float = 1.0
	var color: Color = Color.WHITE
	var age: float = 0.0
	var total: float = 1.25


class _StainLayer:
	extends Node2D

	var stains: Array[Stain] = []

	func _draw() -> void:
		for s: Stain in stains:
			var c := Color(s.color, s.color.a * clampf(s.life / 2.5, 0.0, 1.0))
			for r: Rect2 in s.rects:
				draw_rect(r, c)


class Flash:
	extends RefCounted

	var pos: Vector2 = Vector2.ZERO
	var radius: float = 12.0
	var pillar: float = 0.0   ## Altura de columna vertical en remates de campeones y jefes
	var color: Color = Color.WHITE
	var age: float = 0.0
	var total: float = 0.16


signal shake_requested(strength: float)

var _particles: Array[Particle] = []
var _rings: Array[Ring] = []
var _ghosts: Array[Ghost] = []
var _flashes: Array[Flash] = []
var _delayed: Array[Dictionary] = []
var _stain_layer: _StainLayer = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _slow_until_ms: int = 0
var _hit_stop_ready_ms: int = 0
var _slowing: bool = false


func _ready() -> void:
	# ALWAYS: la cámara lenta debe terminar aunque se abra la pausa a mitad.
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 19
	_stain_layer = _StainLayer.new()
	_stain_layer.z_as_relative = false
	_stain_layer.z_index = -4
	add_child(_stain_layer)


func _exit_tree() -> void:
	_restore_time()


func clear() -> void:
	_particles.clear()
	_rings.clear()
	_ghosts.clear()
	_flashes.clear()
	_delayed.clear()
	_stain_layer.stains.clear()
	_stain_layer.queue_redraw()
	_hit_stop_ready_ms = 0
	_restore_time()
	queue_redraw()


func active_count() -> int:
	return _particles.size() + _rings.size() + _ghosts.size() + _flashes.size() + _delayed.size() + _stain_layer.stains.size()


## Única puerta pública para pedir una micro-pausa (30-70 ms) con descanso.
## Nunca pausa en sala (Net.is_online()). Devuelve true si se aplicó.
func request_hit_stop(real_ms: int, time_scale: float = 0.06, force: bool = false) -> bool:
	if Net.is_online():
		return false
	if is_inside_tree() and get_tree().paused:
		return false
	var now: int = Time.get_ticks_msec()
	if not force:
		if _slowing or now < _hit_stop_ready_ms:
			return false
		real_ms = clampi(real_ms, HIT_STOP_MIN_MS, HIT_STOP_MAX_MS)
	var ms: int = maxi(10, real_ms)
	_hit_stop_ready_ms = maxi(_hit_stop_ready_ms, now + ms + HIT_STOP_COOLDOWN_MS)
	_hit_stop(clampf(time_scale, 0.03, 0.9), ms)
	return true


func _hit_stop(time_scale: float, real_ms: int) -> void:
	if Net.is_online(): # frenaría a toda la sala
		return
	var until: int = Time.get_ticks_msec() + real_ms
	# No acortar una cámara lenta más larga ya activa (p. ej. muerte de jefe).
	if _slowing and until <= _slow_until_ms:
		return
	Engine.time_scale = time_scale
	_slow_until_ms = until
	_slowing = true


func _restore_time() -> void:
	if _slowing:
		_slowing = false
		Engine.time_scale = 1.0


# --- Emisión ----------------------------------------------------------------

func spawn_enemy(enemy_type: String, pos: Vector2, color: Color, push: Vector2, champion: bool) -> void:
	var m: float = 1.75 if champion else 1.15
	var body: Ghost = _body(enemy_type, pos + Vector2(0.0, 6.0), color, 0.58 if champion else 0.52)
	body.push = push * (24.0 if champion else 20.0)
	body.grow = 1.24 if champion else 1.0
	_flash(pos, 18.0 if champion else 11.0, 64.0 if champion else 0.0, Color.WHITE if champion else color.lerp(Color.WHITE, 0.6), 0.24 if champion else 0.13, color)
	FxParticles.burst("ember", pos + Vector2(0.0, 6.0), 9 if champion else 4, [Color.WHITE, color.lightened(0.4), color, color.darkened(0.4)], 60.0)
	match enemy_type:
		"spore_crawler_ember", "coil_drone_ember", "void_acolyte_ember", "coil_drone_ember_chief", "void_acolyte_ember_chief":
			_ember(pos, push, m, enemy_type.begins_with("coil_drone"))
		"void_acolyte_ice", "void_acolyte_ice_chief":
			_ice(pos, push, m)
		"void_acolyte":
			_acolyte(pos, push, m)
		"coil_drone":
			_drone(pos, push, m)
		"volt_leech":
			_leech(pos, push, m)
		"bone_sentinel":
			_sentinel(pos, push, m)
		_:
			_spore(pos, push, m)
	if champion:
		_ring(pos, 58.0, Color.WHITE, 0.30, 3)
		_ring(pos, 78.0, color, 0.50, 3)
		_emit(Kind.SPARK, pos, 20, [Color.WHITE, color, Color("#FFD94A")], 140.0, 260.0, 0.28, 0.52, 2, 3, push * 45.0)
		_delayed.append({"t": 0.11, "stage": "champ_pop", "pos": pos, "color": color})
		request_hit_stop(60, 0.05, true)
		shake_requested.emit(4.8)
	else:
		shake_requested.emit(2.0)


func spawn_boss(pos: Vector2, boss_type: String, color: Color) -> void:
	var pal: Array[Color] = _boss_palette(boss_type, color)
	# BossEntity y WorldRoot anuncian la misma muerte: un solo cuerpo
	var already: bool = _ghosts.any(func(g: Ghost) -> bool: return g.boss and g.age < 0.1)
	if not already:
		_body(boss_type, pos + Vector2(0.0, 10.0), pal[0], BOSS_FALL).boss = true

	_hit_stop(0.28, 420)
	shake_requested.emit(6.4)
	_flash(pos, 26.0, 90.0, Color.WHITE, 0.28)
	_ring(pos, 66.0, Color.WHITE, 0.35, 3)
	# Reventones cada vez más seguidos; tras el último se desploma y se deshace
	for i: int in range(10):
		var off := Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(-28.0, 8.0))
		var u: float = float(i) / 9.0
		_delayed.append({"t": 0.14 + BOSS_FALL * 0.72 * (1.0 - pow(1.0 - u, 1.5)), "stage": "pop", "pos": pos + off, "pal": pal, "type": boss_type})
	_delayed.append({"t": BOSS_FALL - 0.18, "stage": "boss_gather", "pos": pos, "pal": pal, "type": boss_type})
	_delayed.append({"t": BOSS_FALL, "stage": "final", "pos": pos, "pal": pal, "type": boss_type})


# Cuerpo que cae con su animación de muerte. Los enemigos siempre miran al jugador.
func _body(sprite_id: String, feet: Vector2, color: Color, total: float) -> Ghost:
	var g := Ghost.new()
	g.frames = PixelArtFactory.get_animation_frames(sprite_id, "death")
	g.pos = feet
	g.color = color
	g.total = total
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D if is_inside_tree() else null
	g.flip = player != null and player.global_position.x < feet.x
	_ghosts.append(g)
	queue_redraw()
	return g


func _boss_palette(boss_type: String, color: Color) -> Array[Color]:
	match boss_type:
		"boss_matriarch":
			return [Color("#ff7ae0"), Color("#8fe06a"), Color("#d9ff9e"), Color("#5c2a5e")]
		"boss_colossus":
			return [Color("#ff8a2e"), Color("#ffd261"), Color("#4a4248"), Color("#8c3417")]
		"boss_seraph":
			return [Color("#a6f0ff"), Color("#ffffff"), Color("#5aa9ff"), Color("#c4b5fd")]
		"boss_archon":
			return [Color("#b46bff"), Color("#42f5e6"), Color("#f4d069"), Color("#33204f")]
		"boss_eel":
			return [Color("#ffe95a"), Color("#5cf2e0"), Color("#5a58a8"), Color("#1d4560")]
		"boss_bonewright":
			return [Color("#ff9a4a"), Color("#fff6dc"), Color("#dca646"), Color("#33263e")]
	return [color, Color.WHITE, color.darkened(0.3), color.darkened(0.6)]


func _run_stage(d: Dictionary) -> void:
	var pos: Vector2 = d["pos"] as Vector2
	if d["stage"] == "champ_pop":
		var col: Color = d["color"] as Color
		_flash(pos, 15.0, 0.0, Color("#FFF6CC"), 0.16)
		_ring(pos, 46.0, Color("#FFD94A"), 0.26, 2)
		_emit(Kind.SPARK, pos, 14, [Color.WHITE, Color("#FFD94A"), col], 110.0, 210.0, 0.22, 0.44, 2, 2, Vector2.ZERO)
		return
	var pal: Array[Color] = d["pal"] as Array[Color]
	var mechanical: bool = d["type"] in ["boss_colossus", "boss_archon", "boss_bonewright"]
	if d["stage"] == "pop":
		_flash(pos, 12.0, 0.0, pal[1], 0.14)
		_ring(pos, 28.0, pal[1], 0.24, 2)
		_emit(Kind.SPARK, pos, 10, [Color.WHITE, pal[0], pal[1]], 75.0, 185.0, 0.2, 0.48, 2, 3, Vector2.ZERO)
		_emit(Kind.CHUNK if mechanical else Kind.GLOB, pos, 8, pal, 35.0, 95.0, 0.8, 1.4, 2, 4, Vector2.ZERO)
		_emit(Kind.SMOKE, pos, 3, [pal[3]], 4.0, 16.0, 0.6, 1.0, 4, 6, Vector2.ZERO)
		shake_requested.emit(3.4)
		SoundManager.play_sfx("explosion", 0.22, -9.0)
		return
	if d["stage"] == "boss_gather":
		# Breve succión luminosa justo antes del estallido final del jefe
		for i: int in range(20):
			var a: float = TAU * float(i) / 20.0
			var p := _make(Kind.INWARD, pos + Vector2(cos(a), sin(a) * 0.72) * 44.0, pal[i % 2], 2, 0.17)
			p.vel = (pos - p.pos) / 0.17
			_push(p)
		return
	_flash(pos, 34.0, 150.0, pal[1], 0.42)
	_ring(pos, 76.0, Color.WHITE, 0.40, 4)
	_ring(pos, 128.0, pal[0], 0.78, 4)
	_ring(pos, 168.0, pal[1], 1.08, 2)
	LightField.flash(self, pos, 240.0, pal[0], 1.3) # el último fogonazo llena la sala
	FxParticles.burst("ember", pos, 26, [Color.WHITE, pal[1], pal[0], pal[3]], 130.0)
	_emit(Kind.SPARK, pos, 54, [Color.WHITE, pal[0], pal[1]], 130.0, 340.0, 0.35, 0.85, 2, 3, Vector2.ZERO)
	_emit(Kind.CHUNK, pos, 44, pal, 45.0, 175.0, 1.4, 2.4, 2, 5, Vector2.ZERO)
	_emit(Kind.GLOB, pos, 26, pal, 35.0, 140.0, 1.0, 1.8, 2, 4, Vector2.ZERO)
	_emit(Kind.SMOKE, pos, 16, [pal[3], pal[3].lightened(0.2)], 10.0, 44.0, 0.9, 1.8, 5, 9, Vector2.ZERO)
	_emit(Kind.WISP, pos, 20, [pal[0], pal[1]], 6.0, 32.0, 1.4, 2.6, 2, 2, Vector2.ZERO)
	_stain(pos, pal[3], 34.0, 36)
	_hit_stop(0.32, 260)
	shake_requested.emit(7.5)
	SoundManager.play_sfx("explosion", 0.03, -2.0)


func _spore(pos: Vector2, push: Vector2, m: float) -> void:
	var goo: Array[Color] = [Color("#62e08a"), Color("#3fae6a"), Color("#c8ff9e")]
	_emit(Kind.GLOB, pos, int(15 * m), goo, 35.0, 115.0, 0.7, 1.2, 2, 4, push * 60.0)
	_emit(Kind.CHUNK, pos, int(6 * m), [Color("#d98a3a"), Color("#8c4a24"), Color("#f4d9a8")], 30.0, 90.0, 0.9, 1.5, 2, 4, push * 70.0)
	_emit(Kind.WISP, pos, int(8 * m), [Color("#ffd361"), Color("#d9ff9e")], 5.0, 24.0, 1.0, 1.9, 1, 1, Vector2.ZERO)
	_ring(pos, 20.0 * m, goo[2], 0.20, 2)
	_stain(pos + Vector2(0.0, 6.0) + push * 5.0, Color("#2f8a55"), 11.0 * m, int(13 * m))


func _acolyte(pos: Vector2, push: Vector2, m: float) -> void:
	# Implosión: las motas convergen y al llegar revienta el anillo
	for i: int in range(int(16 * m)):
		var a: float = TAU * float(i) / (16.0 * m)
		var p := _make(Kind.INWARD, pos + Vector2(cos(a), sin(a) * 0.8) * 24.0 * m, [Color("#b46bff"), Color("#e9c9ff")][i % 2], 2, 0.17)
		p.vel = (pos - p.pos) / 0.17
		_push(p)
	_delayed.append({"t": 0.16, "stage": "void_pop", "pos": pos, "m": m, "push": push})
	_emit(Kind.SHRED, pos, int(18 * m), [Color("#7a4fc0"), Color("#54328c"), Color("#a873ef"), Color("#2c1a44")], 22.0, 85.0, 1.1, 1.9, 3, 5, push * 40.0)
	var soul := _make(Kind.WISP, pos, Color("#f1e6ff"), 5, 1.9)
	soul.climb = 26.0
	_push(soul)
	_emit(Kind.WISP, pos, int(7 * m), [Color("#c99bff"), Color("#e9dcff")], 6.0, 26.0, 0.9, 1.6, 1, 2, Vector2.ZERO)
	_stain(pos + Vector2(0.0, 6.0), Color("#3a1f5c"), 9.0 * m, int(10 * m))


func _void_pop(d: Dictionary) -> void:
	var pos: Vector2 = d["pos"] as Vector2
	var m: float = float(d["m"])
	_ring(pos, 12.0 * m, Color.WHITE, 0.12, 3)
	_ring(pos, 32.0 * m, Color("#b46bff"), 0.32, 2)
	LightField.flash(self, pos, 60.0 * m, Color("#b46bff"), 0.30)
	_emit(Kind.SPARK, pos, int(18 * m), [Color("#e28eff"), Color("#ffffff"), Color("#a566f0")], 90.0, 190.0, 0.25, 0.5, 2, 2, Vector2.ZERO)


func _drone(pos: Vector2, push: Vector2, m: float) -> void:
	_emit(Kind.CHUNK, pos, int(17 * m), [Color("#a9b5c6"), Color("#5d687a"), Color("#f4d069"), Color("#c2923a")], 25.0, 95.0, 1.2, 2.0, 2, 5, push * 45.0)
	_emit(Kind.SPARK, pos, int(20 * m), [Color("#afffff"), Color("#42f5e6"), Color("#fff1a8")], 100.0, 210.0, 0.2, 0.45, 2, 2, push * 30.0)
	_emit(Kind.SMOKE, pos, int(5 * m), [Color("#3a3f4a"), Color("#565d6b")], 4.0, 16.0, 0.8, 1.5, 3, 6, Vector2.ZERO)
	_ring(pos, 22.0 * m, Color("#afffff"), 0.16, 2)
	_stain(pos + Vector2(0.0, 6.0), Color("#1c1a22"), 7.0 * m, int(8 * m))


# Se apaga: costra que salta, goterones de lava y humo. Los mecánicos sueltan además su chapa.
func _ember(pos: Vector2, push: Vector2, m: float, metal: bool) -> void:
	var lava: Array[Color] = [Color("#ff741a"), Color("#ffc23e"), Color("#b8300f")]
	_emit(Kind.CHUNK, pos, int(14 * m), [Color("#5f4a4d"), Color("#8c7070"), Color("#37292e")], 28.0, 100.0, 1.1, 1.9, 2, 5, push * 55.0)
	if metal:
		_emit(Kind.CHUNK, pos, int(8 * m), [Color("#a5a1a8"), Color("#c8703a"), Color("#6c6a76")], 30.0, 110.0, 1.1, 1.9, 2, 4, push * 45.0)
	_emit(Kind.GLOB, pos, int(9 * m), lava, 30.0, 100.0, 0.7, 1.2, 2, 3, push * 60.0)
	_emit(Kind.SPARK, pos, int(14 * m), [Color("#fff4bc"), Color("#ffc23e"), Color("#ff741a")], 90.0, 190.0, 0.22, 0.5, 2, 2, push * 30.0)
	_emit(Kind.SMOKE, pos, int(6 * m), [Color("#4a3e42"), Color("#6e6064")], 4.0, 18.0, 0.8, 1.6, 3, 6, Vector2.ZERO)
	_emit(Kind.WISP, pos, int(7 * m), [Color("#ffc23e"), Color("#ff741a")], 5.0, 26.0, 1.0, 1.9, 1, 1, Vector2.ZERO)
	_ring(pos, 22.0 * m, Color("#ffc23e"), 0.20, 2)
	_stain(pos + Vector2(0.0, 6.0) + push * 5.0, Color("#7a2412"), 10.0 * m, int(11 * m))


# Se quiebra en esquirlas y queda una nube de escarcha.
func _ice(pos: Vector2, push: Vector2, m: float) -> void:
	_emit(Kind.CHUNK, pos, int(18 * m), [Color("#aee4ff"), Color("#ffffff"), Color("#55a6e8")], 35.0, 120.0, 1.0, 1.8, 2, 5, push * 55.0)
	_emit(Kind.SHRED, pos, int(9 * m), [Color("#2e6dba"), Color("#1d3f7c"), Color("#55a6e8")], 22.0, 80.0, 1.0, 1.7, 3, 5, push * 40.0)
	_emit(Kind.SPARK, pos, int(12 * m), [Color("#ffffff"), Color("#aee4ff")], 90.0, 180.0, 0.22, 0.45, 2, 2, push * 30.0)
	_emit(Kind.SMOKE, pos, int(4 * m), [Color("#b4d8f2"), Color("#7ba6d4")], 4.0, 16.0, 0.7, 1.3, 3, 5, Vector2.ZERO)
	_emit(Kind.WISP, pos, int(8 * m), [Color("#e4f6ff"), Color("#aee4ff")], 6.0, 26.0, 1.0, 1.8, 1, 2, Vector2.ZERO)
	_ring(pos, 24.0 * m, Color("#aee4ff"), 0.24, 2)
	_stain(pos + Vector2(0.0, 6.0), Color("#7ba6d4"), 9.0 * m, int(10 * m))


func _leech(pos: Vector2, push: Vector2, m: float) -> void:
	_emit(Kind.GLOB, pos, int(14 * m), [Color("#5a66a8"), Color("#34386e"), Color("#9ab0e6")], 30.0, 105.0, 0.7, 1.2, 2, 4, push * 60.0)
	_emit(Kind.SPARK, pos, int(16 * m), [Color("#ffe95a"), Color("#fffbd8"), Color("#5cf2e0")], 90.0, 200.0, 0.2, 0.45, 2, 2, push * 30.0)
	_ring(pos + Vector2(0.0, 6.0), 26.0 * m, Color("#ffe95a"), 0.22, 2)
	_ring(pos + Vector2(0.0, 6.0), 16.0 * m, Color("#bff5ea"), 0.40, 2)
	_stain(pos + Vector2(0.0, 6.0) + push * 5.0, Color("#2a3066"), 10.0 * m, int(11 * m))


func _sentinel(pos: Vector2, push: Vector2, m: float) -> void:
	_emit(Kind.CHUNK, pos, int(16 * m), [Color("#e2d2ae"), Color("#fff6dc"), Color("#b09a80")], 25.0, 100.0, 1.3, 2.2, 2, 5, push * 50.0)
	_emit(Kind.CHUNK, pos, int(9 * m), [Color("#dca646"), Color("#a06a2a"), Color("#ffe69a")], 40.0, 120.0, 1.2, 2.0, 2, 4, push * 40.0)
	_emit(Kind.SMOKE, pos, int(5 * m), [Color("#6e5a50"), Color("#8a7768")], 4.0, 16.0, 0.7, 1.3, 3, 6, Vector2.ZERO)
	_ring(pos, 20.0 * m, Color("#ffe69a"), 0.18, 2)
	_stain(pos + Vector2(0.0, 6.0), Color("#5c4a3c"), 8.0 * m, int(8 * m))


func _make(kind: int, pos: Vector2, color: Color, size: int, life: float) -> Particle:
	var p := Particle.new()
	p.kind = kind
	p.pos = pos
	p.color = color
	p.size = size
	p.life = life
	p.total = life
	p.phase = _rng.randf() * TAU
	return p


func _push(p: Particle) -> void:
	if _particles.size() < MAX_PARTICLES:
		_particles.append(p)


func _emit(
	kind: int,
	pos: Vector2,
	count: int,
	colors: Array[Color],
	speed_min: float,
	speed_max: float,
	life_min: float,
	life_max: float,
	size_min: int,
	size_max: int,
	bias: Vector2
) -> void:
	# Cerca del tope se emite proporcionalmente menos, en vez de cortar a los últimos.
	var room: float = 1.0 - float(_particles.size()) / float(MAX_PARTICLES)
	var n: int = int(ceil(float(count) * clampf(room * 2.0, 0.25, 1.0)))
	for i: int in range(n):
		var a: float = _rng.randf() * TAU
		var p := _make(kind, pos, colors[i % colors.size()], _rng.randi_range(size_min, size_max), _rng.randf_range(life_min, life_max))
		p.vel = Vector2(cos(a), sin(a) * 0.62) * _rng.randf_range(speed_min, speed_max) + bias
		match kind:
			Kind.CHUNK, Kind.GLOB:
				p.climb = _rng.randf_range(50.0, 135.0)
				p.height = 2.0
			Kind.SHRED:
				p.climb = _rng.randf_range(35.0, 70.0)
			Kind.SMOKE:
				p.climb = _rng.randf_range(10.0, 24.0)
			Kind.SPARK:
				p.climb = _rng.randf_range(10.0, 95.0)
				p.height = 5.0
			Kind.WISP:
				p.climb = _rng.randf_range(10.0, 26.0)
		_push(p)


func _ring(pos: Vector2, radius: float, color: Color, total: float, thick: int) -> void:
	var r := Ring.new()
	r.pos = pos
	r.radius = radius
	r.color = color
	r.total = total
	r.thick = thick
	_rings.append(r)


# `glow`: color de la luz, si no es el del destello.
func _flash(pos: Vector2, radius: float, pillar: float, color: Color, total: float, glow: Color = Color.TRANSPARENT) -> void:
	if _flashes.size() >= MAX_FLASHES:
		_flashes.pop_front()
	var f := Flash.new()
	f.pos = pos
	f.radius = radius
	f.pillar = pillar
	f.color = color
	f.total = total
	_flashes.append(f)
	LightField.flash(self, pos, 40.0 + radius * 2.8 + pillar * 0.5, glow if glow.a > 0.0 else color, total * 2.2)


func _stain(pos: Vector2, color: Color, radius: float, blobs: int) -> void:
	var s := Stain.new()
	s.color = Color(color, 0.62)
	# Filas disjuntas: rectángulos solapados se verían más oscuros con alfa.
	var filled: Dictionary = {}
	for i: int in range(blobs):
		var a: float = _rng.randf() * TAU
		var d: float = radius * _rng.randf()
		var c := Vector2(roundf(cos(a) * d * 0.5), roundf(sin(a) * d * 0.28)) * 2.0
		var half: int = 1 if d > radius * 0.6 else 2
		for yy: int in range(-half + 1, half):
			for xx: int in range(-half, half + 1):
				filled[Vector2i(int(c.x) + xx * 2, int(c.y) + yy * 2)] = true
	var origin := pos.round()
	for cell: Vector2i in filled:
		s.rects.append(Rect2(origin + Vector2(cell), Vector2(2.0, 2.0)))
	_stain_layer.stains.append(s)
	if _stain_layer.stains.size() > MAX_STAINS:
		_stain_layer.stains.pop_front()
	_stain_layer.queue_redraw()


# --- Simulación ---------------------------------------------------------------

func _process(delta: float) -> void:
	if _slowing and Time.get_ticks_msec() >= _slow_until_ms:
		_restore_time()
	if get_tree().paused:
		_restore_time()
		return
	if _particles.is_empty() and _rings.is_empty() and _ghosts.is_empty() and _flashes.is_empty() and _delayed.is_empty() and _stain_layer.stains.is_empty():
		return

	var pending: Array[Dictionary] = _delayed
	_delayed = []
	for d: Dictionary in pending:
		d["t"] = float(d["t"]) - delta
		if float(d["t"]) > 0.0:
			_delayed.append(d)
		elif d["stage"] == "void_pop":
			_void_pop(d)
		else:
			_run_stage(d)

	var keep: int = 0
	for p: Particle in _particles:
		p.life -= delta
		if p.life <= 0.0:
			continue
		_step(p, delta)
		_particles[keep] = p
		keep += 1
	_particles.resize(keep)

	for i: int in range(_rings.size() - 1, -1, -1):
		_rings[i].age += delta
		if _rings[i].age >= _rings[i].total:
			_rings.remove_at(i)
	for i: int in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].age += delta
		if _ghosts[i].age >= _ghosts[i].total:
			_ghosts.remove_at(i)
	for i: int in range(_flashes.size() - 1, -1, -1):
		_flashes[i].age += delta
		if _flashes[i].age >= _flashes[i].total:
			_flashes.remove_at(i)

	var stains: Array[Stain] = _stain_layer.stains
	if not stains.is_empty():
		for i: int in range(stains.size() - 1, -1, -1):
			stains[i].life -= delta
			if stains[i].life <= 0.0:
				stains.remove_at(i)
		_stain_layer.queue_redraw()
	queue_redraw()


func _step(p: Particle, delta: float) -> void:
	p.pos += p.vel * delta
	match p.kind:
		Kind.CHUNK, Kind.GLOB:
			p.climb -= GRAVITY * delta
			p.height += p.climb * delta
			if p.height <= 0.0:
				p.height = 0.0
				if p.kind == Kind.GLOB:
					p.vel = Vector2.ZERO
					p.climb = 0.0
				else:
					p.climb = absf(p.climb) * 0.42
					p.vel *= 0.55
					if p.climb < 14.0:
						p.climb = 0.0
						p.vel = Vector2.ZERO
		Kind.SHRED:
			p.climb = maxf(-20.0, p.climb - 120.0 * delta)
			p.height = maxf(0.0, p.height + p.climb * delta)
			p.vel *= maxf(0.0, 1.0 - 2.6 * delta)
			if p.height > 0.0:
				p.pos.x += sin(p.phase + p.life * 9.0) * 22.0 * delta
		Kind.SPARK:
			# Caen con su peso y botan una o dos veces antes de apagarse
			p.vel *= maxf(0.0, 1.0 - 3.0 * delta)
			p.climb -= GRAVITY * delta
			p.height += p.climb * delta
			if p.height < 0.0:
				p.height = 0.0
				p.climb = absf(p.climb) * 0.45
				p.vel *= 0.7
				p.color = p.color.darkened(0.18) # cada bote la enfría
		Kind.SMOKE, Kind.WISP:
			p.height += p.climb * delta
			p.vel *= maxf(0.0, 1.0 - 1.8 * delta)
			if p.kind == Kind.WISP:
				p.pos.x += sin(p.phase + p.life * 6.0) * 14.0 * delta


# --- Dibujo --------------------------------------------------------------------

func _draw_body(g: Ghost) -> void:
	var gt: float = clampf(g.age / g.total, 0.0, 0.999)
	var tex: Texture2D = g.frames[int(gt * float(g.frames.size()))]
	var at: Vector2 = g.pos + g.push * (1.0 - pow(1.0 - gt, 3.0))
	var tint := Color.WHITE
	if g.boss:
		at += Vector2(_rng.randi_range(-2, 2), _rng.randi_range(-1, 1)) * (0.4 + gt)
		var flash: float = 1.0 + 2.2 * absf(sin(g.age * 22.0)) * gt
		tint = Color(flash, flash, flash).lerp(Color(g.color.r * 3.0, g.color.g * 3.0, g.color.b * 3.0), gt)
	elif g.age < 0.08:
		tint = Color(3.0, 3.0, 3.0)
	var sz: Vector2 = tex.get_size() * g.grow
	var margin: float = 4.0 if g.boss else 2.0
	var sx: float = (-1.0 if g.flip else 1.0) * (1.22 if not g.boss and g.age < 0.06 else 1.0)
	var sy: float = 0.78 if not g.boss and g.age < 0.06 else 1.0
	draw_set_transform(at.round(), 0.0, Vector2(sx, sy))
	draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5, -sz.y + margin), sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	for g: Ghost in _ghosts:
		_draw_body(g)

	for p: Particle in _particles:
		var at := Vector2(roundf(p.pos.x), roundf(p.pos.y - p.height))
		var left: float = p.life / p.total
		var s: float = float(p.size)
		match p.kind:
			Kind.SMOKE:
				var grow: float = roundf(s * (1.0 + (1.0 - left) * 0.9))
				var c := Color(p.color, 0.55 * left)
				# Cruz de dos rectángulos disjuntos: silueta redondeada sin perder el píxel
				draw_rect(Rect2(at - Vector2(grow, grow * 0.5).floor(), Vector2(grow * 2.0, grow)), c)
				draw_rect(Rect2(at - Vector2(grow * 0.5, grow).floor(), Vector2(grow, grow - floorf(grow * 0.5))), c)
			Kind.SPARK:
				var tail: Vector2 = Vector2(p.vel.x, p.vel.y - p.climb) * 0.030
				draw_rect(Rect2((at - tail).round(), Vector2(s, s)), Color(p.color, 0.45 * left))
				draw_rect(Rect2((at - tail * 0.5).round(), Vector2(s, s)), Color(p.color, 0.75))
				draw_rect(Rect2(at, Vector2(s, s)), p.color)
			Kind.SHRED:
				var flip: bool = sin(p.phase + p.life * 12.0) > 0.0
				draw_rect(Rect2(at, Vector2(s, 1.0) if flip else Vector2(maxf(1.0, s - 1.0), s)), Color(p.color, minf(1.0, left * 3.0)))
			Kind.WISP:
				var a: float = minf(1.0, left * 2.0)
				draw_rect(Rect2(at, Vector2(s, s)), Color(p.color, a))
				if p.size > 1:
					draw_rect(Rect2(at + Vector2(1.0, s), Vector2(maxf(1.0, s - 1.0), s)), Color(p.color, a * 0.45))
					draw_rect(Rect2(at + Vector2(1.0 + roundf(sin(p.life * 8.0)), s * 2.0), Vector2(1.0, s)), Color(p.color, a * 0.25))
			_:
				if p.height > 1.0:
					draw_rect(Rect2(p.pos.round(), Vector2(s, 1.0)), Color(0.0, 0.0, 0.0, 0.25))
				var grounded_glob: bool = p.kind == Kind.GLOB and p.height <= 0.0
				var dims := Vector2(s + 2.0, maxf(1.0, s - 2.0)) if grounded_glob else Vector2(s, s)
				if p.kind == Kind.CHUNK and p.climb != 0.0 and sin(p.phase + p.life * 20.0) > 0.0:
					dims.y = maxf(1.0, s - 1.0)
				var body := Color(p.color, minf(1.0, left * 4.0))
				draw_rect(Rect2(at, dims), body)
				if p.size >= 3 and not grounded_glob:
					draw_rect(Rect2(at, Vector2(1.0, 1.0)), Color(p.color.lightened(0.5), body.a))

	for r: Ring in _rings:
		var t: float = r.age / r.total
		var rad: float = r.radius * (1.0 - pow(1.0 - t, 3.0))
		var col := Color(r.color, 1.0 - t * t)
		var th: float = maxf(1.0, roundf(float(r.thick) * (1.0 - t * 0.6)))
		var n: int = clampi(int(rad * 3.6), 12, 260)
		for i: int in range(n):
			var a: float = TAU * float(i) / float(n)
			draw_rect(Rect2((r.pos + Vector2(cos(a) * rad, sin(a) * rad * 0.72)).round(), Vector2(th, th)), col)

	for f: Flash in _flashes:
		var t: float = clampf(f.age / maxf(0.01, f.total), 0.0, 1.0)
		var fade: float = 1.0 - t * t
		var at: Vector2 = f.pos.round()
		var arm: float = maxf(2.0, roundf(f.radius * (1.0 - t * 0.65)))
		var core: float = maxf(2.0, roundf(arm * 0.45))
		if f.pillar > 0.0:
			var pw: float = maxf(2.0, roundf((10.0 if f.pillar > 100.0 else 6.0) * (1.0 - t * 0.8)))
			var ph: float = roundf(f.pillar * minf(1.0, t * 4.5))
			# Base ensanchada en dos peldaños + columna que se afina arriba
			draw_rect(Rect2(at.x - pw - 4.0, at.y - 6.0, (pw + 4.0) * 2.0, 6.0), Color(f.color.r, f.color.g, f.color.b, 0.55 * fade))
			draw_rect(Rect2(at.x - pw - 2.0, at.y - 14.0, (pw + 2.0) * 2.0, 8.0), Color(f.color.r, f.color.g, f.color.b, 0.48 * fade))
			draw_rect(Rect2(at.x - pw, at.y - ph, pw * 2.0, ph), Color(f.color.r, f.color.g, f.color.b, 0.45 * fade))
			draw_rect(Rect2(at.x - maxf(1.0, pw * 0.5), at.y - ph, maxf(2.0, pw), ph), Color(1.0, 1.0, 1.0, 0.86 * fade))
			draw_rect(Rect2(at.x - maxf(1.0, pw * 0.3), at.y - ph - 12.0, maxf(2.0, pw * 0.6), 12.0), Color(1.0, 1.0, 1.0, 0.40 * fade))
		draw_rect(Rect2(at - Vector2(arm, 1.0), Vector2(arm * 2.0, 2.0)), Color(f.color.r, f.color.g, f.color.b, fade))
		draw_rect(Rect2(at - Vector2(1.0, arm), Vector2(2.0, arm * 2.0)), Color(f.color.r, f.color.g, f.color.b, fade))
		draw_rect(Rect2(at - Vector2(core, core * 0.5).round(), Vector2(core * 2.0, maxf(2.0, core))), Color(1.0, 1.0, 1.0, fade))
		draw_rect(Rect2(at - Vector2(core * 0.5, core).round(), Vector2(maxf(2.0, core), core * 2.0)), Color(1.0, 1.0, 1.0, fade))
