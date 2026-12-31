class_name Projectile
extends Area2D

## Tramo máximo sin comprobar choques; menor que el radio de un enemigo o media casilla.
const MAX_STEP: float = 6.0
const BOSS_LIFE: float = 2.5
## El choque contra la piedra: solo cerca del jugador y sin que una ráfaga suene a granizo.
const WALL_HEAR: float = 260.0
const WALL_GAP_MS: int = 70

static var _last_wall_ms: int = -WALL_GAP_MS

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 180.0
var _damage: float = 10.0
var _damage_type: int = GameEnums.DamageType.PHYSICAL
var _from_player: bool = true
var _sprite_id: String = "proj_wave"
var _lifetime: float = 1.6
var _time_scale: float = 1.0
var _piercing: bool = false
var _hit_ids: Dictionary = {}
var _elapsed: float = 0.0
var _is_crit: bool = false
var _life_leech: float = 0.0
var _spin_speed: float = 0.0
var _is_boomerang: bool = false
var _boomerang_owner: Node2D = null
var _return_after: float = 0.38
var _returning: bool = false
var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _configured: bool = false
var _has_texture: bool = false
var _lit: bool = false
## Color de su luz; transparente = el de su tipo de daño. Se pone antes de setup().
var light_tone: Color = Color.TRANSPARENT
## Firma del arma que lo lanza (WeaponFlair.code_of); 0 = ninguna. Se pone con wear(), antes de setup().
var flair: int = 0
## Cómo golpea esa arma (AttackSound.blow_of); "" = habilidad o aparato.
var _blow: String = ""
## Disparo enemigo con el aspecto de su zona: [dibujo, color]. No cambia vuelo ni tamaño. Los de los
## jefes conservan el suyo: se les reconoce porque duran más.
var _look: Array = []
var _of_boss: bool = false
var world_zone: RefCounted = null
var hit_source: int = PlayerPassives.SRC_DIRECT
## Número de disparo en la sala (0 = sin anunciar).
var net_shot: int = 0
## El disparo de un compañero: vuela y se apaga igual, pero no hace nada a nadie.
var ghost: bool = false
## Empuje que se suma al fijo del golpe, y radio en el que la bola de cañón salpica media potencia.
var push: float = 0.0
var blast_radius: float = 0.0
var _origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	z_index = 22
	_ensure_nodes()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if _configured:
		_apply_setup()


func setup(
	origin: Vector2,
	dir: Vector2,
	speed: float,
	dmg: float,
	dmg_type: int,
	from_player: bool,
	sprite_id: String,
	lifetime: float = 1.6,
	piercing: bool = false
) -> void:
	global_position = origin
	_origin = origin
	_dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	_speed = tuned_speed_for(speed, from_player, sprite_id)
	_time_scale = speed / _speed if _speed > 0.0 else 1.0
	_damage = dmg
	_damage_type = dmg_type
	_from_player = from_player
	_sprite_id = sprite_id
	_of_boss = not from_player and lifetime >= BOSS_LIFE
	_lifetime = maxf(0.05, lifetime * _time_scale) # mismo alcance que pidió quien dispara
	_piercing = piercing
	_elapsed = 0.0
	_hit_ids.clear()
	_is_boomerang = false
	_boomerang_owner = null
	_return_after = 0.38
	_returning = false
	if sprite_id == "proj_shuriken" or sprite_id == "proj_boomerang":
		_spin_speed = 16.0
	elif sprite_id == "proj_void":
		_spin_speed = 6.0
	else:
		_spin_speed = 0.0
	rotation = _dir.angle() if _spin_speed == 0.0 else 0.0
	if _sprite != null:
		_sprite.rotation = 0.0
	_configured = true
	if is_node_ready():
		_ensure_nodes()
		_apply_setup()


static func tuned_speed_for(raw: float, from_player: bool, sprite_id: String) -> float:
	var stats: ComputedStats = GameState.computed_stats
	var tier: int = ZoneRegistry.tier_of(GameState.current_zone_id)
	return ProjectileTuning.tuned_speed(raw, from_player, sprite_id, tier, stats.move_speed if stats != null else ProjectileTuning.PLAYER_BASE_SPEED)


## Firma del arma que lo lanza: dibujo, rastro, impacto y luz. No cambia vuelo ni choques.
func wear(code: int) -> void:
	flair = code
	_blow = ""
	if code != 0:
		var f: WeaponFlair = WeaponFlair.of(code)
		light_tone = f.ink[1]
		_blow = AttackSound.blow_of(WeaponFamily.of(ItemDatabase.get_item_data(f.id)))


func _flair() -> WeaponFlair:
	return WeaponFlair.of(flair) if flair != 0 else null


func configure_player_bonus(is_crit: bool, life_leech: float) -> void:
	_is_crit = is_crit
	_life_leech = life_leech


func is_from_player() -> bool:
	return _from_player


func configure_boomerang(owner_node: Node2D, return_after: float = 0.38) -> void:
	_is_boomerang = true
	_boomerang_owner = owner_node
	_return_after = maxf(0.10, return_after * _time_scale)
	_returning = false
	_piercing = true
	_spin_speed = 16.0
	rotation = 0.0
	_lifetime = maxf(_lifetime, return_after * 3.5 + 0.6)


## Lo que necesita un compañero para verlo volar. El orden lo valida NetFx.
func net_write() -> Array:
	return [net_shot, global_position, _dir, _speed, _damage_type, _sprite_id, _lifetime, _piercing]


## Lo que se le añade justo después de lanzarlo: vuelta de boomerang, piel arcana y firma del arma.
func net_write_extras() -> Array:
	var kind: String = ""
	var skilled: bool = false
	for child: Node in get_children():
		if child is ArcaneSkin:
			kind = (child as ArcaneSkin).kind
			skilled = (child as ArcaneSkin).mastered
	return [_return_after if _is_boomerang else -1.0, kind, skilled, flair]


func net_read(a: Array, thrower: Node2D) -> void:
	ghost = true
	net_shot = a[0]
	wear(a[11])
	setup(a[1], a[2], 100.0, 0.0, a[4], true, a[5], 1.0, a[7])
	if a[8] >= 0.0:
		configure_boomerang(thrower)
		_return_after = a[8]
	_speed = clampf(a[3], 1.0, 1200.0)
	_lifetime = clampf(a[6], 0.05, 6.0)


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)
	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 5.0
		_collision.shape = shape
		add_child(_collision)


func _apply_setup() -> void:
	_look = [] if _from_player or _of_boss else FoeLooks.shot_for(_sprite_id, GameState.current_zone_id)
	if not _lit:
		_lit = true
		LightSources.light_shot(self, _light_id(), _damage_type)
	collision_layer = 0
	if _from_player:
		collision_mask = 1 | 4
	else:
		collision_mask = 1 | 2
	monitoring = true
	monitorable = false

	if _collision != null and _collision.shape is CircleShape2D:
		var circle: CircleShape2D = _collision.shape as CircleShape2D
		if _sprite_id == "proj_wave":
			circle.radius = 7.0
		elif _sprite_id == "proj_boomerang":
			circle.radius = 6.0
		elif _sprite_id == "proj_shuriken":
			circle.radius = 5.0
		elif _sprite_id == "proj_void":
			circle.radius = 4.5
		elif _sprite_id == "proj_pellet":
			circle.radius = 3.0
		elif _sprite_id == "proj_cannonball":
			circle.radius = 6.0
		else:
			circle.radius = 4.0

	_has_texture = false
	if _sprite != null:
		var tex: Texture2D = null if FirearmFx.draws(_sprite_id) else PixelArtFactory.get_sprite(_sprite_id if _look.is_empty() else str(_look[0]))
		if flair != 0 and tex != null:
			var own: Texture2D = FlairArt.shot_texture(_flair())
			tex = own if own != null else tex
		_sprite.visible = tex != null
		if tex != null:
			_sprite.texture = tex
			_has_texture = true
	if ProjectileTuning.is_bullet(_sprite_id):
		FirearmFx.muzzle(get_parent(), global_position, _dir, _sprite_id, _damage_type, _flair())
	queue_redraw()


# El dibujo que se ve es el que alumbra.
func _light_id() -> String:
	return _sprite_id if _look.is_empty() else str(_look[0])


func _draw() -> void:
	if flair != 0:
		# En las que giran el nodo no se orienta: atrás es lo contrario del vuelo
		var back: Vector2 = Vector2.LEFT if _spin_speed == 0.0 else -_dir
		FlairArt.trail(self, _flair(), back, Vector2.UP.rotated(-rotation), _origin.distance_to(global_position) if not _returning else 99.0, _elapsed, 4.0 if ProjectileTuning.is_bullet(_sprite_id) else 7.0)
	if FirearmFx.draws(_sprite_id):
		FirearmFx.draw_shot(self, _sprite_id, _damage_type, _origin.distance_to(global_position), _elapsed, _flair())
		return
	if flair != 0 and _has_texture:
		return # su dibujo ya lleva borde y color
	var col: Color = GameEnums.damage_type_color(_damage_type) if _look.is_empty() else _look[1] as Color
	var glow_col: Color = Color(col.r, col.g, col.b, 0.35)
	if _has_texture:
		draw_circle(Vector2.ZERO, 6.0, glow_col)
	else:
		draw_circle(Vector2.ZERO, 5.0, glow_col)
		draw_circle(Vector2.ZERO, 3.0, col)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _lifetime:
		_impact(false)
		return
	if flair != 0 or FirearmFx.draws(_sprite_id):
		queue_redraw() # la estela crece y el humo se mueve

	if _is_boomerang:
		if not _returning and _elapsed >= _return_after:
			_returning = true
			_hit_ids.clear()
		if _returning and _boomerang_owner != null and is_instance_valid(_boomerang_owner):
			var owner_pos: Vector2 = _boomerang_owner.global_position + Vector2(0.0, -6.0)
			var to_owner: Vector2 = owner_pos - global_position
			var dist_to_owner: float = to_owner.length()
			if dist_to_owner <= 12.0:
				if flair != 0 and not ghost:
					SoundManager.play_sfx("boomerang_catch", 0.06, -8.0)
				queue_free()
				return
			var desired_dir: Vector2 = to_owner / dist_to_owner
			var turn_weight: float = clampf(delta * 14.0 + (_elapsed - _return_after) * 0.25, 0.0, 1.0)
			_dir = _dir.lerp(desired_dir, turn_weight).normalized()
			if _dir.length_squared() < 0.0001:
				_dir = desired_dir

	var move_speed: float = _speed * (1.18 if (_is_boomerang and _returning) else 1.0)
	if not _advance(_dir * move_speed * delta):
		return
	Scenery.breeze(global_position, _dir)
	if _spin_speed != 0.0 and _sprite != null:
		_sprite.rotation += _spin_speed * delta
	else:
		rotation = _dir.angle()


# Avanza en tramos cortos para no saltarse muros ni cuerpos entre fotogramas. Devuelve false si el
# proyectil se acabó por el camino.
func _advance(motion: Vector2) -> bool:
	var steps: int = maxi(1, ceili(motion.length() / MAX_STEP))
	for i: int in range(steps):
		var going_back: bool = _returning
		global_position += motion / float(steps)
		if i < steps - 1:
			_touch_bodies()
		if _from_player and _collision != null and Scenery.shot(global_position, (_collision.shape as CircleShape2D).radius, _hit_ids, ghost):
			_struck()
		if is_queued_for_deletion():
			return false
		if world_zone != null and _is_blocked_by_zone(global_position):
			if not _is_boomerang:
				_wall_sound()
				_impact(true)
				return false
			_bounce_back()
		if _returning != going_back:
			break # rebotó: el resto del tramo iba hacia el muro
	return true


# Ha dado a un cuerpo: salta la chispa y, si no atraviesa, se acaba.
func _struck() -> void:
	if not _piercing:
		_impact(true)
	else:
		_spark()


# Un arma del jugador da contra la piedra. La bala de cañón ya estalla.
func _wall_sound() -> void:
	if flair == 0 or ghost or blast_radius > 0.0:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_wall_ms < WALL_GAP_MS:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null or player.global_position.distance_to(global_position) > WALL_HEAR:
		return
	_last_wall_ms = now
	SoundManager.play_sfx("imp_wall", 0.10, -10.0)


# Impacto a la vista. Las balas llevan el suyo; el resto de armas, la marca de su firma.
func _spark() -> void:
	if ProjectileTuning.is_bullet(_sprite_id):
		FirearmFx.impact(get_parent(), global_position, _dir, _sprite_id, _damage_type, _flair(), (flair & WeaponFlair.CRIT) != 0)
	if flair != 0 and (not ProjectileTuning.is_bullet(_sprite_id) or _flair().detail != "" or flair & WeaponFlair.CRIT):
		WeaponFx.shot_hit(self, global_position, _dir, _damage_type, flair)


# Fin del vuelo. hit: contra algo; si no, se agotó por el camino.
func _impact(hit: bool) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	LightSources.light_impact(self, _light_id(), _damage_type, hit, _dir)
	if hit or blast_radius > 0.0 or _sprite_id == "proj_cannonball":
		_spark()
	if blast_radius <= 0.0 or ghost:
		return
	Scenery.area(global_position, blast_radius)
	for enemy: Node2D in SkillContext.enemies_in(get_tree(), global_position, blast_radius):
		if not _hit_ids.has(enemy.get_instance_id()):
			AttackSound.blow = _blow
			enemy.call("take_damage", _damage * 0.5, _damage_type, false, PlayerPassives.SRC_INDIRECT)
			AttackSound.blow = ""


func _bounce_back() -> void:
	if not _returning:
		_wall_sound()
		_returning = true
		_hit_ids.clear()
		_dir = -_dir


# body_entered solo mira la posición final de cada fotograma: esto cubre las intermedias.
func _touch_bodies() -> void:
	if _collision == null or not is_inside_tree():
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _collision.shape
	query.transform = global_transform
	query.collision_mask = collision_mask
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 8):
		_on_body_entered(hit["collider"] as Node2D)
		if is_queued_for_deletion():
			return


func _is_blocked_by_zone(world_pos: Vector2) -> bool:
	if world_zone.has_method("is_walkable_world"):
		return not bool(world_zone.call("is_walkable_world", world_pos))
	if world_zone.has_method("world_to_tile") and world_zone.has_method("is_walkable"):
		var tile: Vector2i = world_zone.call("world_to_tile", world_pos) as Vector2i
		return not bool(world_zone.call("is_walkable", tile.x, tile.y))
	return false


func _on_body_entered(body: Node2D) -> void:
	if body == null or is_queued_for_deletion() or body.is_queued_for_deletion():
		return
	var bid: int = body.get_instance_id()
	if _hit_ids.has(bid):
		return

	if body.is_in_group("low_obstacle"):
		return
	if body is StaticBody2D:
		if _is_boomerang:
			_bounce_back()
		else:
			_wall_sound()
			_impact(true)
		return

	if _from_player:
		if body.is_in_group("enemies") and body.has_method("take_damage"):
			_hit_ids[bid] = true
			if ghost:
				_struck()
				return
			AttackSound.blow = _blow
			var dealt: float = float(body.call("take_damage", _damage, _damage_type, _is_crit, hit_source))
			AttackSound.blow = ""
			if _life_leech > 0.0 and dealt > 0.0:
				var player_node: Node = get_tree().get_first_node_in_group("player")
				if player_node != null and player_node.has_method("apply_leech"):
					player_node.call("apply_leech", dealt * _life_leech)
			if push != 0.0 and SkillContext.is_alive(body) and body.has_method("apply_knockback"):
				body.call("apply_knockback", _dir * push)
			_struck()
	else:
		if body.is_in_group("player"):
			_hit_ids[bid] = true
			if body.has_method("receive_damage"):
				body.call("receive_damage", _damage, _damage_type)
			else:
				GameState.damage_player(_damage, _damage_type)
			if not _piercing:
				LightSources.light_impact(self, _light_id(), _damage_type, true, _dir)
				queue_free()
