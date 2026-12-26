class_name SeraphBrain
extends BossBrain
## Serafín Criogénico: prismas dirigidos, estrella de hielo y teletransporte astral.


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"prism":
			for i: int in range(5):
				boss._queued_actions.append({
					"delay": float(i) * 0.12, "kind": "aimed_proj", "speed": 158.0 if boss._phase2 else 142.0,
					"damage": 12.0 + level() * 2.4, "dmg_type": GameEnums.DamageType.WHITE_MAGIC, "sprite": "proj_ice",
				})
		"star":
			for wave: int in range(2):
				ring_of(6, dir.angle() + PI / 6.0 * float(wave), 122.0 if boss._phase2 else 108.0, 12.0 + level() * 2.2, GameEnums.DamageType.WHITE_MAGIC, "proj_ice", float(wave) * 0.28)
		"blink":
			_blink(player_pos)


func _blink(player_pos: Vector2) -> void:
	boss.leave_ghost(Color("#7CE8FF"), 0.45)
	boss.burst(boss.global_position + Vector2(0.0, -10.0), Color("#7CE8FF"), 30.0)
	# Reaparece a media distancia, siempre en suelo pisable de su sala
	var a: float = randf() * TAU
	var best: Vector2 = boss.global_position
	for i: int in range(12):
		var cand: Vector2 = boss.safe_spot(player_pos + Vector2.from_angle(a + TAU * float(i) / 12.0) * randf_range(88.0, 128.0))
		if cand.distance_to(player_pos) >= 60.0 or i == 11:
			best = cand
			break
	boss.global_position = best
	boss.burst(best + Vector2(0.0, -10.0), Color("#C9F2FF"), 30.0)
	boss.sfx("frost", -8.0)
	for i: int in range(3):
		var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(TAU / 3.0 * float(i) + randf_range(-0.3, 0.3)) * 42.0
		boss._add_hazard(player_pos + off, 28.0, 0.92, 22.0 + level() * 2.5, GameEnums.DamageType.WHITE_MAGIC, Color("#7CE8FF"))


func on_blast(_blown: Array[Dictionary]) -> void:
	boss.sfx("frost", -8.0)
