class_name EndlessStep
extends SkillEntity
## Paso de la Muerte: durante unos segundos los Impulsos se recargan casi al instante y marcan a los
## enemigos que cruzan. Al acabar, cada marca estalla. Con maestría salpican alrededor.

const GROUP: String = "endless_steps"
const TIME: float = 3.0
const RECHARGE: float = 0.35
const TOUCH: float = 15.0
const MARKS_MAX: int = 4
const SPLASH: float = 0.40
const SPLASH_RADIUS: float = 40.0

var charges: int = 4
var damage: float = 18.0
var mastered: bool = false
## Marcas para dibujar y para la red: x, y del mundo y cuántas.
var net_marks: PackedFloat32Array = PackedFloat32Array()

var _marks: Dictionary = {}
var _dashing: bool = false
var _crossed: Dictionary = {}
var _last: Vector2 = Vector2.ZERO


func _start() -> void:
	add_to_group(GROUP)
	UnderPaint.attach(self)
	_follow()
	_last = global_position


func _follow() -> void:
	var player: Player = player_node()
	if player != null:
		global_position = player.global_position


## Avisa PlayerPassives al empezar cada Impulso.
func note_dash(player: Player) -> void:
	if charges <= 0:
		return
	charges -= 1
	_dashing = true
	_crossed.clear()
	_last = player.global_position
	player.hasten_dash(RECHARGE)
	NinjaSkills.shade(player, player.global_position, "jade")
	SoundManager.play_sfx("sk_step_dash", 0.12, -8.0)


func _step(_delta: float) -> void:
	_follow()
	var player: Player = player_node()
	if player == null:
		return
	if _dashing:
		_cross(_last, global_position)
		if not player.is_dashing():
			_dashing = false
	_last = global_position
	var flat := PackedFloat32Array()
	for id: int in _marks.keys():
		var m: Dictionary = _marks[id]
		if SkillContext.is_alive(m["node"]):
			var at: Vector2 = (m["node"] as Node2D).global_position
			flat.append_array([at.x, at.y, float(m["count"])])
		else:
			_marks.erase(id)
	net_marks = flat
	if charges <= 0 and not _dashing:
		life = minf(life, elapsed + 0.35)


func _cross(from: Vector2, to: Vector2) -> void:
	Scenery.line(from, to, TOUCH)
	for enemy: Node2D in enemies_around((from + to) * 0.5, from.distance_to(to) * 0.5 + TOUCH):
		var id: int = enemy.get_instance_id()
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if _crossed.has(id) or c.distance_to(enemy.global_position) > TOUCH + (SkillContext.BOSS_PAD if enemy.is_in_group("boss") else SkillContext.PAD):
			continue
		_crossed[id] = true
		var m: Dictionary = _marks.get_or_add(id, {"node": enemy, "count": 0})
		m["count"] = mini(MARKS_MAX, int(m["count"]) + 1)
		VfxForge.play("slash", enemy.global_position + Vector2(0.0, -7.0), {"aim": (to - from).normalized(), "ramp": "jade", "radius": 13.0, "life": 0.2})


func _finish() -> void:
	var struck: Array[Node2D] = []
	var counts: Array[int] = []
	for id: int in _marks:
		if SkillContext.is_alive(_marks[id]["node"]):
			struck.append(_marks[id]["node"])
			counts.append(int(_marks[id]["count"]))
	if struck.is_empty():
		return
	SoundManager.play_sfx("sk_step_end", 0.05, -5.0)
	shake(3.0)
	for i: int in range(struck.size()):
		if not SkillContext.is_alive(struck[i]):
			continue
		var at: Vector2 = struck[i].global_position
		var dmg: float = damage * float(counts[i])
		VfxForge.play("cross", at + Vector2(0.0, -8.0), {"ramp": "violet" if mastered else "jade", "radius": 11.0 + 3.0 * float(counts[i]), "life": 0.34})
		LightField.flash(self, at, 50.0, Color("#48e59b"), 0.2)
		strike(struck[i], dmg, GameEnums.DamageType.PHYSICAL)
		if mastered:
			VfxForge.play("shock", at, {"ramp": "violet", "radius": SPLASH_RADIUS, "life": 0.26, "ground": true})
			for other: Node2D in enemies_around(at, SPLASH_RADIUS):
				if other != struck[i]:
					strike(other, dmg * SPLASH, GameEnums.DamageType.PHYSICAL)


func draw_under(ci: CanvasItem) -> void:
	VfxForge.draw_sigil(ci, 17.0, VfxForge.RAMPS["jade"], int(elapsed * 24.0), 0.75)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	# Un kunai girando por cada Impulso que queda
	for i: int in range(charges):
		var a: float = elapsed * 4.0 + TAU * float(i) / float(maxi(1, charges))
		var p := Vector2(cos(a) * 15.0, sin(a) * 6.0 - 9.0)
		VfxForge.line(self, p, p - Vector2(-sin(a), cos(a) * 0.4) * 7.0, 2.0, Color("#1a6b4a", 0.7))
		VfxForge.px(self, p - Vector2(2.0, 2.0), 5.0, 5.0, VfxForge.INK)
		VfxForge.px(self, p - Vector2(1.0, 1.0), 3.0, 3.0, Color("#e0ffec") if (frame + i) % 6 == 0 else Color("#48e59b"))
	for i: int in range(0, net_marks.size() - 2, 3):
		var at: Vector2 = Vector2(net_marks[i], net_marks[i + 1]) - global_position + Vector2(0.0, -30.0)
		var count: int = int(net_marks[i + 2])
		for k: int in range(count):
			var x: float = (float(k) - float(count - 1) * 0.5) * 6.0
			VfxForge.line(self, at + Vector2(x - 2.0, 3.0), at + Vector2(x + 2.0, -3.0), 4.0, VfxForge.INK)
			VfxForge.line(self, at + Vector2(x - 2.0, 3.0), at + Vector2(x + 2.0, -3.0), 2.0, Color("#b46bff") if mastered else Color("#48e59b"))
