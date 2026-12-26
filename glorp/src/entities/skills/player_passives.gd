class_name PlayerPassives
extends RefCounted
## Estado y reglas de las pasivas con mecánica propia. Se consultan por special_tag.

const SRC_DIRECT: int = 0    ## Golpe del jugador (arma o habilidad)
const SRC_INDIRECT: int = 1  ## Invocaciones, minas y zonas: no consumen Emboscada ni activan efectos de golpe

const FRENZY_MAX: int = 5
const FRENZY_TIME: float = 5.0
const POISON_STACKS: int = 5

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

var _ambush_frame: int = -1
var _player: Player = null


func _init(p_player: Player) -> void:
	_player = p_player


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
	last_stand_cd = maxf(0.0, last_stand_cd - delta)
	retribution_cd = maxf(0.0, retribution_cd - delta)
	plating_cd = maxf(0.0, plating_cd - delta)
	ambush_timer = maxf(0.0, ambush_timer - delta)
	if _ambush_frame >= 0 and Engine.get_physics_frames() != _ambush_frame:
		ambush_timer = 0.0
	totem_timer = maxf(0.0, totem_timer - delta)
	if frenzy_timer > 0.0:
		frenzy_timer = maxf(0.0, frenzy_timer - delta)
		if frenzy_timer <= 0.0:
			frenzy_stacks = 0


# --- Golpes salientes -----------------------------------------------------------
func prime_ambush(duration: float, bonus: float) -> void:
	ambush_timer = duration
	ambush_bonus = bonus
	_ambush_frame = -1


## Ajusta daño y crítico antes de aplicarse. Devuelve {amount, crit}.
func modify_hit(enemy: Node2D, amount: float, is_crit: bool, source: int) -> Dictionary:
	if totem_timer > 0.0:
		amount *= 1.0 + totem_bonus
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
	return {"amount": amount, "crit": is_crit}


static func execute_threshold() -> float:
	return _by_rank(GameState.get_tag_rank("execute"), [0.10, 0.15, 0.20])


## Tras aplicar un golpe a un enemigo que sigue vivo.
func after_hit(enemy: Node2D, dealt: float, dmg_type: int, is_crit: bool, source: int) -> void:
	if source != SRC_DIRECT:
		return
	var status: StatusEffects = enemy.get("status") as StatusEffects
	var vr: int = GameState.get_tag_rank("venom")
	if vr > 0 and randf() < _by_rank(vr, [0.25, 0.40, 0.55]):
		var dex: float = float(GameState.computed_stats.attributes.dexterity)
		status.apply_dot("poison", 1.5 + dex * 0.25, 4.0, GameEnums.DamageType.PHYSICAL, POISON_STACKS)
	var br: int = GameState.get_tag_rank("bleed")
	if br > 0 and is_crit and dmg_type == GameEnums.DamageType.PHYSICAL:
		status.apply_dot("bleed", dealt * _by_rank(br, [0.40, 0.60, 0.80]) / 4.0, 4.0, GameEnums.DamageType.PHYSICAL)


## Se llama por cada golpe directo, mate o no.
func on_hit_landed(is_crit: bool, source: int) -> void:
	if source != SRC_DIRECT or not is_crit or clearcast:
		return
	var cr: int = GameState.get_tag_rank("clearcast")
	if cr > 0 and randf() < _by_rank(cr, [0.15, 0.25, 0.35]):
		clearcast = true
		EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -26.0), "¡Lucidez!", Color("#74C7FF"))


func on_kill(enemy: Node2D) -> void:
	if GameState.get_tag_rank("kill_frenzy") > 0:
		frenzy_stacks = mini(FRENZY_MAX, frenzy_stacks + 1)
		frenzy_timer = FRENZY_TIME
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
		st.apply_dot("agony", float(d["dps"]), 6.0, int(d["type"]), 1, int(d["spread"]))
		_player.fx_beam(enemy.global_position + Vector2(0.0, -8.0), other.global_position + Vector2(0.0, -8.0), Color("#B46BFF"))
		left -= 1


func attack_speed_mult() -> float:
	return 1.0 + float(frenzy_stacks) * _by_rank(GameState.get_tag_rank("kill_frenzy"), [0.04, 0.06, 0.08])


func move_speed_mult() -> float:
	return 1.0 + float(frenzy_stacks) * _by_rank(GameState.get_tag_rank("kill_frenzy"), [0.02, 0.03, 0.04])


# --- Coste de maná --------------------------------------------------------------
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
	var hp_cost: float = (cost - GameState.current_mana) * _by_rank(rank, [1.5, 1.2, 0.9])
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


# --- Daño recibido --------------------------------------------------------------
func try_dodge() -> bool:
	return randf() < _by_rank(GameState.get_tag_rank("evasion"), [0.08, 0.14, 0.20])


func incoming_mult() -> float:
	return 1.0 - _by_rank(GameState.get_tag_rank("reactive_plating"), [0.05, 0.10, 0.15])


func after_damaged(shield_before: float) -> void:
	var stats: ComputedStats = GameState.computed_stats
	var here: Vector2 = _player.global_position
	var tree: SceneTree = _player.get_tree()

	var rr: int = GameState.get_tag_rank("shield_retribution")
	if rr > 0 and retribution_cd <= 0.0 and shield_before > 0.0 and GameState.current_shield <= 0.0:
		retribution_cd = 1.0
		SoundManager.play_sfx("holy_smite", 0.08, -6.0)
		_player.fx_burst(here + Vector2(0.0, -6.0), Color("#FFF3A8"), 70.0)
		for enemy: Node2D in SkillContext.enemies_in(tree, here, 70.0):
			if enemy.has_method("apply_knockback"):
				enemy.call("apply_knockback", (enemy.global_position - here).normalized() * 170.0)
			enemy.call("take_damage", (16.0 + stats.white_damage * 1.6) * (1.0 + 0.25 * float(rr - 1)), GameEnums.DamageType.WHITE_MAGIC, false, SRC_INDIRECT)

	var pr: int = GameState.get_tag_rank("reactive_plating")
	if pr > 0 and plating_cd <= 0.0:
		var target: Node2D = SkillContext.nearest_enemy(tree, here, 90.0)
		if target != null:
			plating_cd = 1.5
			SoundManager.play_sfx("tesla_zap", 0.12, -9.0)
			_player.fx_lightning([here + Vector2(0.0, -8.0), target.global_position + Vector2(0.0, -8.0)])
			target.call("take_damage", (8.0 + stats.tech_damage * 0.9) * (1.0 + 0.25 * float(pr - 1)), GameEnums.DamageType.BIZARRE_TECH, false, SRC_INDIRECT)


## Reliquia del Mártir: evita la muerte. Devuelve true si salvó al jugador.
func try_last_stand() -> bool:
	var rank: int = GameState.get_tag_rank("last_stand")
	if rank <= 0 or last_stand_cd > 0.0:
		return false
	last_stand_cd = _by_rank(rank, [90.0, 60.0])
	GameState.current_hp = GameState.computed_stats.max_hp * _by_rank(rank, [0.25, 0.40])
	GameState.spend_mana(0.0)
	SoundManager.play_sfx("holy_smite", 0.02, -3.5)
	_player.fx_burst(_player.global_position + Vector2(0.0, -8.0), Color("#FFF3A8"), 60.0)
	EventBus.floating_text_requested.emit(_player.global_position + Vector2(0.0, -26.0), "¡Mártir!", Color("#FFF3A8"))
	return true
