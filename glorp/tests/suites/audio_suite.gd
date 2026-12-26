extends RefCounted

const SETTINGS_PATH: String = "user://settings.cfg"
const NEW_SFX: Array[String] = [
	"die_spore_crawler", "die_void_acolyte", "die_coil_drone", "die_champion", "boss_die",
	"shop_buy", "shop_deny", "trainer_train", "holy_smite", "frost", "fire_blast", "void_summon",
	"mine_beep", "explosion", "smoke_bomb", "blade_flurry", "totem", "heavy_slam",
]


func run(tree: SceneTree, check: Callable) -> void:
	var had_file: bool = FileAccess.file_exists(SETTINGS_PATH)
	var backup: PackedByteArray = FileAccess.get_file_as_bytes(SETTINGS_PATH) if had_file else PackedByteArray()
	var sm: Node = tree.root.get_node("SoundManager")
	_test_sfx(sm, check)
	_test_buses(sm, check)
	_restore(had_file, backup)
	_test_composer(check)
	await _test_music_manager(tree, check)


func _restore(had_file: bool, backup: PackedByteArray) -> void:
	if had_file:
		var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	elif FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func _test_sfx(sm: Node, check: Callable) -> void:
	for id: String in NEW_SFX:
		var s: AudioStreamWAV = sm.call("get_stream", id) as AudioStreamWAV
		check.call(bool(sm.call("has_sfx", id)) and s != null and s.data.size() > 1000, "SFX %s sintetizado" % id)
	check.call(not bool(sm.call("has_sfx", "no_existe")), "SFX desconocido se rechaza")
	sm.call("play_sfx", "no_existe")
	var datas: Dictionary = {}
	for id: String in ["die_spore_crawler", "die_void_acolyte", "die_coil_drone"]:
		datas[(sm.call("get_stream", id) as AudioStreamWAV).data.size()] = true
	check.call(datas.size() == 3, "Cada enemigo tiene su sonido de muerte")


func _test_buses(sm: Node, check: Callable) -> void:
	for bus: String in ["Master", "Music", "SFX"]:
		check.call(AudioServer.get_bus_index(bus) >= 0, "Bus %s existe" % bus)
	var before: Dictionary = {}
	for bus: String in ["Master", "Music", "SFX"]:
		before[bus] = sm.call("get_bus_volume", bus)
	var was_muted: bool = bool(sm.get("muted"))
	sm.call("set_muted", false)

	var music: int = AudioServer.get_bus_index("Music")
	sm.call("set_bus_volume", "Music", 0.5)
	check.call(is_equal_approx(float(sm.call("get_bus_volume", "Music")), 0.5), "Volumen de musica se guarda")
	check.call(absf(AudioServer.get_bus_volume_db(music) - linear_to_db(0.25)) < 0.01, "Curva perceptual aplicada")
	sm.call("set_bus_volume", "Music", 0.0)
	check.call(AudioServer.is_bus_mute(music), "Volumen 0 silencia el bus")
	sm.call("set_bus_volume", "Music", 7.0)
	check.call(float(sm.call("get_bus_volume", "Music")) == 1.0, "Volumen acotado a 1")

	sm.call("set_bus_volume", "SFX", 0.3)
	sm.call("set_muted", true)
	check.call(AudioServer.is_bus_mute(0), "Silenciar tambien calla la musica (Master)")
	sm.call("save_settings")
	sm.call("set_bus_volume", "SFX", 0.9)
	sm.call("set_muted", false)
	sm.call("_load_settings")
	check.call(is_equal_approx(float(sm.call("get_bus_volume", "SFX")), 0.3) and bool(sm.get("muted")), "Ajustes persisten en disco")

	for bus: String in before:
		sm.call("set_bus_volume", bus, before[bus])
	sm.call("set_muted", was_muted)
	sm.call("save_settings")


func _test_composer(check: Callable) -> void:
	var themes: Dictionary = (load("res://src/core/audio/music_themes.gd") as GDScript).get_script_constant_map()["THEMES"]
	for id: String in ["title", "hub", "overworld", "ashen_foundry", "crystal_glacier", "dungeon_boss", "boss"]:
		check.call(themes.has(id), "Tema %s definido" % id)
	for id: String in themes:
		var t: Dictionary = themes[id]
		var steps: int = 0
		var ok: bool = true
		for s: Dictionary in t["sections"]:
			steps += int(s["steps"]) * (s["chords"] as Array).size()
			ok = ok and (t["drums"] as Dictionary).has(s["drums"]) and (t["bassline"] as Dictionary).has(s["bass"])
			ok = ok and (not s.has("melody") or (t["melody"] as Dictionary).has(s["melody"]))
		check.call(ok, "Tema %s: secciones consistentes" % id)
		check.call(float(steps) * 15.0 / float(t["bpm"]) >= 30.0, "Tema %s dura al menos 30 s" % id)


func _test_music_manager(tree: SceneTree, check: Callable) -> void:
	var mm: Node = tree.root.get_node("MusicManager")
	mm.call("play_theme", "title")
	mm.call("play_theme", "boss") # cambiar de idea a mitad del render no debe bloquear ni mezclar temas
	var worst: int = 0
	var limit: int = Time.get_ticks_msec() + 30000
	while str(mm.get("playing_theme")) != "boss" and Time.get_ticks_msec() < limit:
		var t: int = Time.get_ticks_msec()
		await tree.process_frame
		worst = maxi(worst, Time.get_ticks_msec() - t)
	check.call(str(mm.get("playing_theme")) == "boss", "El tema pedido suena tras componerse")
	check.call(worst < 250, "Componer no bloquea el hilo principal (peor cuadro %d ms)" % worst)
	var deck: AudioStreamPlayer = mm.get_child(int(mm.get("_active"))) as AudioStreamPlayer
	var wav: AudioStreamWAV = deck.stream as AudioStreamWAV
	check.call(wav != null and wav.stereo and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Pista estereo en bucle")
	check.call(wav != null and wav.loop_end * 4 == wav.data.size(), "El bucle cubre la pista completa")
	var peak: int = 0
	if wav != null:
		for i: int in range(0, wav.data.size() - 1, 202):
			peak = maxi(peak, absi(wav.data.decode_s16(i)))
	check.call(peak > 6000 and peak < 32000, "Pista con senal y sin recorte (pico %d)" % peak)
	var bus: Node = tree.root.get_node("EventBus")
	bus.emit_signal("zone_changed", "hub", "Hub")
	check.call(str(mm.get("current_theme")) == "hub", "Cambiar de zona cambia el tema")
	bus.emit_signal("boss_spawned", "X", "", 1.0, 1.0)
	check.call(str(mm.get("current_theme")) == "boss", "El jefe tiene su tema")
	bus.emit_signal("boss_defeated", "X")
	check.call(str(mm.get("current_theme")) == "hub", "Al vencer vuelve el tema de la zona")
