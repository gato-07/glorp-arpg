class_name HolyGuard
extends SkillEntity
## Voto de Represalia: guardia alrededor del jugador. PlayerPassives.try_guard() avisa de cada bloqueo.

const LIGHT: Color = Color("#FFF3A8")
const RIPOSTE_TIME: float = 4.0
const RIPOSTE_BONUS: float = 0.50
## Bloqueos que dan escudo en cada guardia: una lluvia de esporas no lo llena.
const SHIELD_BLOCKS: int = 3

var radius: float = 78.0
var damage: float = 20.0
var shield_ratio: float = 0.06
var mastered: bool = false

var _flash: float = 0.0
var _blocks: int = 0


func _start() -> void:
	process_physics_priority = 10
	UnderPaint.attach(self)
	_hold()


func _hold() -> void:
	var player: Player = player_node()
	if player != null:
		global_position = player.global_position
		player.passives.guard = self


func _ghost_step(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 4.0)


func _step(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 4.0)
	_hold()


func on_block() -> void:
	_flash = 1.0
	_blocks += 1
	if _blocks <= SHIELD_BLOCKS:
		GameState.add_shield(GameState.computed_stats.max_hp * shield_ratio)
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		(enemy.get("status") as StatusEffects).apply_freeze(0.6)
		strike_direct(enemy, damage, GameEnums.DamageType.WHITE_MAGIC)
	if mastered:
		# Contragolpe: el siguiente golpe del jugador sale crítico y reforzado.
		player_node().passives.prime_ambush(RIPOSTE_TIME, RIPOSTE_BONUS)
	VfxArcane.play(self, "guard_block", global_position, {"radius": radius, "mastered": mastered})
	shake(2.6)
	SoundManager.play_sfx("sk_guard_block", 0.08, -5.0)
	EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -26.0), "¡Contragolpe!" if mastered else "¡Bloqueo!", LIGHT)


func _finish() -> void:
	VfxArcane.play(self, "ward_pop", global_position + Vector2(0.0, -8.0))


func draw_under(ci: CanvasItem) -> void:
	var a: float = clampf((life - elapsed) * 6.0, 0.0, 1.0)
	var f: int = int(elapsed * 14.0)
	ArcaneInk.ring(ci, Vector2.ZERO, 20.0, Color(VfxArcane.HOLY[1] as Color, 0.95 * a), 2)
	ArcaneInk.ring(ci, Vector2.ZERO, 24.0, Color(VfxArcane.HOLY[2] as Color, 0.8 * a), 2, 8, f)
	# El alcance del contragolpe, apenas insinuado
	ArcaneInk.ring(ci, Vector2.ZERO, radius, Color(VfxArcane.HOLY[1] as Color, 0.30 * a), 1, 26, f)
	# Tiempo que queda
	ArcaneInk.arc(ci, Vector2.ZERO, 28.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - elapsed / life, 0.02, 1.0), Color(VfxArcane.GLASS[1] as Color, a), 2)


func _draw() -> void:
	var step: float = floorf(elapsed * 24.0) / 24.0
	var rise: float = clampf(step * 9.0, 0.0, 1.0)
	var a: float = snappedf(clampf((life - elapsed) * 6.0, 0.0, 1.0), 0.25)
	# Vidrieras góticas en órbita: las de atrás se pintan apagadas
	var n: int = 7 if mastered else 5
	for back: bool in [true, false]:
		for i: int in range(n):
			var an: float = step * 3.2 + TAU * float(i) / float(n)
			if (sin(an) < 0.0) != back:
				continue
			var p := Vector2(cos(an) * 18.0, sin(an) * 8.0 - 2.0 - 9.0 * rise)
			var tint: Color = Color(0.55, 0.55, 0.70, 0.75 * a) if back else Color(1.0, 1.0, 1.0, 0.95 * a)
			ArcaneInk.stamp(self, "plate", p, 0.0, tint.lerp(Color(1.6, 1.6, 1.6, a), _flash))
	if mastered:
		var tip := Vector2(0.0, -40.0 + 2.0 * roundf(sin(step * 6.0)))
		ArcaneInk.line(self, tip + Vector2(0.0, 12.0), tip, Color(VfxArcane.HOLY[0] as Color, a), 2)
		ArcaneInk.line(self, tip + Vector2(-4.0, 9.0), tip + Vector2(4.0, 9.0), Color(VfxArcane.HOLY[2] as Color, a), 2)
