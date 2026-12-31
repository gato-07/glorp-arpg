class_name WorldInteractable
extends Area2D

enum Kind { WAYPOINT, PORTAL, FOUNTAIN, DISPENSER, CHEST, MERCHANT, TRAINER, CODEX, ROOM, COOK, TABLE, JUAN, SLOT, BLACKJACK, ROULETTE, STASH }

signal interacted(interactable: WorldInteractable)

const PROMPT_DIST: float = 36.0
const CLICK_DIST: float = 56.0
const NAME_DIST: float = 92.0
const BARK_DIST: float = 62.0
const BARK_COOLDOWN: float = 26.0
const BARK_TIME: float = 3.6
const NPC_FPS: Dictionary = {"idle": 7.0, "talk": 9.0, "special": 9.0}

const NPC_IDS: Dictionary = {Kind.MERCHANT: NpcDialogue.MERCHANT, Kind.TRAINER: NpcDialogue.TRAINER, Kind.COOK: NpcDialogue.COOK, Kind.JUAN: NpcDialogue.JUAN}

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
## Lo activa la viñeta de diálogo mientras el NPC habla.
var talking: bool = false
var in_dialog: bool = false

var _anims: Dictionary = {}
var _anim: String = "idle"
var _anim_time: float = 0.0
var _gesture_wait: float = 0.0
var _name_label: Label = null
var _bark_label: Label = null
var _bark_panel: PanelContainer = null
var _bark_wait: float = 0.0
var _bark_left: float = 0.0
var _codex_body: StaticBody2D = null
var _room_body: StaticBody2D = null
var _table_body: StaticBody2D = null
## Bibb detrás de la mesa de blackjack (solo se ve con el jugador en el salón).
var _dealer: Sprite2D = null
## 1 = a la vista. Bibb no puede estar a la vez en el puesto y en la mesa.
var _presence: float = 1.0
var _room_sig: String = ""
var _room_active: bool = false
## Tapa del alijo: 0 cerrada, 1 abierta. Cada jugador ve la suya.
var _lid: float = 0.0
var _lid_open: bool = false
## Permite inyectar un doble de Net en las pruebas sin alterar el autoload.
var net_ref: Node = null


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
	if not EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.connect(_on_level_changed)
	if _configured:
		_apply_visuals()


## El precio del dispensador sube con el nivel del jugador.
func _on_level_changed(_level: int, _xp: int, _xp_to_next: int, _points: int) -> void:
	if kind == Kind.DISPENSER and label_text != MerchantStock.dispenser_label():
		label_text = MerchantStock.dispenser_label()
		_apply_visuals()


func _exit_tree() -> void:
	var n: Node = _net()
	if n != null and n.has_signal("session_changed") and n.is_connected("session_changed", _refresh_room_frames):
		n.disconnect("session_changed", _refresh_room_frames)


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
	return NPC_IDS.has(kind)


func _setup_npc(tex_h: float) -> void:
	for anim: String in NpcArt.NPC_ANIMS:
		_anims[anim] = PixelArtFactory.get_animation_frames(_sprite_id, anim)
	_gesture_wait = randf_range(5.0, 9.0)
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
	_name_label.text = str(NpcDialogue.NAMES[npc_id()])
	_name_label.position = Vector2(-80.0, -tex_h - 11.0)
	# Comentario al pasar: un bocadillo pequeño que brota sobre su cabeza
	_bark_panel = PanelContainer.new()
	_bark_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bark_panel.z_index = 27
	_bark_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.08, 0.92)
	style.border_color = Color(_accent_color(), 0.75)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 2.0
	_bark_panel.add_theme_stylebox_override("panel", style)
	add_child(_bark_panel)
	_bark_label = Label.new()
	_bark_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bark_label.add_theme_font_size_override("font_size", 7)
	_bark_label.add_theme_color_override("font_color", Color("#EDE5D2"))
	_bark_panel.add_child(_bark_label)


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


func npc_id() -> String:
	return str(NPC_IDS.get(kind, ""))


## Abrir el abrigo / alzar la mano. Se reproduce una vez y vuelve a lo que tocara.
func play_gesture() -> void:
	_set_anim("special")
	_gesture_wait = randf_range(9.0, 16.0)


func _set_anim(anim: String) -> void:
	if anim != _anim:
		_anim = anim
		_anim_time = 0.0


func _animate_npc(delta: float) -> void:
	var frames: Array = _anims.get(_anim, [])
	if frames.is_empty():
		return
	_anim_time += delta
	_gesture_wait -= delta
	var i: int = int(_anim_time * float(NPC_FPS[_anim]))
	if _anim == "special":
		if i >= frames.size():
			_set_anim("talk" if talking else "idle")
			i = 0
			frames = _anims[_anim]
	elif _gesture_wait <= 0.0 and not talking:
		play_gesture()
		i = 0
		frames = _anims[_anim]
	else:
		_set_anim("talk" if talking else "idle")
		frames = _anims[_anim]
	_sprite.texture = frames[i % frames.size()]


func _bark() -> void:
	_bark_wait = BARK_COOLDOWN
	_bark_left = BARK_TIME
	_bark_label.text = NpcDialogue.pick(npc_id(), "barks")
	_bark_panel.visible = true
	_bark_panel.reset_size()
	var sz: Vector2 = _bark_panel.get_combined_minimum_size()
	_bark_panel.position = Vector2(-roundf(sz.x * 0.5), -float(_sprite.texture.get_height()) - 28.0 - sz.y)
	_bark_panel.pivot_offset = Vector2(sz.x * 0.5, sz.y)
	_bark_panel.scale = Vector2(0.2, 0.2)
	create_tween().tween_property(_bark_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process_npc(delta: float, player_node: Node2D) -> void:
	_animate_npc(delta)
	var dist: float = INF
	if player_node != null:
		var to_player: Vector2 = player_node.global_position - global_position
		dist = to_player.length()
		if absf(to_player.x) > 6.0:
			_sprite.flip_h = to_player.x < 0.0

	_name_label.modulate.a = move_toward(_name_label.modulate.a, 1.0 if dist <= NAME_DIST and not in_dialog else 0.0, delta * 5.0)
	_bark_wait = maxf(0.0, _bark_wait - delta)
	_bark_left = maxf(0.0, _bark_left - delta)
	if in_dialog:
		# La viñeta ya habla por él
		_bark_left = 0.0
		_bark_wait = maxf(_bark_wait, 8.0)
	elif dist <= BARK_DIST and _bark_wait <= 0.0 and _presence >= 1.0:
		_bark()
	_bark_panel.modulate.a = move_toward(_bark_panel.modulate.a, 1.0 if _bark_left > 0.0 else 0.0, delta * 6.0)
	queue_redraw()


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
	elif kind == Kind.CODEX:
		_setup_codex()
	elif kind == Kind.ROOM:
		_setup_room()
	elif kind == Kind.TABLE:
		_setup_table()
	elif kind == Kind.SLOT:
		_setup_slot()
	elif is_game_table():
		_setup_game_table()
	elif kind == Kind.STASH:
		_setup_stash()

	_prompt_label.text = "[E] " + ("Hablar" if is_npc() else label_text)
	_prompt_panel.reset_size()
	var panel_size: Vector2 = _prompt_panel.get_minimum_size()
	_prompt_panel.position = Vector2(-panel_size.x * 0.5, -panel_size.y - 22.0)
	if is_npc():
		# Sobre el nombre: debajo taparía al jugador
		_prompt_panel.position.y = -float(_sprite.texture.get_height()) - 12.0 - panel_size.y
	elif kind == Kind.SLOT and tex != null: # más bajo: encima habla Bibb
		_prompt_panel.position.y = -float(tex.get_height()) + 2.0 - panel_size.y
	elif kind == Kind.STASH and tex != null:
		_prompt_panel.position.y = -34.0 - panel_size.y
	elif (kind == Kind.CODEX or kind == Kind.ROOM or kind == Kind.TABLE or is_game_table()) and tex != null:
		_prompt_panel.position.y = -float(tex.get_height()) - 4.0 - panel_size.y
		if kind == Kind.BLACKJACK: # por encima de la cabeza de Bibb
			_prompt_panel.position.y = -78.0 - panel_size.y
	queue_redraw()


func _setup_codex() -> void:
	_anims["idle"] = PixelArtFactory.get_animation_frames(_sprite_id, "idle")
	if _codex_body != null:
		return
	_codex_body = StaticBody2D.new()
	_codex_body.collision_layer = 1
	_codex_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	col.shape = shape
	col.position = Vector2(0.0, -3.0)
	_codex_body.add_child(col)
	add_child(_codex_body)
	(_collision.shape as CircleShape2D).radius = 15.0
	_collision.position = Vector2(0.0, -14.0)


func _setup_table() -> void:
	if _table_body != null:
		return
	_table_body = StaticBody2D.new()
	_table_body.collision_layer = 1
	_table_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(46.0, 14.0)
	col.shape = shape
	col.position = Vector2(0.0, -8.0)
	_table_body.add_child(col)
	add_child(_table_body)
	(_collision.shape as CircleShape2D).radius = 24.0
	_collision.position = Vector2(0.0, -16.0)


func _setup_slot() -> void:
	_anims["idle"] = PixelArtFactory.get_animation_frames(_sprite_id, "idle")
	(_collision.shape as CircleShape2D).radius = 17.0
	_collision.position = Vector2(0.0, -20.0)
	if has_node("SlotBody"):
		return
	var body := StaticBody2D.new()
	body.name = "SlotBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24.0, 9.0)
	col.shape = shape
	col.position = Vector2(-1.0, -3.0)
	body.add_child(col)
	add_child(body)


func _setup_stash() -> void:
	for anim: String in ["idle", "lid", "open"]:
		_anims[anim] = PixelArtFactory.get_animation_frames(_sprite_id, anim)
	(_collision.shape as CircleShape2D).radius = 20.0
	_collision.position = Vector2(0.0, -14.0)
	if has_node("StashBody"):
		return
	EventBus.stash_toggled.connect(_on_stash_toggled)
	var body := StaticBody2D.new()
	body.name = "StashBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(42.0, 12.0)
	col.shape = shape
	col.position = Vector2(0.0, -6.0)
	body.add_child(col)
	add_child(body)


func _on_stash_toggled(on: bool) -> void:
	if _lid_open and not on:
		SoundManager.play_sfx("ui_gate", 0.04, -15.0, 1.15)
	_lid_open = on


func _animate_stash(delta: float) -> void:
	_lid = move_toward(_lid, 1.0 if _lid_open else 0.0, delta * 4.5)
	_anim_time += delta
	var frames: Array = _anims["lid"]
	if _lid <= 0.0 or _lid >= 1.0:
		frames = _anims["open" if _lid_open else "idle"]
		_sprite.texture = frames[int(_anim_time * 5.0) % frames.size()]
	else:
		_sprite.texture = frames[roundi(smoothstep(0.0, 1.0, _lid) * float(frames.size() - 1))]
	queue_redraw()


func is_game_table() -> bool:
	return kind == Kind.BLACKJACK or kind == Kind.ROULETTE


func _setup_game_table() -> void:
	_anims["idle"] = PixelArtFactory.get_animation_frames(_sprite_id, "idle")
	var half: float = float(_sprite.texture.get_width()) * 0.5 - 6.0
	(_collision.shape as CircleShape2D).radius = 24.0
	_collision.position = Vector2(0.0, -20.0)
	if has_node("GameTableBody"):
		return
	var body := StaticBody2D.new()
	body.name = "GameTableBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(half * 2.0, 24.0)
	col.shape = shape
	col.position = Vector2(0.0, -14.0)
	body.add_child(col)
	add_child(body)
	if kind == Kind.BLACKJACK:
		_dealer = Sprite2D.new()
		_dealer.name = "Dealer"
		_dealer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_dealer.position = Vector2(-4.0, -52.0)
		_dealer.modulate.a = 0.0
		add_child(_dealer)
		move_child(_dealer, 0)
		_anims["dealer"] = PixelArtFactory.get_animation_frames("npc_merchant", "idle")


## Lo llama WorldRoot: quién ve a Bibb, el bazar o el salón. Solo cambia el dibujo de este jugador.
func set_present(on: bool, delta: float) -> void:
	_presence = move_toward(_presence, 1.0 if on else 0.0, delta * 5.0)
	if kind == Kind.BLACKJACK:
		if _dealer != null:
			_dealer.modulate.a = _presence
	else:
		modulate.a = _presence


func _net() -> Node:
	return net_ref if net_ref != null else Net


func _setup_room() -> void:
	_room_sig = ""
	_refresh_room_frames()
	var n: Node = _net()
	if n != null and n.has_signal("session_changed") and not n.is_connected("session_changed", _refresh_room_frames):
		n.connect("session_changed", _refresh_room_frames)
	if _room_body != null:
		return
	_room_body = StaticBody2D.new()
	_room_body.collision_layer = 1
	_room_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	col.shape = shape
	col.position = Vector2(0.0, -2.0)
	_room_body.add_child(col)
	add_child(_room_body)
	(_collision.shape as CircleShape2D).radius = 20.0
	_collision.position = Vector2(0.0, -10.0)


## Enciende tantos pedestales como jugadores haya en sala, con el color de cada plaza.
func _refresh_room_frames() -> void:
	if kind != Kind.ROOM:
		return
	var colors: Array[Color] = []
	var n: Node = _net()
	if n != null and bool(n.call("is_online")):
		var raw_members: Variant = n.call("members")
		if raw_members is Array:
			for m_var: Variant in raw_members as Array:
				if colors.size() >= 4:
					break
				if m_var is Dictionary:
					var pid: int = int((m_var as Dictionary).get("id", 0))
					var c_var: Variant = n.call("member_color", pid)
					colors.append(c_var as Color if c_var is Color else _accent_color())
	var sig: String = RoomArt.color_signature(colors)
	if sig == _room_sig and _anims.has("idle"):
		return
	_room_sig = sig
	_room_active = not colors.is_empty()
	_anims["idle"] = RoomArt.get_frames_for_colors(colors)
	if _sprite != null and not (_anims["idle"] as Array).is_empty():
		_sprite.texture = (_anims["idle"] as Array)[0] as Texture2D


## Permite a los tests o cambios de red forzar la comprobación de estado en un doble de Net.
func set_net(n: Node) -> void:
	var old: Node = _net()
	if old != null and old.has_signal("session_changed") and old.is_connected("session_changed", _refresh_room_frames):
		old.disconnect("session_changed", _refresh_room_frames)
	net_ref = n
	if kind == Kind.ROOM and is_node_ready():
		var cur: Node = _net()
		if cur != null and cur.has_signal("session_changed") and not cur.is_connected("session_changed", _refresh_room_frames):
			cur.connect("session_changed", _refresh_room_frames)
		_room_sig = ""
		_refresh_room_frames()


func _draw() -> void:
	var glow_col: Color = _accent_color()
	if is_npc():
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 14.0, Color(0.0, 0.0, 0.0, 0.38))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_draw_company()
		if kind == Kind.JUAN and not in_dialog:
			_draw_quest_marker()
		return
	if kind == Kind.TABLE:
		draw_set_transform(Vector2(0.0, -2.0), 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 27.0, Color(0.0, 0.0, 0.0, 0.34))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif is_game_table():
		var hw: float = float(_sprite.texture.get_width()) * 0.5 - 4.0
		draw_rect(Rect2(-hw, -6.0, hw * 2.0, 9.0), Color(0.0, 0.0, 0.0, 0.34))
	elif kind == Kind.STASH:
		draw_rect(Rect2(-23.0, -5.0, 47.0, 7.0), Color(0.0, 0.0, 0.0, 0.36))
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, 30.0, Color(glow_col, 0.05 + 0.02 * sin(_time * 1.8) + 0.13 * _lid))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif kind == Kind.SLOT:
		draw_rect(Rect2(-15.0, -3.0, 28.0, 5.0), Color(0.0, 0.0, 0.0, 0.34))
	elif not (kind == Kind.CHEST and opened):
		if kind == Kind.ROOM:
			var base_a: float = (0.20 + 0.12 * sin(_time * 3.2)) if _room_active else (0.08 + 0.04 * sin(_time * 1.8))
			draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.50))
			draw_circle(Vector2.ZERO, 24.0 if _room_active else 21.0, Color(glow_col.r, glow_col.g, glow_col.b, base_a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var pulse: float = 0.22 + 0.12 * sin(_time * 3.0)
			draw_set_transform(Vector2(0.0, 0.0), 0.0, Vector2(1.0, 0.55))
			draw_circle(Vector2.ZERO, 11.0, Color(glow_col.r, glow_col.g, glow_col.b, pulse))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _has_texture:
		draw_rect(Rect2(Vector2(-6.0, -14.0), Vector2(12.0, 14.0)), glow_col)


# Compañía: un glorp pequeño ronda a Bibb; motas esmeralda ascienden junto a Orvelia.
func _draw_company() -> void:
	if kind == Kind.MERCHANT:
		var cycle: float = fposmod(_time * 0.11, 1.0)
		var going: bool = cycle < 0.5
		var x: float = roundf(lerpf(-46.0, 40.0, smoothstep(0.0, 0.42, cycle) if going else 1.0 - smoothstep(0.5, 0.92, cycle)))
		var moving: bool = cycle < 0.42 or (cycle > 0.5 and cycle < 0.92)
		var hop: float = absf(sin(_time * 7.0)) if moving else 0.0
		var y: float = 9.0 - roundf(hop * 5.0)
		var wide: float = 8.0 if hop > 0.25 or not moving else 10.0
		draw_rect(Rect2(x - 4.0, 9.0, 8.0, 2.0), Color(0.0, 0.0, 0.0, 0.3))
		draw_rect(Rect2(x - wide * 0.5, y - 5.0, wide, 6.0), Color("#1d4a34"))
		draw_rect(Rect2(x - wide * 0.5 + 1.0, y - 6.0, wide - 2.0, 6.0), Color("#62e08a"))
		draw_rect(Rect2(x - wide * 0.5 + 2.0, y - 6.0, 2.0, 1.0), Color("#d8ffe2"))
		var eye: float = 1.0 if going else -2.0
		draw_rect(Rect2(x + eye - 1.0, y - 4.0, 1.0, 2.0), Color("#14121d"))
		draw_rect(Rect2(x + eye + 2.0, y - 4.0, 1.0, 2.0), Color("#14121d"))
	elif kind == Kind.TRAINER:
		for k: int in range(9):
			var t: float = fposmod(_time * (0.16 + 0.03 * float(k % 3)) + float(k) * 0.37, 1.0)
			var mote := Vector2(sin(float(k) * 2.4 + t * 3.0) * (12.0 + float(k % 4) * 4.0), 4.0 - t * 46.0)
			draw_rect(Rect2(mote.round(), Vector2.ONE * (2.0 if k % 4 == 0 else 1.0)), Color(0.31, 0.89, 0.60, 0.75 * sin(PI * t)))


## Marca flotante sobre Juan: «!» si hay encargo nuevo, «?» si está listo para entregar.
func _draw_quest_marker() -> void:
	if GameState.quests == null:
		return
	var mark: String = GameState.quests.juan_marker()
	if mark == "":
		return
	var tex_h: float = float(_sprite.texture.get_height()) if _sprite != null and _sprite.texture != null else 48.0
	var base_y: float = -tex_h - 6.0
	if _prompt_panel != null and _prompt_panel.visible:
		base_y = _prompt_panel.position.y - 10.0
	elif _name_label != null and _name_label.modulate.a > 0.15:
		base_y = _name_label.position.y - 9.0
	if _bark_panel != null and _bark_panel.visible and _bark_panel.modulate.a > 0.15:
		base_y = minf(base_y, _bark_panel.position.y - 10.0)
	var bob: float = roundf(sin(_time * 4.2) * 1.6)
	var cy: float = roundf(base_y + bob)
	var ready: bool = mark == "?"
	var fill: Color = Color("#7CFF9E") if ready else Color("#FFD94A")
	var hi: Color = Color("#E8FFF0") if ready else Color("#FFF9CC")
	var ink := Color("#14121d")
	# Placa pequeña con contorno oscuro y glifo pixelado nítido
	draw_rect(Rect2(-6.0, cy - 8.0, 12.0, 14.0), ink)
	draw_rect(Rect2(-5.0, cy - 7.0, 10.0, 12.0), Color("#1e1a28"))
	draw_rect(Rect2(-5.5, cy - 7.5, 11.0, 13.0), fill, false, 1.0)
	if not ready:
		# Signo «!»
		draw_rect(Rect2(-1.0, cy - 5.0, 2.0, 6.0), fill)
		draw_rect(Rect2(-1.0, cy - 5.0, 1.0, 2.0), hi)
		draw_rect(Rect2(-1.0, cy + 2.0, 2.0, 2.0), fill)
	else:
		# Signo «?» bien definido
		draw_rect(Rect2(-3.0, cy - 6.0, 6.0, 2.0), hi)
		draw_rect(Rect2(1.0, cy - 4.0, 2.0, 2.0), fill)
		draw_rect(Rect2(-1.0, cy - 2.0, 2.0, 2.0), fill)
		draw_rect(Rect2(-1.0, cy + 2.0, 2.0, 2.0), fill)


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
			return Color("#7FE0B0")
		Kind.CODEX:
			return Color("#8FB8FF")
		Kind.ROOM:
			return Color("#52F2C8")
		Kind.STASH:
			return Color("#3FD68A")
		Kind.COOK, Kind.TABLE:
			return NpcSpeechStrip.accent(NpcDialogue.COOK)
		Kind.SLOT, Kind.BLACKJACK, Kind.ROULETTE:
			return NpcSpeechStrip.accent(NpcDialogue.MERCHANT)
		Kind.JUAN:
			return NpcSpeechStrip.accent(NpcDialogue.JUAN)
		_:
			return Color("#42F5E6")


func _process(delta: float) -> void:
	_time += delta
	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var used: bool = kind == Kind.CHEST and opened
	if is_npc():
		_process_npc(delta, player_node)
	elif (kind == Kind.CODEX or kind == Kind.SLOT or is_game_table()) and _sprite != null:
		var frames: Array = _anims.get("idle", [])
		if not frames.is_empty():
			_anim_time += delta
			_sprite.texture = frames[int(_anim_time * (4.0 if is_game_table() else 6.0)) % frames.size()]
		if _dealer != null and _presence > 0.0:
			var stand: Array = _anims["dealer"]
			_dealer.texture = stand[int(_anim_time * 6.0) % stand.size()]
			_dealer.flip_h = player_node != null and player_node.global_position.x < global_position.x - 8.0
		_sprite.scale = Vector2.ONE
		queue_redraw()
	elif kind == Kind.ROOM and _sprite != null:
		_refresh_room_frames()
		var frames: Array = _anims.get("idle", [])
		if not frames.is_empty():
			_anim_time += delta
			var fps: float = 7.5 if _room_active else 4.5
			_sprite.texture = frames[int(_anim_time * fps) % frames.size()]
		_sprite.scale = Vector2.ONE
		queue_redraw()
	elif kind == Kind.STASH and _sprite != null:
		_animate_stash(delta)
	elif _sprite != null and kind != Kind.TABLE:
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
			and not in_dialog
			and not _lid_open
			and player_node != null
			and not (kind == Kind.TABLE and player_node is Player and (player_node as Player).is_seated())
			and _is_offered(player_node)
		)


## Solo enseña su rótulo el que respondería a [E]: el más cercano, con la regla de Player._try_interact.
func _is_offered(player_node: Node2D) -> bool:
	var mine: float = global_position.distance_to(player_node.global_position)
	if mine > PROMPT_DIST:
		return false
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		var other: WorldInteractable = n as WorldInteractable
		if other == null or other == self or (other.kind == Kind.CHEST and other.opened):
			continue
		if other.global_position.distance_to(player_node.global_position) < mine:
			return false
	return true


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
			var res: Variant = GameState.call("gamble_bizarre_item")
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
				EventBus.toast_message.emit("Necesitas %d Esquirlas o espacio" % MerchantStock.dispenser_price(), Color("#FF6B6B"))
			else:
				EventBus.toast_message.emit("¡Dispensador activado!", Color("#FFD94A"))
		Kind.MERCHANT, Kind.TRAINER, Kind.COOK, Kind.JUAN:
			GameState.discover_character(npc_id())
			EventBus.dialog_requested.emit(npc_id())
		Kind.CODEX:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.codex_requested.emit()
		Kind.ROOM:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.room_requested.emit()
		Kind.SLOT:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.slot_machine_requested.emit()
		Kind.BLACKJACK:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.blackjack_requested.emit()
		Kind.ROULETTE:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
			EventBus.roulette_requested.emit()
		Kind.STASH:
			SoundManager.play_sfx("coat_open", 0.05, -8.0, 0.82)
			EventBus.stash_requested.emit(self)
		Kind.TABLE:
			EventBus.meal_requested.emit()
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
