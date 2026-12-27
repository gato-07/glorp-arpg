class_name RemotePlayer
extends Node2D
## Un compañero de la sala: dibuja la postura que manda su dueño. No simula nada; en el anfitrión,
## además, los enemigos lo persiguen y sus golpes se le reenvían.

## Posiciones dentro del paquete de postura (lo escribe Player.net_pose).
const ANIM: int = 2
const FRAME: int = 3
const FLAGS: int = 4
const BODY: int = 5     ## x, y, giro, escala x, escala y
const TINT: int = 10    ## r, g, b, a
const MAIN: int = 14    ## x, y, giro, espejo, pivote x, pivote y
const OFF: int = 20
const WHIRL: int = 26   ## ángulo, radio
const HP: int = 28
const SIZE: int = 29

const F_FLIP: int = 1
const F_HIDDEN: int = 2
const F_DOWN: int = 4
const F_WHIRL: int = 8
const F_WARCRY: int = 16
const F_SHIELD: int = 32
const F_DASH: int = 64
const F_PULL: int = 128
const F_MAIN_BEHIND: int = 256
const F_SEATED: int = 512
## Lejos de cualquier mapa: una posición así es basura.
const FAR: float = 20000.0

var peer_id: int = 0

var _sprite: Sprite2D = null
var _main: Sprite2D = null
var _off: Sprite2D = null
var _trail: HeroTrail = null
var _label: Label = null
var _prompt: PanelContainer = null
var _anims: Dictionary = {}
var _anim_names: Array = []
var _look: Dictionary = {}
var _pose := PackedFloat32Array()
var _before := PackedFloat32Array()
var _glide := Glide.new()
var _time: float = 0.0
var _echo_left: float = 0.0
var _echo_color: Color = Color.WHITE


static func is_valid_pose(data: PackedFloat32Array) -> bool:
	if data.size() != SIZE:
		return false
	for v: float in data:
		if not is_finite(v) or absf(v) > FAR:
			return false
	return true


func _ready() -> void:
	add_to_group("remote_players")
	_trail = HeroTrail.new()
	add_child(_trail)
	_sprite = _make_sprite()
	_off = _make_sprite()
	_main = _make_sprite()
	_main.z_index = 1
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.z_index = 24
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	_label.add_theme_constant_override("outline_size", 3)
	_label.size = Vector2(100.0, 10.0)
	_label.position = Vector2(-50.0, 4.0)
	add_child(_label)


func _make_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


## Aviso sobre la cabeza («[E] Comerciar con Ana»); "" lo quita.
func show_prompt(text: String) -> void:
	if text == "":
		if _prompt != null:
			_prompt.visible = false
		return
	if _prompt == null:
		_prompt = PanelContainer.new()
		_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt.z_index = 26
		var box: StyleBoxFlat = UiTheme.make_slot_style(Color("#42F5E6"), Color(0.05, 0.05, 0.10, 0.90))
		box.content_margin_left = 4.0
		box.content_margin_right = 4.0
		box.content_margin_top = 1.0
		box.content_margin_bottom = 1.0
		_prompt.add_theme_stylebox_override("panel", box)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", Color("#EAFDFB"))
		_prompt.add_child(lbl)
		add_child(_prompt)
	var shown: Label = _prompt.get_child(0) as Label
	if shown.text != text or not _prompt.visible:
		shown.text = text
		_prompt.visible = true
		_prompt.reset_size()
		var sz: Vector2 = _prompt.get_combined_minimum_size()
		_prompt.position = Vector2(-roundf(sz.x * 0.5), -40.0 - sz.y)


## Nombre, color, apariencia y armas. Solo reconstruye lo que cambió.
func dress(member: Dictionary, color: Color) -> void:
	_label.text = "%s · %d" % [member["name"], member["level"]]
	_label.add_theme_color_override("font_color", color)
	var appearance: Dictionary = member["appearance"]
	if _look.get("appearance") != appearance:
		_anims.clear()
		for anim: String in HeroMotion.ANIMS:
			_anims[anim] = PixelArtFactory.get_hero_frames(appearance, anim)
		for anim: String in HeroMotion.ACTIONS:
			_anims[anim + "_run"] = PixelArtFactory.get_hero_frames(appearance, anim + "_run")
		_anim_names = _anims.keys()
		_echo_color = HeroArt.option_swatch("eyes", int(appearance.get("eyes", 0)))
	if _look.get("items") != member["items"]:
		var items: Array = member["items"]
		_wield(_main, items[0] as Dictionary, true)
		_wield(_off, items[1] as Dictionary, false)
	_look = {"appearance": appearance.duplicate(), "items": (member["items"] as Array).duplicate(true)}


func _wield(spr: Sprite2D, look: Dictionary, main: bool) -> void:
	var item: ItemInstance = ItemInstance.from_dict(look) if not look.is_empty() else null
	spr.texture = PixelArtFactory.get_instance_icon(item) if item != null else null
	if item == null:
		return
	var weapon: bool = item.base_data.category == GameEnums.ItemCategory.WEAPON and item.base_data.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
	var s: float = Player.off_hand_scale(weapon)
	if main:
		s = Player.main_hand_scale(item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND)
	spr.scale = Vector2(s, s)


func apply_pose(data: PackedFloat32Array) -> void:
	_before = _pose if _pose.size() == SIZE else data
	_pose = data
	_glide.push(Vector2(data[0], data[1]))
	if not is_node_ready():
		return
	global_position = _glide.at


func _flag(bit: int) -> bool:
	return _pose.size() == SIZE and (int(_pose[FLAGS]) & bit) != 0


func _process(delta: float) -> void:
	if _pose.size() != SIZE or _anims.is_empty():
		return
	_time += delta
	global_position = _glide.step(delta)
	var frames: Array = _anims[_anim_names[clampi(int(_pose[ANIM]), 0, _anim_names.size() - 1)]]
	if frames.is_empty():
		return
	var tex: Texture2D = frames[clampi(int(_pose[FRAME]), 0, frames.size() - 1)] as Texture2D
	_sprite.texture = tex
	_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)
	_sprite.flip_h = _flag(F_FLIP)
	_sprite.position = Vector2(_pose[BODY], _pose[BODY + 1])
	_sprite.rotation = _pose[BODY + 2]
	_sprite.scale = Vector2(_pose[BODY + 3], _pose[BODY + 4])
	var tint := Color(_pose[TINT], _pose[TINT + 1], _pose[TINT + 2], _pose[TINT + 3])
	_sprite.modulate = tint
	_place_weapon(_main, MAIN, tint)
	_place_weapon(_off, OFF, tint)
	_main.z_index = 0 if _flag(F_MAIN_BEHIND) else 1
	_label.modulate.a = 0.45 if _flag(F_HIDDEN) else 1.0
	if _flag(F_DASH):
		_echo_left -= delta
		if _echo_left <= 0.0:
			_echo_left = 0.035
			_trail.echo(tex, global_position + _sprite.position, _sprite.flip_h, _echo_color)
	queue_redraw()


func _place_weapon(spr: Sprite2D, at: int, tint: Color) -> void:
	spr.visible = spr.texture != null and not _flag(F_SEATED)
	if not spr.visible:
		return
	var same_side: bool = is_equal_approx(_before[at + 3], _pose[at + 3])
	var u: float = _glide.progress() if same_side else 1.0
	spr.position = Vector2(_before[at], _before[at + 1]).lerp(Vector2(_pose[at], _pose[at + 1]), u)
	spr.rotation = lerp_angle(_before[at + 2], _pose[at + 2], u)
	spr.flip_h = _pose[at + 3] > 0.5
	spr.offset = Vector2(_pose[at + 4], _pose[at + 5])
	spr.modulate = tint


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _flag(F_WARCRY):
		Player.draw_warcry(self, _time, 1.0)
	if _flag(F_WHIRL):
		OrcSkills.draw_whirlwind(self, clampf(_pose[WHIRL + 1], 0.0, 200.0), _pose[WHIRL], _time, _flag(F_PULL))
	if _flag(F_SHIELD):
		Player.draw_shield(self, _time)


# --- Lo que consultan enemigos, efectos y fantasmas ------------------------------------

func is_stealthed() -> bool:
	return _flag(F_HIDDEN) or _flag(F_DOWN)


func is_down() -> bool:
	return _flag(F_DOWN)


func current_texture() -> Texture2D:
	return _sprite.texture if _sprite != null else null


func appearance() -> Dictionary:
	return _look.get("appearance", {})


## Primer cuadro de su clon de sombra.
func shadow_texture() -> Texture2D:
	return PixelArtFactory.get_shadow_frames(appearance(), "idle")[0]


func is_facing_left() -> bool:
	return _flag(F_FLIP)


## Un golpe del enemigo: lo resuelve su dueño, con sus defensas.
func receive_damage(raw_amount: float, damage_type: int) -> void:
	Net.world.hurt_peer(peer_id, raw_amount, damage_type)
