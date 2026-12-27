extends RefCounted
## Comercio en una sala de verdad, entre procesos: dos invitados, alejarse y expulsar.


func run(tree: SceneTree, check: Callable) -> void:
	await (load("res://tests/tools/net_trade_play.gd") as GDScript).new().play(tree, check, "invitados")
