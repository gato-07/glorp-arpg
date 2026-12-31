class_name NpcSpeechStrip
extends Control
## Franja con el rostro del NPC y lo último que ha dicho. Vive dentro de su panel.

const HEIGHT: float = 44.0
const FACE: Rect2 = Rect2(17.0, 10.0, 40.0, 40.0)

var npc_id: String = "merchant"

var _voice: NpcVoice = NpcVoice.new()
var _label: Label
var _time: float = 0.0
var _face_key: int = -1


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
		_label.position = Vector2(56.0, 3.0)
		_label.size = Vector2(maxf(20.0, size.x - 64.0), HEIGHT - 6.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_voice.tick(delta)
	var face: int = int(_time * 8.0) * 2 + int(_voice.talking)
	if face != _face_key:
		_face_key = face
		queue_redraw()


func _draw() -> void:
	var col: Color = accent(npc_id)
	var iron: Array[Color] = MenuFrameArt.IRON
	var brass: Array[Color] = MenuFrameArt.BRASS
	# Pozo de hierro con filete del personaje
	draw_rect(Rect2(0.0, 0.0, size.x, HEIGHT), MenuFrameArt.INK)
	draw_rect(Rect2(1.0, 1.0, size.x - 2.0, HEIGHT - 2.0), iron[2])
	draw_rect(Rect2(1.0, HEIGHT - 2.0, size.x - 2.0, 1.0), iron[3])
	draw_rect(Rect2(2.0, 2.0, size.x - 4.0, HEIGHT - 4.0), MenuFrameArt.NIGHT[0].lerp(col, 0.05))
	draw_rect(Rect2(48.0, 4.0, size.x - 54.0, 1.0), Color(col, 0.30))
	draw_rect(Rect2(48.0, HEIGHT - 5.0, size.x - 54.0, 1.0), Color(col, 0.30))
	for y: float in [3.0, HEIGHT - 5.0]:
		draw_rect(Rect2(size.x - 5.0, y, 2.0, 2.0), brass[2])
		draw_rect(Rect2(size.x - 5.0, y, 1.0, 1.0), brass[4])
	# Retrato encastrado en latón
	draw_rect(Rect2(0.0, 0.0, 44.0, HEIGHT), MenuFrameArt.INK)
	draw_rect(Rect2(1.0, 1.0, 42.0, HEIGHT - 2.0), brass[1])
	draw_rect(Rect2(1.0, 1.0, 42.0, 1.0), brass[3])
	draw_rect(Rect2(1.0, 1.0, 1.0, HEIGHT - 2.0), brass[3])
	draw_texture_rect_region(NpcArt.get_portrait(npc_id, int(_time * 8.0), _voice.talking), Rect2(2.0, 2.0, 40.0, 40.0), FACE)
	# Pico hacia el texto
	for i: int in range(5):
		draw_rect(Rect2(44.0 + float(i), 18.0 + float(i), 1.0, 9.0 - float(i) * 2.0), brass[2] if i < 4 else col)
