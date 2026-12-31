extends RefCounted

const SETTINGS_PATH: String = "user://settings.cfg"
const NEW_SFX: Array[String] = [
	"die_spore_crawler", "die_void_acolyte", "die_coil_drone", "die_champion", "boss_die",
	"shop_buy", "shop_deny", "trainer_train", "holy_smite", "frost", "fire_blast", "void_summon",
	"mine_beep", "explosion", "smoke_bomb", "blade_flurry", "totem", "heavy_slam",
	"voice_merchant", "voice_merchant2", "voice_trainer", "voice_trainer2", "dialog_pop", "coat_open", "emerald_chime",
	"zone_warp", "codex_open", "codex_page", "die_volt_leech", "die_bone_sentinel", "boss_dive", "boss_tick", "boss_gear", "mastery",
	"bell_toll", "choir", "prism_hum", "maw_bite", "train_horn", "single_cut",
	"boss_burrow", "boss_glass", "boss_buzz", "boss_honey", "boss_shelf", "boss_pages", "boss_ink",
]


func run(tree: SceneTree, check: Callable) -> void:
	var had_file: bool = FileAccess.file_exists(SETTINGS_PATH)
	var backup: PackedByteArray = FileAccess.get_file_as_bytes(SETTINGS_PATH) if had_file else PackedByteArray()
	var sm: Node = tree.root.get_node("SoundManager")
	_test_sfx(sm, check)
	_test_choir_chord(sm, check)
	_test_buses(sm, check)
	_restore(had_file, backup)
	_test_composer(check)
	_test_tavern(check)
	_test_boss_scores(check)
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


## La onda del Coro del Gozo: tríada mayor limpia, sin recortar, y en cualquiera de sus tonos.
func _test_choir_chord(sm: Node, check: Callable) -> void:
	var wav: AudioStreamWAV = sm.call("get_stream", "choir") as AudioStreamWAV
	var peak: int = 0
	var power: Array[float] = []
	power.resize(12)
	for i: int in range(wav.data.size() / 2):
		peak = maxi(peak, absi(wav.data.decode_s16(i * 2)))
	check.call(peak > 6000 and peak < 30000, "El coro no recorta (pico %d)" % peak)
	for midi: int in range(60, 96):
		var coeff: float = 2.0 * cos(TAU * 440.0 * pow(2.0, (midi - 69) / 12.0) / float(wav.mix_rate))
		var a: float = 0.0
		var b: float = 0.0
		for i: int in range(8192):
			var s: float = float(wav.data.decode_s16((i + 2000) * 2)) * (0.5 - 0.5 * cos(TAU * i / 8192.0)) + coeff * a - b
			b = a
			a = s
		power[midi % 12] += a * a + b * b - coeff * a * b
	var rest: float = 0.0
	for n: int in range(12):
		if not n in [0, 4, 7]:
			rest = maxf(rest, power[n])
	check.call(minf(power[0], minf(power[4], power[7])) > rest * 10.0, "El coro es do, mi y sol (%.0f veces sobre el resto)" % (minf(power[0], minf(power[4], power[7])) / maxf(1.0, rest)))
	for key: float in DawnChoir.KEYS:
		var semis: float = 12.0 * log(key) / log(2.0)
		check.call(absf(semis - roundf(semis)) < 0.02, "Tono del coro afinado (%.2f semitonos)" % semis)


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
	for id: String in [
		"title", "hub", "overworld", "ashen_foundry", "ashfrost_pass", "crystal_glacier",
		"volt_marsh", "drowned_rails", "bone_clockwork", "dungeon_boss", "boss",
		"cave", "cave_overworld", "cave_ashen_foundry", "cave_crystal_glacier",
		"cave_volt_marsh", "cave_bone_clockwork", "cave_dungeon_boss",
	]:
		check.call(themes.has(id), "Tema %s definido" % id)
	var mm_script: GDScript = load("res://src/core/audio/music_manager.gd") as GDScript
	var next: Dictionary = mm_script.get_script_constant_map()["NEXT_THEMES"]
	for z: Dictionary in ZoneRegistry.ZONES:
		var tid: String = str(mm_script.call("theme_for_zone", str(z["id"])))
		check.call(themes.has(tid) and next.has(tid), "%s resuelve a tema valido (%s)" % [z["name"], tid])
	var scores: Dictionary = (load("res://src/core/audio/boss_scores.gd") as GDScript).get_script_constant_map()["SCORES"]
	for id: String in next:
		check.call(themes.has(id) and (next[id] as Array).all(func(n: String) -> bool: return themes.has(n) or scores.has(n)), "Temas siguientes de %s" % id)
	for id: String in themes:
		var t: Dictionary = themes[id]
		var steps: int = 0
		var ok: bool = true
		for s: Dictionary in t["sections"]:
			steps += int(s["steps"]) * (s["chords"] as Array).size()
			ok = ok and (not s.has("drums") or (t["drums"] as Dictionary).has(s["drums"])) and (t["bassline"] as Dictionary).has(s["bass"])
			ok = ok and (not s.has("melody") or (t["melody"] as Dictionary).has(s["melody"]))
		check.call(ok, "Tema %s: secciones consistentes" % id)
		check.call(float(steps) * 15.0 / float(t["bpm"]) >= 30.0, "Tema %s dura al menos 30 s" % id)

	# Renderizar temas nuevos (dos zonas intermedias y dos variantes de caverna) y comprobar señal, bucle y memoria
	var composer: GDScript = load("res://src/core/audio/music_composer.gd") as GDScript
	var cave_hashes: Dictionary = {}
	for tid: String in ["ashfrost_pass", "drowned_rails", "cave_overworld", "cave_ashen_foundry"]:
		var t0: int = Time.get_ticks_msec()
		var wav: AudioStreamWAV = composer.new().call("render", tid, 7) as AudioStreamWAV
		var ms: int = Time.get_ticks_msec() - t0
		check.call(wav != null and wav.stereo and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s: WAV estereo en bucle (%d ms)" % [tid, ms])
		if wav == null:
			continue
		var pcm: PackedByteArray = wav.data
		check.call(pcm.size() > 2_000_000 and pcm.size() < 6_000_000, "%s: tamaño en rango (%.2f MB)" % [tid, float(pcm.size()) / 1048576.0])
		var peak: int = 0
		var jump: int = 0
		var last: int = pcm.decode_s16(0)
		for i: int in range(0, pcm.size(), 16):
			var v: int = pcm.decode_s16(i)
			peak = maxi(peak, absi(v))
			jump = maxi(jump, absi(v - last))
			last = v
		check.call(peak > 6000 and peak < 32000, "%s: señal sin recorte (pico %d)" % [tid, peak])
		var seam: int = absi(pcm.decode_s16(pcm.size() - 4) - pcm.decode_s16(0))
		check.call(seam <= jump, "%s: bucle sin salto (%d vs %d)" % [tid, seam, jump])
		if tid.begins_with("cave_"):
			cave_hashes[pcm.slice(0, 4096).hex_encode().md5_text()] = true
	check.call(cave_hashes.size() == 2, "Las variantes de caverna suenan distintas por zona madre")


func _test_tavern(check: Callable) -> void:
	var composer: GDScript = load("res://src/core/audio/music_composer.gd") as GDScript
	var t: Dictionary = (load("res://src/core/audio/music_themes.gd") as GDScript).get_script_constant_map()["THEMES"]["hub"]
	for id: String in t["tunes"]:
		var ok: bool = true
		for bar: String in str(t["tunes"][id]).split("|"):
			var steps: int = 0
			for token: String in bar.split(" ", false):
				steps += int({"e": 2, "q": 4, "d": 6, "h": 12}.get(token.right(1), 99))
			ok = ok and steps == 12
		check.call(ok, "Taberna: la tonada %s cuadra en 6/8" % id)
	for s: Dictionary in t["sections"]:
		if s.has("tune"):
			var bars: int = str(t["tunes"][s["tune"]]).split("|").size()
			check.call(bars == (s["chords"] as Array).size(), "Taberna: %s tiene un acorde por compas" % s["tune"])
		for d: String in t["drums"][s["drums"]] if s.has("drums") else {}:
			check.call(not d in ["kick", "snare", "hat"], "Taberna: sin bateria electronica (%s)" % d)
	var wav: AudioStreamWAV = composer.new().call("render", "hub", 3) as AudioStreamWAV
	var pcm: PackedByteArray = wav.data # data copia el buffer en cada lectura
	var peak: int = 0
	var jump: int = 0
	var last: int = pcm.decode_s16(0)
	for i: int in range(0, pcm.size(), 4):
		var v: int = pcm.decode_s16(i)
		peak = maxi(peak, absi(v))
		jump = maxi(jump, absi(v - last))
		last = v
	check.call(peak > 8000 and peak < 30000, "Taberna: con senal y sin recorte (pico %d)" % peak)
	var seam: int = absi(last - pcm.decode_s16(0))
	check.call(seam <= jump / 2, "Taberna: el bucle cierra sin salto (%d, mayor paso interno %d)" % [seam, jump])


## Cada jefe tiene su partitura de 8 bits: bien escrita, distinta y con el bucle sin costura.
func _test_boss_scores(check: Callable) -> void:
	var chip: GDScript = load("res://src/core/audio/chip_composer.gd") as GDScript
	var scores: Dictionary = (load("res://src/core/audio/boss_scores.gd") as GDScript).get_script_constant_map()["SCORES"]
	var next: Dictionary = (load("res://src/core/audio/music_manager.gd") as GDScript).get_script_constant_map()["NEXT_THEMES"]
	check.call(not (chip.call("validate", {"bpm": 100.0, "instruments": {}, "order": ["a"], "patterns": {"a": {"tri": "C2:15"}}}) as Array).is_empty(), "El validador detecta un compas corto")
	var parsed: Array = chip.call("parse", "C4:4 -:4 .:4 Bb3:4 | %", 16)
	check.call(parsed == [Vector3i(0, 8, 60), Vector3i(12, 4, 58), Vector3i(16, 8, 60), Vector3i(28, 4, 58)], "Lectura de notas, ligaduras y repeticiones")
	var seen: Dictionary = {}
	for z: Dictionary in ZoneRegistry.ZONES:
		var id: String = z["boss"]
		if id == "":
			continue
		check.call(scores.has(id), "%s tiene tema propio" % z["boss_name"])
		check.call((next[z["id"]] as Array).has(id), "%s se compone al entrar en su zona" % z["boss_name"])
		var score: Dictionary = scores[id]
		var bad: Array = chip.call("validate", score)
		check.call(bad.is_empty(), "%s: partitura correcta %s" % [id, str(bad.slice(0, 3))])
		var secs: float = chip.call("seconds", score)
		check.call(secs >= 35.0 and secs <= 75.0, "%s dura %.0f s" % [id, secs])
		seen[str(score["patterns"]).hash()] = true
		var wav: AudioStreamWAV = chip.new().call("render", id, 1) as AudioStreamWAV
		var pcm: PackedByteArray = wav.data
		var peak: int = 0
		var jump: int = 0
		for i: int in range(0, pcm.size() - 8, 28):
			peak = maxi(peak, absi(pcm.decode_s16(i)))
			jump = maxi(jump, absi(pcm.decode_s16(i + 4) - pcm.decode_s16(i)))
		check.call(peak > 8000 and peak < 32000, "%s: con senal y sin recorte (pico %d)" % [id, peak])
		check.call(wav.loop_end * 4 == pcm.size() and wav.loop_begin < wav.loop_end / 2, "%s: bucle valido" % id)
		var seam: int = absi(pcm.decode_s16(pcm.size() - 4) - pcm.decode_s16(wav.loop_begin * 4))
		# La primera nota del bucle ya entra con su ataque: ese salto natural tampoco es un chasquido.
		if wav.loop_begin > 0:
			jump = maxi(jump, absi(pcm.decode_s16(wav.loop_begin * 4) - pcm.decode_s16(wav.loop_begin * 4 - 4)))
		check.call(seam <= jump, "%s: el bucle cierra sin chasquido (%d, mayor paso interno %d)" % [id, seam, jump])
	check.call(seen.size() == 9, "Los nueve temas son distintos (%d)" % seen.size())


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
	for z: Dictionary in ZoneRegistry.ZONES:
		if z["boss"] != "":
			bus.emit_signal("zone_changed", z["id"], z["name"])
			bus.emit_signal("boss_spawned", z["boss_name"], "", 1.0, 1.0)
			check.call(str(mm.get("current_theme")) == z["boss"], "%s: suena su tema" % z["boss_name"])
			bus.emit_signal("boss_defeated", z["boss_name"])
			check.call(str(mm.get("current_theme")) == z["id"], "%s: al vencer vuelve su zona" % z["boss_name"])
	# Zonas intermedias y cavernas cambian al tema esperado
	bus.emit_signal("zone_changed", "ashfrost_pass", "Los Refrigeradores")
	check.call(str(mm.get("current_theme")) == "ashfrost_pass", "ashfrost_pass usa su tema propio")
	bus.emit_signal("zone_changed", "drowned_rails", "Vías Anegadas")
	check.call(str(mm.get("current_theme")) == "drowned_rails", "drowned_rails usa su tema propio")
	bus.emit_signal("zone_changed", "ashen_foundry_cave", "Gran Fábrica Fundida")
	check.call(str(mm.get("current_theme")) == "cave_ashen_foundry", "Caverna usa tema de caverna de su zona madre")
	bus.emit_signal("zone_changed", "ashen_foundry_cave2", "Fondo de la Fábrica")
	check.call(str(mm.get("current_theme")) == "cave_ashen_foundry", "Segunda planta comparte tema de caverna con la primera")
	bus.emit_signal("zone_changed", "dungeon_boss", "Catedral")
	limit = Time.get_ticks_msec() + 30000
	bus.emit_signal("boss_spawned", "X", "", 1.0, 1.0)
	while str(mm.get("playing_theme")) != "boss_archon" and Time.get_ticks_msec() < limit:
		await tree.process_frame
	check.call(str(mm.get("playing_theme")) == "boss_archon", "El tema del jefe llega a sonar")
	bus.emit_signal("zone_changed", "hub", "Hub")
