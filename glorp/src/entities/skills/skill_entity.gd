class_name SkillEntity
extends Node2D
## Base de las entidades creadas por habilidades: vida limitada y limpieza al cambiar de zona.

var life: float = 5.0
var elapsed: float = 0.0
## Distinto de 0: es la entidad de ese compañero y aquí solo se dibuja (la mueve SkillGhosts).
var ghost_of: int = 0


func _ready() -> void:
	EventBus.zone_changed.connect(_on_zone_changed)
	LightSources.light_skill(self)
	if ghost_of != 0:
		return
	EventBus.player_died.connect(_on_zone_changed.bind("", ""))
	_start()
	Net.ghosts.track(self)


func _on_zone_changed(_zone_id: String, _zone_name: String) -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if ghost_of != 0:
		elapsed = minf(elapsed + delta, life)
		_ghost_step(delta)
		queue_redraw()
		return
	elapsed += delta
	_step(delta)
	if elapsed >= life and not is_queued_for_deletion():
		_finish()
		queue_free()
	queue_redraw()


## Sobrescribibles
func _start() -> void:
	pass


func _step(_delta: float) -> void:
	pass


func _finish() -> void:
	pass


## Lo único que avanza un fantasma por su cuenta entre dos avisos de su dueño.
func _ghost_step(_delta: float) -> void:
	pass


func enemies_around(center: Vector2, radius: float) -> Array[Node2D]:
	return SkillContext.enemies_in(get_tree(), center, radius)


## Daño de invocación o zona: puede ser crítico, pero no consume efectos de golpe del jugador.
func strike(enemy: Node2D, dmg: float, dmg_type: int, can_crit: bool = true) -> float:
	var stats: ComputedStats = GameState.computed_stats
	var crit: bool = can_crit and randf() < stats.crit_chance
	return float(enemy.call("take_damage", dmg * (stats.crit_multiplier if crit else 1.0), dmg_type, crit, PlayerPassives.SRC_INDIRECT))


## Golpe del jugador aplicado por una entidad: activa Emboscada, Lucidez, Cicuta...
func strike_direct(enemy: Node2D, dmg: float, dmg_type: int, can_crit: bool = true) -> float:
	var stats: ComputedStats = GameState.computed_stats
	var crit: bool = can_crit and randf() < stats.crit_chance
	return float(enemy.call("take_damage", dmg * (stats.crit_multiplier if crit else 1.0), dmg_type, crit))


## Arrastra a un enemigo a la velocidad dada (respeta muros). Los jefes no se mueven.
func drag(enemy: Node2D, vel: Vector2) -> void:
	if not enemy.is_in_group("boss"):
		enemy.set("_knockback", vel)


func world() -> Node:
	return get_tree().get_first_node_in_group("world_root")


func burst(pos: Vector2, color: Color, radius: float) -> void:
	var wr: Node = world()
	if wr != null and wr.has_method("spawn_burst"):
		wr.call("spawn_burst", pos, color, radius)


func shake(strength: float) -> void:
	var wr: Node = world()
	if wr != null and wr.has_method("add_shake"):
		wr.call("add_shake", strength)


func player_node() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


## Quien la lanzó, visto desde este equipo.
func owner_node() -> Node2D:
	return player_node() if ghost_of == 0 else Net.remote(ghost_of)


func draw_shadow(radius: float) -> void:
	flat(1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.0, 0.0, 0.0, 0.36))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Aplasta el dibujo siguiente para la perspectiva 3/4.
func flat(offset_y: float = 0.0) -> void:
	draw_set_transform(Vector2(0.0, offset_y), 0.0, Vector2(1.0, 0.55))


func life_bar(top_y: float, color: Color) -> void:
	var ratio: float = clampf(1.0 - elapsed / maxf(0.1, life), 0.0, 1.0)
	draw_rect(Rect2(-8.0, top_y - 1.0, 16.0, 3.0), Color(0.03, 0.03, 0.06, 0.85))
	draw_rect(Rect2(-7.0, top_y, 14.0 * ratio, 1.0), color)


## Proyectiles enemigos en vuelo dentro de un radio.
static func enemy_projectiles(tree: SceneTree, center: Vector2, radius: float) -> Array[Projectile]:
	var out: Array[Projectile] = []
	var wr: Node = tree.get_first_node_in_group("world_root")
	if wr == null or not wr.has_method("get_effects_layer"):
		return out
	for n: Node in (wr.call("get_effects_layer") as Node).get_children():
		var proj: Projectile = n as Projectile
		if proj != null and not proj.is_from_player() and not proj.is_queued_for_deletion() and proj.global_position.distance_to(center) <= radius:
			out.append(proj)
	return out
