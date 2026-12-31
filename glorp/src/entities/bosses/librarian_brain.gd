class_name LibrarianBrain
extends LateBrain
## Bibliotecario sin Fondo: cierra estanterías a los lados y barre el pasillo con hojas, lanza páginas
## que vuelven al libro, tacha renglones enteros (se lee entre líneas) y, en fase 2, archiva a su
## presa entre cuatro estanterías con una cruz de tinta que gira.

const WOOD := Color("#ffc070")
const INK := Color("#6f8cff")
const ROW: float = 25.0
const ROW_FUSE: float = 1.15
const ROW_REST: float = 0.28 # respiro entre un tachón y el siguiente
const CROSS_FUSE: float = 1.05
const ROOM: float = 78.0

var _page: Vector2 = Vector2.ZERO
var _reading: float = 0.0
var _odd: int = 0


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"shelves":
			# El pasillo va en horizontal o en vertical, según de dónde mire
			var along: Vector2 = Vector2(signf(dir.x), 0.0) if absf(dir.x) >= absf(dir.y) else Vector2(0.0, signf(dir.y))
			for s: float in [-1.0, 1.0]:
				wall("shelf", player_pos + along.orthogonal() * 42.0 * s, 0.0 if along.y == 0.0 else PI * 0.5, 118.0, 0.95, hit(2.2), 4.2, WOOD)
			for i: int in range(5 if boss._phase2 else 4):
				later(1.0 + 0.36 * float(i), "leaf", {"off": 0.11 if i % 2 == 0 else -0.11})
			call_help("ink_tome", 1, 2)
			boss.sfx("boss_librarian_shelves", -7.0)
		"pages":
			_flurry(dir.angle())
			later(0.75, "flurry")
			if boss._phase2:
				later(1.50, "flurry")
			boss._add_hazard(player_pos, 32.0, 0.95, hit(2.3), GameEnums.DamageType.DARK_MAGIC, INK, {})
		"redact":
			var waves: int = 3 if boss._phase2 else 2
			_page = player_pos
			_reading = 0.0
			_odd = 0
			begin_act((ROW_FUSE + ROW_REST) * float(waves))
			_strike()
			for i: int in range(1, waves):
				# El último tachón de la fase 2 va en vertical
				later((ROW_FUSE + ROW_REST) * float(i), "strike", {"turn": PI * 0.5 if i == 2 else 0.0})
		"archive":
			_page = boss.safe_spot(player_pos)
			for i: int in range(4):
				var a: float = PI * 0.5 * float(i)
				wall("shelf", _page + Vector2.from_angle(a) * ROOM, a + PI * 0.5, 100.0, 0.95, hit(2.2), 4.4, WOOD)
			begin_act(1.1 + CROSS_FUSE * 3.0)
			for i: int in range(3):
				later(1.05 + CROSS_FUSE * float(i), "cross", {"turn": PI * 0.25 * float((i + 1) % 2)})
			boss.sfx("boss_librarian_archive", -5.0)


# El anillo de hojas siempre deja a quien mira en un hueco: hiere al que se mueve sin mirar o a la vuelta.
func _flurry(aim: float) -> void:
	var n: int = 7
	for i: int in range(n):
		shot("page", Vector2.from_angle(aim + TAU * (float(i) + 0.5) / float(n)), 140.0, hit(1.0))
	boss.sfx("boss_pages", -7.0)


# Renglones alternos: los pares primero, luego los impares. Entre dos tachones cabe una persona.
func _strike() -> void:
	var d := Vector2.from_angle(_reading)
	var n: Vector2 = d.orthogonal()
	for k: int in range(-4, 5):
		if posmod(k, 2) != _odd:
			continue
		var s: float = 1.0 if posmod(k, 4) < 2 else -1.0
		band(_page + n * ROW * float(k) - d * 125.0 * s, d * s, 250.0, 10.0, ROW_FUSE, hit(2.0), GameEnums.DamageType.DARK_MAGIC, INK, {"linger": 0.22, "tick_damage": hit(0.8), "shake": 2.6, "row": true})
	_odd = 1 - _odd
	boss.sfx("boss_librarian_redact", -6.0)


func _cross(turn: float) -> void:
	boss.sfx("boss_librarian_cross", -7.0)
	for k: int in range(2):
		var d := Vector2.from_angle(turn + PI * 0.5 * float(k))
		band(_page - d * 98.0, d, 196.0, 14.0, CROSS_FUSE, hit(2.4), GameEnums.DamageType.DARK_MAGIC, INK, {"shake": 3.0, "row": true})


func run_action(act: Dictionary, player: Node2D) -> void:
	match str(act["kind"]):
		"leaf":
			shot("leaf", boss.aim_at(player).rotated(float(act["off"])), 132.0 if boss._phase2 else 120.0, hit(0.9))
			boss.sfx("boss_librarian_leaf", -8.0)
		"flurry":
			_flurry(boss.aim_at(player).angle())
		"strike":
			if float(act["turn"]) != 0.0 and player != null:
				_page = player.global_position
				_odd = 0
			_reading = float(act["turn"])
			_strike()
		"cross":
			_cross(float(act["turn"]))


func on_blast(blown: Array[Dictionary]) -> void:
	for h: Dictionary in blown:
		if h.has("solid"):
			boss.sfx("boss_shelf", -3.0)
			return
	boss.sfx("boss_ink", -6.0)


func on_phase_two() -> void:
	call_help("ink_tome", 2, 3)
