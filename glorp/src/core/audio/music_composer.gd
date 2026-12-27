extends RefCounted
# Compone y renderiza un tema completo a un AudioStreamWAV estereo en bucle.
# Pensado para correr en un hilo: no toca nodos. `abort` lo detiene desde fuera.
# Todas las colas (release, eco) dan la vuelta al final del buffer, asi el bucle no tiene costura.

const Themes := preload("res://src/core/audio/music_themes.gd")
const SR: int = 22050
const TABLE_SIZE: int = 2048
const TABLE_MASK: int = 2047
const BLOCK: int = 32
const TARGET_RMS: float = 0.13

var abort: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _tables: Dictionary = {}
var _notes: Dictionary = {}
var _left: PackedFloat32Array
var _right: PackedFloat32Array
var _send: PackedFloat32Array
var _duck: PackedFloat32Array
var _len: int = 0
var _step: float = 0.0
var _swing: float = 0.0
var _theme: Dictionary = {}
var _melodies: Dictionary = {}


func render(theme_id: String, seed_value: int) -> AudioStreamWAV:
	if not Themes.THEMES.has(theme_id):
		return null
	_theme = Themes.THEMES[theme_id]
	_rng.seed = hash("%s:%d" % [theme_id, seed_value])
	_step = 60.0 / float(_theme["bpm"]) / 4.0 * float(SR)
	_swing = float(_theme["swing"])

	var sections: Array = _theme["sections"]
	var total_steps: int = 0
	for s: Dictionary in sections:
		total_steps += int(s["steps"]) * (s["chords"] as Array).size()
	_len = int(round(float(total_steps) * _step))
	_left = _silence(_len)
	_right = _silence(_len)
	_send = _silence(_len)
	_duck = _silence(_len)
	_duck.fill(1.0)

	# La bateria va primero: sus bombos definen el "duck" de los pads.
	var start_step: int = 0
	for i: int in range(sections.size()):
		_play_drums(sections[i], start_step, i == sections.size() - 1)
		start_step += _section_steps(sections[i])
	start_step = 0
	for s: Dictionary in sections:
		if abort:
			return null
		_play_section(s, start_step)
		start_step += _section_steps(s)
	if bool(_theme["lofi"]):
		_add_vinyl()
	if abort:
		return null
	_apply_echo()
	if _theme.has("room"):
		_apply_room(float(_theme["room"]))
	if _theme.has("ambience"):
		_add_tavern(float(_theme["ambience"]))
	if _theme.has("cave_ambience"):
		_add_cave_ambience(float(_theme["cave_ambience"]))
	if abort:
		return null
	var wav: AudioStreamWAV = _master()
	_notes.clear()
	return wav


func _section_steps(s: Dictionary) -> int:
	return int(s["steps"]) * (s["chords"] as Array).size()


func _silence(count: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = PackedFloat32Array()
	a.resize(count)
	return a


func _at(step: int) -> int:
	var pos: float = float(step)
	if _theme.has("lilt"):
		# Interprete humano: corcheas atresilladas y unos milisegundos de imprecision.
		pos = float(step / 6 * 6) + float((_theme["lilt"] as Array)[step % 6])
		return int(pos * _step + _rng.randf_range(0.0, 0.007) * float(SR))
	if step % 2 == 1:
		pos += _swing
	return int(pos * _step)


static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, float(midi - 69) / 12.0)


# --- Composicion ----------------------------------------------------------

func _play_section(s: Dictionary, start: int) -> void:
	var steps: int = int(s["steps"])
	var chords: Array = s["chords"]
	var layers: Array = s["layers"]
	for bar: int in range(chords.size()):
		if abort:
			return
		var bar_start: int = start + bar * steps
		if layers.has("pad"):
			_play_pad(chords[bar], bar_start, steps)
		if s.has("bass") and (layers.has("bass") or str(s["bass"]) == "sparse"):
			_play_bass(chords[bar], str(s["bass"]), bar_start, steps)
		if layers.has("lute"):
			_play_lute(chords[bar], str(s["lute"]), bar_start, steps, bar)
		if layers.has("arp"):
			_play_arp(chords[bar], bar_start, steps, bar)
		if layers.has("bell"):
			_play_bells(chords[bar], bar_start, steps)
	if s.has("tune"):
		for i: int in range((s["voices"] as Array).size()):
			_play_tune(str(s["tune"]), str(s["voices"][i]), chords, start, steps, i > 0)
	if layers.has("lead") and s.has("melody"):
		_play_lead(str(s["melody"]), chords, start, steps)


func _chord_root(chord: Array) -> int:
	return int(_theme["root"]) + int(chord[0])


# Notas del acorde plegadas a un registro fijo: las voces se mueven poco entre acordes.
func _voicing(chord: Array, low: int) -> Array[int]:
	var out: Array[int] = []
	for iv: int in Themes.CHORDS[chord[1]]:
		var n: int = low + posmod(_chord_root(chord) + iv - low, 12)
		if not out.has(n):
			out.append(n)
	out.sort()
	return out


func _play_pad(chord: Array, bar_start: int, steps: int) -> void:
	var p: Dictionary = _theme["pad"]
	var dur: float = float(steps) * _step / float(SR)
	var key: String = "pad:%s:%d" % [str(chord), steps]
	if not _notes.has(key):
		var d: float = float(p["detune"])
		var voices: Array[int] = _voicing(chord, 55)
		var l: PackedFloat32Array = PackedFloat32Array()
		var r: PackedFloat32Array = PackedFloat32Array()
		for n: int in voices:
			var f: float = _hz(n)
			var env: Array = [float(p["attack"]), 0.0, 1.0, 0.55]
			var a: PackedFloat32Array = _voice(str(p["wave"]), f, 1.0 - d, 1.0 + d * 0.4, dur, env, float(p["cut"]), float(p["cut_end"]), dur, 0.8, 0.0)
			var b: PackedFloat32Array = _voice(str(p["wave"]), f, 1.0 + d, 1.0 - d * 0.4, dur, env, float(p["cut"]), float(p["cut_end"]), dur, 0.8, 0.0)
			if l.is_empty():
				l = a
				r = b
			else:
				for i: int in range(l.size()):
					l[i] += a[i]
					r[i] += b[i]
		_notes[key] = [l, r, float(p["gain"]) / sqrt(float(voices.size()))]
	var clip: Array = _notes[key]
	_mix_pad(clip[0], clip[1], _at(bar_start), float(clip[2]))


func _play_bass(chord: Array, pattern_id: String, bar_start: int, steps: int) -> void:
	var p: Dictionary = _theme["bass"]
	var pattern: String = (_theme["bassline"] as Dictionary)[pattern_id]
	var root: int = 33 + posmod(_chord_root(chord) - 33, 12)
	var fifth: int = 6 if chord[1] == "dim7" else 7
	var i: int = 0
	while i < steps:
		var c: String = pattern[i % pattern.length()]
		if c == "." or c == "-":
			i += 1
			continue
		var length: int = 1
		while i + length < steps and pattern[(i + length) % pattern.length()] == "-":
			length += 1
		var note: int = root
		match c:
			"5":
				note += fifth
			"8":
				note += 12
			"7":
				note += 10 if not (chord[1] as String).begins_with("M") else 11
		var key: String = "bass:%d:%d" % [note, length]
		if not _notes.has(key) and str(p["wave"]) == "pluck":
			_notes[key] = _pluck(_hz(note), float(length) * _step / float(SR) * 0.9, 0.35, 0.9955, 0.28)
		if not _notes.has(key):
			var dur: float = float(length) * _step / float(SR) * 0.92
			var env: Array = [0.004, 0.35, 0.65, 0.05]
			var body: PackedFloat32Array = _voice(str(p["wave"]), _hz(note), 0.9985, 1.0015, dur, env, float(p["cut"]), float(p["cut_end"]), 0.16, 0.55, 0.0)
			var sub: PackedFloat32Array = _voice("sine", _hz(note), 1.0, 1.0, dur, env, 900.0, 900.0, 1.0, 1.0, 0.0)
			for k: int in range(body.size()):
				body[k] = tanh((body[k] * 1.1 + sub[k] * 0.42) * 1.3) * 0.8
			_notes[key] = body
		var accent: float = 1.0 if i % 4 == 0 else 0.86
		_mix(_notes[key], _at(bar_start + i), float(p["gain"]) * accent, 0.0, 0.0)
		i += length


# Laud: arpegio con el pulgar o rasgueo de todo el acorde.
func _play_lute(chord: Array, pattern_id: String, bar_start: int, steps: int, bar: int) -> void:
	var p: Dictionary = _theme["lute"]
	var pattern: String = (p["patterns"] as Dictionary)[pattern_id]
	var tones: Array[int] = _voicing(chord, 50)
	tones.append(tones[0] + 12)
	tones.append(tones[1] + 12)
	var order: Array = [0, 2, 3, 4, 3, 1] if bar % 2 == 0 else [0, 3, 2, 4, 2, 3]
	var count: int = 0
	for i: int in range(steps):
		var c: String = pattern[i % pattern.length()]
		if c == ".":
			continue
		var at: int = _at(bar_start + i)
		var g: float = float(p["gain"]) * _rng.randf_range(0.85, 1.05)
		if c == "x":
			g *= 1.45 if pattern_id == "pick" else 1.0
			var idx: int = int(order[(count if pattern_id == "pick" else i / 2) % order.size()]) % tones.size()
			_mix(_lute_note(tones[idx]), at, g * (1.0 if i % 6 == 0 else 0.78), -0.22, float(p["send"]))
		else:
			var span: int = tones.size() if c == "s" else 3
			for k: int in range(span):
				var n: int = tones[k] if c == "s" else tones[tones.size() - 1 - k]
				_mix(_lute_note(n), at + k * int(0.011 * SR), g * (0.55 if c == "s" else 0.34), -0.22, float(p["send"]) * 0.7)
		count += 1


func _lute_note(note: int) -> PackedFloat32Array:
	var key: String = "lute:%d" % note
	if not _notes.has(key):
		# Orden doble: dos cuerdas casi al unisono.
		var a: PackedFloat32Array = _pluck(_hz(note), 1.0, 0.95, 0.9965, 0.15)
		var b: PackedFloat32Array = _pluck(_hz(note) * 1.0023, 1.0, 0.85, 0.9960, 0.21)
		for i: int in range(mini(a.size(), b.size())):
			a[i] = (a[i] + b[i]) * 0.62
		_notes[key] = a
	return _notes[key]


# "4q 2e" -> notas [paso, duracion, grado]. Los compases se separan con "|".
static func parse_tune(text: String) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var pos: int = 0
	for token: String in text.replace("|", " ").split(" ", false):
		var length: int = int({"e": 2, "q": 4, "d": 6, "h": 12}[token[token.length() - 1]])
		var degree: String = token.left(-1)
		if degree != ".":
			out.append(Vector3i(pos, length, int(degree)))
		pos += length
	return out


# La segunda voz de una seccion hace la tercera o sexta inferior, apoyada en el acorde.
func _play_tune(tune_id: String, voice_id: String, chords: Array, start: int, steps: int, harmony: bool) -> void:
	var p: Dictionary = (_theme["voices"] as Dictionary)[voice_id]
	for n: Vector3i in parse_tune(str((_theme["tunes"] as Dictionary)[tune_id])):
		if abort:
			return
		var chord: Array = chords[mini(n.x / steps, chords.size() - 1)]
		var note: int = _avoid_clash(_degree_to_midi(n.z), chord)
		if harmony:
			note = _snap_to_chord(_degree_to_midi(n.z - 2), chord) if n.y >= 4 else _avoid_clash(_degree_to_midi(n.z - 2), chord)
		note += int(p["octave"])
		var at: int = _at(start + n.x)
		var g: float = float(p["gain"]) * (0.62 if harmony else 1.0) * (1.0 if n.x % 6 == 0 else 0.86) * _rng.randf_range(0.93, 1.05)
		var send: float = float(p["send"])
		var pan: float = float(p["pan"])
		if voice_id != "lute" and not harmony and n.y >= 4 and n.x % 6 == 0 and _rng.randf() < 0.30:
			# Mordente: roza la nota superior justo antes del tiempo
			_mix(_tune_note(voice_id, note + 2, 0.055), at + _len - int(0.055 * SR), g * 0.6, pan, send)
		_mix(_tune_note(voice_id, note, float(n.y) * _step / float(SR) * (0.93 if n.y >= 4 else 0.82)), at, g, pan, send)


func _tune_note(voice_id: String, note: int, dur: float) -> PackedFloat32Array:
	var key: String = "tune:%s:%d:%d" % [voice_id, note, int(dur * 1000.0)]
	if _notes.has(key):
		return _notes[key]
	var out: PackedFloat32Array
	match voice_id:
		"flute":
			out = _voice("flute", _hz(note), 0.9995, 1.0005, dur, [0.045, 0.25, 0.86, 0.09], 4200.0, 3400.0, 0.4, 0.8, 0.007)
			var lp: float = 0.0
			var prev: float = 0.0
			for i: int in range(out.size()):
				var s: float = float(i) / float(SR)
				lp += 0.42 * (_rng.randf_range(-1.0, 1.0) - lp)
				var breath: float = lp - prev
				prev = lp
				# Soplido: ataque marcado y un hilo de aire mientras suena
				out[i] += breath * (0.30 * exp(-s * 38.0) + 0.045) * clampf((dur + 0.05 - s) * 20.0, 0.0, 1.0) * minf(1.0, s * 160.0)
		"fiddle":
			out = _voice("fiddle", _hz(note), 0.9988, 1.0012, dur, [0.055, 0.0, 1.0, 0.10], 3400.0, 2700.0, 0.3, 0.75, 0.009)
		_:
			out = _pluck(_hz(note), maxf(0.7, dur + 0.5), 0.9, 0.9970, 0.13)
	_notes[key] = out
	return out


func _play_arp(chord: Array, bar_start: int, steps: int, bar: int) -> void:
	var p: Dictionary = _theme["arp"]
	var pattern: String = p["pattern"]
	var order: Array = p["order"]
	var tones: Array[int] = _voicing(chord, 60)
	tones.append(tones[0] + 12)
	var count: int = bar * 3
	for i: int in range(steps):
		if pattern[i % pattern.length()] != "x":
			continue
		var idx: int = int(order[count % order.size()])
		count += 1
		var note: int = tones[idx % tones.size()] + int(p["octave"])
		var key: String = "arp:%d" % note
		if not _notes.has(key):
			var dec: float = float(p["decay"])
			_notes[key] = _voice(str(p["wave"]), _hz(note), 0.998, 1.002, dec * 2.2, [0.003, dec, 0.0, 0.05], float(p["cut"]), float(p["cut"]) * 0.25, dec * 0.7, 0.7, 0.0)
		var pan: float = 0.55 * sin(float(bar_start + i) * 0.7)
		var g: float = float(p["gain"]) * (1.0 if i % 4 == 0 else 0.75) * _rng.randf_range(0.88, 1.05)
		_mix(_notes[key], _at(bar_start + i), g, pan, float(p["send"]))


func _play_bells(chord: Array, bar_start: int, steps: int) -> void:
	var tones: Array[int] = _voicing(chord, 72)
	var spots: Array[int] = [0, steps / 2 + (steps / 2) % 2 - 2]
	for k: int in range(spots.size()):
		if k > 0 and _rng.randf() < 0.35:
			continue
		var note: int = tones[_rng.randi() % tones.size()] + (12 if _rng.randf() < 0.3 else 0)
		var key: String = "bell:%d" % note
		if not _notes.has(key):
			_notes[key] = _voice("bell", _hz(note), 0.9985, 1.0015, 1.6, [0.002, 0.75, 0.0, 0.1], 5000.0, 1800.0, 0.8, 0.9, 0.0)
		_mix(_notes[key], _at(bar_start + spots[k]), float(_theme["bell_gain"]), -0.5 if k == 0 else 0.5, 0.7)


# Motivo de 2 compases + respuesta con el mismo ritmo y cadencia distinta.
# La melodia de cada letra se guarda, asi vuelve reconocible aunque cambie el acorde.
func _get_melody(id: String) -> Dictionary:
	if _melodies.has(id):
		return _melodies[id]
	var options: Array = (_theme["melody"] as Dictionary)[id]
	var rhythm: String = options[_rng.randi() % options.size()]
	var onsets: Array[Vector2i] = []
	var i: int = 0
	while i < rhythm.length():
		if rhythm[i] == "x":
			var length: int = 1
			while i + length < rhythm.length() and rhythm[i + length] == "-":
				length += 1
			onsets.append(Vector2i(i, length))
			i += length
		else:
			i += 1
	# Contorno en grados de la escala: mayormente grados conjuntos, con arco hacia un punto alto.
	var degrees: Array[int] = []
	var peak: int = int(float(onsets.size()) * _rng.randf_range(0.45, 0.75))
	var cur: int = [0, 2, 4][_rng.randi() % 3]
	for k: int in range(onsets.size()):
		degrees.append(cur)
		var up: float = 0.72 if k < peak else 0.25
		var size: int = [1, 1, 1, 2, 2, 3][_rng.randi() % 6]
		cur += size if _rng.randf() < up else -size
		cur = clampi(cur, -2, 9)
	var melody: Dictionary = {"onsets": onsets, "degrees": degrees, "span": rhythm.length()}
	_melodies[id] = melody
	return melody


func _play_lead(id: String, chords: Array, start: int, steps: int) -> void:
	var p: Dictionary = _theme["lead"]
	var melody: Dictionary = _get_melody(id)
	var onsets: Array = melody["onsets"]
	var degrees: Array = melody["degrees"]
	var span: int = int(melody["span"])
	var total: int = steps * chords.size()
	var phrase: int = 0
	while phrase * span < total:
		for k: int in range(onsets.size()):
			if abort:
				return
			var o: Vector2i = onsets[k]
			var pos: int = phrase * span + o.x
			if pos >= total:
				continue
			var chord: Array = chords[mini(pos / steps, chords.size() - 1)]
			var last: bool = k == onsets.size() - 1
			var degree: int = int(degrees[k])
			if phrase % 2 == 1 and k >= onsets.size() - 3:
				degree -= 2 # la respuesta desciende hacia la cadencia
			var note: int = _degree_to_midi(degree) + int(p["octave"])
			if o.y >= 4 or o.x % 8 == 0 or last:
				note = _snap_to_chord(note, chord)
			else:
				note = _avoid_clash(note, chord)
			var length: int = mini(o.y, total - pos)
			var key: String = "lead:%d:%d" % [note, length]
			if not _notes.has(key):
				var dur: float = float(length) * _step / float(SR) * 0.95
				var d: float = float(p["detune"])
				_notes[key] = _voice(str(p["wave"]), _hz(note), 1.0 - d, 1.0 + d, dur, [0.018, 0.5, 0.72, 0.16], float(p["cut"]), float(p["cut"]) * 0.6, 0.5, 0.65, float(p["vibrato"]))
			_mix(_notes[key], _at(start + pos), float(p["gain"]), 0.12, float(p["send"]))
		phrase += 1


func _degree_to_midi(degree: int) -> int:
	var scale: Array = _theme["scale"]
	var octave: int = floori(float(degree) / float(scale.size()))
	var base: int = 60 + posmod(int(_theme["root"]) - 60, 12)
	if base > 66:
		base -= 12
	return base + octave * 12 + int(scale[posmod(degree, scale.size())])


func _snap_to_chord(note: int, chord: Array) -> int:
	var best: int = note
	var best_dist: int = 99
	for iv: int in Themes.CHORDS[chord[1]]:
		var pc: int = posmod(_chord_root(chord) + iv, 12)
		for cand: int in range(note - 6, note + 7):
			if posmod(cand, 12) == pc and absi(cand - note) < best_dist:
				best_dist = absi(cand - note)
				best = cand
	return best


# Si el acorde altera un grado de la escala (p. ej. la sensible en un V7), la melodia lo sigue.
func _avoid_clash(note: int, chord: Array) -> int:
	var scale: Array = _theme["scale"]
	for iv: int in Themes.CHORDS[chord[1]]:
		var tone: int = _chord_root(chord) + iv
		if scale.has(posmod(tone - int(_theme["root"]), 12)):
			continue
		for side: int in [-1, 1]:
			if posmod(note + side - tone, 12) == 0:
				return note + side
	return note


func _play_drums(s: Dictionary, start: int, last_section: bool) -> void:
	if not s.has("drums"):
		return
	var kit: Dictionary = (_theme["drums"] as Dictionary)[s["drums"]]
	var steps: int = int(s["steps"])
	var bars: int = (s["chords"] as Array).size()
	var soft: bool = str(s["drums"]) == "soft"
	var lofi: float = 0.8 if bool(_theme["lofi"]) else 1.0
	var acoustic: bool = bool(_theme.get("acoustic", false))
	for bar: int in range(bars):
		for i: int in range(steps):
			var step: int = start + bar * steps + i
			var at: int = _at(step)
			var fill: bool = bar == bars - 1 and i >= steps - 4 and not soft and not acoustic
			for drum: String in kit:
				var pattern: String = kit[drum]
				var c: String = pattern[i % pattern.length()]
				if c == ".":
					continue
				var g: float = {"X": 1.0, "x": 0.7, "o": 0.32, "O": 0.75}[c]
				match drum:
					"kick":
						_mix(_drum("kick"), at, 0.44 * g * lofi, 0.0, 0.0)
						_add_duck(at, g)
					"snare":
						if not fill:
							_mix(_drum("snare"), at, 0.42 * g * lofi, 0.0, 0.12)
					"rim":
						_mix(_drum("rim"), at, 0.26 * g, -0.25, 0.25)
					"hat":
						var hat_g: float = 0.30 * g * lofi * _rng.randf_range(0.8, 1.1)
						_mix(_drum("open_hat" if c == "O" else "hat"), at, hat_g, 0.3, 0.0)
					"bodhran":
						_mix(_drum("bodhran" if c == "X" else "bodhran_tip"), at, 0.62 * g * _rng.randf_range(0.85, 1.05), 0.05, 0.10)
					"tamb":
						_mix(_drum("tamb"), at, 0.26 * g * _rng.randf_range(0.8, 1.1), 0.42, 0.15)
					"spoon":
						_mix(_drum("spoon"), at, 0.15 * g * _rng.randf_range(0.7, 1.1), -0.45, 0.2)
					"clap":
						for k: int in range(3): # tres parroquianos, no una maquina
							_mix(_drum("clap%d" % k), at + _rng.randi_range(0, 420), 0.12 * g, [-0.6, 0.15, 0.65][k], 0.3)
					"tom":
						_mix(_drum("tom_low"), at, 0.40 * g, 0.35, 0.15)
			if fill:
				var t: int = i - (steps - 4)
				_mix(_drum(["snare", "tom_high", "tom_high", "tom_low"][t]), at, 0.30 + 0.05 * float(t), -0.4 + 0.27 * float(t), 0.15)
	# Un platillo marca la entrada de cada seccion con energia.
	if acoustic:
		return
	if not soft and not bool(_theme["lofi"]):
		_mix(_drum("crash"), _at(start), 0.26, -0.3, 0.2)
	elif last_section:
		_mix(_drum("open_hat"), _at(start), 0.12, -0.3, 0.3)


# --- Sintesis -------------------------------------------------------------

# Tabla de un ciclo con armonicos limitados para no generar aliasing.
func _table(wave: String, freq: float) -> PackedFloat32Array:
	var harmonics: int = clampi(int(float(SR) * 0.45 / freq), 1, 48)
	if harmonics > 8:
		harmonics = harmonics / 4 * 4
	var key: String = "%s:%d" % [wave, harmonics]
	if wave == "fiddle":
		key += ":%d" % int(freq)
	if _tables.has(key):
		return _tables[key]
	var t: PackedFloat32Array = _silence(TABLE_SIZE)
	var partials: Dictionary = {}
	match wave:
		"saw":
			for h: int in range(1, harmonics + 1):
				partials[h] = 0.6 / float(h)
		"square":
			for h: int in range(1, harmonics + 1, 2):
				partials[h] = 0.75 / float(h)
		"tri":
			for h: int in range(1, harmonics + 1, 2):
				partials[h] = 0.85 / float(h * h) * (1.0 if h % 4 == 1 else -1.0)
		"keys":
			partials = {1: 0.8, 2: 0.22, 3: 0.10, 4: 0.12, 7: 0.05}
		"bell":
			partials = {1: 0.7, 3: 0.24, 4: 0.12, 6: 0.14, 9: 0.06}
		"flute":
			partials = {1: 0.82, 2: 0.24, 3: 0.09, 4: 0.03}
		"fiddle":
			for h: int in range(1, mini(harmonics, 24) + 1):
				# Serie de sierra con el cuerpo de madera realzando ~500 y ~2500 Hz
				var fh: float = freq * float(h)
				partials[h] = 0.42 / float(h) * (1.0 + 0.9 * exp(-pow((fh - 520.0) / 260.0, 2.0)) + 1.3 * exp(-pow((fh - 2500.0) / 800.0, 2.0)))
		"reed":
			partials = {1: 0.42, 2: 0.36, 3: 0.27, 4: 0.20, 5: 0.15, 6: 0.10, 8: 0.06}
		"organ":
			partials = {1: 0.5, 2: 0.36, 3: 0.24, 4: 0.20, 6: 0.12, 8: 0.09, 10: 0.04}
		_:
			partials = {1: 0.9}
	for h: int in partials:
		if h > harmonics:
			continue
		var g: float = float(partials[h])
		var w: float = TAU * float(h) / float(TABLE_SIZE)
		for i: int in range(TABLE_SIZE):
			t[i] += sin(w * float(i)) * g
	_tables[key] = t
	return t


# Dos osciladores (freq*ratio_a, freq*ratio_b) -> filtro de estado variable -> ADSR.
# env = [ataque, caida, sosten, release] en segundos (sosten 0..1).
func _voice(
	wave: String, freq: float, ratio_a: float, ratio_b: float, dur: float, env: Array,
	cut_start: float, cut_end: float, cut_time: float, damp: float, vibrato: float
) -> PackedFloat32Array:
	var attack: float = env[0]
	var decay: float = env[1]
	var sustain: float = env[2]
	var release: float = env[3]
	var count: int = int((dur + release) * float(SR))
	count = (count / BLOCK + 1) * BLOCK
	var out: PackedFloat32Array = _silence(count)
	var tab: PackedFloat32Array = _table(wave, freq * maxf(ratio_a, ratio_b))
	var inc: float = freq * float(TABLE_SIZE) / float(SR)
	var pa: float = 0.0 if vibrato > 0.0 or dur < 0.6 else _rng.randf() * TABLE_SIZE
	var pb: float = pa + (0.0 if dur < 0.6 else TABLE_SIZE * 0.31)
	var low: float = 0.0
	var band: float = 0.0
	var q: float = damp * 1.4
	# Este filtro diverge si f^2 + 2qf >= 4: se limita con margen.
	var f_max: float = (sqrt(q * q + 4.0) - q) * 0.88
	var e: float = 0.0
	var end_level: float = 0.0
	for b: int in range(count / BLOCK):
		var t: float = float((b + 1) * BLOCK) / float(SR)
		var target: float
		if t < attack:
			target = t / attack
		else:
			target = sustain + (1.0 - sustain) * exp(-(t - attack) * 3.0 / decay) if decay > 0.0 else 1.0
		if t > dur:
			if end_level <= 0.0:
				end_level = maxf(e, 0.0001)
			target = end_level * pow(maxf(0.0, 1.0 - (t - dur) / release), 2.0)
		var de: float = (target - e) / float(BLOCK)
		var cut: float = cut_end + (cut_start - cut_end) * exp(-t * 3.0 / cut_time)
		var f: float = minf(2.0 * sin(PI * minf(cut, 6000.0) / float(SR)), f_max)
		var bend: float = 1.0
		if vibrato > 0.0:
			bend += vibrato * sin(t * TAU * 5.2) * clampf((t - 0.22) * 3.0, 0.0, 1.0)
		var ia: float = inc * ratio_a * bend
		var ib: float = inc * ratio_b * bend
		for i: int in range(b * BLOCK, (b + 1) * BLOCK):
			e += de
			low += f * band
			band += f * ((tab[int(pa) & TABLE_MASK] + tab[int(pb) & TABLE_MASK]) * 0.5 - low - q * band)
			pa += ia
			pb += ib
			out[i] = low * e
	return out


# Cuerda pulsada (Karplus-Strong): bright 0..1 dureza de la pua, damp perdida por vuelta,
# spot posicion de la pulsacion (fraccion de la cuerda).
func _pluck(freq: float, dur: float, bright: float, damp: float, spot: float) -> PackedFloat32Array:
	var period: float = float(SR) / freq - 0.5
	var size: int = int(period)
	var frac: float = period - float(size)
	var ap: float = (1.0 - frac) / (1.0 + frac)
	var raw: PackedFloat32Array = _silence(size)
	var lp: float = 0.0
	var mean: float = 0.0
	for i: int in range(size):
		lp += (0.18 + 0.75 * bright) * (_rng.randf_range(-1.0, 1.0) - lp)
		raw[i] = lp
		mean += lp / float(size)
	var line: PackedFloat32Array = _silence(size)
	var gap: int = maxi(1, int(float(size) * spot))
	var peak: float = 0.001
	for i: int in range(size):
		line[i] = raw[i] - raw[posmod(i - gap, size)]
		peak = maxf(peak, absf(line[i]))
	for i: int in range(size):
		line[i] *= 0.8 / peak
	var count: int = int(dur * float(SR))
	var out: PackedFloat32Array = _silence(count)
	var fade: int = int(0.05 * float(SR))
	var w: int = 0
	var prev: float = line[size - 1]
	var x1: float = 0.0
	var y1: float = 0.0
	var body: float = 0.0
	for i: int in range(count):
		var v: float = line[w]
		var avg: float = (v + prev) * 0.5 * damp
		prev = v
		y1 = ap * (avg - y1) + x1
		x1 = avg
		line[w] = y1
		w += 1
		if w == size:
			w = 0
		body += 0.16 * (v - body)
		out[i] = (v * 0.6 + body * 0.9) * minf(1.0, float(count - i) / float(fade))
	return out


func _drum(id: String) -> PackedFloat32Array:
	var key: String = "drum:" + id
	if _notes.has(key):
		return _notes[key]
	var out: PackedFloat32Array
	match id:
		"kick":
			out = _drum_tone(0.30, 150.0, 46.0, 26.0, 5.0, 0.12, 0.04)
		"tom_high":
			out = _drum_tone(0.28, 210.0, 130.0, 14.0, 4.5, 0.10, 0.05)
		"tom_low":
			out = _drum_tone(0.36, 150.0, 82.0, 12.0, 4.2, 0.10, 0.05)
		"snare":
			out = _drum_tone(0.24, 260.0, 185.0, 30.0, 6.0, 0.85, 0.20)
		"rim":
			out = _drum_tone(0.07, 900.0, 640.0, 40.0, 6.0, 0.25, 0.02)
		"hat":
			out = _drum_noise(0.06, 5.0)
		"bodhran":
			out = _drum_tone(0.42, 128.0, 74.0, 22.0, 4.6, 0.10, 0.02)
		"bodhran_tip":
			out = _drum_tone(0.20, 205.0, 142.0, 30.0, 5.5, 0.16, 0.015)
		"spoon":
			out = _drum_tone(0.05, 1750.0, 1450.0, 40.0, 7.0, 0.35, 0.008)
		"tamb":
			out = _drum_noise(0.16, 5.0)
			for i: int in range(out.size()):
				var s: float = float(i) / float(SR)
				out[i] = out[i] * 0.7 + (sin(s * TAU * 6100.0) + sin(s * TAU * 7730.0) + sin(s * TAU * 8890.0)) * 0.10 * exp(-s * 24.0)
		"clap0", "clap1", "clap2":
			out = _silence(int(0.11 * SR))
			var low: float = 0.0
			var tone: float = 0.24 + 0.07 * float(int(id.right(1)))
			var hp: float = 0.0
			for i: int in range(out.size()):
				var s: float = float(i) / float(SR)
				low += tone * (_rng.randf_range(-1.0, 1.0) - low)
				hp += 0.10 * (low - hp)
				out[i] = (low - hp) * 1.8 * exp(-s * 42.0) * minf(1.0, float(i) / 10.0)
		"open_hat":
			out = _drum_noise(0.26, 4.0)
		_:
			out = _drum_noise(1.5, 4.5)
	_notes[key] = out
	return out


func _drum_tone(dur: float, f0: float, f1: float, bend: float, decay: float, noise: float, noise_time: float) -> PackedFloat32Array:
	var count: int = int(dur * SR)
	var out: PackedFloat32Array = _silence(count)
	var phase: float = 0.0
	var prev: float = 0.0
	for i: int in range(count):
		var s: float = float(i) / float(SR)
		var t: float = float(i) / float(count)
		phase += (f1 + (f0 - f1) * exp(-s * bend)) / float(SR)
		var n: float = _rng.randf_range(-1.0, 1.0)
		var hp: float = n - prev * 0.6
		prev = n
		var v: float = tanh(sin(phase * TAU) * 1.4) * exp(-t * decay) + hp * noise * 0.6 * exp(-s / noise_time * 2.0)
		out[i] = v * (1.0 - t) * minf(1.0, float(i) / 12.0)
	return out


func _drum_noise(dur: float, decay: float) -> PackedFloat32Array:
	var count: int = int(dur * SR)
	var out: PackedFloat32Array = _silence(count)
	var n1: float = 0.0
	var n2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var n: float = _rng.randf_range(-1.0, 1.0)
		out[i] = (n - 2.0 * n1 + n2) * 0.42 * exp(-t * decay) * (1.0 - t)
		n2 = n1
		n1 = n
	return out


# --- Mezcla ---------------------------------------------------------------

func _mix(src: PackedFloat32Array, at: int, gain: float, pan: float, send: float) -> void:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var e: PackedFloat32Array = _send
	var gl: float = gain * cos((pan + 1.0) * PI * 0.25) * 1.414
	var gr: float = gain * sin((pan + 1.0) * PI * 0.25) * 1.414
	var gs: float = gain * send
	var n: int = src.size()
	var done: int = 0
	var pos: int = at % _len
	while done < n:
		var chunk: int = mini(n - done, _len - pos)
		var off: int = pos - done
		if gs > 0.0:
			for i: int in range(done, done + chunk):
				var v: float = src[i]
				l[off + i] += v * gl
				r[off + i] += v * gr
				e[off + i] += v * gs
		else:
			for i: int in range(done, done + chunk):
				l[off + i] += src[i] * gl
				r[off + i] += src[i] * gr
		done += chunk
		pos = 0


func _mix_pad(a: PackedFloat32Array, b: PackedFloat32Array, at: int, gain: float) -> void:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var d: PackedFloat32Array = _duck
	var n: int = a.size()
	var done: int = 0
	var pos: int = at % _len
	while done < n:
		var chunk: int = mini(n - done, _len - pos)
		var off: int = pos - done
		for i: int in range(done, done + chunk):
			var g: float = gain * d[off + i]
			l[off + i] += a[i] * g
			r[off + i] += b[i] * g
		done += chunk
		pos = 0


func _add_duck(at: int, strength: float) -> void:
	var depth: float = float((_theme["pad"] as Dictionary)["duck"]) * strength
	var ramp: int = int(0.24 * SR)
	for i: int in range(ramp):
		var t: float = float(i) / float(ramp)
		var dip: float = depth * (1.0 - t) * (1.0 - t) * minf(1.0, float(i) / 90.0)
		var p: int = (at + i) % _len
		_duck[p] = minf(_duck[p], 1.0 - dip)


func _add_vinyl() -> void:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var hiss: float = 0.0
	for i: int in range(_len):
		hiss += 0.35 * (_rng.randf_range(-0.012, 0.012) - hiss)
		l[i] += hiss
		r[i] -= hiss
	for _c: int in range(int(float(_len) / float(SR) * 5.0)):
		var at: int = _rng.randi_range(0, _len - 40)
		var amp: float = _rng.randf_range(0.01, 0.06)
		var pan: float = _rng.randf()
		for k: int in range(24):
			var v: float = amp * exp(-float(k) * 0.3) * (1.0 if k % 2 == 0 else -1.0)
			l[at + k] += v * pan
			r[at + k] += v * (1.0 - pan)


# Eco ping-pong circular: la primera vuelta solo llena la linea de retardo.
func _apply_echo() -> void:
	var delay: int = int(_step * float(_theme["echo_steps"]))
	var fb: float = float(_theme["echo_feedback"])
	var s: PackedFloat32Array = _send
	var line_l: PackedFloat32Array = _silence(delay)
	var line_r: PackedFloat32Array = _silence(delay)
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var w: int = 0
	var lp_l: float = 0.0
	var lp_r: float = 0.0
	for i: int in range(maxi(0, _len - delay * 10), _len):
		var a: float = line_l[w]
		var b: float = line_r[w]
		lp_l += 0.5 * (b - lp_l)
		lp_r += 0.5 * (a - lp_r)
		line_l[w] = s[i] + lp_l * fb
		line_r[w] = lp_r * fb
		w += 1
		if w == delay:
			w = 0
	for i: int in range(_len):
		var a: float = line_l[w]
		var b: float = line_r[w]
		lp_l += 0.5 * (b - lp_l)
		lp_r += 0.5 * (a - lp_r)
		line_l[w] = s[i] + lp_l * fb
		line_r[w] = lp_r * fb
		l[i] += a
		r[i] += b
		w += 1
		if w == delay:
			w = 0


# Sala pequena: cuatro peines con absorcion alimentados por el envio de eco, a media frecuencia
# (la cola es opaca y asi cuesta la mitad). Circular como el eco.
func _apply_room(amount: float) -> void:
	var s: PackedFloat32Array = _send
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var line: PackedFloat32Array = _silence(2048)
	var i0: int = 0
	var i1: int = 0
	var i2: int = 0
	var i3: int = 0
	var d0: float = 0.0
	var d1: float = 0.0
	var d2: float = 0.0
	var d3: float = 0.0
	var old_l: float = 0.0
	var old_r: float = 0.0
	var half: int = _len / 2
	for i: int in range(-SR / 2, half):
		var at: int = i * 2 if i >= 0 else i * 2 + half * 2
		var x: float = (s[at] + s[at + 1]) * 0.5
		var a: float = line[i0]
		var b: float = line[512 + i1]
		var c: float = line[1024 + i2]
		var d: float = line[1536 + i3]
		d0 += 0.75 * (a - d0)
		d1 += 0.75 * (b - d1)
		d2 += 0.75 * (c - d2)
		d3 += 0.75 * (d - d3)
		line[i0] = x + d0 * 0.80
		line[512 + i1] = x + d1 * 0.79
		line[1024 + i2] = x + d2 * 0.78
		line[1536 + i3] = x + d3 * 0.77
		i0 = i0 + 1 if i0 < 326 else 0
		i1 = i1 + 1 if i1 < 371 else 0
		i2 = i2 + 1 if i2 < 405 else 0
		i3 = i3 + 1 if i3 < 453 else 0
		var wet_l: float = (a - c) * amount
		var wet_r: float = (b - d) * amount
		if i >= 0:
			l[at] += (old_l + wet_l) * 0.5
			l[at + 1] += wet_l
			r[at] += (old_r + wet_r) * 0.5
			r[at + 1] += wet_r
		old_l = wet_l
		old_r = wet_r


# Murmullo de parroquianos, chimenea y alguna jarra. Casi inaudible a proposito.
func _add_tavern(amount: float) -> void:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var lp_l: float = 0.0
	var lp_r: float = 0.0
	var hp_l: float = 0.0
	var hp_r: float = 0.0
	var turn: float = TAU / float(_len)
	var mod_l: float = 0.0
	var mod_r: float = 0.0
	var old_l: float = 0.0
	var old_r: float = 0.0
	# Ruido grave: basta un valor cada 4 muestras e interpolar
	for i: int in range(0, _len - 3, 4):
		if i % 64 == 0:
			# Ciclos enteros por vuelta: el vaiven tampoco tiene costura
			var t: float = float(i) * turn
			mod_l = (0.55 + 0.25 * sin(t * 61.0) + 0.20 * sin(t * 233.0 + 1.0)) * amount
			mod_r = (0.55 + 0.25 * sin(t * 53.0 + 2.0) + 0.20 * sin(t * 271.0)) * amount
		lp_l += 0.40 * (_rng.randf_range(-1.0, 1.0) - lp_l)
		lp_r += 0.40 * (_rng.randf_range(-1.0, 1.0) - lp_r)
		hp_l += 0.18 * (lp_l - hp_l)
		hp_r += 0.18 * (lp_r - hp_r)
		var v_l: float = (lp_l - hp_l) * mod_l * 0.5
		var v_r: float = (lp_r - hp_r) * mod_r * 0.5
		var s_l: float = (v_l - old_l) * 0.25
		var s_r: float = (v_r - old_r) * 0.25
		for k: int in range(4):
			old_l += s_l
			old_r += s_r
			l[i + k] += old_l
			r[i + k] += old_r
	var seconds: float = float(_len) / float(SR)
	for _c: int in range(int(seconds * 3.0)):
		_mix(_drum("spoon"), _rng.randi_range(0, _len - 1), amount * _rng.randf_range(0.15, 0.9), _rng.randf_range(0.3, 0.9), 0.0)
	var mug: PackedFloat32Array = _voice("bell", 1870.0, 1.0, 1.31, 0.12, [0.001, 0.09, 0.0, 0.05], 5000.0, 2500.0, 0.1, 0.8, 0.0)
	for _c: int in range(int(seconds / 11.0)):
		_mix(mug, _rng.randi_range(0, _len - 1), amount * 0.9, _rng.randf_range(-0.8, 0.8), 0.0)


# Corriente grave de galería y gotas sueltas con eco, sin costura en el bucle.
func _add_cave_ambience(amount: float) -> void:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var lp_l: float = 0.0
	var lp_r: float = 0.0
	var turn: float = TAU / float(_len)
	var mod_l: float = 0.0
	var mod_r: float = 0.0
	var old_l: float = 0.0
	var old_r: float = 0.0
	for i: int in range(0, _len - 3, 4):
		if i % 64 == 0:
			var t: float = float(i) * turn
			mod_l = (0.55 + 0.30 * sin(t * 7.0) + 0.15 * sin(t * 19.0 + 0.8)) * amount
			mod_r = (0.55 + 0.30 * sin(t * 9.0 + 1.4) + 0.15 * sin(t * 23.0 + 2.1)) * amount
		lp_l += 0.045 * (_rng.randf_range(-1.0, 1.0) - lp_l)
		lp_r += 0.045 * (_rng.randf_range(-1.0, 1.0) - lp_r)
		var v_l: float = lp_l * mod_l
		var v_r: float = lp_r * mod_r
		var s_l: float = (v_l - old_l) * 0.25
		var s_r: float = (v_r - old_r) * 0.25
		for k: int in range(4):
			old_l += s_l
			old_r += s_r
			l[i + k] += old_l
			r[i + k] += old_r
	# Gotas de agua resonantes con ligero barrido ascendente
	var seconds: float = float(_len) / float(SR)
	var drop_count: int = maxi(4, int(seconds * 0.32))
	for d: int in range(drop_count):
		var f0: float = _rng.randf_range(620.0, 1180.0)
		var drop: PackedFloat32Array = _drum_tone(0.11, f0 * 0.82, f0 * 1.24, 18.0, 8.5, 0.0, 0.02)
		var at: int = _rng.randi_range(0, _len - 1)
		var pan: float = _rng.randf_range(-0.75, 0.75)
		_mix(drop, at, amount * _rng.randf_range(0.7, 1.4), pan, 0.0)
		# Pequeño eco manual de la gota dentro de la galería
		_mix(drop, at + int(0.26 * SR), amount * 0.45, -pan * 0.7, 0.0)
		_mix(drop, at + int(0.54 * SR), amount * 0.22, pan * 0.5, 0.0)


# Nivel uniforme entre temas, saturacion suave y conversion a PCM de 16 bits.
func _master() -> AudioStreamWAV:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var sum_l: float = 0.0
	var sum_r: float = 0.0
	var energy: float = 0.0
	for i: int in range(_len):
		var a: float = l[i]
		var b: float = r[i]
		sum_l += a
		sum_r += b
		energy += a * a + b * b
	var dc_l: float = sum_l / float(_len)
	var dc_r: float = sum_r / float(_len)
	var gain: float = TARGET_RMS * float(_theme["level"]) / maxf(0.0001, sqrt(energy / float(_len * 2)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(_len * 4)
	for i: int in range(_len):
		pcm.encode_s16(i * 4, int(tanh((l[i] - dc_l) * gain) * 32000.0))
		pcm.encode_s16(i * 4 + 2, int(tanh((r[i] - dc_r) * gain) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = _len
	wav.data = pcm
	return wav
