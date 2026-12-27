extends Node
## Solo para update_e2e.sh: hace de jugador que pulsa «Actualizar» y deja constancia de cada paso.


func _ready() -> void:
	_log("arranca %s actualizado=%s args=%s" % [Updater.current_version(), Updater.just_updated(), OS.get_cmdline_user_args().size()])
	if OS.get_cmdline_user_args().has(UpdateInstaller.APPLY_ARG):
		return
	Updater.any_host = true
	Updater.api_url = "http://127.0.0.1:8099/latest.json"
	if Updater.just_updated() != "" or Updater.current_version() != "0.0.1":
		await get_tree().create_timer(3.0).timeout
		_log("fin %s" % Updater.current_version())
		get_tree().quit()
		return
	SaveManager.create_character("Errante", {})
	Updater.changed.connect(_step)
	Updater.check()


func _step() -> void:
	match Updater.state:
		Updater.State.AVAILABLE:
			_log("disponible %s instalable=%s" % [Updater.latest()["version"], Updater.can_install()])
			Updater.download.call_deferred()
		Updater.State.READY:
			_log("lista")
			Updater.install.call_deferred()
		Updater.State.FAILED:
			_log("FALLO " + Updater.error_text())
			get_tree().quit(1)


func _log(text: String) -> void:
	var path: String = "user://e2e.log"
	var f: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(text)
