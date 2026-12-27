class_name TownPortal
extends PlaceNode
## Portal azul entre el Bastión y el punto exacto donde se abrió.

var target_zone: String = "hub"


func setup(p_target: String) -> void:
	target_zone = p_target
	accent = Color("#6CB8FF")
	frames = PoiArt.portal_frames()
	fps = 9.0
	halo = 17.0
	title = "Portal al Bastión" if p_target == "hub" else "Portal a " + ZoneRegistry.short_name(p_target)


func _ready() -> void:
	super()
	add_to_group("town_portal")


func prompt_text(_player: Node2D) -> String:
	return "[E] Cruzar"


func activate(_player: Node2D) -> void:
	SoundManager.play_sfx("portal", 0.05, -6.5)
	EventBus.zone_transition_requested.emit(target_zone, Expedition.PORTAL_TAG)
