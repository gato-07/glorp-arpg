class_name ZoneTransition
extends CanvasLayer
## Transición de pantalla completa entre zonas. on_covered se llama UNA vez, con la pantalla tapada.
## No muestra rótulo de zona porque el HUD (src/ui/hud.gd) ya despliega su cartel al emitirse zone_changed.

const SHADER: Shader = preload("res://src/ui/zone_transition.gdshader")
const CLOSE_TIME: float = 0.56
const HOLD_PRE_TIME: float = 0.05
const HOLD_POST_TIME: float = 0.11
const REVEAL_TIME: float = 0.56
const MAX_STEP_DELTA: float = 0.05

const MOTIF_BY_ZONE: Dictionary = {
	"hub": 0,
	"overworld": 1,
	"ashen_foundry": 2,
	"crystal_glacier": 3,
	"volt_marsh": 4,
	"bone_clockwork": 5,
	"dungeon_boss": 6,
	"ashfrost_pass": 8,
	"drowned_rails": 9,
	"glass_dunes": 11,
	"amber_hive": 12,
	"endless_archive": 13,
}
const MOTIF_DEATH: int = 7
const MOTIF_CAVE: int = 10

const KIND_INDEX: Dictionary = {
	"portal": 0,
	"waypoint": 1,
	"death": 2,
	"cave": 3,
}

enum _Phase { IDLE, CLOSING, COVERED_PRE, COVERED_POST, REVEALING }

## Fuerza la animación incluso en modo headless (útil en tests).
var force_animation: bool = false

var _backdrop: ColorRect = null
var _material: ShaderMaterial = null
var _emblem: ZoneTransitionEmblem = null

var _phase: int = _Phase.IDLE
var _phase_time: float = 0.0
var _anim_time: float = 0.0
var _progress: float = 0.0
var _pre_frames: int = 0
var _post_frames: int = 0

var _motif: int = 0
var _kind_idx: int = 0
var _origin_uv: Vector2 = Vector2(0.5, 0.5)
var _accent: Color = Color("#F0CA74")

var _on_covered: Callable = Callable()
var _covered_called: bool = false
var _paused_by_us: bool = false


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	_material = ShaderMaterial.new()
	_material.shader = SHADER

	_backdrop = ColorRect.new()
	_backdrop.name = "TransitionBackdrop"
	_backdrop.color = Color.WHITE
	_backdrop.material = _material
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	add_child(_backdrop)

	_emblem = ZoneTransitionEmblem.new()
	_emblem.name = "TransitionEmblem"
	_emblem.visible = false
	add_child(_emblem)


func is_playing() -> bool:
	return _phase != _Phase.IDLE


## kind: "portal", "waypoint" o "death".
func play(target_zone_id: String, kind: String, on_covered: Callable) -> void:
	if is_playing() and not (kind == "death" and _phase == _Phase.REVEALING):
		return

	_play_warp_sfx()

	if DisplayServer.get_name() == "headless" and not force_animation:
		if on_covered.is_valid():
			on_covered.call_deferred()
		return

	_kind_idx = int(KIND_INDEX.get(kind, 0))
	if kind == "death":
		_motif = MOTIF_DEATH
		_accent = Color("#C93444")
		_origin_uv = Vector2(0.5, 0.5)
	elif kind == "cave" or ZoneRegistry.is_cave(target_zone_id):
		_motif = MOTIF_CAVE
		if kind != "waypoint":
			_kind_idx = int(KIND_INDEX["cave"])
		var zinfo_cave: Dictionary = ZoneRegistry.get_zone(target_zone_id)
		_accent = zinfo_cave.get("accent", Color("#8FD8FF")) as Color
		_origin_uv = _sample_player_uv()
	else:
		_motif = int(MOTIF_BY_ZONE.get(target_zone_id, 0))
		var zinfo: Dictionary = ZoneRegistry.get_zone(target_zone_id)
		_accent = zinfo.get("accent", Color("#F0CA74")) as Color
		_origin_uv = _sample_player_uv()

	_on_covered = on_covered
	_covered_called = false
	_phase = _Phase.CLOSING
	_phase_time = 0.0
	_anim_time = 0.0
	_progress = 0.0
	_pre_frames = 0
	_post_frames = 0

	_acquire_pause()
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = true
	_emblem.visible = true
	_sync_visuals()


func _input(event: InputEvent) -> void:
	if not _is_blocking_input():
		return
	if event is InputEventMouseMotion:
		return
	# Dejar pasar la suelta del ratón evita que el jugador quede con el clic trabado
	if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
		return
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _exit_tree() -> void:
	_release_pause()
	_phase = _Phase.IDLE
	_on_covered = Callable()
	_covered_called = false


func _process(delta: float) -> void:
	if _phase == _Phase.IDLE:
		return

	var dt: float = minf(delta, MAX_STEP_DELTA)
	_anim_time += dt

	match _phase:
		_Phase.CLOSING:
			_phase_time += dt
			var t: float = clampf(_phase_time / CLOSE_TIME, 0.0, 1.0)
			_progress = t * t * (3.0 - 2.0 * t)
			if _phase_time >= CLOSE_TIME:
				_progress = 1.0
				_phase = _Phase.COVERED_PRE
				_phase_time = 0.0
				_pre_frames = 0
		_Phase.COVERED_PRE:
			_progress = 1.0
			_pre_frames += 1
			_phase_time += dt
			if _pre_frames >= 2 and _phase_time >= HOLD_PRE_TIME:
				_invoke_on_covered()
				if not is_inside_tree() or _phase == _Phase.IDLE:
					return
				if _motif != 7:
					_origin_uv = _sample_player_uv()
				_phase = _Phase.COVERED_POST
				_phase_time = 0.0
				_post_frames = 0
		_Phase.COVERED_POST:
			_progress = 1.0
			_post_frames += 1
			# El primer fotograma tras load_zone absorbe el pico de carga y dibuja la zona nueva
			if _post_frames > 1:
				_phase_time += dt
			if _post_frames >= 2 and _phase_time >= HOLD_POST_TIME:
				_release_pause()
				_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_phase = _Phase.REVEALING
				_phase_time = 0.0
		_Phase.REVEALING:
			_phase_time += dt
			var t: float = clampf(_phase_time / REVEAL_TIME, 0.0, 1.0)
			_progress = 1.0 - (t * t * (3.0 - 2.0 * t))
			if _phase_time >= REVEAL_TIME:
				_finish()
				return

	_sync_visuals()


func _is_blocking_input() -> bool:
	return _phase == _Phase.CLOSING or _phase == _Phase.COVERED_PRE or _phase == _Phase.COVERED_POST


func _acquire_pause() -> void:
	var tree: SceneTree = get_tree()
	if tree != null and not tree.paused:
		tree.paused = true
		_paused_by_us = true
	else:
		_paused_by_us = false


func _release_pause() -> void:
	if not _paused_by_us:
		return
	_paused_by_us = false
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false


func _invoke_on_covered() -> void:
	if _covered_called:
		return
	_covered_called = true
	var cb: Callable = _on_covered
	_on_covered = Callable()
	if cb.is_valid():
		cb.call()


func _finish() -> void:
	_release_pause()
	_phase = _Phase.IDLE
	_progress = 0.0
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.visible = false
	_emblem.visible = false
	_sync_visuals()


func _play_warp_sfx() -> void:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var sm: Node = tree.root.get_node_or_null("SoundManager")
	if sm != null and sm.has_method("play_sfx"):
		sm.call("play_sfx", "zone_warp", 0.04, -6.0)


func _sample_player_uv() -> Vector2:
	var tree: SceneTree = get_tree()
	if tree == null:
		return Vector2(0.5, 0.5)
	var player: Node2D = tree.get_first_node_in_group("player") as Node2D
	if player == null or not is_instance_valid(player):
		return Vector2(0.5, 0.5)
	var vp: Viewport = get_viewport()
	if vp == null:
		return Vector2(0.5, 0.5)
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return Vector2(0.5, 0.5)
	var screen_pos: Vector2 = player.get_global_transform_with_canvas().origin + Vector2(0.0, -8.0)
	return Vector2(
		clampf(screen_pos.x / vp_size.x, 0.08, 0.92),
		clampf(screen_pos.y / vp_size.y, 0.10, 0.90)
	)


func _shader_phase() -> int:
	if _phase == _Phase.CLOSING:
		return 0
	if _phase == _Phase.REVEALING:
		return 2
	return 1


func _sync_visuals() -> void:
	var sp: int = _shader_phase()
	_material.set_shader_parameter("u_motif", _motif)
	_material.set_shader_parameter("u_kind", _kind_idx)
	_material.set_shader_parameter("u_phase", sp)
	_material.set_shader_parameter("u_progress", _progress)
	_material.set_shader_parameter("u_time", _anim_time)
	_material.set_shader_parameter("u_origin", _origin_uv)
	_material.set_shader_parameter("u_accent", _accent)

	_emblem.motif = _motif
	_emblem.kind = _kind_idx
	_emblem.phase = sp
	_emblem.progress = _progress
	_emblem.anim_time = _anim_time
	_emblem.origin_uv = _origin_uv
	_emblem.accent = _accent
	_emblem.queue_redraw()
