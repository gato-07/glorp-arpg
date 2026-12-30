class_name SkillContext
extends RefCounted
## Todo lo que un handler de habilidad necesita para lanzarse.

const PAD: float = 4.0
const BOSS_PAD: float = 12.0

var player: Player = null
var world: Node = null
var node: SkillNodeDefinition = null
var stats: ComputedStats = null
var rank: int = 1
## Multiplicador del daño: peso de la habilidad (SkillTuning), +25% por rango y bonos de lanzamiento.
var scale: float = 1.0
## Solo los bonos de lanzamiento (p. ej. pago con sangre).
var power: float = 1.0
var origin: Vector2 = Vector2.ZERO
var aim: Vector2 = Vector2.RIGHT
var cursor: Vector2 = Vector2.ZERO
## El handler puede ponerlo a true para que la espera baje a SkillTuning.REFRESH_WAIT.
var refresh_cooldown: bool = false
## Repetición de Proyección del Espíritu: no mueve al héroe ni se vuelve a copiar.
var echo: bool = false
## Segundos que el handler resta a la espera de este lanzamiento.
var cooldown_cut: float = 0.0
## Gesto del héroe (acción de HeroMotion), su duración y el aplastado inicial. "" = lo pone el handler.
var pose: String = "cast"
var pose_time: float = 0.26
var pose_squash: Vector2 = Vector2(0.90, 1.16)


func attr(key: String) -> float:
	return float(stats.attributes.get_attr(key))


## Daño físico medio, con Grito de Guerra y Furia Berserker aplicados.
func phys() -> float:
	return stats.physical_damage * player.get_phys_damage_mult()


## Valor por rango: by_rank([a, b, c]).
func by_rank(values: Array) -> float:
	return float(values[clampi(rank - 1, 0, values.size() - 1)])


func roll_crit() -> bool:
	return randf() < stats.crit_chance


## Daña a todos los enemigos del área y devuelve el daño total.
func hit_area(center: Vector2, radius: float, dmg: float, dmg_type: int, knockback: float = 0.0, can_crit: bool = true) -> float:
	var total: float = 0.0
	Scenery.area(center, radius)
	for enemy: Node2D in enemies_in(player.get_tree(), center, radius):
		if knockback > 0.0 and enemy.has_method("apply_knockback"):
			var push: Vector2 = (enemy.global_position - center).normalized()
			enemy.call("apply_knockback", (push if push != Vector2.ZERO else aim) * knockback)
		total += hit(enemy, dmg, dmg_type, can_crit)
	return total


func hit(enemy: Node2D, dmg: float, dmg_type: int, can_crit: bool = true) -> float:
	var crit: bool = can_crit and roll_crit()
	return float(enemy.call("take_damage", dmg * (stats.crit_multiplier if crit else 1.0), dmg_type, crit))


func leech(amount: float) -> void:
	if amount > 0.0:
		player.apply_leech(amount)


func projectile(dir: Vector2, speed: float, dmg: float, dmg_type: int, sprite_id: String, lifetime: float, piercing: bool, life_leech: float) -> void:
	var crit: bool = roll_crit()
	player.spawn_projectile(origin + dir * 9.0, dir, speed, dmg * (stats.crit_multiplier if crit else 1.0), dmg_type, sprite_id, lifetime, piercing, crit, life_leech)


func burst(pos: Vector2, color: Color, radius: float) -> void:
	if world != null and world.has_method("spawn_burst"):
		world.call("spawn_burst", pos, color, radius)


func shake(strength: float) -> void:
	if world != null and world.has_method("add_shake"):
		world.call("add_shake", strength)


## Movimiento de cámara de quien lanza (pasos de CameraDirector).
func camera(steps: Array[Dictionary]) -> void:
	if world != null and world.has_method("play_camera"):
		world.call("play_camera", steps)


func sfx(id: String, jitter: float = 0.06, volume_db: float = -6.0) -> void:
	SoundManager.play_sfx(id, jitter, volume_db)


## Punto del cursor limitado al alcance y siempre sobre suelo transitable.
func target_point() -> Vector2:
	var offset: Vector2 = (cursor - player.global_position).limit_length(maxf(16.0, node.range_px))
	return player.last_walkable_towards(player.global_position + offset, false)


## Enemigo vivo más cercano al cursor, dentro del alcance desde el jugador.
func enemy_near_cursor(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_score: float = INF
	for enemy: Node2D in enemies_in(player.get_tree(), player.global_position, max_range):
		var score: float = enemy.global_position.distance_to(cursor) * 0.72 + enemy.global_position.distance_to(player.global_position) * 0.28
		if score < best_score:
			best_score = score
			best = enemy
	return best


## Añade una entidad de habilidad al mundo (con Y-sort). Se limpia sola al cambiar de zona.
func deploy(entity: SkillEntity, pos: Vector2, over_everything: bool = false) -> void:
	var parent: Node = player.get_parent()
	if over_everything and world != null and world.has_method("get_effects_layer"):
		parent = world.call("get_effects_layer") as Node
	entity.position = pos
	parent.add_child(entity)


static func is_alive(enemy: Variant) -> bool:
	if not is_instance_valid(enemy):
		return false
	var n: Node2D = enemy as Node2D
	return n != null and not n.is_queued_for_deletion() and n.has_method("take_damage") and float(n.get("hp")) > 0.0


static func enemies_in(tree: SceneTree, center: Vector2, radius: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n: Node in tree.get_nodes_in_group("enemies"):
		if not is_alive(n):
			continue
		var enemy: Node2D = n as Node2D
		if enemy.global_position.distance_to(center) <= radius + (BOSS_PAD if enemy.is_in_group("boss") else PAD):
			out.append(enemy)
	return out


static func nearest_enemy(tree: SceneTree, center: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	for enemy: Node2D in enemies_in(tree, center, radius):
		if best == null or enemy.global_position.distance_squared_to(center) < best.global_position.distance_squared_to(center):
			best = enemy
	return best
