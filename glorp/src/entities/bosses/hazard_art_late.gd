class_name HazardArtLate
extends RefCounted
## Peligros de los tres últimos jefes: vidrio (glass), miel (honey) y tinta (ink). Lo llama HazardArt.
## Igual que allí, el contorno es el del área que hiere y el relleno lo toca justo al estallar.

const STYLES: Array[String] = ["glass", "honey", "ink"]
const DARK := Color(0.03, 0.02, 0.06, 1.0)
const FLASH_AT: float = 0.14


static func owns(h: Dictionary) -> bool:
	return STYLES.has(str(h.get("style", ""))) and str(h.get("shape", "circle")) in ["circle", "line", "hex"]


static func _r(sd: int, i: int) -> float:
	return HazardArt._hash(sd, i)


static func _dir(h: Dictionary) -> Vector2:
	return Vector2.from_angle(float(h.get("dir", 0.0)))


## Contorno abierto (sin repetir el primer punto). grow: lo que ha crecido el relleno.
static func outline(h: Dictionary, grow: float = 1.0) -> PackedVector2Array:
	var pos: Vector2 = h["pos"] as Vector2
	var out := PackedVector2Array()
	match str(h.get("shape", "circle")):
		"line":
			var d: Vector2 = _dir(h)
			var n: Vector2 = d.orthogonal() * float(h["half"])
			var e: Vector2 = pos + d * float(h["len"]) * grow
			out.append_array(PackedVector2Array([pos + n, e + n, e - n, pos - n]))
		"hex":
			for i: int in range(6):
				out.append(pos + Vector2.from_angle(PI / 6.0 + TAU * float(i) / 6.0) * float(h["radius"]) * grow)
		_:
			for i: int in range(32):
				out.append(pos + Vector2.from_angle(TAU * float(i) / 32.0) * float(h["radius"]) * grow)
	return out


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	out.append(pts[0])
	return out


static func warning(c: CanvasItem, h: Dictionary, time: float) -> void:
	var t: float = clampf(float(h["elapsed"]) / maxf(0.01, float(h["duration"])), 0.0, 1.0)
	var col: Color = h["color"] as Color
	var left: float = float(h["duration"]) - float(h["elapsed"])
	var edge: Color = col.lerp(Color.WHITE, 0.85 if left < FLASH_AT else 0.38 + 0.15 * sin(time * 9.0))
	var full: PackedVector2Array = outline(h)
	c.draw_colored_polygon(full, Color(DARK, 0.30))
	c.draw_colored_polygon(full, Color(col, 0.20 + 0.06 * t))
	if t > 0.05:
		c.draw_colored_polygon(outline(h, t), Color(col, 0.20 + 0.22 * t))
	match str(h["style"]):
		"glass":
			_warn_glass(c, h, t, time, edge)
		"honey":
			_warn_honey(c, h, t, time, edge)
		"ink":
			_warn_ink(c, h, t, time, edge)
	var ring: PackedVector2Array = _closed(full)
	c.draw_polyline(ring, Color(DARK, 0.65), 3.0)
	c.draw_polyline(ring, edge, 1.6)


static func _warn_glass(c: CanvasItem, h: Dictionary, t: float, time: float, edge: Color) -> void:
	var pos: Vector2 = h["pos"] as Vector2
	var sd: int = int(h["seed"])
	if str(h.get("shape", "circle")) == "line":
		var d: Vector2 = _dir(h)
		var length: float = float(h["len"])
		if h.has("solid"):
			# Puntas que asoman donde va a crecer el muro
			for i: int in range(int(length / 8.0)):
				var at: Vector2 = pos + d * (float(i) * 8.0 + 4.0)
				var up: float = (3.0 + 5.0 * _r(sd, i)) * t
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-2.5, 1.0), at + Vector2(0.0, -up - 1.0), at + Vector2(2.5, 1.0)]), Color(edge, 0.9))
			return
		# Rayo: dos filos que se cierran sobre el eje y destellos que marcan el sentido
		var n: Vector2 = d.orthogonal() * float(h["half"]) * (1.0 - t)
		for s: float in [-1.0, 1.0]:
			c.draw_line(pos + n * s, pos + n * s + d * length, Color(edge, 0.55 + 0.4 * t), 1.2)
		for i: int in range(int(length / 22.0) + 1):
			var at: Vector2 = pos + d * fposmod(float(i) * 22.0 + time * 90.0, length)
			c.draw_line(at - d * 4.0 + d.orthogonal() * 3.0, at, Color(edge, 0.9), 1.4)
			c.draw_line(at - d * 4.0 - d.orthogonal() * 3.0, at, Color(edge, 0.9), 1.4)
		return
	# La arena se agrieta en placas
	var r: float = float(h["radius"])
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0 + _r(sd, i) * 0.6
		var mid: Vector2 = pos + Vector2.from_angle(a) * r * 0.5 * t
		c.draw_line(pos, mid, Color(edge, 0.85), 1.6)
		c.draw_line(mid, pos + Vector2.from_angle(a + 0.35 * (_r(sd, i + 9) - 0.5)) * r * 0.92 * t, Color(edge, 0.85), 1.2)
		c.draw_line(mid, pos + Vector2.from_angle(a + TAU / 8.0 + _r(sd, i + 1) * 0.2) * r * 0.5 * t, Color(edge, 0.5), 1.0)


static func _hexagon(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in range(7):
		out.append(at + Vector2.from_angle(PI / 6.0 + TAU * float(i) / 6.0) * r)
	return out


static func _warn_honey(c: CanvasItem, h: Dictionary, t: float, time: float, edge: Color) -> void:
	var pos: Vector2 = h["pos"] as Vector2
	match str(h.get("shape", "circle")):
		"line":
			# Pasada en vuelo: galones que corren hacia donde irá
			var d: Vector2 = _dir(h)
			var n: Vector2 = d.orthogonal() * float(h["half"]) * 0.7
			var length: float = float(h["len"])
			for i: int in range(int(length / 26.0) + 1):
				var u: float = fposmod(float(i) * 26.0 + time * 80.0, length)
				var at: Vector2 = pos + d * u
				c.draw_polyline(PackedVector2Array([at - d * 7.0 + n, at, at - d * 7.0 - n]), Color(edge, 0.85 if u < length * t else 0.4), 2.0)
		"hex":
			# La celda late y se cierra hacia dentro
			for k: int in range(2):
				var q: float = float(h["radius"]) * (0.80 - 0.32 * float(k)) * (1.0 - 0.45 * t + 0.05 * sin(time * 12.0 + float(k)))
				c.draw_polyline(_hexagon(pos, q), Color(edge, 0.7 - 0.2 * float(k)), 1.4)
			c.draw_circle(pos, 2.0 + 3.0 * t, Color(edge, 0.8))
		_:
			# Una gota que cae: su sombra encoge hasta el centro
			var r: float = float(h["radius"])
			c.draw_arc(pos, r * (1.0 - 0.8 * t), 0.0, TAU, 24, Color(edge, 0.8), 1.6)
			var drop: Vector2 = pos - Vector2(0.0, 90.0 * (1.0 - t) * (1.0 - t))
			c.draw_circle(drop, 5.5, Color("#6b3208"))
			c.draw_circle(drop, 4.5, Color("#f0a020"))
			c.draw_circle(drop + Vector2(-1.5, -1.5), 1.5, Color("#fff0b0"))


static func _warn_ink(c: CanvasItem, h: Dictionary, t: float, time: float, edge: Color) -> void:
	var pos: Vector2 = h["pos"] as Vector2
	var sd: int = int(h["seed"])
	if str(h.get("shape", "circle")) == "line":
		var d: Vector2 = _dir(h)
		var n: Vector2 = d.orthogonal()
		var length: float = float(h["len"])
		if h.has("solid"):
			# Raíles por los que entra la estantería
			for s: float in [-0.5, 0.5]:
				c.draw_line(pos + n * float(h["half"]) * s, pos + n * float(h["half"]) * s + d * length, Color(edge, 0.7), 1.2)
			for i: int in range(int(length / 12.0)):
				var at: Vector2 = pos + d * (float(i) * 12.0 + 6.0)
				c.draw_line(at - n * float(h["half"]) * 0.8 * t, at + n * float(h["half"]) * 0.8 * t, Color(edge, 0.85), 2.0)
			return
		# La pluma recorre el renglón y va tachando
		var pts := PackedVector2Array()
		var reach: float = length * t
		for i: int in range(int(reach / 7.0) + 2):
			var u: float = minf(float(i) * 7.0, reach)
			pts.append(pos + d * u + n * (float(h["half"]) * 0.55 * (1.0 if i % 2 == 0 else -1.0)))
		c.draw_polyline(pts, Color("#0b1030"), 4.0)
		c.draw_polyline(pts, Color(edge, 0.9), 1.4)
		var nib: Vector2 = pos + d * reach
		c.draw_line(nib, nib + Vector2(5.0, -13.0), Color("#f6edd2"), 3.0)
		c.draw_line(nib, nib + Vector2(2.0, -5.0), Color("#dca646"), 2.0)
		return
	# Borrón que se extiende con dedos
	var r: float = float(h["radius"])
	for i: int in range(9):
		var a: float = TAU * float(i) / 9.0 + _r(sd, i) * 0.5
		var q: float = r * t * (0.55 + 0.35 * _r(sd, i + 12))
		c.draw_line(pos, pos + Vector2.from_angle(a) * q, Color("#0b1030", 0.85), 4.0)
		c.draw_circle(pos + Vector2.from_angle(a) * q, 2.0 + 1.5 * _r(sd, i + 3), Color("#0b1030", 0.85))
	c.draw_arc(pos, r * 0.55, -time * 3.0, -time * 3.0 + 4.0, 16, Color(edge, 0.7), 1.4)


static func zone(c: CanvasItem, z: Dictionary, time: float) -> void:
	var col: Color = z["color"] as Color
	var left: float = float(z["linger"]) - float(z["age"])
	var a: float = clampf(left / 0.45, 0.0, 1.0)
	var pos: Vector2 = z["pos"] as Vector2
	var sd: int = int(z["seed"])
	if z.has("solid"):
		c.draw_colored_polygon(outline(z), Color(col, 0.16 * a))
		return
	var full: PackedVector2Array = outline(z)
	match str(z["style"]):
		"honey":
			var r: float = float(z["radius"])
			c.draw_colored_polygon(full, Color(Color("#7a3c08"), 0.62 * a))
			c.draw_circle(pos, r * 0.86, Color(Color("#d98a18"), 0.62 * a))
			c.draw_circle(pos + Vector2(-r * 0.12, -r * 0.10), r * 0.52, Color(Color("#f6b838"), 0.55 * a))
			for i: int in range(5):
				# Burbujas lentas que suben y revientan
				var u: float = fposmod(time * 0.5 + _r(sd, i), 1.0)
				var at: Vector2 = pos + Vector2.from_angle(TAU * _r(sd, i + 5)) * r * 0.7 * _r(sd, i + 11)
				c.draw_arc(at, 1.0 + 3.0 * u, 0.0, TAU, 10, Color(Color("#fff0b0"), (1.0 - u) * a), 1.0)
			c.draw_arc(pos + Vector2(-r * 0.2, -r * 0.2), r * 0.5, PI * 1.05, PI * 1.55, 8, Color(Color("#fff6cf"), 0.8 * a), 2.0)
			c.draw_polyline(_closed(full), Color(Color("#ffd873"), 0.8 * a), 1.4)
		"ink":
			c.draw_colored_polygon(full, Color(Color("#080c26"), 0.80 * a))
			c.draw_polyline(_closed(full), Color(col.lerp(Color.WHITE, 0.35), 0.95 * a), 1.5)
			if str(z.get("shape", "circle")) == "line":
				var d: Vector2 = _dir(z)
				for i: int in range(int(float(z["len"]) / 18.0)):
					var at: Vector2 = pos + d * (float(i) * 18.0 + 9.0)
					c.draw_line(at - d * 6.0, at + d * 5.0, Color(col, (0.35 + 0.25 * sin(time * 9.0 + float(i))) * a), 1.4)
		_:
			c.draw_colored_polygon(full, Color(col.darkened(0.4), 0.45 * a))
			c.draw_polyline(_closed(full), Color(col.lerp(Color.WHITE, 0.5), 0.9 * a), 1.5)


## Fogonazo en el suelo.
static func flash(c: CanvasItem, h: Dictionary, t: float) -> void:
	var fade: float = 1.0 - t
	var col: Color = h["color"] as Color
	var full: PackedVector2Array = outline(h)
	c.draw_colored_polygon(full, Color(col.lerp(Color.WHITE, 0.6), 0.6 * fade * fade))
	c.draw_polyline(_closed(full), Color(Color.WHITE, fade), 1.0 + 2.0 * fade)
	if str(h.get("shape", "circle")) == "circle":
		var out: float = 1.0 - pow(fade, 3.0)
		c.draw_arc(h["pos"] as Vector2, float(h["radius"]) * (0.35 + 0.85 * out), 0.0, TAU, 32, Color(col, fade * 0.8), 1.0 + 2.0 * fade)


## Lo que salta, por encima de los personajes.
static func impact(c: CanvasItem, h: Dictionary, t: float) -> void:
	var pos: Vector2 = h["pos"] as Vector2
	var col: Color = h["color"] as Color
	var fade: float = 1.0 - t
	var sd: int = int(h["seed"])
	var line: bool = str(h.get("shape", "circle")) == "line"
	if h.has("solid"):
		return
	var d: Vector2 = _dir(h)
	match str(h["style"]):
		"glass":
			if line:
				# Rayo de luz concentrada: núcleo blanco que se afina
				var e: Vector2 = pos + d * float(h["len"])
				c.draw_line(pos, e, Color(col, 0.8 * fade), float(h["half"]) * 2.0 * fade)
				c.draw_line(pos, e, Color(Color.WHITE, fade), float(h["half"]) * fade)
				for s: float in [0.0, PI * 0.5]:
					var q: Vector2 = Vector2.from_angle(s + t * 2.0) * 11.0 * fade
					c.draw_line(e - q, e + q, Color(Color.WHITE, fade), 1.6)
				return
			for i: int in range(9):
				var a: float = TAU * float(i) / 9.0 + _r(sd, i) * 0.5
				var at: Vector2 = pos + Vector2.from_angle(a) * float(h["radius"]) * (0.25 + 0.5 * _r(sd, i + 2))
				var up: float = minf(1.0, t * 5.0) * (12.0 + 16.0 * _r(sd, i + 6))
				var tip: Vector2 = at + Vector2(cos(a) * 7.0, -up)
				var al: float = minf(1.0, fade * 1.8)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, 1.0), tip, at + Vector2(4.0, 1.0)]), Color(Color("#1f8f97"), al))
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, 1.0), tip, at + Vector2(-0.5, 1.0)]), Color(Color("#d4fff2"), al))
			for i: int in range(10):
				# Arena que salta
				var a: float = TAU * _r(sd, i + 30)
				var at: Vector2 = pos + Vector2.from_angle(a) * float(h["radius"]) * (0.3 + 0.8 * t) - Vector2(0.0, 26.0 * sin(t * PI) * _r(sd, i + 40))
				HazardArt._dot(c, at, 3.0 if i % 3 == 0 else 2.0, Color(Color("#ffd9b8") if i % 2 == 0 else Color("#c98a86"), fade))
		"honey":
			if line:
				for i: int in range(6):
					var off: Vector2 = d.orthogonal() * float(h["half"]) * (_r(sd, i) * 1.8 - 0.9)
					var u0: float = minf(1.0, t * 1.8) * float(h["len"])
					c.draw_line(pos + off + d * maxf(0.0, u0 - 70.0), pos + off + d * u0, Color(Color.WHITE if i % 3 == 0 else col, fade), 2.0)
				return
			var r: float = float(h["radius"])
			for i: int in range(9):
				var a: float = TAU * float(i) / 9.0 + _r(sd, i) * 0.6
				var at: Vector2 = pos + Vector2.from_angle(a) * r * (0.2 + 0.7 * t)
				var up: float = sin(minf(1.0, t * 1.2) * PI) * (8.0 + 14.0 * _r(sd, i + 4))
				c.draw_line(at, at - Vector2(0.0, up), Color(Color("#c87812"), fade), 3.0)
				c.draw_circle(at - Vector2(0.0, up), 2.5, Color(Color("#ffd050"), fade))
		"ink":
			if line:
				var n: Vector2 = d.orthogonal()
				for i: int in range(int(float(h["len"]) / 12.0)):
					var at: Vector2 = pos + d * (float(i) * 12.0 + 6.0) + n * float(h["half"]) * (_r(sd, i) * 1.6 - 0.8)
					var up: float = sin(t * PI) * (6.0 + 12.0 * _r(sd, i + 8))
					HazardArt._dot(c, at - Vector2(0.0, up), 3.0 if i % 2 == 0 else 2.0, Color(Color("#0b1030") if i % 3 != 0 else col, fade))
				return
			var r: float = float(h["radius"])
			for i: int in range(12):
				var a: float = TAU * float(i) / 12.0 + _r(sd, i) * 0.4
				var at: Vector2 = pos + Vector2.from_angle(a) * r * (0.3 + 0.7 * t) - Vector2(0.0, 18.0 * sin(t * PI) * _r(sd, i + 3))
				c.draw_circle(at, 1.5 + 2.5 * fade * _r(sd, i + 9), Color(Color("#0b1030") if i % 3 != 0 else col, fade))
