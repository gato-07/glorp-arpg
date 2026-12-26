class_name ArchonBrain
extends BossBrain
## Arconte Crono-Viscoso: abanico de Vacío, anillos eléctricos y pulso.


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"void_fan":
			var count: int = 9 if boss._phase2 else 7
			var spread: float = 0.20 if boss._phase2 else 0.22
			for i: int in range(count):
				boss._spawn_proj(dir.rotated((float(i) - float(count - 1) * 0.5) * spread), 122.0 if boss._phase2 else 108.0, 14.0 + level() * 2.6, GameEnums.DamageType.DARK_MAGIC, "proj_void")
			boss.sfx("void_summon", -10.0)
		"rings":
			for i: int in range(4 if boss._phase2 else 3):
				var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(34.0, 58.0)
				boss._add_hazard(player_pos + off, 32.0 if boss._phase2 else 28.0, 0.90, 22.0 + level() * 2.6, GameEnums.DamageType.BIZARRE_TECH, Color("#42F5E6"))
		"pulse":
			for i: int in range(12):
				var tech: bool = (i & 1) == 0
				boss._spawn_proj(Vector2.from_angle(TAU / 12.0 * float(i)), 106.0, 13.0 + level() * 2.4, GameEnums.DamageType.BIZARRE_TECH if tech else GameEnums.DamageType.DARK_MAGIC, "proj_tech" if tech else "proj_void")
			boss.wave(Color("#B46BFF"), 46.0)
			boss.shake(3.6)
			boss.sfx("void_summon", -6.0)


func on_blast(_blown: Array[Dictionary]) -> void:
	boss.sfx("tesla_zap", -8.0)


func on_phase_two() -> void:
	boss.summon("coil_drone", Vector2(-36.0, -20.0))
	boss.summon("coil_drone", Vector2(36.0, 20.0))
