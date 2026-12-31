extends RefCounted
## Efectos pregrabados: que carguen, que las variantes alternen y que todo id que pide el código exista.

var _check: Callable


func run(_tree: SceneTree, check: Callable) -> void:
	_check = check
	var bank: SfxBank = SoundManager.bank()
	_check.call(SfxBank.id_of("imp_blade_2.ogg") == "imp_blade" and SfxBank.id_of("imp_blade.ogg") == "imp_blade" and SfxBank.id_of("voice_cook2.ogg") == "voice_cook2", "El número final es la variante")
	_check.call(not bank.has("no_existe") and bank.count("no_existe") == 0, "Un id desconocido no está")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for id: String in bank.ids():
		var ok: bool = true
		for v: int in range(bank.count(id)):
			var s: AudioStream = bank.stream(id, v)
			ok = ok and s != null and s.get_length() > 0.04 and s.get_length() < 6.0
			ok = ok and not (s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop)
		_check.call(ok, "Efecto %s (%d variantes) carga, dura lo justo y no se repite solo" % [id, bank.count(id)])
		if bank.count(id) > 1:
			var before: AudioStream = null
			var twice: bool = false
			for _i: int in range(12):
				var s: AudioStream = bank.pick(id, rng)
				twice = twice or s == before
				before = s
			_check.call(not twice, "%s no repite variante seguida" % id)
	_test_ids_used()


func _test_ids_used() -> void:
	var re := RegEx.create_from_string("(?:play_sfx|\\bsfx|play_sound)\\(\\s*\"([a-z0-9_]+)\"|(?:impact_sfx\\s*=|\"sfx\":)\\s*\"([a-z0-9_]+)\"")
	var missing: Array[String] = []
	var seen: int = 0
	for path: String in _scripts("res://src"):
		for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(path)):
			var id: String = m.get_string(1) + m.get_string(2)
			seen += 1
			if not SoundManager.has_sfx(id):
				missing.append("%s (%s)" % [id, path.get_file()])
	_check.call(seen > 100 and missing.is_empty(), "Todo efecto que pide el código existe (%d usos; faltan %s)" % [seen, str(missing)])


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out
