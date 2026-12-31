class_name ColossusBrain
extends BossBrain
## Coloso de Escoria: magma en abanico, salto aplastante y cruz fundida.

const LEAP_TIME: float = 0.95
const LEAP_RADIUS: float = 52.0

var _leaps_left: int = 0


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"magma_fan":
			for volley: int in range(3):
				boss._queued_actions.append({"delay": float(volley) * 0.27, "kind": "magma_fan", "damage": hit(1.1), "speed": 126.0 if boss._phase2 else 112.0})
		"leap":
			_leaps_left = 1 if boss._phase2 else 0
			_leap_to(player_pos)
		"cross":
			# Un brazo de la cruz siempre va hacia el jugador; en fase 2 son seis
			var arms: int = 6 if boss._phase2 else 4
			boss.shake(2.2)
			boss.sfx("boss_colossus_cross", -6.0)
			for arm: int in range(arms):
				var d: Vector2 = dir.rotated(TAU / float(arms) * float(arm))
				for k: int in range(3):
					boss.queue_proj(0.10 + float(k) * 0.09, d, 92.0 + float(k) * 26.0, hit(1.0), GameEnums.DamageType.PHYSICAL, "proj_magma")
				boss._add_hazard(boss.global_position + d * 62.0, 28.0, 0.90, hit(2.4), GameEnums.DamageType.PHYSICAL, Color("#FF3D1F"))


## Cae donde marca el aviso, y siempre en suelo firme.
func _leap_to(at: Vector2) -> void:
	var spot: Vector2 = boss.safe_spot(at)
	boss._add_hazard(spot, LEAP_RADIUS, LEAP_TIME, hit(2.75), GameEnums.DamageType.PHYSICAL, Color("#FF6B2E"), {"shake": 5.0})
	boss.start_leap(spot, LEAP_TIME, 58.0)
	boss.sfx("boss_colossus_leap", -7.0)


func run_action(act: Dictionary, player: Node2D) -> void:
	# Cada palada apunta de nuevo
	var aim: float = boss.aim_at(player).angle()
	for k: int in range(3):
		boss._spawn_proj(Vector2.from_angle(aim + (float(k) - 1.0) * 0.28), float(act["speed"]), float(act["damage"]), GameEnums.DamageType.PHYSICAL, "proj_magma")
	boss.sfx("boss_colossus_magma", -9.0)


func on_blast(blown: Array[Dictionary]) -> void:
	if float(blown[0]["radius"]) >= LEAP_RADIUS:
		boss.sfx("boss_colossus_slam", -4.0)
		# El golpe salpica
		ring_of(8 if boss._phase2 else 6, randf() * TAU, 104.0, hit(1.0), GameEnums.DamageType.PHYSICAL, "proj_magma")
		var target: Node2D = boss.get_player()
		if _leaps_left > 0 and target != null and boss.hp > 0.0:
			_leaps_left -= 1
			_leap_to(target.global_position)
			boss.hold_gesture(LEAP_TIME)
	else:
		boss.sfx("boss_colossus_erupt", -7.0)


func on_phase_two() -> void:
	boss.summon("coil_drone", Vector2(0.0, -34.0))
