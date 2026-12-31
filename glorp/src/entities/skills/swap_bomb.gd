class_name SwapBomb
extends SkillEntity
## Permuta Sombría: bomba que queda donde estaba el jugador.

var radius: float = 44.0
var damage: float = 20.0


func _finish() -> void:
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		strike_direct(enemy, damage, GameEnums.DamageType.PHYSICAL)
	VfxForge.play("scorch", global_position, {"ramp": "jade", "radius": radius * 0.55, "life": 1.3, "ground": true})
	VfxForge.play("shock", global_position, {"ramp": "jade", "radius": radius, "life": 0.28, "ground": true})
	VfxForge.play("blast", global_position + Vector2(0.0, -6.0), {"ramp": "forge", "radius": radius * 0.75, "amount": 8, "life": 0.45})
	VfxForge.play("paper", global_position + Vector2(0.0, -8.0), {"radius": radius, "amount": 8, "life": 0.7})
	shake(3.0)
	SoundManager.play_sfx("sk_swap_bomb", 0.08, -5.0)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var t: float = clampf(elapsed / life, 0.0, 1.0)
	var jade: Array = VfxForge.RAMPS["jade"]
	VfxForge.ring(self, Vector2.ZERO, radius, 2.0, Color(jade[1] as Color, 0.85), 3, frame, 1.0)
	VfxForge.ring(self, Vector2.ZERO, radius * (1.0 - t), 2.0, Color(jade[2] as Color, 0.6), 0, 0, 1.0)
	# Tronco de permuta: cae, se bambolea y arde la mecha del sello
	var drop: float = roundf(-14.0 * maxf(0.0, 1.0 - t * 4.0))
	var tilt: float = 1.0 if frame % 2 == 0 and t > 0.3 else 0.0
	var o := Vector2(7.0 + tilt, drop)
	VfxForge.shadow(self, Vector2(12.0, 1.0), 6.0)
	VfxForge.px(self, o + Vector2(0.0, -14.0), 10.0, 15.0, VfxForge.INK)
	VfxForge.px(self, o + Vector2(1.0, -13.0), 8.0, 13.0, Color("#5B3826"))
	VfxForge.px(self, o + Vector2(1.0, -10.0), 2.0, 9.0, Color("#8a5836"))
	VfxForge.px(self, o + Vector2(7.0, -10.0), 1.0, 9.0, Color("#3b2419"))
	VfxForge.px(self, o + Vector2(1.0, -13.0), 8.0, 3.0, Color("#E9C39A"))
	VfxForge.px(self, o + Vector2(3.0, -12.0), 4.0, 1.0, Color("#A5713F"))
	VfxForge.stamp(self, o + Vector2(5.0, -5.0), "tag", "ember" if frame % 2 == 0 else "paper")
	var fuse: Vector2 = o + Vector2(5.0 + 3.0 * (1.0 - t), -14.0 - 4.0 * (1.0 - t))
	VfxForge.star(self, fuse, 4.0 if frame % 2 == 0 else 3.0, VfxForge.RAMPS["ember"], false)
