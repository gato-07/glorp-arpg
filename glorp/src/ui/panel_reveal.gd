class_name PanelReveal
extends RefCounted
## Entrada corta de un panel. Es solo visual: `visible`, `position` y los clics valen desde el primer cuadro.

const TIME: float = 0.13
const RISE: float = 7.0
const META: StringName = &"panel_reveal"


static func play(p: Control) -> void:
	stop(p)
	if not p.is_visible_in_tree() or p.scale != Vector2.ONE or p.modulate.a < 1.0:
		return # ya trae su propia entrada (Códice, diálogo)
	p.offset_transform_enabled = true
	p.offset_transform_visual_only = true
	p.offset_transform_position = Vector2(0.0, RISE)
	p.modulate.a = 0.0
	var tw: Tween = p.create_tween().set_parallel(true)
	tw.tween_method(_shift.bind(p), RISE, 0.0, TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, TIME * 0.8)
	tw.chain().tween_callback(stop.bind(p))
	p.set_meta(META, tw)


## Lo deja en su sitio y opaco, esté como esté.
static func stop(p: Control) -> void:
	if not p.has_meta(META):
		return
	(p.get_meta(META) as Tween).kill()
	p.remove_meta(META)
	p.offset_transform_position = Vector2.ZERO
	p.offset_transform_enabled = false
	p.modulate.a = 1.0


# Pasos de píxel entero: sin texto borroso.
static func _shift(y: float, p: Control) -> void:
	p.offset_transform_position = Vector2(0.0, roundf(y))
