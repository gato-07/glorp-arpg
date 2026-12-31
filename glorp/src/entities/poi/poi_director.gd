class_name PoiDirector
extends Node
## Hace funcionar los lugares de interés de la zona actual. Decide quien simula el mundo (el
## jugador solo o el anfitrión) y cada equipo aplica el resultado a su propio jugador.

enum { IDLE, ACTIVE, DONE }
enum { BY_BLOOD, BY_SHARDS }

const TICK: float = 0.25
const FOUND_DIST: float = 118.0
const HIDDEN_DIST: float = 74.0
const BLESS_DIST: float = 200.0
## Holgura para el retraso de la red al usar un lugar a distancia.
const USE_DIST: float = 110.0
const WAVE_REST: float = 1.2
const TURRET_TIME: float = 45.0
const EVENTS: Array[String] = [
	"found", "bless", "wake", "wave", "win", "well_shards", "well_buff", "well_item", "well_spit",
	"vend_none", "vend_potion", "vend_shards", "vend_item",
]
const GOLD: Color = Color("#FFD94A")
const GREY: Color = Color("#C9C2B4")
const RED: Color = Color("#FF6B6B")

var world: WorldRoot = null
var memory: ZoneMemory = null

var _nodes: Array[PoiEntity] = []
var _tick: float = 0.0
## Descanso antes de la siguiente oleada: índice -> segundos
var _rest: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_world: WorldRoot = null) -> void:
	world = p_world
	_rng.randomize()


# --- Montaje ----------------------------------------------------------------------------

## Los nodos los borra WorldRoot con el resto de la zona.
func build(p_memory: ZoneMemory) -> void:
	memory = p_memory
	_nodes.clear()
	_rest.clear()
	_tick = TICK
	for i: int in range(memory.zone.pois.size()):
		var poi: Dictionary = memory.zone.pois[i]
		var node := PoiEntity.new()
		node.setup(self, i, poi, memory.zone.id)
		node.position = memory.zone.tile_to_world(poi["tile"] as Vector2i)
		world.add_zone_node(node)
		node.show_state(memory.pois[i])
		_nodes.append(node)


## Primera visita: los guardias del campamento salen con el resto de enemigos.
func populate() -> void:
	for i: int in range(memory.pois.size()):
		if _kind(i) == "camp":
			_spawn_foes(i, 4, true, 34.0)


## Al volver con un reto a medias, la torreta reparada sigue en pie.
func resume() -> void:
	for i: int in range(memory.pois.size()):
		if _kind(i) == "graveyard" and _stage(i) == ACTIVE:
			_raise_turret(i)


func _kind(i: int) -> String:
	return str(memory.zone.pois[i]["kind"])


func _stage(i: int) -> int:
	return int(memory.pois[i]["stage"])


func spot(i: int) -> Vector2:
	return memory.zone.tile_to_world(memory.zone.pois[i]["tile"] as Vector2i)


## Enemigos vivos que pertenecen a un lugar.
func alive(i: int) -> int:
	return get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool:
		return int(n.get_meta("poi", -1)) == i and not n.is_queued_for_deletion() and n.get("_dead") != true).size()


# --- Uso --------------------------------------------------------------------------------

## Motivo por el que este jugador no puede usarlo ahora; "" si puede.
func block(i: int, choice: int) -> String:
	match _kind(i):
		"camp":
			if alive(i) > 0:
				return "La guardia sigue de turno"
		"well":
			if choice == BY_SHARDS and GameState.shards < PoiCatalog.well_price(memory.level):
				return "Te faltan Esquirlas. Por la izquierda acepta sangre"
		"vending":
			if GameState.shards < _price(i):
				return "Necesitas %d Esquirlas" % _price(i)
		"graveyard":
			if GameState.shards < PoiCatalog.repair_price(memory.level):
				return "Repararla cuesta %d Esquirlas" % PoiCatalog.repair_price(memory.level)
	return ""


func _price(i: int) -> int:
	return PoiCatalog.vending_price(int(memory.pois[i]["n"]), memory.level)


func request(i: int, choice: int) -> void:
	if memory == null or _stage(i) != IDLE:
		return
	var why: String = block(i, choice)
	if why != "":
		SoundManager.play_sfx("shop_deny", 0.05, -10.0)
		EventBus.toast_message.emit(why, RED)
	elif Net.is_client():
		Net.world.ask_poi(i, choice)
	else:
		resolve(i, choice, Net.my_id())


## Petición de un invitado: solo vale si está al lado.
func request_from(i: int, choice: int, peer_id: int, at: Vector2) -> void:
	if memory != null and i >= 0 and i < memory.pois.size() and at.distance_to(spot(i)) <= USE_DIST:
		resolve(i, choice, peer_id)


## Decide el resultado. Solo quien simula el mundo.
func resolve(i: int, choice: int, who: int) -> void:
	if _stage(i) != IDLE:
		return
	choice = clampi(choice, BY_BLOOD, BY_SHARDS)
	var n: int = int(memory.pois[i]["n"])
	match _kind(i):
		"shrine":
			_commit(i, "bless", DONE, 1, who, choice)
		"cursed_chest":
			_commit(i, "wake", ACTIVE, 1, who, choice)
			_spawn_foes(i, 3, false, 72.0)
		"camp":
			if alive(i) == 0:
				_commit(i, "win", DONE, 1, who, choice)
		"stash":
			_commit(i, "win", DONE, 1, who, choice)
		"totem":
			_commit(i, "wake", ACTIVE, 1, who, choice)
			_spawn_foes(i, 1, true, 46.0)
		"graveyard":
			_commit(i, "wake", ACTIVE, 1, who, choice)
			_raise_turret(i)
			_spawn_foes(i, 6, true, 96.0)
		"well":
			var event: String = _roll(PoiCatalog.WELL_ODDS)
			_commit(i, event, DONE, 1, who, choice)
			if event == "well_spit":
				_spawn_foes(i, 3, false, 52.0)
		"vending":
			_commit(i, _roll(PoiCatalog.VENDING_ODDS), DONE if n + 1 >= PoiCatalog.uses("vending") else IDLE, n + 1, who, choice)


func _roll(weights: Dictionary) -> String:
	var total: int = 0
	for k: String in weights:
		total += int(weights[k])
	var roll: int = _rng.randi_range(1, total)
	for k: String in weights:
		roll -= int(weights[k])
		if roll <= 0:
			return k
	return str(weights.keys()[0])


func _commit(i: int, event: String, stage: int, n: int, who: int, choice: int) -> void:
	apply(i, event, true, stage, n, who, choice)
	Net.world.send_poi(i, event, stage, n, who, choice)


# --- Retos ------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	if memory == null or Net.is_client():
		return
	for i: int in range(memory.pois.size()):
		if not bool(memory.pois[i]["found"]) and _someone_near(i):
			_commit(i, "found", _stage(i), int(memory.pois[i]["n"]), 0, BY_SHARDS)
		if _stage(i) == ACTIVE:
			_step_challenge(i)
	if memory.is_done() and not memory.cleared:
		zone_cleared()
		Net.world.send_cleared()


func _someone_near(i: int) -> bool:
	var reach: float = HIDDEN_DIST if bool(PoiCatalog.info(_kind(i)).get("hidden", false)) else FOUND_DIST
	return Targets.nearest_sq(get_tree(), spot(i)) <= reach * reach


func _step_challenge(i: int) -> void:
	if alive(i) > 0:
		_rest[i] = WAVE_REST
		return
	_rest[i] = float(_rest.get(i, WAVE_REST)) - TICK
	if float(_rest[i]) > 0.0:
		return
	var n: int = int(memory.pois[i]["n"])
	if _kind(i) == "cursed_chest" and n < PoiCatalog.WAVES:
		_commit(i, "wave", ACTIVE, n + 1, 0, BY_SHARDS)
		_spawn_foes(i, 3 + n, n + 1 == PoiCatalog.WAVES, 72.0)
	else:
		_commit(i, "win", DONE, n, 0, BY_SHARDS)


## Corro de enemigos de la zona alrededor del lugar. Su botín es el premio del lugar.
func _spawn_foes(i: int, count: int, champion: bool, radius: float) -> void:
	var pool: Array[String] = []
	for pack: Dictionary in memory.zone.enemy_packs:
		for t: Variant in pack["enemy_types"] as Array:
			if not pool.has(str(t)):
				pool.append(str(t))
	if pool.is_empty():
		pool.assign(ZoneRegistry.cast_of(memory.zone.id))
	var turn: float = _rng.randf() * TAU
	for k: int in range(count):
		var at: Vector2 = world.walkable_near(spot(i) + Vector2.from_angle(turn + TAU * float(k) / float(count)) * radius, spot(i))
		world.spawn_enemy(pool[_rng.randi_range(0, pool.size() - 1)], at, memory.level, champion and k == 0, i)
		world.spawn_burst(at, PoiCatalog.color(memory.zone.pois[i]), 14.0)


func _raise_turret(i: int) -> void:
	world.spawn_turret(spot(i) + Vector2(26.0, 6.0), 10.0 + 5.0 * float(memory.level), TURRET_TIME, 1)


# --- Resultado, en cada equipo ------------------------------------------------------------

func apply(i: int, event: String, found: bool, stage: int, n: int, who: int, choice: int) -> void:
	var state: Dictionary = memory.pois[i]
	state["found"] = found
	state["stage"] = stage
	state["n"] = n
	_nodes[i].show_state(state)
	var mine: bool = who == Net.my_id()
	if mine and event != "found":
		_pay(i, choice, n)
	var at: Vector2 = spot(i)
	var poi: Dictionary = memory.zone.pois[i]
	var color: Color = PoiCatalog.color(poi)
	if event != "found":
		NetFx.local(func() -> void: world.spawn_burst(at + Vector2(0.0, -8.0), color, 30.0))
	match event:
		"found":
			SoundManager.play_sfx("skill_unlock", 0.05, -14.0)
			EventBus.toast_message.emit("%s · %s" % [PoiCatalog.title(poi), PoiCatalog.hint(poi)], color)
		"bless":
			_bless(str(poi["variant"]), at)
		"wake":
			SoundManager.play_sfx("boss_roar" if _kind(i) != "graveyard" else "tesla_zap", 0.05, -9.0)
			world.add_shake(4.0)
			EventBus.toast_message.emit({
				"cursed_chest": "Precinto roto: aguanta %d oleadas" % PoiCatalog.WAVES,
				"totem": "Tu reclamación será atendida ahora mismo",
				"graveyard": "La torreta arranca. La chatarra también",
			}.get(_kind(i), ""), color)
		"wave":
			SoundManager.play_sfx("totem", 0.05, -8.0)
			EventBus.toast_message.emit("Oleada %d de %d" % [n, PoiCatalog.WAVES], color)
		"win":
			_reward(i, at)
		"well_shards":
			_say("El pozo devuelve de más", GOLD)
			if mine:
				world.drop_shards(_rng.randi_range(PoiCatalog.WELL_CHANGE.x, PoiCatalog.WELL_CHANGE.y), at)
		"well_buff":
			_say("El pozo te ha caído bien. O al revés", color)
			_bless(["fury", "stone", "haste", "thirst"][i % 4], at)
		"well_item":
			_say("El pozo escupe algo que no era suyo", GOLD)
			if mine:
				world.drop_item(_roll_item("well"), at)
		"well_spit":
			SoundManager.play_sfx("void_summon", 0.05, -7.0)
			_say("El pozo tenía inquilinos", RED)
		"vend_none":
			SoundManager.play_sfx("shop_deny", 0.05, -8.0)
			_say("La máquina se lo queda. No da explicaciones", GREY)
		"vend_potion":
			SoundManager.play_sfx("shop_buy", 0.05, -8.0)
			_say("Cae una lata. Es una poción, más o menos", color)
			if mine:
				world.drop_item(LootGenerator.create_instance("potion_rejuv", GameEnums.ItemRarity.COMMON, 1, 2), at)
		"vend_shards":
			_say("Devuelve cambio de otra persona", GOLD)
			if mine:
				world.drop_shards(_rng.randi_range(PoiCatalog.VENDING_CHANGE.x, PoiCatalog.VENDING_CHANGE.y), at)
		"vend_item":
			_say("Se atasca, tiembla y suelta un objeto", GOLD)
			if mine:
				world.drop_item(_roll_item("vending"), at)
	if _kind(i) == "vending" and stage == DONE:
		_say("La expendedora se apaga con dignidad", GREY)


func _say(text: String, color: Color) -> void:
	EventBus.toast_message.emit(text, color)


func _pay(i: int, choice: int, n: int) -> void:
	match _kind(i):
		"well":
			if choice == BY_SHARDS:
				_spend(PoiCatalog.well_price(memory.level))
			else:
				_bleed(GameState.computed_stats.max_hp * PoiCatalog.WELL_BLOOD)
		"vending":
			_spend(PoiCatalog.vending_price(n - 1, memory.level))
		"graveyard":
			if n == 1 and _stage(i) == ACTIVE:
				_spend(PoiCatalog.repair_price(memory.level))
		"shrine":
			if str(memory.zone.pois[i]["variant"]) == "idol":
				_bleed(GameState.current_hp * PoiCatalog.IDOL_PRICE)


func _spend(amount: int) -> void:
	GameState.spend_shards(mini(amount, GameState.shards))


## Vida ofrecida: no la frenan defensas ni escudo, y nunca mata.
func _bleed(amount: float) -> void:
	GameState.current_hp = maxf(1.0, GameState.current_hp - amount)
	EventBus.player_vitals_changed.emit(GameState.current_hp, GameState.computed_stats.max_hp, GameState.current_mana, GameState.computed_stats.max_mana, GameState.current_shield)
	SoundManager.play_sfx("player_hurt", 0.05, -9.0)
	EventBus.floating_text_requested.emit(world.get_player().global_position + Vector2(0.0, -20.0), "-%d" % int(roundf(amount)), Color("#FF5E5E"))


## Mejora temporal para quien esté cerca y en pie. Solo dura una de santuario a la vez.
func _bless(variant: String, at: Vector2) -> void:
	var player: Player = world.get_player()
	if player.is_down() or player.global_position.distance_to(at) > BLESS_DIST:
		return
	var s: Dictionary = PoiCatalog.SHRINES[variant]
	var bonuses := StatBlock.new()
	for key: String in s["bonuses"]:
		bonuses.set(key, s["bonuses"][key])
	GameState.buffs.add("poi_shrine", bonuses, PoiCatalog.IDOL_TIME if variant == "idol" else PoiCatalog.SHRINE_TIME, str(s["name"]), str(s["icon"]))
	SoundManager.play_sfx("cleric_heal", 0.05, -7.0)
	EventBus.toast_message.emit(str(s["gain"]), s["color"] as Color)


func _roll_item(kind: String) -> ItemInstance:
	var tier: int = ZoneRegistry.tier_of(memory.zone.id)
	var rarity: int = GameEnums.ItemRarity.RARE if _rng.randf() < float(LootGenerator.POI_RARE[kind]) else GameEnums.ItemRarity.MAGIC
	if LegendaryOdds.roll("chest", tier, _rng):
		rarity = GameEnums.ItemRarity.UNIQUE
	return LootGenerator.generate_item(LootGenerator.drop_level(memory.level, GameState.level, "champion"), rarity, _rng, GameState.skill_tree.get_all_tree_points(), tier)


## Un único objeto bueno o un puñado de Esquirlas, cada jugador el suyo.
func _reward(i: int, at: Vector2) -> void:
	SoundManager.play_sfx("loot_rare", 0.04, -6.0)
	match _kind(i):
		"cursed_chest":
			_say("Condiciones cumplidas. El cofre cede", GOLD)
			world.drop_item(_roll_item("cursed_chest"), at)
			world.drop_shards(_rng.randi_range(8, 14), at)
		"camp":
			_say("Tesoro sin guardia: tuyo", GOLD)
			world.drop_item(_roll_item("camp"), at)
			world.drop_shards(_rng.randi_range(6, 10), at)
		"totem":
			_say("Reclamación resuelta", GOLD)
			world.drop_item(_roll_item("totem"), at)
			world.drop_shards(_rng.randi_range(5, 9), at)
		"stash":
			_say("Alguien ahorró para ti sin saberlo", GOLD)
			world.drop_shards(_rng.randi_range(16, 26), at)
		"graveyard":
			_say("La chatarra vuelve a descansar", GOLD)
			world.drop_shards(_rng.randi_range(PoiCatalog.REPAIR_REWARD.x, PoiCatalog.REPAIR_REWARD.y), at)
			_bless("stone", at)


func zone_cleared() -> void:
	memory.cleared = true
	var amount: int = 12 + 3 * ZoneRegistry.tier_of(memory.zone.id)
	GameState.add_shards(amount)
	SoundManager.play_sfx("level_up", 0.02, -9.0)
	_say("Zona despejada: +%d Esquirlas" % amount, GOLD)


# --- Red ----------------------------------------------------------------------------------

func net_state() -> Array:
	return memory.pois.map(func(p: Dictionary) -> Array: return [p["found"], p["stage"], p["n"]])


## Estado completo del anfitrión, sin efectos: para quien acaba de llegar.
func net_apply(list: Array) -> void:
	if list.size() != memory.pois.size():
		return
	for i: int in range(list.size()):
		var raw: Variant = list[i]
		if raw is Array and raw.size() == 3 and raw[0] is bool and raw[1] is int and raw[2] is int:
			memory.pois[i] = {"found": raw[0], "stage": clampi(raw[1], IDLE, DONE), "n": clampi(raw[2], 0, 9)}
			_nodes[i].show_state(memory.pois[i])


## Resultado que manda el anfitrión.
func net_event(i: int, event: String, stage: int, n: int, who: int, choice: int) -> void:
	if memory != null and i >= 0 and i < memory.pois.size() and EVENTS.has(event):
		apply(i, event, true, clampi(stage, IDLE, DONE), clampi(n, 0, 9), who, clampi(choice, BY_BLOOD, BY_SHARDS))
