class_name FlameArt
extends RefCounted
## Llamas en pixel art: el calor sube fila a fila, se enfría y se ladea. Se calculan una sola vez por
## tamaño y color y se guardan como fotogramas.

const FRAMES: int = 14
const FPS: float = 11.0
## Fuerza de cada fotograma: manda a la vez en la altura de la llama y en su luz.
const POWER: Array[float] = [0.94, 1.02, 1.10, 1.04, 0.90, 0.82, 0.93, 1.05, 1.00, 0.88, 0.97, 1.12, 1.03, 0.90]
## De lo más caliente a la punta.
const RAMPS: Dictionary = {
	"fire": [Color("#fff8d0"), Color("#ffdc6a"), Color("#ffa033"), Color("#f0621e"), Color("#a8301c")],
	"frost": [Color("#fff4d8"), Color("#ffc46a"), Color("#ff8a3c"), Color("#7ab8e8"), Color("#3a6ca8")],
	"violet": [Color("#fff0ff"), Color("#e6b0ff"), Color("#b46bff"), Color("#7a35c0"), Color("#43207a")],
}
const CUTS: Array[float] = [0.90, 0.68, 0.42, 0.22, 0.09]

static var _cache: Dictionary = {}


static func frame(phase: float, time: float) -> int:
	return posmod(int(time * FPS + phase * 3.0), FRAMES)


static func power(phase: float, time: float) -> float:
	var t: float = time * FPS + phase * 3.0
	var i: int = floori(t)
	return lerpf(POWER[posmod(i, FRAMES)], POWER[posmod(i + 1, FRAMES)], t - floorf(t))


## Fotogramas de una llama de w x h con la base abajo.
static func frames(w: int, h: int, ramp: String) -> Array[Texture2D]:
	var key: String = "%d:%d:%s" % [w, h, ramp]
	if _cache.has(key):
		return _cache[key]
	var out: Array[Texture2D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + w * 7 + h
	var colors: Array = RAMPS[ramp]
	var heat := PackedFloat32Array()
	heat.resize(w * h)
	for step: int in range(h + FRAMES * 3):
		var f: int = maxi(0, step - h) / 3
		var lean: float = sin(float(f) / float(FRAMES) * TAU) * 0.35
		for y: int in range(h - 1, 0, -1):
			for x: int in range(w):
				var from: int = x - roundi(rng.randf_range(-0.9, 0.9) + lean)
				var below: float = heat[(y - 1) * w + from] if from >= 0 and from < w else 0.0
				heat[y * w + x] = maxf(0.0, below - rng.randf() * 1.75 / float(h) * (0.75 + 0.9 * absf(float(x) + 0.5 - float(w) * 0.5) / float(w) * 2.0))
		for x: int in range(w):
			var off: float = absf(float(x) + 0.5 - float(w) * 0.5) / (float(w) * 0.5)
			heat[x] = (1.02 - off * off * 0.85) * POWER[f]
		if step >= h and (step - h) % 3 == 2:
			var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
			for y: int in range(h):
				for x: int in range(w):
					# La base se recoge: nace de la cazoleta, no de una tabla recta
					var edge: int = mini(x, w - 1 - x)
					if y < 2 and edge < (2 - y) * w / 6:
						continue
					for c: int in range(CUTS.size()):
						if heat[y * w + x] > CUTS[c]:
							img.set_pixel(x, h - 1 - y, colors[c] as Color)
							break
			out.append(ImageTexture.create_from_image(img))
	_cache[key] = out
	return out
