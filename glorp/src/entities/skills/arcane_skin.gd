class_name ArcaneSkin
extends Node2D
## Viste un Projectile con el dibujo, la estela y el impacto de su habilidad. Vive como hijo suyo
## y muere con él. Por aquí pasan también las maestrías que dependen del impacto (on_hit).

const TRAIL: int = 9

var kind: String = "bolt"
var mastered: bool = false
## Se llama con el enemigo alcanzado, después de aplicarle el daño.
var on_hit: Callable = Callable()

var _proj: Projectile = null
var _past: Array[Vector2] = []
var _age: float = 0.0
var _frame: int = -1
var _hits: int = 0
var _returning: bool = false
var _just_hit: bool = false
var _dropped: bool = false


static func dress(proj: Projectile, p_kind: String, p_mastered: bool, p_on_hit: Callable = Callable()) -> void:
	if proj == null:
		return
	proj.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
	for child: Node in proj.get_children():
		if child is Sprite2D:
			(child as Sprite2D).visible = false
	var skin := ArcaneSkin.new()
	skin.kind = p_kind
	skin.mastered = p_mastered
	skin.on_hit = p_on_hit
	skin._proj = proj
	proj.add_child(skin)


func _ready() -> void:
	global_rotation = 0.0
	LightField.tune(_proj, _colors()[1] as Color, 1.18 if mastered else 1.0) # la luz es de la habilidad, no del tipo de daño
	_proj.body_entered.connect(_on_body)
	EventBus.zone_changed.connect(_drop.unbind(2))
	EventBus.player_died.connect(_drop)


## Cambio de zona o muerte: el proyectil se va sin impacto ni disipación.
func _drop() -> void:
	_dropped = true
	set_physics_process(false)
	_proj.queue_free()


func hits() -> int:
	return _hits


func _on_body(body: Node2D) -> void:
	if _dropped or body == null or not body.is_in_group("enemies"):
		return
	_hits += 1
	_just_hit = true
	if _proj.ghost:
		return
	var fx: Dictionary = {"mastered": mastered, "dir": _heading(), "radius": 26.0}
	VfxArcane.play(self, {"hammer": "hammer_hit", "lance": "lance_hit"}.get(kind, "bolt_hit") as String, global_position, fx)
	VfxArcane.shake(self, 1.6 if kind == "hammer" else 0.8)
	if on_hit.is_valid():
		on_hit.call(body)


func _heading() -> Vector2:
	return _proj.get("_dir") as Vector2


func _physics_process(delta: float) -> void:
	global_rotation = 0.0
	_age += delta
	if _proj.is_queued_for_deletion():
		if not _just_hit and not _proj.ghost:
			VfxArcane.play(self, "fizzle", global_position, {"colors": _colors()})
		set_physics_process(false)
		return
	_just_hit = false
	if kind == "hammer" and not _returning and bool(_proj.get("_returning")):
		# Maestría: el camino de vuelta pega la mitad.
		_returning = true
		_proj.set("_damage", float(_proj.get("_damage")) * 0.5)
	_past.push_front(global_position)
	if _past.size() > TRAIL:
		_past.pop_back()
	if int(_age * 30.0) != _frame:
		_frame = int(_age * 30.0)
		queue_redraw()


func _colors() -> Array:
	match kind:
		"hammer", "glass":
			return VfxArcane.HOLY
		"lance":
			return VfxArcane.BLOOD if mastered else VfxArcane.VOID
	return VfxArcane.ASTRAL


func _draw() -> void:
	var cols: Array = _colors()
	var head: Vector2 = _heading()
	var side: Vector2 = head.orthogonal()
	match kind:
		"hammer":
			var spin: float = _age * 17.0 * (-1.0 if head.x < 0.0 else 1.0)
			for i: int in [6, 3]:
				if i < _past.size():
					ArcaneInk.stamp(self, "hammer_m" if mastered else "hammer", _past[i] - global_position, spin - float(i) * 0.5, Color(1.0, 0.85, 0.45, 0.42 - 0.04 * float(i)))
			for i: int in range(1, _past.size()):
				var off := Vector2(ArcaneInk.rnd(i + _frame, 1) - 0.5, ArcaneInk.rnd(i + _frame, 2) - 0.5) * 9.0
				ArcaneInk.dot(self, _past[i] - global_position + off, 3.0 if i < 4 else 2.0, (VfxArcane.GLASS if mastered else cols)[i % 3] as Color)
			ArcaneInk.stamp(self, "hammer_m" if mastered else "hammer", Vector2.ZERO, spin)
		"lance":
			for i: int in range(1, _past.size()):
				var w: float = 1.0 - float(i) / float(TRAIL)
				var wave: float = sin(_age * 26.0 - float(i) * 1.1) * 4.0 * (1.0 - w)
				ArcaneInk.dot(self, _past[i] - global_position + side * wave, 2.0 + 4.0 * w, Color(cols[mini(3, 1 + i / 3)] as Color, 0.35 + 0.6 * w))
				if i % 3 == _frame % 3:
					ArcaneInk.dot(self, _past[i] - global_position + Vector2(0.0, float(i)), 2.0, cols[1] as Color)
			# Cada enemigo atravesado añade un par de púas
			for k: int in range(mini(3, _hits) if mastered else 0):
				for s: float in [-1.0, 1.0]:
					ArcaneInk.stamp(self, "spike", -head * (2.0 + 6.0 * float(k)) + side * s * (6.0 + float(k)), head.angle() + PI * 0.5 + s * 0.7)
			ArcaneInk.stamp(self, "lance_m" if mastered else "lance", Vector2.ZERO, head.angle())
		"glass":
			ArcaneInk.stamp(self, "glass", Vector2.ZERO, head.angle() + _age * 14.0)
			if _past.size() > 3:
				ArcaneInk.dot(self, _past[3] - global_position, 2.0, cols[1] as Color)
		_:
			var small: bool = kind == "shard"
			for i: int in range(1, _past.size()):
				if small and i > 5:
					break
				var w: float = 1.0 - float(i) / float(TRAIL)
				# Estela de rombos que titilan
				if (i + _frame) % 2 == 0:
					ArcaneInk.dot(self, _past[i] - global_position, (2.0 if small else 2.0 + 3.0 * w), Color(cols[mini(3, i / 2)] as Color, 0.3 + 0.7 * w))
				elif not small:
					ArcaneInk.dot(self, _past[i] - global_position + side * (4.0 * (1.0 - w) + 1.0) * (1.0 if i % 4 < 2 else -1.0), 1.0, cols[1] as Color)
			if small:
				ArcaneInk.stamp(self, "shard", Vector2.ZERO, head.angle())
			else:
				ArcaneInk.stamp(self, "bolt_m" if mastered else "bolt", Vector2.ZERO, head.angle())
				if _frame % 4 < 2:
					for d: Vector2 in [head, side, -side]:
						ArcaneInk.dot(self, d * 8.0, 2.0, (VfxArcane.GOLD if mastered else cols[0]) as Color)
