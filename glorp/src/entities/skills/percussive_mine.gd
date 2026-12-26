class_name PercussiveMine
extends SkillEntity

const ARM_TIME: float = 0.4
const TRIGGER_RADIUS: float = 18.0
const BLAST_RADIUS: float = 38.0

var damage: float = 20.0


func _start() -> void:
	add_to_group("skill_mines")


func _step(_delta: float) -> void:
	if elapsed < ARM_TIME or enemies_around(global_position, TRIGGER_RADIUS).is_empty():
		return
	for enemy: Node2D in enemies_around(global_position, BLAST_RADIUS):
		if enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", (enemy.global_position - global_position).normalized() * 110.0)
		strike(enemy, damage, GameEnums.DamageType.BIZARRE_TECH)
	burst(global_position, Color("#FF9F43"), BLAST_RADIUS)
	burst(global_position, Color("#42F5E6"), BLAST_RADIUS * 0.6)
	shake(2.4)
	SoundManager.play_sfx("explosion", 0.10, -5.5)
	queue_free()


func _draw() -> void:
	var armed: bool = elapsed >= ARM_TIME
	draw_shadow(6.0)
	if armed:
		draw_arc(Vector2.ZERO, TRIGGER_RADIUS, 0.0, TAU, 20, Color(0.26, 0.96, 0.90, 0.22 + 0.12 * sin(elapsed * 6.0)), 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var drop: float = -14.0 * (1.0 - minf(1.0, elapsed / ARM_TIME))
	draw_texture(SkillSprites.get_sprite("mine"), Vector2(-6.0, -9.0 + drop))
	var on: bool = armed and fposmod(elapsed, 0.6) < 0.3
	draw_rect(Rect2(-1.0, -7.0 + drop, 2.0, 2.0), Color("#FF5A4A") if on else Color("#5A1E22"))
