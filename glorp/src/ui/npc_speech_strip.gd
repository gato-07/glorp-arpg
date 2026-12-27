class_name NpcSpeechStrip
extends Control
## Franja con el rostro del NPC y lo último que ha dicho. Vive dentro de su panel.

const HEIGHT: float = 44.0
const FACE: Rect2 = Rect2(16.0, 9.0, 42.0, 42.0)

var npc_id: String = "merchant"

var _voice: NpcVoice = NpcVoice.new()
var _label: Label
var _time: float = 0.0


func _init(p_npc_id: String = "merchant") -> void:
	npc_id = p_npc_id
	custom_minimum_size = Vector2(0.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.clip_text = true
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_constant_override("line_spacing", 0)
	_label.add_theme_color_override("font_color", accent(npc_id).lerp(UiTheme.TEXT_PARCHMENT, 0.72))
	add_child(_label)


const ACCENTS: Dictionary = {
	NpcDialogue.MERCHANT: Color("#c99bff"),
	NpcDialogue.TRAINER: Color("#7fe0b0"),
	NpcDialogue.COOK: Color("#d8caa0"),
	NpcDialogue.JUAN: Color("#f0a868"),
}


static func accent(p_npc_id: String) -> Color:
	return ACCENTS.get(p_npc_id, ACCENTS[NpcDialogue.MERCHANT]) as Color


func say(text: String) -> void:
	if text != "":
		_voice.start(npc_id, _label, text)


func hush() -> void:
	_voice.finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _label != null:
		_label.position = Vector2(54.0, 2.0)
		_label.size = Vector2(maxf(20.0, size.x - 58.0), HEIGHT - 4.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_voice.tick(delta)
	queue_redraw()


func _draw() -> void:
	var col: Color = accent(npc_id)
	draw_rect(Rect2(0.0, 0.0, size.x, HEIGHT), Color(0.02, 0.02, 0.04, 0.55))
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, HEIGHT - 1.0), Color(col, 0.35), false, 1.0)
	draw_texture_rect_region(NpcArt.get_portrait(npc_id, int(_time * 8.0), _voice.talking), Rect2(1.0, 1.0, 42.0, 42.0), FACE)
	draw_rect(Rect2(43.0, 1.0, 1.0, 42.0), Color(col, 0.6))
	draw_colored_polygon(PackedVector2Array([Vector2(44.0, 18.0), Vector2(50.0, 22.0), Vector2(44.0, 26.0)]), Color(col, 0.6))
