class_name QuestPanel
extends PanelContainer
## Panel de encargos de Juan: lista de encargos disponibles, detalle del objeto/jefe/zona/premio,
## elección de 1 entre 3 objetos cuando toca, aceptar/cambiar y entrega atómica.

signal closed()

const PANEL_SIZE: Vector2 = Vector2(520.0, 266.0)
const LEFT_W: float = 186.0
const SUB_BG: Color = Color(0.068, 0.060, 0.058, 0.94)
const READY_COL: Color = Color("#7CFF9E")

var tooltip_ref: ItemTooltip = null

var _progress_lbl: Label
var _list_box: VBoxContainer
var _list_buttons: Array[Button] = []
var _quests: Array[Dictionary] = []
var _selected_idx: int = 0
var _chosen_reward: int = 0

var _title_lbl: Label
var _status_lbl: Label
var _prompt_lbl: Label
var _item_icon: TextureRect
var _item_name_lbl: Label
var _item_state_lbl: Label
var _boss_lbl: Label
var _reward_lbl: Label
var _choice_box: HBoxContainer
var _choice_cards: Array[PanelContainer] = []
var _choice_items: Array[ItemInstance] = []
var _empty_lbl: Label
var _detail_body: VBoxContainer
var _action_btn: Button
var _abandon_btn: Button
var _speech: NpcSpeechStrip


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	var accent: Color = NpcSpeechStrip.accent(NpcDialogue.JUAN)
	FolkPanelKit.frame(self, accent, 9, 7)
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, accent)
	_build()
	EventBus.quests_changed.connect(_refresh_if_visible)
	EventBus.inventory_changed.connect(_refresh_if_visible)


func _exit_tree() -> void:
	if EventBus.quests_changed.is_connected(_refresh_if_visible):
		EventBus.quests_changed.disconnect(_refresh_if_visible)
	if EventBus.inventory_changed.is_connected(_refresh_if_visible):
		EventBus.inventory_changed.disconnect(_refresh_if_visible)


func open_panel() -> void:
	visible = true
	size = PANEL_SIZE
	_chosen_reward = 0
	refresh()
	if GameState.quests.is_ready_to_turn_in():
		_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, "ready"))
	else:
		_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, "open"))


func close_panel() -> void:
	if not visible:
		return
	visible = false
	_speech.hush()
	_hide_tooltip()
	closed.emit()


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func _hide_tooltip() -> void:
	if tooltip_ref != null:
		tooltip_ref.hide_tooltip()


func _lbl(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _build() -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	# Cabecera
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)
	header.add_child(UiTheme.make_title("Encargos de Juan", 12))
	_progress_lbl = _lbl("", 8, NpcSpeechStrip.accent(NpcDialogue.JUAN))
	_progress_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_progress_lbl)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(close_btn)
	root.add_child(FolkPanelKit.rule(NpcSpeechStrip.accent(NpcDialogue.JUAN)))

	# Cuerpo: lista izquierda | detalle derecha
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	root.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(LEFT_W, 0.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	FolkPanelKit.style_scroll(scroll)
	body.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_list_box)

	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.32), true))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)

	_empty_lbl = _lbl("Ahora mismo no tengo ningún recado nuevo. Explora más zonas o vence a algún jefe y vuelve.", 8, UiTheme.TEXT_MUTED)
	_empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_lbl.visible = false
	right.add_child(_empty_lbl)

	_detail_body = VBoxContainer.new()
	_detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_constant_override("separation", 4)
	right.add_child(_detail_body)

	var top_line := HBoxContainer.new()
	top_line.add_theme_constant_override("separation", 4)
	_detail_body.add_child(top_line)
	_title_lbl = _lbl("", 10, UiTheme.BRASS_BRIGHT)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	top_line.add_child(_title_lbl)
	_status_lbl = _lbl("", 8, READY_COL)
	top_line.add_child(_status_lbl)

	_prompt_lbl = _lbl("", 8, UiTheme.TEXT_PARCHMENT)
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_lbl.add_theme_constant_override("line_spacing", 0)
	_detail_body.add_child(_prompt_lbl)

	# Tarjeta de objeto + jefe + zona
	var target_card := PanelContainer.new()
	target_card.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, SUB_BG, 6, 4))
	_detail_body.add_child(target_card)
	var target_row := HBoxContainer.new()
	target_row.add_theme_constant_override("separation", 6)
	target_card.add_child(target_row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(24.0, 24.0)
	icon_frame.add_theme_stylebox_override("panel", UiTheme.make_slot_style(UiTheme.BRASS_BORDER, Color("#0d0c14")))
	target_row.add_child(icon_frame)
	_item_icon = TextureRect.new()
	_item_icon.custom_minimum_size = Vector2(20.0, 20.0)
	_item_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(_item_icon)

	var target_info := VBoxContainer.new()
	target_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_info.add_theme_constant_override("separation", 1)
	target_row.add_child(target_info)
	var item_top := HBoxContainer.new()
	target_info.add_child(item_top)
	_item_name_lbl = _lbl("", 9, UiTheme.TEXT_PARCHMENT)
	_item_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_name_lbl.clip_text = true
	item_top.add_child(_item_name_lbl)
	_item_state_lbl = _lbl("", 8, UiTheme.TEXT_MUTED)
	item_top.add_child(_item_state_lbl)
	_boss_lbl = _lbl("", 8, UiTheme.TEXT_MUTED)
	_boss_lbl.clip_text = true
	target_info.add_child(_boss_lbl)

	# Premios y selector de 1 entre 3 objetos
	_reward_lbl = _lbl("", 8, UiTheme.AETHER_GOLD)
	_reward_lbl.clip_text = true
	_detail_body.add_child(_reward_lbl)

	_choice_box = HBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 4)
	_detail_body.add_child(_choice_box)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_child(spacer)

	# Botones de acción
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	_detail_body.add_child(actions)
	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(150.0, 23.0)
	_action_btn.add_theme_font_size_override("font_size", 9)
	_action_btn.pressed.connect(_on_action_pressed)
	actions.add_child(_action_btn)

	_abandon_btn = Button.new()
	_abandon_btn.text = "Dejar encargo"
	_abandon_btn.custom_minimum_size = Vector2(92.0, 19.0)
	_abandon_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_abandon_btn.add_theme_font_size_override("font_size", 8)
	UiTheme.style_button(_abandon_btn, Color("#B04654"), false, 4, 1)
	_abandon_btn.pressed.connect(_on_abandon_pressed)
	actions.add_child(_abandon_btn)

	_speech = NpcSpeechStrip.new(NpcDialogue.JUAN)
	root.add_child(_speech)


func refresh() -> void:
	_hide_tooltip()
	var ql: QuestLog = GameState.quests
	if ql.is_main_chain_complete():
		_progress_lbl.text = "Repetibles · %d cumplidos" % ql.total_completed_count()
	else:
		_progress_lbl.text = "%d / %d encargos" % [ql.main_completed_count(), QuestCatalog.MAIN_QUESTS.size()]

	var avail: Array[Dictionary] = ql.available_quests()
	# Ponemos el encargo activo primero en la lista si existe.
	_quests.clear()
	var active_q: Dictionary = ql.get_active_quest()
	if not active_q.is_empty():
		_quests.append(active_q)
	for q: Dictionary in avail:
		if str(q["id"]) != ql.active_id:
			_quests.append(q)

	_selected_idx = clampi(_selected_idx, 0, maxi(0, _quests.size() - 1))
	_rebuild_list()
	_render_detail()


func _rebuild_list() -> void:
	for c: Node in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_list_buttons.clear()

	var ql: QuestLog = GameState.quests
	var accent: Color = NpcSpeechStrip.accent(NpcDialogue.JUAN)
	for i: int in range(_quests.size()):
		var q: Dictionary = _quests[i]
		var qid: String = str(q["id"])
		var is_active: bool = qid == ql.active_id
		var ready: bool = is_active and ql.has_item(str(q["item_id"]))
		var tag: String = "[?] " if ready else ("[*] " if is_active else "")
		var btn := Button.new()
		btn.text = tag + str(q["title"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.custom_minimum_size = Vector2(0.0, 22.0)
		btn.add_theme_font_size_override("font_size", 8)
		var col: Color = READY_COL if ready else (accent if is_active else UiTheme.BRASS_BORDER)
		FolkPanelKit.skin_row(btn, i == _selected_idx, col, 7, 2)
		if ready or is_active:
			btn.add_theme_color_override("font_color", col)
		btn.pressed.connect(select_quest.bind(i))
		_list_box.add_child(btn)
		_list_buttons.append(btn)


func select_quest(idx: int) -> void:
	if idx < 0 or idx >= _quests.size():
		return
	_selected_idx = idx
	_chosen_reward = 0
	_rebuild_list()
	_render_detail()


func _render_detail() -> void:
	var has_any: bool = not _quests.is_empty()
	_empty_lbl.visible = not has_any
	_detail_body.visible = has_any
	if not has_any:
		return

	var ql: QuestLog = GameState.quests
	var q: Dictionary = _quests[_selected_idx]
	var qid: String = str(q["id"])
	var is_active: bool = qid == ql.active_id
	var item_id: String = str(q["item_id"])
	var has_it: bool = ql.has_item(item_id)
	var ready: bool = is_active and has_it

	_title_lbl.text = str(q["title"])
	if ready:
		_status_lbl.text = "¡Listo!"
		_status_lbl.add_theme_color_override("font_color", READY_COL)
	elif is_active:
		_status_lbl.text = "En curso"
		_status_lbl.add_theme_color_override("font_color", NpcSpeechStrip.accent(NpcDialogue.JUAN))
	else:
		_status_lbl.text = "Repetible" if bool(q.get("repeatable", false)) else "Disponible"
		_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)

	_prompt_lbl.text = str(q.get("prompt", ""))

	var item_data: ItemData = ItemDatabase.get_item_data(item_id)
	_item_icon.texture = PixelArtFactory.get_item_icon(item_data.icon_id if item_data != null else "default")
	_item_name_lbl.text = item_data.display_name if item_data != null else item_id
	_item_state_lbl.text = "En inventario (1/1)" if has_it else "Pendiente (0/1)"
	_item_state_lbl.add_theme_color_override("font_color", READY_COL if has_it else UiTheme.TEXT_MUTED)

	var boss_name: String = QuestCatalog.boss_name_for(str(q["boss_type"]))
	var zone_name: String = QuestCatalog.zone_name_for(str(q["zone_id"]))
	_boss_lbl.text = "Jefe: %s · %s" % [boss_name, zone_name]
	_boss_lbl.add_theme_color_override("font_color", QuestCatalog.zone_accent_for(str(q["zone_id"])))

	var reward_parts: Array[String] = [
		"+%d Esquirlas" % int(q["shards"]),
		"+%d XP" % ql.xp_reward_for(q),
	]
	if int(q.get("skill_point", 0)) > 0 and not bool(q.get("repeatable", false)):
		reward_parts.append("+%d Punto de habilidad" % int(q["skill_point"]))
	if bool(q.get("reward_choice", false)):
		reward_parts.append("Elige %s:" % QuestCatalog.reward_text(q, GameState.level))
	_reward_lbl.text = "Premio: " + " · ".join(PackedStringArray(reward_parts))

	_rebuild_reward_choices(q)

	_abandon_btn.visible = is_active and not ready
	if ready:
		_action_btn.text = "Entregar encargo"
		_action_btn.disabled = false
		FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, READY_COL, 6, 2)
	elif is_active:
		_action_btn.text = "Falta el objeto"
		_action_btn.disabled = true
		FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.NORMAL, UiTheme.IRON_MID, 6, 2)
	else:
		_action_btn.text = "Cambiar encargo" if ql.has_active() else "Aceptar encargo"
		_action_btn.disabled = false
		FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, NpcSpeechStrip.accent(NpcDialogue.JUAN), 6, 2)


func _rebuild_reward_choices(q: Dictionary) -> void:
	for c: Node in _choice_box.get_children():
		_choice_box.remove_child(c)
		c.queue_free()
	_choice_cards.clear()
	_choice_items.clear()

	if not bool(q.get("reward_choice", false)):
		_choice_box.visible = false
		return

	_choice_box.visible = true
	_choice_items = GameState.quests.get_reward_choices(q)
	_chosen_reward = clampi(_chosen_reward, 0, maxi(0, _choice_items.size() - 1))
	for i: int in range(_choice_items.size()):
		var it: ItemInstance = _choice_items[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0.0, 34.0)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var selected: bool = i == _chosen_reward
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var cstyle: StyleBox = FolkPanelKit.row_box(
			UiTheme.AETHER_GOLD if selected else GameEnums.rarity_color(it.rarity).darkened(0.25),
			Color(0.22, 0.17, 0.08) if selected else SUB_BG, selected, 5, 3)
		card.add_theme_stylebox_override("panel", cstyle)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 3)
		card.add_child(row)
		var ico := TextureRect.new()
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.custom_minimum_size = Vector2(18.0, 18.0)
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = PixelArtFactory.get_instance_icon(it)
		row.add_child(ico)
		var nm := _lbl(it.display_name, 7, GameEnums.rarity_color(it.rarity))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.max_lines_visible = 3
		nm.add_theme_constant_override("line_spacing", -1)
		row.add_child(nm)

		card.gui_input.connect(_on_choice_input.bind(i))
		card.mouse_entered.connect(_on_choice_hover.bind(i, card))
		card.mouse_exited.connect(_hide_tooltip)
		_choice_box.add_child(card)
		_choice_cards.append(card)


func _on_choice_input(event: InputEvent, idx: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_chosen_reward = idx
		SoundManager.play_sfx("ui_click", 0.05, -10.0)
		if not _quests.is_empty():
			_rebuild_reward_choices(_quests[_selected_idx])


func _on_choice_hover(idx: int, card: Control) -> void:
	if tooltip_ref == null or idx < 0 or idx >= _choice_items.size():
		return
	tooltip_ref.show_item(_choice_items[idx], card.global_position + Vector2(8.0, -10.0))


func _on_action_pressed() -> void:
	if _quests.is_empty():
		return
	var ql: QuestLog = GameState.quests
	var q: Dictionary = _quests[_selected_idx]
	var qid: String = str(q["id"])
	if qid == ql.active_id:
		var res: Dictionary = ql.turn_in(_chosen_reward)
		if bool(res.get("ok", false)):
			_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, "turn_in"))
			_selected_idx = 0
			_chosen_reward = 0
			refresh()
		else:
			SoundManager.play_sfx("shop_deny", 0.04, -8.0)
			if bool(res.get("full", false)):
				_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, "full"))
			else:
				_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, "busy"))
			EventBus.toast_message.emit(str(res.get("reason", "No se pudo entregar")), Color("#FF8A94"))
	else:
		var res: Dictionary = ql.accept(qid)
		if bool(res.get("ok", false)):
			SoundManager.play_sfx("ui_click", 0.05, -7.0)
			var moment: String = "swap" if bool(res.get("switched", false)) else "accept"
			_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, moment))
			_selected_idx = 0
			_chosen_reward = 0
			refresh()


func _on_abandon_pressed() -> void:
	if GameState.quests.abandon():
		SoundManager.play_sfx("ui_click", 0.05, -9.0)
		_speech.say(NpcDialogue.pick(NpcDialogue.JUAN, "open"))
		refresh()
