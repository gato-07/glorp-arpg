class_name AbyssMaw
extends SkillEntity
## Fauces del Vertedero: boca en el suelo que atrae y muerde. Muerde más fuerte a los malheridos.
## Con maestría, cada devorado le da un mordisco más.

const FIRST: float = 0.70
const EVERY: float = 0.50
const PULL: float = 46.0
const EXTRA_MAX: int = 3
const FANGS: int = 14

var damage: float = 40.0
var radius: float = 56.0
var hunger: float = 0.60
var mastered: bool = false

var bites: int = 3
var _done: int = 0
var _extra: int = 0


func _start() -> void:
	_set_life()
	UnderPaint.attach(self)


func _set_life() -> void:
	life = FIRST + float(bites - 1) * EVERY + 0.45


func bite_time(i: int) -> float:
	return FIRST + float(i) * EVERY


func _step(_delta: float) -> void:
	for enemy: Node2D in enemies_around(global_position, radius):
		var to: Vector2 = global_position - enemy.global_position
		if to.length() > 10.0:
			drag(enemy, to.normalized() * PULL)
	while _done < bites and elapsed >= bite_time(_done):
		_done += 1
		_bite()


func _bite() -> void:
	SoundManager.play_sfx("sk_maw_bite", 0.06, -3.5)
	shake(3.6)
	LightField.flash(self, global_position, 90.0, VfxArcane.VOID[1], 0.25)
	var eaten: int = 0
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		var missing: float = 1.0 - clampf(float(enemy.get("hp")) / maxf(1.0, float(enemy.get("max_hp"))), 0.0, 1.0)
		var at: Vector2 = enemy.global_position
		strike_direct(enemy, damage * (1.0 + missing * hunger), GameEnums.DamageType.DARK_MAGIC)
		VfxArcane.play(self, "rip", at + Vector2(0.0, -8.0), {"mastered": mastered})
		if not SkillContext.is_alive(enemy):
			eaten += 1
			VfxArcane.play(self, "reap", at)
	var player: Player = player_node()
	if eaten > 0 and player != null:
		player.apply_leech(GameState.computed_stats.max_hp * 0.02 * float(eaten))
	if mastered:
		var more: int = mini(eaten, EXTRA_MAX - _extra)
		_extra += more
		bites += more
		_set_life()


func _ghost_step(_delta: float) -> void:
	while _done < bites and elapsed >= bite_time(_done):
		_done += 1
		LightField.flash(self, global_position, 90.0, VfxArcane.VOID[1], 0.25)


## 0 = abierta de par en par, 1 = cerrada.
func _shut() -> float:
	var out: float = 0.0
	for i: int in range(maxi(0, _done - 1), mini(bites, _done + 1)):
		var d: float = elapsed - bite_time(i)
		out = maxf(out, clampf(1.0 + d / 0.09, 0.0, 1.0) if d < 0.0 else clampf(1.0 - (d - 0.10) / 0.20, 0.0, 1.0))
	return out


func _open_radius() -> float:
	return radius * ArcaneInk.ease_out(clampf(elapsed / 0.35, 0.0, 1.0)) * clampf((life - elapsed) / 0.25, 0.0, 1.0)


func draw_under(ci: CanvasItem) -> void:
	var r: float = _open_radius()
	if r < 4.0:
		return
	var frame: int = int(elapsed * 20.0)
	ArcaneInk.disc(ci, Vector2.ZERO, r + 5.0, VfxArcane.VOID[3] as Color, true)
	ArcaneInk.disc(ci, Vector2.ZERO, r, Color("#5a1238"), true)
	ArcaneInk.disc(ci, Vector2.ZERO, r * 0.80, Color("#2a0a24"), true)
	ArcaneInk.disc(ci, Vector2.ZERO, r * 0.55, VfxArcane.INK, true)
	# Garganta: anillos que caen hacia dentro
	for i: int in range(3):
		var k: float = 1.0 - fposmod(elapsed * 1.3 + float(i) / 3.0, 1.0)
		ArcaneInk.ring(ci, Vector2.ZERO, r * (0.12 + 0.72 * k), Color(VfxArcane.BLOOD[1] as Color, 0.7 * k), 2, 10, frame)
	# Encías en el borde de atrás
	ArcaneInk.ring(ci, Vector2.ZERO, r, Color("#B8407C"), 3)
	ArcaneInk.ring(ci, Vector2.ZERO, r + 3.0, Color(VfxArcane.INK, 0.9), 2)
	_fangs(ci, r, -1.0)


func _draw() -> void:
	var r: float = _open_radius()
	if r < 4.0:
		return
	_fangs(self, r, 1.0)
	if _shut() > 0.95:
		ArcaneInk.debris(self, Vector2(0.0, -14.0), 16, r * 0.8, 22.0, VfxArcane.BLOOD, 3.0, 0.35, _done)


## Colmillos de la mitad de atrás (-1) o de delante (+1). Al morder se doblan hacia el centro.
func _fangs(ci: CanvasItem, r: float, half: float) -> void:
	var shut: float = _shut()
	for i: int in range(FANGS):
		var a: float = TAU * (float(i) + 0.5) / float(FANGS)
		var d := Vector2(cos(a), sin(a) * ArcaneInk.SQ)
		if signf(d.y) != half:
			continue
		var tall: float = (17.0 if i % 2 == 0 else 12.0) * r / radius
		var base: Vector2 = d * r
		var tip: Vector2 = base + d * 5.0 + Vector2(0.0, -tall)
		tip = tip.lerp(d * r * 0.12 + Vector2(0.0, -tall * 0.9), shut)
		_fang(ci, base, tip, 7.0 if i % 2 == 0 else 5.0)


func _fang(ci: CanvasItem, base: Vector2, tip: Vector2, wide: float) -> void:
	var n: int = maxi(4, int(base.distance_to(tip) / 2.0))
	for pass_i: int in range(2):
		for i: int in range(n + 1):
			var u: float = float(i) / float(n)
			var w: float = maxf(1.0, roundf(wide * (1.0 - u)))
			var p: Vector2 = base.lerp(tip, u) + Vector2(0.0, -sin(u * PI) * 2.0)
			if pass_i == 0:
				VfxForge.px(ci, p - Vector2(w * 0.5 + 1.0, 1.0), w + 2.0, 4.0, VfxArcane.INK)
			else:
				VfxForge.px(ci, p - Vector2(w * 0.5, 0.0), w, 2.0, Color("#E9C39A") if u < 0.35 else Color("#FFFBE0"))
				VfxForge.px(ci, p + Vector2(w * 0.5 - maxf(1.0, w * 0.35), 0.0), maxf(1.0, w * 0.35), 2.0, Color("#B8407C") if u < 0.2 else Color("#C9A08A"))
