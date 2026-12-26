class_name GroundZone
extends SkillEntity
## Zona persistente (Suelo Sacrosanto, Ventisca Cronal).

const TICK: float = 0.5

var kind: String = "sanctuary"
var radius: float = 56.0
var damage: float = 5.0
var damage_type: int = GameEnums.DamageType.WHITE_MAGIC
var color: Color = Color.WHITE
var slow: float = 0.0
var heal_ratio_per_sec: float = 0.0

var _tick: float = 0.0
var _heal_shown: float = 0.0


func _start() -> void:
	z_index = -1 if kind == "sanctuary" else 0


func _step(delta: float) -> void:
	var player: Player = player_node()
	if heal_ratio_per_sec > 0.0 and player != null and player.global_position.distance_to(global_position) <= radius:
		var amount: float = GameState.computed_stats.max_hp * heal_ratio_per_sec * delta
		if GameState.current_hp < GameState.computed_stats.max_hp:
			_heal_shown += amount
		player.apply_leech(amount)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick += TICK
	if _heal_shown >= 4.0:
		EventBus.floating_text_requested.emit(player.global_position + Vector2(0.0, -20.0), "+%d" % int(_heal_shown), Color("#7CFF9E"))
		_heal_shown = 0.0
	for enemy: Node2D in enemies_around(global_position, radius):
		if slow > 0.0:
			(enemy.get("status") as StatusEffects).apply_slow(slow, 0.8)
		strike(enemy, damage, damage_type, false)


func _draw() -> void:
	var fade: float = clampf(minf(elapsed * 4.0, (life - elapsed) * 2.0), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.13 * fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.75 * fade), 1.6)
	if kind == "sanctuary":
		var pts := PackedVector2Array()
		for i: int in range(9):
			pts.append(Vector2.from_angle(TAU * float(i * 3) / 8.0 + elapsed * 0.25) * radius * 0.86)
		draw_polyline(pts, Color(color.r, color.g, color.b, 0.40 * fade), 1.2)
		draw_arc(Vector2.ZERO, radius * 0.40, 0.0, TAU, 24, Color(color.r, color.g, color.b, 0.45 * fade), 1.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i: int in range(18):
		var ang: float = float(i) * 2.399
		var r: float = radius * sqrt(float(i + 1) / 19.0)
		var ph: float = fposmod(elapsed * (0.7 if kind == "sanctuary" else 1.5) + float(i) * 0.37, 1.0)
		var base: Vector2 = Vector2(cos(ang) * r, sin(ang) * r)
		if kind == "sanctuary":
			draw_rect(Rect2(base + Vector2(0.0, -22.0 * ph), Vector2(1.5, 2.5)), Color(color.r, color.g, color.b, (1.0 - ph) * fade))
		else:
			var p: Vector2 = base + Vector2(16.0, -44.0) * (1.0 - ph)
			draw_line(p, p + Vector2(2.5, -7.0), Color(0.86, 0.97, 1.0, 0.85 * fade), 1.4)
			if ph > 0.85:
				draw_circle(base, 2.2, Color(1.0, 1.0, 1.0, 0.7 * fade))
