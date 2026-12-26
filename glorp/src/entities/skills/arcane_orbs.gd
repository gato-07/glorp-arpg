class_name ArcaneOrbs
extends Node2D
## Pasiva Satélites Arcanos: orbes en órbita que dañan lo que tocan. Hijo permanente del jugador.

const ORBIT: float = 34.0
const HIT_RADIUS: float = 11.0
const REHIT: float = 0.6

var _time: float = 0.0
var _hit_until: Dictionary = {}


func orb_offset(i: int, count: int) -> Vector2:
	var a: float = _time * 2.6 + TAU * float(i) / float(count)
	return Vector2(cos(a) * ORBIT, sin(a) * ORBIT * 0.72)


func _physics_process(delta: float) -> void:
	var count: int = GameState.get_tag_rank("arcane_orbs")
	visible = count > 0
	if count <= 0:
		return
	_time += delta
	for id: Variant in _hit_until.keys():
		if float(_hit_until[id]) <= _time:
			_hit_until.erase(id)
	var stats: ComputedStats = GameState.computed_stats
	var dmg: float = 6.0 + float(stats.attributes.intelligence) * 0.9
	for i: int in range(count):
		for enemy: Node2D in SkillContext.enemies_in(get_tree(), global_position + orb_offset(i, count), HIT_RADIUS):
			var id: int = enemy.get_instance_id()
			if _hit_until.has(id):
				continue
			_hit_until[id] = _time + REHIT
			enemy.call("take_damage", dmg, GameEnums.DamageType.WHITE_MAGIC, false, PlayerPassives.SRC_INDIRECT)
	queue_redraw()


func _draw() -> void:
	var count: int = GameState.get_tag_rank("arcane_orbs")
	for i: int in range(count):
		var p: Vector2 = orb_offset(i, count) + Vector2(0.0, -6.0)
		draw_circle(p, 5.5, Color(0.45, 0.78, 1.0, 0.25))
		draw_circle(p, 3.2, Color("#3B7FD6"))
		draw_circle(p, 2.0, Color("#C4EAFF"))
		draw_arc(p, 5.0, _time * 5.0, _time * 5.0 + 2.4, 8, Color("#F0CA74"), 1.0)
