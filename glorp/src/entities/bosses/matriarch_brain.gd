class_name MatriarchBrain
extends BossBrain
## Matriarca Fúngica: espiral de esporas, pústulas y embestida.

const LUNGE_SPEED: float = 235.0
const LUNGE_TIME: float = 0.42


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"spiral":
			boss.sfx("boss_matriarch_spiral", -7.0)
			for i: int in range(16 if boss._phase2 else 10):
				boss.queue_proj(float(i) * 0.05, dir.rotated(TAU / 8.0 * float(i)), 116.0 if boss._phase2 else 102.0, hit(1.0), GameEnums.DamageType.DARK_MAGIC, "proj_spore")
			# Remata apuntando: quedarse en el hueco de la espiral no basta
			for i: int in range(3 if boss._phase2 else 2):
				boss._queued_actions.append({"delay": 0.55 + float(i) * 0.40, "kind": "aimed_proj", "speed": 132.0, "damage": hit(1.0), "dmg_type": GameEnums.DamageType.DARK_MAGIC, "sprite": "proj_spore"})
		"pustules":
			_pustules(player_pos)
			if boss._phase2:
				boss._queued_actions.append({"delay": 0.50, "kind": "pustules"})
		"lunge":
			boss.sfx("boss_matriarch_lunge", -5.0)
			boss.start_lunge(dir, LUNGE_SPEED, LUNGE_TIME, hit(2.4), GameEnums.DamageType.PHYSICAL)
			boss.burst(boss.global_position + Vector2(0.0, -8.0), Color("#FF7AE0"), 26.0)
			# Lo que deja atrás revienta cuando ya ha pasado
			_pustules(boss.global_position)


func _pustules(center: Vector2) -> void:
	boss.sfx("boss_matriarch_pustules", -8.0)
	for i: int in range(3):
		var offset: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(28.0, 54.0)
		boss._add_hazard(center + offset, 30.0, 0.92, hit(2.3), GameEnums.DamageType.DARK_MAGIC, Color("#7CFF9E"))


func run_action(_act: Dictionary, player: Node2D) -> void:
	if player != null:
		_pustules(player.global_position)


func on_blast(_blown: Array[Dictionary]) -> void:
	boss.sfx("boss_matriarch_burst", -7.0)


func on_phase_two() -> void:
	boss.summon("spore_crawler", Vector2(-34.0, -18.0))
	boss.summon("spore_crawler", Vector2(34.0, 18.0))
