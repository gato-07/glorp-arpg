class_name SeraphBrain
extends BossBrain
## Serafín Criogénico: prismas dirigidos, estrella de hielo y teletransporte astral.


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"prism":
			boss.sfx("boss_seraph_prism", -7.0)
			_volley(7 if boss._phase2 else 5, 0.0)
		"star":
			boss.sfx("boss_seraph_star", -7.0)
			# Mientras la estrella se abre, una losa de hielo te saca del sitio
			boss._add_hazard(player_pos, 32.0, 0.95, hit(2.4), GameEnums.DamageType.WHITE_MAGIC, Color("#7CE8FF"))
			for wave: int in range(3 if boss._phase2 else 2):
				ring_of(8, dir.angle() + PI / 8.0 * float(wave), 126.0 if boss._phase2 else 112.0, hit(1.0), GameEnums.DamageType.WHITE_MAGIC, "proj_ice", float(wave) * 0.28)
		"blink":
			_blink(player_pos)
			_volley(4 if boss._phase2 else 2, 0.60)


func _volley(count: int, wait: float) -> void:
	for i: int in range(count):
		boss._queued_actions.append({
			"delay": wait + float(i) * 0.14, "kind": "aimed_proj", "speed": 164.0 if boss._phase2 else 148.0,
			"damage": hit(1.0), "dmg_type": GameEnums.DamageType.WHITE_MAGIC, "sprite": "proj_ice",
		})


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
	boss.sfx("boss_seraph_blink", -6.0)
	for i: int in range(3):
		var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(TAU / 3.0 * float(i) + randf_range(-0.3, 0.3)) * 42.0
		boss._add_hazard(player_pos + off, 28.0, 0.92, hit(2.4), GameEnums.DamageType.WHITE_MAGIC, Color("#7CE8FF"))


func on_blast(_blown: Array[Dictionary]) -> void:
	boss.sfx("boss_seraph_shatter", -8.0)
