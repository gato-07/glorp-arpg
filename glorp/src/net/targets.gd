class_name Targets
extends RefCounted
## A quién persigue un enemigo. Sin sala, siempre al jugador; en una sala, el anfitrión elige al
## más cercano que se deje ver.

## Ventaja del objetivo actual (px), para que no cambie de presa a cada paso.
const LOYALTY: float = 36.0
## Quien tenga a otro jugador así de encima se olvida un momento de quien le pegó desde lejos.
const IN_FACE: float = 40.0


## grudge: el jugador que lo hirió. Va a por él aunque haya otro más cerca, mientras se deje ver.
static func pick(from: Node2D, current: Variant = null, grudge: Node2D = null) -> Node2D:
	var me: Node2D = local(from.get_tree())
	if not Net.is_host():
		return me
	var best: Node2D = me
	var best_d: float = _cost(from, me, current) if me != null else INF
	for r: RemotePlayer in Net.remotes():
		var d: float = _cost(from, r, current)
		if d < best_d:
			best_d = d
			best = r
	if grudge != null and best != grudge and not bool(grudge.call("is_stealthed")) and from.global_position.distance_to(best.global_position) > IN_FACE:
		return grudge
	return best


## El jugador de ese equipo tal como se ve aquí; null si ya no está.
static func of_peer(tree: SceneTree, peer_id: int) -> Node2D:
	return local(tree) if peer_id == Net.my_id() else Net.remote(peer_id)


static func _cost(from: Node2D, who: Node2D, current: Variant) -> float:
	var d: float = from.global_position.distance_to(who.global_position)
	if is_same(who, current):
		d -= LOYALTY
	return d + (100000.0 if bool(who.call("is_stealthed")) else 0.0)


## El jugador de este equipo. Los peligros del suelo y los proyectiles los juzga cada uno para sí.
static func local(tree: SceneTree) -> Node2D:
	return tree.get_first_node_in_group("player") as Node2D


## Distancia al cuadrado del jugador más cercano.
static func nearest_sq(tree: SceneTree, at: Vector2) -> float:
	var me: Node2D = local(tree)
	var best: float = at.distance_squared_to(me.global_position) if me != null else INF
	if Net.is_host():
		for r: RemotePlayer in Net.remotes():
			best = minf(best, at.distance_squared_to(r.global_position))
	return best
