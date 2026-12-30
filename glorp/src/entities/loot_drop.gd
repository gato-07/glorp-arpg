class_name LootDrop
extends Area2D

const BOUNCE_DURATION: float = 0.62
# Tres botes cada vez más bajos: [inicio, fin, altura] en fracción del vuelo
const HOPS: Array = [[0.0, 0.58, 24.0], [0.58, 0.85, 8.0], [0.85, 1.0, 2.5]]
const AUTO_PICKUP_DIST: float = 16.0
const LABEL_DIST: float = 52.0
const VERDICT_REFRESH: float = 0.3

static var _last_drop_sfx_ms: int = 0
static var _last_rare_sfx_ms: int = 0

var item: ItemInstance = null
var shards_amount: int = 0

var _visual_root: Node2D = null
var _glow: Node2D = null
var _glow_color: Color = Color.WHITE
var _glow_power: float = 0.0
var _spin: float = 1.0
var _hop: int = 0
var _squash: float = 0.0
var _sprite: Sprite2D = null
var _label_panel: PanelContainer = null
var _label: Label = null
# «Mejora», «Peor»… bajo el nombre, y la ficha entera al pasar el ratón
var _verdict_label: Label = null
var _verdict_wait: float = 0.0
var _tip_layer: CanvasLayer = null
var _tip: ItemTooltip = null
var _collision: CollisionShape2D = null

var _origin: Vector2 = Vector2.ZERO
var _land_offset: Vector2 = Vector2.ZERO
var _bounce_elapsed: float = 0.0
var _bounce_done: bool = false
var _bob_time: float = 0.0
var _hovered: bool = false
var _label_hovered: bool = false
var _picked_up: bool = false
var _configured: bool = false
var _has_texture: bool = false
var _drop_sfx_played: bool = false
# Lo tiró el jugador: no se recoge solo hasta que se aleje y vuelva.
var _wait_leave: bool = false


func _ready() -> void:
	add_to_group("loot_drops")
	input_pickable = true
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	monitorable = false
	_ensure_nodes()
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)
	if not input_event.is_connected(_on_input_event):
		input_event.connect(_on_input_event)
	if _configured:
		_apply_visuals()


func setup_item(it: ItemInstance, origin: Vector2) -> void:
	item = it
	shards_amount = 0
	_init_spawn(origin)


func setup_shards(amount: int, origin: Vector2) -> void:
	item = null
	shards_amount = maxi(1, amount)
	_init_spawn(origin)


## Para objetos tirados por el jugador; cae siempre sobre suelo pisable.
func wait_for_player_to_leave(zone: ZoneData) -> void:
	_wait_leave = true
	if item != null:
		item.set_meta(&"thrown", true) # GameState.auto_equip_slot
	for i: int in range(12):
		_land_offset = Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(18.0, 26.0)
		if zone == null:
			return
		var t: Vector2i = zone.world_to_tile(_origin + _land_offset)
		if zone.is_walkable(t.x, t.y):
			return
	_land_offset = Vector2.ZERO


func _init_spawn(origin: Vector2) -> void:
	_origin = origin
	global_position = origin
	var angle: float = randf_range(0.0, TAU)
	var dist: float = randf_range(10.0, 22.0)
	_land_offset = Vector2(cos(angle), sin(angle)) * dist
	_bounce_elapsed = 0.0
	_bounce_done = false
	_bob_time = randf_range(0.0, TAU)
	_picked_up = false
	_drop_sfx_played = false
	_spin = -1.0 if _land_offset.x < 0.0 else 1.0
	_hop = 0
	_squash = 0.0
	_configured = true
	if is_node_ready():
		_ensure_nodes()
		_apply_visuals()


func _ensure_nodes() -> void:
	if _visual_root == null:
		_visual_root = Node2D.new()
		add_child(_visual_root)

	if _glow == null:
		_glow = Node2D.new()
		_glow.draw.connect(_draw_glow)
		add_child(_glow)
		move_child(_glow, 0)

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -4.0)
		_visual_root.add_child(_sprite)

	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 9.0
		_collision.shape = shape
		_collision.position = Vector2(0.0, -4.0)
		add_child(_collision)

	if _label_panel == null:
		_label_panel = PanelContainer.new()
		_label_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_label_panel.z_index = 25
		_label_panel.visible = false
		_label_panel.mouse_entered.connect(_on_label_mouse_entered)
		_label_panel.mouse_exited.connect(_on_label_mouse_exited)
		_label_panel.gui_input.connect(_on_label_gui_input)
		add_child(_label_panel)

		_label = Label.new()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_theme_constant_override("separation", -1)
		_label_panel.add_child(lines)
		lines.add_child(_label)
		_verdict_label = _label.duplicate() as Label
		_verdict_label.add_theme_font_size_override("font_size", 7)
		_verdict_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.9))
		_verdict_label.add_theme_constant_override("outline_size", 1)
		_verdict_label.visible = false
		lines.add_child(_verdict_label)


func _apply_visuals() -> void:
	if _sprite == null or _glow == null or _label == null or _label_panel == null:
		return

	var border_color := Color("#E8E8E8")
	var display_txt: String = ""
	var tex: Texture2D = null

	if shards_amount > 0:
		tex = PixelArtFactory.get_item_icon("shard")
		if tex == null:
			tex = PixelArtFactory.get_sprite("shard")
		display_txt = "%d Esquirlas" % shards_amount
		border_color = Color("#42F5E6")
		_glow_power = 0.35
	elif item != null:
		tex = PixelArtFactory.get_instance_icon(item)
		border_color = GameEnums.rarity_color(item.rarity)
		display_txt = item.display_name
		if item.quantity > 1:
			display_txt = "%s x%d" % [item.display_name, item.quantity]
		_glow_power = [0.0, 0.45, 0.75, 1.0][clampi(item.rarity, 0, 3)]
		if item.is_quest(): # lo que se ha venido a buscar no queda debajo de otro cartel
			border_color = Color("#FFD94A")
			_label_panel.z_index = 26

	_glow_color = border_color
	_has_texture = tex != null
	_sprite.texture = tex

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.09, 0.88)
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 4.0
	style.content_margin_right = 4.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	_label_panel.add_theme_stylebox_override("panel", style)

	_label.text = display_txt
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", border_color)
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.9))
	_label.add_theme_constant_override("outline_size", 1)
	_label_panel.reset_size()
	var panel_size: Vector2 = _label_panel.get_minimum_size()
	_label_panel.position = Vector2(-panel_size.x * 0.5, -panel_size.y - 14.0)
	_play_drop_sfx_once()
	queue_redraw()


func _play_drop_sfx_once() -> void:
	if _drop_sfx_played or not is_inside_tree():
		return
	_drop_sfx_played = true
	var now_ms: int = Time.get_ticks_msec()
	var is_high_rarity: bool = (
		item != null
		and (item.rarity == GameEnums.ItemRarity.RARE or item.rarity == GameEnums.ItemRarity.UNIQUE)
	)
	if is_high_rarity:
		if now_ms - _last_rare_sfx_ms >= 75:
			_last_rare_sfx_ms = now_ms
			SoundManager.play_sfx("loot_rare", 0.04, -8.5)
			LightField.flash(self, global_position, 96.0, _glow_color, 0.6)
			FxParticles.burst("mote", global_position, 8, [Color.WHITE, _glow_color.lightened(0.4), _glow_color], 60.0)
	else:
		if now_ms - _last_drop_sfx_ms >= 95:
			_last_drop_sfx_ms = now_ms
			SoundManager.play_sfx("loot_drop", 0.10, -13.0)


func _draw() -> void:
	# La sombra encoge cuando la pieza está en el aire.
	var lift: float = clampf(-_visual_root.position.y / 26.0, 0.0, 1.0) if _visual_root != null else 0.0
	draw_set_transform(Vector2(0.0, 4.0), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 7.0 - 3.0 * lift, Color(0.0, 0.0, 0.0, 0.38 - 0.18 * lift))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _has_texture and _visual_root != null:
		var col: Color = Color("#42F5E6") if shards_amount > 0 else (
			GameEnums.rarity_color(item.rarity) if item != null else Color.WHITE
		)
		draw_rect(Rect2(_visual_root.position + Vector2(-3.0, -7.0), Vector2(6.0, 6.0)), col)


## Halo en el suelo, columna de luz y chispas, según la rareza.
func _draw_glow() -> void:
	if _glow_power <= 0.0:
		return
	var grown: float = 1.0 if _bounce_done else clampf(_bounce_elapsed / BOUNCE_DURATION, 0.0, 1.0)
	var pulse: float = (0.80 + 0.20 * sin(_bob_time * 3.4)) * grown
	var c: Color = _glow_color
	_glow.draw_set_transform(Vector2(0.0, 4.0), 0.0, Vector2(1.0, 0.45))
	for i: int in range(3):
		_glow.draw_circle(Vector2.ZERO, (8.0 + 7.0 * _glow_power) * (1.0 - 0.27 * float(i)), Color(c, 0.13 * pulse))
	if _glow_power >= 0.7:
		_glow.draw_arc(Vector2.ZERO, 11.0 + 4.0 * _glow_power, 0.0, TAU, 24, Color(c, 0.40 * pulse), 1.0)
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var height: float = 56.0 * _glow_power * grown
	var bands: int = 8
	for i: int in range(bands):
		var fade: float = 1.0 - float(i) / float(bands)
		var h: float = height / float(bands)
		var y: float = 3.0 - h * float(i + 1)
		_glow.draw_rect(Rect2(-4.0, y, 8.0, h), Color(c, 0.32 * fade * pulse))
		_glow.draw_rect(Rect2(-1.0, y, 2.0, h), Color(c.lerp(Color.WHITE, 0.6), 0.55 * fade * pulse))

	var motes: int = int(round(_glow_power * 6.0)) if _glow_power >= 0.7 else 0
	for i: int in range(motes):
		var life: float = fposmod(_bob_time * 0.55 + float(i) / float(motes), 1.0)
		var x: float = roundf(sin(float(i) * 2.4 + life * 3.0) * 9.0)
		_glow.draw_rect(Rect2(x, roundf(3.0 - life * 30.0), 1.0, 1.0), Color(c.lerp(Color.WHITE, 0.5), sin(life * PI) * grown))


func _process(delta: float) -> void:
	if _picked_up:
		return

	_bob_time += delta
	if not _bounce_done:
		_bounce_elapsed += delta
		var t: float = clampf(_bounce_elapsed / BOUNCE_DURATION, 0.0, 1.0)
		global_position = _origin + _land_offset * t
		var hop: int = 0
		while hop < HOPS.size() - 1 and t >= float(HOPS[hop][1]):
			hop += 1
		if hop != _hop:
			_hop = hop
			_squash = 1.0
		var k: float = clampf(inverse_lerp(float(HOPS[hop][0]), float(HOPS[hop][1]), t), 0.0, 1.0)
		_visual_root.position = Vector2(0.0, -4.0 * float(HOPS[hop][2]) * k * (1.0 - k))
		# Da una vuelta en el primer vuelo y cae derecho.
		_sprite.rotation = _spin * TAU * (k - 1.0) if hop == 0 else 0.0
		if t >= 1.0:
			_bounce_done = true
			_squash = 0.7
			_bob_time = 0.0
			_sprite.rotation = 0.0
			_visual_root.position = Vector2.ZERO
	else:
		_visual_root.position = Vector2(0.0, -absf(sin(_bob_time * 1.6)) * 2.0)

	_squash = maxf(0.0, _squash - delta * 6.0)
	_sprite.scale = Vector2(1.0 + 0.28 * _squash, 1.0 - 0.28 * _squash)
	if _glow_power > 0.0:
		_glow.queue_redraw()
	queue_redraw()

	var show_label: bool = _hovered or _label_hovered or Input.is_action_pressed("show_loot_labels") and not ChatBox.is_busy()
	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player_node != null:
		var dist: float = global_position.distance_to(player_node.global_position)
		if dist <= LABEL_DIST:
			show_label = true
		if _wait_leave and _bounce_done and dist > AUTO_PICKUP_DIST + 14.0:
			_wait_leave = false
		if _bounce_done and not _wait_leave and dist <= AUTO_PICKUP_DIST and _is_auto_pickup():
			try_pickup()
			return

	if _label_panel != null:
		_label_panel.visible = show_label
		_verdict_wait -= delta
		if show_label and _verdict_wait <= 0.0:
			_verdict_wait = VERDICT_REFRESH
			_refresh_verdict()
		_show_tip(_hovered or _label_hovered)
		if show_label:
			var panel_size: Vector2 = _label_panel.get_minimum_size()
			var y_off: float = _visual_root.position.y if _visual_root != null else 0.0
			_label_panel.position = Vector2(-panel_size.x * 0.5, -panel_size.y - 14.0 + y_off)


func _refresh_verdict() -> void:
	var v: ItemVerdict = ItemVerdict.of(item)
	_verdict_label.visible = v.kind != ItemVerdict.Kind.NONE
	if _verdict_label.visible:
		_verdict_label.text = ("▲ " if v.kind == ItemVerdict.Kind.BETTER else "") + v.word()
		_verdict_label.add_theme_color_override("font_color", v.color())
	_label_panel.reset_size()


# La ficha vive en una capa propia: el mundo se mueve y la cámara acerca, la ficha no.
func _show_tip(on: bool) -> void:
	if not on or item == null:
		if _tip != null:
			_tip.hide_tooltip()
		return
	if _tip == null:
		_tip_layer = CanvasLayer.new()
		_tip_layer.layer = 11 # sobre el HUD y el rótulo de zona
		add_child(_tip_layer)
		_tip = ItemTooltip.new()
		_tip_layer.add_child(_tip)
	var mouse: Vector2 = get_viewport().get_mouse_position()
	if _tip.visible:
		_tip.update_position(mouse)
	else:
		_tip.show_item(item, mouse)


func _is_auto_pickup() -> bool:
	if shards_amount > 0:
		return true
	if item != null and item.is_stackable() and item.is_consumable():
		return true
	return false


func try_pickup() -> bool:
	if _picked_up:
		return false

	if shards_amount > 0:
		_picked_up = true
		SoundManager.play_sfx("loot_pickup", 0.08, -8.5)
		GameState.add_shards(shards_amount)
		EventBus.floating_text_requested.emit(
			global_position + Vector2(0.0, -10.0),
			"+%d Esquirlas" % shards_amount,
			Color("#42F5E6")
		)
		queue_free()
		return true

	if item != null:
		var added: bool = GameState.auto_equip(item) or GameState.add_item_to_inventory(item)
		if added:
			_picked_up = true
			SoundManager.play_sfx("loot_pickup", 0.08, -8.5)
			var rarity_col: Color = GameEnums.rarity_color(item.rarity)
			var msg: String = "+" + item.display_name
			if item.quantity > 1:
				msg = "+%dx %s" % [item.quantity, item.display_name]
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -12.0), msg, rarity_col)
			queue_free()
			return true
		else:
			EventBus.toast_message.emit("Inventario lleno", Color("#FF6B6B"))
			return false

	return false


func _on_mouse_entered() -> void:
	_hovered = true


func _on_mouse_exited() -> void:
	_hovered = false


func _on_label_mouse_entered() -> void:
	_label_hovered = true


func _on_label_mouse_exited() -> void:
	_label_hovered = false


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if player_node == null or global_position.distance_to(player_node.global_position) <= 68.0:
				try_pickup()
				get_viewport().set_input_as_handled()


func _on_label_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if player_node == null or global_position.distance_to(player_node.global_position) <= 78.0:
				try_pickup()
				get_viewport().set_input_as_handled()
