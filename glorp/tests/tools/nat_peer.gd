extends SceneTree
## Un jugador de las pruebas entre equipos distintos (nat_test.sh y el flujo de GitHub).
## Argumentos: host|guest, secreto del código (12 cifras hexadecimales), tablón y STUN separados
## por comas ("" = los de verdad). Sale con 0 si juegan juntos; si no, dice el motivo.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://tests/tools/nat_peer_main.gd") as GDScript).call("run", self, OS.get_cmdline_user_args())
