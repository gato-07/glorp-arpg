extends RefCounted
## Sonidos de pasos (`step_*`) y movimiento de enemigos/jefes (`walk_*`): presencia en SfxBank,
## número de variantes, duraciones, arranque sin silencio, sin recorte, volumen en banda de fondo,
## coherencia entre variantes y ausencia de parejas casi idénticas entre ids distintos.

const BAND_FREQS: Array[float] = [90.0, 180.0, 340.0, 680.0, 1300.0, 2500.0, 4800.0, 7600.0]
const SLOTS: Array[Vector2] = [
	Vector2(0.0, 0.03),
	Vector2(0.03, 0.08),
	Vector2(0.08, 0.18),
	Vector2(0.18, 0.42),
]

var _check: Callable


func run(_tree: SceneTree, check: Callable) -> void:
	_check = check
	var bank: SfxBank = SoundManager.bank()
	var ids: Array[String] = StepBook.all_ids()
	var boss_set: Dictionary = {}
	for id: String in StepBook.BOSSES.values():
		boss_set[id] = true

	_check.call(ids.size() == 58, "StepBook lista los 58 ids esperados (%d)" % ids.size())

	var rate: float = float(AudioServer.get_mix_rate())
	var rng := RandomNumberGenerator.new()
	rng.seed = 1414
	var signatures: Dictionary = {} # id -> PackedFloat32Array
	var hero_louds: Array[float] = []
	var foe_louds: Array[float] = []
	var boss_louds: Array[float] = []

	for id: String in ids:
		var is_step: bool = id.begins_with("step_")
		var is_boss: bool = boss_set.has(id)
		var want_vars: int = 4 if is_step else 3
		var count: int = bank.count(id)
		_check.call(bank.has(id) and count == want_vars, "%s: existe en SfxBank con %d variantes (tiene %d)" % [id, want_vars, count])
		if count < want_vars:
			continue

		var louds: Array[float] = []
		var avg_sig := PackedFloat32Array()
		avg_sig.resize(BAND_FREQS.size() * SLOTS.size())
		var all_ok: bool = true
		var bad_detail: String = ""

		for v: int in range(count):
			var s: AudioStream = bank.stream(id, v)
			if s == null:
				all_ok = false
				bad_detail = "v%d nulo" % (v + 1)
				break
			if s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop:
				all_ok = false
				bad_detail = "v%d en bucle" % (v + 1)
				break
			var dur: float = s.get_length()
			var min_d: float = 0.07 if is_step else (0.20 if is_boss else 0.10)
			var max_d: float = 0.34 if is_step else (0.55 if is_boss else 0.42)
			if dur < min_d or dur > max_d:
				all_ok = false
				bad_detail = "v%d dur=%.3fs fuera de [%.2f, %.2f]" % [v + 1, dur, min_d, max_d]
				break

			var mono: PackedFloat32Array = _decode_mono(s, dur, rate)
			if mono.size() < 256:
				all_ok = false
				bad_detail = "v%d sin muestras" % (v + 1)
				break

			var peak: float = _peak(mono)
			if peak <= 0.02 or peak >= 0.995:
				all_ok = false
				bad_detail = "v%d pico=%.3f" % [v + 1, peak]
				break

			var onset_ms: float = _onset_ms(mono, rate)
			if onset_ms > 10.0:
				all_ok = false
				bad_detail = "v%d silencio inicial=%.1fms" % [v + 1, onset_ms]
				break

			var tail_ratio: float = _tail_ratio(mono, rate)
			if tail_ratio > 0.10:
				all_ok = false
				bad_detail = "v%d final cortado (%.2f)" % [v + 1, tail_ratio]
				break

			var ld: float = _loudness_db(mono, rate)
			var lo_db: float = -24.5 if is_step else (-21.5 if is_boss else -25.5)
			var hi_db: float = -17.5 if is_step else (-15.0 if is_boss else -17.5)
			if ld < lo_db or ld > hi_db:
				all_ok = false
				bad_detail = "v%d vol=%.1fdB fuera de [%.1f, %.1f]" % [v + 1, ld, lo_db, hi_db]
				break
			louds.append(ld)

			var sig: PackedFloat32Array = _signature(mono, rate)
			for i: int in range(avg_sig.size()):
				avg_sig[i] += sig[i] / float(count)

		_check.call(all_ok, "%s: duracion, arranque (<10 ms), pico, cola y volumen en banda (%s)" % [id, "ok" if all_ok else bad_detail])
		if louds.size() == count:
			var spread: float = float(louds.max()) - float(louds.min())
			_check.call(spread <= 1.8, "%s: variantes parejas en volumen (desvio %.2f dB)" % [id, spread])
			var mean_db: float = 0.0
			for d: float in louds:
				mean_db += d / float(louds.size())
			if is_step:
				hero_louds.append(mean_db)
			elif is_boss:
				boss_louds.append(mean_db)
			else:
				foe_louds.append(mean_db)
			signatures[id] = avg_sig

		var prev: AudioStream = null
		var repeated: bool = false
		for _i: int in range(8):
			var pick_s: AudioStream = bank.pick(id, rng)
			repeated = repeated or pick_s == prev
			prev = pick_s
		_check.call(not repeated, "%s: pick no repite variante seguida" % id)

	# Fondo claramente por debajo de ataques (comparado con ataques reales del banco)
	var ref_atk: AudioStream = bank.stream("foe_spore_crawler_atk", 0)
	if ref_atk != null and not hero_louds.is_empty() and not foe_louds.is_empty() and not boss_louds.is_empty():
		var atk_db: float = _loudness_db(_decode_mono(ref_atk, ref_atk.get_length(), rate), rate)
		var max_hero: float = float(hero_louds.max())
		var max_foe: float = float(foe_louds.max())
		var max_boss: float = float(boss_louds.max())
		_check.call(max_hero < atk_db - 3.0, "Pasos del heroe por debajo de ataques (%.1f vs %.1f dB)" % [max_hero, atk_db])
		_check.call(max_foe < atk_db - 3.0, "Pasos de enemigos por debajo de ataques (%.1f vs %.1f dB)" % [max_foe, atk_db])
		_check.call(max_boss < atk_db - 1.5, "Pasos de jefes por debajo de ataques (%.1f vs %.1f dB)" % [max_boss, atk_db])

	# Sin parejas de ids casi identicas (ni en general ni entre suelos del heroe)
	var keys: Array[String] = []
	keys.assign(signatures.keys())
	var min_all: float = 999.0
	var min_all_pair: String = ""
	var min_ground: float = 999.0
	var min_ground_pair: String = ""
	for i: int in range(keys.size()):
		var a: String = keys[i]
		var sa: PackedFloat32Array = signatures[a]
		for j: int in range(i + 1, keys.size()):
			var b: String = keys[j]
			var sb: PackedFloat32Array = signatures[b]
			var dist: float = _rms_dist(sa, sb)
			if dist < min_all:
				min_all = dist
				min_all_pair = "%s ~ %s" % [a, b]
			if a.begins_with("step_") and b.begins_with("step_") and dist < min_ground:
				min_ground = dist
				min_ground_pair = "%s ~ %s" % [a, b]
	_check.call(min_all >= 2.8, "Sin parejas de ids casi identicas (menor distancia %.2f dB: %s)" % [min_all, min_all_pair])
	_check.call(min_ground >= 3.5, "Suelos del heroe distinguibles entre si (menor distancia %.2f dB: %s)" % [min_ground, min_ground_pair])


func _decode_mono(s: AudioStream, dur: float, rate: float) -> PackedFloat32Array:
	var total: int = clampi(int(ceilf(dur * rate)), 64, int(rate * 1.2))
	var pb: AudioStreamPlayback = s.instantiate_playback()
	pb.start(0.0)
	var frames: PackedVector2Array = pb.mix_audio(1.0, total)
	var out := PackedFloat32Array()
	out.resize(frames.size())
	for i: int in range(frames.size()):
		var f: Vector2 = frames[i]
		out[i] = 0.5 * (f.x + f.y)
	return out


func _peak(x: PackedFloat32Array) -> float:
	var p: float = 0.0
	for i: int in range(x.size()):
		p = maxf(p, absf(x[i]))
	return p


func _onset_ms(x: PackedFloat32Array, rate: float) -> float:
	var win: int = maxi(16, int(roundf(0.005 * rate)))
	var n: int = x.size()
	var sq := PackedFloat32Array()
	sq.resize(n + 1)
	var acc: float = 0.0
	for i: int in range(n):
		acc += x[i] * x[i]
		sq[i + 1] = acc
	var max_e: float = 0.0
	var env := PackedFloat32Array()
	env.resize(n)
	for i: int in range(n):
		var a: int = maxi(0, i - win / 2)
		var b: int = mini(n, a + win)
		var e: float = sqrt(maxf(0.0, (sq[b] - sq[a]) / float(maxi(1, b - a))))
		env[i] = e
		if e > max_e:
			max_e = e
	var thresh: float = max_e * 0.10
	for i: int in range(n):
		if env[i] > thresh:
			return float(i) / rate * 1000.0
	return 999.0


func _tail_ratio(x: PackedFloat32Array, rate: float) -> float:
	var win: int = maxi(16, int(roundf(0.010 * rate)))
	var n: int = x.size()
	if n <= win * 2:
		return 0.0
	var tail_sq: float = 0.0
	for i: int in range(n - win, n):
		tail_sq += x[i] * x[i]
	var tail_rms: float = sqrt(tail_sq / float(win))
	var best_rms: float = 1e-6
	var step: int = maxi(1, win / 2)
	for start: int in range(0, n - win, step):
		var s: float = 0.0
		for i: int in range(start, start + win):
			s += x[i] * x[i]
		best_rms = maxf(best_rms, sqrt(s / float(win)))
	return tail_rms / best_rms


func _loudness_db(x: PackedFloat32Array, rate: float) -> float:
	# Ponderacion equivalente a lab.loudness: HP 110 Hz + 0.45 * HP 1800 Hz, pico RMS en ventana 50 ms
	var a1: float = exp(-TAU * 110.0 / rate)
	var a2: float = exp(-TAU * 1800.0 / rate)
	var g1: float = 0.5 * (1.0 + a1)
	var g2: float = 0.5 * (1.0 + a2)
	var y1: float = 0.0
	var y2: float = 0.0
	var px: float = 0.0
	var n: int = x.size()
	var sq := PackedFloat32Array()
	sq.resize(n + 1)
	var acc: float = 0.0
	for i: int in range(n):
		var v: float = x[i]
		y1 = a1 * y1 + g1 * (v - px)
		y2 = a2 * y2 + g2 * (v - px)
		px = v
		var w: float = y1 + 0.45 * y2
		acc += w * w
		sq[i + 1] = acc
	var win: int = maxi(16, int(roundf(0.050 * rate)))
	var best: float = 1e-12
	for i: int in range(0, maxi(1, n - win + 1), 8):
		var b: int = mini(n, i + win)
		best = maxf(best, (sq[b] - sq[i]) / float(win))
	return 10.0 * log(best) / log(10.0)


func _signature(x: PackedFloat32Array, rate: float) -> PackedFloat32Array:
	var n: int = x.size()
	var raw := PackedFloat32Array()
	raw.resize(BAND_FREQS.size() * SLOTS.size())
	var top: float = 1e-12
	var k: int = 0
	for sl: Vector2 in SLOTS:
		var i0: int = clampi(int(sl.x * rate), 0, n)
		var i1: int = clampi(int(sl.y * rate), i0, n)
		var cnt: int = i1 - i0
		for f: float in BAND_FREQS:
			var p: float = _goertzel_power(x, i0, cnt, f, rate) if cnt >= 16 else 0.0
			raw[k] = p
			if p > top:
				top = p
			k += 1
	var out := PackedFloat32Array()
	out.resize(raw.size())
	for i: int in range(raw.size()):
		out[i] = maxf(-45.0, 10.0 * log(raw[i] / top + 1e-5) / log(10.0))
	return out


func _goertzel_power(x: PackedFloat32Array, start: int, count: int, freq: float, rate: float) -> float:
	# Submuestreo leve para rapidez en bandas bajas manteniendo precision
	var coeff: float = 2.0 * cos(TAU * freq / rate)
	var a: float = 0.0
	var b: float = 0.0
	var end: int = start + count
	for i: int in range(start, end):
		var s: float = x[i] + coeff * a - b
		b = a
		a = s
	return maxf(0.0, a * a + b * b - coeff * a * b) / float(count * count)


func _rms_dist(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var s: float = 0.0
	for i: int in range(a.size()):
		var d: float = a[i] - b[i]
		s += d * d
	return sqrt(s / float(maxi(1, a.size())))
