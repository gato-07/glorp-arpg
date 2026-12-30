class_name TrainingDummy
extends CharacterBody2D
## Muñeco de prácticas del Bastión. Encaja cualquier golpe como un enemigo, pero ni muere, ni ataca,
## ni da experiencia. Sobre él se lee el daño por segundo de la última tanda. Cada equipo lleva el
## suyo: por la red no viaja nada.

const GROUP: String = "training_dummy"
## Sin golpes durante este rato, la siguiente tanda empieza de cero.
const REST: float = 4.0
## Lo que tarda en borrarse el marcador después de la tanda.
const SHOW: float = 12.0
const AWAY: float = 2.0
const TINT: Color = Color("#F0CA74")

## A media vida para siempre: no activa ni lo de «enemigo intacto» ni las ejecuciones.
var hp: float = 600.0
var max_hp: float = 1000.0
var puppet: bool = false
var net_id: int = 0
var status: StatusEffects = StatusEffects.new(self)
## Para quien pregunta si hay pelea cerca: este no persigue a nadie.
var _dead: bool = false
var _aggro_range: float = -1.0
var _windup_timer: float = 0.0
var _hurt_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO

var total: float = 0.0
var last_hit: float = 0.0
var hits: int = 0

var _home: Vector2 = Vector2.ZERO
var _spot: Vector2 = Vector2.ZERO   ## donde está ahora: solo la Permuta lo cambia, y por un rato
var _away: float = 0.0
var _time: float = 0.0
var _since: float = INF     ## desde el último golpe
var _length: float = 0.0    ## lo que dura la tanda
var _lean: float = 0.0
var _lean_speed: float = 0.0
var _flash: float = 0.0
var _squash: float = 0.0
var _dirty: bool = false
var _sprite: Sprite2D = null
var _panel: Node2D = null
var _dps_label: Label = null
var _more_label: Label = null


func _ready() -> void:
	add_to_group("enemies")
	add_to_group(GROUP)
	collision_layer = 4
	collision_mask = 0
	_home = global_position
	_spot = _home
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = PixelArtFactory.get_sprite("prop_dummy")
	if _sprite.texture != null:
		_sprite.offset = Vector2(0.0, -float(_sprite.texture.get_height()) * 0.5 + 2.0) # gira sobre el pie
	add_child(_sprite)
	add_child(_shape(CircleShape2D.new(), Vector2(0.0, -3.0)))
	# El poste cierra el paso a los pies, no a los disparos
	var post := StaticBody2D.new()
	post.add_to_group("low_obstacle")
	post.collision_layer = 1
	post.collision_mask = 0
	var foot := RectangleShape2D.new()
	foot.size = Vector2(9.0, 6.0)
	post.add_child(_shape(foot, Vector2(0.0, -2.0)))
	add_child(post)
	_panel = Node2D.new()
	_panel.position = Vector2(0.0, -66.0)
	_panel.z_index = 24
	_panel.visible = false
	add_child(_panel)
	_dps_label = _make_label(0.0, 8, TINT)
	_more_label = _make_label(10.0, 7, Color("#C9C3D6"))


func _shape(shape: Shape2D, at: Vector2) -> CollisionShape2D:
	if shape is CircleShape2D:
		(shape as CircleShape2D).radius = 7.5
	var c := CollisionShape2D.new()
	c.shape = shape
	c.position = at
	return c


func _make_label(y: float, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(-90.0, y)
	l.size = Vector2(180.0, 10.0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	_panel.add_child(l)
	return l


func take_damage(amount: float, damage_type: int, is_crit: bool = false, source: int = PlayerPassives.SRC_DIRECT) -> float:
	if amount <= 0.0:
		return 0.0
	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		var hit: Dictionary = passives.modify_hit(self, amount, is_crit, source, damage_type)
		amount = float(hit["amount"])
		is_crit = bool(hit["crit"])
	amount = maxf(1.0, amount)
	_note(amount)
	last_hit = amount
	hits += 1
	var color: Color = Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var push: Vector2 = (global_position - player.global_position).normalized() if player != null else Vector2.RIGHT
	_shove(push.x, 1.5 if is_crit else 1.0)
	_flash = 0.12
	_squash = 1.0
	SoundManager.play_sfx("crit" if is_crit else "hit", 0.12, -8.5)
	_show_damage(amount, color, is_crit)
	var wr: WorldRoot = get_tree().get_first_node_in_group("world_root") as WorldRoot
	if wr != null:
		CombatFx.impact(wr.get_effects_layer(), global_position + Vector2(0.0, -14.0), push, 0.65 if is_crit else 0.35, color, is_crit)
		wr.add_shake(1.8 if is_crit else 0.9, push)
	FxParticles.burst("dust", global_position + Vector2(0.0, -14.0), 3 if is_crit else 1, [Color("#cdaa69"), Color("#8c6c3c")], 45.0, push)
	if passives != null:
		passives.on_hit_landed(is_crit, source)
		passives.after_hit(self, amount, damage_type, is_crit, source)
	return amount


func take_dot_damage(amount: float, _damage_type: int, color: Color) -> void:
	if amount > 0.0:
		_note(amount)
		_show_damage(amount, color, false)


func apply_knockback(impulse: Vector2) -> void:
	_shove(impulse.x, clampf(impulse.length() / 160.0, 0.2, 1.4))


## Permuta Sombría: aguanta un momento donde lo dejan (para la bomba) y vuelve a su sitio.
func net_place(at: Vector2) -> void:
	_spot = at
	_away = AWAY
	global_position = at


func _go_home(delta: float) -> void:
	if _spot == _home:
		return
	_away -= delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if _away <= 0.0 and (player == null or player.global_position.distance_to(_home) > 16.0):
		_spot = _home
		FxParticles.burst("dust", _home, 6, [Color("#cdaa69"), Color("#8c6c3c")], 50.0)


## Daño por segundo de la tanda. Con menos de un segundo no se exagera: cuenta como uno.
func dps() -> float:
	return total / maxf(1.0, _length)


func _note(amount: float) -> void:
	if _since > REST:
		total = 0.0
		hits = 0
		_length = 0.0
	total += amount
	_since = 0.0
	_dirty = true


func _shove(side: float, force: float) -> void:
	var to: float = signf(side) if absf(side) > 0.1 else (1.0 if _lean <= 0.0 else -1.0)
	_lean_speed = clampf(_lean_speed + to * force * 4.2, -9.0, 9.0)


func _show_damage(amount: float, color: Color, is_crit: bool) -> void:
	var wr: WorldRoot = get_tree().get_first_node_in_group("world_root") as WorldRoot
	if wr != null:
		var at: Vector2 = global_position + Vector2(randf_range(-6.0, 6.0), -30.0)
		wr.spawn_floating_text(at, ("%d!" if is_crit else "%d") % maxi(1, roundi(amount)), color, is_crit)


func _physics_process(delta: float) -> void:
	_time += delta
	_go_home(delta)
	global_position = _spot # ganchos y empujones lo mecen, pero no se lo llevan
	_knockback = Vector2.ZERO
	if status.any_active():
		status.tick(delta)
		queue_redraw()
		_dirty = true
	elif _sprite.self_modulate != Color.WHITE:
		queue_redraw()
	_sprite.self_modulate = status.tint()
	if _since <= REST:
		_length += delta
	_since += delta
	_sway(delta)
	_write()


# Un muelle: se vence con el golpe y vuelve solo.
func _sway(delta: float) -> void:
	var step: float = minf(delta, 0.033) * status.time_scale()
	_lean_speed += (-_lean * 95.0 - _lean_speed * 5.0) * step
	_lean = clampf(_lean + _lean_speed * step, -0.55, 0.55)
	_sprite.rotation = _lean
	_flash = maxf(0.0, _flash - delta)
	_squash = maxf(0.0, _squash - delta * 7.0)
	_sprite.modulate = Color(2.6, 2.6, 2.6) if _flash > 0.0 else Color.WHITE
	_sprite.scale = Vector2(1.0 + 0.12 * _squash, 1.0 - 0.10 * _squash)


func _write() -> void:
	_panel.visible = _since < SHOW
	if not _panel.visible:
		return
	_panel.modulate.a = clampf((SHOW - _since) * 1.5, 0.0, 1.0)
	if _since > REST and not _dirty:
		return # la tanda acabó: el número se queda quieto
	_dirty = false
	_dps_label.text = "%d por segundo" % roundi(dps())
	_more_label.text = "Último golpe %d · Total %d" % [roundi(last_hit), roundi(total)]


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 9.0, Color(0.0, 0.0, 0.0, 0.36))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if status.any_active():
		status.draw_on(self, -34.0, 9.0, _time)
