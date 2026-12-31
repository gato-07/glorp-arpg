class_name PropSculpt
extends RefCounted
## Taller para props grandes: se amontonan ramas, matas y bloques con su profundidad y su luz, y al
## final se pinta con pocas tintas por material. La luz viene de arriba a la izquierda. Cada dibujo usa
## el suyo y no hay nada estático: vale en cualquier hilo.

const INK: Color = Color("#0e0d17")

var w: int = 0
var h: int = 0
var rng := RandomNumberGenerator.new()
var _mat := PackedByteArray()
var _deep := PackedFloat32Array()
var _lit := PackedFloat32Array()
var _ramps: Array = []


func _init(width: int, height: int, seed_val: int) -> void:
	w = width
	h = height
	rng.seed = seed_val
	_mat.resize(w * h)
	_deep.resize(w * h)
	_deep.fill(-1000.0)
	_lit.resize(w * h)


## Da de alta un material y devuelve su número. `tones`: de la sombra a la luz.
func material(tones: Array) -> int:
	_ramps.append(tones)
	return _ramps.size()


static func noise(x: int, y: int, salt: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + salt * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 1023) / 1023.0


func has(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and _mat[y * w + x] > 0


func put(x: int, y: int, m: int, lit: float, z: float = 900.0) -> void:
	if x >= 0 and y >= 0 and x < w and y < h and z >= _deep[y * w + x]:
		_mat[y * w + x] = m
		_lit[y * w + x] = lit
		_deep[y * w + x] = z


## Oscurece o aclara lo que ya hay.
func tint(x: int, y: int, by: float) -> void:
	if has(x, y):
		_lit[y * w + x] += by


func erase(x: int, y: int) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		_mat[y * w + x] = 0
		_deep[y * w + x] = -1000.0


## Rama, tronco o raíz: de `a` a `b` pasando cerca de `mid`, de grosor r0 a r1. `twist` retuerce la
## corteza; `z` decide quién queda delante.
func limb(a: Vector2, mid: Vector2, b: Vector2, r0: float, r1: float, m: int, z: float = 0.0, twist: float = 0.0) -> void:
	var length: float = a.distance_to(mid) + mid.distance_to(b)
	var steps: int = maxi(2, ceili(length * 1.3))
	var salt: int = rng.randi() & 0xFFFF
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var p: Vector2 = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		var dir: Vector2 = ((mid - a) * (1.0 - t) + (b - mid) * t).normalized()
		var side := Vector2(-dir.y, dir.x)
		var along: float = t * length
		var r: float = lerpf(r0, r1, t) * (1.0 + 0.10 * sin(along * 0.45 + float(salt % 7)))
		if r < 0.75:
			var lean: float = 0.42 - 0.18 * dir.x
			put(roundi(p.x), roundi(p.y), m, lean, z + 1.0)
			continue
		var reach: int = ceili(r)
		for y: int in range(roundi(p.y) - reach, roundi(p.y) + reach + 1):
			if y < 0 or y >= h:
				continue
			for x: int in range(roundi(p.x) - reach, roundi(p.x) + reach + 1):
				if x < 0 or x >= w:
					continue
				var d := Vector2(x, y) - p
				if d.length_squared() > r * r:
					continue
				var v: float = clampf(d.dot(side) / r, -1.0, 1.0)
				var up: float = sqrt(1.0 - v * v)
				var deep: float = z + r * up
				var k: int = y * w + x
				if deep < _deep[k]:
					continue
				var n: Vector2 = side * v
				var lit: float = 0.34 - 0.46 * n.x - 0.30 * n.y + 0.22 * up
				if r > 1.8:
					# Surcos que giran con el tronco
					var turn: float = asin(v) * 3.4 + along * twist + 1.3 * sin(along * 0.23 + float(salt % 11))
					var ridge: float = sin(turn * 1.7)
					lit += 0.10 * ridge - (0.20 if ridge < -0.72 else 0.0)
					lit += 0.12 * (noise(roundi(turn), int(along) / 4, salt) - 0.5)
				_deep[k] = deep
				_mat[k] = m
				_lit[k] = lit


## Nudo de la corteza: labio claro y hueco negro.
func knot(cx: float, cy: float, rx: float, ry: float, m: int) -> void:
	for y: int in range(floori(cy - ry - 1.0), ceili(cy + ry + 1.0) + 1):
		for x: int in range(floori(cx - rx - 1.0), ceili(cx + rx + 1.0) + 1):
			var d: float = Vector2((float(x) - cx) / (rx + 1.0), (float(y) - cy) / (ry + 1.0)).length()
			if d <= 1.0 and has(x, y):
				put(x, y, m, 0.02 if d < 0.62 else (0.66 if y < cy else 0.36), 500.0)


## Masa de hojas: matas pequeñas sobre un volumen grande. Las de abajo quedan delante, así la luz de
## cada una se recorta contra la sombra de la de encima. `size`: radio de las matas.
func leaves(cx: float, cy: float, rx: float, ry: float, m: int, size: float = 5.0, z: float = 20.0, bias: float = 0.0) -> void:
	var spots: Array[Vector2] = []
	var gap: float = size * 0.86
	var y: float = -ry
	var odd: bool = false
	while y <= ry:
		var half: float = rx * sqrt(maxf(0.0, 1.0 - y * y / (ry * ry)))
		var x: float = -half + (gap * 0.5 if odd else 0.0)
		while x <= half:
			spots.append(Vector2(cx + x + rng.randf_range(-1.4, 1.4), cy + y + rng.randf_range(-1.2, 1.2)))
			x += gap * 1.25
		odd = not odd
		y += gap * 0.80
	for i: int in range(spots.size()):
		_clump(spots[i], size * rng.randf_range(0.70, 1.28), Vector2(cx, cy), Vector2(rx + size, ry + size), m, z + float(i) * 0.02, bias + rng.randf_range(-0.09, 0.05))


func _clump(at: Vector2, r: float, center: Vector2, span: Vector2, m: int, z: float, bias: float) -> void:
	var salt: int = rng.randi() & 0xFFFF
	var ry: float = r * 0.78
	for y: int in range(maxi(0, floori(at.y - ry)), mini(h - 1, ceili(at.y + ry)) + 1):
		for x: int in range(maxi(0, floori(at.x - r)), mini(w - 1, ceili(at.x + r)) + 1):
			var u: float = (float(x) - at.x) / r
			var v: float = (float(y) - at.y) / ry
			var d: float = u * u + v * v
			# Borde de hojas sueltas
			var leaf: float = noise(x >> 1, y, salt)
			if d > 0.62 + 0.42 * leaf:
				continue
			var k: int = y * w + x
			if z < _deep[k]:
				continue
			var gu: float = (float(x) - center.x) / span.x
			var gv: float = (float(y) - center.y) / span.y
			var big: float = -0.36 * gu - 0.62 * gv
			var small: float = -0.30 * u - 0.52 * v
			_deep[k] = z
			_mat[k] = m
			_lit[k] = 0.38 + 0.58 * big + 0.50 * small + 0.12 * (leaf - 0.5) - (0.16 if d > 0.66 and v > 0.0 else 0.0) + bias


## Bloque de piedra, metal o madera con su canto claro arriba y a la izquierda. `curve` 1 = cilindro.
func block(x: int, y: int, wide: int, tall: int, m: int, base: float = 0.5, z: float = 10.0, curve: float = 0.0, rough: float = 0.14) -> void:
	var salt: int = rng.randi() & 0xFFFF
	for j: int in range(tall):
		for i: int in range(wide):
			var u: float = (float(i) + 0.5) / float(wide) * 2.0 - 1.0
			var lit: float = base - 0.07 * u - curve * (0.30 * u + 0.26 * u * u - 0.10)
			lit += rough * (noise((x + i) >> 1, (y + j) >> 1, salt) - 0.5) + rough * 0.6 * (noise(x + i, y + j, salt) - 0.5)
			if j == 0:
				lit += 0.20
			elif j == tall - 1:
				lit -= 0.18
			if curve < 0.5:
				if i == 0:
					lit += 0.12
				elif i == wide - 1:
					lit -= 0.18
			put(x + i, y + j, m, lit, z)


## Cristal tallado: cara clara, cara media y cara oscura, con la punta en bisel.
func prism(foot: Vector2, tip: Vector2, half: float, m: int, z: float = 10.0, cap: float = 0.3, shift: float = 0.0) -> void:
	var axis: Vector2 = tip - foot
	var length: float = axis.length()
	var dir: Vector2 = axis / length
	var side := Vector2(-dir.y, dir.x)
	if side.x < 0.0:
		side = -side
	var lo: Vector2 = foot.min(tip) - Vector2(half, half) - Vector2.ONE
	var hi: Vector2 = foot.max(tip) + Vector2(half, half) + Vector2.ONE
	for y: int in range(maxi(0, floori(lo.y)), mini(h - 1, ceili(hi.y)) + 1):
		for x: int in range(maxi(0, floori(lo.x)), mini(w - 1, ceili(hi.x)) + 1):
			var d := Vector2(x, y) - foot
			var t: float = d.dot(dir) / length
			if t < 0.0 or t > 1.0:
				continue
			var span: float = half * (0.80 + 0.20 * minf(1.0, t * 3.0)) * minf(1.0, (1.0 - t) / cap + 0.12)
			var v: float = d.dot(side) / maxf(0.6, span)
			if absf(v) > 1.0:
				continue
			var lit: float = 0.74 if v < -0.30 else (0.50 if v < 0.36 else 0.22)
			if absf(v + 0.30) * span < 0.55:
				lit = 0.95
			if t > 1.0 - cap:
				lit += 0.12
			lit += 0.16 * (t - 0.45) + shift
			# Vetas por dentro
			if noise(int(t * length) / 2 + int(v * 2.0), int(v * 3.0), int(half * 31.0)) > 0.90:
				lit += 0.16
			put(x, y, m, lit, z)


## Grieta que baja desde (x, y) dando tumbos.
func crack(x: int, y: int, length: int, lean: float = 0.0) -> void:
	var at: float = float(x)
	for i: int in range(length):
		at += lean + float(rng.randi_range(-1, 1)) * 0.7
		tint(roundi(at), y + i, -0.42)
		tint(roundi(at) + 1, y + i, 0.14)


## Muerde el canto: borra una esquina rota alrededor de (x, y).
func bite(x: float, y: float, r: float) -> void:
	var salt: int = rng.randi() & 0xFFFF
	for j: int in range(floori(y - r), ceili(y + r) + 1):
		for i: int in range(floori(x - r), ceili(x + r) + 1):
			if Vector2(float(i) - x, float(j) - y).length() < r * (0.75 + 0.45 * noise(i >> 1, j >> 1, salt)):
				erase(i, j)


## Borra las migas que dejan los mordiscos por encima de la fila `floor_y`.
func tidy(floor_y: int, least: int = 14) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	for start: int in range(w * mini(floor_y, h)):
		if _mat[start] == 0 or seen[start] != 0:
			continue
		var group := PackedInt32Array([start])
		seen[start] = 1
		var at: int = 0
		while at < group.size():
			var k: int = group[at]
			at += 1
			for n: int in [k - w, k + w, k - 1 if k % w > 0 else -1, k + 1 if k % w < w - 1 else -1]:
				if n >= 0 and n < w * h and seen[n] == 0 and _mat[n] > 0:
					seen[n] = 1
					group.append(n)
		if group.size() < least:
			for k: int in group:
				_mat[k] = 0


## Musgo sobre lo que mira arriba: cubre `amount` de las filas altas de cada saliente de `on`.
func moss(on: int, m: int, area: Rect2i, amount: float, thick: int = 2) -> void:
	var salt: int = rng.randi() & 0xFFFF
	for x: int in range(maxi(0, area.position.x), mini(w, area.end.x)):
		if noise(x >> 1, 3, salt) > amount:
			continue
		for y: int in range(maxi(1, area.position.y), mini(h, area.end.y)):
			var k: int = y * w + x
			if _mat[k] == on and _mat[k - w] == 0:
				for d: int in range(thick + int(noise(x, 9, salt) * 2.5)):
					if has(x, y + d) and _mat[k + d * w] == on:
						_mat[k + d * w] = m
						_lit[k + d * w] = 0.86 - 0.24 * float(d)


## Hebra que cuelga desde (x, y).
func strand(x: int, y: int, length: int, m: int, sway: float = 0.0) -> void:
	for i: int in range(length):
		put(x + roundi(sway * float(i) / float(maxi(1, length))), y + i, m, 0.62 - 0.40 * float(i) / float(length) , 400.0)


## Sombra que la copa `leaf` echa sobre lo que tiene debajo.
func shade_under(leaf: int, on: int, reach: int = 14, force: float = 0.34) -> void:
	for x: int in range(w):
		var last: int = -1000
		for y: int in range(h):
			var k: int = y * w + x
			if _mat[k] == leaf:
				last = y
			elif _mat[k] == on and y - last < reach:
				_lit[k] -= force * (1.0 - float(y - last) / float(reach))


## Pinta todo y le da contorno. `glints`: [[x, y, Color]] puntos de luz propia, sin contorno.
func paint(glints: Array = [], ink: Color = INK) -> Image:
	var data := PackedByteArray()
	data.resize(w * h * 4)
	var bytes: Array = []
	for ramp: Array in _ramps:
		var row: Array = []
		for c: Color in ramp:
			row.append(c.to_abgr32())
		bytes.append(row)
	for k: int in range(w * h):
		if _mat[k] > 0:
			var ramp: Array = bytes[_mat[k] - 1]
			data.encode_u32(k * 4, ramp[clampi(int(_lit[k] * float(ramp.size())), 0, ramp.size() - 1)])
	var img: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	PixelBrush.outline(img, ink)
	for g: Array in glints:
		PixelBrush.px(img, int(g[0]), int(g[1]), g[2])
	return img
