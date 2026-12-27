class_name MealJingle
extends RefCounted
## Pieza breve de taberna para la escena de comer de Moraga.
## Apta para renderizar en un hilo: no toca nodos ni autoloads y no lleva bucle.

const Composer := preload("res://src/core/audio/music_composer.gd")
const SR: int = Composer.SR
const LENGTH: float = 7.2
const TARGET_RMS: float = 0.124

## Segundos exactos de los momentos clave que sincronizan la animación.
const BEATS: Dictionary = {
	"cook": 0.0,
	"toss": 1.8,
	"serve": 2.6,
	"eat": 3.4,
	"finale": 5.6,
}

var _c: RefCounted
var _left: PackedFloat32Array
var _right: PackedFloat32Array
var _send: PackedFloat32Array
var _len: int = 0


func render() -> AudioStreamWAV:
	_c = Composer.new()
	(_c._rng as RandomNumberGenerator).seed = 418927
	_len = int(round(LENGTH * float(SR)))
	_left = _silence(_len)
	_right = _silence(_len)
	_send = _silence(_len)

	_section_cook()
	_section_toss()
	_section_serve()
	_section_eat()
	_section_finale()
	_apply_room(0.26)
	var wav: AudioStreamWAV = _master()
	_c = null
	return wav


# --- Secciones musicales (re mayor, 150 BPM -> negra 0,40 s) ------------------

# 0,0..1,8 s: ritmo de taberna que acelera mientras Moraga saltea los ingredientes.
func _section_cook() -> void:
	# Acordes de laúd: D -> G -> A7
	_strum([50, 57, 62, 66], 0.00, 0.34, -0.22)
	_strum([57, 62, 66], 0.20, 0.20, -0.22)
	_strum([50, 57, 62, 66], 0.40, 0.32, -0.22)
	_strum([57, 62, 66], 0.60, 0.20, -0.22)
	_strum([55, 59, 62, 67], 0.80, 0.34, -0.22)
	_strum([59, 62, 67], 1.00, 0.22, -0.22)
	_strum([52, 57, 61, 67], 1.20, 0.36, -0.22)
	_strum([57, 61, 64, 67], 1.40, 0.26, -0.22)
	_strum([57, 61, 64, 67], 1.60, 0.28, -0.22)

	# Bajo pulsado
	for b: Array in [[38, 0.00, 0.35], [45, 0.40, 0.35], [43, 0.80, 0.35], [45, 1.20, 0.28], [40, 1.50, 0.24]]:
		_bass(int(b[0]), float(b[1]), float(b[2]), 0.46)

	# Percusión en crescendo: bodhrán, cucharas y pandereta
	for t: float in [0.00, 0.40, 0.80, 1.20]:
		_hit("bodhran", t, 0.56, 0.04, 0.08)
	for t: float in [0.20, 0.60, 1.00, 1.40, 1.60]:
		_hit("bodhran_tip", t, 0.40, 0.06, 0.08)
	for t: float in [0.20, 0.50, 0.60, 0.90, 1.00, 1.10, 1.30, 1.40, 1.50, 1.60, 1.70]:
		_hit("spoon", t, 0.18 + t * 0.05, -0.42, 0.16)
	for t: float in [0.80, 1.20, 1.40, 1.60]:
		_hit("tamb", t, 0.22, 0.40, 0.14)

	# Motivo alegre de flauta que sube con el fuego
	var melody: Array = [
		[78, 0.00, 0.17], [81, 0.20, 0.17], [83, 0.40, 0.09], [81, 0.50, 0.09], [78, 0.60, 0.17],
		[79, 0.80, 0.17], [83, 1.00, 0.17], [81, 1.20, 0.09], [83, 1.30, 0.09], [85, 1.40, 0.09],
		[83, 1.50, 0.09], [81, 1.60, 0.09], [79, 1.70, 0.09],
	]
	for n: Array in melody:
		_lead("flute", int(n[0]), float(n[1]), float(n[2]), 0.24, 0.24, 0.48)
	# Doble voz juguetona de violín en la segunda mitad
	for n: Array in [[67, 0.80, 0.17], [71, 1.00, 0.17], [69, 1.20, 0.17], [73, 1.40, 0.17], [76, 1.60, 0.17]]:
		_lead("fiddle", int(n[0]), float(n[1]), float(n[2]), 0.20, -0.30, 0.38)


# 1,8..2,6 s: lanzamiento del plato con arpegio ascendente y breve suspiro en el aire.
func _section_toss() -> void:
	var climb: Array[int] = [57, 61, 64, 67, 69, 73, 76, 79]
	for i: int in range(climb.size()):
		var t: float = 1.80 + float(i) * 0.072
		_lute(climb[i], t, 0.36 + float(i) * 0.02, -0.18 + float(i) * 0.05)
		_lead("flute", climb[i] + 12, t, 0.085, 0.18 + float(i) * 0.014, 0.20, 0.45)
	for i: int in range(6):
		var t: float = 1.80 + float(i) * 0.095
		_hit("tom_low" if i < 2 else "tom_high", t, 0.24 + float(i) * 0.035, -0.35 + float(i) * 0.14, 0.15)
		_hit("spoon", t + 0.045, 0.16, 0.38, 0.14)
	# Destello agudo en el punto más alto antes de caer
	_bell(86, 2.38, 0.22, 0.35)


# 2,6..3,4 s: golpe rotundo al servir en la mesa y adorno de taberna.
func _section_serve() -> void:
	_hit("bodhran", 2.60, 0.82, 0.0, 0.12)
	_hit("tamb", 2.60, 0.36, 0.42, 0.22)
	_claps(2.60, 0.28)
	_bass(38, 2.60, 0.52, 0.62)
	_strum([50, 57, 62, 66, 69], 2.60, 0.56, -0.16)
	_bell(86, 2.60, 0.26, -0.32)
	_bell(93, 2.65, 0.20, 0.36)

	# Fanfarria breve de presentación ("¡servido!")
	_lead("fiddle", 62, 2.60, 0.18, 0.26, -0.28, 0.42)
	_lead("fiddle", 66, 2.78, 0.12, 0.25, -0.26, 0.42)
	_lead("fiddle", 69, 2.90, 0.30, 0.28, -0.24, 0.48)
	_lead("flute", 74, 2.60, 0.18, 0.24, 0.26, 0.50)
	_lead("flute", 78, 2.78, 0.12, 0.24, 0.26, 0.50)
	_lead("flute", 81, 2.90, 0.30, 0.27, 0.26, 0.52)

	# Dos pellizcos traviesos de laúd que dan paso a comer
	_lute(64, 3.20, 0.44, -0.20)
	_lute(66, 3.30, 0.46, 0.18)
	_hit("spoon", 3.20, 0.18, -0.35, 0.14)
	_hit("spoon", 3.30, 0.22, 0.35, 0.14)


# 3,4..5,6 s: motivo juguetón y saltón con un punto absurdo mientras el héroe come.
func _section_eat() -> void:
	# Acompañamiento "chum-pa" de taberna: G -> D -> Em -> A7
	var prog: Array = [
		[3.40, 43, [55, 59, 62]], [3.80, 47, [55, 59, 62]],
		[4.00, 38, [50, 57, 62]], [4.40, 45, [50, 57, 62]],
		[4.60, 40, [52, 55, 59]], [4.80, 47, [52, 55, 59]],
		[5.00, 45, [52, 57, 61]], [5.30, 40, [55, 57, 61]],
	]
	for p: Array in prog:
		var t: float = float(p[0])
		_bass(int(p[1]), t, 0.20, 0.48)
		_strum(p[2] as Array, t + 0.10, 0.24, -0.24)
		_hit("bodhran_tip", t, 0.44, 0.04, 0.08)
		_hit("spoon", t + 0.10, 0.22, -0.40, 0.14)
	for t: float in [3.60, 4.20, 4.80, 5.20, 5.40]:
		_hit("tamb", t, 0.20, 0.42, 0.15)
	_hit("rim", 5.50, 0.28, -0.20, 0.18)

	# Melodía saltarina entre flauta y violín, con cromatismos cómicos
	var flute_notes: Array = [
		[83, 3.40, 0.09], [79, 3.50, 0.09], [74, 3.60, 0.17], [79, 3.80, 0.09], [83, 3.90, 0.09],
		[81, 4.00, 0.09], [78, 4.10, 0.09], [74, 4.20, 0.17], [77, 4.40, 0.08], [78, 4.48, 0.10],
		[79, 4.60, 0.09], [83, 4.70, 0.09], [76, 4.80, 0.09], [79, 4.90, 0.09],
		[78, 5.00, 0.09], [76, 5.10, 0.09], [81, 5.20, 0.09], [83, 5.30, 0.09], [85, 5.40, 0.17],
	]
	for n: Array in flute_notes:
		_lead("flute", int(n[0]), float(n[1]), float(n[2]), 0.25, 0.26, 0.45)

	var fiddle_notes: Array = [
		[67, 3.40, 0.16], [71, 3.60, 0.16], [67, 3.80, 0.16],
		[66, 4.00, 0.16], [69, 4.20, 0.16], [66, 4.40, 0.16],
		[64, 4.60, 0.16], [67, 4.80, 0.16],
		[69, 5.00, 0.18], [73, 5.20, 0.18], [76, 5.40, 0.18],
	]
	for n: Array in fiddle_notes:
		_lead("fiddle", int(n[0]), float(n[1]), float(n[2]), 0.22, -0.32, 0.36)


# 5,6..7,2 s: remate triunfal breve y limpio hasta el silencio.
func _section_finale() -> void:
	# Subida corta hacia el acorde final en 6,05 s
	_bass(38, 5.60, 0.42, 0.56)
	_bass(38, 6.05, 0.85, 0.64)
	_bass(50, 6.05, 0.80, 0.42)

	_hit("bodhran", 5.60, 0.66, 0.0, 0.10)
	_hit("bodhran_tip", 5.82, 0.44, 0.05, 0.10)
	_hit("bodhran", 6.05, 0.86, 0.0, 0.14)
	_hit("tamb", 5.60, 0.28, 0.40, 0.18)
	_hit("tamb", 6.05, 0.40, 0.42, 0.24)
	_claps(5.60, 0.22)
	_claps(6.05, 0.32)

	_strum([50, 57, 62, 66], 5.60, 0.38, -0.20)
	_strum([50, 57, 62, 66, 69, 74], 6.05, 0.56, -0.14)

	# Fanfarria triunfal de flauta y violín
	for n: Array in [[74, 5.60, 0.13], [78, 5.75, 0.13], [81, 5.90, 0.13], [86, 6.05, 0.68]]:
		_lead("flute", int(n[0]), float(n[1]), float(n[2]), 0.28, 0.24, 0.55)
	for n: Array in [[62, 5.60, 0.13], [66, 5.75, 0.13], [69, 5.90, 0.13], [74, 6.05, 0.68]]:
		_lead("fiddle", int(n[0]), float(n[1]), float(n[2]), 0.26, -0.28, 0.48)

	# Colchón cálido de lengüeta (acordeón de taberna) en el acorde final
	for note: int in [50, 57, 62, 66]:
		var reed: PackedFloat32Array = _c.call("_voice", "reed", Composer._hz(note), 0.997, 1.003, 0.62, [0.04, 0.15, 0.85, 0.26], 1800.0, 1200.0, 0.6, 0.8, 0.0)
		_mix(reed, _sec(6.05), 0.11, 0.0, 0.30)

	# Destello final de campana
	_bell(86, 6.05, 0.24, -0.35)
	_bell(93, 6.18, 0.20, 0.38)


# --- Instrumentos y mezcla ----------------------------------------------------

func _sec(t: float) -> int:
	return int(round(t * float(SR)))


func _silence(count: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = PackedFloat32Array()
	a.resize(count)
	return a


func _lute(midi: int, t: float, gain: float, pan: float) -> void:
	var clip: PackedFloat32Array = _c.call("_lute_note", midi)
	_mix(clip, _sec(t), gain, pan, 0.32)


func _strum(notes: Array, t: float, gain: float, pan: float) -> void:
	var base: int = _sec(t)
	var per_note: float = gain / sqrt(float(maxi(1, notes.size())))
	for k: int in range(notes.size()):
		var clip: PackedFloat32Array = _c.call("_lute_note", int(notes[k]))
		_mix(clip, base + k * int(0.009 * float(SR)), per_note, pan + float(k) * 0.03, 0.30)


func _bass(midi: int, t: float, dur: float, gain: float) -> void:
	var clip: PackedFloat32Array = _c.call("_pluck", Composer._hz(midi), dur, 0.35, 0.9955, 0.28)
	_mix(clip, _sec(t), gain, 0.0, 0.05)


func _lead(voice_id: String, midi: int, t: float, dur: float, gain: float, pan: float, send: float) -> void:
	var clip: PackedFloat32Array = _c.call("_tune_note", voice_id, midi, dur)
	_mix(clip, _sec(t), gain, pan, send)


func _bell(midi: int, t: float, gain: float, pan: float) -> void:
	var clip: PackedFloat32Array = _c.call("_voice", "bell", Composer._hz(midi), 0.9985, 1.0015, 0.85, [0.002, 0.45, 0.0, 0.08], 5200.0, 2000.0, 0.5, 0.9, 0.0)
	_mix(clip, _sec(t), gain, pan, 0.45)


func _hit(drum_id: String, t: float, gain: float, pan: float, send: float) -> void:
	var clip: PackedFloat32Array = _c.call("_drum", drum_id)
	_mix(clip, _sec(t), gain, pan, send)


func _claps(t: float, gain: float) -> void:
	var base: int = _sec(t)
	var pans: Array[float] = [-0.55, 0.12, 0.58]
	for k: int in range(3):
		var clip: PackedFloat32Array = _c.call("_drum", "clap%d" % k)
		_mix(clip, base + k * 140, gain, pans[k], 0.28)


# Mezcla lineal sin envolver al principio: una pieza corta no tiene bucle.
func _mix(src: PackedFloat32Array, at: int, gain: float, pan: float, send: float) -> void:
	if at >= _len or src.is_empty():
		return
	var gl: float = gain * cos((pan + 1.0) * PI * 0.25) * 1.414
	var gr: float = gain * sin((pan + 1.0) * PI * 0.25) * 1.414
	var gs: float = gain * send
	var start: int = maxi(0, -at)
	var stop: int = mini(src.size(), _len - at)
	for i: int in range(start, stop):
		var v: float = src[i]
		var dst: int = at + i
		_left[dst] += v * gl
		_right[dst] += v * gr
		if gs > 0.0:
			_send[dst] += v * gs


# Sala de taberna no circular: la cola se extingue naturalmente dentro del buffer.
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
	for i: int in range(half):
		var at: int = i * 2
		var x: float = (s[at] + s[at + 1]) * 0.5
		var a: float = line[i0]
		var b: float = line[512 + i1]
		var c: float = line[1024 + i2]
		var d: float = line[1536 + i3]
		d0 += 0.72 * (a - d0)
		d1 += 0.72 * (b - d1)
		d2 += 0.72 * (c - d2)
		d3 += 0.72 * (d - d3)
		line[i0] = x + d0 * 0.72
		line[512 + i1] = x + d1 * 0.71
		line[1024 + i2] = x + d2 * 0.70
		line[1536 + i3] = x + d3 * 0.69
		i0 = i0 + 1 if i0 < 326 else 0
		i1 = i1 + 1 if i1 < 371 else 0
		i2 = i2 + 1 if i2 < 405 else 0
		i3 = i3 + 1 if i3 < 453 else 0
		var wet_l: float = (a - c) * amount
		var wet_r: float = (b - d) * amount
		l[at] += (old_l + wet_l) * 0.5
		l[at + 1] += wet_l
		r[at] += (old_r + wet_r) * 0.5
		r[at + 1] += wet_r
		old_l = wet_l
		old_r = wet_r


func _master() -> AudioStreamWAV:
	var l: PackedFloat32Array = _left
	var r: PackedFloat32Array = _right
	var sum_l: float = 0.0
	var sum_r: float = 0.0
	var energy: float = 0.0
	for i: int in range(_len):
		sum_l += l[i]
		sum_r += r[i]
		energy += l[i] * l[i] + r[i] * r[i]
	var dc_l: float = sum_l / float(_len)
	var dc_r: float = sum_r / float(_len)
	var rms: float = sqrt(energy / float(_len * 2))
	var gain: float = TARGET_RMS / maxf(0.0001, rms)

	# Fundidos suaves en los extremos para evitar cualquier chasquido.
	var fade_in: int = int(0.012 * float(SR))
	var fade_out: int = int(0.18 * float(SR))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(_len * 4)
	for i: int in range(_len):
		var env: float = 1.0
		if i < fade_in:
			env = float(i) / float(fade_in)
		elif i >= _len - fade_out:
			var u: float = float(_len - 1 - i) / float(fade_out)
			env = 0.5 - 0.5 * cos(u * PI)
		var vl: float = tanh((l[i] - dc_l) * gain) * env
		var vr: float = tanh((r[i] - dc_r) * gain) * env
		pcm.encode_s16(i * 4, clampi(int(round(vl * 30500.0)), -32767, 32767))
		pcm.encode_s16(i * 4 + 2, clampi(int(round(vr * 30500.0)), -32767, 32767))

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav
