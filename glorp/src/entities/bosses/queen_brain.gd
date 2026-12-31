class_name QueenBrain
extends LateBrain
## Reina de Ámbar: charcos de miel que frenan, un panal entero que estalla por celdas (siempre hay una
## de cada tres a salvo), avispas y aguijones, y en fase 2 tres pasadas en vuelo.

const HONEY := Color("#ffb42e")
const CELL := Color("#ff8a2a")
const SWOOP := Color("#ff5a3c")
const CELL_R: float = 25.0
const CELL_FUSE: float = 1.0
const SLOW: float = 0.55
const MAX_POOLS: int = 7
const LANE_FUSE: float = 0.82
const LANE_TIME: float = 0.24

var _comb: Vector2 = Vector2.ZERO
var _safe: int = 0
var _fly_from: Vector2 = Vector2.ZERO
var _fly_to: Vector2 = Vector2.ZERO
var _fly_time: float = -1.0
var _lanes: int = 0


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"honey":
			boss.sfx("boss_queen_pour", -7.0)
			_pool(player_pos)
			for i: int in range(4 if boss._phase2 else 3):
				_pool(player_pos + Vector2.from_angle(dir.angle() + PI * 0.5 + TAU * float(i) / (4.0 if boss._phase2 else 3.0)) * randf_range(54.0, 78.0))
			# Mientras cae la miel, dos aguijonazos
			for i: int in range(3 if boss._phase2 else 2):
				later(0.75 + 0.42 * float(i), "sting", {"off": 0.0})
		"comb":
			var waves: int = 3 if boss._phase2 else 2
			_comb = player_pos
			_safe = 1 + randi() % 2
			begin_act(CELL_FUSE * float(waves))
			_cells()
			for i: int in range(1, waves):
				later(CELL_FUSE * float(i), "cells")
		"swarm":
			call_help("amber_wasp", 2 if boss._phase2 else 1, 3 if boss._phase2 else 2)
			# Parejas que te encuadran y, detrás, uno al centro
			for i: int in range(4 if boss._phase2 else 3):
				later(0.46 * float(i), "sting", {"off": 0.20})
				later(0.46 * float(i), "sting", {"off": -0.20})
				later(0.46 * float(i) + 0.23, "sting", {"off": 0.0})
			boss.sfx("boss_buzz", -7.0)
		"flight":
			_lanes = 3
			begin_act(float(_lanes) * (LANE_FUSE + LANE_TIME) + 0.1)
			_lane(dir, player_pos)


func _pool(at: Vector2) -> void:
	var pools: int = 0
	for list: Array[Dictionary] in [boss._layer.zones, boss._layer.warnings]:
		pools += list.filter(func(h: Dictionary) -> bool: return h.has("slow")).size()
	if pools < MAX_POOLS and _open(at):
		boss._add_hazard(at, 27.0, 0.88, hit(1.7), GameEnums.DamageType.PHYSICAL, HONEY, {"linger": 4.6, "tick_damage": 0.0, "slow": SLOW, "shake": 1.6})


# Panal de 19 celdas en tres colores: en cada tanda estallan dos y el tercero es el refugio, que
# siempre toca a la celda que acaba de ser segura.
func _cells() -> void:
	for q: int in range(-2, 3):
		for r: int in range(-2, 3):
			if absi(q + r) > 2 or posmod(q - r, 3) == _safe:
				continue
			var at: Vector2 = _comb + Vector2(sqrt(3.0) * (float(q) + float(r) * 0.5), 1.5 * float(r)) * CELL_R
			if _open(at):
				boss._add_hazard(at, CELL_R, CELL_FUSE, hit(2.2), GameEnums.DamageType.PHYSICAL, CELL, {"shape": "hex", "shake": 2.6, "cell": true})
	_safe = posmod(_safe + (1 if randf() < 0.5 else 2), 3)
	boss.sfx("boss_queen_comb", -8.0)


func _lane(dir: Vector2, player_pos: Vector2) -> void:
	_lanes -= 1
	_fly_from = boss.global_position
	_fly_to = boss.safe_spot(player_pos + dir * 62.0)
	if _fly_from.distance_to(_fly_to) < 40.0:
		_fly_to = boss.safe_spot(_fly_from + dir * 80.0)
	var path: Vector2 = _fly_to - _fly_from
	if path.length() < 12.0:
		path = dir * 12.0
	band(_fly_from, path.normalized(), path.length(), 17.0, LANE_FUSE, hit(2.6), GameEnums.DamageType.PHYSICAL, SWOOP, {"lane": true, "shake": 3.6})
	boss.sfx("boss_queen_flight", -7.0)


func act_step(delta: float, player: Node2D) -> void:
	if _fly_time < 0.0:
		return
	_fly_time += delta
	boss.global_position = _fly_from.lerp(_fly_to, clampf(_fly_time / LANE_TIME, 0.0, 1.0))
	boss.leave_ghost(boss.aura_now(), 0.22)
	if _fly_time >= LANE_TIME:
		_fly_time = -1.0
		if _lanes > 0 and player != null:
			_lane(boss.aim_at(player), player.global_position)


func run_action(act: Dictionary, player: Node2D) -> void:
	if str(act["kind"]) == "cells":
		_cells()
		return
	shot("sting", boss.aim_at(player).rotated(float(act["off"])), 146.0 if boss._phase2 else 132.0, hit(1.0))
	boss.sfx("boss_queen_sting", -9.0)


func on_blast(blown: Array[Dictionary]) -> void:
	for h: Dictionary in blown:
		if h.has("lane"):
			_fly_time = 0.0
			boss.sfx("boss_queen_swoop", -4.0)
			_pool(_fly_from.lerp(_fly_to, 0.5))
			return
	boss.sfx("boss_queen_cells" if blown[0].has("cell") else "boss_honey", -6.0)


func on_phase_two() -> void:
	call_help("amber_wasp", 2, 3)
