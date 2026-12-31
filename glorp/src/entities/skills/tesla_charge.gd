class_name TeslaCharge
extends SkillEntity
## Maestría de Descarga Tesla: carga pegada al último enemigo de la cadena.

const RADIUS: float = 40.0

var target: Node2D = null
var damage: float = 10.0


func _start() -> void:
	life = 0.8


func _step(_delta: float) -> void:
	if SkillContext.is_alive(target):
		global_position = target.global_position


func _finish() -> void:
	Scenery.area(global_position, RADIUS)
	for enemy: Node2D in enemies_around(global_position, RADIUS):
		strike(enemy, damage, GameEnums.DamageType.BIZARRE_TECH, false)
	VfxForge.play("shock", global_position, {"ramp": "tesla", "gold": true, "radius": RADIUS, "life": 0.3, "ground": true})
	VfxForge.play("blast", global_position + Vector2(0.0, -7.0), {"ramp": "tesla", "radius": RADIUS * 0.8, "amount": 7, "life": 0.4})
	shake(2.0)
	SoundManager.play_sfx("sk_tesla_charge", 0.10, -7.5)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var t: float = elapsed / life
	VfxForge.ring(self, Vector2.ZERO, lerpf(RADIUS, 10.0, t), 2.0, Color(VfxForge.RAMPS["tesla"][1] as Color, 0.75), 2, frame, 1.0)
	# Condensador que se hincha con la cuenta atrás
	var hot: bool = frame % (4 if t < 0.5 else 2) == 0
	var p := Vector2(0.0, -25.0)
	VfxForge.px(self, p - Vector2(3.0, 4.0), 7.0, 9.0, VfxForge.INK)
	VfxForge.px(self, p - Vector2(2.0, 3.0), 5.0, 7.0, Color("#ffd25a") if hot else Color("#8a5f24"))
	var fill: float = ceilf(t * 5.0)
	VfxForge.px(self, p + Vector2(-1.0, 3.0 - fill), 3.0, fill, Color("#e2fffb") if hot else Color("#42f5e6"))
	for i: int in range(2):
		var a: float = VfxForge.rnd(frame, i) * TAU
		VfxForge.bolt(self, p, p + Vector2(cos(a), sin(a)) * 11.0, VfxForge.RAMPS["tesla"], frame + i, 1.0)
