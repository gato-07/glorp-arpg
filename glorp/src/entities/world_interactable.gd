class_name WorldInteractable
extends Area2D

enum Kind { WAYPOINT, PORTAL, FOUNTAIN, DISPENSER, CHEST, MERCHANT, TRAINER }

signal interacted(interactable: WorldInteractable)

const PROMPT_DIST: float = 36.0
const CLICK_DIST: float = 56.0
const NAME_DIST: float = 92.0
const BARK_DIST: float = 62.0
const BARK_COOLDOWN: float = 26.0
const BARK_TIME: float = 3.6
const NPC_FPS: float = 5.0

const NPC_NAMES: Dictionary = {
	Kind.MERCHANT: "Bibb Tresbolsas",
	Kind.TRAINER: "Orvelia, la Séptima Mano",
}
const NPC_BARKS: Dictionary = {
	Kind.MERCHANT: [
		"Todo tiene precio. Hasta el frasco que te mira.",
		"Garantía de por vida. La tuya, no la mía.",
		"¿Esquirlas frescas? Las huelo desde aquí.",
		"No preguntes de quién era esto.",
	],
	Kind.TRAINER: [
		"Siete manos, siete virtudes. Elige cuál duele hoy.",
		"El cuerpo es una máquina mal calibrada.",
		"Muéstrame qué aprendiste ahí fuera.",
		"El muñeco de la izquierda te lleva ventaja.",
	],
}

var kind: int = Kind.PORTAL
var label_text: String = ""
var target_zone: String = ""
var target_spawn: String = "default"
var opened: bool = false

var _sprite_id: String = "portal"
var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null
var _time: float = 0.0
var _configured: bool = false
var _has_texture: bool = false
var _frames: Array[Texture2D] = []
var _name_label: Label = null
var _bark_label: Label = null
var _bark_wait: float = 0.0
var _bark_left: float = 0.0
var _last_bark: int = -1


func _ready() -> void:
	add_to_group("interactables")
	input_pickable = true
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	monitorable = false
	_ensure_nodes()
	if not input_event.is_connected(_on_input_event):
		input_event.connect(_on_input_event)
	if _configured:
		_apply_visuals()


func setup(
	p_kind: int,
	p_label: String,
	p_sprite_id: String,
	p_target_zone: String = "",
	p_target_spawn: String = "default"
) -> void:
	kind = p_kind
	label_text = p_label
	_sprite_id = p_sprite_id
	target_zone = p_target_zone
	target_spawn = p_target_spawn
	opened = false
	_time = randf_range(0.0, TAU)
	_configured = true
	if is_node_ready():
		_ensure_nodes()
		_apply_visuals()


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)

	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 12.0
		_collision.shape = shape
		_collision.position = Vector2(0.0, -6.0)
		add_child(_collision)

	if _prompt_panel == null:
		_prompt_panel = PanelContainer.new()
		_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt_panel.z_index = 26
		_prompt_panel.visible = false
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.05, 0.10, 0.90)
		style.border_color = Color("#42F5E6")
		style.set_border_width_all(1)
		style.set_corner_radius_all(2)
		style.content_margin_left = 4.0
		style.content_margin_right = 4.0
		style.content_margin_top = 1.0
		style.content_margin_bottom = 1.0
		_prompt_panel.add_theme_stylebox_override("panel", style)
		add_child(_prompt_panel)

		_prompt_label = Label.new()
		_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_prompt_label.add_theme_font_size_override("font_size", 7)
		_prompt_label.add_theme_color_override("font_color", Color("#EAFDFB"))
		_prompt_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
		_prompt_label.add_theme_constant_override("outline_size", 1)
		_prompt_panel.add_child(_prompt_label)


func is_npc() -> bool:
	return kind == Kind.MERCHANT or kind == Kind.TRAINER


func _setup_npc(tex_h: float) -> void:
	_frames = PixelArtFactory.get_animation_frames(_sprite_id, "idle")
	if _name_label != null:
		return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	col.shape = shape
	col.position = Vector2(0.0, -3.0)
	body.add_child(col)
	add_child(body)
	(_collision.shape as CircleShape2D).radius = 17.0
	_collision.position = Vector2(0.0, -16.0)

	_name_label = _make_floating_label(7, _accent_color())
	_name_label.text = str(NPC_NAMES[kind])
	_name_label.position = Vector2(-80.0, -tex_h - 11.0)
	_bark_label = _make_floating_label(7, Color("#EDE5D2"))
	_bark_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bark_label.position = Vector2(-80.0, -tex_h - 49.0)
	_bark_label.size = Vector2(160.0, 22.0)


func _make_floating_label(font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(160.0, 10.0)
	lbl.z_index = 25
	lbl.modulate.a = 0.0
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	add_child(lbl)
	return lbl


func _process_npc(delta: float, player_node: Node2D) -> void:
	if not _frames.is_empty():
		_sprite.texture = _frames[int(_time * NPC_FPS) % _frames.size()]
	var dist: float = INF
	if player_node != null:
		var to_player: Vector2 = player_node.global_position - global_position
		dist = to_player.length()
		if absf(to_player.x) > 6.0:
			_sprite.flip_h = to_player.x < 0.0

	_name_label.modulate.a = move_toward(_name_label.modulate.a, 1.0 if dist <= NAME_DIST else 0.0, delta * 5.0)
	_bark_wait = maxf(0.0, _bark_wait - delta)
	_bark_left = maxf(0.0, _bark_left - delta)
	if dist <= BARK_DIST and _bark_wait <= 0.0:
		_bark_wait = BARK_COOLDOWN
		_bark_left = BARK_TIME
		var lines: Array = NPC_BARKS[kind]
		var pick: int = randi_range(0, lines.size() - 1)
		if pick == _last_bark:
			pick = (pick + 1) % lines.size()
		_last_bark = pick
		_bark_label.text = str(lines[pick])
	_bark_label.modulate.a = move_toward(_bark_label.modulate.a, 1.0 if _bark_left > 0.0 else 0.0, delta * 5.0)


func _apply_visuals() -> void:
	if _sprite == null or _prompt_label == null or _prompt_panel == null:
		return
	var tex: Texture2D = PixelArtFactory.get_sprite(_sprite_id)
	_sprite.texture = tex
	_has_texture = tex != null
	if tex != null:
		var tex_h: float = float(tex.get_height())
		_sprite.position = Vector2(0.0, -tex_h * 0.5 + 2.0)

	if is_npc():
		_setup_npc(float(tex.get_height()) if tex != null else 32.0)

	_prompt_label.text = "[E] " + label_text
	_prompt_panel.reset_size()
	var panel_size: Vector2 = _prompt_panel.get_minimum_size()
	_prompt_panel.position = Vector2(-panel_size.x * 0.5, -panel_size.y - 22.0)
	if is_npc():
		# Sobre el nombre: debajo taparía al jugador
		_prompt_panel.position.y = -float(_sprite.texture.get_height()) - 12.0 - panel_size.y
	queue_redraw()


func _draw() -> void:
	var glow_col: Color = _accent_color()
	if is_npc():
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 14.0, Color(0.0, 0.0, 0.0, 0.38))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if not (kind == Kind.CHEST and opened):
		var pulse: float = 0.22 + 0.12 * sin(_time * 3.0)
		draw_set_transform(Vector2(0.0, 0.0), 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 11.0, Color(glow_col.r, glow_col.g, glow_col.b, pulse))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _has_texture:
		draw_rect(Rect2(Vector2(-6.0, -14.0), Vector2(12.0, 14.0)), glow_col)


func _accent_color() -> Color:
	match kind:
		Kind.WAYPOINT:
			return Color("#63C5FF")
		Kind.PORTAL:
			return Color("#B46BFF")
		Kind.FOUNTAIN:
			return Color("#7CFF9E")
		Kind.DISPENSER:
			return Color("#FFD94A")
		Kind.CHEST:
			return Color("#FF9D3B")
		Kind.MERCHANT:
			return Color("#C99BFF")
		Kind.TRAINER:
			return Color("#F0CA74")
		_:
			return Color("#42F5E6")


func _process(delta: float) -> void:
	_time += delta
	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var used: bool = kind == Kind.CHEST and opened
	if is_npc():
		_process_npc(delta, player_node)
	elif _sprite != null:
		if used:
			_sprite.scale = Vector2.ONE
			_sprite.modulate = Color(0.75, 0.72, 0.68, 1.0)
		elif kind == Kind.PORTAL or kind == Kind.WAYPOINT:
			_sprite.scale = Vector2(1.0 + 0.045 * sin(_time * 3.6), 1.0 + 0.06 * sin(_time * 3.6 + 0.8))
		else:
			_sprite.scale = Vector2(1.0, 0.98 + 0.03 * sin(_time * 2.8))
		queue_redraw()

	if _prompt_panel != null:
		_prompt_panel.visible = (
			not used
			and player_node != null
			and global_position.distance_to(player_node.global_position) <= PROMPT_DIST
		)


func activate(_player: Node2D) -> void:
	if kind == Kind.CHEST and opened:
		return

	match kind:
		Kind.WAYPOINT:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.waypoint_modal_requested.emit()
		Kind.PORTAL:
			if target_zone != "":
				SoundManager.play_sfx("portal", 0.05, -6.5)
				EventBus.zone_transition_requested.emit(target_zone, target_spawn)
		Kind.FOUNTAIN:
			SoundManager.play_sfx("cleric_heal", 0.05, -6.5)
			GameState.full_heal()
			EventBus.floating_text_requested.emit(
				global_position + Vector2(0.0, -18.0),
				"Vida y Maná restaurados",
				Color("#7CFF9E")
			)
			EventBus.toast_message.emit("Vida y Maná restaurados", Color("#7CFF9E"))
		Kind.DISPENSER:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			var res: Variant = GameState.call("gamble_bizarre_item", 20)
			if res is ItemInstance:
				var rolled: ItemInstance = res as ItemInstance
				var col: Color = GameEnums.rarity_color(rolled.rarity)
				EventBus.toast_message.emit("Dispensador: " + rolled.display_name, col)
				EventBus.floating_text_requested.emit(
					global_position + Vector2(0.0, -18.0),
					rolled.display_name,
					col
				)
			elif res is Dictionary:
				var d: Dictionary = res as Dictionary
				var ok: bool = bool(d.get("ok", false))
				var msg: String = str(d.get("message", "Dispensador activado"))
				var col2: Color = Color("#FFD94A") if ok else Color("#FF6B6B")
				var item_var: Variant = d.get("item", null)
				if ok and item_var is ItemInstance:
					var g_item: ItemInstance = item_var as ItemInstance
					col2 = GameEnums.rarity_color(g_item.rarity)
					EventBus.floating_text_requested.emit(
						global_position + Vector2(0.0, -18.0),
						g_item.display_name,
						col2
					)
				EventBus.toast_message.emit(msg, col2)
			elif res is bool and not bool(res):
				EventBus.toast_message.emit("Necesitas 20 Esquirlas o espacio", Color("#FF6B6B"))
			else:
				EventBus.toast_message.emit("¡Dispensador activado!", Color("#FFD94A"))
		Kind.MERCHANT:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.shop_requested.emit()
		Kind.TRAINER:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.trainer_requested.emit()
		Kind.CHEST:
			opened = true
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			_sprite_id = "chest_open"
			var open_tex: Texture2D = PixelArtFactory.get_sprite("chest_open")
			if open_tex != null and _sprite != null:
				_sprite.texture = open_tex
			if _prompt_panel != null:
				_prompt_panel.visible = false
			interacted.emit(self)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if kind == Kind.CHEST and opened:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if player_node != null and global_position.distance_to(player_node.global_position) <= CLICK_DIST:
				activate(player_node)
				get_viewport().set_input_as_handled()
