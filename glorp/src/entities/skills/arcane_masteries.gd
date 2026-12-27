class_name ArcaneMasteries
extends RefCounted
## Maestrías con estado de Clérigo, Mago y Brujo. PlayerPassives y Player le avisan de cada
## suceso; los textos están en SkillMasteries.

const VOW_REGEN: float = 0.01
const MIND_LOW: float = 0.30
const ECHO_MANA: float = 100.0
const ORB_FLARE: float = 1.5
const CLEARCAST_BANK: int = 2     ## Cargas guardadas además de la activa
const LOW_LIFE: float = 0.35
const HUNT_TIME: float = 3.0
const BLOOD_WINDOW: float = 4.0
const CHALICE_RANGE: float = 90.0
const FROST_RADIUS: float = 46.0

## Segunda activación pendiente: id de habilidad -> SkillEntity con recast().
var recasts: Dictionary = {}
var orb_flare: float = 0.0
var clearcast_bank: int = 0
var echo_mana: float = 0.0
var echo_ready: bool = false
var hunt_timer: float = 0.0
var blood_paid: float = 0.0
var blood_timer: float = 0.0

var _player: Player = null
var _hit_id: int = 0
var _hit_frame: int = -1
var _hit_lethal: bool = false
var _chalice_pool: float = 0.0
var _chalice_cd: float = 0.0


func _init(p_player: Player) -> void:
	_player = p_player
	EventBus.player_died.connect(clear)


## Al morir no queda nada pendiente.
func clear() -> void:
	recasts.clear()
	orb_flare = 0.0
	clearcast_bank = 0
	echo_mana = 0.0
	echo_ready = false
	hunt_timer = 0.0
	blood_paid = 0.0
	blood_timer = 0.0
	_chalice_pool = 0.0


func tick(delta: float) -> void:
	orb_flare = maxf(0.0, orb_flare - delta)
	hunt_timer = maxf(0.0, hunt_timer - delta)
	_chalice_cd = maxf(0.0, _chalice_cd - delta)
	blood_timer = maxf(0.0, blood_timer - delta)
	if blood_timer <= 0.0:
		blood_paid = 0.0
	var stats: ComputedStats = GameState.computed_stats
	if stats == null or GameState.current_hp <= 0.0:
		return
	# Voto de Luz: el escudo en pie cura.
	if GameState.current_shield > 0.0 and GameState.current_hp < stats.max_hp and GameState.is_mastered("cleric_vow"):
		GameState.current_hp = minf(stats.max_hp, GameState.current_hp + stats.max_hp * VOW_REGEN * delta)
	# Mente Cristalina: sin apenas maná, la regeneración se triplica.
	if GameState.current_mana < stats.max_mana * MIND_LOW and GameState.is_mastered("mage_mind"):
		GameState.current_mana = minf(stats.max_mana, GameState.current_mana + stats.mana_regen * 2.0 * delta)


# --- Lanzamientos ---------------------------------------------------------------

func offer_recast(skill_id: String, entity: SkillEntity) -> void:
	recasts[skill_id] = entity


## Habilidad en espera pulsada otra vez: true si había una segunda activación.
func try_recast(skill_id: String) -> bool:
	var entity: Variant = recasts.get(skill_id)
	if not is_instance_valid(entity) or (entity as Node).is_queued_for_deletion():
		recasts.erase(skill_id)
		return false
	recasts.erase(skill_id)
	(entity as Object).call("recast")
	return true


## Tras lanzar con éxito. `paid` es lo que devolvió pay_cost(). Devuelve el factor de la espera.
func after_cast(paid: Dictionary) -> float:
	if GameState.is_mastered("mage_orbs"):
		orb_flare = ORB_FLARE
	if bool(paid["clearcast"]) and clearcast_bank > 0:
		clearcast_bank -= 1
		_player.passives.clearcast = true
	if float(paid["hp"]) > 0.0 and GameState.is_mastered("warlock_blood_magic"):
		blood_paid += float(paid["hp"])
		blood_timer = BLOOD_WINDOW
	var factor: float = 1.0
	if echo_ready:
		echo_ready = false
		factor = 0.5
		EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -26.0), "¡Eco!", Color("#A6E9FF"))
	if GameState.is_mastered("mage_echo"):
		echo_mana += float(paid["mana"])
		if echo_mana >= ECHO_MANA:
			echo_mana -= ECHO_MANA
			echo_ready = true
	return factor


# --- Golpes y muertes -----------------------------------------------------------

## Antes de aplicar un golpe ya calculado: ¿bastaba el daño para matar?
func note_hit(enemy: Node2D, amount: float) -> void:
	_hit_id = enemy.get_instance_id()
	_hit_frame = Engine.get_physics_frames()
	_hit_lethal = maxf(1.0, amount) >= float(enemy.get("hp"))


## Miseria Compuesta: golpear alarga todos los males.
func after_hit(status: StatusEffects) -> void:
	if status == null or status.dots.is_empty() or not GameState.is_mastered("warlock_misery"):
		return
	for id: Variant in status.dots:
		var d: Dictionary = status.dots[id] as Dictionary
		d["time"] = maxf(float(d["time"]), minf(12.0, float(d["time"]) + 1.0))


## Lucidez Prismática: con una carga activa, las siguientes se guardan.
func can_bank_clearcast() -> bool:
	return clearcast_bank < CLEARCAST_BANK and GameState.is_mastered("mage_clearcast")


func on_kill(enemy: Node2D) -> void:
	var stats: ComputedStats = GameState.computed_stats
	var here: Vector2 = enemy.global_position
	if GameState.is_mastered("cleric_martyr"):
		_player.passives.last_stand_cd = maxf(0.0, _player.passives.last_stand_cd - 2.0)
	if blood_paid > 0.0:
		GameState.current_hp = minf(stats.max_hp, GameState.current_hp + blood_paid)
		GameState.spend_mana(0.0)
		VfxArcane.play(_player, "wisp", here + Vector2(0.0, -8.0), {"to": _player.global_position - here})
		EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -20.0), "+%d" % int(round(blood_paid)), Color("#FF63A5"))
		blood_paid = 0.0
	# Ejecutado = el golpe solo no lo mataba y aun así cayó en ese mismo instante.
	var reaped: bool = _hit_id == enemy.get_instance_id() and _hit_frame == Engine.get_physics_frames() and not _hit_lethal
	if reaped and GameState.is_mastered("warlock_execute"):
		hunt_timer = HUNT_TIME
		_player.reset_dash()
		VfxArcane.play(_player, "hunt", _player.global_position, {"follow": _player})
	if GameState.is_mastered("warlock_harvest"):
		var soul := ReapedSoul.new()
		soul.damage = 8.0 + stats.dark_damage * 0.5
		soul.position = here + Vector2(0.0, -10.0)
		# El enemigo muere a menudo dentro de un aviso de colisión: el alma nace al acabar.
		_player.get_parent().add_child.call_deferred(soul)
	_shatter_frozen(enemy, here)


## Escarcha Quebradiza: el que muere helado estalla y enfría a los de al lado.
func _shatter_frozen(enemy: Node2D, here: Vector2) -> void:
	var status: StatusEffects = enemy.get("status") as StatusEffects
	if status == null or not (status.slow_time > 0.0 or status.is_frozen()) or not GameState.is_mastered("mage_brittle"):
		return
	VfxArcane.play(_player, "shatter", here, {"radius": FROST_RADIUS})
	SoundManager.play_sfx("frost", 0.12, -8.0)
	var dmg: float = 8.0 + float(GameState.computed_stats.attributes.intelligence) * 0.9
	for other: Node2D in SkillContext.enemies_in(_player.get_tree(), here, FROST_RADIUS):
		if other == enemy or not SkillContext.is_alive(other):
			continue
		(other.get("status") as StatusEffects).apply_slow(0.30, 2.0)
		other.call("take_damage", dmg, GameEnums.DamageType.WHITE_MAGIC, false, PlayerPassives.SRC_INDIRECT)


func move_mult() -> float:
	return 1.20 if hunt_timer > 0.0 else 1.0


# --- Vida y escudo --------------------------------------------------------------

## Pacto Sanguíneo: malherido, todo lo que cura el robo de vida y las habilidades rinde más.
func heal_mult() -> float:
	if GameState.current_hp < GameState.computed_stats.max_hp * LOW_LIFE and GameState.is_mastered("warlock_pact"):
		return 1.5
	return 1.0


## Cáliz Rebosante: da escudo y, si ya no cabe, lo que sobra cae sobre el enemigo más cercano.
func pour_shield(amount: float) -> void:
	var before: float = GameState.current_shield
	GameState.add_shield(amount)
	if not GameState.is_mastered("cleric_chalice"):
		return
	_chalice_pool = minf(60.0, _chalice_pool + maxf(0.0, amount - (GameState.current_shield - before)))
	if _chalice_pool < 6.0 or _chalice_cd > 0.0:
		return
	var here: Vector2 = _player.global_position
	var target: Node2D = SkillContext.nearest_enemy(_player.get_tree(), here, CHALICE_RANGE)
	if target == null:
		return
	_chalice_cd = 0.5
	VfxArcane.play(_player, "light_drop", here + Vector2(0.0, -14.0), {"to": target.global_position - here + Vector2(0.0, 7.0)})
	target.call("take_damage", _chalice_pool, GameEnums.DamageType.WHITE_MAGIC, false, PlayerPassives.SRC_INDIRECT)
	_chalice_pool = 0.0


## Vidriera Quebrada: ocho cristales salen despedidos y atraviesan.
func throw_glass(dmg: float) -> void:
	if not GameState.is_mastered("cleric_retribution"):
		return
	for i: int in range(8):
		_throw_shard.call_deferred(Vector2.from_angle(TAU * float(i) / 8.0 + 0.2), dmg)


func _throw_shard(dir: Vector2, dmg: float) -> void:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return
	var proj: Projectile = _player.spawn_projectile(_player.global_position + Vector2(0.0, -6.0) + dir * 8.0, dir, 210.0, dmg, GameEnums.DamageType.WHITE_MAGIC, "proj_holy", 0.7, true, false, 0.0)
	if proj != null:
		proj.hit_source = PlayerPassives.SRC_INDIRECT
	ArcaneSkin.dress(proj, "glass", true)
