class_name HeroPose
extends RefCounted
## Postura de un frame. Distancias en píxeles; x positiva hacia delante, y positiva hacia abajo.

enum Eyes { OPEN, SHUT, PAIN }

var body: int = 0            ## Baja (+) o sube (-) torso y cabeza; las piernas se adaptan
var lean: int = 0            ## Adelanta el torso
var head: Vector2i = Vector2i.ZERO
var foot_back: Vector2i = Vector2i.ZERO
var foot_front: Vector2i = Vector2i.ZERO
var hand_back: Vector2i = Vector2i(-2, 5)   ## Relativa a su hombro
var hand_front: Vector2i = Vector2i(2, 5)
var sway: float = 0.0        ## Desplazamiento del bajo de capa, falda y pelo (- = hacia atrás)
var lift: float = 0.0        ## Cuánto se eleva el vuelo de la capa
var hair: int = 0
var eyes: int = Eyes.OPEN
var charge: int = 0          ## 0 nada; 1..3 chispas de conjuro
var kneel: bool = false
var sit: bool = false        ## Sentado en un taburete bajo
var turn: int = 0            ## 1 = tumbado
var drop: int = 0            ## Con turn: altura sobre el suelo
var wind: bool = false
var strike: bool = false     ## Frame exacto de contacto/impacto de una acción
var time: float = 0.1        ## Duración relativa


static func make(props: Dictionary) -> HeroPose:
	var p := HeroPose.new()
	for k: String in props:
		p.set(k, props[k])
	return p
