class_name Scenery
extends RefCounted
## Lo que un golpe le hace al sitio: rompe objetos (BreakableField) y sacude o corta el follaje
## (FoliageField). Punto único al que llaman los ataques del jugador local. No busca enemigos ni les
## hace nada; sin mundo cargado no hace nada.

static var breakables: BreakableField = null
static var foliage: FoliageField = null


## Golpe en redondo.
static func area(center: Vector2, radius: float) -> void:
	if is_instance_valid(breakables):
		breakables.hit_area(center, radius)
	if is_instance_valid(foliage):
		foliage.cut(center, radius)


## Tajo hacia `aim`: medio círculo, más lo que se tenga pegado.
static func swing(center: Vector2, aim: Vector2, radius: float) -> void:
	if is_instance_valid(breakables):
		breakables.hit_area(center, radius, aim)
	if is_instance_valid(foliage):
		foliage.cut(center, radius, aim)


## Estocadas, rayos y embestidas.
static func line(from: Vector2, to: Vector2, half: float) -> void:
	if is_instance_valid(breakables):
		breakables.hit_line(from, to, half)
	if is_instance_valid(foliage):
		foliage.cut_line(from, to, half)


## Un disparo que pasa. Verdadero si ha dado contra un objeto entero que no estuviera en `seen`.
## `mute`: el de un compañero, que se para igual pero no rompe (eso lo dice su equipo).
static func shot(at: Vector2, radius: float, seen: Dictionary, mute: bool) -> bool:
	return is_instance_valid(breakables) and breakables.hit_shot(at, radius, seen, mute)


## Aire de algo que pasa volando.
static func breeze(at: Vector2, dir: Vector2) -> void:
	if is_instance_valid(foliage):
		foliage.breeze(at, dir)


## Onda contra el suelo: agita y levanta lo que haya, sin cortar ni romper.
static func thump(at: Vector2, radius: float) -> void:
	if is_instance_valid(foliage):
		foliage.thump(at, radius)
