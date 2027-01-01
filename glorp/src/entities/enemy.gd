class_name Enemy
extends CharacterBody2D

signal died(enemy: Enemy, world_pos: Vector2)

const SPAWN_TIME: float = 0.42
const HURT_TIME: float = 0.18
## El mordisco del reptador no tiene aviso propio: se agazapa mientras termina su recarga.
const BITE_TELL: float = 0.30
const BAR_Y: Dictionary = {"spore_crawler": -26.0, "void_acolyte": -28.0, "coil_drone": -29.0, "volt_leech": -26.0, "bone_sentinel": -38.0, "glass_scarab": -26.0, "amber_wasp": -30.0, "ink_tome": -32.0}

## Sanguijuela: aviso, vuelo y cuánto se queda varada tras caer.
const LEECH_WINDUP: float = 0.46
const LEECH_AIR: float = 0.40
const LEECH_FLOP: float = 0.95
const LEECH_RANGE: float = 84.0
const LEECH_RADIUS: float = 22.0
## Centinela: aviso del mazazo, alcance, y ventana en la que queda sin guardia.
const SENTINEL_WINDUP: float = 0.62
const SENTINEL_REACH: float = 40.0
const SENTINEL_SPREAD: float = 0.95
const SENTINEL_OPEN: float = 1.35
const SENTINEL_TURN: float = 1.7
const GUARD_ARC: float = 1.05
const GUARD_MULT: float = 0.25
const OPEN_MULT: float = 1.25
## Guardián de las zonas sin jefe: un campeón con nombre, más grande y con un ataque propio que se
## avisa en el suelo. Multiplica lo que ya trae de campeón.
## Vida y golpe del guardián: [a nivel 0, por nivel], sin contar la dureza de la zona. No dependen del
## bicho que lo encarne: ocho veces la vida de un campeón medio y algo más de pegada.
const GUARDIAN_HP: Array[float] = [616.0, 229.0]
const GUARDIAN_DAMAGE: Array[float] = [14.0, 5.6]
const GUARDIAN_XP: float = 2.5
const GUARDIAN_SCALE: float = 1.6
const GUARDIAN_AGGRO: float = 25.0
## Por debajo de media vida, el ataque propio llega antes.
const GUARDIAN_REST: float = 4.4
const GUARDIAN_REST_HURT: float = 3.0
## Su ataque propio no se lanza a más distancia, por muy en guardia que esté.
const GUARDIAN_CAST: float = 250.0
## Más allá de su radio (que no entiende de muros) también ve a quien tiene delante sin nada por
## medio: media pantalla de alto. Con 230 perseguía el doble de gente al andar por una zona.
const SIGHT: float = 185.0
const SIGHT_EVERY: float = 0.25
const GUARDIAN_GOLD: Color = Color("#FFC24A")
## nova: círculo a sus pies y una rueda de proyectiles. fan: cono y abanico hacia el jugador.
## mortar: tres marcas seguidas alrededor del jugador. fuse = aviso en segundos.
const GUARDIAN_MOVES: Dictionary = {
	"nova": {"fuse": 0.95, "shots": 10},
	"fan": {"fuse": 0.70, "shots": 5},
	"mortar": {"fuse": 0.90, "shots": 0},
}
## Orden de _state en las fotos de la sala.
const NET_STATES: Array[String] = ["", "swim", "wind", "air", "flop", "guard", "strike", "open", "crawl", "roll", "hover", "dive", "away", "shut", "glide"]

## Ataques que se oyen al empezar un estado; los golpes del suelo suenan al caer (_step_hazards).
const STATE_SFX: Dictionary = {
	"volt_leech": {"air": "foe_volt_leech_leap"},
	"amber_wasp": {"dive": "foe_amber_wasp_dive"},
	"ink_tome": {"strike": "foe_ink_tome_atk", "glide": "foe_ink_tome_glide"},
}
## Estos van bajos, solo si el jugador está cerca y nunca dos a la vez: hay cavernas con 60 enemigos.
const NEAR_SFX: float = 210.0
const NEAR_SFX_GAP_MS: int = 70

static var _near_sfx_ms: int = -1000

var enemy_type: String = "spore_crawler"
var is_champion: bool = false
var enemy_level: int = 1
var max_hp: float = 40.0
var hp: float = 40.0
var move_speed: float = 50.0
var attack_damage: float = 8.0:
	get:
		return attack_damage * (status.hit_mult() if status != null else 1.0) # maldiciones
var attack_type: int = GameEnums.DamageType.PHYSICAL
var xp_reward: int = 20

## 0 o menos: ni ve ni se da por aludido cuando le pegan (muñecos y pruebas).
var _aggro_range: float = 140.0
## Solo mientras está en guardia por haber sido herido; null si nunca lo han tocado.
var alert: FoeAlert = null
var _sight_clear: bool = false
var _sight_wait: float = randf() * SIGHT_EVERY
var _attack_cooldown: float = 1.2
var _attack_timer: float = 0.4
var _windup_timer: float = 0.0
var _pending_shot_dir: Vector2 = Vector2.RIGHT
var _flash_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _orbit_sign: float = 1.0
var _anim_time: float = 0.0
var _walk_phase: float = 0.0
var _windup_total: float = 0.3
var _action_anim_timer: float = 0.0
var _action_anim_total: float = 0.28
var _hurt_timer: float = 0.0
var _spawn_timer: float = 0.0
var _bite_tell: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _recoil: Vector2 = Vector2.ZERO
var _hit_tilt: float = 0.0
var _hit_freeze: float = 0.0
var _dead: bool = false
## Solo volt_leech (swim, wind, air, flop), bone_sentinel (guard, wind, strike, open) y los de FoeMoves.
var _state: String = ""
var _state_time: float = 0.0
var _jump_from: Vector2 = Vector2.ZERO
var _jump_to: Vector2 = Vector2.ZERO
var _height: float = 0.0
var _guard_dir: Vector2 = Vector2.RIGHT
var _block_timer: float = 0.0
## La embestida en curso ya alcanzó al jugador de este equipo.
var _struck: bool = false
var _layer: HazardLayer = null
var _configured: bool = false
var _status_drawn: bool = false
var _has_texture: bool = false
var status: StatusEffects = StatusEffects.new(self)

## Número en la sala (0 = sin sala). Una marioneta es el reflejo, en un invitado, del enemigo que
## simula el anfitrión: no piensa ni muere por su cuenta.
var net_id: int = 0
var puppet: bool = false
## Quién dio el último golpe: a él le tocan los efectos de matar.
var net_last_hitter: int = 1
var _target: Node2D = null
var _anim_names: Array = []
var _shown_anim: String = "idle"
var _shown_frame: int = 0
var _gait: Footsteps.Gait = Footsteps.Gait.new()
var _trod_anim: String = ""
var _trod_frame: int = -1
var _glide: Glide = null
var _glow: float = 0.0
## Marioneta que este jugador ya dio por muerta, a la espera de que el anfitrión lo confirme.
var _doomed: float = 0.0
## Ficha del guardián (ver ZoneRegistry); vacía en los demás.
var guardian: Dictionary = {}
## Dibujo que le toca en esta zona (FoeLooks) y sus colores; vacíos si es el normal.
var look: String = ""
var _look_colors: Dictionary = {}
var _lit: bool = false
var _move_rest: float = 2.0
var _move_fuse: float = 0.0
var _move_dir: Vector2 = Vector2.RIGHT
var _name_tag: Label = null

var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _anims: Dictionary = {}
## Animaciones que faltan por preparar (se recorren _anim_names desde el final).
var _art_pending: int = 0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_orbit_sign = -1.0 if randf() < 0.5 else 1.0
	# Desfase propio: un grupo no respira ni pisa a la vez
	_anim_time = randf_range(0.0, 10.0)
	_walk_phase = randf()
	_spawn_timer = SPAWN_TIME + randf_range(0.0, 0.18)
	_ensure_nodes()
	if not _configured:
		setup(enemy_type, enemy_level, is_champion)
	else:
		_apply_visuals()
	_sprite.modulate.a = 0.0


func setup(p_type: String, p_level: int = 1, p_champion: bool = false) -> void:
	enemy_type = p_type
	enemy_level = maxi(1, p_level)
	is_champion = p_champion
	_dead = false
	_windup_timer = 0.0
	_flash_timer = 0.0
	_knockback = Vector2.ZERO
	status.clear()
	alert = null

	var lvl: float = float(enemy_level)
	match enemy_type:
		"void_acolyte":
			max_hp = 32.0 + lvl * 12.0
			move_speed = 44.0
			attack_damage = 9.0 + lvl * 3.5
			attack_type = GameEnums.DamageType.DARK_MAGIC
			xp_reward = 28 + enemy_level * 8
			_aggro_range = 165.0
			_attack_cooldown = 2.05
		"coil_drone":
			max_hp = 34.0 + lvl * 13.0
			move_speed = 62.0
			attack_damage = 8.0 + lvl * 3.0
			attack_type = GameEnums.DamageType.BIZARRE_TECH
			xp_reward = 30 + enemy_level * 8
			_aggro_range = 170.0
			_attack_cooldown = 1.65
		"volt_leech":
			max_hp = 30.0 + lvl * 11.0
			move_speed = 72.0
			attack_damage = 10.0 + lvl * 3.4
			attack_type = GameEnums.DamageType.BIZARRE_TECH
			xp_reward = 30 + enemy_level * 8
			_aggro_range = 160.0
			_attack_cooldown = 1.9
		"bone_sentinel":
			max_hp = 60.0 + lvl * 20.0
			move_speed = 31.0
			attack_damage = 12.0 + lvl * 4.0
			attack_type = GameEnums.DamageType.PHYSICAL
			xp_reward = 42 + enemy_level * 10
			_aggro_range = 155.0
			_attack_cooldown = 1.5
		"glass_scarab", "amber_wasp", "ink_tome":
			FoeMoves.apply_stats(self)
		_:
			enemy_type = "spore_crawler"
			max_hp = 38.0 + lvl * 14.0
			move_speed = 54.0
			attack_damage = 7.0 + lvl * 3.0
			attack_type = GameEnums.DamageType.PHYSICAL
			xp_reward = 20 + enemy_level * 6
			_aggro_range = 140.0
			_attack_cooldown = 1.05

	if is_champion:
		max_hp *= 2.2
		attack_damage *= 1.3
		xp_reward = int(round(float(xp_reward) * 2.4))

	guardian = {}
	_state = {"volt_leech": "swim", "bone_sentinel": "guard"}.get(enemy_type, FoeMoves.HOME.get(enemy_type, ""))
	_state_time = 0.0
	_height = 0.0
	if _layer != null:
		_layer.clear()

	hp = max_hp
	_attack_timer = randf_range(0.25, 0.8)
	_configured = true
	if is_node_ready():
		_ensure_nodes()
		_apply_visuals()


## Convierte a un campeón recién preparado en el guardián de la zona. Va justo después de setup().
func make_guardian(info: Dictionary) -> void:
	guardian = info
	max_hp = GUARDIAN_HP[0] + GUARDIAN_HP[1] * float(enemy_level)
	hp = max_hp
	attack_damage = GUARDIAN_DAMAGE[0] + GUARDIAN_DAMAGE[1] * float(enemy_level)
	xp_reward = roundi(float(xp_reward) * GUARDIAN_XP)
	_aggro_range += GUARDIAN_AGGRO
	_move_rest = 2.0
	_move_fuse = 0.0
	if is_node_ready():
		_apply_visuals()


func is_guardian() -> bool:
	return not guardian.is_empty()


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -7.0)
		add_child(_sprite)
	if _collision == null:
		_collision = CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 6.5
		_collision.shape = shape
		_collision.position = Vector2(0.0, -2.0)
		add_child(_collision)


func _apply_visuals() -> void:
	if _sprite == null:
		return
	look = FoeLooks.sprite_for(enemy_type, GameState.current_zone_id, is_guardian())
	_look_colors = FoeLooks.palette(look)
	_gait.set_up(StepBook.of_foe(look), Footsteps.beats_of_foe(look))
	# De entrada solo el reposo: lo demás lo va dejando listo _load_step, para que llegar a una zona
	# llena no dé un tirón.
	_anims.clear()
	_anim_names.clear()
	for anim: String in CreatureArt.anims_of(enemy_type):
		_anim_names.append("act" if anim == "cast" or anim == "attack" else anim)
	_art_pending = _anim_names.size() - 1
	if not _lit:
		_lit = true
		_shine.call_deferred()
	_has_texture = not _frames("idle").is_empty()
	if _has_texture:
		_show_frame("idle", 0)
	scale = Vector2.ONE * (GUARDIAN_SCALE if is_guardian() else (1.18 if is_champion else 1.0))
	_sprite.modulate = _base_tint()
	_tag_name()
	queue_redraw()


## El nombre va siempre a la vista, a tamaño normal aunque el cuerpo sea grande.
func _tag_name() -> void:
	if not is_guardian():
		if _name_tag != null:
			_name_tag.visible = false
		return
	if _name_tag == null:
		_name_tag = Label.new()
		_name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_tag.z_index = 25
		_name_tag.add_theme_font_size_override("font_size", 8)
		_name_tag.add_theme_color_override("font_color", GUARDIAN_GOLD)
		_name_tag.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
		_name_tag.add_theme_constant_override("outline_size", 3)
		_name_tag.size = Vector2(180.0, 12.0)
		add_child(_name_tag)
	_name_tag.visible = true
	_name_tag.text = str(guardian.get("name", "Guardián"))
	_name_tag.scale = Vector2.ONE / GUARDIAN_SCALE
	_name_tag.position = Vector2(-90.0 / GUARDIAN_SCALE, _bar_y() - 10.0)


# Su propia lumbre: en la caverna a oscuras se le tiene que ver.
func _shine() -> void:
	LightSources.light_foe(self, enemy_type, _look_colors.get("tone", Color.TRANSPARENT), is_champion, is_guardian())


func _bar_y() -> float:
	return float(BAR_Y.get(enemy_type, -24.0)) - FoeLooks.raise_of(look)


func _base_tint() -> Color:
	if not _look_colors.is_empty() and is_champion:
		return _look_colors["guardian" if is_guardian() else "champion"]
	if is_guardian():
		return Color(1.16, 0.96, 0.78, 1.0)
	return Color(0.75, 0.90, 1.18, 1.0) if is_champion else Color.WHITE


func _charge_tint(charge: float) -> Color:
	var hot: Color = Color(1.6, 0.75, 2.0, 1.0) if enemy_type == "void_acolyte" else Color(0.7, 2.0, 2.0, 1.0)
	return _base_tint().lerp(_look_colors.get("charge", hot) as Color, charge)


## Cuánto lleva cargado su ataque, de 0 a 1: el destello que delata cuándo dispara.
func _charge() -> float:
	if _windup_timer > 0.0:
		return clampf(1.15 - _windup_timer / _windup_total, 0.0, 1.0)
	return clampf(1.0 - _state_time / _windup_total, 0.0, 1.0) if _state == "wind" and FoeMoves.has(enemy_type) else 0.0


func _frames(anim: String) -> Array:
	if not _anims.has(anim):
		var asked: String = ("cast" if enemy_type == "void_acolyte" else "attack") if anim == "act" else anim
		_anims[anim] = PixelArtFactory.get_animation_frames(look, asked)
	return _anims[anim] as Array


## Una animación por cuadro, en cuanto el hilo la tenga dibujada. La muerte también: la usa DeathFx.
func _load_step() -> void:
	if _art_pending <= 0:
		return
	var anim: String = _anim_names[_art_pending]
	if _anims.has(anim) or CreatureArt.is_warm(look, ("cast" if enemy_type == "void_acolyte" else "attack") if anim == "act" else anim):
		_frames(anim)
		_art_pending -= 1


func _show_frame(anim: String, idx: int) -> void:
	var frames: Array = _frames(anim)
	_shown_anim = anim
	_shown_frame = idx
	var tex: Texture2D = frames[clampi(idx, 0, frames.size() - 1)] as Texture2D
	if _sprite.texture != tex:
		_sprite.texture = tex
		# Pivote en los pies: el aplastado y el giro no despegan a la criatura del suelo
		_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 2.0)


func _animate(delta: float, move_ratio: float) -> void:
	if _sprite == null or not _has_texture:
		return
	if _hit_freeze > 0.0:
		_hit_freeze = maxf(0.0, _hit_freeze - delta)
		_sprite.scale = _squash
		_sprite.rotation = _hit_tilt
		_sprite.position = _recoil + Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8)) - Vector2(0.0, _height)
		return
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_spawn_timer = maxf(0.0, _spawn_timer - delta)
	_walk_phase = fposmod(_walk_phase + delta * CreatureArt.loop_fps(enemy_type, true) / 8.0 * move_ratio, 1.0)

	if _state != "":
		_show_state_frame(move_ratio)
	elif _windup_timer > 0.0:
		_show_frame("act", CreatureArt.windup_frame(1.0 - _windup_timer / _windup_total))
	elif _action_anim_timer > 0.0:
		_show_frame("act", CreatureArt.release_frame(1.0 - _action_anim_timer / _action_anim_total))
	elif _hurt_timer > 0.0:
		_show_frame("hurt", 0 if _hurt_timer > HURT_TIME * 0.5 else 1)
	elif _bite_tell > 0.0:
		_show_frame("act", CreatureArt.windup_frame(_bite_tell))
	elif move_ratio > 0.05:
		_show_frame("walk", int(_walk_phase * 8.0))
	else:
		_show_frame("idle", int(_anim_time * CreatureArt.loop_fps(enemy_type, false)) % 8)
	_tread(move_ratio > 0.05)
	_pose_sprite(delta)


# Su pisada, cuando el cuadro dibujado apoya. La sanguijuela nada también parada: ahí manda moving.
# El deslizamiento del tomo ya trae su sonido.
func _tread(moving: bool) -> void:
	if _shown_frame == _trod_frame and _shown_anim == _trod_anim:
		return # el mismo dibujo que antes: casi siempre
	_trod_frame = _shown_frame
	_trod_anim = _shown_anim
	var walking: bool = _shown_anim == "walk" or (moving and _shown_anim == "swim") or _shown_anim == "roll"
	if _gait.lands(walking, _shown_frame):
		SoundManager.steps.foe(self, _gait.id, Footsteps.GUARDIAN_PITCH if is_guardian() else 1.0)


# Aplastado, retroceso, inclinación y aparición, sea cual sea el cuadro.
func _pose_sprite(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, clampf(delta * 13.0, 0.0, 1.0))
	_recoil = _recoil.move_toward(Vector2.ZERO, delta * 38.0)
	_hit_tilt = lerpf(_hit_tilt, 0.0, clampf(delta * 11.0, 0.0, 1.0))
	var pop := Vector2.ONE
	if _spawn_timer > 0.0:
		var t: float = clampf(1.0 - _spawn_timer / SPAWN_TIME, 0.0, 1.0)
		pop = Vector2(1.0 + sin(t * PI) * 0.22, sin(t * PI * 0.62) / sin(PI * 0.62))
		_sprite.modulate.a = minf(1.0, t * 2.5)
	elif _sprite.modulate.a < 1.0:
		_sprite.modulate.a = 1.0
	_sprite.scale = _squash * pop
	var move_tilt: float = clampf(velocity.x / 60.0, -1.0, 1.0) * 0.07
	_sprite.rotation = lerpf(_sprite.rotation, move_tilt + _hit_tilt, clampf(delta * 14.0, 0.0, 1.0))
	_sprite.position = _recoil - Vector2(0.0, _height)
	if enemy_type == "coil_drone":
		_sprite.position.y -= 3.0 + sin(_anim_time * 3.0) * 1.6


func _show_state_frame(move_ratio: float) -> void:
	var own: Array = FoeMoves.frame_of(self, move_ratio > 0.05)
	if not own.is_empty():
		_show_frame(own[0], own[1])
		return
	match _state:
		"wind":
			_show_frame("act", CreatureArt.windup_frame(1.0 - _state_time / _windup_total))
		"air":
			_show_frame("act", 3 + mini(2, int((1.0 - _state_time / LEECH_AIR) * 3.0)))
		"strike":
			_show_frame("act", 3 if _state_time > 0.12 else 4)
		"flop", "open":
			_show_frame("open", int(_anim_time * 10.0) % 8)
		_:
			if _block_timer > 0.0:
				_show_frame("block", 0 if _block_timer > 0.09 else 1)
			elif _hurt_timer > 0.0:
				_show_frame("hurt", 0 if _hurt_timer > HURT_TIME * 0.5 else 1)
			elif _state == "swim":
				_show_frame("swim", int(_anim_time * CreatureArt.loop_fps(enemy_type, move_ratio > 0.05)) % 8)
			elif move_ratio > 0.05:
				_show_frame("walk", int(_walk_phase * 8.0))
			else:
				_show_frame("idle", int(_anim_time * CreatureArt.loop_fps(enemy_type, false)) % 8)


func apply_knockback(impulse: Vector2) -> void:
	var scale_mult: float = 0.3 if is_guardian() else (0.55 if is_champion else 1.0)
	_knockback += impulse * scale_mult


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	if _state != "swim":
		draw_circle(Vector2.ZERO, 7.0 - _height * 0.08, Color(0.0, 0.0, 0.0, 0.36))
	else:
		# Ondas sobre su lomo: lo único que la delata
		for i: int in range(2):
			var w: float = fposmod(_anim_time * 0.9 + float(i) * 0.5, 1.0)
			draw_arc(Vector2.ZERO, 5.0 + w * 12.0, 0.0, TAU, 20, Color(0.75, 0.95, 0.90, 0.45 * (1.0 - w)), 1.4)
	if enemy_type == "bone_sentinel" and (_state == "guard" or _state == "wind"):
		# De qué lado para los golpes
		var ga: float = _guard_dir.angle()
		draw_arc(Vector2.ZERO, 17.0, ga - GUARD_ARC, ga + GUARD_ARC, 14, Color(0.05, 0.03, 0.08, 0.6), 5.0)
		draw_arc(Vector2.ZERO, 17.0, ga - GUARD_ARC, ga + GUARD_ARC, 14, Color.WHITE if _block_timer > 0.0 else Color("#dca646"), 2.6)
	if is_champion:
		var pulse: float = 0.28 + 0.14 * sin(_anim_time * 4.5)
		draw_circle(Vector2.ZERO, 10.5, Color(GUARDIAN_GOLD, pulse) if is_guardian() else Color(0.32, 0.65, 1.0, pulse))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not _has_texture:
		var body_col: Color = Color("#6DE26B")
		if enemy_type == "void_acolyte":
			body_col = Color("#A855F7")
		elif enemy_type == "coil_drone":
			body_col = Color("#38E8D8")
		if _flash_timer > 0.0:
			body_col = Color.WHITE
		draw_rect(Rect2(Vector2(-5.0, -12.0), Vector2(10.0, 11.0)), body_col)

	if hp < max_hp or is_champion:
		var bar_w: float = 34.0 if is_guardian() else (20.0 if is_champion else 16.0)
		var bar_h: float = 3.0
		var top_y: float = _bar_y()
		draw_rect(Rect2(Vector2(-bar_w * 0.5 - 1.0, top_y - 1.0), Vector2(bar_w + 2.0, bar_h + 2.0)), Color(0.04, 0.03, 0.06, 0.9))
		var ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var fill_col: Color = GUARDIAN_GOLD if is_guardian() else Color("#4DA3FF") if is_champion else Color("#E84855")
		draw_rect(Rect2(Vector2(-bar_w * 0.5, top_y), Vector2(bar_w * ratio, bar_h)), fill_col)
	if status.any_active():
		status.draw_on(self, _bar_y(), 8.0, _anim_time)
	if alert != null:
		alert.draw_on(self, _bar_y() - _height - (10.0 if is_guardian() else 0.0))


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_load_step()
	if puppet:
		_puppet_step(delta)
		return
	if status.any_active():
		status.tick(delta)
		if _dead:
			return
		_status_drawn = true
		queue_redraw()
	elif _status_drawn:
		_status_drawn = false
		queue_redraw()
	if _sprite != null:
		_sprite.self_modulate = status.tint()
	_sight_wait -= delta
	if alert != null and alert.tick(delta):
		queue_redraw()
	_knockback = _knockback.move_toward(Vector2.ZERO, 220.0 * delta)
	if status.is_frozen():
		velocity = _knockback
		move_and_slide()
		return
	# Ralentizado: todo el comportamiento (pasos, ataques, animación) corre más lento.
	var time_scale: float = status.time_scale()
	delta *= time_scale
	_anim_time += delta

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _sprite != null:
			if _flash_timer > 0.0:
				_sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)
			else:
				_sprite.modulate = _base_tint()

	_attack_timer = maxf(0.0, _attack_timer - delta)
	if is_guardian():
		_guardian_step(delta)
	if _state != "":
		_state_step(delta, time_scale)
		return
	if _action_anim_timer > 0.0:
		_action_anim_timer = maxf(0.0, _action_anim_timer - delta)

	if _windup_timer > 0.0:
		_windup_timer -= delta
		if _sprite != null and _flash_timer <= 0.0:
			# El destello crece con la carga: se lee cuánto falta para el disparo
			_sprite.modulate = _charge_tint(clampf(1.15 - _windup_timer / _windup_total, 0.0, 1.0))
		_animate(delta, 0.0)
		velocity = _knockback
		move_and_slide()
		if _windup_timer <= 0.0:
			_fire_projectile(_pending_shot_dir)
			_start_release(0.34)
			_recoil = -_pending_shot_dir * 3.5
			if _sprite != null:
				_sprite.modulate = _base_tint()
		queue_redraw()
		return

	_target = _pick_target()
	var player_node: Node2D = _target
	if player_node == null:
		velocity = _knockback
		move_and_slide()
		_animate(delta, 0.0)
		return

	var to_player: Vector2 = player_node.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.RIGHT

	if _sprite != null and absf(dir.x) > 0.1:
		_sprite.flip_h = dir.x < 0.0

	var move_dir: Vector2 = Vector2.ZERO
	_bite_tell = 0.0
	var march: Vector2 = alert.steer(self, delta, player_node, dist) if alert != null else Vector2.INF
	if march != Vector2.INF:
		move_dir = march
		_face_march(march)
	elif _hunts(player_node, dist):
		match enemy_type:
			"spore_crawler":
				if dist > 15.0:
					move_dir = dir
				if dist <= 30.0 and _attack_timer < BITE_TELL:
					_bite_tell = 1.0 - _attack_timer / BITE_TELL
				if dist <= 22.0 and _attack_timer <= 0.0:
					_attack_timer = _attack_cooldown
					_start_release(0.36)
					_knockback += dir * 48.0
					if player_node.has_method("receive_damage"):
						player_node.call("receive_damage", attack_damage, attack_type)
					else:
						GameState.damage_player(attack_damage, attack_type)
			"void_acolyte":
				if dist < 76.0:
					move_dir = -dir
				elif dist > 118.0:
					move_dir = dir
				else:
					move_dir = Vector2(-dir.y, dir.x) * _orbit_sign * 0.65
				if dist <= 150.0 and _attack_timer <= 0.0:
					_attack_timer = _attack_cooldown
					_windup_timer = 0.30
					_windup_total = 0.30
					_pending_shot_dir = dir
			"coil_drone":
				var tangent: Vector2 = Vector2(-dir.y, dir.x) * _orbit_sign
				if dist < 68.0:
					move_dir = (-dir * 0.6 + tangent * 0.8).normalized()
				elif dist > 106.0:
					move_dir = (dir * 0.75 + tangent * 0.45).normalized()
				else:
					move_dir = tangent
				if dist <= 158.0 and _attack_timer <= 0.0:
					_attack_timer = _attack_cooldown
					_windup_timer = 0.18
					_windup_total = 0.18
					_pending_shot_dir = dir

	velocity = move_dir * move_speed * _pace(dist) * time_scale + _knockback
	move_and_slide()
	_animate(delta, move_dir.length())
	if is_champion:
		queue_redraw()


# --- A quién ve y en guardia --------------------------------------------------------

func is_alert() -> bool:
	return alert != null and alert.active()


func _pick_target() -> Node2D:
	return Targets.pick(self, _target, alert.culprit() if alert != null else null)


## ¿Va a por él? Dentro de su radio, siempre; más lejos, si lo ve o si es quien le ha pegado.
func _hunts(prey: Node2D, dist: float) -> bool:
	if prey == null or FoeAlert.hidden(prey):
		return false
	if dist <= _aggro_range or (alert != null and prey == alert.culprit()):
		return true
	if dist > SIGHT or _aggro_range <= 0.0:
		return false
	if _sight_wait <= 0.0:
		_sight_wait = SIGHT_EVERY
		_sight_clear = FoePaths.clear(FoePaths.zone_of(get_tree()), global_position, prey.global_position, true)
	return _sight_clear


## Todo daño lo pone en guardia contra quien lo hizo. Las invocaciones no encajan golpes, así que
## responde su dueño: es siempre el jugador del equipo que pega.
func provoke(by_peer: int) -> void:
	if puppet or _aggro_range <= 0.0 or not is_inside_tree():
		return
	if alert == null:
		alert = FoeAlert.new()
	alert.raise(self, Targets.of_peer(get_tree(), by_peer), true)


## Un compañero herido cerca: se suma, sin avisar a más.
func join_alert(who: Node2D) -> void:
	if puppet or _dead or _aggro_range <= 0.0:
		return
	if alert == null:
		alert = FoeAlert.new()
	alert.raise(self, who, false)


func _pace(dist: float) -> float:
	return alert.pace(self, dist) if alert != null else 1.0


func _face_march(march: Vector2) -> void:
	if _sprite != null and absf(march.x) > 0.1:
		_sprite.flip_h = march.x < 0.0


# --- Guardián -----------------------------------------------------------------------

## Su ataque propio va aparte del de su especie: se avisa en el suelo y no le impide moverse.
func _guardian_step(delta: float) -> void:
	if _state == "": # las especies con estados ya avanzan sus avisos en _state_step
		_step_hazards(delta)
	if _move_fuse > 0.0:
		_move_fuse -= delta
		if _move_fuse <= 0.0:
			_guardian_shots()
		return
	_move_rest -= delta
	_target = _pick_target()
	if _move_rest > 0.0 or _target == null or _state in ["air", "roll", "dive"]:
		return
	var to: Vector2 = _target.global_position - global_position
	if to.length() > GUARDIAN_CAST or not _hunts(_target, to.length()):
		return
	_move_rest = GUARDIAN_REST_HURT if hp < max_hp * 0.5 else GUARDIAN_REST
	_move_dir = to.normalized() if to.length() > 0.5 else Vector2.RIGHT
	var move: String = str(guardian.get("move", "nova"))
	var fuse: float = float(GUARDIAN_MOVES[move]["fuse"])
	var tell: Color = _look_colors.get("tell", GUARDIAN_GOLD)
	match move:
		"nova":
			_tell(global_position, 50.0, fuse, tell, {"guardian": true})
		"fan":
			_tell(global_position, 62.0, fuse, tell, {"shape": "cone", "dir": _move_dir.angle(), "spread": 0.5, "guardian": true})
		"mortar":
			var side: Vector2 = _move_dir.orthogonal() * 34.0
			for i: int in range(3):
				_tell(_target.global_position + [Vector2.ZERO, side, -side][i], 24.0, fuse + 0.22 * float(i), tell, {"guardian": true})
	if int(GUARDIAN_MOVES[move]["shots"]) > 0:
		_move_fuse = fuse
	_squash = Vector2(0.86, 1.16)


func _guardian_shots() -> void:
	var wr: WorldRoot = get_tree().get_first_node_in_group("world_root") as WorldRoot
	if wr == null:
		return
	var wheel: bool = str(guardian.get("move", "nova")) == "nova"
	var shots: int = int(GUARDIAN_MOVES["nova" if wheel else "fan"]["shots"])
	for i: int in range(shots):
		var turn: float = TAU * float(i) / float(shots) if wheel else (float(i) - float(shots - 1) * 0.5) * 0.2
		wr.spawn_foe_projectile(global_position + Vector2(0.0, -8.0), _move_dir.rotated(turn), 118.0, attack_damage * 0.7, attack_type, "proj_void" if attack_type == GameEnums.DamageType.DARK_MAGIC else "proj_tech", 1.8)
	_squash = Vector2(1.22, 0.80)


# --- Sanguijuela y centinela -------------------------------------------------------

## damage < 0: el de su golpe. 0: solo avisa.
func _tell(at: Vector2, radius: float, fuse: float, color: Color, extra: Dictionary, damage: float = -1.0) -> void:
	var hit: float = attack_damage if damage < 0.0 else damage
	if _layer == null:
		_layer = HazardLayer.new()
		add_child(_layer)
	_layer.add(at, radius, fuse, hit, attack_type, color, extra)
	Net.world.foe_event(self, "hazard", [at, radius, fuse, hit, attack_type, color, extra])


func _attack_id() -> String:
	return "foe_%s_atk" % enemy_type


func _near_sfx(id: String) -> void:
	var me: Node2D = Targets.local(get_tree()) if is_inside_tree() else null
	if id == "" or me == null:
		return
	var far: float = me.global_position.distance_to(global_position) / NEAR_SFX
	var now: int = Time.get_ticks_msec()
	if far > 1.0 or now - _near_sfx_ms < NEAR_SFX_GAP_MS:
		return
	_near_sfx_ms = now
	SoundManager.play_sfx(id, 0.12, -14.0 - 8.0 * far)


func _state_sfx(state: String) -> void:
	_near_sfx(str((STATE_SFX.get(enemy_type, {}) as Dictionary).get(state, "")))


func _enter(state: String, duration: float) -> void:
	_state_sfx(state)
	_state = state
	_state_time = duration


# Todo su reloj (aviso incluido) corre con el mismo delta: ralentizados avisan más despacio y
# congelados se quedan a medias, pero el golpe siempre cae cuando lo dice el suelo.
func _state_step(delta: float, time_scale: float) -> void:
	_state_time = maxf(0.0, _state_time - delta)
	_block_timer = maxf(0.0, _block_timer - delta)
	_target = _pick_target()
	var player_node: Node2D = _target
	_step_hazards(delta)
	var to_player: Vector2 = player_node.global_position - global_position if player_node != null else Vector2.ZERO
	var dist: float = to_player.length() if player_node != null else INF
	var dir: Vector2 = to_player / dist if dist > 0.001 and dist < INF else Vector2.RIGHT
	var pace: float = _pace(dist)
	var march: Vector2 = alert.steer(self, delta, player_node, dist) if alert != null else Vector2.INF
	var hunting: bool = march == Vector2.INF and _hunts(player_node, dist)
	var move_dir: Vector2 = Vector2.ZERO
	if enemy_type == "volt_leech":
		move_dir = _leech_step(dir, dist, hunting, player_node)
	elif FoeMoves.has(enemy_type):
		move_dir = FoeMoves.step(self, delta, dir, dist, hunting, player_node)
		FoeMoves.contact(self)
	else:
		move_dir = _sentinel_step(delta, dir, dist, hunting)
	if march != Vector2.INF:
		move_dir = march
		_face_march(march)
		if enemy_type == "bone_sentinel":
			_turn_guard(dir, delta) # aunque dé un rodeo, el escudo mira al peligro
	if _state != "air":
		velocity = move_dir * move_speed * pace * time_scale + _knockback
		move_and_slide()
	if FoeMoves.has(enemy_type) and _flash_timer <= 0.0:
		_sprite.modulate = _charge_tint(_charge())
	_animate(delta, move_dir.length())
	queue_redraw()


# Cada equipo juzga si el golpe del suelo alcanza a su propio jugador.
func _step_hazards(delta: float) -> void:
	if _layer == null:
		return
	for h: Dictionary in _layer.advance(delta, Targets.local(get_tree())):
		var mine: bool = not h.has("guardian")
		if mine and (float(h["damage"]) <= 0.0 or enemy_type == "amber_wasp"):
			SoundManager.play_sfx(_attack_id(), 0.12, -12.0)
			continue
		var wr: Node = get_tree().get_first_node_in_group("world_root")
		if wr != null and wr.has_method("add_shake"):
			wr.call("add_shake", 1.6)
		SoundManager.play_sfx(_attack_id() if mine else "foe_guardian_atk", 0.12, -10.0)


func _leech_step(dir: Vector2, dist: float, hunting: bool, player_node: Node2D) -> Vector2:
	match _state:
		"wind":
			if _state_time <= 0.0:
				_jump_from = global_position
				_enter("air", LEECH_AIR)
		"air":
			var u: float = 1.0 - _state_time / LEECH_AIR
			global_position = _jump_from.lerp(_jump_to, u)
			_height = sin(u * PI) * 24.0
			_knockback = Vector2.ZERO
			if _state_time <= 0.0:
				_height = 0.0
				_squash = Vector2(1.35, 0.65)
				_enter("flop", LEECH_FLOP)
		"flop":
			if _state_time <= 0.0:
				_attack_timer = _attack_cooldown
				_enter("swim", 0.0)
		_:
			if absf(dir.x) > 0.1 and dist < INF:
				_sprite.flip_h = dir.x < 0.0
			if not hunting:
				return Vector2.ZERO
			if dist <= LEECH_RANGE and _attack_timer <= 0.0 and _clear_jump(player_node.global_position):
				_jump_to = player_node.global_position
				_windup_total = LEECH_WINDUP
				_enter("wind", LEECH_WINDUP)
				_tell(_jump_to, LEECH_RADIUS, LEECH_WINDUP + LEECH_AIR, Color("#FFE95A"), {"style": "volt"})
				return Vector2.ZERO
			# Merodea en arco hasta poder saltar
			if dist > LEECH_RANGE * 0.8:
				return dir
			return (Vector2(-dir.y, dir.x) * _orbit_sign - dir * (0.5 if dist < 44.0 else 0.0)).normalized() * 0.75
	return Vector2.ZERO


func _clear_jump(to: Vector2) -> bool:
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	var z: ZoneData = wr.call("get_current_zone") as ZoneData if wr != null and wr.has_method("get_current_zone") else null
	if z == null:
		return true
	for i: int in range(1, 7):
		var tile: Vector2i = z.world_to_tile(global_position.lerp(to, float(i) / 6.0))
		if not z.is_walkable(tile.x, tile.y):
			return false
	return true


func _sentinel_step(delta: float, dir: Vector2, dist: float, hunting: bool) -> Vector2:
	_sprite.flip_h = _guard_dir.x < 0.0
	match _state:
		"wind":
			if _state_time <= 0.0:
				_squash = Vector2(1.16, 0.86)
				_enter("strike", 0.26)
		"strike":
			if _state_time <= 0.0:
				_enter("open", SENTINEL_OPEN)
		"open":
			if _state_time <= 0.0:
				_attack_timer = _attack_cooldown
				_enter("guard", 0.0)
		_:
			if not hunting:
				return Vector2.ZERO
			# Gira despacio: rodearlo es la forma de pasar el escudo
			var turn: float = _turn_guard(dir, delta)
			if dist <= SENTINEL_REACH - 6.0 and _attack_timer <= 0.0 and absf(turn) < 0.6:
				_windup_total = SENTINEL_WINDUP
				_enter("wind", SENTINEL_WINDUP)
				_tell(global_position, SENTINEL_REACH, SENTINEL_WINDUP, Color("#FFB347"), {"style": "bone", "shape": "cone", "dir": _guard_dir.angle(), "spread": SENTINEL_SPREAD})
				_knockback = Vector2.ZERO
				return Vector2.ZERO
			if dist > 24.0:
				return dir
	return Vector2.ZERO


# Devuelve lo que le faltaba por girar.
func _turn_guard(dir: Vector2, delta: float) -> float:
	var turn: float = angle_difference(_guard_dir.angle(), dir.angle())
	_guard_dir = _guard_dir.rotated(clampf(turn, -SENTINEL_TURN * delta, SENTINEL_TURN * delta))
	return turn


## Con la guardia alta frena los golpes del jugador que llegan de frente; tras atacar, encaja más.
func _guard_mult(source: int, hitter: Node2D) -> float:
	if FoeMoves.has(enemy_type):
		return FoeMoves.guard_mult(self, source)
	if enemy_type != "bone_sentinel":
		return 1.0
	if _state == "open":
		return OPEN_MULT
	if source != PlayerPassives.SRC_DIRECT or hitter == null or _state == "strike":
		return 1.0
	var from: Vector2 = hitter.global_position - global_position
	return GUARD_MULT if absf(angle_difference(_guard_dir.angle(), from.angle())) <= GUARD_ARC else 1.0


## Se retira sin dar experiencia ni botín: lo usa su jefe al caer.
func dismiss() -> void:
	if _dead:
		return
	_dead = true
	Net.world.foe_dismissed(self)
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_death_fx"):
		wr.call("spawn_death_fx", look, global_position + Vector2(0.0, -6.0), _death_color(), Vector2.ZERO, false)
	queue_free()


func _death_color() -> Color:
	return _look_colors.get("tone", GameEnums.damage_type_color(attack_type))


func _start_release(duration: float) -> void:
	_near_sfx(_attack_id())
	_action_anim_total = duration
	_action_anim_timer = duration
	_squash = Vector2(1.16, 0.86)


func _fire_projectile(dir: Vector2) -> void:
	var wr: WorldRoot = get_tree().get_first_node_in_group("world_root") as WorldRoot
	if wr == null:
		return
	var is_void: bool = enemy_type == "void_acolyte"
	wr.spawn_foe_projectile(global_position + Vector2(0.0, -6.0), dir, 112.0 if is_void else 156.0, attack_damage, attack_type, "proj_void" if is_void else "proj_tech", 1.8)


func take_damage(amount: float, damage_type: int, is_crit: bool = false, source: int = PlayerPassives.SRC_DIRECT) -> float:
	if _dead or amount <= 0.0:
		return 0.0
	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	if passives != null:
		var hit: Dictionary = passives.modify_hit(self, amount, is_crit, source, damage_type)
		amount = float(hit["amount"])
		is_crit = bool(hit["crit"])
	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var guard: float = _guard_mult(source, player_node)
	var blocked: bool = guard < 1.0
	var executed: bool = false
	var final_dmg: float = maxf(1.0, amount * guard)
	net_last_hitter = Net.my_id()
	provoke(net_last_hitter)
	hp = maxf(0.0, hp - final_dmg)
	var push_dir: Vector2 = Vector2.ZERO
	if player_node != null:
		push_dir = (global_position - player_node.global_position).normalized()
		if push_dir.length_squared() > 0.01:
			_knockback = push_dir * (22.0 if is_guardian() else (48.0 if is_champion else 82.0)) * (0.35 if blocked else 1.0)
			_recoil = push_dir * (5.5 if is_crit else 3.4)
	var num_color: Color = Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type)
	_react(is_crit, blocked, final_dmg, push_dir, Color("#D8C8A8") if blocked else num_color)
	AttackSound.hit(damage_type, is_crit, blocked, -8.5, source)

	_show_damage(final_dmg, Color("#B09A80") if blocked else num_color, is_crit and not blocked)
	if passives != null:
		passives.on_hit_landed(is_crit, source)
		if hp > 0.0 and hp <= max_hp * PlayerPassives.execute_threshold():
			hp = 0.0
			executed = true
			EventBus.floating_text_requested.emit(global_position + Vector2(0.0, -26.0), "¡Segado!", Color("#FF63A5"))
		if hp > 0.0:
			passives.after_hit(self, final_dmg, damage_type, is_crit, source)
	queue_redraw()
	if puppet:
		Net.world.send_hit(self, max_hp * 2.0 if executed else final_dmg, damage_type, is_crit, blocked)
		if hp <= 0.0:
			_expect_death(passives)
	elif hp <= 0.0:
		_die()
	return final_dmg


func _react(is_crit: bool, blocked: bool, damage: float = 0.0, push_dir: Vector2 = Vector2.ZERO, color: Color = Color.WHITE) -> void:
	var weight: float = clampf(damage / maxf(1.0, max_hp), 0.22, 1.0) if damage > 0.0 else (0.65 if is_crit else 0.30)
	if blocked:
		_block_timer = 0.18
		weight *= 0.55
		_squash = Vector2(1.12, 0.90)
	else:
		_flash_timer = 0.13 if is_crit else lerpf(0.09, 0.12, weight)
		_hurt_timer = HURT_TIME
		_squash = Vector2(lerpf(1.28, 1.42, weight), lerpf(0.74, 0.62, weight)) if is_crit else Vector2(lerpf(1.16, 1.30, weight), lerpf(0.84, 0.72, weight))
		if _sprite != null:
			_sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)

	var lean_dir: float = signf(push_dir.x) if absf(push_dir.x) > 0.12 else (1.0 if _sprite != null and _sprite.flip_h else -1.0)
	_hit_tilt = lean_dir * lerpf(0.16, 0.38, weight) * (1.25 if is_crit and not blocked else (0.45 if blocked else 1.0))
	if _sprite != null:
		_sprite.rotation = _hit_tilt

	var wr: Node = get_tree().get_first_node_in_group("world_root") if is_inside_tree() else null
	if wr != null and damage > 0.0:
		var layer: Node2D = wr.call("get_effects_layer") as Node2D if wr.has_method("get_effects_layer") else null
		if layer != null:
			CombatFx.impact(layer, global_position + Vector2(0.0, -7.0), push_dir if push_dir.length_squared() > 0.01 else Vector2(lean_dir, 0.0), weight, color, is_crit and not blocked)
		if not blocked and wr.has_method("add_shake"):
			wr.call("add_shake", lerpf(1.0, 3.4, weight) * (1.30 if is_crit else 1.0), push_dir)
		# Micro-pausa solo en críticos fuertes; en sala congela únicamente este sprite.
		if is_crit and not blocked and (weight >= 0.35 or is_champion):
			var pause_ms: int = clampi(int(round(lerpf(34.0, 56.0, weight))), DeathFx.HIT_STOP_MIN_MS, DeathFx.HIT_STOP_MAX_MS)
			if Net.is_online():
				_hit_freeze = float(pause_ms) / 1000.0
			else:
				var dfx: DeathFx = wr.get_node_or_null("DeathFx") as DeathFx
				if dfx != null:
					dfx.request_hit_stop(pause_ms, 0.06)


## Daño en el tiempo: sin empuje, sin crítico y sin activar efectos de golpe.
func take_dot_damage(amount: float, _damage_type: int, color: Color) -> void:
	if _dead or amount <= 0.0:
		return
	_show_damage(amount, color, false)
	if puppet:
		return # la vida la lleva el anfitrión
	provoke(net_last_hitter)
	hp = maxf(0.0, hp - amount)
	queue_redraw()
	if hp <= 0.0:
		_die()


func _show_damage(amount: float, color: Color, is_crit: bool) -> void:
	var txt: String = ("%d!" if is_crit else "%d") % maxi(1, int(round(amount)))
	var at: Vector2 = global_position + Vector2(randf_range(-5.0, 5.0), -18.0 if is_crit else -16.0)
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_floating_text"):
		wr.call("spawn_floating_text", at, txt, color, is_crit)
	else:
		EventBus.floating_text_requested.emit(at, txt, color)


func _die() -> void:
	if _dead:
		return
	_dead = true
	Net.world.foe_died(self, net_last_hitter, global_position, _knockback.normalized())
	_fall(net_last_hitter == Net.my_id())


# Lo que cada equipo hace al morir: experiencia y botín para todos; los efectos de matar, solo
# para quien dio el último golpe.
func _fall(mine: bool) -> void:
	var death_pos: Vector2 = global_position
	SoundManager.play_sfx(FoeBurst.sound_of(look), 0.14, -4.5)
	if is_champion:
		SoundManager.play_sfx("die_champion", 0.06, -4.0)
	GameState.gain_foe_xp(xp_reward, enemy_level)
	GameState.discover_character(CodexData.creature_id(look))
	if mine:
		EventBus.enemy_killed_by_player.emit(death_pos)
		var passives: PlayerPassives = PlayerPassives.of(get_tree())
		if passives != null and _doomed <= 0.0:
			passives.on_kill(self)
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_death_fx"):
		var burst_col: Color = Color("#4DA3FF") if is_champion and not is_guardian() else _death_color()
		wr.call("spawn_death_fx", look, death_pos + Vector2(0.0, -6.0), burst_col, _knockback.normalized(), is_champion)
	died.emit(self, death_pos)
	queue_free()


# --- Sala: marioneta y golpes ajenos -----------------------------------------------------

## Foto para los invitados (NetWorld.SNAP_BYTES bytes).
func net_write(buf: StreamPeerBuffer) -> void:
	buf.put_u32(net_id)
	buf.put_16(clampi(roundi(global_position.x * 8.0), -32768, 32767))
	buf.put_16(clampi(roundi(global_position.y * 8.0), -32768, 32767))
	buf.put_u8(maxi(0, _anim_names.find(_shown_anim)))
	buf.put_u8(clampi(_shown_frame, 0, 255))
	buf.put_u8((1 if _sprite.flip_h else 0) | (2 if status.slow_time > 0.0 else 0) | (4 if status.is_frozen() else 0) | (status.dot_bits() << 3))
	buf.put_u16(ceili(clampf(hp / maxf(1.0, max_hp), 0.0, 1.0) * 65535.0))
	buf.put_u8(clampi(roundi(_height * 4.0), 0, 255))
	buf.put_u8(roundi(fposmod(_guard_dir.angle(), TAU) / TAU * 255.0))
	var charge: float = _charge()
	buf.put_u8((NET_STATES.find(_state) << 4) | roundi(clampf(charge, 0.0, 1.0) * 15.0))


## buf llega justo detrás del número.
func net_read(buf: StreamPeerBuffer) -> void:
	var at := Vector2(float(buf.get_16()), float(buf.get_16())) / 8.0
	if _glide == null:
		_glide = Glide.new()
	_glide.push(at)
	if process_mode == Node.PROCESS_MODE_DISABLED:
		global_position = _glide.at # dormido no se anima, pero tiene que poder despertar donde está
	var anim: int = buf.get_u8()
	var frame: int = buf.get_u8()
	if _has_texture and anim < _anim_names.size():
		# Mordisco o disparo sin estado propio: se nota en que el gesto pasa a soltarse
		if _state == "" and _anim_names[anim] == "act" and frame >= CreatureArt.RELEASE_FRAME and not (_shown_anim == "act" and _shown_frame >= CreatureArt.RELEASE_FRAME):
			_near_sfx(_attack_id())
		_show_frame(_anim_names[anim], frame)
		if process_mode != Node.PROCESS_MODE_DISABLED: # dormido sigue recibiendo fotos
			_tread(_glide.velocity.length_squared() > 25.0)
	var bits: int = buf.get_u8()
	_sprite.flip_h = (bits & 1) != 0
	status.mirror((bits & 2) != 0, (bits & 4) != 0, bits >> 3)
	var life: float = float(buf.get_u16()) / 65535.0 * max_hp
	if _doomed <= 0.0:
		hp = life
	_height = float(buf.get_u8()) / 4.0
	_guard_dir = Vector2.from_angle(float(buf.get_u8()) / 255.0 * TAU)
	var tail: int = buf.get_u8()
	var next: String = NET_STATES[mini(tail >> 4, NET_STATES.size() - 1)]
	if next != _state:
		_state = next
		_state_sfx(next)
	_glow = float(tail & 15) / 15.0


func _puppet_step(delta: float) -> void:
	if status.any_active():
		status.tick(delta)
	_sprite.self_modulate = status.tint()
	_doomed = maxf(0.0, _doomed - delta)
	_anim_time += delta
	if alert != null:
		alert.tick(delta)
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_block_timer = maxf(0.0, _block_timer - delta)
	_spawn_timer = maxf(0.0, _spawn_timer - delta)
	if _flash_timer > 0.0:
		_sprite.modulate = Color(2.5, 2.5, 2.5)
	else:
		_sprite.modulate = _charge_tint(_glow) if _glow > 0.0 else _base_tint()
	if _glide != null:
		global_position = _glide.step(delta)
		velocity = _glide.velocity
	_step_hazards(delta * status.time_scale())
	FoeMoves.contact(self)
	_pose_sprite(delta)
	queue_redraw()
	# Las habilidades empujan escribiendo _knockback: aquí ese empujón viaja al anfitrión.
	if _knockback != Vector2.ZERO:
		Net.world.send_push(self, _knockback)
		_knockback = Vector2.ZERO


## Aviso del anfitrión sobre este enemigo.
func net_event(kind: String, args: Array) -> void:
	if kind == "curse":
		status.curse_from_host(args)
	if kind == "alert":
		alert = FoeAlert.new() if alert == null else alert
		alert.warn(self)
	if kind == "hazard":
		if _layer == null:
			_layer = HazardLayer.new()
			add_child(_layer)
		_layer.add.callv(args)


# Este jugador cree haberlo matado: sus efectos de matar salen ya, sin esperar al anfitrión.
func _expect_death(passives: PlayerPassives) -> void:
	if _doomed <= 0.0 and passives != null:
		_doomed = 0.5
		passives.on_kill(self)


## El anfitrión confirma la muerte.
func net_die(mine: bool, at: Vector2, push: Vector2) -> void:
	if _dead:
		return
	_dead = true
	global_position = at
	_knockback = push
	_fall(mine)


## Golpe de un invitado, ya calculado con sus pasivas.
func net_take_hit(amount: float, damage_type: int, is_crit: bool, blocked: bool, peer_id: int) -> void:
	if _dead:
		return
	net_last_hitter = peer_id
	provoke(peer_id)
	hp = maxf(0.0, hp - amount)
	var col: Color = Color("#FFD94A") if is_crit else GameEnums.damage_type_color(damage_type)
	_react(is_crit, blocked, amount, Vector2.ZERO, Color("#D8C8A8") if blocked else col)
	queue_redraw()
	if hp <= 0.0:
		_die()


## Traslado instantáneo (Permuta Sombría). El destino debe ser suelo firme.
func net_place(at: Vector2) -> void:
	global_position = at
	reset_physics_interpolation()
	if puppet:
		if _glide != null:
			_glide.at = Vector2.INF
			_glide.push(at)
		Net.world.send_place(self, at)
