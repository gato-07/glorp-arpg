class_name UnderPaint
extends Node2D
## Capa de suelo de una entidad arcana: se pinta bajo los personajes llamando a
## draw_under(lienzo) del padre, a 20 fotogramas por segundo.

var _clock: float = 0.0


static func attach(owner_node: Node2D) -> void:
	var under := UnderPaint.new()
	under.z_as_relative = false
	under.z_index = -1
	owner_node.add_child(under)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.05:
		_clock = 0.0
		queue_redraw()


func _draw() -> void:
	get_parent().call("draw_under", self)
