extends RefCounted
# Toca partituras de 8 bits con los cuatro canales de una consola clasica: dos pulsos, un
# triangulo y ruido. Misma interfaz que music_composer.gd: render() corre en un hilo y `abort`
# lo detiene desde fuera.
#
# Partitura (src/core/audio/boss_scores/<jefe>.gd, constante SCORE):
#   bpm, steps (semicorcheas por compas, 16 si falta), level (volumen, 1.0 si falta)
#   instruments : nombre -> ver INST
#   patterns    : nombre -> {"p1": [instrumento, notas], "p2": [...], "tri": notas, "noise": {golpe: ritmo}}
#   order       : patrones en orden de escucha
#   loop_from   : indice de `order` al que vuelve el bucle (lo anterior es introduccion)
# Notas: "E5:2 G#4:1 .:4 -:2 | %"  nota:semicorcheas, "." silencio, "-" alarga la anterior,
#   "|" separa compases y "%" repite el compas previo. C4 = do central.
# Ritmos: un caracter por semicorchea, X fuerte, x normal, o suave, "." nada. Se repiten hasta
#   llenar el patron. Golpes: kick, snare, hat, open, tom, crash.

const Scores := preload("res://src/core/audio/boss_scores.gd")
const SR: int = 22050
const TICK: int = 367 # el chip actualiza volumen, tono y ciclo 60 veces por segundo
const TARGET_RMS: float = 0.105 # algo menos que el resto: los pulsos suenan mas fuertes
const DRUMS: Array[String] = ["kick", "snare", "hat", "open", "tom", "crash"]
const PITCH: Dictionary = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

# Valores por defecto de un instrumento de pulso.
const INST: Dictionary = {
	"duty": [0.25], # ciclo por tick; el ultimo se mantiene. 0.125 nasal, 0.25 brillante, 0.5 hueco
	"attack": 0.0, "decay": 0.25, "sustain": 0.55, "release": 0.03, # segundos y nivel 0..1
	"gate": 0.92, # parte de la nota que suena
	"vibrato": 0.0, "vib_delay": 0.16, "vib_rate": 6.0, # semitonos, segundos, Hz
	"slide": 0.0, # semitonos desde los que entra la nota
	"arp": [0], # semitonos que rotan a cada tick: acordes de una sola voz
	"echo": 0.0, "echo_steps": 3, # copia suave y retrasada
	"gain": 1.0,
}

var abort: bool = false

var _left: PackedFloat32Array
var _right: PackedFloat32Array
var _len: int = 0
var _loop: int = 0
var _step: float = 0.0
var _notes: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func render(theme_id: String, _seed_value: int) -> AudioStreamWAV:
	if not Scores.SCORES.has(theme_id):
		return null
	return render_score(Scores.SCORES[theme_id] as Dictionary)


func render_score(score: Dictionary) -> AudioStreamWAV:
	_rng.seed = 2
	_step = 15.0 / float(score["bpm"]) * float(SR)
	var steps: int = int(score.get("steps", 16))
	var order: Array = score["order"]
	var patterns: Dictionary = score["patterns"]
	var starts: Array[int] = []
	var total: int = 0
	for id: String in order:
		starts.append(total)
		total += pattern_bars(patterns[id], steps) * steps
	_len = int(float(total) * _step)
	_loop = int(float(starts[int(score.get("loop_from", 0))]) * _step)
	_left = PackedFloat32Array()
	_left.resize(_len)
	_right = _left.duplicate()
	for i: int in range(order.size()):
		var p: Dictionary = patterns[order[i]]
		var bars: int = pattern_bars(p, steps)
		for ch: String in ["p1", "p2"]:
			if p.has(ch):
				var part: Array = p[ch]
				_play_pulse(score["instruments"][part[0]], parse(str(part[1]), steps), starts[i], -0.22 if ch == "p1" else 0.24)
		if p.has("tri"):
			_play_triangle(parse(str(p["tri"]), steps), starts[i])
		if p.has("noise"):
			_play_drums(p["noise"], starts[i], bars * steps)
		if abort:
			return null
	return _master(float(score.get("level", 1.0)))


# --- Lectura ---------------------------------------------------------------

## Notas de un canal: [paso, duracion, nota MIDI].
static func parse(text: String, steps: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var pos: int = 0
	for bar: String in _bars(text):
		for token: String in bar.split(" ", false):
			var parts: PackedStringArray = token.split(":")
			var length: int = int(parts[1])
			if parts[0] == "-":
				if not out.is_empty():
					out[-1].y += length
			elif parts[0] != ".":
				out.append(Vector3i(pos, length, midi(parts[0])))
			pos += length
	return out


static func _bars(text: String) -> Array[String]:
	var out: Array[String] = []
	for bar: String in text.split("|"):
		bar = bar.replace("\n", " ").replace("\t", " ").strip_edges()
		out.append(out[-1] if bar == "%" and not out.is_empty() else bar)
	return out


static func midi(note: String) -> int:
	var n: int = int(PITCH[note[0]])
	for c: String in note.substr(1, note.length() - 2):
		n += 1 if c == "#" else -1
	return n + 12 * (int(note.right(1)) + 1)


static func pattern_bars(p: Dictionary, steps: int) -> int:
	for ch: String in ["p1", "p2", "tri"]:
		if p.has(ch):
			return _bars(str(p[ch][1]) if ch != "tri" else str(p[ch])).size()
	for d: String in p.get("noise", {}):
		return maxi(1, str(p["noise"][d]).length() / steps)
	return 1


static func seconds(score: Dictionary) -> float:
	var steps: int = int(score.get("steps", 16))
	var n: int = 0
	for id: String in score["order"]:
		n += pattern_bars(score["patterns"][id], steps) * steps
	return float(n) * 15.0 / float(score["bpm"])


## Errores de escritura de una partitura; vacio si esta bien.
static func validate(score: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	var steps: int = int(score.get("steps", 16))
	var token_re := RegEx.create_from_string("^([A-G](#|b)?[1-7]|\\.|-):[0-9]+$")
	for name: String in score["instruments"]:
		for key: String in score["instruments"][name]:
			if not INST.has(key):
				bad.append("instrumento %s: clave desconocida %s" % [name, key])
	for id: String in score["order"]:
		if not score["patterns"].has(id):
			bad.append("order: no existe el patron %s" % id)
	if int(score.get("loop_from", 0)) >= (score["order"] as Array).size():
		bad.append("loop_from fuera de order")
	for id: String in score["patterns"]:
		var p: Dictionary = score["patterns"][id]
		var count: int = pattern_bars(p, steps)
		for ch: String in p:
			if ch == "noise":
				for d: String in p[ch]:
					var rhythm: String = str(p[ch][d])
					if not d in DRUMS:
						bad.append("%s: golpe desconocido %s" % [id, d])
					if rhythm.length() % steps != 0 or (count * steps) % maxi(1, rhythm.length()) != 0 or not rhythm.replace("X", "").replace("x", "").replace("o", "").replace(".", "").is_empty():
						bad.append("%s: ritmo de %s mal escrito (%d pasos)" % [id, d, rhythm.length()])
				continue
			if not ch in ["p1", "p2", "tri"]:
				bad.append("%s: canal desconocido %s" % [id, ch])
				continue
			if ch != "tri" and not score["instruments"].has(p[ch][0]):
				bad.append("%s/%s: no existe el instrumento %s" % [id, ch, p[ch][0]])
			var bars: Array[String] = _bars(str(p[ch] if ch == "tri" else p[ch][1]))
			if bars.size() != count:
				bad.append("%s/%s: %d compases, se esperaban %d" % [id, ch, bars.size(), count])
			for b: int in range(bars.size()):
				var sum: int = 0
				for token: String in bars[b].split(" ", false):
					if token_re.search(token) == null:
						bad.append("%s/%s compas %d: '%s' no se entiende" % [id, ch, b + 1, token])
					else:
						sum += int(token.get_slice(":", 1))
				if sum != steps:
					bad.append("%s/%s compas %d: suma %d de %d" % [id, ch, b + 1, sum, steps])
	return bad


# --- Canales ---------------------------------------------------------------

static func _hz(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


func _play_pulse(custom: Dictionary, notes: Array[Vector3i], start: int, pan: float) -> void:
	var inst: Dictionary = INST.merged(custom, true)
	for n: Vector3i in notes:
		if abort:
			return
		var key: String = "%d:%d:%d" % [custom.hash(), n.z, n.y]
		if not _notes.has(key):
			_notes[key] = _pulse(inst, n.z, float(n.y) * _step / float(SR))
		var at: int = int(float(start + n.x) * _step)
		_mix(_notes[key], at, 0.20 * float(inst["gain"]), pan)
		if float(inst["echo"]) > 0.0:
			_mix(_notes[key], at + int(float(inst["echo_steps"]) * _step), 0.20 * float(inst["gain"]) * float(inst["echo"]), -pan * 2.2)


func _pulse(inst: Dictionary, note: int, slot: float) -> PackedFloat32Array:
	var dur: float = slot * float(inst["gate"])
	var release: float = maxf(0.004, float(inst["release"]))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int((dur + release) * float(SR)))
	var duty: Array = inst["duty"]
	var arp: Array = inst["arp"]
	var attack: float = float(inst["attack"])
	var sustain: float = float(inst["sustain"])
	var vol: float = 0.0
	var phase: float = 0.0
	var tick: int = 0
	var i: int = 0
	while i < out.size():
		var t: float = float(i) / float(SR)
		var pitch: float = float(note + int(arp[tick % arp.size()]))
		pitch += float(inst["slide"]) * maxf(0.0, 1.0 - t / 0.06)
		if t > float(inst["vib_delay"]):
			pitch += float(inst["vibrato"]) * sin((t - float(inst["vib_delay"])) * TAU * float(inst["vib_rate"]))
		var inc: float = _hz(pitch) / float(SR)
		var w: float = float(duty[mini(tick, duty.size() - 1)])
		var level: float = minf(1.0, (t + 0.001) / attack) if t < attack else sustain + (1.0 - sustain) * exp(-(t - attack) / maxf(0.01, float(inst["decay"])) * 2.5)
		if t > dur:
			level *= maxf(0.0, 1.0 - (t - dur) / release)
		level = roundf(level * 15.0) / 15.0 # volumen de 4 bits
		var dc: float = 2.0 * w - 1.0
		for k: int in range(i, mini(i + TICK, out.size())):
			vol += (level - vol) * 0.12
			var v: float = 1.0 if phase < w else -1.0
			# Flancos suavizados (polyBLEP): sin ellos los agudos chirrian
			if phase < inc:
				var a: float = phase / inc
				v += a + a - a * a - 1.0
			elif phase > 1.0 - inc:
				var a: float = (phase - 1.0) / inc
				v += a * a + a + a + 1.0
			var q: float = phase - w
			if q < 0.0:
				q += 1.0
			if q < inc:
				var a: float = q / inc
				v -= a + a - a * a - 1.0
			elif q > 1.0 - inc:
				var a: float = (q - 1.0) / inc
				v -= a * a + a + a + 1.0
			out[k] = (v - dc) * vol
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
		tick += 1
		i += TICK
	_fade_end(out)
	return out


# Triangulo de 16 escalones a volumen fijo, como el del chip: es el bajo.
func _play_triangle(notes: Array[Vector3i], start: int) -> void:
	for n: Vector3i in notes:
		if abort:
			return
		var key: String = "tri:%d:%d" % [n.z, n.y]
		if not _notes.has(key):
			var out: PackedFloat32Array = PackedFloat32Array()
			out.resize(int(float(n.y) * _step * 0.90))
			var inc: float = _hz(float(n.z)) / float(SR)
			var phase: float = 0.25
			var smooth: float = 0.0
			for i: int in range(out.size()):
				var raw: float = roundf((1.0 - absf(phase * 2.0 - 1.0)) * 15.0) / 7.5 - 1.0
				smooth += 0.7 * (raw - smooth)
				out[i] = smooth * minf(1.0, float(i) / 30.0)
				phase += inc
				if phase >= 1.0:
					phase -= 1.0
			_fade_end(out)
			_notes[key] = out
		_mix(_notes[key], int(float(start + n.x) * _step), 0.40, 0.0)


func _play_drums(parts: Dictionary, start: int, count: int) -> void:
	for id: String in parts:
		var rhythm: String = str(parts[id])
		for i: int in range(count):
			var c: String = rhythm[i % rhythm.length()]
			if c != ".":
				_mix(_drum(id), int(float(start + i) * _step), {"X": 1.0, "x": 0.72, "o": 0.42}[c], 0.12 if id in ["hat", "open"] else 0.0)


func _drum(id: String) -> PackedFloat32Array:
	var key: String = "drum:" + id
	if _notes.has(key):
		return _notes[key]
	# [duracion, caida, muestras por valor de ruido, ruido, tono inicial, tono final, tono]
	var p: Array = {
		"kick": [0.15, 26.0, 9.0, 0.10, 190.0, 42.0, 0.62],
		"snare": [0.17, 22.0, 2.0, 0.34, 240.0, 150.0, 0.22],
		"hat": [0.045, 85.0, 1.0, 0.15, 0.0, 0.0, 0.0],
		"open": [0.20, 17.0, 1.0, 0.14, 0.0, 0.0, 0.0],
		"tom": [0.20, 16.0, 7.0, 0.08, 230.0, 85.0, 0.50],
		"crash": [0.85, 4.8, 1.0, 0.24, 0.0, 0.0, 0.0],
	}[id]
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(float(p[0]) * float(SR)))
	var hold: int = int(p[2])
	var bit: float = 1.0
	var phase: float = 0.0
	for i: int in range(out.size()):
		var t: float = float(i) / float(SR)
		if i % hold == 0:
			bit = 1.0 if _rng.randf() < 0.5 else -1.0
		var env: float = exp(-t * float(p[1]))
		phase += (float(p[5]) + (float(p[4]) - float(p[5])) * exp(-t * 34.0)) / float(SR)
		out[i] = bit * env * float(p[3]) + (absf(fposmod(phase, 1.0) * 4.0 - 2.0) - 1.0) * env * float(p[6])
	_fade_end(out)
	_notes[key] = out
	return out


static func _fade_end(out: PackedFloat32Array) -> void:
	var n: int = mini(60, out.size())
	for i: int in range(n):
		out[out.size() - 1 - i] *= float(i) / float(n)


# Lo que pasa del final sigue sonando al volver al punto de bucle.
func _mix(src: PackedFloat32Array, at: int, gain: float, pan: float) -> void:
	var gl: float = gain * cos((pan + 1.0) * PI * 0.25) * 1.414
	var gr: float = gain * sin((pan + 1.0) * PI * 0.25) * 1.414
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	if at >= _len:
		at = _loop + (at - _len) % (_len - _loop)
	for i: int in range(src.size()):
		if at >= _len:
			at = _loop
		l[at] += src[i] * gl
		r[at] += src[i] * gr
		at += 1


func _master(level: float) -> AudioStreamWAV:
	var energy: float = 0.0
	for i: int in range(_len):
		energy += _left[i] * _left[i] + _right[i] * _right[i]
	var gain: float = TARGET_RMS * level / maxf(0.0001, sqrt(energy / float(_len * 2)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(_len * 4)
	for i: int in range(_len):
		pcm.encode_s16(i * 4, int(tanh(_left[i] * gain) * 32000.0))
		pcm.encode_s16(i * 4 + 2, int(tanh(_right[i] * gain) * 32000.0))
	_notes.clear()
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = _loop
	wav.loop_end = _len
	wav.data = pcm
	return wav
