extends Node
## Autoload Net: sala cooperativa de hasta 4 jugadores, de igual a igual (ENet). El anfitrión
## simula enemigos, jefes y zonas (NetWorld); cada jugador manda sobre su personaje, sus golpes y
## su botín. Los invitados solo hablan con el anfitrión, que reenvía a los demás lo que toca.
## Por internet, NetBridge encuentra al anfitrión con el código y abre el camino directo hasta él.
## Todo lo que llega de fuera se valida antes de usarse.

## Cambió el estado, los miembros, el código o el resultado de la apertura a internet.
signal session_changed()
## La sala no se pudo crear, no se pudo entrar o se cortó. Texto listo para mostrar.
signal session_failed(reason: String)
## Cambió la lista de salas encontradas en la red local.
signal lan_rooms_changed()

enum State { OFFLINE, CONNECTING, CLIENT, HOST }

const MAX_PLAYERS: int = 4
const DEFAULT_PORT: int = 24847
## Sube al cambiar cualquier mensaje: dos versiones distintas no pueden jugar juntas.
const PROTOCOL: int = 10
const ROOM_NAME_MAX: int = 24
## Si el puerto está ocupado (dos copias en el mismo equipo) se prueban los siguientes.
const PORT_TRIES: int = 5
const JOIN_TIMEOUT: float = 10.0
## Lo que se espera al tablón de salas antes de ofrecer solo el código de red local.
const BRIDGE_PATIENCE: float = 9.0
const HELLO_TIMEOUT: float = 6.0
const POSE_EVERY: float = 0.05
const PING_EVERY: float = 2.0
const COLORS: Array[Color] = [Color("#F0CA74"), Color("#6CD4FF"), Color("#7CFF9E"), Color("#FF8FC8")]

## Canales de ENet; el 2 es de NetWorld.
const CH_POSE: int = 1
const CH_FX: int = 3

var state: int = State.OFFLINE
var world: NetWorld = null
var ghosts: SkillGhosts = null
var trade: NetTrade = null
var chat: NetChat = null
## Los tests lo apagan para no tocar el router ni la red.
var open_to_network: bool = true
## Versión con la que se presenta; los tests la cambian para probar el rechazo.
var hello_protocol: int = PROTOCOL
## Plazas; los tests la bajan para probar una sala llena.
var capacity: int = MAX_PLAYERS

## peer -> {"name", "level", "appearance", "items", "slot", "hp", "down", "ping"}
var _members: Dictionary = {}
## peer -> segundos que lleva conectado sin presentarse
var _strangers: Dictionary = {}
## peer -> RemotePlayer
var _remotes: Dictionary = {}
var _room_name: String = ""
var _port: int = 0
var _code: String = ""
var _internet: String = "lan"
var _join_left: float = 0.0
var _pose_left: float = 0.0
var _ping_left: float = 0.0
var _look_dirty: bool = false
var _discovery: LanDiscovery = null
var _mapper: PortMapper = null
var _bridge: NetBridge = null
var _bridge_left: float = 0.0
## "" sin acabar; si no, la IP pública que dio el router o "no".
var _router_ip: String = ""


func _ready() -> void:
	# En una sala el juego nunca se detiene; la cortina de zona pausa el árbol, pero no la red.
	process_mode = Node.PROCESS_MODE_ALWAYS
	world = NetWorld.new()
	world.name = "World"
	add_child(world)
	ghosts = SkillGhosts.new()
	ghosts.name = "Ghosts"
	add_child(ghosts)
	trade = NetTrade.new()
	trade.name = "Trade"
	add_child(trade)
	chat = NetChat.new()
	chat.name = "Chat"
	add_child(chat)
	_discovery = LanDiscovery.new()
	_discovery.name = "Discovery"
	add_child(_discovery)
	_discovery.changed.connect(func() -> void: lan_rooms_changed.emit())
	_mapper = PortMapper.new()
	_mapper.name = "Mapper"
	add_child(_mapper)
	_mapper.finished.connect(_on_port_opened)
	_bridge = NetBridge.new()
	_bridge.name = "Bridge"
	add_child(_bridge)
	_bridge.changed.connect(_refresh_code)
	_bridge.linked.connect(_on_bridge_linked)
	_bridge.failed.connect(_fail)
	# Los invitados no pueden hablarse saltándose al anfitrión.
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _fail("No se pudo entrar en la sala"))
	multiplayer.server_disconnected.connect(func() -> void: _fail("El anfitrión cerró la sala o se perdió la conexión"))
	EventBus.equipment_changed.connect(_mark_look)
	EventBus.player_level_changed.connect(func(_l: int, _x: int, _n: int, _p: int) -> void: _mark_look())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_drop_peer()


# --- Consulta ---------------------------------------------------------------------

## Dentro de una sala (anfitrión o invitado ya aceptado).
func is_online() -> bool:
	return state == State.HOST or state == State.CLIENT


func is_host() -> bool:
	return state == State.HOST


func is_client() -> bool:
	return state == State.CLIENT


func my_id() -> int:
	return multiplayer.get_unique_id() if is_online() else 1


func room_name() -> String:
	return _room_name


## Código para invitar; "" si aún no se sabe. Con "open" o "strict" sirve desde cualquier sitio; con
## "lan" lleva dentro la dirección de este equipo en su red.
func room_code() -> String:
	return _code


func room_port() -> int:
	return _port


## "checking" (preparando la entrada), "open" (el código sirve por internet), "strict" (sirve, pero con
## este router algunos podrían no entrar) o "lan" (solo red local).
func internet_status() -> String:
	return _internet


## Anfitrión primero. Cada uno: {"id": int, "name": String, "level": int, "appearance": Dictionary,
## "hp": float (0..1), "down": bool, "is_host": bool, "is_me": bool, "ping": int (ms, -1 = sin dato)}
func members() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = _members.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return int(_members[a]["slot"]) < int(_members[b]["slot"]))
	for id: int in ids:
		var m: Dictionary = _members[id]
		out.append({
			"id": id, "name": m["name"], "level": m["level"], "appearance": m["appearance"], "hp": m["hp"],
			"down": m["down"], "is_host": id == 1, "is_me": id == my_id(), "ping": m["ping"],
		})
	return out


func member_name(peer_id: int) -> String:
	return str(_members[peer_id]["name"]) if _members.has(peer_id) else "Alguien"


func is_member(peer_id: int) -> bool:
	return _members.has(peer_id)


func party_size() -> int:
	return maxi(1, _members.size())


## Compañeros visibles en esta zona: {"id": int, "name": String, "pos": Vector2, "down": bool, "color": Color}
func allies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _remotes:
		var r: RemotePlayer = _remote(id)
		if r != null:
			out.append({"id": id, "name": member_name(id), "pos": r.global_position, "down": r.is_down(), "color": member_color(id)})
	return out


## Color fijo de cada plaza de la sala (0 = anfitrión).
func member_color(peer_id: int) -> Color:
	return COLORS[clampi(int(_members[peer_id]["slot"]), 0, COLORS.size() - 1)] if _members.has(peer_id) else COLORS[0]


func remotes() -> Array[RemotePlayer]:
	var out: Array[RemotePlayer] = []
	for id: int in _remotes:
		var r: RemotePlayer = _remote(id)
		if r != null:
			out.append(r)
	return out


## La figura de un compañero en esta zona, o null.
func remote(peer_id: int) -> RemotePlayer:
	return _remote(peer_id)


func _remote(peer_id: int) -> RemotePlayer:
	var r: Variant = _remotes.get(peer_id)
	return r as RemotePlayer if is_instance_valid(r) and not (r as Node).is_queued_for_deletion() else null


# --- Abrir, entrar y salir ----------------------------------------------------------

## Abre una sala. Devuelve "" si fue bien o el motivo del fallo.
func host_room(p_name: String) -> String:
	if state != State.OFFLINE:
		return "Ya estás en una sala"
	var peer: ENetMultiplayerPeer = null
	for i: int in range(PORT_TRIES):
		var p := ENetMultiplayerPeer.new()
		# Hueco de sobra: a quien no cabe se le explica por qué en vez de dejarlo esperando.
		# De dos en dos: el siguiente es el de LanDiscovery.
		if p.create_server(DEFAULT_PORT + i * 2, MAX_PLAYERS + 4) == OK:
			peer = p
			_port = DEFAULT_PORT + i * 2
			break
	if peer == null:
		return "No se pudo abrir el puerto %d: cierra otra copia del juego o revisa el cortafuegos" % DEFAULT_PORT
	multiplayer.multiplayer_peer = peer
	state = State.HOST
	_room_name = clean_text(p_name, ROOM_NAME_MAX)
	if _room_name == "":
		_room_name = clean_text("Sala de " + _my_name(), ROOM_NAME_MAX)
	_members = {1: _new_member(_my_look(), 0)}
	_code = ""
	_internet = "lan"
	world.start_host()
	if open_to_network:
		_internet = "checking"
		_router_ip = ""
		_bridge_left = BRIDGE_PATIENCE
		_mapper.open(_port, _bridge.open_host(_port))
		_discovery.advertise(func() -> Dictionary: return {
			"name": _room_name, "host": _my_name(), "port": _port,
			"players": _members.size(), "max": MAX_PLAYERS, "protocol": PROTOCOL,
		})
	session_changed.emit()
	return ""


## address: código de sala, "ip" o "ip:puerto". Devuelve "" si empezó a conectar; el resultado
## llega por session_changed (state == CLIENT) o session_failed.
func join_room(address: String) -> String:
	if state != State.OFFLINE:
		return "Ya estás en una sala"
	var target: Dictionary = RoomCode.parse(address)
	if target.is_empty():
		return "Ese código o dirección no es válido"
	if target.has("room"):
		if not _bridge.join(target["room"]):
			return "No se pudo iniciar la conexión"
		# Los plazos de la búsqueda los lleva NetBridge.
		_join_left = NetBridge.FIND_LIMIT + NetBridge.PUNCH_LIMIT + JOIN_TIMEOUT
	elif not _connect_to(str(target["ip"]), int(target["port"])):
		return "No se pudo iniciar la conexión"
	state = State.CONNECTING
	session_changed.emit()
	return ""


func _connect_to(ip: String, port: int) -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, port) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	_join_left = JOIN_TIMEOUT
	return true


func _on_bridge_linked(port: int) -> void:
	if state == State.CONNECTING and not _connect_to("127.0.0.1", port):
		_fail("No se pudo iniciar la conexión")


## Sale de la sala o cancela la conexión en curso.
func leave_room() -> void:
	_end_session()


## Solo anfitrión.
func kick(peer_id: int) -> void:
	if is_host() and peer_id != 1 and _members.has(peer_id):
		_refuse(peer_id, "El anfitrión te sacó de la sala")


func start_discovery() -> void:
	if open_to_network:
		_discovery.listen()


func stop_discovery() -> void:
	_discovery.stop_listening()


## {"name": String, "host": String, "address": "ip:puerto", "players": int, "max": int, "compatible": bool}
func lan_rooms() -> Array[Dictionary]:
	return _discovery.rooms()


func _fail(reason: String) -> void:
	if state == State.OFFLINE:
		return
	_end_session()
	session_failed.emit(reason)


func _end_session() -> void:
	if state == State.OFFLINE:
		return
	var was_client: bool = state == State.CLIENT
	trade.stop()
	_drop_peer()
	state = State.OFFLINE
	_members.clear()
	_strangers.clear()
	for r: RemotePlayer in remotes():
		r.queue_free()
	_remotes.clear()
	ghosts.clear()
	_room_name = ""
	_code = ""
	_internet = "lan"
	_discovery.stop_advertising()
	_mapper.close()
	_bridge.stop()
	world.stop(was_client)
	session_changed.emit()


func _drop_peer() -> void:
	if not is_inside_tree() or state == State.OFFLINE:
		return
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	multiplayer.multiplayer_peer = null
	if peer != null:
		peer.close()


func _on_port_opened(ok: bool, external_ip: String) -> void:
	if not is_host():
		return
	_router_ip = external_ip if ok else "no"
	if ok:
		_bridge.set_router_ip(external_ip)
	_refresh_code()


## Decide qué código se reparte con lo que se sabe hasta ahora.
func _refresh_code() -> void:
	if not is_host():
		return
	var before: Array = [_code, _internet]
	if _bridge.is_ready():
		_code = _bridge.code()
		_internet = "strict" if _bridge.is_strict() else "open"
	elif _code != "" and _code == _bridge.code():
		pass # Un corte del tablón: vuelve solo y el código repartido sigue siendo el bueno.
	elif _router_ip != "" and _bridge_left <= 0.0:
		var opened: bool = _router_ip != "no"
		_internet = "open" if opened else "lan"
		_code = RoomCode.encode(_router_ip if opened else PortMapper.local_ipv4(), _port)
	if before != [_code, _internet]:
		session_changed.emit()


# --- Presentación -------------------------------------------------------------------

## Texto ajeno: una línea, sin caracteres de control y recortado.
static func clean_text(raw: Variant, limit: int) -> String:
	if not raw is String:
		return ""
	var out: String = ""
	for c: String in (raw as String).substr(0, limit * 4).strip_edges():
		var code: int = c.unicode_at(0)
		# Fuera controles, marcas invisibles y cambios de dirección del texto
		if code >= 32 and not (code >= 127 and code < 160) and not (code >= 0x200B and code <= 0x200F) and not (code >= 0x2028 and code <= 0x202E) and not (code >= 0x2060 and code <= 0x206F) and code != 0xFEFF:
			out += c
	return out.substr(0, limit).strip_edges()


func _my_name() -> String:
	return GameState.character_name if GameState.character_name != "" else "Errante"


func _mark_look() -> void:
	_look_dirty = true


## Lo que los demás necesitan para dibujarme.
func _my_look() -> Dictionary:
	var items: Array = []
	for slot: int in [GameEnums.EquipSlot.MAIN_HAND, GameEnums.EquipSlot.OFF_HAND]:
		var it: ItemInstance = GameState.equipment.get_item(slot)
		items.append(_item_look(it.to_dict()) if it != null else {})
	return {"name": _my_name(), "level": GameState.level, "appearance": GameState.appearance.duplicate(), "items": items}


## De un objeto ajeno solo interesa su aspecto: base, rareza, semilla y escuelas de sus afijos.
static func _item_look(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = raw
	var id: Variant = d.get("id")
	if not id is String or ItemDatabase.get_item_data(id as String) == null:
		return {}
	var affixes: Array = []
	var list: Variant = d.get("affixes")
	if list is Array:
		for a: Variant in (list as Array).slice(0, 6):
			if a is Dictionary:
				affixes.append({"id": clean_text((a as Dictionary).get("id"), 40), "school": _int(a as Dictionary, "school", 0, 0, 3), "prefix": (a as Dictionary).get("prefix") == true, "bonuses": {}})
	return {
		"id": id, "rarity": _int(d, "rarity", 0, 0, GameEnums.ItemRarity.size() - 1),
		"look": _int(d, "look", 0, -0x7FFFFFFF, 0x7FFFFFFF), "affixes": affixes,
	}


static func _int(d: Dictionary, key: String, fallback: int, lo: int, hi: int) -> int:
	var v: Variant = d.get(key)
	if v is float and not is_finite(v as float) or not (v is int or v is float):
		return fallback
	return clampi(int(v), lo, hi)


func _clean_look(raw: Dictionary) -> Dictionary:
	var who: String = clean_text(raw.get("name"), SaveManager.NAME_MAX)
	var items: Array = []
	var list: Variant = raw.get("items")
	for i: int in range(2):
		items.append(_item_look((list as Array)[i]) if list is Array and (list as Array).size() > i else {})
	return {
		"name": who if who != "" else "Errante", "level": _int(raw, "level", 1, 1, 999),
		"appearance": GameState.sanitize_appearance(raw.get("appearance")), "items": items,
	}


func _new_member(look: Dictionary, slot: int) -> Dictionary:
	var m: Dictionary = look.duplicate()
	m.merge({"slot": slot, "hp": 1.0, "down": false, "ping": -1})
	return m


## Cargar una zona dispara la latencia medida y ENet responde tirando casi todo lo no fiable durante
## segundos: el compañero no aparecía o iba a saltos. Las posturas son pequeñas: que no tire ninguna.
func _keep_poses(peer_id: int) -> void:
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var peer: ENetPacketPeer = enet.get_peer(peer_id) if enet != null else null
	if peer != null:
		peer.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func _on_peer_connected(peer_id: int) -> void:
	_keep_poses(peer_id)
	if is_host():
		_strangers[peer_id] = 0.0


func _on_connected() -> void:
	_hello.rpc_id(1, hello_protocol, _my_look())


func _on_peer_disconnected(peer_id: int) -> void:
	_strangers.erase(peer_id)
	if not is_host() or not _members.has(peer_id):
		return
	var who: String = member_name(peer_id)
	_forget(peer_id)
	world.peer_left(peer_id)
	_send_roster()
	announce("%s salió de la sala" % who, Color("#FFB347"))


func _forget(peer_id: int) -> void:
	_members.erase(peer_id)
	var r: RemotePlayer = _remote(peer_id)
	if r != null:
		r.queue_free()
	_remotes.erase(peer_id)
	ghosts.clear_peer(peer_id)
	if is_host():
		trade.peer_gone(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func _hello(protocol: int, look: Dictionary) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not is_host() or not _strangers.has(id):
		return
	if protocol != PROTOCOL:
		_refuse(id, "La sala usa otra versión del juego: actualicen desde el menú principal")
		return
	if _members.size() >= capacity:
		_refuse(id, "La sala está llena (%d de %d)" % [_members.size(), capacity])
		return
	_strangers.erase(id)
	var used: Array = _members.values().map(func(m: Dictionary) -> int: return int(m["slot"]))
	var slot: int = 1
	while used.has(slot):
		slot += 1
	_members[id] = _new_member(_clean_look(look), slot)
	_welcome.rpc_id(id, _room_name)
	_send_roster()
	world.peer_joined(id)
	ghosts.resend()
	announce("%s entró en la sala" % member_name(id), Color("#7CFF9E"))


## Explica el motivo y corta un instante después, para que el aviso llegue.
func _refuse(peer_id: int, reason: String) -> void:
	_refused.rpc_id(peer_id, reason)
	_strangers.erase(peer_id)
	if _members.has(peer_id):
		_forget(peer_id)
		world.peer_left(peer_id)
		_send_roster()
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	get_tree().create_timer(0.5, true, false, true).timeout.connect(func() -> void:
		if is_host() and multiplayer.multiplayer_peer == peer and multiplayer.get_peers().has(peer_id):
			peer.disconnect_peer(peer_id)
	)


@rpc("authority", "call_remote", "reliable")
func _refused(reason: String) -> void:
	_fail(clean_text(reason, 120))


@rpc("authority", "call_remote", "reliable")
func _welcome(p_room: String) -> void:
	if state != State.CONNECTING:
		return
	state = State.CLIENT
	_room_name = clean_text(p_room, ROOM_NAME_MAX)
	world.start_client()


func _send_roster() -> void:
	var list: Array = []
	for id: int in _members:
		var m: Dictionary = _members[id]
		list.append([id, m["slot"], {"name": m["name"], "level": m["level"], "appearance": m["appearance"], "items": m["items"]}])
	_send_all(_roster, [list])
	_dress_remotes()
	session_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _roster(list: Array) -> void:
	if not is_client():
		return
	var fresh: Dictionary = {}
	for raw: Variant in list.slice(0, MAX_PLAYERS):
		if not (raw is Array and (raw as Array).size() == 3 and raw[0] is int and raw[1] is int and raw[2] is Dictionary):
			continue
		var id: int = raw[0]
		var m: Dictionary = _new_member(_clean_look(raw[2] as Dictionary), clampi(raw[1] as int, 0, MAX_PLAYERS - 1))
		if _members.has(id):
			for key: String in ["hp", "down", "ping"]:
				m[key] = _members[id][key]
		fresh[id] = m
	for id: int in _members.keys():
		if not fresh.has(id):
			_forget(id)
	_members = fresh
	_dress_remotes()
	session_changed.emit()


func _dress_remotes() -> void:
	for r: RemotePlayer in remotes():
		if _members.has(r.peer_id):
			r.dress(_members[r.peer_id] as Dictionary, member_color(r.peer_id))


@rpc("any_peer", "call_remote", "reliable")
func _look(raw: Dictionary) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host() and _members.has(id):
		_members[id].merge(_clean_look(raw), true)
		_send_roster()


## Aviso en pantalla para toda la sala.
func announce(text: String, color: Color) -> void:
	EventBus.toast_message.emit(text, color)
	_send_all(_toast, [text, color])


@rpc("authority", "call_remote", "reliable")
func _toast(text: String, color: Color) -> void:
	EventBus.toast_message.emit(clean_text(text, 120), color)


# --- Envío --------------------------------------------------------------------------

## Del anfitrión a todos los invitados aceptados, menos `skip`.
func _send_all(method: Callable, args: Array, skip: int = 0) -> void:
	if not is_host():
		return
	for id: int in _members:
		if id != 1 and id != skip:
			rpc_id.callv([id, method.get_method()] + args)


# --- Bucle --------------------------------------------------------------------------

func _process(delta: float) -> void:
	match state:
		State.OFFLINE:
			return
		State.CONNECTING:
			_join_left -= delta
			if _join_left <= 0.0:
				_fail("La sala no responde: comprueba el código y que siga abierta")
			return
	if is_host():
		if _bridge_left > 0.0:
			_bridge_left -= delta
			if _bridge_left <= 0.0:
				_refresh_code()
		for id: int in _strangers.keys():
			_strangers[id] = float(_strangers[id]) + delta
			if float(_strangers[id]) > HELLO_TIMEOUT:
				_strangers.erase(id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
		_ping_left -= delta
		if _ping_left <= 0.0:
			_ping_left = PING_EVERY
			_measure_pings()
	if _look_dirty:
		_look_dirty = false
		_update_my_look()
	_pose_left -= delta
	if _pose_left <= 0.0:
		_pose_left = maxf(0.0, _pose_left + POSE_EVERY)
		_send_pose()


func _physics_process(delta: float) -> void:
	if is_online():
		ghosts.tick(delta)


func _update_my_look() -> void:
	if is_host():
		_members[1].merge(_my_look(), true)
		_send_roster()
	else:
		_look.rpc_id(1, _my_look())


func _measure_pings() -> void:
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return
	var flat := PackedInt32Array()
	for id: int in _members:
		if id != 1 and multiplayer.get_peers().has(id):
			_members[id]["ping"] = int(enet.get_peer(id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
			flat.append_array([id, int(_members[id]["ping"])])
	_send_all(_pings, [flat])


@rpc("authority", "call_remote", "unreliable")
func _pings(flat: PackedInt32Array) -> void:
	for i: int in range(0, flat.size() - 1, 2):
		if _members.has(flat[i]):
			_members[flat[i]]["ping"] = clampi(flat[i + 1], 0, 9999)


# --- Posturas -----------------------------------------------------------------------

func _send_pose() -> void:
	var wr: WorldRoot = world.root()
	if wr == null or not is_instance_valid(wr.get_player()) or not _members.has(my_id()):
		return
	var data: PackedFloat32Array = wr.get_player().net_pose()
	_members[my_id()]["hp"] = data[RemotePlayer.HP]
	_members[my_id()]["down"] = (int(data[RemotePlayer.FLAGS]) & RemotePlayer.F_DOWN) != 0
	if is_host():
		_send_all(_pose, [1, world.loaded_epoch, data])
	else:
		_pose_up.rpc_id(1, world.loaded_epoch, data)


@rpc("any_peer", "call_remote", "unreliable_ordered", CH_POSE)
func _pose_up(p_epoch: int, data: PackedFloat32Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host() and _members.has(id) and RemotePlayer.is_valid_pose(data):
		_apply_pose(id, p_epoch, data)
		_send_all(_pose, [id, p_epoch, data], id)


@rpc("authority", "call_remote", "unreliable_ordered", CH_POSE)
func _pose(peer_id: int, p_epoch: int, data: PackedFloat32Array) -> void:
	if is_client() and peer_id != my_id() and _members.has(peer_id) and RemotePlayer.is_valid_pose(data):
		_apply_pose(peer_id, p_epoch, data)


func _apply_pose(peer_id: int, p_epoch: int, data: PackedFloat32Array) -> void:
	var m: Dictionary = _members[peer_id]
	m["hp"] = clampf(data[RemotePlayer.HP], 0.0, 1.0)
	m["down"] = (int(data[RemotePlayer.FLAGS]) & RemotePlayer.F_DOWN) != 0
	var r: RemotePlayer = _remote(peer_id)
	var wr: WorldRoot = world.root()
	# Quien todavía está cargando otra zona no se dibuja en esta.
	if wr == null or p_epoch != world.loaded_epoch:
		if r != null:
			r.queue_free()
			_remotes.erase(peer_id)
		return
	if r == null:
		r = RemotePlayer.new()
		r.peer_id = peer_id
		r.name = "Remote%d" % peer_id
		wr.add_actor(r)
		_remotes[peer_id] = r
		r.dress(m, member_color(peer_id))
	r.apply_pose(data)


# --- Efectos y fantasmas de habilidad ------------------------------------------------

## Efecto visual que deben ver los compañeros. Solo tipos simples (sin nodos, recursos ni Callable).
func send_fx(kind: String, args: Array) -> void:
	if is_host():
		_send_all(_fx, [1, kind, args])
	elif is_client():
		_fx_up.rpc_id(1, kind, args)


@rpc("any_peer", "call_remote", "unreliable", CH_FX)
func _fx_up(kind: String, args: Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host() and _members.has(id):
		_send_all(_fx, [id, kind, args], id)
		_play_fx(id, kind, args)


@rpc("authority", "call_remote", "unreliable", CH_FX)
func _fx(peer_id: int, kind: String, args: Array) -> void:
	_play_fx(peer_id, kind, args)


func _play_fx(peer_id: int, kind: String, args: Array) -> void:
	# Solo si comparte zona: el que carga otra no tiene aquí su figura.
	if world.root() != null and _remote(peer_id) != null:
		NetFx.play(world.root(), peer_id, kind, args)


## Mensaje de SkillGhosts a los demás.
func send_ghost(op: String, payload: Array, reliable: bool) -> void:
	if is_host():
		_send_all(_ghost if reliable else _ghost_fast, [1, op, payload])
	elif is_client():
		rpc_id(1, &"_ghost_up" if reliable else &"_ghost_up_fast", op, payload)


@rpc("any_peer", "call_remote", "reliable", CH_FX)
func _ghost_up(op: String, payload: Array) -> void:
	_relay_ghost(op, payload, _ghost)


@rpc("any_peer", "call_remote", "unreliable", CH_FX)
func _ghost_up_fast(op: String, payload: Array) -> void:
	_relay_ghost(op, payload, _ghost_fast)


func _relay_ghost(op: String, payload: Array, method: Callable) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host() and _members.has(id):
		_send_all(method, [id, op, payload], id)
		_receive_ghost(id, op, payload)


@rpc("authority", "call_remote", "reliable", CH_FX)
func _ghost(peer_id: int, op: String, payload: Array) -> void:
	_receive_ghost(peer_id, op, payload)


@rpc("authority", "call_remote", "unreliable", CH_FX)
func _ghost_fast(peer_id: int, op: String, payload: Array) -> void:
	_receive_ghost(peer_id, op, payload)


func _receive_ghost(peer_id: int, op: String, payload: Array) -> void:
	if world.root() != null and _remote(peer_id) != null:
		ghosts.receive(peer_id, op, payload)
