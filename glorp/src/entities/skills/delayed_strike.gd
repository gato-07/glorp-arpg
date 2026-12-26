class_name DelayedStrike
extends SkillEntity
## Impacto retardado en área (Juicio del Cénit, Meteoro del Astrolabio).

const AFTERGLOW: float = 0.35

var kind: String = "judgment"
var delay: float = 0.4
var radius: float = 36.0
var damage: float = 30.0
var damage_type: int = GameEnums.DamageType.WHITE_MAGIC
var color: Color = Color("#FFF3A8")
var knockback: float = 0.0
var freeze_time: float = 0.0
var dot_id: String = ""
var dot_dps: float = 0.0
var dot_time: float = 0.0
var impact_sfx: String = ""

var _landed: bool = false


func _start() -> void:
	life = delay + AFTERGLOW


func _step(_delta: float) -> void:
	if _landed or elapsed < delay:
		return
	_landed = true
	for enemy: Node2D in enemies_around(global_position, radius):
		var status: StatusEffects = enemy.get("status") as StatusEffects
		if freeze_time > 0.0:
			status.apply_freeze(freeze_time)
		if dot_id != "":
			status.apply_dot(dot_id, dot_dps, dot_time, damage_type)
		if knockback > 0.0 and enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", (enemy.global_position - global_position).normalized() * knockback)
		var stats: ComputedStats = GameState.computed_stats
		var crit: bool = randf() < stats.crit_chance
		enemy.call("take_damage", damage * (stats.crit_multiplier if crit else 1.0), damage_type, crit)
	burst(global_position, color, radius)
	burst(global_position, Color.WHITE, radius * 0.6)
	shake(5.0 if kind == "meteor" else 3.0)
	SoundManager.play_sfx(impact_sfx, 0.05, -4.0)


func _draw() -> void:
	var t: float = clampf(elapsed / delay, 0.0, 1.0)
	var after: float = clampf((elapsed - delay) / AFTERGLOW, 0.0, 1.0)
	if not _landed:
		draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.10 + 0.12 * t))
		draw_circle(Vector2.ZERO, radius * t, Color(color.r, color.g, color.b, 0.16))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.9), 1.6)
		for i: int in range(4):
			var d: Vector2 = Vector2.from_angle(TAU * float(i) / 4.0 + elapsed * 2.0)
			draw_line(d * radius * 0.55, d * radius * 0.9, color, 1.2)
	else:
		draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.45 * (1.0 - after)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if kind == "judgment":
		var w: float = lerpf(1.0, 4.0, t) if not _landed else lerpf(20.0, 2.0, after)
		var a: float = 0.45 * t if not _landed else 1.0 - after
		draw_rect(Rect2(-w, -260.0, w * 2.0, 260.0), Color(color.r, color.g, color.b, a * 0.55))
		draw_rect(Rect2(-w * 0.45, -260.0, w * 0.9, 260.0), Color(1.0, 1.0, 0.94, a))
	elif not _landed:
		var pos: Vector2 = Vector2(90.0, -210.0) * (1.0 - t * t)
		for i: int in range(6):
			var tr: Vector2 = pos + Vector2(9.0, -21.0) * float(i) * 0.55
			draw_circle(tr, 9.0 - float(i) * 1.2, Color(1.0, 0.75 - float(i) * 0.09, 0.25, 0.65 - float(i) * 0.09))
		draw_circle(pos, 9.0, Color("#3A2430"))
		draw_circle(pos + Vector2(-2.0, 2.0), 6.5, Color("#8A4A34"))
		draw_arc(pos, 11.0, elapsed * 6.0, elapsed * 6.0 + 4.2, 14, Color("#74C7FF"), 1.4)
	else:
		for i: int in range(10):
			var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 10.0 + 0.3)
			var p: Vector2 = Vector2(dir.x, dir.y) * radius * (0.3 + after) + Vector2(0.0, -26.0 * sin(after * PI))
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(1.0, 0.65, 0.25, 1.0 - after))
