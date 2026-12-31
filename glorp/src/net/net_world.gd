class_name NetWorld
extends Node
## Zona compartida de una sala: viajes del grupo, enemigos, jefes, golpes y caídas.
## El anfitrión simula y manda fotos del estado; los invitados mueven marionetas y avisan de los
## golpes de su jugador. Cada zona cargada tiene un número (epoch): lo que llega de otra se ignora.

const SNAP_EVERY: float = 0.066
## Fuera de este radio no se manda el movimiento de un enemigo a ese invitado.
const VIEW: float = 760.0
const SNAP_BYTES: int = 16
const SNAP_MAX: int = 64
const TRAVEL_WAIT: float = 3.0
const WIPE_WAIT: float = 1.4
## Vida extra de enemigos y jefes por cada compañero que entra en la zona.
const FOE_HP_PER_ALLY: float = 0.60
const BOSS_HP_PER_ALLY: float = 0.80
const MAX_HIT: float = 1.0e7
const CHANNEL: int = 2
## Lo más lejos que puede estar un invitado de lo que dice estar usando.
const ASK_DIST: float = 120.0
## Lo mismo para lo que rompe un golpe suyo, que puede ser un disparo largo.
const BREAK_DIST: float = 480.0

var epoch: int = 0
## Zona que este equipo tiene cargada; -1 mientras se cambia.
var loaded_epoch: int = -1

## Datos del mundo del anfitrión, solo en los invitados.
var _seed: int = 0
var _level: int = 1
var _exp: int = 0
## Última expedición del anfitrión que este invitado ya contó como suya: [semilla, número]
var _counted: Array = []
var _opened: Dictionary = {}

## id -> Enemy o BossEntity
var _foes: Dictionary = {}
var _next_id: int = 1
## Invitados que ya tienen cargada la zona actual.
var _ready_peers: Dictionary = {}
var _snap_left: float = 0.0
## Viaje pedido a la espera de la cuenta atrás: {"zone", "tag", "left"}
var _countdown: Dictionary = {}
## Viaje decidido a la espera de que acabe la cortina anterior: {"zone", "tag"}
var _queued: Dictionary = {}
var _wipe_left: float = WIPE_WAIT
## Empujones de este invitado pendientes de enviar: id -> Vector2
var _pushes: Dictionary = {}


func root() -> WorldRoot:
	return get_tree().get_first_node_in_group("world_root") as WorldRoot


# --- Sesión -------------------------------------------------------------------------

func start_host() -> void:
	epoch += 1
	loaded_epoch = epoch
	_reset()
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		register(n as Node2D)


func start_client() -> void:
	loaded_epoch = -1
	_reset()
	if root() != null:
		root().expedition.forget()


## Fin de la sala. El invitado vuelve a su propio Bastión; el anfitrión se queda donde está.
func stop(was_client: bool) -> void:
	loaded_epoch = -1
	_reset()
	var wr: WorldRoot = root()
	if wr == null:
		return
	if was_client:
		wr.expedition.forget()
		_queued = {"zone": "hub", "tag": "default"}
	elif wr.get_player().is_down():
		_queued = {"zone": "hub", "tag": "respawn"}


func _reset() -> void:
	for id: int in _foes:
		if is_instance_valid(_foes[id]):
			(_foes[id] as Node).set("net_id", 0)
	_foes.clear()
	_ready_peers.clear()
	_countdown = {}
	_queued = {}
	_pushes.clear()
	_counted = []
	_opened = {}
	_wipe_left = WIPE_WAIT


func peer_joined(peer_id: int) -> void:
	_send_travel(peer_id, GameState.current_zone_id if _queued.is_empty() else str(_queued["zone"]), "default")


func peer_left(peer_id: int) -> void:
	_ready_peers.erase(peer_id)


# --- Lo que consulta WorldRoot --------------------------------------------------------

func world_seed() -> int:
	return _seed if Net.is_client() else GameState.run_seed


func world_expedition() -> int:
	return _exp if Net.is_client() else GameState.expedition


## Una zona ya pisada conserva su nivel hasta la siguiente expedición.
func zone_level(zone_id: String) -> int:
	if Net.is_client():
		return _level
	var memory: ZoneMemory = root().expedition.memory(zone_id) if root() != null else null
	return memory.level if memory != null else ZoneRegistry.level_for(zone_id, GameState.level)


## Hay un viaje decidido o en cuenta atrás.
func is_leaving() -> bool:
	return not _countdown.is_empty() or not _queued.is_empty()


## Cofres ya abiertos: los del mundo ajeno no se mezclan con los de tu partida.
func opened_chests() -> Dictionary:
	return _opened if Net.is_client() else GameState.opened_chests


func zone_clearing() -> void:
	if Net.is_online():
		_foes.clear()
		_pushes.clear()
		Net.ghosts.clear()


func zone_loaded() -> void:
	if not Net.is_online():
		return
	loaded_epoch = epoch
	_wipe_left = WIPE_WAIT
	if Net.is_client():
		_zone_ready.rpc_id(1, epoch)
	else:
		for id: int in _ready_peers:
			_send_foes(id)


# --- Viajes ---------------------------------------------------------------------------

## true si la sala se encarga del viaje; false si es una partida en solitario.
func handle_travel(zone_id: String, tag: String) -> bool:
	if not Net.is_online():
		return false
	if Net.is_client():
		_ask_travel.rpc_id(1, zone_id, tag)
	else:
		_propose_travel(1, zone_id, tag)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _ask_travel(zone_id: String, tag: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if Net.is_host() and _ready_peers.has(id):
		_propose_travel(id, zone_id, tag)


func _propose_travel(peer_id: int, zone_id: String, tag: String) -> void:
	if not _countdown.is_empty() or not _queued.is_empty() or ZoneRegistry.get_zone(zone_id).is_empty() or tag == "respawn":
		return
	if not Expedition.can_enter(GameState.current_zone_id, zone_id, tag):
		return
	if tag == Expedition.PORTAL_TAG and not root().expedition.portal_links(GameState.current_zone_id, zone_id):
		return
	if Net.party_size() < 2:
		_start_travel(zone_id, tag)
		return
	_countdown = {"zone": zone_id, "tag": tag.substr(0, 32), "left": TRAVEL_WAIT}
	Net.announce("%s abre el viaje a %s: salís en %d s" % [Net.member_name(peer_id), ZoneRegistry.short_name(zone_id), int(TRAVEL_WAIT)], Color("#F0CA74"))


func _start_travel(zone_id: String, tag: String) -> void:
	_countdown = {}
	# El portal pudo cambiar de sitio durante la cuenta atrás
	if tag == Expedition.PORTAL_TAG and not root().expedition.portal_links(GameState.current_zone_id, zone_id):
		return
	root().depart(zone_id, tag)
	epoch += 1
	_ready_peers.clear()
	_queued = {"zone": zone_id, "tag": tag}
	for m: Dictionary in Net.members():
		if not bool(m["is_me"]):
			_send_travel(int(m["id"]), zone_id, tag)


func _send_travel(peer_id: int, zone_id: String, tag: String) -> void:
	_travel.rpc_id(peer_id, epoch, zone_id, tag, zone_level(zone_id), GameState.run_seed, GameState.expedition, root().expedition.portal)


@rpc("authority", "call_remote", "reliable")
func _travel(p_epoch: int, zone_id: String, tag: String, level: int, p_seed: int, number: int, portal: Dictionary) -> void:
	if not Net.is_client() or ZoneRegistry.get_zone(zone_id).is_empty():
		return
	epoch = p_epoch
	loaded_epoch = -1
	_level = clampi(level, 1, 999)
	if p_seed != _seed or number != _exp:
		_opened = {}
	_seed = p_seed
	_exp = number
	# Cada expedición del grupo es también una suya: su mercader se renueva
	if ZoneRegistry.tier_of(zone_id) > 0 and _counted != [p_seed, number]:
		_counted = [p_seed, number]
		GameState.begin_expedition()
	if root() != null:
		root().expedition.portal = Expedition.clean_portal(portal)
	_queued = {"zone": zone_id, "tag": tag}


@rpc("any_peer", "call_remote", "reliable")
func _zone_ready(p_epoch: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not Net.is_host() or p_epoch != epoch:
		return
	_ready_peers[id] = true
	if loaded_epoch == epoch:
		_send_foes(id)


# --- Bucle ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var wr: WorldRoot = root()
	if wr == null:
		_queued = {}
		return
	if not _queued.is_empty() and wr.can_travel():
		var go: Dictionary = _queued
		_queued = {}
		wr.begin_travel(str(go["zone"]), str(go["tag"]))
	if not Net.is_online():
		return
	_snap_left -= delta
	var beat: bool = _snap_left <= 0.0
	if beat:
		_snap_left = maxf(0.0, _snap_left + SNAP_EVERY)
	if Net.is_client():
		if beat:
			_send_pushes()
		return
	if not _countdown.is_empty():
		_countdown["left"] = float(_countdown["left"]) - delta
		if float(_countdown["left"]) <= 0.0:
			_start_travel(str(_countdown["zone"]), str(_countdown["tag"]))
	_watch_wipe(delta, wr)
	if beat:
		_send_snapshots(wr)


# Con todo el grupo en el suelo nadie puede volver a la pelea: la sala entera regresa al Bastión.
func _watch_wipe(delta: float, wr: WorldRoot) -> void:
	var standing: bool = loaded_epoch != epoch or not wr.get_player().is_down()
	for m: Dictionary in Net.members():
		standing = standing or not bool(m["is_me"]) and not bool(m["down"])
	if standing:
		_wipe_left = WIPE_WAIT
		return
	_wipe_left -= delta
	if _wipe_left <= 0.0 and _queued.is_empty():
		_wipe_left = WIPE_WAIT
		Net.announce("Cayó todo el grupo: volvéis al Bastión", Color("#FF8C42"))
		_start_travel("hub", "respawn")


# --- Enemigos: altas, fotos y bajas ----------------------------------------------------

func scale_foe(foe: Node2D, is_boss: bool) -> void:
	if not Net.is_host():
		return
	var mult: float = 1.0 + (BOSS_HP_PER_ALLY if is_boss else FOE_HP_PER_ALLY) * float(Net.party_size() - 1)
	foe.set("max_hp", roundf(float(foe.get("max_hp")) * mult))
	foe.set("hp", foe.get("max_hp"))


## El anfitrión da número a un enemigo recién creado y lo anuncia.
func register(foe: Node2D) -> void:
	if not Net.is_host() or foe == null or foe is TrainingDummy:
		return
	foe.set("net_id", _next_id)
	_foes[_next_id] = foe
	_next_id += 1
	if loaded_epoch == epoch:
		for id: int in _ready_peers:
			_spawn.rpc_id(id, epoch, [_describe(foe)])


func _describe(foe: Node2D) -> Array:
	var boss: BossEntity = foe as BossEntity
	if boss != null:
		return [boss.net_id, true, boss.boss_type, boss.boss_level, false, boss.max_hp, boss.hp, boss.global_position, -1]
	var e: Enemy = foe as Enemy
	return [e.net_id, false, e.enemy_type, e.enemy_level, e.is_champion, e.max_hp, e.hp, e.global_position, WorldRoot.GUARDIAN if e.is_guardian() else int(e.get_meta("poi", -1))]


## Enemigo por su número de red, o null.
func foe(id: int) -> Node2D:
	return _live(id)


func _live(id: int) -> Node2D:
	var foe: Variant = _foes.get(id)
	return foe as Node2D if is_instance_valid(foe) and not (foe as Node).is_queued_for_deletion() else null


func _send_foes(peer_id: int) -> void:
	var list: Array = []
	for id: int in _foes:
		if _live(id) != null:
			list.append(_describe(_live(id)))
	_spawn.rpc_id(peer_id, epoch, list)
	_state.rpc_id(peer_id, epoch, root().net_zone_state())


@rpc("authority", "call_remote", "reliable")
func _spawn(p_epoch: int, list: Array) -> void:
	var wr: WorldRoot = root()
	if wr == null or p_epoch != loaded_epoch:
		return
	for raw: Variant in list:
		if not raw is Array or (raw as Array).size() != 9:
			continue
		var d: Array = raw
		if not (d[0] is int and d[1] is bool and d[2] is String and d[3] is int and d[4] is bool and d[5] is float and d[6] is float and d[7] is Vector2 and d[8] is int):
			continue
		if _foes.has(d[0]) or not (d[7] as Vector2).is_finite() or not is_finite(d[5]) or not is_finite(d[6]):
			continue
		_foes[d[0]] = wr.spawn_puppet(d)


# --- Cofres, lugares de interés y portal ---------------------------------------------------

## La zona como la tiene el anfitrión: para quien acaba de cargarla.
@rpc("authority", "call_remote", "reliable")
func _state(p_epoch: int, data: Dictionary) -> void:
	if Net.is_client() and root() != null and p_epoch == loaded_epoch:
		root().net_apply_zone_state(data)


## Manda algo a los invitados que ya están en la zona, salvo a uno.
func _tell(method: StringName, args: Array, except: int = 0) -> void:
	if not Net.is_host() or loaded_epoch != epoch:
		return
	for id: int in _ready_peers:
		if id != except:
			callv(&"rpc_id", [id, method, epoch] + args)


## Dónde está quien pide algo, si ya está en la zona; Vector2.INF si no.
func _asker_pos() -> Vector2:
	var id: int = multiplayer.get_remote_sender_id()
	if Net.is_host() and _ready_peers.has(id) and loaded_epoch == epoch and not is_leaving():
		for r: RemotePlayer in Net.remotes():
			if r.peer_id == id:
				return r.global_position
	return Vector2.INF


func share_chest(index: int) -> void:
	if Net.is_client():
		_ask_chest.rpc_id(1, index)
	else:
		_tell(&"_chest", [index])


@rpc("any_peer", "call_remote", "reliable")
func _ask_chest(index: int) -> void:
	var at: Vector2 = _asker_pos()
	var zone: ZoneData = root().get_current_zone() if root() != null else null
	if at == Vector2.INF or zone == null or index < 0 or index >= zone.chests.size() or at.distance_to(zone.tile_to_world(zone.chests[index])) > ASK_DIST:
		return
	root().echo_chest(index)
	_tell(&"_chest", [index], multiplayer.get_remote_sender_id())


@rpc("authority", "call_remote", "reliable")
func _chest(p_epoch: int, index: int) -> void:
	if Net.is_client() and p_epoch == loaded_epoch and root() != null:
		root().echo_chest(index)


## Lo que el anfitrión ha roto, para los demás.
func share_broken(list: PackedInt32Array) -> void:
	_tell(&"_broken", [list])


func ask_break(list: PackedInt32Array) -> void:
	if Net.is_client():
		_ask_break.rpc_id(1, list)


## Un invitado ha roto algo con su golpe. Vale lo que tenga a tiro; se rompe para todos.
@rpc("any_peer", "call_remote", "reliable")
func _ask_break(list: PackedInt32Array) -> void:
	var at: Vector2 = _asker_pos()
	if at == Vector2.INF or list.size() > BreakableField.MAX or not is_instance_valid(Scenery.breakables):
		return
	var good := PackedInt32Array()
	for i: int in list:
		if Scenery.breakables.can_break(i, at, BREAK_DIST):
			good.append(i)
	Scenery.breakables.break_all(good)


@rpc("authority", "call_remote", "reliable")
func _broken(p_epoch: int, list: PackedInt32Array) -> void:
	if Net.is_client() and p_epoch == loaded_epoch and list.size() <= BreakableField.MAX and is_instance_valid(Scenery.breakables):
		Scenery.breakables.net_break(list)


func ask_poi(index: int, choice: int) -> void:
	if Net.is_client():
		_ask_poi.rpc_id(1, index, choice)


@rpc("any_peer", "call_remote", "reliable")
func _ask_poi(index: int, choice: int) -> void:
	var at: Vector2 = _asker_pos()
	if at != Vector2.INF and root() != null:
		root().pois.request_from(index, choice, multiplayer.get_remote_sender_id(), at)


func send_poi(index: int, event: String, stage: int, n: int, who: int, choice: int) -> void:
	_tell(&"_poi", [index, event, stage, n, who, choice])


@rpc("authority", "call_remote", "reliable")
func _poi(p_epoch: int, index: int, event: String, stage: int, n: int, who: int, choice: int) -> void:
	if Net.is_client() and p_epoch == loaded_epoch and root() != null:
		root().pois.net_event(index, event, stage, n, who, choice)


func send_cleared() -> void:
	_tell(&"_cleared", [])


@rpc("authority", "call_remote", "reliable")
func _cleared(p_epoch: int) -> void:
	if Net.is_client() and p_epoch == loaded_epoch and root() != null and root().current_memory() != null and not root().current_memory().cleared:
		root().pois.zone_cleared()


## Un jugador terminó el conjuro: el portal es de todo el grupo.
func share_portal(portal: Dictionary) -> void:
	if Net.is_client():
		_ask_portal.rpc_id(1, portal["pos"], portal["at"])
	else:
		root().set_portal(portal)
		_tell(&"_portal", [portal])


@rpc("any_peer", "call_remote", "reliable")
func _ask_portal(pos: Vector2, at: Vector2) -> void:
	var from: Vector2 = _asker_pos()
	if from == Vector2.INF or root() == null or not pos.is_finite() or not at.is_finite() or from.distance_to(pos) > ASK_DIST or pos.distance_to(at) > 48.0:
		return
	var zone: ZoneData = root().get_current_zone()
	for p: Vector2 in [pos, at]:
		var tile: Vector2i = zone.world_to_tile(p)
		if not zone.is_walkable(tile.x, tile.y):
			return
	if ZoneRegistry.tier_of(zone.id) > 0 and not root().boss_awake_near(pos):
		share_portal({"zone": zone.id, "pos": pos, "at": at, "owner": multiplayer.get_remote_sender_id()})


@rpc("authority", "call_remote", "reliable")
func _portal(p_epoch: int, portal: Dictionary) -> void:
	if Net.is_client() and p_epoch == loaded_epoch and root() != null:
		root().set_portal(Expedition.clean_portal(portal))


func _send_snapshots(wr: WorldRoot) -> void:
	if loaded_epoch != epoch or _ready_peers.is_empty():
		return
	for foe_id: int in _foes:
		var boss: BossEntity = _live(foe_id) as BossEntity
		if boss != null:
			for id: int in _ready_peers:
				_boss_state.rpc_id(id, foe_id, boss.net_state())
	for r: RemotePlayer in Net.remotes():
		if not _ready_peers.has(r.peer_id):
			continue
		var buf := StreamPeerBuffer.new()
		var count: int = 0
		for foe_id: int in _foes:
			var e: Enemy = _live(foe_id) as Enemy
			if e == null or e.process_mode == Node.PROCESS_MODE_DISABLED or e.global_position.distance_squared_to(r.global_position) > VIEW * VIEW:
				continue
			e.net_write(buf)
			count += 1
			if count == SNAP_MAX:
				_snap.rpc_id(r.peer_id, buf.data_array)
				buf = StreamPeerBuffer.new()
				count = 0
		if count > 0:
			_snap.rpc_id(r.peer_id, buf.data_array)


@rpc("authority", "call_remote", "unreliable", CHANNEL)
func _snap(data: PackedByteArray) -> void:
	if data.size() % SNAP_BYTES != 0 or not Net.is_client():
		return
	var buf := StreamPeerBuffer.new()
	buf.data_array = data
	while buf.get_available_bytes() >= SNAP_BYTES:
		var next: int = buf.get_position() + SNAP_BYTES
		var e: Enemy = _live(buf.get_u32()) as Enemy
		if e != null:
			e.net_read(buf)
		buf.seek(next)


@rpc("authority", "call_remote", "unreliable_ordered", CHANNEL)
func _boss_state(id: int, data: Array) -> void:
	var boss: BossEntity = _live(id) as BossEntity
	if boss != null and Net.is_client():
		boss.net_apply(data)


## Un enemigo murió en el anfitrión. killer es quien dio el último golpe.
func foe_died(foe: Node2D, killer: int, at: Vector2, push: Vector2) -> void:
	var id: int = int(foe.get("net_id"))
	if Net.is_host() and _foes.erase(id):
		for peer: int in _ready_peers:
			_died.rpc_id(peer, id, killer, at, push)


@rpc("authority", "call_remote", "reliable")
func _died(id: int, killer: int, at: Vector2, push: Vector2) -> void:
	var foe: Node2D = _live(id)
	_foes.erase(id)
	if foe != null and Net.is_client() and at.is_finite() and push.is_finite():
		foe.call("net_die", killer == Net.my_id(), at, push)


## Se retira sin experiencia ni botín (los esbirros, al caer su jefe).
func foe_dismissed(foe: Node2D) -> void:
	var id: int = int(foe.get("net_id"))
	if Net.is_host() and _foes.erase(id):
		for peer: int in _ready_peers:
			_dismissed.rpc_id(peer, id)


@rpc("authority", "call_remote", "reliable")
func _dismissed(id: int) -> void:
	var foe: Enemy = _live(id) as Enemy
	_foes.erase(id)
	if foe != null and Net.is_client():
		foe.dismiss()


# --- Golpes de los invitados ------------------------------------------------------------

func send_hit(foe: Node2D, amount: float, damage_type: int, is_crit: bool, blocked: bool) -> void:
	_hit.rpc_id(1, int(foe.get("net_id")), amount, damage_type, is_crit, blocked)


@rpc("any_peer", "call_remote", "reliable")
func _hit(id: int, amount: float, damage_type: int, is_crit: bool, blocked: bool) -> void:
	var foe: Node2D = _guest_foe(id)
	if foe != null and is_finite(amount) and amount > 0.0:
		foe.call("net_take_hit", minf(amount, MAX_HIT), clampi(damage_type, 0, GameEnums.DamageType.size() - 1), is_crit, blocked, multiplayer.get_remote_sender_id())


## El enemigo vivo al que se refiere un invitado que ya está en la zona, o null.
func _guest_foe(id: int) -> Node2D:
	return _live(id) if Net.is_host() and _ready_peers.has(multiplayer.get_remote_sender_id()) else null


func send_push(foe: Node2D, push: Vector2) -> void:
	_pushes[int(foe.get("net_id"))] = push


func _send_pushes() -> void:
	for id: int in _pushes:
		_push.rpc_id(1, id, _pushes[id])
	_pushes.clear()


@rpc("any_peer", "call_remote", "unreliable")
func _push(id: int, push: Vector2) -> void:
	var foe: Enemy = _guest_foe(id) as Enemy
	if foe != null and push.is_finite():
		foe.set("_knockback", push.limit_length(420.0))


func send_place(foe: Node2D, at: Vector2) -> void:
	_place.rpc_id(1, int(foe.get("net_id")), at)


@rpc("any_peer", "call_remote", "reliable")
func _place(id: int, at: Vector2) -> void:
	var foe: Enemy = _guest_foe(id) as Enemy
	var zone: ZoneData = root().get_current_zone() if root() != null else null
	if foe == null or zone == null or not at.is_finite():
		return
	var tile: Vector2i = zone.world_to_tile(at)
	if zone.is_walkable(tile.x, tile.y):
		foe.net_place(at)


func send_status(foe: Node2D, kind: String, args: Array) -> void:
	_status.rpc_id(1, int(foe.get("net_id")), kind, args)


@rpc("any_peer", "call_remote", "reliable")
func _status(id: int, kind: String, args: Array) -> void:
	var foe: Node2D = _guest_foe(id)
	if foe == null:
		return
	if StatusEffects.apply_remote(foe.get("status") as StatusEffects, kind, args):
		foe.set("net_last_hitter", multiplayer.get_remote_sender_id())


# --- Ataques de los enemigos --------------------------------------------------------------

func hurt_peer(peer_id: int, amount: float, damage_type: int) -> void:
	if Net.is_host() and _ready_peers.has(peer_id):
		_hurt.rpc_id(peer_id, amount, damage_type)


@rpc("authority", "call_remote", "reliable")
func _hurt(amount: float, damage_type: int) -> void:
	var wr: WorldRoot = root()
	if wr != null and loaded_epoch == epoch and is_finite(amount) and amount > 0.0:
		wr.get_player().receive_damage(amount, clampi(damage_type, 0, GameEnums.DamageType.size() - 1))


## Algo que un enemigo del anfitrión hace y todos deben ver y sufrir: "hazard", "proj", "gear", "shot",
## "wave", "ghost", "sfx" o "shake". foe puede ser null.
func foe_event(foe: Node2D, kind: String, args: Array) -> void:
	if not Net.is_host() or loaded_epoch != epoch:
		return
	var id: int = int(foe.get("net_id")) if foe != null else 0
	for peer: int in _ready_peers:
		_foe_event.rpc_id(peer, epoch, id, kind, args)


@rpc("authority", "call_remote", "reliable")
func _foe_event(p_epoch: int, id: int, kind: String, args: Array) -> void:
	var wr: WorldRoot = root()
	if wr == null or p_epoch != loaded_epoch or not Net.is_client():
		return
	match kind:
		"proj":
			wr.spawn_foe_projectile.callv(args)
		"gear":
			wr.spawn_foe_gear.callv(args)
		"shot":
			wr.spawn_boss_shot.callv(args)
		"sfx":
			SoundManager.play_sfx(str(args[0]), 0.08, float(args[1]))
		"shake":
			wr.add_shake(float(args[0]))
		_:
			var foe: Node2D = _live(id)
			if foe != null:
				foe.call("net_event", kind, args)
