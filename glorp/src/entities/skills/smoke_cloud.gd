class_name SmokeCloud
extends SkillEntity

var radius: float = 60.0


func _draw() -> void:
	var t: float = clampf(elapsed / life, 0.0, 1.0)
	for i: int in range(16):
		var ang: float = float(i) * 2.399
		var r: float = radius * sqrt(float(i) / 16.0) * lerpf(0.4, 1.0, 1.0 - pow(1.0 - t, 3.0))
		var pos := Vector2(cos(ang) * r, sin(ang) * r * 0.55 - 8.0 - t * 8.0)
		var shade: Color = Color("#2A2438") if i % 2 == 0 else Color("#4B4560")
		draw_circle(pos, lerpf(15.0, 7.0, t), Color(shade.r, shade.g, shade.b, 0.62 * (1.0 - t)))
