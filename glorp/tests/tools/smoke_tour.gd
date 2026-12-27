extends SceneTree
## Prueba el juego ya exportado: crea un personaje, come, recorre todas las zonas y guarda.
## Uso, desde fuera del proyecto: godot --headless --main-pack GLORP.pck --script <ruta absoluta a este archivo>
## Crea un personaje de verdad: aísla antes la carpeta de datos (APPDATA o XDG_DATA_HOME).


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# Se compila aquí porque los autoloads aún no existen cuando se carga este script.
	var steps := GDScript.new()
	steps.source_code = FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir().path_join("smoke_tour_steps.gd"))
	var ok: bool = steps.reload() == OK
	if ok:
		ok = await steps.new().go(self)
	print("=== Recorrido: ", "OK" if ok else "FALLO", " ===")
	quit(0 if ok else 1)
