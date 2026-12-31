class_name HUD
extends CanvasLayer

const BELT_COUNT: int = 4
const MAX_TOASTS: int = 3
## Casillas, con los mismos índices que las esperas de Player: arma 1, Impulso, seis habilidades, las seis de la
## barra extra y, la última, el arma 2 (solo se ve si la hay).
const DASH: int = 1
const FIRST_SKILL: int = Player.FIRST_SKILL
const FIRST_EXTRA: int = FIRST_SKILL + SkillTreeState.MAIN_SLOT_COUNT
const ARM_2: int = Player.OFF_WAIT_SLOT
const SLOT_TOTAL: int = ARM_2 + 1
## Bandeja de la barra extra, apoyada en la consola a la derecha del ojo.
const EXTRA_POS: Vector2 = Vector2(329.0, 288.0)
const SLOTS_X: float = 181.0
const BELT_SIZE: float = 20.0
const CONSOLE_POS: Vector2 = Vector2(75.0, 302.0)
const PANEL_TOP: float = 30.0
const PANEL_BOTTOM: float = 303.0

var inventory_panel: InventoryPanel
var character_panel: CharacterPanel
var skill_tree_panel: SkillTreePanel
var minimap_overlay: MinimapOverlay
var party_strip: PartyStrip
var waypoint_modal: WaypointModal
var shop_panel: ShopPanel
var trainer_panel: TrainerPanel
var slot_machine_panel: SlotMachinePanel
var blackjack_panel: BlackjackPanel
var roulette_panel: RoulettePanel
var dialog_box: DialogBox
var codex_panel: CodexPanel
var room_panel: RoomPanel
var meal_panel: MealPanel
var quest_panel: QuestPanel
var quest_journal_panel: QuestJournalPanel
var quest_tracker: QuestHudTracker
var trade_panel: TradePanel
var stash_panel: StashPanel
var trade_notice: TradePanel.Notice
var chat_box: ChatBox
var ally_arrows: AllyArrows
var meal_scene: MealScene
var _dish: Dictionary = {}
var settings_panel: SettingsPanel
var item_tooltip: ItemTooltip
var origin_story_panel: OriginStoryPanel

var _root: Control
var _zone_banner: Control
var _zone_label: Label
var _zone_sub_label: Label
var _banner_tween: Tween
var _level_label: Label
var _shards_label: Label
var _stats_badge: Control
var _top_row: Control
var _tree_badge: Control
var _buff_strip: _BuffStrip

# Boss bar
var _boss_container: Control
var _boss_name_label: Label
var _boss_bar: _LiquidTube
var _boss_hide_token: int = 0

# Vitals
var _hp_orb: _VitalOrb
var _hp_label: Label
var _shield_label: Label
var _mana_orb: _VitalOrb
var _mana_label: Label
var _xp_bar: _LiquidTube

# Belt & Skill Slots
var _belt_panels: Array[Panel] = []
var _belt_icons: Array[TextureRect] = []
var _belt_counts: Array[Label] = []

var _skill_panels: Array[Panel] = []
var _skill_icons: Array[TextureRect] = []
var _skill_key_labels: Array[Label] = []
var _skill_mana_labels: Array[Label] = []
var _skill_cd_overlays: Array[ColorRect] = []
var _skill_cd_labels: Array[Label] = []
var _skill_cd_remaining: Array[float] = Player.filled(SLOT_TOTAL, 0.0)
var _skill_cd_duration: Array[float] = Player.filled(SLOT_TOTAL, 1.0)
var _extra_bar: Control

# Skill hover card
var _skill_tip_panel: PanelContainer
var _skill_tip_title: Label
var _skill_tip_body: Label

# Buff & XP hover card (sin robar clics)
var _buff_tooltip: BuffTooltip
var _using_gamepad: bool = false
var _has_mouse_pos: bool = false
var _mouse_pos: Vector2 = Vector2(-1000.0, -1000.0)
var _last_os_mouse: Vector2 = Vector2(-1000.0, -1000.0)

# Toasts
var _toast_box: VBoxContainer
var _active_toasts: Array[Dictionary] = []

# Pause menu
var _pause_backdrop: ColorRect
var _pause_panel: PanelContainer

var _cached_hp: float = 100.0
var _cached_max_hp: float = 100.0
var _cached_mana: float = 50.0
var _cached_max_mana: float = 50.0
var _cached_shield: float = 0.0
var _cached_level: int = 1
var _cached_shards: int = 0


# Líquido pixelado dentro del bisel que dibuja la consola.
class _VitalOrb:
	extends Control

	const R: int = 21
	var fill_ratio: float = 1.0
	var shield_ratio: float = 0.0
	var ramp: Array[Color] = []
	var phase: float = 0.0
	var _shown: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(44.0, 44.0)

	func _process(delta: float) -> void:
		phase += delta
		_shown = lerpf(_shown, clampf(fill_ratio, 0.0, 1.0), clampf(delta * 9.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(22.0, 22.0)
		var top: float = float(R) - _shown * float(R) * 2.0
		for x: int in range(-R, R):
			var fx: float = float(x) + 0.5
			var hh: float = floorf(sqrt(float(R * R) - fx * fx))
			var amp: float = 1.4 if _shown > 0.02 and _shown < 0.99 else 0.0
			var y0: float = roundf(top + sin(phase * 2.4 + float(x) * 0.28) * amp + sin(phase * 1.5 - float(x) * 0.17) * amp * 0.6)
			y0 = clampf(y0, -hh, hh)
			if y0 >= hh:
				continue
			var span: float = hh - y0
			draw_rect(Rect2(c.x + float(x), c.y + y0, 1.0, span), ramp[1])
			var deep: float = clampf(hh - maxf(y0, hh * 0.35), 0.0, span)
			draw_rect(Rect2(c.x + float(x), c.y + hh - deep, 1.0, deep), ramp[0])
			draw_rect(Rect2(c.x + float(x), c.y + y0, 1.0, minf(span, 2.0)), ramp[2])
		# Burbujas
		for i: int in range(5):
			var t: float = fposmod(phase * (0.16 + 0.04 * float(i)) + float(i) * 0.29, 1.0)
			var by: float = lerpf(float(R) - 3.0, top + 3.0, t)
			var bx: float = -11.0 + float(i) * 5.5 + sin(phase * 2.0 + float(i)) * 1.5
			if by > top + 2.0 and bx * bx + by * by < float((R - 3) * (R - 3)):
				draw_rect(Rect2((c + Vector2(bx, by)).round(), Vector2.ONE * (1.0 + float(i % 2))), ramp[2])
		# Reflejo del vidrio
		for p: Vector4 in [Vector4(-13, -12, 2, 5), Vector4(-11, -15, 3, 3), Vector4(-8, -17, 4, 2)]:
			draw_rect(Rect2(c.x + p.x, c.y + p.y, p.z, p.w), Color(1.0, 1.0, 1.0, 0.30))
		if shield_ratio > 0.005:
			var a: float = TAU * clampf(shield_ratio, 0.0, 1.0)
			draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + a, 40, Color(0.12, 0.09, 0.02, 0.9), 4.0)
			draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + a, 40, UiTheme.AETHER_GOLD, 2.0)


# Tubo de líquido luminoso (experiencia y vida de jefe).
class _LiquidTube:
	extends Control

	var ratio: float = 0.0
	var dark: Color = Color("#0f5e68")
	var mid: Color = Color("#1fa8a6")
	var hi: Color = Color("#42f5e6")
	var ghost: Color = Color(0, 0, 0, 0)
	var _shown: float = 0.0
	var _trail: float = 0.0
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func snap() -> void:
		_shown = ratio
		_trail = ratio

	func _process(delta: float) -> void:
		_t += delta
		_shown = lerpf(_shown, ratio, clampf(delta * 14.0, 0.0, 1.0))
		_trail = maxf(_shown, _trail - delta * 0.22)
		queue_redraw()

	func _draw() -> void:
		var tw: float = roundf(size.x * clampf(_trail, 0.0, 1.0))
		if ghost.a > 0.0 and tw > 0.0:
			draw_rect(Rect2(0.0, 0.0, tw, size.y), ghost)
		var w: float = roundf(size.x * clampf(_shown, 0.0, 1.0))
		if w <= 0.0:
			return
		draw_rect(Rect2(0.0, 0.0, w, size.y), mid)
		draw_rect(Rect2(0.0, size.y - maxf(1.0, floorf(size.y * 0.35)), w, maxf(1.0, floorf(size.y * 0.35))), dark)
		draw_rect(Rect2(0.0, 0.0, w, 1.0), hi)
		var gx: float = fposmod(_t * 60.0, size.x + 160.0)
		if gx < w:
			draw_rect(Rect2(roundf(gx), 0.0, minf(8.0, w - gx), size.y), Color(1.0, 1.0, 1.0, 0.22))
		draw_rect(Rect2(w - 1.0, 0.0, 1.0, size.y), Color(1.0, 1.0, 1.0, 0.75))


# Espera compartida de las pociones sobre una casilla del cinturón: cortina que baja y segundos.
class _SipVeil:
	extends Control

	var slot: int = 0
	var label: Label = null

	func _process(_delta: float) -> void:
		var item: ItemInstance = GameState.inventory.get_item(slot) if GameState.buffs.drink_wait > 0.0 else null
		visible = item != null and item.base_data != null and item.base_data.shares_wait()
		if visible:
			label.text = str(ceili(GameState.buffs.drink_wait))
			queue_redraw()

	func _draw() -> void:
		var h: float = roundf(size.y * clampf(GameState.buffs.drink_wait / ItemData.DRINK_WAIT, 0.0, 1.0))
		draw_rect(Rect2(0.0, size.y - h, size.x, h), Color(0.02, 0.02, 0.04, 0.78))


# Mejoras temporales: icono y cuenta atrás bajo el medallón de nivel.
class _BuffStrip:
	extends Control

	const CELL := Vector2(22.0, 31.0)
	const GAP: float = 2.0
	const MAX_SHOWN: int = 6
	const OVERFLOW_SIZE := Vector2(18.0, 22.0)
	const HIT_OVERFLOW: int = -2
	var entries: Array = []
	var hovered_index: int = -1
	var _wait: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func sync(force_redraw: bool = false) -> void:
		var now: Array = GameState.buffs.call("get_active") if GameState.buffs != null and GameState.buffs.has_method("get_active") else []
		var changed: bool = now.size() != entries.size()
		if not changed:
			for i: int in range(now.size()):
				var a: Dictionary = now[i] as Dictionary
				var b: Dictionary = entries[i] as Dictionary
				if a.get("id", "") != b.get("id", "") or a.get("name", "") != b.get("name", "") or ceili(float(a.get("remaining", 0.0))) != ceili(float(b.get("remaining", 0.0))):
					changed = true
					break
		entries = now
		if changed or (force_redraw and not entries.is_empty()):
			queue_redraw()

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.2
		sync(true)

	func visible_width() -> float:
		if entries.is_empty():
			return 0.0
		var shown: int = mini(entries.size(), MAX_SHOWN)
		var w: float = float(shown) * (CELL.x + GAP) - GAP
		if entries.size() > MAX_SHOWN:
			w += GAP + OVERFLOW_SIZE.x
		return w

	func cell_rect(idx: int) -> Rect2:
		return Rect2(Vector2(float(idx) * (CELL.x + GAP), 0.0), CELL)

	func overflow_rect() -> Rect2:
		return Rect2(Vector2(float(MAX_SHOWN) * (CELL.x + GAP), 0.0), OVERFLOW_SIZE)

	func hit_test(screen_pos: Vector2) -> int:
		if not is_visible_in_tree() or entries.is_empty():
			return -1
		var local: Vector2 = screen_pos - global_position
		var shown: int = mini(entries.size(), MAX_SHOWN)
		for i: int in range(shown):
			if cell_rect(i).has_point(local):
				return i
		if entries.size() > MAX_SHOWN and overflow_rect().has_point(local):
			return HIT_OVERFLOW
		return -1

	func set_hovered(idx: int) -> void:
		if hovered_index != idx:
			hovered_index = idx
			queue_redraw()

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var shown: int = mini(entries.size(), MAX_SHOWN)
		for i: int in range(shown):
			var e: Dictionary = entries[i]
			var left: float = float(e.get("remaining", 0.0))
			var at := Vector2(float(i) * (CELL.x + GAP), 0.0)
			var border: Color = UiTheme.BRASS_BRIGHT if i == hovered_index else UiTheme.BRASS_BORDER
			draw_rect(Rect2(at, Vector2(22.0, 22.0)), Color("#0c0a12"))
			draw_rect(Rect2(at + Vector2(1.5, 1.5), Vector2(19.0, 19.0)), border, false, 1.0)
			var icon: String = str(e.get("icon_id", "default"))
			var tex: Texture2D = PixelArtFactory.get_skill_icon(icon) if icon.begins_with("skill_") else PixelArtFactory.get_item_icon(icon)
			draw_texture_rect(tex, Rect2(at + Vector2(3.0, 3.0), Vector2(16.0, 16.0)), false)
			var k: float = clampf(left / maxf(0.01, float(e.get("duration", 1.0))), 0.0, 1.0)
			draw_rect(Rect2(at + Vector2(2.0, 19.0), Vector2(roundf(18.0 * k), 1.0)), UiTheme.TESLA_CYAN)
			var txt: String = "%d" % int(ceil(left)) if left < 60.0 else "%d:%02d" % [int(left) / 60, int(left) % 60]
			var col: Color = Color("#FF8A94") if left < 5.0 else UiTheme.TEXT_PARCHMENT
			var pos: Vector2 = at + Vector2(0.0, 30.0)
			draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, 22.0, 8, 3, Color("#0c0a12"))
			draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, 22.0, 8, col)
		if entries.size() > MAX_SHOWN:
			var r: Rect2 = overflow_rect()
			var oborder: Color = UiTheme.BRASS_BRIGHT if hovered_index == HIT_OVERFLOW else UiTheme.BRASS_BORDER
			draw_rect(r, Color("#0c0a12"))
			draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3.0, 3.0)), oborder, false, 1.0)
			var extra: String = "+%d" % (entries.size() - MAX_SHOWN)
			var opos := Vector2(r.position.x, r.position.y + 14.0)
			draw_string_outline(font, opos, extra, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, 3, Color("#0c0a12"))
			draw_string(font, opos, extra, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, UiTheme.BRASS_BRIGHT)


class _Badge:
	extends Control

	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(5.0, 5.0)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0.0, 0.0, 5.0, 5.0), Color("#0c0a12"))
		draw_rect(Rect2(1.0, 1.0, 3.0, 3.0), Color("#fff3a8") if fposmod(_t, 1.2) < 0.8 else Color("#e8963b"))


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_top_bar()
	_build_toast_area()
	_build_bottom_bar()
	_build_skill_tooltip()
	_buff_tooltip = BuffTooltip.new()
	_root.add_child(_buff_tooltip)
	_build_overlays_and_modals()
	_build_pause_menu()

	item_tooltip = ItemTooltip.new()
	_root.add_child(item_tooltip)
	inventory_panel.tooltip_ref = item_tooltip
	inventory_panel.belt_panels = _belt_panels
	inventory_panel.visibility_changed.connect(_refresh_belt)
	trade_panel.tooltip_ref = item_tooltip
	stash_panel.tooltip_ref = item_tooltip
	inventory_panel.console_rect = Rect2(CONSOLE_POS, Vector2(UiArt.CONSOLE_SIZE))
	for shared: Control in [shop_panel, trainer_panel, quest_panel]:
		if "tooltip_ref" in shared:
			shared.set("tooltip_ref", item_tooltip)

	_connect_signals()
	_sync_from_game_state()
	if get_viewport() is Window:
		(get_viewport() as Window).mouse_exited.connect(_on_window_mouse_exited)
	SoundManager.warm(["ui_open", "ui_hover", "ui_press"])


# El roce de los botones solo suena si el jugador mueve el ratón o navega
func _input(event: InputEvent) -> void:
	TitleButton.note_input(event)
	if event is InputEventMouseMotion:
		_using_gamepad = false
		_has_mouse_pos = true
		_mouse_pos = _to_hud_pos((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		_using_gamepad = false
		_has_mouse_pos = true
		_mouse_pos = _to_hud_pos((event as InputEventMouseButton).position)
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		_using_gamepad = true
		_hide_buff_tooltip()
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= 0.25:
		_using_gamepad = true
		_hide_buff_tooltip()


func _exit_tree() -> void:
	_disconnect_signals()
	if get_viewport() is Window and (get_viewport() as Window).mouse_exited.is_connected(_on_window_mouse_exited):
		(get_viewport() as Window).mouse_exited.disconnect(_on_window_mouse_exited)
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false


func _process(delta: float) -> void:
	if not get_tree().paused:
		for i: int in range(_skill_cd_remaining.size()):
			if _skill_cd_remaining[i] > 0.0:
				_skill_cd_remaining[i] = maxf(0.0, _skill_cd_remaining[i] - delta)
				_refresh_skill_cooldown_visual(i)

	_top_row.visible = not _panel_covers_top_row()
	var strip_end_x: float = _buff_strip.position.x + maxf(144.0, _buff_strip.visible_width())
	_buff_strip.visible = not _panels().any(func(p: Control) -> bool: return p.visible and p.position.x < strip_end_x and p.position.y < 69.0)
	party_strip.visible = not is_modal_open()
	_extra_bar.visible = _extra_fits()
	if quest_tracker != null:
		quest_tracker.update_layout(is_modal_open(), minimap_overlay)
	if minimap_overlay != null: # sin apagarlo: al cerrar el panel sigue donde estaba
		minimap_overlay.modulate.a = 0.0 if is_modal_open() else 1.0
	_toast_box.position.y = 4.0 if is_modal_open() and not _boss_container.visible else 42.0

	var idx: int = _active_toasts.size() - 1
	while idx >= 0:
		var entry: Dictionary = _active_toasts[idx]
		var life: float = float(entry["life"]) - delta
		entry["life"] = life
		var panel: PanelContainer = entry["node"] as PanelContainer
		if life <= 0.0 or not is_instance_valid(panel):
			if is_instance_valid(panel):
				panel.queue_free()
			_active_toasts.remove_at(idx)
		else:
			var total: float = float(entry["total"])
			var alpha: float = 1.0
			if life > total - 0.18:
				alpha = clampf((total - life) / 0.18, 0.0, 1.0)
			elif life < 0.5:
				alpha = clampf(life / 0.5, 0.0, 1.0)
			panel.modulate.a = alpha
			_active_toasts[idx] = entry
		idx -= 1

	_update_buff_and_xp_tooltip()


func _unhandled_input(event: InputEvent) -> void:
	if origin_story_panel != null and origin_story_panel.visible:
		get_viewport().set_input_as_handled()
		return

	if is_typing(): # lo que la caja del chat no quiso tampoco es un atajo
		get_viewport().set_input_as_handled()
		return

	# Mientras se escribe en un campo de texto, los atajos del juego no se disparan.
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		if event.is_action_pressed("pause"):
			_handle_escape()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey:
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_mute"):
		_on_toggle_mute_pressed()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause"):
		_handle_escape()
		get_viewport().set_input_as_handled()
		return

	if get_tree().paused:
		return

	if event.is_action_pressed("chat") and not event.is_echo():
		if not is_modal_open():
			chat_box.open()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_inventory"):
		toggle_inventory()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_character"):
		toggle_character()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_skills"):
		toggle_skill_tree()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_map"):
		toggle_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_quests"):
		toggle_quests()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("town_portal") and not event.is_echo():
		EventBus.town_portal_requested.emit()
		get_viewport().set_input_as_handled()


func bind_world(zone: ZoneData, player: Node2D, memory: ZoneMemory = null) -> void:
	if minimap_overlay != null:
		minimap_overlay.zone_ref = zone
		minimap_overlay.memory = memory
		minimap_overlay.player_ref = player
		minimap_overlay.queue_redraw()
	_boss_container.visible = false
	_sync_from_game_state()


func _panels() -> Array[Control]:
	return [inventory_panel, character_panel, skill_tree_panel, waypoint_modal, shop_panel, trainer_panel, dialog_box, codex_panel, room_panel, meal_panel, trade_panel, quest_panel, quest_journal_panel, slot_machine_panel, blackjack_panel, roulette_panel, stash_panel]


# Un panel alto ocupa la franja superior: se oculta para no dejar iconos a medias.
func _panel_covers_top_row() -> bool:
	for p: Control in _panels():
		if p.visible and p.position.y < 36.0 and p.size.x > 390.0:
			return true
	return false


# La barra extra se aparta mientras un panel llega hasta ella.
func _extra_fits() -> bool:
	if not SkillKeys.extra_enabled():
		return false
	var room := Rect2(EXTRA_POS, Vector2(SkillBarArt.SIZE))
	return not _panels().any(func(p: Control) -> bool: return p.visible and p.get_rect().intersects(room))


func is_modal_open() -> bool:
	for p: Control in _panels():
		if p != null and p.visible:
			return true
	if meal_scene != null and meal_scene.visible:
		return true
	return _pause_backdrop != null and _pause_backdrop.visible or origin_story_panel != null and origin_story_panel.visible


## Se está escribiendo en el chat de la sala: el jugador no recibe teclas ni clics.
func is_typing() -> bool:
	return chat_box != null and chat_box.is_typing()


## Zonas de la pantalla que el HUD usa ahora mismo (las esquivan las flechas de compañeros).
func busy_rects() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(CONSOLE_POS, Vector2(UiArt.CONSOLE_SIZE)), party_strip.used_rect(), chat_box.used_rect()]
	if _top_row.visible:
		out.append_array([Rect2(4.0, 2.0, 100.0, 34.0), Rect2(488.0, 2.0, 150.0, 30.0)] as Array[Rect2])
	if _extra_bar.visible:
		out.append(Rect2(EXTRA_POS, Vector2(SkillBarArt.SIZE)))
	if _buff_strip.visible and not _buff_strip.entries.is_empty():
		out.append(Rect2(7.0, 38.0, _buff_strip.visible_width(), 31.0))
	if _boss_container.visible:
		out.append(Rect2(170.0, 0.0, 300.0, 28.0))
	for c: Control in [minimap_overlay, quest_tracker, trade_notice]:
		if c.visible:
			out.append(Rect2(c.position, c.size))
	return out.filter(func(r: Rect2) -> bool: return r.has_area())


func _close_panel(p: Control) -> void:
	if p == null or not p.visible:
		return
	PanelReveal.stop(p)
	if p.has_method("close_panel"):
		p.call("close_panel")
	elif p.has_method("close_modal"):
		p.call("close_modal")
	else:
		p.visible = false


func _close_all_panels() -> void:
	for p: Control in _panels():
		_close_panel(p)
	if item_tooltip != null:
		item_tooltip.hide_tooltip()


func _open_panel(p: Control) -> void:
	if _pause_backdrop.visible:
		return
	_close_all_panels()
	_hide_buff_tooltip()
	if p.has_method("open_panel"):
		p.call("open_panel")
	elif p.has_method("open_modal"):
		p.call("open_modal")
	else:
		if p.has_method("refresh"):
			p.call("refresh")
		p.visible = true
	_place_panel(p)
	_place_panel.call_deferred(p)
	if not p.minimum_size_changed.is_connected(_on_panel_resized.bind(p)):
		p.minimum_size_changed.connect(_on_panel_resized.bind(p), CONNECT_DEFERRED)
	_reveal(p)


# Entrada visual y un sonido suave, salvo que quien lo abrió ya haya sonado.
func _reveal(p: Control) -> void:
	if not p.visible:
		return
	PanelReveal.play(p)
	if SoundManager.last_sfx_frame != Engine.get_process_frames():
		SoundManager.play_sfx("ui_open", 0.04, -19.0)


func _on_panel_resized(p: Control) -> void:
	if p.visible:
		_place_panel(p)


# Centra el panel en la franja libre entre el borde superior y la consola.
func _place_panel(p: Control) -> void:
	if not is_instance_valid(p):
		return
	p.reset_size()
	var sz: Vector2 = p.size
	p.position = Vector2(
		roundf((640.0 - sz.x) * 0.5),
		roundf(maxf(PANEL_TOP - 20.0, minf(PANEL_TOP + (PANEL_BOTTOM - PANEL_TOP - sz.y) * 0.5, PANEL_BOTTOM - sz.y)))
	)


func _toggle_panel(p: Control) -> void:
	if p.visible:
		_close_panel(p)
		item_tooltip.hide_tooltip()
	else:
		_open_panel(p)


func toggle_inventory() -> void:
	_toggle_panel(inventory_panel)


func toggle_character() -> void:
	_toggle_panel(character_panel)


func toggle_skill_tree() -> void:
	_toggle_panel(skill_tree_panel)


func toggle_map() -> void:
	if _pause_backdrop.visible:
		return
	minimap_overlay.cycle()


func toggle_quests() -> void:
	_toggle_panel(quest_journal_panel)


func _handle_escape() -> void:
	if settings_panel.visible:
		settings_panel.close_panel()
		return
	for p: Control in _panels():
		if p.visible:
			_close_all_panels()
			return
	_set_paused(not _pause_backdrop.visible)


func _set_paused(paused: bool) -> void:
	if paused:
		_close_all_panels()
	elif settings_panel.visible:
		settings_panel.close_panel()
	_pause_backdrop.visible = paused
	_pause_panel.visible = paused
	if paused:
		_reveal(_pause_panel)
	else:
		PanelReveal.stop(_pause_panel)
	item_tooltip.hide_tooltip()
	_hide_skill_tooltip()
	_hide_buff_tooltip()
	# En una sala el mundo no espera: el menú se abre con la partida en marcha.
	get_tree().paused = paused and not Net.is_online()


func _open_settings() -> void:
	_pause_panel.visible = false
	settings_panel.open_panel()
	settings_panel.reset_size()
	settings_panel.position = ((Vector2(640.0, 360.0) - settings_panel.get_combined_minimum_size()) * 0.5).round()
	_reveal(settings_panel)


func _outlined(font_size: int, color: Color, text: String = "") -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return lbl


func _place(node: Control, parent: Control, r: Rect2) -> void:
	parent.add_child(node)
	node.position = r.position
	node.size = r.size
	# El mínimo de una etiqueta se recalcula tarde: se reafirma el tamaño al final del cuadro
	node.set_deferred("size", r.size)


func _art(tex: Texture2D, parent: Control, pos: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.position = pos
	return t


func _build_top_bar() -> void:
	_top_row = Control.new()
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_row)

	# Nivel (medallón) y esquirlas
	_art(UiArt.medallion(), _top_row, Vector2(5.0, 4.0))
	_level_label = _outlined(10, UiTheme.BRASS_BRIGHT, "1")
	_place(_level_label, _top_row, Rect2(5.0, 4.0, 30.0, 29.0))
	_art(UiArt.glyph("gem", Color("#2fd4c8"), Color("#e2fffb")), _top_row, Vector2(39.0, 14.0))
	_shards_label = _outlined(10, Color("#D8FFFA"), "0")
	_shards_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_place(_shards_label, _top_row, Rect2(54.0, 12.0, 60.0, 14.0))

	_buff_strip = _BuffStrip.new()
	_place(_buff_strip, _top_row, Rect2(7.0, 38.0, 144.0, 31.0))

	# Barra de jefe
	_boss_container = Control.new()
	_boss_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_container.visible = false
	_root.add_child(_boss_container)
	_boss_container.position = Vector2(170.0, 3.0)
	_art(UiArt.boss_frame(), _boss_container, Vector2.ZERO)
	_boss_bar = _LiquidTube.new()
	_boss_bar.dark = Color("#7a1428")
	_boss_bar.mid = Color("#c22a40")
	_boss_bar.hi = Color("#ff7484")
	_boss_bar.ghost = Color("#e8b45a")
	_place(_boss_bar, _boss_container, UiArt.BOSS_BAR_RECT)
	_boss_name_label = _outlined(10, Color("#FFE3C2"))
	_place(_boss_name_label, _boss_container, Rect2(30.0, -2.0, 240.0, 15.0))

	# Botones de icono
	var tr_box := HBoxContainer.new()
	tr_box.add_theme_constant_override("separation", 3)
	_top_row.add_child(tr_box)
	tr_box.position = Vector2(515.0, 5.0)

	tr_box.add_child(_make_icon_btn("bag", "I", "Inventario", toggle_inventory))
	var stats_btn: Button = _make_icon_btn("stats", "C", "Estadísticas", toggle_character)
	_stats_badge = _attach_badge(stats_btn)
	tr_box.add_child(stats_btn)
	var tree_btn: Button = _make_icon_btn("tree", "T", "Habilidades", toggle_skill_tree)
	_tree_badge = _attach_badge(tree_btn)
	tr_box.add_child(tree_btn)
	tr_box.add_child(_make_icon_btn("map", "Tab", "Mapa", toggle_map))
	tr_box.add_child(_make_icon_btn("portal", "B", "Portal al Bastión", func() -> void: EventBus.town_portal_requested.emit()))
	tr_box.add_child(_make_icon_btn("menu", "Esc", "Pausa", func() -> void: _set_paused(not _pause_backdrop.visible)))
	tr_box.position.x = 635.0 - 24.0 * float(tr_box.get_child_count())

	# Cartel de zona: aparece al entrar y se desvanece
	_zone_banner = Control.new()
	_zone_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_banner.modulate.a = 0.0
	_root.add_child(_zone_banner)
	_zone_banner.position = Vector2(140.0, 84.0)
	_zone_label = _outlined(20, UiTheme.BRASS_BRIGHT)
	_zone_label.add_theme_constant_override("outline_size", 6)
	_place(_zone_label, _zone_banner, Rect2(0.0, 0.0, 360.0, 28.0))
	_art(UiArt.flourish(), _zone_banner, Vector2(80.0, 29.0))
	_zone_sub_label = _outlined(9, UiTheme.TEXT_PARCHMENT)
	_place(_zone_sub_label, _zone_banner, Rect2(0.0, 43.0, 360.0, 14.0))


func _show_zone_banner(title: String, sub: String) -> void:
	_zone_label.text = title
	_zone_sub_label.text = sub
	if _banner_tween != null:
		_banner_tween.kill()
	_zone_banner.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_zone_banner, "modulate:a", 1.0, 0.45)
	_banner_tween.tween_interval(1.9)
	_banner_tween.tween_property(_zone_banner, "modulate:a", 0.0, 0.8)


func _build_toast_area() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.z_index = 95
	_toast_box.position = Vector2(180.0, 42.0)
	_toast_box.custom_minimum_size = Vector2(280.0, 0.0)
	_toast_box.add_theme_constant_override("separation", 2)
	_root.add_child(_toast_box)


func _build_bottom_bar() -> void:
	var console := Control.new()
	console.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(console, _root, Rect2(CONSOLE_POS, Vector2(UiArt.CONSOLE_SIZE)))

	# Los orbes van debajo del arte para que garras y conductos los abracen
	_hp_orb = _VitalOrb.new()
	_hp_orb.ramp = [Color("#6e1022"), Color("#b3203a"), Color("#ff7081")]
	_mana_orb = _VitalOrb.new()
	_mana_orb.ramp = [Color("#123a86"), Color("#2163cf"), Color("#7cc4ff")]
	_art(UiArt.console(), console, Vector2.ZERO)
	_place(_hp_orb, console, Rect2(UiArt.ORB_L - Vector2(22.0, 22.0), Vector2(44.0, 44.0)))
	_place(_mana_orb, console, Rect2(UiArt.ORB_R - Vector2(22.0, 22.0), Vector2(44.0, 44.0)))
	_art(UiArt.console_claws(), console, Vector2.ZERO)

	var eye := EyeWidget.new()
	eye.radius = 5.0
	_place(eye, console, Rect2(float(UiArt.CONSOLE_SIZE.x) * 0.5 - 6.0, 5.0, 12.0, 12.0))

	_hp_label = _outlined(9, Color.WHITE)
	_place(_hp_label, console, Rect2(UiArt.ORB_L - Vector2(30.0, 8.0), Vector2(60.0, 16.0)))
	_shield_label = _outlined(8, UiTheme.AETHER_GOLD)
	_place(_shield_label, console, Rect2(UiArt.ORB_L + Vector2(-30.0, 4.0), Vector2(60.0, 13.0)))
	_mana_label = _outlined(9, Color.WHITE)
	_place(_mana_label, console, Rect2(UiArt.ORB_R - Vector2(30.0, 8.0), Vector2(60.0, 16.0)))

	_xp_bar = _LiquidTube.new()
	_place(_xp_bar, console, UiArt.XP_RECT)

	var x: float = 87.0
	for i: int in range(BELT_COUNT):
		_build_belt_slot(console, i, Vector2(x, 22.0))
		x += BELT_SIZE + 2.0
	_extra_bar = Control.new()
	_extra_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_extra_bar.visible = false
	_place(_extra_bar, _root, Rect2(EXTRA_POS, Vector2(SkillBarArt.SIZE)))
	_art(SkillBarArt.tray(), _extra_bar, Vector2.ZERO)
	for i: int in range(SLOT_TOTAL):
		_build_skill_slot(_extra_bar if _is_extra(i) else console, i)
	_place_skill_slots(false)
	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT - SkillTreeState.MAIN_SLOT_COUNT):
		var r: Rect2 = SkillBarArt.slot_rect(i)
		_lay_skill_slot(FIRST_EXTRA + i, r.position, r.size.x, 18.0)
		_skill_panels[FIRST_EXTRA + i].visible = false


static func _is_extra(i: int) -> bool:
	return i >= FIRST_EXTRA and i < ARM_2


static func _slot_key(i: int) -> String:
	if i == 0 or i == ARM_2:
		return "Clic"
	return "Shift" if i == DASH else SkillKeys.label(i - FIRST_SKILL)


func _make_slot(parent: Control, r: Rect2, inset: float) -> Array:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(panel, parent, r)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(icon, panel, Rect2(inset, inset, r.size.x - inset * 2.0, r.size.y - inset * 2.0))
	return [panel, icon]


func _build_belt_slot(parent: Control, i: int, pos: Vector2) -> void:
	var made: Array = _make_slot(parent, Rect2(pos, Vector2(BELT_SIZE, BELT_SIZE)), 2.0)
	var bpanel: Panel = made[0]
	var veil := _SipVeil.new()
	veil.slot = i
	veil.visible = false
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(veil, bpanel, Rect2(1.0, 1.0, BELT_SIZE - 2.0, BELT_SIZE - 2.0))
	veil.label = _outlined(10, Color.WHITE)
	veil.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(veil.label, veil, Rect2(0.0, 1.0, BELT_SIZE - 2.0, BELT_SIZE - 2.0))
	var hk: Label = _outlined(7, UiTheme.TEXT_MUTED, str(i + 1))
	_place(hk, bpanel, Rect2(-1.0, -3.0, 8.0, 10.0))
	var cnt: Label = _outlined(8, UiTheme.TEXT_PARCHMENT)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(cnt, bpanel, Rect2(4.0, 10.0, 16.0, 11.0))
	bpanel.gui_input.connect(_on_belt_input.bind(i))
	bpanel.mouse_entered.connect(_on_belt_hover.bind(i))
	bpanel.mouse_exited.connect(_hide_item_tooltip)
	_belt_panels.append(bpanel)
	_belt_icons.append(made[1])
	_belt_counts.append(cnt)


func _build_skill_slot(parent: Control, i: int) -> void:
	var made: Array = _make_slot(parent, Rect2(0.0, 19.0, 26.0, 26.0), 3.0)
	var spanel: Panel = made[0]

	var cd_overlay := ColorRect.new()
	cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cd_overlay.color = Color(0.02, 0.02, 0.04, 0.78)
	cd_overlay.visible = false
	spanel.add_child(cd_overlay)

	var key_lbl: Label = _outlined(7, UiTheme.BRASS_BRIGHT, _slot_key(i))
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_place(key_lbl, spanel, Rect2(2.0, -1.0, 24.0, 10.0))
	# En las armas, en vez del maná va el resto del botón: «Clic» arriba, «izq.» abajo
	var is_arm: bool = i == 0 or i == ARM_2
	var mana_lbl: Label = _outlined(7, UiTheme.BRASS_BRIGHT if is_arm else UiTheme.ARCANE_BLUE)
	mana_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var cd_lbl: Label = _outlined(10, Color.WHITE)
	cd_lbl.visible = false
	spanel.add_child(mana_lbl)
	spanel.add_child(cd_lbl)

	spanel.gui_input.connect(_on_skill_slot_input.bind(i))
	spanel.mouse_entered.connect(_on_skill_hover.bind(i))
	spanel.mouse_exited.connect(_hide_skill_tooltip)

	_skill_panels.append(spanel)
	_skill_icons.append(made[1])
	_skill_key_labels.append(key_lbl)
	_skill_mana_labels.append(mana_lbl)
	_skill_cd_overlays.append(cd_overlay)
	_skill_cd_labels.append(cd_lbl)


## Con dos armas hay una casilla más: todas se estrechan un poco para caber en la misma placa.
func _place_skill_slots(two_weapons: bool) -> void:
	var side: float = 24.0 if two_weapons else 26.0
	var order: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
	if two_weapons:
		order.insert(1, ARM_2)
	_skill_panels[ARM_2].visible = two_weapons
	for n: int in range(order.size()):
		var i: int = order[n]
		_lay_skill_slot(i, Vector2(SLOTS_X + float(n) * (side + (1.0 if two_weapons else 2.0)), 19.0), side, 16.0 if i == 0 or i == ARM_2 else 20.0)


func _lay_skill_slot(i: int, at: Vector2, side: float, icon: float) -> void:
	_skill_panels[i].position = at
	_skill_panels[i].size = Vector2(side, side)
	_skill_panels[i].set_deferred("size", Vector2(side, side))
	_skill_icons[i].position = Vector2.ONE * (side - icon) * 0.5
	_skill_icons[i].size = Vector2(icon, icon)
	_skill_icons[i].set_deferred("size", Vector2(icon, icon))
	_skill_mana_labels[i].position = Vector2(side - 20.0, side - 9.0)
	_skill_mana_labels[i].size = Vector2(19.0, 10.0)
	_skill_cd_labels[i].position = Vector2(0.0, 1.0)
	_skill_cd_labels[i].size = Vector2(side, side)
	_refresh_skill_cooldown_visual(i)


func _build_skill_tooltip() -> void:
	_skill_tip_panel = PanelContainer.new()
	_skill_tip_panel.visible = false
	_skill_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tip_panel.z_index = 90
	_skill_tip_panel.add_theme_stylebox_override(
		"panel",
		UiTheme.make_tooltip(UiTheme.BRASS_BORDER, 6, 4)
	)
	_root.add_child(_skill_tip_panel)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	_skill_tip_panel.add_child(box)

	_skill_tip_title = Label.new()
	_skill_tip_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tip_title.add_theme_font_size_override("font_size", 9)
	_skill_tip_title.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	box.add_child(_skill_tip_title)

	_skill_tip_body = Label.new()
	_skill_tip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_tip_body.custom_minimum_size = Vector2(166.0, 0.0)
	_skill_tip_body.add_theme_font_size_override("font_size", 8)
	_skill_tip_body.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	box.add_child(_skill_tip_body)


func _build_overlays_and_modals() -> void:
	minimap_overlay = MinimapOverlay.new()
	minimap_overlay.visible = false
	_root.add_child(minimap_overlay)
	minimap_overlay.position = Vector2(634.0 - MinimapOverlay.MAP_WIDTH, 38.0)

	party_strip = PartyStrip.new()
	_root.add_child(party_strip)
	party_strip.position = Vector2(7.0, 72.0)

	ally_arrows = AllyArrows.new()
	ally_arrows.hud = self
	_root.add_child(ally_arrows)

	quest_tracker = QuestHudTracker.new()
	_root.add_child(quest_tracker)

	inventory_panel = InventoryPanel.new()
	character_panel = CharacterPanel.new()
	skill_tree_panel = SkillTreePanel.new()
	waypoint_modal = WaypointModal.new()
	shop_panel = ShopPanel.new()
	trainer_panel = TrainerPanel.new()
	slot_machine_panel = SlotMachinePanel.new()
	blackjack_panel = BlackjackPanel.new()
	roulette_panel = RoulettePanel.new()
	dialog_box = DialogBox.new()
	codex_panel = CodexPanel.new()
	room_panel = RoomPanel.new()
	meal_panel = MealPanel.new()
	trade_panel = TradePanel.new()
	stash_panel = StashPanel.new()
	quest_panel = QuestPanel.new()
	quest_journal_panel = QuestJournalPanel.new()
	for p: Control in _panels():
		p.visible = false
		_root.add_child(p)
	dialog_box.quest_panel_requested.connect(func() -> void: _open_panel(quest_panel))
	trade_notice = TradePanel.Notice.new()
	_root.add_child(trade_notice)
	chat_box = ChatBox.new()
	chat_box.hud = self
	_root.add_child(chat_box)
	meal_panel.ordered.connect(_on_meal_ordered)
	meal_panel.closed.connect(_leave_table)
	meal_scene = MealScene.new()
	meal_scene.visible = false
	_root.add_child(meal_scene)
	meal_scene.finished.connect(_on_meal_finished)
	origin_story_panel = OriginStoryPanel.new()
	origin_story_panel.name = "OriginStoryPanel"
	_root.add_child(origin_story_panel)
	character_panel.edit_origin_requested.connect(_open_origin_story)
	origin_story_panel.saved.connect(_save_origin_story)
	# Escribir lleva su tiempo: mientras tanto el juego espera.
	origin_story_panel.cancelled.connect(func() -> void: get_tree().paused = false)


func _open_origin_story() -> void:
	get_tree().paused = not Net.is_online()
	origin_story_panel.open(GameState.origin_story)


func _save_origin_story(story: String) -> void:
	get_tree().paused = false
	GameState.origin_story = SaveManager.clean_story(story)
	character_panel.refresh()
	if SaveManager.has_current():
		SaveManager.save_current()


func _build_pause_menu() -> void:
	_pause_backdrop = ColorRect.new()
	_pause_backdrop.visible = false
	_pause_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_backdrop.color = Color(0.015, 0.018, 0.034, 0.72)
	_pause_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_pause_backdrop)

	_pause_panel = PanelContainer.new()
	_pause_panel.visible = false
	_pause_panel.custom_minimum_size = Vector2(184.0, 0.0)
	_pause_panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 18, 12))
	UiTheme.attach_corner_rivets(_pause_panel, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN, "Pausa")
	_root.add_child(_pause_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_pause_panel.add_child(box)

	var title: Label = UiTheme.make_title("Pausa", 15)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UiTheme.make_divider())

	box.add_child(_make_pause_btn("Reanudar", true, func() -> void: _set_paused(false)))
	box.add_child(_make_pause_btn("Ajustes", false, _open_settings))
	box.add_child(_make_pause_btn("Volver al inicio", false, _on_return_to_title))
	box.add_child(_make_pause_btn("Salir", false, func() -> void:
		SaveManager.save_current()
		get_tree().quit()))
	_pause_panel.position = Vector2(228.0, roundf((360.0 - _pause_panel.get_combined_minimum_size().y) * 0.5))

	settings_panel = SettingsPanel.new()
	_root.add_child(settings_panel)
	settings_panel.closed.connect(func() -> void: _pause_panel.visible = _pause_backdrop.visible)


func _make_pause_btn(text: String, primary: bool, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0.0, 23.0)
	btn.add_theme_font_size_override("font_size", 11)
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if primary else UiTheme.BRASS_BORDER, primary, 6, 2)
	btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		callback.call()
	)
	return btn


func _connect_signals() -> void:
	if not EventBus.player_vitals_changed.is_connected(_on_vitals_changed):
		EventBus.player_vitals_changed.connect(_on_vitals_changed)
	if not EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.connect(_on_level_changed)
	if not EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.connect(_on_shards_changed)
	if not EventBus.inventory_changed.is_connected(_refresh_belt):
		EventBus.inventory_changed.connect(_refresh_belt)
	if not EventBus.equipment_changed.is_connected(_refresh_skills):
		EventBus.equipment_changed.connect(_refresh_skills)
	if not EventBus.player_stats_changed.is_connected(_refresh_skills):
		EventBus.player_stats_changed.connect(_refresh_skills)
	if not EventBus.skill_tree_changed.is_connected(_on_skill_tree_changed):
		EventBus.skill_tree_changed.connect(_on_skill_tree_changed)
	if not EventBus.skill_slots_changed.is_connected(_refresh_skills):
		EventBus.skill_slots_changed.connect(_refresh_skills)
	if not EventBus.skill_keys_changed.is_connected(_refresh_skills):
		EventBus.skill_keys_changed.connect(_refresh_skills)
	if not EventBus.zone_changed.is_connected(_on_zone_changed):
		EventBus.zone_changed.connect(_on_zone_changed)
	if not EventBus.waypoint_modal_requested.is_connected(_on_waypoint_requested):
		EventBus.waypoint_modal_requested.connect(_on_waypoint_requested)
	if not EventBus.dialog_requested.is_connected(_on_dialog_requested):
		EventBus.dialog_requested.connect(_on_dialog_requested)
	if not EventBus.codex_requested.is_connected(_on_codex_requested):
		EventBus.codex_requested.connect(_on_codex_requested)
		EventBus.codex_entry_unlocked.connect(_on_codex_entry_unlocked)
	if not EventBus.room_requested.is_connected(_on_room_requested):
		EventBus.room_requested.connect(_on_room_requested)
	if not EventBus.meal_requested.is_connected(_on_meal_requested):
		EventBus.meal_requested.connect(_on_meal_requested)
	if not EventBus.stash_requested.is_connected(_on_stash_requested):
		EventBus.stash_requested.connect(_on_stash_requested)
	if not Net.trade.party.opened.is_connected(_on_trade_opened):
		Net.trade.party.opened.connect(_on_trade_opened)
	if not EventBus.shop_requested.is_connected(_on_shop_requested):
		EventBus.shop_requested.connect(_on_shop_requested)
	if not EventBus.slot_machine_requested.is_connected(_on_slot_machine_requested):
		EventBus.slot_machine_requested.connect(_on_slot_machine_requested)
	if not EventBus.blackjack_requested.is_connected(_on_blackjack_requested):
		EventBus.blackjack_requested.connect(_on_blackjack_requested)
	if not EventBus.roulette_requested.is_connected(_on_roulette_requested):
		EventBus.roulette_requested.connect(_on_roulette_requested)
	if not EventBus.trainer_requested.is_connected(_on_trainer_requested):
		EventBus.trainer_requested.connect(_on_trainer_requested)
	if not EventBus.boss_spawned.is_connected(_on_boss_spawned):
		EventBus.boss_spawned.connect(_on_boss_spawned)
	if not EventBus.boss_hp_changed.is_connected(_on_boss_hp_changed):
		EventBus.boss_hp_changed.connect(_on_boss_hp_changed)
	if not EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.connect(_on_boss_defeated)
	if not EventBus.toast_message.is_connected(_on_toast_message):
		EventBus.toast_message.connect(_on_toast_message)
	if not EventBus.skill_cooldown_updated.is_connected(_on_skill_cooldown_updated):
		EventBus.skill_cooldown_updated.connect(_on_skill_cooldown_updated)


func _disconnect_signals() -> void:
	if EventBus.player_vitals_changed.is_connected(_on_vitals_changed):
		EventBus.player_vitals_changed.disconnect(_on_vitals_changed)
	if EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.disconnect(_on_level_changed)
	if EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.disconnect(_on_shards_changed)
	if EventBus.inventory_changed.is_connected(_refresh_belt):
		EventBus.inventory_changed.disconnect(_refresh_belt)
	if EventBus.equipment_changed.is_connected(_refresh_skills):
		EventBus.equipment_changed.disconnect(_refresh_skills)
	if EventBus.player_stats_changed.is_connected(_refresh_skills):
		EventBus.player_stats_changed.disconnect(_refresh_skills)
	if EventBus.skill_tree_changed.is_connected(_on_skill_tree_changed):
		EventBus.skill_tree_changed.disconnect(_on_skill_tree_changed)
	if EventBus.skill_slots_changed.is_connected(_refresh_skills):
		EventBus.skill_slots_changed.disconnect(_refresh_skills)
	if EventBus.skill_keys_changed.is_connected(_refresh_skills):
		EventBus.skill_keys_changed.disconnect(_refresh_skills)
	if EventBus.zone_changed.is_connected(_on_zone_changed):
		EventBus.zone_changed.disconnect(_on_zone_changed)
	if EventBus.waypoint_modal_requested.is_connected(_on_waypoint_requested):
		EventBus.waypoint_modal_requested.disconnect(_on_waypoint_requested)
	if EventBus.dialog_requested.is_connected(_on_dialog_requested):
		EventBus.dialog_requested.disconnect(_on_dialog_requested)
	if EventBus.codex_requested.is_connected(_on_codex_requested):
		EventBus.codex_requested.disconnect(_on_codex_requested)
		EventBus.codex_entry_unlocked.disconnect(_on_codex_entry_unlocked)
	if EventBus.room_requested.is_connected(_on_room_requested):
		EventBus.room_requested.disconnect(_on_room_requested)
	if EventBus.meal_requested.is_connected(_on_meal_requested):
		EventBus.meal_requested.disconnect(_on_meal_requested)
	if EventBus.stash_requested.is_connected(_on_stash_requested):
		EventBus.stash_requested.disconnect(_on_stash_requested)
	if Net.trade.party.opened.is_connected(_on_trade_opened):
		Net.trade.party.opened.disconnect(_on_trade_opened)
	if EventBus.shop_requested.is_connected(_on_shop_requested):
		EventBus.shop_requested.disconnect(_on_shop_requested)
	if EventBus.slot_machine_requested.is_connected(_on_slot_machine_requested):
		EventBus.slot_machine_requested.disconnect(_on_slot_machine_requested)
	if EventBus.blackjack_requested.is_connected(_on_blackjack_requested):
		EventBus.blackjack_requested.disconnect(_on_blackjack_requested)
	if EventBus.roulette_requested.is_connected(_on_roulette_requested):
		EventBus.roulette_requested.disconnect(_on_roulette_requested)
	if EventBus.trainer_requested.is_connected(_on_trainer_requested):
		EventBus.trainer_requested.disconnect(_on_trainer_requested)
	if EventBus.boss_spawned.is_connected(_on_boss_spawned):
		EventBus.boss_spawned.disconnect(_on_boss_spawned)
	if EventBus.boss_hp_changed.is_connected(_on_boss_hp_changed):
		EventBus.boss_hp_changed.disconnect(_on_boss_hp_changed)
	if EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.disconnect(_on_boss_defeated)
	if EventBus.toast_message.is_connected(_on_toast_message):
		EventBus.toast_message.disconnect(_on_toast_message)
	if EventBus.skill_cooldown_updated.is_connected(_on_skill_cooldown_updated):
		EventBus.skill_cooldown_updated.disconnect(_on_skill_cooldown_updated)


func _sync_from_game_state() -> void:
	_on_shards_changed(GameState.shards)
	_on_level_changed(GameState.level, GameState.xp, GameState.xp_to_next, GameState.unspent_attr_points)
	if GameState.computed_stats != null:
		var cs: ComputedStats = GameState.computed_stats
		_on_vitals_changed(GameState.current_hp, cs.max_hp, GameState.current_mana, cs.max_mana, GameState.current_shield)
	_refresh_belt()
	_refresh_skills()
	if quest_tracker != null:
		quest_tracker.sync_baseline()
		quest_tracker.refresh()


func _refresh_badges() -> void:
	_stats_badge.visible = GameState.unspent_attr_points > 0
	var n: int = GameState.unspent_attr_points
	(_stats_badge.get_parent() as Button).tooltip_text = "Estadísticas [C]" + ("\n%d puntos sin gastar: habla con Orvelia en el Bastión" % n if n > 0 else "")
	var sp: int = GameState.skill_tree.unspent_skill_points if GameState.skill_tree != null else 0
	_tree_badge.visible = sp > 0
	(_tree_badge.get_parent() as Button).tooltip_text = "Habilidades [T]" + ("\n%d puntos sin gastar" % sp if sp > 0 else "")


func _on_vitals_changed(hp: float, max_hp: float, mana: float, max_mana: float, shield: float) -> void:
	var mhp: float = maxf(1.0, max_hp)
	var mmp: float = maxf(1.0, max_mana)
	_hp_orb.fill_ratio = maxf(0.0, hp) / mhp
	_hp_orb.shield_ratio = maxf(0.0, shield) / mhp
	_hp_label.text = "%d/%d" % [int(round(maxf(0.0, hp))), int(round(mhp))]
	_shield_label.text = "+%d" % int(round(shield))
	_shield_label.visible = shield > 0.5
	_mana_orb.fill_ratio = maxf(0.0, mana) / mmp
	_mana_label.text = "%d/%d" % [int(round(maxf(0.0, mana))), int(round(mmp))]


func _on_level_changed(level: int, xp: int, xp_to_next: int, _unspent: int) -> void:
	_level_label.text = str(level)
	_xp_bar.ratio = clampf(float(xp) / maxf(1.0, float(xp_to_next)), 0.0, 1.0)
	_refresh_badges()


func _on_skill_tree_changed() -> void:
	_refresh_badges()
	_refresh_skills()


func _on_shards_changed(shards: int) -> void:
	_shards_label.text = str(shards)


func _on_zone_changed(_zone_id: String, zname: String) -> void:
	_close_all_panels()
	_hide_buff_tooltip()
	if meal_scene.visible: # el grupo viaja: la comida cuenta igual
		meal_scene.skip()
	var sub: String = ""
	if minimap_overlay.zone_ref != null:
		sub = minimap_overlay.zone_ref.subtitle
		if minimap_overlay.memory != null and minimap_overlay.memory.objective() != "":
			sub += "\n" + minimap_overlay.memory.objective()
	_show_zone_banner(zname, sub)


func _on_waypoint_requested() -> void:
	_open_panel(waypoint_modal)


## El cuadro se coloca y se muestra solo: no pasa por _place_panel.
func _on_dialog_requested(npc_id: String) -> void:
	if _pause_backdrop.visible:
		return
	_close_all_panels()
	_hide_buff_tooltip()
	dialog_box.open(npc_id)


func _on_codex_requested() -> void:
	_open_panel(codex_panel)


func _on_room_requested() -> void:
	_open_panel(room_panel)


# --- Comer: sentarse, elegir en la carta, ver la escena y levantarse con la mejora ---

func _hero() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _on_meal_requested() -> void:
	if _pause_backdrop.visible or meal_panel.visible or meal_scene.visible:
		return
	var world: WorldRoot = get_tree().get_first_node_in_group("world_root") as WorldRoot
	if world != null and world.seat_player():
		_open_panel(meal_panel)


func _on_meal_ordered(dish: Dictionary) -> void:
	_dish = dish
	_hero().set_eating(true)
	MusicManager.hush(true)
	meal_scene.play(dish, MusicManager.jingle())


func _on_meal_finished() -> void:
	MusicManager.hush(false)
	var why: String = MealCatalog.serve(_dish)
	if why == "":
		EventBus.toast_message.emit("%s: mejora durante %d min" % [_dish["name"], int(MealCatalog.DURATION / 60.0)], Color("#FFD94A"))
	else:
		EventBus.toast_message.emit("%s. No se sirve ni se cobra." % why, Color("#FF8A94"))
	_dish = {}
	_leave_table()


func _leave_table() -> void:
	var hero: Player = _hero()
	if hero != null:
		hero.stand_up()


func _on_codex_entry_unlocked(id: String) -> void:
	EventBus.toast_message.emit("Códice: %s" % str(CodexData.get_entry(id)["name"]), Color("#8FB8FF"))


func _on_trade_opened() -> void:
	if not meal_scene.visible:
		_open_panel(trade_panel)
	if not trade_panel.visible: # en pausa o comiendo
		Net.trade.party.cancel()


func _on_stash_requested(chest: Node2D) -> void:
	_open_panel(stash_panel)
	if stash_panel.visible:
		stash_panel.chest = chest


func _on_shop_requested() -> void:
	_open_panel(shop_panel)


func _on_slot_machine_requested() -> void:
	_open_panel(slot_machine_panel)


func _on_blackjack_requested() -> void:
	_open_panel(blackjack_panel)


func _on_roulette_requested() -> void:
	_open_panel(roulette_panel)


func _on_trainer_requested() -> void:
	_open_panel(trainer_panel)


func _on_boss_spawned(boss_name: String, _subtitle: String, hp: float, max_hp: float) -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	_zone_banner.modulate.a = 0.0
	_boss_hide_token += 1
	_boss_name_label.text = boss_name
	_on_boss_hp_changed(hp, max_hp)
	_boss_bar.snap()
	_boss_container.visible = true


func _on_boss_hp_changed(hp: float, max_hp: float) -> void:
	_boss_bar.ratio = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)


func _on_boss_defeated(boss_name: String) -> void:
	_boss_bar.ratio = 0.0
	_on_toast_message("¡Victoria sobre %s!" % boss_name, UiTheme.AETHER_GOLD)
	_boss_hide_token += 1
	var my_token: int = _boss_hide_token
	get_tree().create_timer(1.8, false).timeout.connect(func() -> void:
		if is_inside_tree() and my_token == _boss_hide_token:
			_boss_container.visible = false
	)


func _on_toast_message(text: String, color: Color) -> void:
	if _active_toasts.size() >= MAX_TOASTS:
		var oldest: Dictionary = _active_toasts[0]
		var old_panel: PanelContainer = oldest["node"] as PanelContainer
		if is_instance_valid(old_panel):
			old_panel.queue_free()
		_active_toasts.remove_at(0)

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var border_col := Color(color.r, color.g, color.b, 0.85)
	pill.add_theme_stylebox_override("panel", UiTheme.make_tooltip(border_col, 7, 3))

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	pill.add_child(lbl)

	_toast_box.add_child(pill)
	_active_toasts.append({"node": pill, "life": 2.4, "total": 2.4})


func _on_skill_cooldown_updated(slot_index: int, remaining: float, duration: float) -> void:
	if slot_index < 0 or slot_index > ARM_2:
		return
	# La única arma va en la primera casilla aunque esté en la otra mano
	if slot_index == ARM_2 and not _skill_panels[ARM_2].visible:
		slot_index = 0
	_skill_cd_remaining[slot_index] = maxf(0.0, remaining)
	_skill_cd_duration[slot_index] = maxf(0.01, duration)
	_refresh_skill_cooldown_visual(slot_index)


func _refresh_skill_cooldown_visual(idx: int) -> void:
	var rem: float = _skill_cd_remaining[idx]
	var dur: float = maxf(0.01, _skill_cd_duration[idx])
	var ov: ColorRect = _skill_cd_overlays[idx]
	var lbl: Label = _skill_cd_labels[idx]
	if rem > 0.02:
		var ratio: float = clampf(rem / dur, 0.0, 1.0)
		var side: float = _skill_panels[idx].size.x
		var h: float = roundf((side - 2.0) * ratio)
		ov.position = Vector2(1.0, side - 1.0 - h)
		ov.size = Vector2(side - 2.0, h)
		ov.visible = true
		lbl.text = "%.1f" % rem if rem < 1.0 else "%d" % int(ceil(rem))
		lbl.visible = true
	else:
		ov.visible = false
		lbl.visible = false


func _refresh_belt() -> void:
	for i: int in range(BELT_COUNT):
		var item: ItemInstance = _get_inv_item(i)
		var usable: bool = item != null and item.is_consumable() and item.base_data != null
		# Solo lo que se puede beber aparece en el cinturón
		_belt_panels[i].add_theme_stylebox_override("panel", UiTheme.make_slot_style(
			UiTheme.BRASS_BORDER if usable else Color("#363e53"),
			Color("#141726") if usable else Color("#0a0b12")
		))
		# ... salvo con el inventario abierto, que asoma atenuado lo que ocupa la casilla
		var ghost: bool = item != null and not usable and inventory_panel.visible
		_belt_icons[i].visible = usable or ghost
		_belt_icons[i].modulate.a = 0.35 if ghost else 1.0
		_belt_icons[i].texture = PixelArtFactory.get_instance_icon(item) if usable or ghost else null
		_belt_counts[i].visible = usable and item.quantity > 1
		_belt_counts[i].text = str(item.quantity) if usable else ""


func _set_skill_slot(i: int, border: Color, icon_id: String, mana: float) -> void:
	var empty: bool = icon_id == ""
	_skill_panels[i].add_theme_stylebox_override("panel", UiTheme.make_slot_style(
		Color("#363e53") if empty else border.lerp(UiTheme.BRASS_BORDER, 0.35),
		Color("#0a0b12") if empty else Color("#151828")
	))
	_skill_icons[i].texture = null if empty else PixelArtFactory.get_skill_icon(icon_id)
	_skill_key_labels[i].modulate.a = 0.5 if empty else 1.0
	_skill_mana_labels[i].visible = mana > 0.0
	_skill_mana_labels[i].text = "%d" % int(round(mana))


func _refresh_skills() -> void:
	var two_weapons: bool = GameState.equipment != null and GameState.equipment.is_dual_wielding()
	if two_weapons != _skill_panels[ARM_2].visible:
		_place_skill_slots(two_weapons)
	for i: int in ([0, ARM_2] if two_weapons else [0]):
		var weapon: ItemInstance = _weapon_of(i)
		_set_skill_slot(i, UiTheme.BRASS_BRIGHT if weapon == null else GameEnums.damage_type_color(weapon.base_data.damage_type), "skill_weapon", 0.0)
		if weapon != null:
			_skill_icons[i].texture = PixelArtFactory.get_instance_icon(weapon)
		_skill_mana_labels[i].text = "der." if i == ARM_2 else "izq."
		# Un arma sola en la otra mano ataca con los dos botones
		_skill_mana_labels[i].visible = two_weapons or not _both_buttons()
	_extra_bar.visible = _extra_fits()
	trade_notice.position.y = 252.0 if SkillKeys.extra_enabled() else 262.0
	_set_skill_slot(DASH, UiTheme.BRASS_BRIGHT, "skill_dash", 0.0)
	var st: SkillTreeState = GameState.skill_tree
	for i: int in range(FIRST_SKILL, ARM_2):
		_skill_key_labels[i].text = _slot_key(i)
		_skill_panels[i].visible = not _is_extra(i) or SkillKeys.extra_enabled()
		var node_id: String = st.get_equipped_skill_id(i - FIRST_SKILL) if st != null else ""
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id) if node_id != "" else null
		if node != null:
			_set_skill_slot(i, GameEnums.damage_type_color(node.damage_type), node.icon_id, SkillTuning.paid_cost(node.mana_cost, GameState.get_tag_rank("mana_efficiency")))
		else:
			_set_skill_slot(i, Color.BLACK, "", 0.0)


## Arma que enseña esa casilla; null con los puños.
func _weapon_of(idx: int) -> ItemInstance:
	if GameState.equipment == null:
		return null
	var slot: int = GameState.equipment.attack_slot(GameEnums.EquipSlot.OFF_HAND if idx == ARM_2 else GameEnums.EquipSlot.MAIN_HAND)
	var item: ItemInstance = GameState.equipment.get_item(slot)
	return item if item != null and item.base_data != null else null


func _both_buttons() -> bool:
	return GameState.equipment != null and GameState.equipment.attack_slot(GameEnums.EquipSlot.MAIN_HAND) == GameEnums.EquipSlot.OFF_HAND


func _on_belt_input(event: InputEvent, idx: int) -> void:
	# Con el inventario abierto el cinturón es una zona más del arrastre
	if inventory_panel.visible:
		inventory_panel.slot_input(event, InventoryPanel.BELT, idx, _belt_panels[idx])
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			var item: ItemInstance = _get_inv_item(idx)
			if item != null and item.is_consumable() and GameState.has_method("use_consumable_from_inventory"):
				GameState.use_consumable_from_inventory(idx)
			if idx >= 0 and idx < _belt_panels.size():
				_belt_panels[idx].accept_event()


func _on_skill_slot_input(event: InputEvent, idx: int) -> void:
	if idx < FIRST_SKILL or idx == ARM_2:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var st: SkillTreeState = GameState.skill_tree
			var nid: String = st.get_equipped_skill_id(idx - FIRST_SKILL) if st != null else ""
			if nid == "":
				toggle_skill_tree()
				if idx >= 0 and idx < _skill_panels.size():
					_skill_panels[idx].accept_event()


func _on_belt_hover(idx: int) -> void:
	if item_tooltip == null or inventory_panel.is_dragging():
		return
	var item: ItemInstance = _get_inv_item(idx)
	if item != null:
		var bp: Panel = _belt_panels[idx]
		item_tooltip.show_item(item, bp.global_position + Vector2(12.0, -20.0))


func _hide_item_tooltip() -> void:
	if item_tooltip != null:
		item_tooltip.hide_tooltip()


func _on_skill_hover(idx: int) -> void:
	if idx == 0 or idx == ARM_2:
		var weapon: ItemInstance = _weapon_of(idx)
		var button: String = "clic derecho (o K)" if idx == ARM_2 else ("cualquier clic" if _both_buttons() else "clic izquierdo (o J)")
		var kind: int = GameEnums.DamageType.PHYSICAL if weapon == null else weapon.base_data.damage_type
		var style: int = GameEnums.WeaponAttackStyle.SWING if weapon == null else weapon.base_data.attack_style
		_show_skill_tip(
			"Puños" if weapon == null else weapon.display_name,
			UiTheme.BRASS_BRIGHT if weapon == null else GameEnums.damage_type_color(kind),
			"%s · %s\nAtaca con %s. Mantén pulsado para no parar." % [GameEnums.damage_type_name(kind), GameEnums.attack_style_name(style), button],
			idx
		)
	elif idx == DASH:
		_show_skill_tip("Impulso", UiTheme.TESLA_CYAN, "Esquiva veloz con breve invulnerabilidad.", idx)
	else:
		var st: SkillTreeState = GameState.skill_tree
		var nid: String = st.get_equipped_skill_id(idx - FIRST_SKILL) if st != null else ""
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(nid) if nid != "" else null
		var free_button: bool = idx == FIRST_SKILL and GameState.equipment != null and GameState.equipment.attack_slot(GameEnums.EquipSlot.OFF_HAND) == -1
		# La casilla solo enseña la abreviatura
		var key: String = SkillKeys.long_label(idx - FIRST_SKILL)
		var key_line: String = "" if key == SkillKeys.label(idx - FIRST_SKILL) else "\nTecla: %s" % key
		if node == null:
			_show_skill_tip("Ranura vacía", UiTheme.TEXT_MUTED, "Asigna una habilidad desde Habilidades [T]." + key_line, idx)
		else:
			var rank: int = st.get_rank(node.id)
			var dt_col: Color = GameEnums.damage_type_color(node.damage_type)
			var dt_name: String = GameEnums.damage_type_name(node.damage_type)
			var cost_txt: String = "Sin coste" if node.mana_cost <= 0.0 else "%d maná" % roundi(SkillTuning.paid_cost(node.mana_cost, GameState.get_tag_rank("mana_efficiency")))
			_show_skill_tip(
				"%s  %d/%d" % [node.display_name, rank, node.max_rank],
				dt_col,
				"%s · %.1f s · %s\n%s" % [dt_name, node.cooldown, cost_txt, node.description + ("\nTambién con clic derecho." if free_button else "") + key_line],
				idx
			)


func _show_skill_tip(title_text: String, title_color: Color, body_text: String, idx: int) -> void:
	_hide_buff_tooltip()
	_skill_tip_title.text = title_text
	_skill_tip_title.add_theme_color_override("font_color", title_color)
	_skill_tip_body.text = body_text
	_skill_tip_panel.visible = true
	_skill_tip_panel.reset_size()
	var sp: Vector2 = _skill_panels[idx].global_position
	var min_sz: Vector2 = _skill_tip_panel.get_combined_minimum_size()
	var tx: float = clampf(sp.x - min_sz.x * 0.5 + 14.0, 4.0, 636.0 - min_sz.x)
	var ty: float = clampf((EXTRA_POS.y if _is_extra(idx) else CONSOLE_POS.y) - min_sz.y - 2.0, 4.0, 356.0 - min_sz.y)
	_skill_tip_panel.position = Vector2(roundf(tx), roundf(ty))


func _hide_skill_tooltip() -> void:
	if _skill_tip_panel != null:
		_skill_tip_panel.visible = false


## Zona sensible de la barra de experiencia: margen cómodo sin pisar habilidades ni robar clics.
func xp_hover_rect() -> Rect2:
	if _xp_bar == null:
		return Rect2()
	var r: Rect2 = _xp_bar.get_global_rect()
	return Rect2(r.position.x - 4.0, r.position.y - 3.0, r.size.x + 8.0, r.size.y + 9.0)


func _to_hud_pos(viewport_pos: Vector2) -> Vector2:
	if _root == null:
		return viewport_pos
	return _root.get_global_transform_with_canvas().affine_inverse() * viewport_pos


func _on_window_mouse_exited() -> void:
	_has_mouse_pos = false
	_hide_buff_tooltip()


func _hide_buff_tooltip() -> void:
	if _buff_strip != null:
		_buff_strip.set_hovered(-1)
	if _buff_tooltip != null:
		_buff_tooltip.hide_tooltip()


func _overlay_covers(pos: Vector2) -> bool:
	for c: Control in [minimap_overlay, quest_tracker, trade_notice]:
		if c != null and c.visible and c.modulate.a > 0.5 and c.get_global_rect().has_point(pos):
			return true
	if chat_box != null and chat_box.used_rect().has_point(pos):
		return true
	return false


func _update_buff_and_xp_tooltip() -> void:
	if _buff_tooltip == null:
		return
	if _root != null and _root.is_inside_tree():
		var os_pos: Vector2 = _root.get_local_mouse_position()
		if _last_os_mouse == Vector2(-1000.0, -1000.0):
			_last_os_mouse = os_pos
		elif os_pos.distance_squared_to(_last_os_mouse) > 0.25:
			_last_os_mouse = os_pos
			if Rect2(Vector2.ZERO, BuffTooltip.SCREEN_SIZE).has_point(os_pos):
				_mouse_pos = os_pos
				_has_mouse_pos = true
				_using_gamepad = false

	if _using_gamepad or not _has_mouse_pos or not visible or is_modal_open() or is_typing():
		_hide_buff_tooltip()
		return
	if (_skill_tip_panel != null and _skill_tip_panel.visible) or (item_tooltip != null and item_tooltip.visible):
		_hide_buff_tooltip()
		return
	if not Rect2(Vector2.ZERO, BuffTooltip.SCREEN_SIZE).has_point(_mouse_pos):
		_hide_buff_tooltip()
		return

	_buff_strip.sync()
	var hit: int = _buff_strip.hit_test(_mouse_pos)
	if hit != -1 and not _overlay_covers(_mouse_pos):
		_buff_strip.set_hovered(hit)
		if hit == _BuffStrip.HIT_OVERFLOW:
			var anchor := Rect2(_buff_strip.global_position + _buff_strip.overflow_rect().position, _BuffStrip.OVERFLOW_SIZE)
			_buff_tooltip.show_overflow(_buff_strip.entries.slice(_BuffStrip.MAX_SHOWN), anchor)
		elif hit >= 0 and hit < _buff_strip.entries.size():
			var anchor := Rect2(_buff_strip.global_position + _buff_strip.cell_rect(hit).position, _BuffStrip.CELL)
			_buff_tooltip.show_buff(_buff_strip.entries[hit] as Dictionary, anchor)
		return
	_buff_strip.set_hovered(-1)

	var xp_zone: Rect2 = xp_hover_rect()
	if _xp_bar != null and _xp_bar.is_visible_in_tree() and xp_zone.has_point(_mouse_pos) and not _overlay_covers(_mouse_pos):
		var xp_anchor := Rect2(_mouse_pos.x - 1.0, CONSOLE_POS.y, 2.0, 1.0)
		var avoid: Rect2 = Rect2(EXTRA_POS, Vector2(SkillBarArt.SIZE)) if _extra_bar != null and _extra_bar.visible else Rect2()
		var xp_bonus: float = GameState.computed_stats.xp_gain if GameState.computed_stats != null else 0.0
		var is_max: bool = GameState.xp_to_next <= 0 or ("MAX_LEVEL" in GameState and GameState.level >= int(GameState.get("MAX_LEVEL")))
		_buff_tooltip.show_xp(GameState.level, GameState.xp, GameState.xp_to_next, xp_bonus, xp_anchor, avoid, is_max)
		return

	_buff_tooltip.hide_tooltip()


func _on_return_to_title() -> void:
	SoundManager.play_sfx("ui_click")
	SaveManager.save_current()
	Net.leave_room()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://src/ui/title_screen.tscn")


func _on_toggle_mute_pressed() -> void:
	var is_muted: bool = SoundManager.toggle_mute()
	if settings_panel.visible:
		settings_panel.refresh()
	SoundManager.play_sfx("ui_click")
	_on_toast_message(
		"Sonido silenciado" if is_muted else "Sonido activado",
		Color("#FF94A0") if is_muted else UiTheme.TESLA_CYAN
	)


func _get_inv_item(idx: int) -> ItemInstance:
	if GameState.inventory == null:
		return null
	if GameState.inventory.has_method("get_item"):
		return GameState.inventory.get_item(idx) as ItemInstance
	if "slots" in GameState.inventory and GameState.inventory.slots is Array:
		var arr: Array = GameState.inventory.slots
		if idx >= 0 and idx < arr.size():
			return arr[idx] as ItemInstance
	return null


func _make_icon_btn(glyph_id: String, key: String, tip: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(21.0, 25.0)
	btn.tooltip_text = "%s [%s]" % [tip, key]
	UiTheme.skin_button(btn, UiTheme.ButtonLevel.NORMAL, UiTheme.BRASS_BORDER, 0, 0)
	_art(UiArt.glyph(glyph_id), btn, Vector2(3.0, 2.0))
	var kl: Label = _outlined(6, UiTheme.TEXT_PARCHMENT, key)
	_place(kl, btn, Rect2(0.0, 14.0, 21.0, 8.0))
	btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		callback.call()
	)
	return btn


func _attach_badge(btn: Button) -> Control:
	var b := _Badge.new()
	btn.add_child(b)
	b.position = Vector2(17.0, -2.0)
	return b
