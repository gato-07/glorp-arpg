extends RefCounted
## Comercio: cortes tras cada mensaje, entre dos invitados (ver trade_sim.gd).


func run(_tree: SceneTree, check: Callable) -> void:
	var sim: GDScript = load("res://tests/tools/trade_sim.gd")
	sim.call("cuts", [2, 3], ["corte", "cierre brusco"], check)
	sim.call("cuts", [2, 3], ["anfitrión fuera", "anfitrión muerto"], check)
