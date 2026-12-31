class_name ArchonBrain
extends BossBrain
## Arconte Crono-Viscoso: abanico de Vacío, anillos eléctricos y pulso.


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"void_fan":
			# Dos abanicos: el segundo apunta otra vez y cierra los huecos del primero
			_fan(dir, 9 if boss._phase2 else 7)
			boss._queued_actions.append({"delay": 0.50, "kind": "fan", "count": 8 if boss._phase2 else 6})
		"rings":
			_rings(player_pos, 4 if boss._phase2 else 3)
			# Y otro donde estés medio segundo después: hay que seguir en marcha
			boss._queued_actions.append({"delay": 0.55, "kind": "rings", "count": 2 if boss._phase2 else 1})
		"pulse":
			# Coronas alternas; en fase 2 el suelo a sus pies también estalla
			for wave: int in range(3 if boss._phase2 else 2):
				for i: int in range(12):
					var tech: bool = (i & 1) == 0
					boss.queue_proj(0.36 * float(wave), Vector2.from_angle(TAU / 12.0 * (float(i) + 0.5 * float(wave)) + dir.angle()), 112.0, hit(1.0), GameEnums.DamageType.BIZARRE_TECH if tech else GameEnums.DamageType.DARK_MAGIC, "proj_tech" if tech else "proj_void")
			if boss._phase2:
				boss._add_hazard(boss.global_position, 50.0, 0.85, hit(2.75), GameEnums.DamageType.DARK_MAGIC, Color("#B46BFF"), {"shake": 3.4})
			boss.wave(Color("#B46BFF"), 46.0)
			boss.shake(3.6)
			boss.sfx("boss_archon_pulse", -6.0)


func _fan(dir: Vector2, count: int) -> void:
	for i: int in range(count):
		boss._spawn_proj(dir.rotated((float(i) - float(count - 1) * 0.5) * 0.21), 124.0 if boss._phase2 else 112.0, hit(1.1), GameEnums.DamageType.DARK_MAGIC, "proj_void")
	boss.sfx("boss_archon_void", -8.0)


func _rings(at: Vector2, count: int) -> void:
	boss.sfx("boss_archon_rings", -9.0)
	for i: int in range(count):
		var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(38.0, 60.0)
		boss._add_hazard(at + off, 32.0 if boss._phase2 else 28.0, 0.90, hit(2.4), GameEnums.DamageType.BIZARRE_TECH, Color("#42F5E6"))


func run_action(act: Dictionary, player: Node2D) -> void:
	if player == null:
		return
	if str(act["kind"]) == "fan":
		_fan(boss.aim_at(player), int(act["count"]))
	else:
		_rings(player.global_position, int(act["count"]))


func on_blast(_blown: Array[Dictionary]) -> void:
	boss.sfx("boss_archon_zap", -8.0)


func on_phase_two() -> void:
	boss.summon("coil_drone", Vector2(-36.0, -20.0))
	boss.summon("coil_drone", Vector2(36.0, 20.0))
