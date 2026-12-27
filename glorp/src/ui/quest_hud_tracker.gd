class_name QuestHudTracker
extends PanelContainer
## Línea discreta en el HUD con el encargo activo y su estado. No intercepta clics ni tapa paneles.
## También avisa con un toast cuando el jugador recoge el objeto del encargo activo.

const WIDTH: float = 166.0
const READY_COL: Color = Color("#7CFF9E")

var _icon: TextureRect
var _title: Label
var _state: Label
var _tracked_id: String = ""
var _had_item: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 20.0)
	size = Vector2(WIDTH, 20.0)
	add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(NpcSpeechStrip.accent(NpcDialogue.JUAN), Color(0.044, 0.046, 0.072, 0.86), 5, 2)
	)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	add_child(row)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.custom_minimum_size = Vector2(14.0, 14.0)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_icon)

	_title = Label.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title.clip_text = true
	_title.add_theme_font_size_override("font_size", 7)
	_title.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	row.add_child(_title)

	_state = Label.new()
	_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_state.add_theme_font_size_override("font_size", 7)
	row.add_child(_state)

	EventBus.quests_changed.connect(_on_quests_changed)
	EventBus.inventory_changed.connect(_on_inventory_changed)
	sync_baseline()
	refresh()


func _exit_tree() -> void:
	if EventBus.quests_changed.is_connected(_on_quests_changed):
		EventBus.quests_changed.disconnect(_on_quests_changed)
	if EventBus.inventory_changed.is_connected(_on_inventory_changed):
		EventBus.inventory_changed.disconnect(_on_inventory_changed)


func sync_baseline() -> void:
	if GameState.quests == null:
		_tracked_id = ""
		_had_item = false
		return
	_tracked_id = GameState.quests.active_id
	_had_item = GameState.quests.has_active_item()


func _on_quests_changed() -> void:
	sync_baseline()
	refresh()


func _on_inventory_changed() -> void:
	if GameState.quests == null:
		return
	var cur_id: String = GameState.quests.active_id
	var now_has: bool = GameState.quests.has_active_item()
	if cur_id != "" and cur_id == _tracked_id and not _had_item and now_has:
		var q: Dictionary = GameState.quests.get_active_quest()
		var data: ItemData = ItemDatabase.get_item_data(str(q.get("item_id", "")))
		var iname: String = data.display_name if data != null else str(q.get("title", "encargo"))
		EventBus.toast_message.emit("¡%s! Llévaselo a Juan" % iname, READY_COL)
		SoundManager.play_sfx("loot_rare", 0.04, -9.0)
	_tracked_id = cur_id
	_had_item = now_has
	refresh()


func refresh() -> void:
	if GameState.quests == null or not GameState.quests.has_active():
		_title.text = ""
		_state.text = ""
		return
	var q: Dictionary = GameState.quests.get_active_quest()
	var item_id: String = str(q.get("item_id", ""))
	var data: ItemData = ItemDatabase.get_item_data(item_id)
	var ready: bool = GameState.quests.has_item(item_id)
	_icon.texture = PixelArtFactory.get_item_icon(data.icon_id if data != null else "default")
	_title.text = data.display_name if data != null else str(q.get("title", ""))
	_state.text = "¡Listo! [L]" if ready else "0/1 [L]"
	_state.add_theme_color_override("font_color", READY_COL if ready else NpcSpeechStrip.accent(NpcDialogue.JUAN))
	reset_size()
	size.x = WIDTH


## Coloca la línea bajo los botones de arriba a la derecha (o bajo el minimapa) y la oculta con paneles.
func update_layout(modal_open: bool, minimap: MinimapOverlay) -> void:
	var has_active: bool = GameState.quests != null and GameState.quests.has_active()
	var map_large: bool = minimap != null and minimap.visible and minimap.is_large()
	visible = has_active and not modal_open and not map_large
	if not visible:
		return
	var y: float = 152.0 if (minimap != null and minimap.visible) else 40.0
	position = Vector2(634.0 - WIDTH, y)
