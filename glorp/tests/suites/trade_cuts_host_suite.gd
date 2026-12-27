extends RefCounted
## Comercio: cortes tras cada mensaje, anfitrión e invitado (ver trade_sim.gd).


func run(_tree: SceneTree, check: Callable) -> void:
	var sim: GDScript = load("res://tests/tools/trade_sim.gd")
	sim.call("cuts", [1, 2], ["corte", "cierre brusco"], check)
	sim.call("cuts", [1, 2], ["anfitrión fuera", "anfitrión muerto"], check)
