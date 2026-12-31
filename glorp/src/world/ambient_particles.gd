class_name AmbientParticles
extends Node2D
## Lo que flota en el aire de cada zona: brasas, copos, esporas, luciérnagas, polvo. Píxeles enteros,
## con peso propio y rachas de viento que los empujan a todos a la vez.

## Por tipo de zona, capas de [cuántas, colores, velocidad mínima, máxima, vaivén, tamaño máximo,
## opacidad, brillo]. Brillo: "calm" respira, "blink" parpadea como una chispa, "firefly" se enciende
## a ratos y "steady" no cambia.
const LAYERS: Dictionary = {
	GameEnums.ZoneType.HUB: [
		[30, [Color("#FFF3A8"), Color("#FFD966")], Vector2(-5, -14), Vector2(5, -6), 5.0, 2, 0.6, "calm"],
	],
	GameEnums.ZoneType.OVERWORLD: [
		[24, [Color("#42F5E6"), Color("#7CFF9E"), Color("#8EE8D8")], Vector2(5, -8), Vector2(14, 5), 9.0, 2, 0.55, "calm"],
		[10, [Color("#FFB84D"), Color("#ffe0a0")], Vector2(-6, -6), Vector2(6, 4), 14.0, 1, 0.9, "firefly"],
	],
	GameEnums.ZoneType.ASHEN_FOUNDRY: [
		[28, [Color("#FFB347"), Color("#FF6B2E"), Color("#FF3D1F")], Vector2(-10, -46), Vector2(14, -18), 9.0, 2, 0.85, "blink"],
		[14, [Color("#8A7C78"), Color("#5c5250")], Vector2(-4, 5), Vector2(8, 14), 7.0, 2, 0.45, "steady"],
	],
	GameEnums.ZoneType.CRYSTAL_GLACIER: [
		[34, [Color("#E8FAFF"), Color("#A6F0FF")], Vector2(-14, 9), Vector2(-3, 24), 11.0, 2, 0.75, "steady"],
		[8, [Color("#63C5FF"), Color("#C4B5FD")], Vector2(-6, 2), Vector2(2, 8), 6.0, 1, 0.9, "blink"],
	],
	GameEnums.ZoneType.VOLT_MARSH: [
		[20, [Color("#C8F046"), Color("#F6FFD0"), Color("#8FBF3A")], Vector2(-9, -7), Vector2(9, 5), 15.0, 2, 0.9, "firefly"],
		[14, [Color("#5FD0B0"), Color("#7aa878")], Vector2(-4, -5), Vector2(6, 1), 6.0, 1, 0.4, "calm"],
	],
	GameEnums.ZoneType.BONE_CLOCKWORK: [
		[28, [Color("#E8D9B0"), Color("#C9B78C"), Color("#A8987A")], Vector2(-5, 5), Vector2(5, 13), 5.0, 1, 0.42, "steady"],
		[8, [Color("#FFB347")], Vector2(-5, -26), Vector2(5, -12), 7.0, 1, 0.75, "blink"],
	],
	GameEnums.ZoneType.ASHFROST_PASS: [
		[30, [Color("#CFE6F5"), Color("#8EA8BC"), Color("#B8C4CE")], Vector2(-18, 8), Vector2(-6, 20), 8.0, 2, 0.55, "steady"],
		[8, [Color("#FF8844"), Color("#ffb060")], Vector2(-10, -28), Vector2(-2, -14), 10.0, 1, 0.85, "blink"],
	],
	GameEnums.ZoneType.DROWNED_RAILS: [
		[24, [Color("#6FC2A8"), Color("#A8D8C8"), Color("#4B7C78")], Vector2(4, -4), Vector2(12, 3), 9.0, 2, 0.40, "calm"],
		[8, [Color("#E8B85A")], Vector2(-5, -5), Vector2(5, 3), 14.0, 1, 0.8, "firefly"],
	],
	GameEnums.ZoneType.GLASS_DUNES: [
		[34, [Color("#E8C0A8"), Color("#C89888"), Color("#F0D4B8")], Vector2(26, 0), Vector2(54, 8), 5.0, 1, 0.45, "steady"],
		[12, [Color("#7CF0E4"), Color("#D8FFF6")], Vector2(2, -4), Vector2(12, 3), 4.0, 1, 0.75, "blink"],
	],
	GameEnums.ZoneType.AMBER_HIVE: [
		[20, [Color("#FFC848"), Color("#E89A28"), Color("#FFE690")], Vector2(-5, -8), Vector2(5, 2), 8.0, 2, 0.55, "calm"],
		[12, [Color("#FFD66A")], Vector2(-14, -6), Vector2(14, 6), 22.0, 1, 0.7, "firefly"],
	],
	GameEnums.ZoneType.ENDLESS_ARCHIVE: [
		[20, [Color("#E6D8B4"), Color("#C4B896")], Vector2(-6, 8), Vector2(6, 16), 14.0, 2, 0.50, "steady"],
		[14, [Color("#5A6CC8"), Color("#8FA8FF")], Vector2(-4, -10), Vector2(4, -3), 6.0, 1, 0.60, "calm"],
	],
	GameEnums.ZoneType.DUNGEON_BOSS: [
		[20, [Color("#E28EFF"), Color("#B46BFF")], Vector2(-12, -34), Vector2(12, -14), 10.0, 2, 0.75, "calm"],
		[16, [Color("#42F5E6"), Color("#AFFFF8")], Vector2(-10, -26), Vector2(10, -9), 6.0, 1, 0.8, "blink"],
	],
}
const STEP: float = 1.0 / 30.0


class Mote:
	extends RefCounted

	var at: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var drift: Vector2 = Vector2.ZERO
	var color: Color = Color.WHITE
	var alpha: float = 0.5
	var size: int = 1
	var sway: float = 5.0
	var phase: float = 0.0
	var pace: float = 1.0
	var mode: String = "calm"


var _motes: Array[Mote] = []
var _center: Vector2 = Vector2.ZERO
var _bounds: Vector2 = Vector2(520.0, 320.0)
var _time: float = 0.0
var _clock: float = 0.0


func _init() -> void:
	z_index = 18


func set_view(center: Vector2, view_size: Vector2) -> void:
	_center = center
	if view_size.x > 16.0 and view_size.y > 16.0:
		_bounds = view_size + Vector2(64.0, 64.0)


func configure(zone_type: int, view_center: Vector2, view_size: Vector2) -> void:
	set_view(view_center, view_size)
	_motes.clear()
	for layer: Array in LAYERS.get(zone_type, LAYERS[GameEnums.ZoneType.HUB]):
		var colors: Array = layer[1]
		var slow: Vector2 = layer[2]
		var fast: Vector2 = layer[3]
		for i: int in range(int(layer[0])):
			var m := Mote.new()
			m.at = _center + Vector2(randf_range(-0.5, 0.5) * _bounds.x, randf_range(-0.5, 0.5) * _bounds.y)
			m.drift = Vector2(randf_range(slow.x, fast.x), randf_range(slow.y, fast.y))
			m.vel = m.drift
			m.color = colors[i % colors.size()]
			m.sway = float(layer[4])
			m.size = 1 if i % 3 != 0 else int(layer[5])
			m.alpha = float(layer[6]) * randf_range(0.6, 1.0)
			m.phase = randf() * TAU
			m.pace = randf_range(0.7, 1.3)
			m.mode = str(layer[7])
			_motes.append(m)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	if _clock < STEP or _motes.is_empty():
		return
	var dt: float = minf(_clock, 0.1)
	_clock = 0.0
	_time += dt
	# Racha: casi siempre nada, y de vez en cuando empuja a todas
	var gust: float = maxf(0.0, sin(_time * 0.31) * sin(_time * 0.77 + 1.0) - 0.35) * 46.0
	var low: Vector2 = _center - _bounds * 0.5
	for m: Mote in _motes:
		var want: Vector2 = m.drift + Vector2(sin(_time * 1.4 * m.pace + m.phase) * m.sway + gust * m.pace, cos(_time * 1.1 * m.pace + m.phase) * m.sway * 0.35)
		m.vel = m.vel.lerp(want, minf(1.0, dt * 2.5)) # las más lentas tardan en seguir al viento
		m.at += m.vel * dt
		m.at.x = low.x + fposmod(m.at.x - low.x, _bounds.x)
		m.at.y = low.y + fposmod(m.at.y - low.y, _bounds.y)
	queue_redraw()


func _draw() -> void:
	for m: Mote in _motes:
		var glow: float = 1.0
		match m.mode:
			"calm":
				glow = 0.55 + 0.45 * sin(_time * 2.6 * m.pace + m.phase)
			"blink":
				glow = 0.35 if sin(_time * 13.0 * m.pace + m.phase) < 0.0 else 1.0
			"firefly":
				glow = clampf(sin(_time * 1.5 * m.pace + m.phase) * 2.2 - 0.7, 0.0, 1.0)
		var a: float = m.alpha * glow
		if a < 0.05:
			continue
		var p: Vector2 = m.at.round()
		var s: float = float(m.size)
		if m.mode == "firefly" or (m.mode == "calm" and m.size > 1):
			# Cruz tenue alrededor: brillo sin círculos suavizados
			draw_rect(Rect2(p.x - 1.0, p.y, s + 2.0, s), Color(m.color, a * 0.28))
			draw_rect(Rect2(p.x, p.y - 1.0, s, s + 2.0), Color(m.color, a * 0.28))
		if m.mode == "blink" and m.drift.y < -10.0:
			draw_rect(Rect2(p.x - signf(m.vel.x), p.y + s, 1.0, 1.0), Color(m.color, a * 0.45))
		draw_rect(Rect2(p, Vector2(s, s)), Color(m.color, a))
