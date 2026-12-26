extends SceneTree
## Invitado de las pruebas de sala: entra y obedece a NetProbe hasta que lo echan o se corta.
## Argumentos: puerto, nombre, protocolo.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	(load("res://tests/tools/net_guest_main.gd") as GDScript).call("run", self, int(args[0]), args[1], int(args[2]))
