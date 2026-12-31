class_name ScorpionBrain
extends LateBrain
## Escorpión de Vidrio: abre un surco bajo la arena y emerge al final; su aguijón lanza un rayo de luz
## que rebota en los cristales que va dejando (el aviso ya enseña el recorrido entero), escupe
## esquirlas que también rebotan y, en fase 2, encierra a su presa entre espejos.

const GLASS := Color("#4ff0dc")
const HEAT := Color("#ff6a8e")
const FURROW_STEP: float = 30.0
const FURROW_FUSE: float = 0.78
const FURROW_LAG: float = 0.10
const BEAM_FUSE: float = 0.80
const BEAM_HALF: float = 7.0

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _dig_time: float = 0.0
var _dig_total: float = 0.0


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"burrow":
			_burrow(dir, player_pos)
		"lance":
			var count: int = 3 if boss._phase2 else 2
			begin_act(BEAM_FUSE + 0.62 * float(count - 1))
			_lance(dir)
			for i: int in range(1, count):
				later(0.62 * float(i), "lance")
		"shards":
			# Un cristal a la espalda de la presa: lo que no acierta, vuelve
			wall("glass", player_pos + dir * 56.0, dir.angle() + PI * 0.5, 46.0, 0.80, hit(1.5), 6.0, GLASS)
			for i: int in range(4 if boss._phase2 else 3):
				later(0.30 * float(i), "fan", {"count": 3 if i % 2 == 0 else 4 if boss._phase2 else 2})
		"prism":
			_prism(player_pos)


# El surco es el aviso: una hilera de estallidos que corre hasta donde va a salir.
func _burrow(dir: Vector2, player_pos: Vector2) -> void:
	_from = boss.global_position
	_to = boss.safe_spot(player_pos + dir * 40.0)
	if _from.distance_to(_to) < 60.0:
		_to = boss.safe_spot(_from + dir * 90.0)
	var gap: float = _from.distance_to(_to)
	var steps: int = clampi(ceili(gap / FURROW_STEP) - 1, 1, 9)
	for i: int in range(steps):
		boss._add_hazard(_from.lerp(_to, float(i + 1) / float(steps + 1)), 21.0, FURROW_FUSE + FURROW_LAG * float(i), hit(2.0), GameEnums.DamageType.PHYSICAL, GLASS, {"shake": 1.6})
	_dig_total = FURROW_FUSE + FURROW_LAG * float(steps) + 0.12
	_dig_time = 0.0
	boss._add_hazard(_to, 38.0, _dig_total, hit(2.7), GameEnums.DamageType.PHYSICAL, GLASS, {"emerge": true, "shake": 4.8})
	begin_act(_dig_total + 0.05)
	boss.sfx("boss_burrow", -4.0)
	boss.wave(Color("#ffd9b8"), 30.0)


func act_step(delta: float, _player: Node2D) -> void:
	if _dig_total <= 0.0:
		return
	_dig_time += delta
	# Viaja por debajo al paso de los estallidos
	var u: float = clampf((_dig_time - FURROW_FUSE) / maxf(0.01, _dig_total - FURROW_FUSE), 0.0, 1.0)
	boss.global_position = _from.lerp(_to, u)


# Desde donde emerge, los cristales se abren en abanico: cortan el paso, nunca lo cierran.
func _bloom() -> void:
	var player: Node2D = boss.get_player()
	var face: float = boss.aim_at(player).angle()
	var n: int = 3 if boss._phase2 else 2
	for i: int in range(n):
		var a: float = face + PI / float(n) + TAU * float(i) / float(n)
		wall("glass", _to + Vector2.from_angle(a) * 60.0, a + PI * 0.5, 44.0, 0.75, hit(1.5), 6.5, GLASS)


## Recorrido de un rayo de luz: tramos [desde, dirección, largo], con hasta `bounces` reflejos.
func light_path(from: Vector2, dir: Vector2, reach: float, bounces: int) -> Array:
	var out: Array = []
	var panes: Array = walls()
	var at: Vector2 = from
	var d: Vector2 = dir
	var left: float = reach
	for k: int in range(bounces + 1):
		var end: Vector2 = at + d * left
		var normal: Vector2 = Vector2.ZERO
		for pane: Array in panes:
			var x: Dictionary = BossWall.cross(at + d * 2.0, end, pane[0], pane[1])
			if not x.is_empty():
				end = x["at"]
				normal = x["normal"]
		# La piedra no refleja: ahí se acaba
		var free: float = 0.0
		var span: float = at.distance_to(end)
		while free < span and _open(at + d * minf(span, free + 8.0)):
			free += 8.0
		if free < span:
			end = at + d * free
			normal = Vector2.ZERO
		span = at.distance_to(end)
		if span >= 14.0:
			out.append([at, d, span])
		if normal == Vector2.ZERO:
			break
		left -= span
		if left < 24.0:
			break
		d = d.bounce(normal)
		at = end + d
	return out


func _lance(dir: Vector2) -> void:
	for leg: Array in light_path(boss.global_position + dir * 14.0, dir, 330.0, 3):
		band(leg[0], leg[1], leg[2], BEAM_HALF, BEAM_FUSE, hit(2.3), GameEnums.DamageType.WHITE_MAGIC, HEAT, {"shake": 2.4, "beam": true})
	boss.sfx("boss_scorpion_lance", -8.0)


# Tres espejos a la espalda y a los lados de la presa, con hueco entre ellos y todo el frente
# abierto; los rayos entran por ahí y se cruzan dentro.
func _prism(player_pos: Vector2) -> void:
	boss.sfx("boss_scorpion_mirrors", -6.0)
	var c: Vector2 = boss.safe_spot(player_pos)
	var turn: float = boss.aim_at(boss.get_player()).angle() + (0.22 if randf() < 0.5 else -0.22)
	for off: float in [0.0, 1.35, -1.35]:
		wall("glass", c + Vector2.from_angle(turn + off) * 70.0, turn + off + PI * 0.5, 66.0, 0.85, hit(1.6), 5.5, GLASS)
	begin_act(1.0 + 0.7 * 2.0 + BEAM_FUSE)
	for i: int in range(3):
		later(1.0 + 0.7 * float(i), "lance", {"off": [0.16, -0.16, 0.0][i]})


func run_action(act: Dictionary, player: Node2D) -> void:
	var dir: Vector2 = boss.aim_at(player)
	match str(act["kind"]):
		"lance":
			_lance(dir.rotated(float(act.get("off", 0.0))))
		"fan":
			var count: int = int(act["count"])
			for i: int in range(count):
				shot("glass", dir.rotated((float(i) - float(count - 1) * 0.5) * 0.34), 128.0 if boss._phase2 else 116.0, hit(1.0))
			boss.sfx("boss_scorpion_shards", -8.0)


func on_blast(blown: Array[Dictionary]) -> void:
	for h: Dictionary in blown:
		if h.has("emerge"):
			boss.global_position = _to
			_dig_total = 0.0
			boss.sfx("boss_scorpion_emerge", -3.0)
			_bloom()
		elif h.has("beam"):
			boss.sfx("boss_scorpion_beam", -8.0)
			return
		else:
			boss.sfx("boss_glass", -7.0)


func on_phase_two() -> void:
	call_help("glass_scarab", 2, 2)
