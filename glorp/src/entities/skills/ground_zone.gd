class_name GroundZone
extends SkillEntity
## Zona persistente: Suelo Sacrosanto, Ventisca Cronal y el cráter del Meteoro.

const TICK: float = 0.5
const FROZEN_FOR: float = 1.0

var kind: String = "sanctuary"
var radius: float = 56.0
var damage: float = 5.0
var damage_type: int = GameEnums.DamageType.WHITE_MAGIC
var color: Color = Color.WHITE
var slow: float = 0.0
var heal_ratio_per_sec: float = 0.0
var mastered: bool = false
## Maestría del Suelo: velocidad a la que sigue al jugador.
var follow_speed: float = 0.0
## Maestría de la Ventisca: segundos seguidos dentro hasta congelarse (0 = nunca).
var freeze_after: float = 0.0
## Cráter: quemadura por segundo a quien lo pisa.
var burn_dps: float = 0.0

var _tick: float = 0.0
var _heal_shown: float = 0.0
## id de enemigo -> segundos dentro
var _chill: Dictionary = {}


func _start() -> void:
	UnderPaint.attach(self)


func _step(delta: float) -> void:
	var player: Player = player_node()
	if follow_speed > 0.0 and player != null and global_position.distance_to(player.global_position) > 5.0:
		global_position = global_position.move_toward(player.global_position, follow_speed * delta)
	if heal_ratio_per_sec > 0.0 and player != null and player.global_position.distance_to(global_position) <= radius:
		var amount: float = GameState.computed_stats.max_hp * heal_ratio_per_sec * delta
		_heal_shown += player.apply_leech(amount)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick += TICK
	if _heal_shown >= 4.0:
		EventBus.floating_text_requested.emit(player.global_position + Vector2(0.0, -20.0), "+%d" % int(_heal_shown), Color("#7CFF9E"))
		_heal_shown = 0.0
	var inside: Dictionary = {}
	var frozen: bool = false
	if damage > 0.0:
		Scenery.area(global_position, radius)
	var caught: Array[Node2D] = enemies_around(global_position, radius)
	if damage > 0.0 and not caught.is_empty():
		SoundManager.play_sfx("sk_blizzard_tick" if kind == "blizzard" else "sk_sanctuary_tick", 0.12, -7.0)
	for enemy: Node2D in caught:
		var status: StatusEffects = enemy.get("status") as StatusEffects
		if slow > 0.0:
			status.apply_slow(slow, 0.8)
		if burn_dps > 0.0:
			status.apply_dot("burn", burn_dps, 1.5, damage_type)
		if freeze_after > 0.0:
			var id: int = enemy.get_instance_id()
			inside[id] = float(_chill.get(id, 0.0)) + TICK
			if float(inside[id]) >= freeze_after:
				inside[id] = 0.0
				status.apply_freeze(FROZEN_FOR)
				frozen = true
				VfxArcane.play(self, "shatter", enemy.global_position, {"radius": 16.0})
		if damage > 0.0:
			# La zona no empuja: quien está dentro sigue dentro.
			var push: Vector2 = enemy.get("_knockback") if not enemy.is_in_group("boss") else Vector2.ZERO
			strike(enemy, damage, damage_type, false)
			if SkillContext.is_alive(enemy):
				drag(enemy, push)
	_chill = inside
	if frozen:
		SoundManager.play_sfx("sk_blizzard_freeze", 0.08, -7.0)


func _finish() -> void:
	if kind == "sanctuary":
		VfxArcane.play(self, "holy_nova", global_position, {"radius": radius * 0.8, "mastered": mastered})
		SoundManager.play_sfx("sk_sanctuary_end", 0.03, -7.0)


func _shown() -> float:
	return snappedf(clampf(minf(elapsed * 5.0, (life - elapsed) * 2.5), 0.0, 1.0), 0.2)


func draw_under(ci: CanvasItem) -> void:
	var a: float = _shown()
	var f: int = int(elapsed * 6.0)
	match kind:
		"sanctuary":
			_rose_window(ci, a, f)
		"blizzard":
			ArcaneInk.disc(ci, Vector2.ZERO, radius, Color(VfxArcane.FROST[2] as Color, 0.22 * a))
			ArcaneInk.ring(ci, Vector2.ZERO, radius, Color(VfxArcane.FROST[1] as Color, 0.85 * a), 2, 24, f)
			ArcaneInk.ring(ci, Vector2.ZERO, radius - 5.0, Color(VfxArcane.FROST[3] as Color, 0.6 * a), 2, 15, -f)
			# Copo de seis brazos grabado en la escarcha
			for i: int in range(6):
				var d := Vector2.from_angle(TAU * float(i) / 6.0 + 0.26)
				var tip := Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.80 * minf(1.0, elapsed * 2.5)
				ArcaneInk.line(ci, Vector2.ZERO, tip, Color(VfxArcane.FROST[1] as Color, 0.6 * a), 2)
				for s: float in [-1.0, 1.0]:
					var b := Vector2.from_angle(d.angle() + s * 0.75)
					ArcaneInk.line(ci, tip * 0.6, tip * 0.6 + Vector2(b.x, b.y * ArcaneInk.SQ) * radius * 0.24, Color(VfxArcane.FROST[2] as Color, 0.6 * a), 2)
			if mastered:
				ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.45, Color(VfxArcane.GOLD, 0.8 * a), 2, 12, f)
		"crater":
			ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.85, Color(VfxArcane.SOOT, 0.75 * a), true)
			for i: int in range(7):
				var d := Vector2.from_angle(TAU * float(i) / 7.0 + 0.3)
				d.y *= ArcaneInk.SQ
				ArcaneInk.crack(ci, d * radius * 0.12, d * radius * (0.75 + 0.25 * ArcaneInk.rnd(i, 2)), Color(VfxArcane.EMBER[1 + (i + f) % 2] as Color, a), 5.0, i, 2)
			ArcaneInk.ring(ci, Vector2.ZERO, radius, Color(VfxArcane.EMBER[2] as Color, 0.8 * a), 2, 22, f)


# Rosetón: ocho gajos de vidrio de color, nervios dorados y dos aros.
func _rose_window(ci: CanvasItem, a: float, f: int) -> void:
	var open: float = minf(1.0, elapsed * 3.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * open, Color(VfxArcane.HOLY[2] as Color, 0.20 * a))
	for i: int in range(8):
		var mid: float = TAU * (float(i) + 0.5) / 8.0
		var d := Vector2(cos(mid), sin(mid) * ArcaneInk.SQ)
		var glass: Color = VfxArcane.GLASS[(i + (f / 3 if mastered else 0)) % 3] as Color
		ArcaneInk.disc(ci, d * radius * 0.66 * open, radius * 0.17, Color(glass, 0.75 * a))
		ArcaneInk.ring(ci, d * radius * 0.66 * open, radius * 0.19, Color(VfxArcane.HOLY[2] as Color, 0.8 * a), 1)
		var rib := Vector2.from_angle(TAU * float(i) / 8.0)
		rib.y *= ArcaneInk.SQ
		ArcaneInk.line(ci, rib * radius * 0.30 * open, rib * radius * open, Color(VfxArcane.HOLY[1] as Color, 0.55 * a), 2)
	ArcaneInk.ring(ci, Vector2.ZERO, radius * open, Color(VfxArcane.HOLY[1] as Color, 0.95 * a), 2)
	ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.93 * open, Color(VfxArcane.HOLY[2] as Color, 0.8 * a), 2, 24, f)
	ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.30 * open, Color(VfxArcane.HOLY[0] as Color, 0.9 * a), 2)


func _draw() -> void:
	var a: float = _shown()
	match kind:
		"sanctuary":
			# Cirios en el borde y motas que suben
			for i: int in range(8 if mastered else 4):
				var an: float = TAU * float(i) / (8.0 if mastered else 4.0) + (elapsed * 0.4 if mastered else PI * 0.25)
				var p := Vector2(cos(an), sin(an) * ArcaneInk.SQ) * radius + Vector2(0.0, -3.0 - (1.0 if int(elapsed * 8.0 + float(i)) % 2 == 0 else 0.0))
				ArcaneInk.stamp(self, "candle", p, 0.0, Color(1.0, 1.0, 1.0, a))
			for i: int in range(14):
				var r: float = radius * 0.9 * sqrt(ArcaneInk.rnd(i, 1))
				var ph: float = fposmod(floorf(elapsed * 15.0) / 15.0 * 0.6 + float(i) * 0.37, 1.0)
				var base := Vector2(cos(float(i) * 2.399) * r, sin(float(i) * 2.399) * r * ArcaneInk.SQ)
				ArcaneInk.dot(self, base + Vector2(0.0, -26.0 * ph), 2.0 if ph < 0.7 else 1.0, Color((VfxArcane.GLASS if mastered else VfxArcane.HOLY)[i % 3] as Color, (1.0 - ph) * a))
		"blizzard":
			var wind: float = floorf(elapsed * 24.0) / 24.0
			for i: int in range(26):
				var r: float = radius * sqrt(ArcaneInk.rnd(i, 2))
				var ang: float = float(i) * 2.399 + wind * 0.5
				var base := Vector2(cos(ang) * r, sin(ang) * r * ArcaneInk.SQ)
				var ph: float = fposmod(wind * (1.2 + 0.5 * ArcaneInk.rnd(i, 3)) + float(i) * 0.37, 1.0)
				var p: Vector2 = base + Vector2(22.0, -52.0) * (1.0 - ph)
				if i % 5 == 0:
					ArcaneInk.stamp(self, "flake", p, wind * 3.0, Color(1.0, 1.0, 1.0, 0.9 * a))
				elif ph < 0.88:
					ArcaneInk.line(self, p, p + Vector2(3.0, -8.0), Color(VfxArcane.FROST[i % 3] as Color, 0.85 * a), 2)
				else:
					ArcaneInk.debris(self, base, 4, 5.0, 3.0, VfxArcane.FROST, 1.0, (ph - 0.88) / 0.12, i)
			# Cristales que crecen en el borde
			for i: int in range(6 if mastered else 3):
				var an: float = TAU * float(i) / (6.0 if mastered else 3.0) + 0.5
				ArcaneInk.stamp(self, "crystal", Vector2(cos(an), sin(an) * ArcaneInk.SQ) * radius * 0.96 + Vector2(0.0, -4.0), 0.0, Color(1.0, 1.0, 1.0, a))
		"crater":
			for i: int in range(12):
				var r: float = radius * 0.8 * sqrt(ArcaneInk.rnd(i, 1))
				var base := Vector2(cos(float(i) * 2.399) * r, sin(float(i) * 2.399) * r * ArcaneInk.SQ)
				var ph: float = fposmod(floorf(elapsed * 15.0) / 15.0 * 1.4 + float(i) * 0.31, 1.0)
				ArcaneInk.dot(self, base + Vector2(2.0 * sin(ph * 9.0), -16.0 * ph), 5.0 - 4.0 * ph, Color(VfxArcane.EMBER[mini(3, int(ph * 4.0))] as Color, a))
