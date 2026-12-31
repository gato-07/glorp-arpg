class_name MountainBoulder
extends SkillEntity
## Roca Madre: el peñasco se alza sobre el héroe, vuela al objetivo y rebota de enemigo en
## enemigo (si no queda otro, sobre el mismo). Con maestría revienta en el último golpe.

const LIFT: float = 0.42
const FLY: float = 0.36
const HOP: float = 0.32
const CARRY: float = 32.0
const HOP_RANGE: float = 120.0
const HOP_RADIUS: float = 30.0
const HOP_SHARE: float = 0.45
const BREAK_RADIUS: float = 60.0
const BREAK_SHARE: float = 0.80
const SIZE: int = 32

static var _frames: Array[Texture2D] = []

var damage: float = 60.0
var radius: float = 50.0
var bounces: int = 3
var target: Vector2 = Vector2.ZERO
var mastered: bool = false

var _height: float = 0.0
var _spin: float = 0.0
var _phase: float = 0.0
var _flying: bool = false
var _first: bool = true
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _seen: Dictionary = {}


func _start() -> void:
	life = 6.0


func _step(delta: float) -> void:
	_phase += delta
	if not _flying:
		var player: Player = player_node()
		if player == null:
			queue_free()
			return
		global_position = player.global_position + Vector2(0.0, 1.0)
		_height = roundf(CARRY * smoothstep(0.1, 0.8, _phase / LIFT))
		if _phase >= LIFT:
			_flying = true
			SoundManager.play_sfx("sk_boulder_throw", 0.05, -5.0)
			_launch(target)
		return
	var time: float = FLY if _first else HOP
	var k: float = minf(1.0, _phase / time)
	global_position = _from.lerp(_to, k)
	_height = lerpf(CARRY, 0.0, k) + sin(k * PI) * 26.0 if _first else sin(k * PI) * 34.0
	_spin += delta * 13.0 * (1.0 if _to.x >= _from.x else -1.0)
	if k >= 1.0:
		_impact()


func _launch(to: Vector2) -> void:
	_phase = 0.0
	_from = global_position
	_to = to


func _impact() -> void:
	var r: float = radius if _first else HOP_RADIUS
	Scenery.area(global_position, r)
	for enemy: Node2D in enemies_around(global_position, r):
		_seen[enemy.get_instance_id()] = true
		if enemy.has_method("apply_knockback"): # a un jefe no se le empuja
			enemy.call("apply_knockback", (enemy.global_position - global_position).normalized() * (170.0 if _first else 90.0))
		strike_direct(enemy, damage * (1.0 if _first else HOP_SHARE), GameEnums.DamageType.PHYSICAL)
	VfxForge.play("crater", global_position, {"ramp": "ember", "radius": r, "amount": 9 if _first else 6, "life": 1.3, "ground": true, "gold": mastered})
	VfxForge.play("rocks", global_position, {"radius": r, "amount": 9 if _first else 4, "life": 0.7, "gold": mastered})
	VfxForge.play("dust", global_position, {"ramp": "dust", "radius": r, "amount": 12 if _first else 7, "life": 0.45, "ground": true})
	SoundManager.play_sfx("sk_boulder_hit" if _first else "sk_boulder_hop", 0.06, -2.5 if _first else -6.0)
	shake(6.5 if _first else 3.0)
	if _first:
		LightField.flash(self, global_position, 130.0, Color("#ffb347"), 0.35)
	_first = false
	var next: Node2D = _next_prey()
	if bounces <= 0 or next == null:
		_shatter()
		return
	bounces -= 1
	_launch(next.global_position)


## El más cercano sin golpear por un rebote; si ya no quedan, el más cercano a secas.
func _next_prey() -> Node2D:
	var best: Node2D = null
	var best_score: float = INF
	for enemy: Node2D in enemies_around(global_position, HOP_RANGE):
		var score: float = enemy.global_position.distance_to(global_position) + (1000.0 if _seen.has(enemy.get_instance_id()) else 0.0)
		if score < best_score:
			best_score = score
			best = enemy
	return best


func _shatter() -> void:
	VfxForge.play("rocks", global_position, {"radius": BREAK_RADIUS, "amount": 14, "life": 0.9, "gold": mastered})
	VfxForge.play("smoke", global_position + Vector2(0.0, -8.0), {"ramp": "dust", "radius": 26.0, "amount": 9, "life": 0.5})
	if mastered:
		Scenery.area(global_position, BREAK_RADIUS)
		for enemy: Node2D in enemies_around(global_position, BREAK_RADIUS):
			(enemy.get("status") as StatusEffects).apply_freeze(0.8)
			strike(enemy, damage * BREAK_SHARE, GameEnums.DamageType.PHYSICAL)
		VfxForge.play("shock", global_position, {"ramp": "ember", "radius": BREAK_RADIUS, "life": 0.36, "ground": true, "gold": true})
		SoundManager.play_sfx("sk_boulder_break", 0.05, -5.0)
		shake(4.5)
	queue_free()


func _ghost_step(delta: float) -> void:
	_spin += delta * (13.0 if _height > CARRY + 1.0 or _height < CARRY - 6.0 else 0.0)


func _draw() -> void:
	VfxForge.shadow(self, Vector2.ZERO, roundf(15.0 - minf(6.0, _height * 0.08)), 0.42)
	var tex: Texture2D = frame_texture(posmod(int(roundf(_spin / TAU * 8.0)), 8))
	draw_texture(tex, Vector2(-float(SIZE) * 0.5, -float(SIZE) - roundf(_height) + 3.0))
	if mastered and int(elapsed * 12.0) % 2 == 0:
		VfxForge.px(self, Vector2(-9.0 + float(int(elapsed * 30.0) % 18), -_height - 8.0), 2.0, 2.0, Color("#ff9f43"))


## Peñasco con aristas y vetas de brasa, en 8 giros. La luz no gira con él.
static func frame_texture(i: int) -> Texture2D:
	if _frames.is_empty():
		for f: int in range(8):
			_frames.append(_paint(TAU * float(f) / 8.0))
	return _frames[i]


static func _paint(turn: float) -> Texture2D:
	var img: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var mid := Vector2(SIZE, SIZE) * 0.5
	var tones: Array[Color] = [Color("#3b2a22"), Color("#5e4433"), Color("#7d5a40"), Color("#a67a54"), Color("#cfa878")]
	# Caras planas: cada píxel es de la arista más cercana y toma su luz entera
	var facets: Array[Vector2] = []
	for k: int in range(11):
		facets.append(Vector2.from_angle(float(k) * 2.399 + turn) * 13.0 * sqrt((float(k) + 0.4) / 11.0))
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var v: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - mid
			var a: float = v.angle() - turn
			var edge: float = 13.4 + sin(a * 3.0) * 1.0 + sin(a * 5.0 + 1.3) * 0.9
			var d: float = v.length()
			if d > edge:
				continue
			if d > edge - 1.4:
				img.set_pixel(x, y, VfxForge.INK)
				continue
			var near: int = 0
			var d1: float = INF
			var d2: float = INF
			for k: int in range(facets.size()):
				var dk: float = facets[k].distance_to(v)
				if dk < d1:
					d2 = d1
					d1 = dk
					near = k
				elif dk < d2:
					d2 = dk
			var c: Vector2 = facets[near] / 13.0
			var light: float = 0.52 - c.x * 0.35 - c.y * 0.60
			var col: Color = tones[clampi(int(light * 5.0), 0, 4)]
			if d2 - d1 < 0.9:
				col = Color("#ff8a34") if near % 4 == 0 and d < 9.0 else tones[0]
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
