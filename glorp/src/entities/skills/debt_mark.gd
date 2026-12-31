class_name DebtMark
extends SkillEntity
## Pagaré del Abismo: cobra al vencer (o al morir el deudor) el daño acumulado.

const JUMP_RANGE: float = 120.0

var target: Node2D = null
var radius: float = 52.0
var damage: float = 20.0
var ratio: float = 0.35
## Maestría: veces que el pagaré puede pasar a otro enemigo si muere el deudor.
var jumps: int = 0
## Deuda heredada del deudor anterior.
var inherited: float = 0.0

var _hp: float = 0.0
var _y: float = -46.0
var _stored: float = 0.0


func _start() -> void:
	process_physics_priority = 10
	_hp = float(target.get("hp"))
	_stored = inherited
	_y = scroll_y(target)
	(target.get("status") as StatusEffects).apply_curse("debt", 0.0, life)
	UnderPaint.attach(self)


## Altura del pergamino: por encima de la barra de vida y de la fila de maldiciones.
static func scroll_y(foe: Node2D) -> float:
	return (float(foe.call("_bar_y")) if foe.has_method("_bar_y") else (-48.0 if foe.is_in_group("boss") else -34.0)) - 20.0


func _step(_delta: float) -> void:
	var alive: bool = SkillContext.is_alive(target)
	var now: float = float(target.get("hp")) if alive else 0.0
	_stored += maxf(0.0, _hp - now)
	_hp = now
	if alive:
		global_position = target.global_position
	else:
		elapsed = life


func _finish() -> void:
	var defaulted: bool = not SkillContext.is_alive(target)
	var dmg: float = damage + _stored * ratio
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		strike_direct(enemy, dmg, GameEnums.DamageType.DARK_MAGIC, false)
	VfxArcane.play(self, "debt_pay", global_position, {"radius": radius})
	shake(3.0)
	SoundManager.play_sfx("sk_debt_pay", 0.06, -4.5)
	if defaulted and jumps > 0:
		_pass_on()


## Maestría: el siguiente deudor hereda la mitad de la deuda.
func _pass_on() -> void:
	var heir: Node2D = SkillContext.nearest_enemy(get_tree(), global_position, JUMP_RANGE)
	if heir == null:
		return
	var m := DebtMark.new()
	m.life = life
	m.target = heir
	m.damage = damage
	m.ratio = ratio
	m.jumps = jumps - 1
	m.inherited = _stored * 0.5
	m.position = heir.global_position
	get_parent().add_child(m)
	VfxArcane.play(self, "debt_fly", global_position, {"to": heir.global_position - global_position})


func draw_under(ci: CanvasItem) -> void:
	var left: float = clampf(1.0 - elapsed / life, 0.02, 1.0)
	# Reloj de la deuda: el aro se consume; al final parpadea
	var hot: bool = left < 0.25 and int(elapsed * 10.0) % 2 == 0
	ArcaneInk.ring(ci, Vector2.ZERO, 15.0, Color(VfxArcane.VOID[3] as Color, 0.9), 2)
	ArcaneInk.arc(ci, Vector2.ZERO, 15.0, -PI * 0.5, -PI * 0.5 + TAU * left, (VfxArcane.BLOOD[0] if hot else VfxArcane.BLOOD[1]) as Color, 2)
	for i: int in range(4):
		var d := Vector2.from_angle(PI * 0.5 * float(i))
		d.y *= ArcaneInk.SQ
		ArcaneInk.dot(ci, d * 19.0, 3.0, VfxArcane.VOID[1] as Color)
	if hot:
		ArcaneInk.ring(ci, Vector2.ZERO, radius, Color(VfxArcane.BLOOD[1] as Color, 0.7), 2, 20, int(elapsed * 10.0))


func _draw() -> void:
	if elapsed < 0.34 and inherited <= 0.0:
		return  # Mientras se firma lo dibuja VfxArcane "debt_sign"
	var debt: float = clampf(_stored / maxf(1.0, damage * 4.0), 0.0, 1.0)
	var p := Vector2(0.0, _y + roundf(sin(elapsed * 4.0) * 1.5))
	# La deuda acumulada arde alrededor del pergamino
	var flames: int = int(debt * 8.0)
	for i: int in range(flames):
		var ph: float = fposmod(floorf(elapsed * 15.0) / 15.0 * 1.6 + float(i) * 0.37, 1.0)
		ArcaneInk.dot(self, p + Vector2(-7.0 + 2.0 * float(i), 4.0 - 14.0 * ph), 4.0 - 3.0 * ph, VfxArcane.BLOOD[1 + int(ph * 2.9)] as Color)
	ArcaneInk.stamp(self, "scroll", p, 0.0, Color.WHITE.lerp(Color(1.5, 0.7, 1.1), debt * 0.8))
	for i: int in range(jumps):
		ArcaneInk.stamp(self, "paper", p + Vector2(10.0 + 4.0 * float(i), -3.0 + 3.0 * float(i)))
