class_name ColossusBrain
extends BossBrain
## Coloso de Escoria: magma en abanico, salto aplastante y cruz fundida.

const LEAP_TIME: float = 0.95
const LEAP_RADIUS: float = 52.0


func cast(pattern: String, _dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"magma_fan":
			for volley: int in range(3):
				boss._queued_actions.append({"delay": float(volley) * 0.27, "kind": "magma_fan", "damage": 13.0 + level() * 2.4, "speed": 118.0 if boss._phase2 else 104.0})
		"leap":
			# Cae donde marca el aviso, y siempre en suelo firme
			var spot: Vector2 = boss.safe_spot(player_pos)
			boss._add_hazard(spot, LEAP_RADIUS, LEAP_TIME, 26.0 + level() * 2.8, GameEnums.DamageType.PHYSICAL, Color("#FF6B2E"), {"shake": 5.0})
			boss.start_leap(spot, LEAP_TIME, 58.0)
			boss.sfx("orc_whirlwind", -9.0)
		"cross":
			var base: float = PI * 0.25 if (boss._attack_index & 1) == 0 else 0.0
			boss.shake(2.2)
			boss.sfx("heavy_slam", -7.0)
			for arm: int in range(4):
				var d := Vector2.from_angle(base + TAU / 4.0 * float(arm))
				for k: int in range(3):
					boss.queue_proj(0.10 + float(k) * 0.09, d, 92.0 + float(k) * 26.0, 13.0 + level() * 2.4, GameEnums.DamageType.PHYSICAL, "proj_magma")
				boss._add_hazard(boss.global_position + d * 62.0, 28.0, 0.90, 20.0 + level() * 2.0, GameEnums.DamageType.PHYSICAL, Color("#FF3D1F"))


func run_action(act: Dictionary, player: Node2D) -> void:
	# Cada palada apunta de nuevo
	var aim: float = boss.aim_at(player).angle()
	for k: int in range(3):
		boss._spawn_proj(Vector2.from_angle(aim + (float(k) - 1.0) * 0.28), float(act["speed"]), float(act["damage"]), GameEnums.DamageType.PHYSICAL, "proj_magma")
	boss.sfx("fire_blast", -13.0)


func on_blast(blown: Array[Dictionary]) -> void:
	if float(blown[0]["radius"]) >= LEAP_RADIUS:
		boss.sfx("slam", -4.0)
		if boss._phase2:
			# El golpe salpica
			ring_of(6, randf() * TAU, 96.0, 12.0 + level() * 2.2, GameEnums.DamageType.PHYSICAL, "proj_magma")


func on_phase_two() -> void:
	boss.summon("coil_drone", Vector2(0.0, -34.0))
