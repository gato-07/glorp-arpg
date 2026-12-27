extends RefCounted
## Pruebas de MealJingle, SFX de cocina, poses sit/eat del héroe y MealScene.


class _InputSpy:
	extends Node

	var unhandled_count: int = 0

	func _unhandled_input(_event: InputEvent) -> void:
		unhandled_count += 1


func run(tree: SceneTree, check: Callable) -> void:
	_test_hero_poses(check)
	_test_sfx(tree, check)
	var stream: AudioStreamWAV = _test_jingle(check)
	await _test_scene(tree, stream, check)


func _test_hero_poses(check: Callable) -> void:
	var n_anims: int = HeroMotion.ANIMS.size()
	check.call(n_anims >= 2 and HeroMotion.ANIMS[n_anims - 2] == "sit" and HeroMotion.ANIMS[n_anims - 1] == "eat", "sit y eat están al final de HeroMotion.ANIMS")
	var sit_poses: Array[HeroPose] = HeroMotion.poses("sit")
	var eat_poses: Array[HeroPose] = HeroMotion.poses("eat")
	check.call(sit_poses.size() >= 3 and sit_poses.size() <= 6, "sit tiene ~4 fotogramas (%d)" % sit_poses.size())
	check.call(eat_poses.size() >= 6 and eat_poses.size() <= 8, "eat tiene 6..8 fotogramas (%d)" % eat_poses.size())
	check.call(HeroMotion.poses("idle").all(func(p: HeroPose) -> bool: return not p.sit), "Las poses existentes no activan sit")

	# Varias apariencias con gorros, capas y faldas
	var looks: Array[Dictionary] = [
		HeroArt.default_appearance(),
		{"skin": 1, "eyes": 2, "face": 0, "hair": 2, "hair_color": 3, "headgear": 3, "outfit": 1, "outfit_color": 3, "accent_color": 0, "cape": 0},
		{"skin": 5, "eyes": 1, "face": 2, "hair": 5, "hair_color": 4, "headgear": 4, "outfit": 7, "outfit_color": 8, "accent_color": 1, "cape": 6},
		{"skin": 3, "eyes": 0, "face": 4, "hair": 8, "hair_color": 6, "headgear": 7, "outfit": 3, "outfit_color": 4, "accent_color": 3, "cape": 4},
	]
	for i: int in range(looks.size()):
		for anim: String in ["sit", "eat"]:
			var frames: Array[Texture2D] = PixelArtFactory.get_hero_frames(looks[i], anim)
			var hashes: Dictionary = {}
			var ok: bool = frames.size() == HeroMotion.poses(anim).size()
			for tex: Texture2D in frames:
				var im: Image = tex.get_image()
				ok = ok and im.get_size() == Vector2i(HeroArt.W, HeroArt.H) and im.get_used_rect().get_area() > 80
				hashes[im.get_data().hex_encode().md5_text()] = true
			check.call(ok and hashes.size() >= 3, "Apariencia %d/%s: frames válidos y distintos (%d)" % [i, anim, hashes.size()])


func _test_sfx(tree: SceneTree, check: Callable) -> void:
	var sm: Node = tree.root.get_node("SoundManager")
	for id: String in ["voice_cook", "voice_cook2", "cook_sizzle", "meal_bite"]:
		var wav: AudioStreamWAV = sm.call("get_stream", id) as AudioStreamWAV
		var ok: bool = bool(sm.call("has_sfx", id)) and wav != null and wav.data.size() > 1000
		var peak: int = 0
		if wav != null:
			var pcm: PackedByteArray = wav.data
			for k: int in range(0, pcm.size(), 2):
				peak = maxi(peak, absi(pcm.decode_s16(k)))
		check.call(ok and peak > 2000 and peak < 32500, "SFX %s sintetizado y sin recorte (pico %d)" % [id, peak])


func _test_jingle(check: Callable) -> AudioStreamWAV:
	check.call(MealJingle.LENGTH >= 6.0 and MealJingle.LENGTH <= 8.0, "MealJingle dura %.2f s (entre 6 y 8 s)" % MealJingle.LENGTH)
	var keys: Array[String] = ["cook", "toss", "serve", "eat", "finale"]
	var prev: float = -1.0
	var order_ok: bool = true
	for k: String in keys:
		order_ok = order_ok and MealJingle.BEATS.has(k)
		if MealJingle.BEATS.has(k):
			var v: float = float(MealJingle.BEATS[k])
			order_ok = order_ok and v >= 0.0 and v < MealJingle.LENGTH and v > prev
			prev = v
	check.call(order_ok, "BEATS contiene las 5 marcas en orden estricto dentro de LENGTH")

	var jingle := MealJingle.new()
	var wav: AudioStreamWAV = jingle.render()
	check.call(wav != null, "MealJingle.render devuelve AudioStreamWAV")
	if wav == null:
		return null
	var pcm: PackedByteArray = wav.data
	var secs: float = float(pcm.size()) / 4.0 / float(wav.mix_rate)
	check.call(wav.stereo and wav.mix_rate == 22050 and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Estéreo, 22050 Hz y sin bucle")
	check.call(absf(secs - MealJingle.LENGTH) < 0.05, "Duración real %.2f s coincide con LENGTH" % secs)

	var peak: int = 0
	for i: int in range(0, pcm.size(), 4):
		peak = maxi(peak, maxi(absi(pcm.decode_s16(i)), absi(pcm.decode_s16(i + 2))))
	check.call(peak > 8000 and peak < 32000, "MealJingle con señal y sin saturar (pico %d)" % peak)

	var head_amp: int = maxi(absi(pcm.decode_s16(0)), absi(pcm.decode_s16(2)))
	var tail_amp: int = maxi(absi(pcm.decode_s16(pcm.size() - 4)), absi(pcm.decode_s16(pcm.size() - 2)))
	check.call(head_amp < 250 and tail_amp < 250, "Extremos sin chasquido (inicio %d, fin %d)" % [head_amp, tail_amp])
	return wav


func _key_press(tree: SceneTree, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await tree.process_frame
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await tree.process_frame


func _mouse_click(tree: SceneTree) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(320.0, 180.0)
	Input.parse_input_event(ev)
	await tree.process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = Vector2(320.0, 180.0)
	Input.parse_input_event(up)
	await tree.process_frame


func _test_scene(tree: SceneTree, stream: AudioStreamWAV, check: Callable) -> void:
	var spy := _InputSpy.new()
	tree.root.add_child(spy)
	var scene := MealScene.new()
	tree.root.add_child(scene)
	await tree.process_frame

	check.call(not scene.visible and not scene.is_processing(), "MealScene arranca oculta y sin procesar")

	var fin_count: Array[int] = [0]
	scene.finished.connect(func() -> void: fin_count[0] += 1)

	var dish: Dictionary = MealCatalog.cook(["ing_meat", "ing_mushroom"], 1)
	scene.play(dish, stream)
	check.call(scene.visible and scene.is_processing(), "play muestra la escena y activa el proceso")
	check.call(not tree.paused, "MealScene no pausa el árbol")
	var player: AudioStreamPlayer = scene.get("_music") as AudioStreamPlayer
	check.call(player != null and player.bus == "Music" and player.playing, "La música suena por el bus Music")

	# Antes de 0,4 s: ni teclado ni clic saltan, y toda entrada queda consumida
	# (reloj de la escena parado: el resultado no depende de lo cargado que esté el equipo)
	scene.set_process(false)
	spy.unhandled_count = 0
	await _key_press(tree, KEY_E)
	await _key_press(tree, KEY_W)
	await _mouse_click(tree)
	check.call(scene.visible and fin_count[0] == 0, "No se salta antes de 0,4 s")
	scene.set_process(true)
	check.call(spy.unhandled_count == 0, "Consume toda la entrada de teclado y ratón (%d filtrados)" % spy.unhandled_count)

	# Pasados 0,4 s: E salta, oculta, detiene música y emite finished una sola vez
	scene._process(0.5)
	await _key_press(tree, KEY_E)
	scene.skip()
	check.call(not scene.visible and not scene.is_processing(), "Tras saltar se oculta y deja de procesar")
	check.call(not player.playing, "Tras saltar detiene la música")
	check.call(fin_count[0] == 1, "finished se emite una sola vez al saltar (%d)" % fin_count[0])

	# Repetir con stream null y dejar acabar naturalmente
	var dish2: Dictionary = MealCatalog.cook(["ing_root", "ing_herb"], 1)
	scene.play(dish2, null)
	check.call(scene.visible and not player.playing, "Con stream null se reproduce en silencio")
	scene._process(MealJingle.LENGTH * 0.5)
	check.call(scene.visible and fin_count[0] == 1, "A mitad de secuencia sigue visible")
	scene._process(MealJingle.LENGTH * 0.6)
	scene.skip()
	check.call(not scene.visible and not scene.is_processing(), "Al terminar naturalmente se oculta y para")
	check.call(fin_count[0] == 2, "finished se emite una sola vez al acabar (%d)" % fin_count[0])

	# Repetir otra vez y saltar con clic pasados 0,4 s
	scene.play(dish, stream)
	scene._process(0.45)
	await _mouse_click(tree)
	check.call(not scene.visible and fin_count[0] == 3, "Se puede repetir y saltar con clic (%d)" % fin_count[0])

	tree.root.remove_child(scene)
	scene.queue_free()
	tree.root.remove_child(spy)
	spy.queue_free()
	await tree.process_frame
