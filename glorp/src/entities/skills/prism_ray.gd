class_name PrismRay
extends SkillEntity
## Rayo Prismático: haz continuo que gira hacia el cursor a velocidad limitada y quema más
## cuanto más insiste en el mismo enemigo. Con maestría se parte en dos al tocar al primero.

const TICK: float = 0.15
const TURN: float = 2.7
const WIDTH: float = 9.0
const RAMP: float = 0.05
const RAMP_MAX: float = 0.60
const SPLIT_ANGLE: float = 0.62
const SPLIT_LENGTH: float = 84.0
const SPLIT_SHARE: float = 0.40
const LIFT := Vector2(0.0, -8.0)

var damage: float = 10.0
var reach: float = 190.0
var mastered: bool = false

var _angle: float = 0.0
var _length: float = 0.0
## Distancia al primer enemigo tocado; 0 = ninguno.
var _split: float = 0.0
var _shown: float = 0.0
var _next: float = 0.18
var _heat: Dictionary = {}


func _start() -> void:
	_shown = _angle
	_track_hero(0.0)


## Alumbra todo el haz.
func light_shape() -> Array:
	return [Vector2.ZERO, Vector2.from_angle(_shown) * _length * clampf(elapsed / 0.18, 0.0, 1.0), clampf((life - elapsed) / 0.20, 0.0, 1.0)]


func _track_hero(delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		return
	global_position = player.global_position
	var goal: Vector2 = player.get_aim_point() - global_position - LIFT
	if goal.length_squared() > 16.0:
		_angle = rotate_toward(_angle, goal.angle(), TURN * delta)
	_shown = _angle
	_length = player.last_walkable_between(global_position, global_position + Vector2.from_angle(_angle) * reach).distance_to(global_position)


func _step(delta: float) -> void:
	_track_hero(delta)
	if elapsed < _next:
		return
	_next += TICK
	var struck: Dictionary = _burn(global_position, _angle, _length, 1.0, {})
	_split = 0.0
	for id: int in struck:
		var d: float = float(struck[id])
		if _split <= 0.0 or d < _split:
			_split = d
	if mastered and _split > 0.0:
		var from: Vector2 = global_position + Vector2.from_angle(_angle) * _split
		for s: float in [-1.0, 1.0]:
			_burn(from, _angle + SPLIT_ANGLE * s, SPLIT_LENGTH, SPLIT_SHARE, struck)
	if int(elapsed / TICK) % 3 == 0:
		SoundManager.play_sfx("sk_prism_tick", 0.02, -6.0)
		shake(1.2)


## Quema lo que toca el tramo. Devuelve {id: distancia}. `skip`: los que ya ardieron en este pulso.
func _burn(from: Vector2, angle: float, length: float, share: float, skip: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var to: Vector2 = from + Vector2.from_angle(angle) * length
	Scenery.line(from, to, WIDTH)
	for enemy: Node2D in enemies_around((from + to) * 0.5, length * 0.5 + WIDTH):
		var id: int = enemy.get_instance_id()
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if skip.has(id) or c.distance_to(enemy.global_position) > WIDTH + (SkillContext.BOSS_PAD if enemy.is_in_group("boss") else SkillContext.PAD):
			continue
		out[id] = maxf(1.0, c.distance_to(from))
		var heat: float = float(_heat.get(id, 0.0))
		_heat[id] = minf(RAMP_MAX, heat + RAMP)
		if randf() < 0.5:
			VfxArcane.play(self, "bolt_hit", enemy.global_position + LIFT, {"life": 0.2, "mastered": mastered})
		strike(enemy, damage * share * (1.0 + heat), GameEnums.DamageType.WHITE_MAGIC)
	return out


func _finish() -> void:
	VfxArcane.play(self, "nova_back", global_position)


func _ghost_step(delta: float) -> void:
	_shown = lerp_angle(_shown, _angle, clampf(delta * 14.0, 0.0, 1.0)) if elapsed > 0.1 else _angle


func _draw() -> void:
	var grow: float = clampf(elapsed / 0.18, 0.0, 1.0)
	var fade: float = clampf((life - elapsed) / 0.20, 0.0, 1.0)
	var dir := Vector2.from_angle(_shown)
	var hand: Vector2 = LIFT + dir * 11.0
	var long: float = _length * grow
	var cut: float = _split if mastered and _split > 0.0 else 0.0
	_beam(hand, dir, maxf(4.0, long - 11.0), 5.0 * fade * (0.5 + 0.5 * grow), 1.0)
	if cut > 0.0:
		var node: Vector2 = LIFT + dir * cut
		for s: float in [-1.0, 1.0]:
			_beam(node, dir.rotated(SPLIT_ANGLE * s), SPLIT_LENGTH, 2.0 * fade, 0.85)
		_prism(node, 5.0)
	_prism(hand, 7.0 * maxf(0.4, grow))
	# Remate: chispas de colores donde muere el rayo
	var tip: Vector2 = LIFT + dir * long
	ArcaneInk.debris(self, tip, 10, 13.0, 12.0, VfxArcane.GLASS, 2.0, fposmod(elapsed * 4.0, 1.0), int(elapsed * 4.0))
	ArcaneInk.dot(self, tip, 7.0 if int(elapsed * 20.0) % 2 == 0 else 5.0, Color.WHITE)


## Haz de franjas de color alrededor de un alma blanca; las franjas serpentean al avanzar.
func _beam(from: Vector2, dir: Vector2, length: float, half: float, alpha: float) -> void:
	if half < 0.5:
		return
	var side: Vector2 = dir.orthogonal()
	var frame: int = int(elapsed * 24.0)
	ArcaneInk.line(self, from + side * (half + 1.0), from + side * (half + 1.0) + dir * length, Color(VfxArcane.ASTRAL[3] as Color, 0.45 * alpha), 2)
	ArcaneInk.line(self, from - side * (half + 1.0), from - side * (half + 1.0) + dir * length, Color(VfxArcane.ASTRAL[3] as Color, 0.45 * alpha), 2)
	for k: int in range(4):
		var pts := PackedVector2Array()
		var n: int = maxi(2, int(length / 12.0))
		for i: int in range(n + 1):
			var wave: float = sin(float(i) * 0.9 - float(frame) * 0.8 + float(k) * TAU / 4.0)
			pts.append(from + dir * length * float(i) / float(n) + side * wave * half * minf(1.0, float(i) * 0.5))
		ArcaneInk.path(self, pts, Color([Color("#FF63A5"), Color("#FFE27A"), Color("#48E59B"), Color("#74C7FF")][k] as Color, 0.85 * alpha), 2)
	ArcaneInk.line(self, from, from + dir * length, Color(1.0, 1.0, 1.0, alpha), 4 if half > 3.0 else 2)


## Prisma que flota ante la mano: rombo facetado con borde de tinta.
func _prism(p: Vector2, r: float) -> void:
	p = p.round()
	var n: int = int(r)
	for y: int in range(-n, n + 1):
		var half: float = float(n - absi(y))
		VfxForge.px(self, p + Vector2(-half - 1.0, float(y)), half * 2.0 + 2.0, 1.0, VfxArcane.INK)
		if half > 0.0:
			VfxForge.px(self, p + Vector2(-half, float(y)), half, 1.0, Color("#EFFFFF") if y < 0 else Color("#A6E9FF"))
			VfxForge.px(self, p + Vector2(0.0, float(y)), half, 1.0, Color("#FFD9F0") if y < 0 else Color("#74C7FF"))
	if mastered:
		VfxForge.px(self, p + Vector2(-1.0, -1.0), 2.0, 2.0, VfxArcane.GOLD)
