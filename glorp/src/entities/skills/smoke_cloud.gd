class_name SmokeCloud
extends SkillEntity
## Bomba de Hollín. Con maestría (lasting) la nube se queda: dentro se esquiva más y los
## enemigos siguen ralentizados.

const BILLOW: float = 1.4

var radius: float = 60.0
var lasting: bool = false

var _tick: float = 0.0


func _step(delta: float) -> void:
	if not lasting:
		return
	var player: Player = player_node()
	if player != null and player.global_position.distance_to(global_position) <= radius:
		player.passives.smoke_timer = 0.1
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		for enemy: Node2D in enemies_around(global_position, radius):
			(enemy.get("status") as StatusEffects).apply_slow(0.40, 0.4)


func _draw() -> void:
	var frame: int = int(elapsed * 12.0)
	var q: float = clampf(float(frame) / 12.0 / BILLOW, 0.0, 1.0)
	var smoke: Array = VfxForge.RAMPS["smoke"]
	if frame < 1:
		VfxForge.star(self, Vector2(0.0, -4.0), 16.0, VfxForge.RAMPS["violet"])
		return
	if q < 1.0:
		# Hongo: la columna central sube mientras el pie se abre a ras de suelo
		for i: int in range(20):
			var ang: float = float(i) * 2.399
			var r: float = radius * sqrt(float(i + 1) / 20.0) * (1.0 - pow(1.0 - q, 3.0))
			var lift: float = (1.0 - r / radius) * 20.0 * sin(q * PI)
			var p := Vector2(cos(ang) * r, sin(ang) * r * 0.85 - 6.0 - lift)
			VfxForge.puff(self, p, 17.0 - 5.0 * r / radius, smoke, clampf(q * 0.9 + 0.12 * VfxForge.rnd(7, i), 0.0, 1.0), i)
	if not lasting:
		return
	# Nube asentada: un anillo de bocanadas a ras de suelo deja ver lo que pasa dentro
	var settle: float = clampf(elapsed * 1.5, 0.0, 1.0) * clampf((life - elapsed) * 2.0, 0.0, 1.0)
	for i: int in range(20):
		var ang: float = TAU * float(i) / 20.0 + float(frame / 3) * 0.05
		var breath: float = 0.94 + 0.06 * sin(float(frame) * 0.4 + float(i))
		var p := Vector2(cos(ang), sin(ang)) * radius * breath
		VfxForge.puff(self, p, 11.0 * settle, smoke, 0.5 if (i + frame / 4) % 3 != 0 else 0.3, i)
	for i: int in range(5):
		var ph: float = fposmod(elapsed * 0.45 + float(i) * 0.2, 1.0)
		var p := Vector2(cos(float(i) * 2.4) * radius * 0.55, sin(float(i) * 2.4) * radius * 0.5 - 12.0 * ph)
		VfxForge.puff(self, p, 8.0 * settle, smoke, 0.78, i)
		if (frame / 5 + i) % 6 == 0:
			VfxForge.px(self, p + Vector2(-3.0, -1.0), 2.0, 1.0, Color("#48e59b"))
			VfxForge.px(self, p + Vector2(1.0, -1.0), 2.0, 1.0, Color("#48e59b"))
