class_name LootDrop
extends Area2D

const BOUNCE_DURATION: float = 0.35
const BOUNCE_HEIGHT: float = 20.0
const AUTO_PICKUP_DIST: float = 16.0
const LABEL_DIST: float = 52.0

static var _last_drop_sfx_ms: int = 0
static var _last_rare_sfx_ms: int = 0

var item: ItemInstance = null
var shards_amount: int = 0

var _visual_root: Node2D = null
var _beam: ColorRect = null
var _beam_core: ColorRect = null
var _sprite: Sprite2D = null
var _label_panel: PanelContainer = null
var _label: Label = null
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
	_configured = true
	if is_node_ready():
		_ensure_nodes()
		_apply_visuals()


func _ensure_nodes() -> void:
	if _visual_root == null:
		_visual_root = Node2D.new()
		add_child(_visual_root)

	if _beam == null:
		_beam = ColorRect.new()
		_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_beam.visible = false
		_visual_root.add_child(_beam)

	if _beam_core == null:
		_beam_core = ColorRect.new()
		_beam_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_beam_core.visible = false
		_visual_root.add_child(_beam_core)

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
		_label_panel.add_child(_label)


func _apply_visuals() -> void:
	if _sprite == null or _beam == null or _beam_core == null or _label == null or _label_panel == null:
		return

	var beam_color := Color(0.0, 0.0, 0.0, 0.0)
	var show_beam: bool = false
	var beam_height: float = 34.0
	var border_color := Color("#E8E8E8")
	var display_txt: String = ""
	var tex: Texture2D = null

	if shards_amount > 0:
		tex = PixelArtFactory.get_item_icon("shard")
		if tex == null:
			tex = PixelArtFactory.get_sprite("shard")
		display_txt = "%d Esquirlas" % shards_amount
		border_color = Color("#42F5E6")
		beam_color = Color(0.26, 0.96, 0.90, 0.24)
		beam_height = 20.0
		show_beam = true
	elif item != null:
		var icon_id: String = item.base_data.icon_id if item.base_data != null else "default"
		tex = PixelArtFactory.get_item_icon(icon_id)
		border_color = GameEnums.rarity_color(item.rarity)
		display_txt = item.display_name
		if item.quantity > 1:
			display_txt = "%s x%d" % [item.display_name, item.quantity]
		if item.rarity == GameEnums.ItemRarity.MAGIC:
			show_beam = true
			beam_height = 28.0
			beam_color = Color(border_color.r, border_color.g, border_color.b, 0.24)
		elif item.rarity == GameEnums.ItemRarity.RARE:
			show_beam = true
			beam_height = 38.0
			beam_color = Color(border_color.r, border_color.g, border_color.b, 0.30)
		elif item.rarity == GameEnums.ItemRarity.UNIQUE:
			show_beam = true
			beam_height = 52.0
			beam_color = Color(border_color.r, border_color.g, border_color.b, 0.38)

	_has_texture = tex != null
	_sprite.texture = tex

	_beam.visible = show_beam
	_beam_core.visible = show_beam
	if show_beam:
		_beam.color = beam_color
		_beam.position = Vector2(-4.0, -beam_height)
		_beam.size = Vector2(8.0, beam_height)
		_beam_core.color = Color(1.0, 1.0, 1.0, beam_color.a * 0.9)
		_beam_core.position = Vector2(-1.0, -beam_height)
		_beam_core.size = Vector2(2.0, beam_height)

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
	else:
		if now_ms - _last_drop_sfx_ms >= 95:
			_last_drop_sfx_ms = now_ms
			SoundManager.play_sfx("loot_drop", 0.10, -13.0)


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 6.0, Color(0.0, 0.0, 0.0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _has_texture and _visual_root != null:
		var col: Color = Color("#42F5E6") if shards_amount > 0 else (
			GameEnums.rarity_color(item.rarity) if item != null else Color.WHITE
		)
		draw_rect(Rect2(_visual_root.position + Vector2(-3.0, -7.0), Vector2(6.0, 6.0)), col)


func _process(delta: float) -> void:
	if _picked_up:
		return

	_bob_time += delta
	if not _bounce_done:
		_bounce_elapsed += delta
		var t: float = clampf(_bounce_elapsed / BOUNCE_DURATION, 0.0, 1.0)
		global_position = _origin + _land_offset * t
		var arc_y: float = -4.0 * BOUNCE_HEIGHT * t * (1.0 - t)
		if _visual_root != null:
			_visual_root.position = Vector2(0.0, arc_y)
		if t >= 1.0:
			_bounce_done = true
			if _visual_root != null:
				_visual_root.position = Vector2.ZERO
	elif _visual_root != null:
		var bob_y: float = sin(_bob_time * 3.0) * 1.4
		_visual_root.position = Vector2(0.0, bob_y)

	if _beam != null and _beam.visible:
		var pulse: float = 0.78 + 0.22 * sin(_bob_time * 4.2)
		_beam.modulate.a = pulse
		_beam_core.modulate.a = pulse

	var show_label: bool = _hovered or _label_hovered or Input.is_action_pressed("show_loot_labels")
	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player_node != null:
		var dist: float = global_position.distance_to(player_node.global_position)
		if dist <= LABEL_DIST:
			show_label = true
		if _bounce_done and dist <= AUTO_PICKUP_DIST and _is_auto_pickup():
			try_pickup()
			return

	if _label_panel != null:
		_label_panel.visible = show_label
		if show_label:
			var panel_size: Vector2 = _label_panel.get_minimum_size()
			var y_off: float = _visual_root.position.y if _visual_root != null else 0.0
			_label_panel.position = Vector2(-panel_size.x * 0.5, -panel_size.y - 14.0 + y_off)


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
		var added: bool = GameState.add_item_to_inventory(item)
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
