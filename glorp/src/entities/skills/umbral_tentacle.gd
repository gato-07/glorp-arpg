class_name UmbralTentacle
extends SkillEntity

const REACH: float = 68.0
const LASH_INTERVAL: float = 0.8
const LASH_TIME: float = 0.26
const SWEEP_EVERY: int = 3

var damage: float = 12.0
var mastered: bool = false

var _lash_cd: float = 0.35
var _lash_anim: float = 0.0
var _lash_target: Vector2 = Vector2.ZERO
var _lashes: int = 0
var _sweeping: bool = false


func _start() -> void:
	add_to_group("umbral_tentacles")
	UnderPaint.attach(self)


func _ghost_step(delta: float) -> void:
	_lash_anim = maxf(0.0, _lash_anim - delta)
	_lash_cd -= delta


func _step(delta: float) -> void:
	_lash_anim = maxf(0.0, _lash_anim - delta)
	_lash_cd -= delta
	if _lash_cd > 0.0:
		return
	var target: Node2D = SkillContext.nearest_enemy(get_tree(), global_position, REACH)
	if target == null:
		_lash_cd = 0.1
		return
	_lash_cd = LASH_INTERVAL
	_lash_anim = LASH_TIME
	_lash_target = target.global_position + Vector2(0.0, -6.0) - global_position
	_lashes += 1
	# Maestría: el tercer azote barre en redondo.
	_sweeping = mastered and _lashes % SWEEP_EVERY == 0
	var struck: Array[Node2D] = [target]
	if _sweeping:
		Scenery.area(global_position, REACH)
		struck = enemies_around(global_position, REACH)
		shake(2.0)
	for enemy: Node2D in struck:
		(enemy.get("status") as StatusEffects).apply_slow(0.30, 1.2)
		VfxArcane.play(self, "lance_hit", enemy.global_position + Vector2(0.0, -6.0), {"dir": (enemy.global_position - global_position).normalized(), "mastered": mastered})
		strike(enemy, damage, GameEnums.DamageType.DARK_MAGIC)
	SoundManager.play_sfx("sk_tentacle_sweep" if _sweeping else "sk_tentacle_lash", 0.12, -7.0 if _sweeping else -8.0)


func _finish() -> void:
	VfxArcane.play(self, "rift", global_position, {"radius": 11.0, "mastered": mastered})


func draw_under(ci: CanvasItem) -> void:
	var a: float = clampf(minf(elapsed * 4.0, (life - elapsed) * 3.0), 0.0, 1.0)
	for i: int in range(7):
		var d := Vector2.from_angle(TAU * float(i) / 7.0 + 0.5)
		d.y *= ArcaneInk.SQ
		ArcaneInk.crack(ci, d * 9.0, d * (17.0 + 8.0 * ArcaneInk.rnd(i, 3)) * a, Color(VfxArcane.VOID[2] as Color, 0.9 * a), 3.0, i, 2)
	ArcaneInk.disc(ci, Vector2.ZERO, 14.0 * a, VfxArcane.INK, true)
	ArcaneInk.ring(ci, Vector2.ZERO, 14.0 * a, VfxArcane.VOID[1] as Color, 2, 7, int(elapsed * 6.0))
	ArcaneInk.ring(ci, Vector2.ZERO, REACH, Color(VfxArcane.VOID[1] as Color, 0.32 * a), 1, 30, int(elapsed * 4.0))
	if _sweeping and _lash_anim > 0.0:
		var k: float = 1.0 - _lash_anim / LASH_TIME
		ArcaneInk.arc(ci, Vector2.ZERO, REACH * 0.92, TAU * maxf(0.0, k - 0.5), TAU * k, VfxArcane.BLOOD[1] as Color, 4)
		ArcaneInk.arc(ci, Vector2.ZERO, REACH * 0.78, TAU * maxf(0.0, k - 0.35), TAU * k, VfxArcane.VOID[1] as Color, 3)


func _draw() -> void:
	var step: float = floorf(elapsed * 20.0) / 20.0
	var grow: float = clampf(minf(step * 4.0, (life - step) * 3.0), 0.0, 1.0)
	var k: float = 1.0 - _lash_anim / LASH_TIME if _lash_anim > 0.0 else 0.0
	var lash: float = sin(k * PI)
	var tip := Vector2(sin(step * 2.6) * 10.0, -34.0)
	var goal: Vector2 = _lash_target
	if _sweeping and _lash_anim > 0.0:
		goal = Vector2(cos(TAU * k), sin(TAU * k) * ArcaneInk.SQ) * REACH * 0.9
	elif _lash_cd < 0.16 and _lashes > 0:
		# Se encoge un instante antes de azotar
		tip += Vector2(-signf(_lash_target.x) * 8.0, 7.0)
	tip = tip.lerp(goal, lash) * grow
	var mid := Vector2(sin(step * 2.6 + 1.4) * -9.0, -20.0) * grow
	var pts: Array[Vector2] = []
	for i: int in range(17):
		var t: float = float(i) / 16.0
		pts.append(Vector2.ZERO.lerp(mid, t).lerp(mid.lerp(tip, t), t))
	for i: int in range(17):
		ArcaneInk.dot(self, pts[i], 12.0 - float(i) * 0.5, VfxArcane.INK)
	for i: int in range(17):
		var w: float = 9.0 - float(i) * 0.45
		ArcaneInk.dot(self, pts[i], w, (VfxArcane.VOID[3] as Color).lerp(VfxArcane.VOID[2] as Color, float(i) / 16.0))
		ArcaneInk.dot(self, pts[i] + Vector2(-1.0, -1.0), maxf(2.0, w - 4.0), (VfxArcane.VOID[2] as Color).lerp(VfxArcane.VOID[1] as Color, float(i) / 16.0))
	# Ventosas y garfio
	for i: int in range(3, 15, 3):
		ArcaneInk.dot(self, pts[i] + Vector2(2.0, 1.0), 3.0, VfxArcane.BLOOD[1] as Color)
		ArcaneInk.dot(self, pts[i] + Vector2(2.0, 1.0), 1.0, VfxArcane.BLOOD[0] as Color)
	var dir: Vector2 = (pts[16] - pts[14]).normalized()
	ArcaneInk.stamp(self, "spike", pts[16] + dir * 3.0, dir.angle() + PI * 0.5)
	if mastered:
		for i: int in range(5, 15, 3):
			var side: Vector2 = (pts[i + 1] - pts[i]).orthogonal().normalized() * 6.0
			ArcaneInk.stamp(self, "spike", pts[i] - side, (-side).angle() + PI * 0.5)
		# Tres muescas: cuántos azotes faltan para el barrido
		for i: int in range(SWEEP_EVERY):
			ArcaneInk.dot(self, Vector2(-6.0 + 6.0 * float(i), 11.0), 3.0, (VfxArcane.BLOOD[1] if i < _lashes % SWEEP_EVERY else VfxArcane.VOID[3]) as Color)
