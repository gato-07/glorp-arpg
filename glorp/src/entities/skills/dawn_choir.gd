class_name DawnChoir
extends SkillEntity
## Coro del Gozo: cada pocos golpes directos suelta una onda que daña y da escudo al jugador y a
## los aliados cercanos. En los demás equipos, el fantasma da el escudo a su propio jugador.

const GROUP: String = "dawn_choirs"
const HITS: int = 4
const GATE: float = 1.2
const COOLDOWN_CUT: float = 0.3
## Tonos del acorde (do, fa, sol), uno por onda: siempre mayor.
const KEYS: Array[float] = [1.0, 1.3348, 1.4983]
## Lo que más puede dar una onda ajena (parte de la Vida máxima).
const ALLY_MAX: float = 0.05

static var _ally_ready_ms: int = 0

var damage: float = 14.0
var radius: float = 80.0
var ratio: float = 0.03
var mastered: bool = false

var _notes: int = 0
var _waves: int = 0
var _seen_waves: int = -1
var _gate: float = 0.0
var _since: float = 9.0


func _start() -> void:
	add_to_group(GROUP)
	UnderPaint.attach(self)
	_follow()


func _follow() -> void:
	var player: Player = player_node()
	if player != null:
		global_position = player.global_position


## Golpe directo del jugador (lo avisa PlayerPassives).
func note_hit() -> void:
	_notes = mini(HITS, _notes + 1)


func _step(delta: float) -> void:
	_follow()
	_since += delta
	_gate = maxf(0.0, _gate - delta)
	if _notes >= HITS and _gate <= 0.0:
		_sing()


func _sing() -> void:
	_notes = 0
	_waves += 1
	_gate = GATE
	_since = 0.0
	GameState.add_shield(GameState.computed_stats.max_hp * ratio)
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		strike(enemy, damage, GameEnums.DamageType.WHITE_MAGIC)
	var player: Player = player_node()
	if mastered and player != null:
		player.cut_skill_cooldowns(COOLDOWN_CUT)
	VfxArcane.play(self, "holy_nova", global_position, {"radius": radius, "mastered": mastered})
	_chord()
	LightField.flash(self, global_position, radius, VfxArcane.HOLY[1], 0.25)


func _chord() -> void:
	SoundManager.play_sfx("sk_choir_wave", 0.0, -6.0, KEYS[(_waves - 1) % KEYS.size()])


func _ghost_step(delta: float) -> void:
	_since += delta
	if _seen_waves < 0:
		_seen_waves = _waves # las anteriores a verlo no cuentan
	if _waves <= _seen_waves:
		return
	_seen_waves = _waves
	_since = 0.0
	_chord()
	LightField.flash(self, global_position, radius, VfxArcane.HOLY[1], 0.25)
	var me: Player = player_node()
	var now: int = Time.get_ticks_msec()
	if me == null or me.is_down() or now < _ally_ready_ms or me.global_position.distance_to(global_position) > radius:
		return
	_ally_ready_ms = now + int(GATE * 900.0)
	GameState.add_shield(GameState.computed_stats.max_hp * minf(ratio, ALLY_MAX))
	VfxArcane.play(me, "ward_pop", me.global_position + Vector2(0.0, -10.0), {"follow": me})


func draw_under(ci: CanvasItem) -> void:
	var frame: int = int(elapsed * 20.0)
	var lit: float = float(_notes) / float(HITS)
	ArcaneInk.ring(ci, Vector2.ZERO, 17.0, Color(VfxArcane.HOLY[1] as Color, 0.45 + 0.4 * lit), 2, 8, frame / 2)
	ArcaneInk.ring(ci, Vector2.ZERO, radius, Color(VfxArcane.HOLY[2] as Color, 0.30), 1, 24, frame / 3)


## Cuatro voces de cristal alrededor de la cabeza: se encienden con los golpes y cantan juntas.
func _draw() -> void:
	var frame: int = int(elapsed * 20.0)
	var sing: float = clampf(1.0 - _since / 0.45, 0.0, 1.0)
	var fade: float = 1.0 if life - elapsed > 1.0 or frame % 4 < 2 else 0.35
	for i: int in range(HITS):
		var a: float = elapsed * 1.5 + TAU * float(i) / float(HITS)
		var d: float = 17.0 + 15.0 * sin(sing * PI)
		var p := Vector2(cos(a) * d, sin(a) * d * 0.4 - 26.0 + roundf(sin(elapsed * 5.0 + float(i) * 1.7)))
		_voice(p.round(), i < _notes or sing > 0.0, i, fade)


func _voice(p: Vector2, lit: bool, i: int, alpha: float) -> void:
	var glass: Color = [VfxArcane.GLASS[0], VfxArcane.GLASS[1], VfxArcane.GLASS[2], Color("#C2FFD8")][i] as Color
	VfxForge.px(self, p + Vector2(-3.0, -4.0), 6.0, 9.0, Color(VfxArcane.INK, alpha))
	VfxForge.px(self, p + Vector2(-4.0, -2.0), 8.0, 5.0, Color(VfxArcane.INK, alpha))
	VfxForge.px(self, p + Vector2(-2.0, -3.0), 4.0, 7.0, Color(glass if lit else glass.darkened(0.55), alpha))
	VfxForge.px(self, p + Vector2(-3.0, -1.0), 6.0, 3.0, Color(glass if lit else glass.darkened(0.55), alpha))
	# Ojos y boca: canta cuando está encendida
	for x: float in [-2.0, 1.0]:
		VfxForge.px(self, p + Vector2(x, -1.0), 1.0, 1.0, Color(VfxArcane.INK, alpha))
	VfxForge.px(self, p + Vector2(-1.0, 1.0), 2.0, 2.0 if lit and (int(elapsed * 10.0) + i) % 2 == 0 else 1.0, Color(VfxArcane.INK, alpha))
	if lit:
		VfxForge.px(self, p + Vector2(-1.0, -7.0), 2.0, 2.0, Color(VfxArcane.HOLY[0] as Color, alpha))
