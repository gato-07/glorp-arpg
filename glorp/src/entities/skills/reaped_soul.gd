class_name ReapedSoul
extends SkillEntity
## Maestría de Cosecha Abisal: el alma de un caído persigue a otro enemigo y lo muerde.

const SPEED: float = 165.0
const SEEK: float = 150.0

var damage: float = 12.0

var _vel: Vector2 = Vector2(0.0, -60.0)


func _start() -> void:
	life = 2.5


func _step(delta: float) -> void:
	var target: Node2D = SkillContext.nearest_enemy(get_tree(), global_position, SEEK)
	if elapsed < 0.25:
		_vel = Vector2(0.0, -46.0)
	elif target != null:
		var goal: Vector2 = target.global_position + Vector2(0.0, -7.0) - global_position
		if goal.length() < 9.0:
			strike(target, damage, GameEnums.DamageType.DARK_MAGIC)
			VfxArcane.play(self, "lance_hit", global_position, {"dir": _vel.normalized()})
			queue_free()
			return
		_vel = _vel.move_toward(goal.normalized() * SPEED, delta * 900.0)
	else:
		_vel = _vel.move_toward(Vector2(0.0, -20.0), delta * 200.0)
	global_position += _vel * delta


func _finish() -> void:
	VfxArcane.play(self, "fizzle", global_position, {"colors": VfxArcane.VOID})


func _draw() -> void:
	var back: Vector2 = -_vel.normalized()
	for i: int in range(1, 5):
		ArcaneInk.dot(self, back * float(i) * 4.0 + back.orthogonal() * sin(elapsed * 18.0 + float(i)) * 2.0, 5.0 - float(i), Color(VfxArcane.VOID[mini(3, i)] as Color, 0.85))
	ArcaneInk.stamp(self, "soul", Vector2.ZERO)
