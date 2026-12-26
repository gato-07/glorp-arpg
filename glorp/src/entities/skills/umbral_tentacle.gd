class_name UmbralTentacle
extends SkillEntity

const REACH: float = 68.0
const LASH_INTERVAL: float = 0.8

var damage: float = 12.0

var _lash_cd: float = 0.35
var _lash_anim: float = 0.0
var _lash_target: Vector2 = Vector2.ZERO


func _start() -> void:
	add_to_group("umbral_tentacles")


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
	_lash_anim = 0.24
	_lash_target = target.global_position + Vector2(0.0, -6.0) - global_position
	(target.get("status") as StatusEffects).apply_slow(0.30, 1.2)
	strike(target, damage, GameEnums.DamageType.DARK_MAGIC)
	SoundManager.play_sfx("swing", 0.20, -11.0)


func _finish() -> void:
	burst(global_position, Color("#B46BFF"), 18.0)


func _draw() -> void:
	var grow: float = clampf(minf(elapsed * 4.0, (life - elapsed) * 3.0), 0.0, 1.0)
	flat()
	draw_circle(Vector2.ZERO, 11.0, Color(0.10, 0.03, 0.18, 0.9))
	draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 20, Color(0.71, 0.42, 1.0, 0.8), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(Vector2.ZERO, REACH, 0.0, TAU, 32, Color(0.71, 0.42, 1.0, 0.22), 1.0)
	var lash: float = sin(_lash_anim / 0.24 * PI) if _lash_anim > 0.0 else 0.0
	var idle_tip := Vector2(sin(elapsed * 2.6) * 9.0, -30.0)
	var tip: Vector2 = idle_tip.lerp(_lash_target, lash) * grow
	var mid := Vector2(sin(elapsed * 2.6 + 1.4) * -7.0, -18.0) * grow
	var pts := PackedVector2Array()
	for i: int in range(11):
		var t: float = float(i) / 10.0
		pts.append(Vector2.ZERO.lerp(mid, t).lerp(mid.lerp(tip, t), t))
	for i: int in range(10):
		draw_line(pts[i], pts[i + 1], Color("#14121d"), 9.0 - float(i) * 0.6)
	for i: int in range(10):
		draw_line(pts[i], pts[i + 1], Color("#4A2470").lerp(Color("#A05CE8"), float(i) / 10.0), 6.5 - float(i) * 0.55)
	for i: int in range(2, 9, 2):
		draw_rect(Rect2(pts[i] - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color("#FF9AD0"))
