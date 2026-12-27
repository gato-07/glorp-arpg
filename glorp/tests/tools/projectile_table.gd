extends SceneTree
## Tabla de velocidades antes/después de ProjectileTuning.
## godot --headless --path . --script res://tests/tools/projectile_table.gd

# [nombre, velocidad que pide quien dispara, duración, sprite, del jugador]
const SHOTS: Array = [
	["Shuriken", 260.0, 0.95, "proj_shuriken", true],
	["Arma mágica (arcano)", 245.0, 0.95, "proj_arcane", true],
	["Arma sagrada", 245.0, 0.95, "proj_holy", true],
	["Arma oscura", 245.0, 0.95, "proj_void", true],
	["Arma tech", 245.0, 0.95, "proj_tech", true],
	["Ballesta", 245.0, 0.95, "proj_bolt", true],
	["Pistola", 620.0, 0.38, "proj_bullet", true],
	["Rifle", 820.0, 0.42, "proj_slug", true],
	["Escopeta (perdigón)", 540.0, 0.22, "proj_pellet", true],
	["Cañón", 330.0, 0.62, "proj_cannonball", true],
	["Bumerán (ida)", 218.0, 0.36, "proj_boomerang", true],
	["Torreta", 225.0, 0.9, "proj_tech", true],
	["Dron avispa", 230.0, 0.9, "proj_tech", true],
	["Clérigo: orbe sagrado", 195.0, 0.85, "proj_holy", true],
	["Mago: proyectil arcano", 265.0, 0.80, "proj_arcane", true],
	["Brujo: proyectil oscuro", 240.0, 0.85, "proj_void", true],
	["Ninja: abanico shuriken", 265.0, 0.85, "proj_shuriken", true],
	["Acólito del vacío", 112.0, 1.8, "proj_void", false],
	["Dron de bobina", 156.0, 1.8, "proj_tech", false],
	["Jefe: el más lento", 92.0, 2.6, "proj_magma", false],
	["Jefe: abanico típico", 108.0, 2.6, "proj_void", false],
	["Jefe: el más rápido", 158.0, 2.6, "proj_arcane", false],
]


func _init() -> void:
	print("Jugador: 115 px/s sin equipo, ~155 con equipo medio, 210 de tope. t120 = segundos en cubrir 120 px.")
	print("%-26s | antes          | después t1       | después t6       | t6 y jugador a 210 | alcance" % "Proyectil")
	for s: Array in SHOTS:
		var cells: PackedStringArray = []
		for c: Array in [[1, 115.0], [6, 155.0], [6, 210.0]]:
			var v: float = ProjectileTuning.tuned_speed(s[1], s[4], s[3], c[0], c[1])
			cells.append("%3.0f px/s %.2f s" % [v, 120.0 / v])
		print("%-26s | %3.0f px/s %.2f s | %s | %s | %s | %.0f px" % [s[0], s[1], 120.0 / float(s[1]), cells[0], cells[1], cells[2], float(s[1]) * float(s[2])])
	quit()
