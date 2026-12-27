extends RefCounted
## Comercio en una sala de verdad, entre procesos: anfitrión con invitado y un cliente trucado.


func run(tree: SceneTree, check: Callable) -> void:
	await (load("res://tests/tools/net_trade_play.gd") as GDScript).new().play(tree, check, "anfitrión")
