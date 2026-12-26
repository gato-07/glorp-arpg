class_name WarTotem
extends SkillEntity

const HEAL_RATIO: float = 0.02

var radius: float = 84.0
var damage_bonus: float = 0.15


func _start() -> void:
	add_to_group("war_totems")


func _step(delta: float) -> void:
	var player: Player = player_node()
	if player == null or player.global_position.distance_to(global_position) > radius:
		return
	player.passives.totem_timer = 0.2
	player.passives.totem_bonus = damage_bonus
	player.apply_leech(GameState.computed_stats.max_hp * HEAL_RATIO * delta)


func _finish() -> void:
	burst(global_position + Vector2(0.0, -10.0), Color("#E85A3C"), 24.0)


func _draw() -> void:
	var pulse: float = fposmod(elapsed * 0.8, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.91, 0.35, 0.24, 0.06))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.55, 0.28, 0.55), 1.5)
	draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 32, Color(1.0, 0.70, 0.30, 0.45 * (1.0 - pulse)), 1.5)
	flat()
	draw_circle(Vector2.ZERO, 9.0, Color(0.0, 0.0, 0.0, 0.40))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var drop: float = -30.0 * maxf(0.0, 1.0 - elapsed * 6.0)
	draw_texture(SkillSprites.get_sprite("totem"), Vector2(-8.0, -27.0 + drop))
	life_bar(-32.0, Color("#FFB347"))
