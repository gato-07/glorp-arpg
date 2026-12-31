class_name HazardArt
extends RefCounted
## Dibujo de los peligros de HazardLayer: avisos, zonas activas e impactos, con un estilo por
## jefe (spore, magma, ice, void, volt, bone; los de glass, honey e ink, en HazardArtLate). El contorno siempre es el del área que hiere; el
## relleno crece y toca el borde justo al estallar.

const DARK := Color(0.03, 0.02, 0.06, 1.0)


static func _hash(seed_val: int, i: int) -> float:
	var n: int = (seed_val * 374761393 + i * 668265263) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	return float(absi(n ^ (n >> 16)) % 1000) / 1000.0


static func _polar(at: Vector2, a: float, r: float) -> Vector2:
	return at + Vector2(cos(a), sin(a)) * r


static func _dot(c: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	c.draw_rect(Rect2((at - Vector2(s, s) * 0.5).round(), Vector2(s, s)), col)


# Contorno cerrado de la forma, escalado de 0 a 1 desde su origen.
static func _outline(h: Dictionary, grow: float) -> PackedVector2Array:
	var pos: Vector2 = h["pos"] as Vector2
	var pts := PackedVector2Array()
	match str(h.get("shape", "circle")):
		"cone":
			var dir: float = float(h["dir"])
			var spread: float = float(h["spread"])
			pts.append(pos)
			for i: int in range(17):
				pts.append(_polar(pos, dir + lerpf(-spread, spread, float(i) / 16.0), float(h["radius"]) * grow))
			pts.append(pos)
		"line":
			var d := Vector2(cos(float(h["dir"])), sin(float(h["dir"])))
			var n: Vector2 = d.orthogonal() * float(h["half"])
			var e: Vector2 = pos + d * float(h["len"]) * grow
			pts.append_array(PackedVector2Array([pos + n, e + n, e - n, pos - n, pos + n]))
		_:
			for i: int in range(33):
				pts.append(_polar(pos, TAU * float(i) / 32.0, float(h["radius"]) * grow))
	return pts


static func draw_warning(c: CanvasItem, h: Dictionary, time: float) -> void:
	if HazardArtLate.owns(h):
		HazardArtLate.warning(c, h, time)
		return
	var t: float = clampf(float(h["elapsed"]) / maxf(0.01, float(h["duration"])), 0.0, 1.0)
	var col: Color = h["color"] as Color
	var pos: Vector2 = h["pos"] as Vector2
	var shape: String = str(h.get("shape", "circle"))
	var style: String = str(h.get("style", "volt"))
	# Los últimos instantes parpadean en blanco: «ya»
	var left: float = float(h["duration"]) - float(h["elapsed"])
	var edge: Color = col.lerp(Color.WHITE, 0.8 if left < 0.14 else 0.15 + 0.15 * sin(time * 9.0))
	if shape == "hands":
		_hands(c, h, edge, t, false)
		return
	if shape == "ring":
		var r0: float = float(h["inner"])
		var r1: float = float(h["radius"])
		var mid: float = (r0 + r1) * 0.5
		c.draw_arc(pos, mid, 0.0, TAU, 48, Color(DARK, 0.20), r1 - r0)
		c.draw_arc(pos, mid, 0.0, TAU, 48, Color(col, 0.10 + 0.12 * t), r1 - r0)
		# La carga corre como una aguja por el aro
		c.draw_arc(pos, mid, -PI * 0.5, -PI * 0.5 + TAU * t, 48, Color(col, 0.30), r1 - r0)
		c.draw_arc(pos, r1 - 1.0, 0.0, TAU, 48, edge, 2.0)
		if r0 > 1.0:
			c.draw_arc(pos, r0, 0.0, TAU, 40, Color(edge, 0.7), 1.0)
		_ticks(c, pos, r1, edge, 12, 0.0)
		return
	if shape == "circle":
		var r: float = float(h["radius"])
		c.draw_circle(pos, r, Color(DARK, 0.26))
		c.draw_circle(pos, r, Color(col, 0.10 + 0.10 * t))
		c.draw_circle(pos, r * t, Color(col, 0.20 + 0.22 * t))
		_decor(c, h, style, pos, r, t, time, col)
		c.draw_arc(pos, r - 0.5, 0.0, TAU, 40, Color(DARK, 0.65), 3.0)
		c.draw_arc(pos, r - 1.0, 0.0, TAU, 40, edge, 2.0)
		return
	var full: PackedVector2Array = _outline(h, 1.0)
	var fill: PackedVector2Array = full.duplicate()
	fill.remove_at(fill.size() - 1)
	c.draw_colored_polygon(fill, Color(DARK, 0.24))
	c.draw_colored_polygon(fill, Color(col, 0.10 + 0.10 * t))
	if t > 0.04:
		var grown: PackedVector2Array = _outline(h, t)
		grown.remove_at(grown.size() - 1)
		c.draw_colored_polygon(grown, Color(col, 0.20 + 0.20 * t))
	if shape == "line":
		var d := Vector2(cos(float(h["dir"])), sin(float(h["dir"])))
		if style == "volt":
			_bolt(c, pos, pos + d * float(h["len"]) * t, float(h["half"]) * 0.8, int(h["seed"]) + int(time * 14.0), Color(edge, 0.9))
		else:
			for i: int in range(int(float(h["len"]) / 10.0)):
				var at: Vector2 = pos + d * (float(i) * 10.0 + fposmod(time * 40.0, 10.0))
				_dot(c, at, 2.0, Color(edge, 0.8))
	else:
		# Arcos que barren el abanico en el sentido del golpe
		var dir: float = float(h["dir"])
		var spread: float = float(h["spread"])
		for i: int in range(3):
			var u: float = fposmod(time * 1.4 + float(i) / 3.0, 1.0)
			var a: float = dir + lerpf(-spread, spread, u)
			c.draw_line(_polar(pos, a, float(h["radius"]) * 0.45), _polar(pos, a, float(h["radius"]) * 0.92), Color(edge, 0.55 * sin(u * PI)), 2.0)
	if shape == "line":
		# Los tramos de un rayo se encadenan: solo los costados y un nodo en cada extremo
		for k: int in range(0, 4, 2):
			c.draw_line(full[k], full[k + 1], Color(DARK, 0.6), 3.0)
			c.draw_line(full[k], full[k + 1], edge, 1.6)
		c.draw_arc(full[1].lerp(full[2], 0.5), float(h["half"]) * 0.55, 0.0, TAU, 12, edge, 1.4)
		return
	c.draw_polyline(full, Color(DARK, 0.6), 3.0)
	c.draw_polyline(full, edge, 1.6)


static func _ticks(c: CanvasItem, pos: Vector2, r: float, col: Color, n: int, spin: float) -> void:
	for i: int in range(n):
		var a: float = spin + TAU * float(i) / float(n)
		c.draw_line(_polar(pos, a, r - (5.0 if i % 3 == 0 else 3.0)), _polar(pos, a, r - 1.0), col, 2.0 if i % 3 == 0 else 1.0)


static func _bolt(c: CanvasItem, a: Vector2, b: Vector2, amp: float, seed_val: int, col: Color, width: float = 1.5) -> void:
	var n: int = maxi(2, int(a.distance_to(b) / 8.0))
	var side: Vector2 = (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	for i: int in range(1, n):
		pts.append(a.lerp(b, float(i) / float(n)) + side * (_hash(seed_val, i) * 2.0 - 1.0) * amp)
	pts.append(b)
	c.draw_polyline(pts, col, width)


static func _decor(c: CanvasItem, h: Dictionary, style: String, pos: Vector2, r: float, t: float, time: float, col: Color) -> void:
	var sd: int = int(h["seed"])
	var hot: Color = col.lerp(Color.WHITE, 0.55)
	match style:
		"spore":
			# Pústulas que se hinchan
			for i: int in range(7):
				var at: Vector2 = _polar(pos, TAU * float(i) / 7.0 + _hash(sd, i) * 0.8, r * (0.30 + 0.48 * _hash(sd, i + 20)))
				var b: float = (1.5 + 3.5 * _hash(sd, i + 40)) * (0.3 + 0.9 * t) + sin(time * 10.0 + float(i) * 2.0) * 0.6
				c.draw_circle(at, b + 1.0, Color(DARK, 0.45))
				c.draw_circle(at, b, Color(col, 0.75))
				_dot(c, at + Vector2(-b, -b) * 0.35, 1.0 if b < 3.0 else 2.0, hot)
		"magma":
			# Grietas que se abren desde el centro
			for i: int in range(7):
				var a: float = TAU * float(i) / 7.0 + _hash(sd, i) * 0.6
				var pts := PackedVector2Array([pos])
				for k: int in range(1, 5):
					pts.append(_polar(pos, a + (_hash(sd, i * 5 + k) - 0.5) * 0.7, r * 0.92 * t * float(k) / 4.0))
				c.draw_polyline(pts, Color("#5a1408"), 4.0)
				c.draw_polyline(pts, Color("#ff7a1c").lerp(Color("#fff0a0"), t), 1.6)
		"ice":
			# Copo que crece y gira despacio
			for i: int in range(6):
				var a: float = TAU * float(i) / 6.0 + time * 0.35 + float(sd)
				var tip: Vector2 = _polar(pos, a, r * 0.88 * t)
				c.draw_line(pos, tip, Color(hot, 0.85), 1.6)
				for k: float in [0.5, 0.75]:
					var b: Vector2 = pos.lerp(tip, k)
					c.draw_line(b, _polar(b, a + 0.9, r * 0.2 * t), Color(hot, 0.75), 1.0)
					c.draw_line(b, _polar(b, a - 0.9, r * 0.2 * t), Color(hot, 0.75), 1.0)
		"void":
			# Sello que se cierra: muescas contra el giro de un aro interior
			_ticks(c, pos, r, Color(hot, 0.8), 12, time * 0.8)
			var q: float = r * (1.0 - 0.75 * t)
			for i: int in range(3):
				var a: float = -time * 2.4 + TAU * float(i) / 3.0
				c.draw_arc(pos, q, a, a + 1.3, 8, Color(hot, 0.85), 1.6)
		"volt":
			# Chispas de borde a borde, cada vez más densas
			var step: int = int(time * 13.0)
			for i: int in range(2 + int(t * 3.0)):
				var a: float = TAU * _hash(sd + step, i)
				_bolt(c, _polar(pos, a, r * 0.92), _polar(pos, a + 1.6 + _hash(sd + step, i + 9) * 2.4, r * 0.92), 5.0, sd + step + i, Color(hot, 0.5 + 0.4 * t), 1.2)
		"bone":
			# Esfera de reloj: la aguja llega a las doce justo al estallar
			_ticks(c, pos, r, Color(hot, 0.9), 12, 0.0)
			c.draw_line(pos, _polar(pos, -PI * 0.5 + TAU * floorf(t * 12.0 + 0.001) / 12.0, r * 0.78), Color(DARK, 0.7), 4.0)
			c.draw_line(pos, _polar(pos, -PI * 0.5 + TAU * floorf(t * 12.0 + 0.001) / 12.0, r * 0.78), hot, 2.0)
			_dot(c, pos, 4.0, hot)


static func _hands(c: CanvasItem, h: Dictionary, edge: Color, t: float, active: bool) -> void:
	var pos: Vector2 = h["pos"] as Vector2
	var arms: Array = h["arms"] as Array
	var col: Color = h["color"] as Color
	var half: float = float(h["half"])
	var spin: float = float(h.get("spin", 0.0))
	for k: int in range(arms.size()):
		var a: float = float(h["dir"]) + TAU * float(k) / float(arms.size())
		var d := Vector2(cos(a), sin(a))
		var n: Vector2 = d.orthogonal()
		for seg: Vector2 in arms[k]:
			var p0: Vector2 = pos + d * seg.x
			var p1: Vector2 = pos + d * seg.y
			if active:
				# Estela del giro, luego la aguja maciza
				for e: int in range(1, 4):
					var b: float = a - signf(spin) * 0.07 * float(e)
					c.draw_line(_polar(pos, b, seg.x), _polar(pos, b, seg.y), Color(col, 0.26 - 0.07 * float(e)), half * 1.6)
				c.draw_line(p0, p1, Color(DARK, 0.85), half * 2.0)
				c.draw_line(p0, p1, Color("#a06a2a"), half * 2.0 - 2.0)
				c.draw_line(p0 - n * half * 0.35, p1 - n * half * 0.35, Color("#ffe69a"), 1.6)
				c.draw_circle(p1, half + 1.0, Color(DARK, 0.85))
				c.draw_circle(p1, half, Color("#dca646"))
				c.draw_circle(p1, half * 0.45, edge)
			else:
				c.draw_line(p0, p1, Color(DARK, 0.30), half * 2.0)
				c.draw_line(p0, p1, Color(col, 0.16 + 0.10 * t), half * 2.0)
				c.draw_line(p0, p0.lerp(p1, t), Color(col, 0.42), half * 2.0)
				c.draw_polyline(PackedVector2Array([p0 + n * half, p1 + n * half, p1 - n * half, p0 - n * half, p0 + n * half]), edge, 1.4)
				# Flechas hacia donde va a girar
				var side: Vector2 = n * signf(spin)
				for f: int in range(2):
					var q: Vector2 = p0.lerp(p1, 0.35 + 0.4 * float(f)) + side * (half + 5.0 + 3.0 * t)
					c.draw_polyline(PackedVector2Array([q - d * 3.0, q + side * 4.0, q + d * 3.0]), Color(edge, 0.9), 1.6)
	c.draw_circle(pos, 5.0, Color(DARK, 0.7))
	c.draw_circle(pos, 3.5, edge)


static func draw_zone(c: CanvasItem, z: Dictionary, time: float) -> void:
	if HazardArtLate.owns(z):
		HazardArtLate.zone(c, z, time)
		return
	var col: Color = z["color"] as Color
	if str(z.get("shape", "circle")) == "hands":
		_hands(c, z, col.lerp(Color.WHITE, 0.4), 1.0, true)
		return
	var pos: Vector2 = z["pos"] as Vector2
	var r: float = float(z["radius"])
	var left: float = float(z["linger"]) - float(z["age"])
	# Se adelgaza al final, pero el borde sigue marcando hasta dónde hiere
	var a: float = clampf(left / 0.5, 0.25, 1.0)
	var hot: Color = col.lerp(Color.WHITE, 0.6)
	c.draw_circle(pos, r, Color(col.darkened(0.55), 0.42 * a))
	c.draw_circle(pos, r * (0.72 + 0.06 * sin(time * 8.0)), Color(col, 0.22 * a))
	var step: int = int(time * 15.0)
	for i: int in range(4):
		var b: float = TAU * _hash(int(z["seed"]) + step, i)
		_bolt(c, _polar(pos, b, r * 0.95), _polar(pos, b + 2.0 + _hash(int(z["seed"]) + step, i + 7) * 2.0, r * 0.95), 6.0, step + i * 3, Color(hot if i % 2 == 0 else col, 0.95 * a), 1.4)
	c.draw_arc(pos, r - 1.0, 0.0, TAU, 32, Color(hot, 0.85 * a), 1.6)


## Estallido; t va de 0 a 1. Se dibuja en dos pasadas: el fogonazo y los aros, en el suelo; lo
## que salta (above), por encima de los personajes.
static func draw_impact(c: CanvasItem, h: Dictionary, t: float, above: bool) -> void:
	if HazardArtLate.owns(h):
		if above:
			HazardArtLate.impact(c, h, t)
		else:
			HazardArtLate.flash(c, h, t)
		return
	var pos: Vector2 = h["pos"] as Vector2
	var col: Color = h["color"] as Color
	var hot: Color = col.lerp(Color.WHITE, 0.6)
	var fade: float = 1.0 - t
	var sd: int = int(h["seed"])
	var out: float = 1.0 - pow(1.0 - t, 3.0)
	var shape: String = str(h.get("shape", "circle"))
	if above == (shape in ["wave", "hands"]):
		return
	match shape:
		"line":
			var d := Vector2(cos(float(h["dir"])), sin(float(h["dir"])))
			var e: Vector2 = pos + d * float(h["len"])
			for i: int in range(3):
				_bolt(c, pos, e, float(h["half"]) * (0.6 + 0.4 * float(i)), sd + i + int(t * 6.0) * 7, Color(Color.WHITE if i == 0 else hot, fade), 3.0 - float(i))
			return
		"cone":
			var spread: float = float(h["spread"])
			var a1: float = float(h["dir"]) + lerpf(-spread, spread, minf(1.0, out * 1.4))
			for k: int in range(4):
				var r: float = float(h["radius"]) * (1.0 - 0.13 * float(k))
				c.draw_arc(pos, r, maxf(float(h["dir"]) - spread, a1 - 1.5 * fade), a1, 14, Color(Color.WHITE if k == 0 else hot, fade * (1.0 - 0.18 * float(k))), 4.0 - float(k))
			for i: int in range(12):
				var a: float = float(h["dir"]) + lerpf(-spread, spread, _hash(sd, i))
				_dot(c, _polar(pos, a, float(h["radius"]) * (0.5 + 0.5 * out)) + Vector2(0.0, -14.0 * sin(t * PI) * _hash(sd, i + 5)), 2.0, Color(hot, fade))
			return
		"ring":
			var mid: float = (float(h["inner"]) + float(h["radius"])) * 0.5
			var w: float = float(h["radius"]) - float(h["inner"])
			c.draw_arc(pos, mid, 0.0, TAU, 48, Color(hot, 0.45 * fade * fade), w)
			for i: int in range(18):
				var a: float = TAU * float(i) / 18.0 + _hash(sd, i) * 0.2
				var at: Vector2 = _polar(pos, a, mid)
				# Astillas de hueso que brotan y se hunden
				var up: float = sin(t * PI) * (12.0 + 8.0 * _hash(sd, i + 3))
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-2.5, 0.0), at + Vector2(0.0, -up - 1.0), at + Vector2(2.5, 0.0)]), Color(Color("#fff6dc") if i % 2 == 0 else Color("#e2d2ae"), minf(1.0, fade * 2.0)))
			return
		"wave":
			# Onda de adorno (rugidos): solo aros, sin tapar a nadie
			for k: int in range(3):
				var w: float = float(h["radius"]) * clampf(out * 1.2 - 0.16 * float(k), 0.05, 1.0)
				c.draw_arc(pos, w, 0.0, TAU, 40, Color(Color.WHITE if k == 0 else col, fade * (0.9 - 0.25 * float(k))), 3.0 - float(k) * 0.6)
			return
		"hands":
			c.draw_arc(pos, 10.0 + 34.0 * out, 0.0, TAU, 28, Color(hot, fade), 3.0 * fade + 1.0)
			return
	var r: float = float(h["radius"])
	match str(h.get("style", "volt")):
		"spore":
			for i: int in range(9):
				var at: Vector2 = _polar(pos, TAU * float(i) / 9.0 + _hash(sd, i), r * (0.25 + 0.6 * out * _hash(sd, i + 9))) - Vector2(0.0, 16.0 * out)
				c.draw_circle(at, (3.0 + 5.0 * _hash(sd, i + 30)) * (0.6 + 0.6 * t), Color(col if i % 3 != 0 else Color("#ffde66"), 0.55 * fade))
		"magma":
			for i: int in range(12):
				var at: Vector2 = _polar(pos, TAU * float(i) / 12.0 + _hash(sd, i) * 0.4, r * (0.2 + 0.7 * _hash(sd, i + 4)))
				var up: float = sin(minf(1.0, t * 1.25) * PI) * (16.0 + 26.0 * _hash(sd, i + 8)) * (r / 40.0)
				c.draw_rect(Rect2((at + Vector2(-1.0, -up)).round(), Vector2(3.0, up)), Color(Color("#ff7a1c") if i % 2 == 0 else Color("#ffd24a"), fade))
				_dot(c, at - Vector2(0.0, up), 4.0, Color(Color("#fff4a3"), fade))
		"ice":
			for i: int in range(9):
				var a: float = TAU * float(i) / 9.0 + _hash(sd, i) * 0.4
				var at: Vector2 = _polar(pos, a, r * 0.68 * minf(1.0, _hash(sd, i + 2) + 0.35))
				var up: float = minf(1.0, t * 5.0) * (14.0 + 14.0 * _hash(sd, i + 6))
				var lean := Vector2(cos(a) * 6.0, -up)
				var al: float = minf(1.0, fade * 1.8)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, 1.0), at + lean, at + Vector2(4.0, 1.0)]), Color(Color("#74c6f2"), al))
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, 1.0), at + lean, at + Vector2(-0.5, 1.0)]), Color(Color("#f0fcff"), al))
		"void":
			c.draw_circle(pos, r * 0.8 * fade, Color(Color("#120a20"), 0.75 * fade))
			for i: int in range(14):
				var a: float = TAU * float(i) / 14.0 + t * 2.4
				_dot(c, _polar(pos, a, r * (0.9 - 0.5 * sin(t * PI))), 3.0 if i % 2 == 0 else 2.0, Color(hot, fade))
		"bone":
			for i: int in range(10):
				var a: float = TAU * float(i) / 10.0 + _hash(sd, i) * 0.5
				var at: Vector2 = _polar(pos, a, r * (0.25 + 0.75 * out * _hash(sd, i + 5)))
				var up: float = sin(t * PI) * (10.0 + 14.0 * _hash(sd, i + 7))
				c.draw_line(at - Vector2(0.0, up), at - Vector2(0.0, up) + Vector2(cos(a + t * 9.0), sin(a + t * 9.0)) * 5.0, Color(Color("#fff6dc") if i % 2 == 0 else Color("#dca646"), minf(1.0, fade * 2.0)), 2.0)
		_:
			for i: int in range(3):
				var a: float = TAU * _hash(sd + int(t * 6.0), i)
				_bolt(c, _polar(pos, a, r * 0.3) + Vector2(_hash(sd, i) * 12.0 - 6.0, -58.0), _polar(pos, a, r * 0.5), 7.0, sd + i + int(t * 7.0) * 3, Color(Color.WHITE if i == 0 else hot, fade), 3.0 - float(i) * 0.8)
			for i: int in range(6):
				var a: float = TAU * float(i) / 6.0 + float(sd)
				_bolt(c, pos, _polar(pos, a, r * (0.5 + 0.5 * out)), 6.0, sd + i * 11 + int(t * 8.0), Color(hot, fade), 1.4)


static func draw_flash(c: CanvasItem, h: Dictionary, t: float) -> void:
	if str(h.get("shape", "circle")) != "circle":
		draw_impact(c, h, t, false)
		return
	var pos: Vector2 = h["pos"] as Vector2
	var col: Color = h["color"] as Color
	var r: float = float(h["radius"])
	var fade: float = 1.0 - t
	var out: float = 1.0 - pow(1.0 - t, 3.0)
	c.draw_circle(pos, r * (0.6 + 0.4 * out), Color(col.lerp(Color.WHITE, 0.6), 0.55 * fade * fade))
	c.draw_arc(pos, r * (0.45 + 0.6 * out), 0.0, TAU, 36, Color(Color.WHITE, fade), 1.0 + 3.0 * fade)
	c.draw_arc(pos, r * (0.3 + 0.95 * out), 0.0, TAU, 36, Color(col, fade * 0.8), 1.0 + 2.0 * fade)
