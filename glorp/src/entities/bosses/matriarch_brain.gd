class_name MatriarchBrain
extends BossBrain
## Matriarca Fúngica: espiral de esporas, pústulas y embestida.

const LUNGE_SPEED: float = 205.0
const LUNGE_TIME: float = 0.42


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"spiral":
			for i: int in range(12 if boss._phase2 else 8):
				boss.queue_proj(float(i) * 0.055, dir.rotated(TAU / 8.0 * float(i)), 108.0 if boss._phase2 else 94.0, 11.0 + level() * 2.1, GameEnums.DamageType.DARK_MAGIC, "proj_spore")
		"pustules":
			_pustules(player_pos)
		"lunge":
			boss.start_lunge(dir, LUNGE_SPEED, LUNGE_TIME, 14.0 + level() * 2.5, GameEnums.DamageType.PHYSICAL)
			boss.burst(boss.global_position + Vector2(0.0, -8.0), Color("#FF7AE0"), 26.0)
			# Lo que deja atrás revienta cuando ya ha pasado
			_pustules(boss.global_position)


func _pustules(center: Vector2) -> void:
	for i: int in range(3):
		var offset: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(28.0, 54.0)
		boss._add_hazard(center + offset, 30.0, 0.92, 20.0 + level() * 2.2, GameEnums.DamageType.DARK_MAGIC, Color("#7CFF9E"))


func on_phase_two() -> void:
	boss.summon("spore_crawler", Vector2(-34.0, -18.0))
	boss.summon("spore_crawler", Vector2(34.0, 18.0))
