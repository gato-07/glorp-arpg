class_name DelayedStrike
extends SkillEntity
## Impacto retardado en área: Juicio del Cénit, Meteoro del Astrolabio y las segundas ondas de
## Nova Astral y Consagración.

const AFTERGLOW: float = 0.05
const METEOR_FROM := Vector2(96.0, -230.0)

var kind: String = "judgment"
var delay: float = 0.4
var radius: float = 36.0
var damage: float = 30.0
var damage_type: int = GameEnums.DamageType.WHITE_MAGIC
var color: Color = Color("#FFF3A8")
var knockback: float = 0.0
## Arrastra a los alcanzados hacia el centro (los jefes no se mueven).
var pull: bool = false
var freeze_time: float = 0.0
var dot_id: String = ""
var dot_dps: float = 0.0
var dot_time: float = 0.0
var impact_sfx: String = ""
var mastered: bool = false
## Maestría del Meteoro: segundos que arde el cráter.
var crater_time: float = 0.0

var _landed: bool = false


func _start() -> void:
	life = delay + AFTERGLOW
	z_as_relative = false
	z_index = 21
	UnderPaint.attach(self)


func _step(_delta: float) -> void:
	if _landed or elapsed < delay:
		return
	_landed = true
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		var status: StatusEffects = enemy.get("status") as StatusEffects
		if freeze_time > 0.0:
			status.apply_freeze(freeze_time)
		if dot_id != "":
			status.apply_dot(dot_id, dot_dps, dot_time, damage_type)
		strike_direct(enemy, damage, damage_type)
		if not SkillContext.is_alive(enemy):
			continue
		# Después del golpe: el propio daño fija su empujón y pisaría este.
		var out: Vector2 = enemy.global_position - global_position
		if pull:
			drag(enemy, -out.normalized() * sqrt(330.0 * out.length()))
		elif knockback > 0.0 and enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", out.normalized() * knockback)
	SoundManager.play_sfx(impact_sfx, 0.05, -4.0)
	match kind:
		"judgment":
			VfxArcane.play(self, "judgment_land", global_position, {"radius": radius, "mastered": mastered})
			shake(3.0 if radius > 30.0 else 1.5)
		"meteor":
			VfxArcane.play(self, "meteor_land", global_position, {"radius": radius, "mastered": mastered})
			shake(5.0)
			if crater_time > 0.0:
				_leave_crater()
		"holy_nova":
			VfxArcane.play(self, "holy_nova", global_position, {"radius": radius, "mastered": true})
			shake(2.0)
		"nova_back":
			VfxArcane.play(self, "nova_back", global_position)
			shake(1.8)


func _leave_crater() -> void:
	var zone := GroundZone.new()
	zone.kind = "crater"
	zone.life = crater_time
	zone.radius = radius * 0.85
	zone.damage = 0.0
	zone.burn_dps = dot_dps
	zone.color = color
	zone.position = position
	get_parent().add_child(zone)
	SoundManager.play_sfx("sk_meteor_crater", 0.04, -7.0)


func draw_under(ci: CanvasItem) -> void:
	if _landed:
		return
	var t: float = clampf(elapsed / delay, 0.0, 1.0)
	var f: int = int(elapsed * 20.0)
	match kind:
		"judgment":
			# Sello solar que se traza; los rayos marcan dónde cae la columna
			ArcaneInk.arc(ci, Vector2.ZERO, radius, -PI * 0.5, -PI * 0.5 + TAU * minf(1.0, t * 1.6), VfxArcane.HOLY[1] as Color, 2)
			ArcaneInk.disc(ci, Vector2.ZERO, radius * t, Color(VfxArcane.HOLY[2] as Color, 0.30))
			for i: int in range(8):
				var d := Vector2.from_angle(TAU * float(i) / 8.0)
				d.y *= ArcaneInk.SQ
				ArcaneInk.line(ci, d * radius * (1.0 - 0.55 * t), d * radius * (1.0 if i % 2 == 0 else 0.86), VfxArcane.HOLY[0 if t > 0.7 else 1] as Color, 2)
			if mastered:
				ArcaneInk.ring(ci, Vector2.ZERO, radius + 4.0, VfxArcane.GLASS[1] as Color, 1, 12, f)
		"meteor":
			# Esfera del astrolabio en el suelo: dos coronas que giran y la sombra que crece
			ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.75 * t, Color(VfxArcane.SOOT, 0.55), true)
			ArcaneInk.ring(ci, Vector2.ZERO, radius, VfxArcane.EMBER[2] as Color, 2)
			ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.82, VfxArcane.GOLD, 2, 18, f)
			ArcaneInk.ring(ci, Vector2.ZERO, radius * (1.0 - 0.65 * t), VfxArcane.EMBER[1] as Color, 2, 6, -f)
			for i: int in range(12 if mastered else 4):
				var a: float = TAU * float(i) / (12.0 if mastered else 4.0) + float(f) * 0.05
				var d := Vector2(cos(a), sin(a) * ArcaneInk.SQ)
				ArcaneInk.line(ci, d * radius * 0.86, d * radius * 1.06, VfxArcane.EMBER[1] as Color, 2)
		"holy_nova":
			ArcaneInk.ring(ci, Vector2.ZERO, radius * (1.0 - t) * 0.5, VfxArcane.GLASS[2] as Color, 2, 8, f)
		"nova_back":
			# Cuando la primera onda se apaga, el borde se enciende y vuelve hacia el centro
			if elapsed < delay - 0.50:
				return
			var back: float = clampf((elapsed - delay + 0.35) / 0.35, 0.0, 1.0)
			var r: float = radius * (1.0 - back * back)
			ArcaneInk.ring(ci, Vector2.ZERO, r, Color(VfxArcane.GOLD, 0.60 + 0.35 * back), 2 if back <= 0.0 else 3, 20, -f)
			if back > 0.0:
				ArcaneInk.ring(ci, Vector2.ZERO, r + 7.0, Color(VfxArcane.ASTRAL[1] as Color, 0.7), 2, 14, f)


func _draw() -> void:
	if _landed:
		return
	var t: float = clampf(floorf(elapsed * 24.0) / 24.0 / delay, 0.0, 1.0)
	match kind:
		"judgment":
			# Hilos de luz que bajan y se juntan sobre el punto
			for i: int in range(5):
				var x: float = (float(i) - 2.0) * radius * 0.42 * (1.0 - t)
				var low: float = -200.0 * (1.0 - minf(1.0, t * 1.5))
				draw_rect(Rect2(roundf(x) - 1.0, -250.0, 2.0, 250.0 + low), Color(VfxArcane.HOLY[0 if i == 2 else 1] as Color, 0.35 + 0.4 * t))
			ArcaneInk.gather(self, Vector2(0.0, -14.0), 8, radius, VfxArcane.GLASS if mastered else VfxArcane.HOLY, t, 3)
		"meteor":
			var pos: Vector2 = METEOR_FROM * (1.0 - t * t)
			var back: Vector2 = METEOR_FROM.normalized()
			for i: int in range(12, 0, -1):
				var wob: Vector2 = back.orthogonal() * (ArcaneInk.rnd(i + int(elapsed * 24.0), 1) - 0.5) * (12.0 - float(i) * 0.5)
				ArcaneInk.dot(self, pos + back * float(i) * 6.0 + wob, maxf(2.0, 13.0 - float(i)), Color(VfxArcane.EMBER[mini(3, i / 3)] as Color, 0.95 - 0.05 * float(i)))
			ArcaneInk.stamp(self, "meteor", pos, -elapsed * 9.0)
			if mastered:
				ArcaneInk.ring(self, pos, 13.0, VfxArcane.GOLD, 2, 5, int(elapsed * 20.0), 1.0)
