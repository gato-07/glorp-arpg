class_name Singularity
extends SkillEntity
## Pozo de gravedad: arrastra durante PULL_TIME e implosiona.

const PULL_TIME: float = 2.5
const PULL_SPEED: float = 95.0
const TICK: float = 0.5
const CORE: float = 56.0
const FED_MAX: int = 5
const FED_BONUS: float = 0.10

var radius: float = 92.0
var tick_damage: float = 5.0
var damage: float = 40.0
var mastered: bool = false

var _tick: float = 0.2
## Maestría: proyectiles enemigos tragados.
var _fed: int = 0


func _start() -> void:
	life = PULL_TIME
	UnderPaint.attach(self)


func _step(delta: float) -> void:
	for enemy: Node2D in enemies_around(global_position, radius):
		var to_core: Vector2 = global_position - enemy.global_position
		drag(enemy, to_core.limit_length(1.0) * minf(PULL_SPEED, to_core.length() * 8.0))
	if mastered:
		for proj: Projectile in enemy_projectiles(get_tree(), global_position, radius):
			_fed += 1
			var core: Vector2 = global_position + Vector2(0.0, -10.0)
			VfxArcane.play(self, "swallow", proj.global_position, {"to": core - proj.global_position})
			proj.queue_free()
	_tick -= delta
	if _tick <= 0.0:
		_tick += TICK
		Scenery.area(global_position, radius)
		var caught: Array[Node2D] = enemies_around(global_position, radius)
		if not caught.is_empty():
			SoundManager.play_sfx("sk_singularity_tick", 0.08, -7.0)
		for enemy: Node2D in caught:
			strike(enemy, tick_damage, GameEnums.DamageType.WHITE_MAGIC, false)


func _finish() -> void:
	var dmg: float = damage * (1.0 + FED_BONUS * float(mini(FED_MAX, _fed)))
	for enemy: Node2D in enemies_around(global_position, CORE):
		strike_direct(enemy, dmg, GameEnums.DamageType.WHITE_MAGIC)
	VfxArcane.play(self, "implode", global_position, {"radius": CORE, "mastered": mastered})
	shake(5.0)
	SoundManager.play_sfx("sk_singularity_implode", 0.04, -4.0)


func draw_under(ci: CanvasItem) -> void:
	var step: float = floorf(elapsed * 20.0) / 20.0
	var grow: float = minf(1.0, step * 4.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * grow, Color(ArcaneInk.PALETTE["q"] as Color, 0.40))
	ArcaneInk.disc(ci, Vector2.ZERO, 26.0 * grow, Color(VfxArcane.INK, 0.8), true)
	# Brazos en espiral hechos de migas que caen hacia el centro
	for arm: int in range(5):
		for k: int in range(10):
			var f: float = fposmod(float(k) / 10.0 - step * 0.9, 1.0)
			var a: float = TAU * float(arm) / 5.0 + f * 2.8 - step * 3.0
			var p := Vector2(cos(a), sin(a) * ArcaneInk.SQ) * radius * grow * f
			ArcaneInk.dot(ci, p, 4.0 if f < 0.35 else 3.0 if f < 0.7 else 2.0, Color(VfxArcane.VOID[1] as Color, 0.9).lerp(VfxArcane.ASTRAL[1] as Color, f))
	ArcaneInk.ring(ci, Vector2.ZERO, radius * grow, Color(VfxArcane.ASTRAL[2] as Color, 0.55), 2, 28, int(step * 12.0))


func _draw() -> void:
	var step: float = floorf(elapsed * 20.0) / 20.0
	var t: float = clampf(step / life, 0.0, 1.0)
	var grow: float = minf(1.0, step * 4.0)
	var c := Vector2(0.0, -10.0)
	var core: float = (9.0 + float(int(step * 8.0) % 2) + 5.0 * t) * grow
	var gold: Color = VfxArcane.GOLD
	# Anillos del astrolabio: la mitad trasera antes que el núcleo
	_astrolabe(c, core + 12.0, step * 1.8, gold, true)
	ArcaneInk.ring(self, c, core + 3.0, Color(VfxArcane.VOID[1] as Color, 0.8), 3, 0, 0, 1.0)
	ArcaneInk.ring(self, c, core + 1.0, VfxArcane.ASTRAL[0] as Color, 2, 0, 0, 1.0)
	for y: int in range(-int(core), int(core) + 1, 2):
		var w: float = floorf(sqrt(maxf(0.0, core * core - float(y * y))))
		draw_rect(Rect2(c.x - w, c.y + float(y), w * 2.0, 2.0), Color("#0B0716"))
	ArcaneInk.dot(self, c + Vector2(-core * 0.35, -core * 0.35), 2.0, VfxArcane.ASTRAL[1] as Color)
	_astrolabe(c, core + 12.0, step * 1.8, gold, false)
	# Cada proyectil tragado queda en órbita como una chispa
	for i: int in range(mini(FED_MAX, _fed)):
		var a: float = step * 6.0 + TAU * float(i) / float(FED_MAX)
		ArcaneInk.dot(self, c + Vector2(cos(a), sin(a) * 0.5) * (core + 7.0), 4.0, VfxArcane.EMBER[1] as Color)


func _astrolabe(c: Vector2, r: float, spin: float, gold: Color, back: bool) -> void:
	for ring_i: int in range(3 if mastered else 2):
		var tilt: float = spin * (1.0 if ring_i == 0 else -0.7) + float(ring_i) * 1.1
		for i: int in range(28):
			var a: float = TAU * float(i) / 28.0
			if (sin(a) < 0.0) != back:
				continue
			var p: Vector2 = Vector2(cos(a), sin(a) * (0.28 + 0.10 * float(ring_i))).rotated(tilt) * (r + 3.0 * float(ring_i))
			ArcaneInk.dot(self, c + p, 3.0 if i % 7 == 0 else 2.0, gold if not back else gold.darkened(0.45))
