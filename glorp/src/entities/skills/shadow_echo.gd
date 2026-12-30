class_name ShadowEcho
extends SkillEntity
## Segundo tajo diferido: sobre la estela de Senda de Cuchillas (line_to) o alrededor del
## jugador al terminar el Impulso (Emboscada Letal).

var damage: float = 10.0
var radius: float = 48.0
var line_to: Vector2 = Vector2.INF


func light_shape() -> Array:
	return [Vector2.ZERO, line_to - global_position if line_to.is_finite() else Vector2.ZERO, 1.0]


func _finish() -> void:
	var player: Player = player_node()
	if player == null:
		return
	if not line_to.is_finite():
		NinjaSkills.shadow_ring(player, player.global_position, radius, damage, true)
		return
	var up := Vector2(0.0, -7.0)
	VfxForge.play("cut", line_to + up, {"to": global_position + up, "ramp": "violet", "life": 0.30, "gold": true})
	for enemy: Node2D in NinjaSkills.rush_targets(get_tree(), global_position, line_to):
		VfxForge.play("cross", enemy.global_position + up, {"ramp": "violet", "radius": 14.0, "aim": (global_position - line_to).normalized(), "life": 0.32})
		player.apply_leech(strike_direct(enemy, damage, GameEnums.DamageType.PHYSICAL) * GameState.computed_stats.life_leech)
	shake(1.6)
	SoundManager.play_sfx("blade_flurry", 0.12, -9.0)


func _draw() -> void:
	if not line_to.is_finite():
		return
	# Hilo de sombra que se tensa hasta el segundo corte
	var b: Vector2 = to_local(line_to)
	var frame: int = int(elapsed * VfxForge.FPS)
	var n: int = maxi(2, int(b.length() / 5.0))
	var side: Vector2 = b.normalized().orthogonal()
	var amp: float = 5.0 * (1.0 - elapsed / life)
	for i: int in range(n + 1):
		var u: float = float(i) / float(n)
		var p: Vector2 = b * u + Vector2(0.0, -7.0) + side * sin(u * 12.0 + float(frame)) * amp
		VfxForge.px(self, p, 3.0, 2.0, VfxForge.RAMPS["violet"][1 if (i + frame) % 3 != 0 else 2] as Color)
