class_name QuestJournalPanel
extends PanelContainer
## Diario de encargos [L]: muestra el encargo activo y los ya cumplidos desde cualquier zona.

signal closed()

const PANEL_SIZE: Vector2 = Vector2(456.0, 248.0)
const JOURNAL_BG: Color = Color(0.052, 0.048, 0.062, 0.97)
const SUB_BG: Color = Color(0.066, 0.062, 0.082, 0.94)
const READY_COL: Color = Color("#7CFF9E")

var _count_lbl: Label
var _active_card: PanelContainer
var _active_icon: TextureRect
var _active_title: Label
var _active_state: Label
var _active_meta: Label
var _active_reward: Label
var _active_empty: Label
var _active_row: HBoxContainer
var _history_box: VBoxContainer


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	clip_contents = true
	var accent: Color = NpcSpeechStrip.accent(NpcDialogue.JUAN)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, JOURNAL_BG, 8, 6))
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
	refresh()


func close_panel() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _refresh_if_visible() -> void:
	if visible:
		refresh()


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
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)
	header.add_child(UiTheme.make_title("Diario de encargos", 12))
	_count_lbl = _lbl("", 8, NpcSpeechStrip.accent(NpcDialogue.JUAN))
	_count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_count_lbl)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(close_btn)
	root.add_child(UiTheme.make_divider())

	root.add_child(_lbl("Encargo activo", 9, NpcSpeechStrip.accent(NpcDialogue.JUAN)))

	_active_card = PanelContainer.new()
	_active_card.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, SUB_BG, 6, 5))
	root.add_child(_active_card)

	var card_stack := VBoxContainer.new()
	card_stack.add_theme_constant_override("separation", 2)
	_active_card.add_child(card_stack)

	_active_empty = _lbl("Ningún encargo en marcha. Habla con Juan junto a la plaza del Bastión.", 8, UiTheme.TEXT_MUTED)
	_active_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_stack.add_child(_active_empty)

	_active_row = HBoxContainer.new()
	_active_row.add_theme_constant_override("separation", 7)
	card_stack.add_child(_active_row)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(26.0, 26.0)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", UiTheme.make_slot_style(UiTheme.BRASS_BORDER, Color("#0d0c14")))
	_active_row.add_child(frame)
	_active_icon = TextureRect.new()
	_active_icon.custom_minimum_size = Vector2(22.0, 22.0)
	_active_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_active_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_active_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_active_icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	_active_row.add_child(info)

	var line1 := HBoxContainer.new()
	info.add_child(line1)
	_active_title = _lbl("", 9, UiTheme.BRASS_BRIGHT)
	_active_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_title.clip_text = true
	line1.add_child(_active_title)
	_active_state = _lbl("", 8, READY_COL)
	line1.add_child(_active_state)

	_active_meta = _lbl("", 8, UiTheme.TEXT_PARCHMENT)
	_active_meta.clip_text = true
	info.add_child(_active_meta)
	_active_reward = _lbl("", 8, UiTheme.AETHER_GOLD)
	_active_reward.clip_text = true
	info.add_child(_active_reward)

	root.add_child(_lbl("Encargos cumplidos", 9, UiTheme.BRASS_BRIGHT))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_history_box = VBoxContainer.new()
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_history_box)


func refresh() -> void:
	var ql: QuestLog = GameState.quests
	if ql.is_main_chain_complete():
		_count_lbl.text = "Cadena completa · %d cumplidos" % ql.total_completed_count()
	else:
		_count_lbl.text = "Cadena: %d / %d" % [ql.main_completed_count(), QuestCatalog.MAIN_QUESTS.size()]

	var q: Dictionary = ql.get_active_quest()
	var has_act: bool = not q.is_empty()
	_active_empty.visible = not has_act
	_active_row.visible = has_act
	if has_act:
		var item_id: String = str(q["item_id"])
		var data: ItemData = ItemDatabase.get_item_data(item_id)
		var ready: bool = ql.has_item(item_id)
		_active_icon.texture = PixelArtFactory.get_item_icon(data.icon_id if data != null else "default")
		_active_title.text = str(q["title"])
		_active_state.text = "¡Listo! Vuelve con Juan" if ready else "Pendiente (0/1)"
		_active_state.add_theme_color_override("font_color", READY_COL if ready else NpcSpeechStrip.accent(NpcDialogue.JUAN))
		var bname: String = QuestCatalog.boss_name_for(str(q["boss_type"]))
		var zname: String = QuestCatalog.zone_name_for(str(q["zone_id"]))
		_active_meta.text = "%s · %s (%s)" % [data.display_name if data != null else item_id, bname, zname]
		var rtxt: String = "+%d Esq. · +%d XP" % [int(q["shards"]), ql.xp_reward_for(q)]
		if bool(q.get("reward_choice", false)):
			rtxt += " · Eliges %s" % QuestCatalog.reward_text(q, GameState.level)
		if int(q.get("skill_point", 0)) > 0 and not bool(q.get("repeatable", false)):
			rtxt += " · +%d Hab." % int(q["skill_point"])
		_active_reward.text = "Premio: " + rtxt

	for c: Node in _history_box.get_children():
		_history_box.remove_child(c)
		c.queue_free()

	if ql.history.is_empty():
		_history_box.add_child(_lbl("Todavía no has cumplido ningún encargo.", 8, UiTheme.TEXT_MUTED))
		return

	for entry: Dictionary in ql.history:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(14.0, 14.0)
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var edata: ItemData = ItemDatabase.get_item_data(str(entry.get("item_id", "")))
		ico.texture = PixelArtFactory.get_item_icon(edata.icon_id if edata != null else "default")
		row.add_child(ico)

		var t := _lbl("✓ " + str(entry.get("title", "")), 8, UiTheme.TEXT_PARCHMENT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		row.add_child(t)

		var b := _lbl(QuestCatalog.boss_name_for(str(entry.get("boss_type", ""))), 7, UiTheme.TEXT_MUTED)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_history_box.add_child(row)
