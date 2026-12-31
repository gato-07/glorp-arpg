class_name PlayerPassives
extends RefCounted
## Estado y reglas de las pasivas con mecánica propia. Se consultan por special_tag.

const SRC_DIRECT: int = 0    ## Golpe del jugador (arma o habilidad)
const SRC_INDIRECT: int = 1  ## Invocaciones, minas y zonas: no consumen Emboscada ni activan efectos de golpe

const FRENZY_MAX: int = 5
const FRENZY_TIME: float = 5.0
const POISON_STACKS: int = 5
const GRUDGE_MAX: int = 5
const GRUDGE_TIME: float = 5.0
const HIVE_MAX: int = 5
const HIVE_GROUPS: Array[String] = ["turrets", "hornet_drones", "skill_mines", "tesla_fences"]

## Tope de curación continua (Player.apply_leech): parte de la Vida máxima por segundo y cuánto se
## puede guardar sin usar, en segundos.
const HEAL_CAP: float = 0.03
const HEAL_CAP_STORE: float = 1.5
## Segundos sin dar ni recibir golpes para que vuelva la regeneración completa, y la que queda en pelea.
const FIGHT_TIME: float = 5.0
const FIGHT_REGEN: float = 0.05
## Maná que se recupera pegando o matando (Cosecha, Diezmo): parte de la barra por segundo y segundos
## que se guardan sin usar. Nunca paga la rotación.
const MANA_CAP: float = 0.01
const MANA_CAP_STORE: float = 8.0
## Segundos entre dos Lucideces.
const CLEARCAST_WAIT: float = 15.0
## Contrato de Sangre: parte de la Vida máxima por cada parte de la barra que falta.
const BLOOD_PRICE: Array[float] = [1.2, 1.0, 0.8]
const DASH_SHIELD_WAIT: float = 6.0

var heal_room: float = HEAL_CAP * HEAL_CAP_STORE
var mana_room: float = MANA_CAP * MANA_CAP_STORE
var clearcast_cd: float = 0.0
var fight_timer: float = 0.0
var dash_shield_cd: float = 0.0
var tithe_cd: float = 0.0
var clearcast: bool = false
var frenzy_stacks: int = 0
var frenzy_timer: float = 0.0
var last_stand_cd: float = 0.0
var retribution_cd: float = 0.0
var plating_cd: float = 0.0
var ambush_timer: float = 0.0
var ambush_bonus: float = 0.0
var totem_timer: float = 0.0
var totem_bonus: float = 0.0

var avatar_timer: float = 0.0
var avatar_bonus: float = 0.0
var grudge_stacks: int = 0
var grudge_timer: float = 0.0
## Entidades vivas de Voto de Represalia y Negarse a Morir (null si no hay).
var guard: HolyGuard = null
var undying: UndyingRage = null
## Maestrías de Clérigo, Mago y Brujo.
var arcane: ArcaneMasteries = null

## Maestrías de Ingeniero, Ninja y Orco.
var clock: float = 0.0
var coil_cd: float = 0.0
var smoke_timer: float = 0.0
var swift_timer: float = 0.0
var grudge_cd: float = 0.0
## id de habilidad -> entidad con recast(): segunda activación sin coste.
var recasts: Dictionary = {}
var _device_hit: int = 0
var _splash_frame: int = -1

var _ambush_frame: int = -1
var _player: Player = null


func _init(p_player: Player) -> void:
	_player = p_player
	arcane = ArcaneMasteries.new(p_player)


static func _by_rank(rank: int, values: Array) -> float:
	return 0.0 if rank <= 0 else float(values[mini(rank, values.size()) - 1])


static func of(tree: SceneTree) -> PlayerPassives:
	var p: Player = tree.get_first_node_in_group("player") as Player if tree != null else null
	return p.passives if p != null else null


# --- Ingeniero: Reloj Desbocado -------------------------------------------------
static func overclock_rate() -> float:
	return 1.0 + _by_rank(GameState.get_tag_rank("overclock"), [0.25, 0.50])


static func overclock_extra_time() -> float:
	return _by_rank(GameState.get_tag_rank("overclock"), [2.0, 4.0])


func tick(delta: float) -> void:
	arcane.tick(delta)
	clock += delta
	heal_room = minf(HEAL_CAP * HEAL_CAP_STORE, heal_room + HEAL_CAP * delta)
	mana_room = minf(MANA_CAP * MANA_CAP_STORE, mana_room + MANA_CAP * delta)
	clearcast_cd = maxf(0.0, clearcast_cd - delta)
	fight_timer = maxf(0.0, fight_timer - delta)
	dash_shield_cd = maxf(0.0, dash_shield_cd - delta)
	tithe_cd = maxf(0.0, tithe_cd - delta)
	coil_cd = maxf(0.0, coil_cd - delta)
	smoke_timer = maxf(0.0, smoke_timer - delta)
	swift_timer = maxf(0.0, swift_timer - delta)
	grudge_cd = maxf(0.0, grudge_cd - delta)
	last_stand_cd = maxf(0.0, last_stand_cd - delta)
	retribution_cd = maxf(0.0, retribution_cd - delta)
	plating_cd = maxf(0.0, plating_cd - delta)
	ambush_timer = maxf(0.0, ambush_timer - delta)
	if _ambush_frame >= 0 and Engine.get_physics_frames() != _ambush_frame:
		ambush_timer = 0.0
	totem_timer = maxf(0.0, totem_timer - delta)
	avatar_timer = maxf(0.0, avatar_timer - delta)
	grudge_timer = maxf(0.0, grudge_timer - delta)
	if grudge_timer <= 0.0:
		grudge_stacks = 0
	if frenzy_timer > 0.0:
		frenzy_timer = maxf(0.0, frenzy_timer - delta)
		if frenzy_timer <= 0.0:
			frenzy_stacks = 0


## Parte de la regeneración de Vida que funciona ahora.
func regen_share() -> float:
	return FIGHT_REGEN if fight_timer > 0.0 else 1.0


# --- Golpes salientes -----------------------------------------------------------
func prime_ambush(duration: float, bonus: float) -> void:
	ambush_timer = duration
	ambush_bonus = bonus
	_ambush_frame = -1


## Ajusta daño y crítico antes de aplicarse. Devuelve {amount, crit}.
func modify_hit(enemy: Node2D, amount: float, is_crit: bool, source: int, damage_type: int = -1) -> Dictionary:
	fight_timer = FIGHT_TIME
	if totem_timer > 0.0:
		amount *= 1.0 + totem_bonus
	if damage_type == GameEnums.DamageType.WHITE_MAGIC:
		amount *= 1.0 + GameState.buffs.value_of(DawnBell.BUFF_ID)
	if source == SRC_DIRECT and avatar_timer > 0.0:
		amount *= 1.0 + avatar_bonus
	amount *= _mastery_mult(enemy)
	if source == SRC_DIRECT and ambush_timer > 0.0:
		# Un único golpe, aunque alcance a varios enemigos en el mismo instante.
		var frame: int = Engine.get_physics_frames()
		if _ambush_frame < 0:
			_ambush_frame = frame
			_player.break_stealth()
		if frame == _ambush_frame:
			if not is_crit:
				is_crit = true
				amount *= GameState.computed_stats.crit_multiplier
			amount *= 1.0 + ambush_bonus
	if enemy.is_in_group("boss"):
		var er: int = GameState.get_tag_rank("execute")
		if er > 0 and float(enemy.get("hp")) <= float(enemy.get("max_hp")) * execute_threshold():
			amount *= 1.0 + _by_rank(er, [0.15, 0.25, 0.35])
	arcane.note_hit(enemy, amount)
	_forge_on_hit(enemy, amount, source)
	return {"amount": amount, "crit": is_crit}


## Pasivas de maestría que dependen del estado del enemigo o del jugador.
func _mastery_mult(enemy: Node2D) -> float:
	var mult: float = 1.0
	var status: StatusEffects = enemy.get("status") as StatusEffects
	if status != null:
		if status.slow_time > 0.0 or status.is_frozen():
			mult *= 1.0 + _by_rank(GameState.get_tag_rank("brittle"), [0.12, 0.20, 0.28])
		# Costura Abierta vale para cualquiera que pegue; suma con Miseria, con un tope común.
		mult *= 1.0 + minf(CurseBook.MAX_OPEN, status.curse_power("seam") + float(status.ills()) * _by_rank(GameState.get_tag_rank("misery"), CurseBook.MISERY))
	var hive: int = GameState.get_tag_rank("hive")
	if hive > 0:
		mult *= 1.0 + float(active_devices()) * _by_rank(hive, [0.02, 0.03, 0.04])
	if float(enemy.get("hp")) > float(enemy.get("max_hp")) * 0.90:
		mult *= 1.0 + _by_rank(GameState.get_tag_rank("first_cut"), [0.20, 0.35, 0.50])
	mult *= 1.0 + float(grudge_stacks) * _by_rank(GameState.get_tag_rank("grudge"), [0.04, 0.06, 0.08])
	return mult


## Aparatos del Ingeniero en pie (tope HIVE_MAX).
func active_devices() -> int:
	var n: int = 0
	for g: String in HIVE_GROUPS:
		n += _player.get_tree().get_node_count_in_group(g)
	return mini(HIVE_MAX, n)


static func execute_threshold() -> float:
	return _by_rank(GameState.get_tag_rank("execute"), [0.10, 0.15, 0.20])


# --- Maestrías de Ingeniero, Ninja y Orco -----------------------------------------

## Justo antes de aplicar un golpe (mate o no).
func _forge_on_hit(enemy: Node2D, amount: float, source: int) -> void:
	_device_hit = enemy.get_instance_id() if source == SRC_INDIRECT else 0
	if source != SRC_DIRECT:
		return
	var hp: float = float(enemy.get("hp"))
	if GameState.is_mastered("orc_bloodfury") and GameState.current_hp < GameState.computed_stats.max_hp * 0.35:
		_player.apply_leech(minf(amount, hp) * 0.03)
	if GameState.is_mastered("ninja_first_cut") and hp > float(enemy.get("max_hp")) * 0.90 and not enemy.has_meta("first_cut"):
		enemy.set_meta("first_cut", true)
		(enemy.get("status") as StatusEffects).apply_freeze(0.4)
		swift_timer = 2.0
		VfxForge.play("cross", enemy.global_position + Vector2(0.0, -7.0), {"ramp": "jade", "radius": 11.0, "life": 0.3})
	if frenzy_stacks >= FRENZY_MAX and GameState.is_mastered("orc_frenzy") and _splash_frame != Engine.get_physics_frames():
		_splash_frame = Engine.get_physics_frames()
		VfxForge.play("drops", enemy.global_position + Vector2(0.0, -6.0), {"ramp": "blood", "radius": 40.0, "amount": 12, "aim": (enemy.global_position - _player.global_position).normalized()})
		for other: Node2D in SkillContext.enemies_in(enemy.get_tree(), enemy.global_position, 40.0):
			if other != enemy:
				other.call("take_damage", amount * 0.30, GameEnums.DamageType.PHYSICAL, false, SRC_INDIRECT)


## Bobinado Sobrecargado: el golpe directo suelta un arco cada 5 s.
func _coil_arc(enemy: Node2D) -> void:
	if coil_cd > 0.0 or not GameState.is_mastered("eng_coil"):
		return
	coil_cd = 5.0
	SoundManager.play_sfx("tesla_zap", 0.12, -9.0)
	_player.trigger_chain_lightning(enemy, 10.0 + GameState.computed_stats.tech_damage * 0.9, 3)


## Enjambre Biomecánico: escudo por enemigo alcanzado con un arco propio.
func on_tesla_arc(struck: int) -> void:
	if struck > 0 and GameState.is_mastered("eng_swarm"):
		GameState.add_shield(minf(4.0, float(struck)))
		VfxForge.play("plates", _player.global_position, {"follow": _player, "amount": mini(6, struck + 1), "life": 0.35})


## Reloj Desbocado: las muertes que causan los aparatos los mantienen en marcha.
func _extend_devices() -> void:
	for g: String in ["turrets", "hornet_drones"]:
		for n: Node in _player.get_tree().get_nodes_in_group(g):
			n.call("extend_life", 1.0, 5.0)


func on_dash() -> void:
	for step: Node in _player.get_tree().get_nodes_in_group(EndlessStep.GROUP):
		(step as EndlessStep).note_dash(_player)
	if GameState.is_mastered("ninja_agility"):
		_player.cut_skill_cooldowns(0.6)


## Clones de Sombra: uno se sacrifica ante un golpe fuerte.
func try_decoy(raw: float, damage_type: int) -> bool:
	if not GameState.is_mastered("ninja_clones"):
		return false
	var stats: ComputedStats = GameState.computed_stats
	if _incoming(raw, damage_type) <= stats.max_hp * 0.15:
		return false
	for n: Node in _player.get_tree().get_nodes_in_group("shadow_clones"):
		if not n.is_queued_for_deletion() and bool(n.call("sacrifice", _player)):
			return true
	return false


## Lo que quitaría ese golpe, con la dureza de la zona ya contada.
func _incoming(raw: float, damage_type: int) -> float:
	var zone: float = ZoneDifficulty.damage_mult(ZoneRegistry.step_of(GameState.current_zone_id))
	return StatCalculator.calculate_incoming_damage(raw * incoming_mult() * zone, damage_type, GameState.computed_stats)


## Piel de Hierro: recorta el golpe para que no pase del 30% de la Vida.
func cap_hit(raw: float, damage_type: int) -> float:
	if not GameState.is_mastered("orc_thick_skin"):
		return raw
	var stats: ComputedStats = GameState.computed_stats
	var hit: float = _incoming(raw, damage_type)
	var cap: float = stats.max_hp * 0.30
	if hit <= cap:
		return raw
	VfxForge.play("spark", _player.global_position + Vector2(0.0, -9.0), {"ramp": "steel", "radius": 13.0})
	return raw * cap / hit


## Segunda activación pendiente. Devuelve true si la pulsación se gastó en ella.
func try_recast(skill_id: String) -> bool:
	var entity: Variant = recasts.get(skill_id)
	recasts.erase(skill_id)
	if not is_instance_valid(entity) or (entity as Node).is_queued_for_deletion():
		return false
	(entity as Node).call("recast")
	return true


## Rencor al llegar a la última carga: empujón y escudo.
func _grudge_break(here: Vector2, tree: SceneTree) -> void:
	if grudge_stacks < GRUDGE_MAX or grudge_cd > 0.0 or not GameState.is_mastered("orc_grudge"):
		return
	grudge_cd = 12.0
	GameState.add_shield(GameState.computed_stats.max_hp * 0.10)
	SoundManager.play_sfx("heavy_slam", 0.10, -9.0)
	VfxForge.play("roar", here, {"ramp": "blood", "radius": 60.0, "life": 0.4})
	VfxForge.play("plates", here, {"follow": _player, "amount": 6, "gold": true, "life": 0.5})
	for enemy: Node2D in SkillContext.enemies_in(tree, here, 60.0):
		if enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", (enemy.global_position - here).normalized() * 230.0)


## Tras aplicar un golpe a un enemigo que sigue vivo.
func after_hit(enemy: Node2D, dealt: float, dmg_type: int, is_crit: bool, source: int) -> void:
	if source != SRC_DIRECT:
		return
	_coil_arc(enemy)
	var status: StatusEffects = enemy.get("status") as StatusEffects
	arcane.after_hit(status)
	_collect_tithe(status)
	CurseBook.evil_eye(_player, enemy)
	var vr: int = GameState.get_tag_rank("venom")
	if vr > 0 and randf() < _by_rank(vr, [0.45, 0.65, 0.85]):
		var dex: float = float(GameState.computed_stats.attributes.dexterity)
		status.apply_dot("poison", 2.4 + dex * 0.25, 5.0, GameEnums.DamageType.PHYSICAL, POISON_STACKS)
		if GameState.is_mastered("ninja_venom") and int((status.dots["poison"] as Dictionary)["stacks"]) >= POISON_STACKS and float(enemy.get_meta("numb_until", -1.0)) <= clock:
			enemy.set_meta("numb_until", clock + 6.0)
			status.apply_freeze(1.0)
			VfxForge.play("smoke", enemy.global_position + Vector2(0.0, -6.0), {"ramp": "jade", "radius": 14.0, "amount": 6, "life": 0.45})
	var br: int = GameState.get_tag_rank("bleed")
	if br > 0 and is_crit and dmg_type == GameEnums.DamageType.PHYSICAL:
		status.apply_dot("bleed", dealt * _by_rank(br, [0.70, 1.05, 1.40]) / 4.0, 4.0, GameEnums.DamageType.PHYSICAL)


## Diezmo de Sangre: cura a quien golpea al maldito, sea o no el Brujo.
func _collect_tithe(status: StatusEffects) -> void:
	if tithe_cd > 0.0 or not status.has_curse("tithe"):
		return
	tithe_cd = CurseBook.TITHE_EVERY
	_player.apply_leech(GameState.computed_stats.max_hp * status.curse_power("tithe"))
	if GameState.is_mastered("warlock_tithe"):
		gain_mana(GameState.computed_stats.max_mana * CurseBook.TITHE_MANA)


## Se llama por cada golpe directo, mate o no.
func on_hit_landed(is_crit: bool, source: int) -> void:
	if source == SRC_DIRECT:
		for choir: Node in _player.get_tree().get_nodes_in_group(DawnChoir.GROUP):
			(choir as DawnChoir).note_hit()
	if source != SRC_DIRECT or not is_crit or clearcast_cd > 0.0 or (clearcast and not arcane.can_bank_clearcast()):
		return
	var cr: int = GameState.get_tag_rank("clearcast")
	if cr > 0 and randf() < _by_rank(cr, [0.25, 0.40, 0.55]):
		if clearcast:
			arcane.clearcast_bank += 1
		clearcast = true
		clearcast_cd = CLEARCAST_WAIT
		var text: String = "¡Lucidez!" if arcane.clearcast_bank == 0 else "¡Lucidez ×%d!" % (arcane.clearcast_bank + 1)
		EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -26.0), text, Color("#74C7FF"))


func on_kill(enemy: Node2D) -> void:
	arcane.on_kill(enemy)
	for avatar: Node in _player.get_tree().get_nodes_in_group("void_avatars"):
		(avatar as VoidAvatar).on_kill()
	if GameState.get_tag_rank("kill_frenzy") > 0:
		frenzy_stacks = mini(FRENZY_MAX, frenzy_stacks + 1)
		frenzy_timer = FRENZY_TIME
	if _device_hit == enemy.get_instance_id() and GameState.is_mastered("eng_overclock"):
		_extend_devices()
	if GameState.is_mastered("orc_bleed") and enemy.get("status") != null and (enemy.get("status") as StatusEffects).has_dot("bleed"):
		_player.apply_leech(GameState.computed_stats.max_hp * 0.02)
		VfxForge.play("drops", enemy.global_position + Vector2(0.0, -6.0), {"ramp": "blood", "radius": 26.0, "amount": 10, "aim": (_player.global_position - enemy.global_position).normalized()})
	# Estigma Voraz: la maldición salta a los enemigos cercanos.
	var status: StatusEffects = enemy.get("status") as StatusEffects
	if status == null or not status.has_dot("agony"):
		return
	var d: Dictionary = status.dots["agony"] as Dictionary
	var left: int = int(d["spread"])
	for other: Node2D in SkillContext.enemies_in(enemy.get_tree(), enemy.global_position, 80.0):
		if left <= 0:
			break
		var st: StatusEffects = other.get("status") as StatusEffects
		if other == enemy or st == null or st.has_dot("agony"):
			continue
		st.apply_dot("agony", float(d["dps"]), WarlockSkills.AGONY_TIME, int(d["type"]), 1, int(d["spread"]))
		CurseBook.hand_down(status, st)
		VfxArcane.play(_player, "brand", other.global_position, {"follow": other, "to": enemy.global_position - other.global_position, "colors": VfxArcane.VOID})
		left -= 1


func attack_speed_mult() -> float:
	return 1.0 + float(frenzy_stacks) * _by_rank(GameState.get_tag_rank("kill_frenzy"), [0.03, 0.045, 0.06])


func move_speed_mult() -> float:
	return (1.0 + float(frenzy_stacks) * _by_rank(GameState.get_tag_rank("kill_frenzy"), [0.01, 0.015, 0.02])) * arcane.move_mult() * (1.2 if swift_timer > 0.0 else 1.0) * (1.0 + FieldBattery.haste_at(_player.get_tree(), _player.global_position))


# --- Coste de maná --------------------------------------------------------------
## Maná ganado al pegar o matar, con su tope. Devuelve lo que entró.
func gain_mana(amount: float) -> float:
	var top: float = GameState.computed_stats.max_mana
	var got: float = clampf(minf(amount, mana_room * top), 0.0, maxf(0.0, top - GameState.current_mana))
	mana_room = maxf(0.0, mana_room - got / top)
	GameState.current_mana += got
	return got


## Paga el coste. Devuelve {ok, power, mana, hp, clearcast}; con refund() se deshace.
func pay_cost(cost: float) -> Dictionary:
	var paid: Dictionary = {"ok": true, "power": 1.0, "mana": 0.0, "hp": 0.0, "clearcast": false}
	if cost <= 0.0:
		return paid
	if clearcast:
		clearcast = false
		paid["clearcast"] = true
		return paid
	if GameState.current_mana >= cost:
		GameState.spend_mana(cost)
		paid["mana"] = cost
		return paid
	var rank: int = GameState.get_tag_rank("blood_pact")
	var stats: ComputedStats = GameState.computed_stats
	var hp_cost: float = (cost - GameState.current_mana) / stats.max_mana * stats.max_hp * _by_rank(rank, BLOOD_PRICE)
	if rank <= 0 or GameState.current_hp <= hp_cost + 1.0:
		paid["ok"] = false
		return paid
	paid["mana"] = GameState.current_mana
	paid["hp"] = hp_cost
	paid["power"] = 1.0 + _by_rank(rank, [0.15, 0.25, 0.35])
	GameState.current_hp -= hp_cost
	GameState.spend_mana(GameState.current_mana)
	return paid


func refund(paid: Dictionary) -> void:
	clearcast = clearcast or bool(paid["clearcast"])
	GameState.current_hp = minf(GameState.computed_stats.max_hp, GameState.current_hp + float(paid["hp"]))
	GameState.current_mana = minf(GameState.computed_stats.max_mana, GameState.current_mana + float(paid["mana"]))
	GameState.spend_mana(0.0)


## Un golpe fallado por Mal de Ojo.
func show_miss() -> void:
	EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -18.0), "¡Falla!", Color("#FFE27A"))


# --- Daño recibido --------------------------------------------------------------
func try_dodge() -> bool:
	var chance: float = _by_rank(GameState.get_tag_rank("evasion"), [0.08, 0.14, 0.20]) + (0.30 if smoke_timer > 0.0 else 0.0)
	if randf() >= chance:
		return false
	if GameState.is_mastered("ninja_evasion"):
		NinjaSkills.counter_volley(_player)
	return true


## Voto de Represalia: true si la guardia bloquea el golpe.
func try_guard() -> bool:
	if not is_instance_valid(guard) or guard.is_queued_for_deletion():
		return false
	guard.on_block()
	return true


## Negarse a Morir: guarda el daño y sujeta la Vida en 1.
func hold_undying(taken: float) -> void:
	if not is_instance_valid(undying) or undying.is_queued_for_deletion():
		return
	undying.stored += taken
	if GameState.current_hp < 1.0:
		GameState.current_hp = 1.0
		GameState.spend_mana(0.0)


## Cáliz Rebosante: curación sobrante -> escudo. Devuelve true si la aprovechó.
func overheal(amount: float) -> bool:
	var ratio: float = _by_rank(GameState.get_tag_rank("overheal"), [0.30, 0.45, 0.60])
	if ratio <= 0.0 or amount <= 0.0:
		return false
	arcane.pour_shield(amount * ratio)
	return true


func incoming_mult() -> float:
	return 1.0 - _by_rank(GameState.get_tag_rank("reactive_plating"), [0.05, 0.10, 0.15])


func after_damaged(shield_before: float) -> void:
	var stats: ComputedStats = GameState.computed_stats
	var here: Vector2 = _player.global_position
	var tree: SceneTree = _player.get_tree()

	if GameState.get_tag_rank("grudge") > 0:
		grudge_stacks = mini(GRUDGE_MAX, grudge_stacks + 1)
		grudge_timer = GRUDGE_TIME
		_grudge_break(here, tree)

	var rr: int = GameState.get_tag_rank("shield_retribution")
	if rr > 0 and retribution_cd <= 0.0 and shield_before > 0.0 and GameState.current_shield <= 0.0:
		retribution_cd = 1.0
		SoundManager.play_sfx("holy_smite", 0.08, -6.0)
		VfxArcane.play(_player, "glass_burst", here, {"radius": 70.0})
		for enemy: Node2D in SkillContext.enemies_in(tree, here, 70.0):
			if enemy.has_method("apply_knockback"):
				enemy.call("apply_knockback", (enemy.global_position - here).normalized() * 170.0)
			enemy.call("take_damage", (16.0 + stats.white_damage * 1.6) * (1.0 + 0.25 * float(rr - 1)), GameEnums.DamageType.WHITE_MAGIC, false, SRC_INDIRECT)
		arcane.throw_glass(6.0 + stats.white_damage * 0.6)

	var pr: int = GameState.get_tag_rank("reactive_plating")
	if pr > 0 and plating_cd <= 0.0:
		var target: Node2D = SkillContext.nearest_enemy(tree, here, 90.0)
		if target != null:
			plating_cd = 1.5
			SoundManager.play_sfx("tesla_zap", 0.12, -9.0)
			EngineerSkills.plating_arc(_player, target, (8.0 + stats.tech_damage * 0.9) * (1.0 + 0.25 * float(pr - 1)))


## Reliquia del Mártir: evita la muerte. Devuelve true si salvó al jugador.
func try_last_stand() -> bool:
	var rank: int = GameState.get_tag_rank("last_stand")
	if rank <= 0 or last_stand_cd > 0.0:
		return false
	last_stand_cd = _by_rank(rank, [120.0, 90.0])
	GameState.current_hp = GameState.computed_stats.max_hp * _by_rank(rank, [0.20, 0.30])
	GameState.spend_mana(0.0)
	SoundManager.play_sfx("holy_smite", 0.02, -3.5)
	VfxArcane.play(_player, "martyr", _player.global_position, {"radius": 60.0, "follow": _player})
	EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -26.0), "¡Mártir!", Color("#FFF3A8"))
	return true
