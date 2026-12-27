class_name PortMapper
extends Node
## Abre el puerto de la sala en el router por UPnP. Cada paso tarda segundos: va en un hilo, uno
## detrás de otro, y el juego nunca espera salvo al cerrarse.

signal finished(ok: bool, external_ip: String)

const DISCOVER_MS: int = 2000
## Adaptadores que no llevan a la red de casa.
const VIRTUAL: Array[String] = ["vethernet", "wsl", "virtualbox", "vmware", "docker", "hyper-v", "loopback", "tailscale", "zerotier", "vpn"]

## Crea el cliente UPnP (las pruebas ponen uno falso).
var factory: Callable = func() -> Variant: return UPNP.new()

var _thread: Thread = null
var _jobs: Array[Callable] = []
## Solo lo tocan los pasos del hilo, que nunca se solapan.
var _upnp: Variant = null
## Cambia con cada open/close: el resultado de un intento viejo ya no se anuncia.
var _ticket: int = 0
var _ports: Array[int] = []


## `also`: otros puertos del mismo equipo que conviene abrir (el del túnel).
func open(port: int, also: int = 0) -> void:
	close()
	_ports = [port]
	if also != 0:
		_ports.append(also)
	_jobs.append(_open_job.bind(_ports.duplicate(), _ticket))
	_next()


## Borra las reglas del router.
func close() -> void:
	_ticket += 1
	if _ports.is_empty():
		return
	_jobs.append(_close_job.bind(_ports))
	_ports = []
	_next()


func _next() -> void:
	if _thread != null or _jobs.is_empty():
		return
	_thread = Thread.new()
	_thread.start(_jobs.pop_front())


func _exit_tree() -> void:
	close()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	for job: Callable in _jobs:
		job.call()
	_jobs.clear()


func _open_job(ports: Array[int], ticket: int) -> void:
	var ip: String = ""
	var client: Variant = factory.call()
	if int(client.discover(DISCOVER_MS)) == UPNP.UPNP_RESULT_SUCCESS:
		var gateway: Variant = client.get_gateway()
		if gateway != null and gateway.is_valid_gateway() and ports.all(func(p: int) -> bool: return int(client.add_port_mapping(p, p, "GLORP", "UDP", 0)) == UPNP.UPNP_RESULT_SUCCESS):
			_upnp = client
			ip = str(client.query_external_address())
	_done.call_deferred(ticket, ip)


func _close_job(ports: Array[int]) -> void:
	if _upnp != null:
		for p: int in ports:
			_upnp.delete_port_mapping(p, "UDP")
		_upnp = null
	_done.call_deferred(-1, "")


func _done(ticket: int, ip: String) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if ticket == _ticket:
		# Con una IP que no es pública (doble router, red del operador) nadie de fuera llega.
		var ok: bool = is_public(ip)
		finished.emit(ok, ip if ok else "")
	_next()


static func is_public(ipv4: String) -> bool:
	var o: PackedInt32Array = RoomCode.octets_of(ipv4)
	if o.is_empty() or o[0] == 0 or o[0] == 10 or o[0] == 127 or o[0] >= 224:
		return false
	return not ((o[0] == 172 and o[1] >= 16 and o[1] <= 31) or (o[0] == 192 and o[1] == 168) or (o[0] == 100 and o[1] >= 64 and o[1] <= 127) or (o[0] == 169 and o[1] == 254))


## La dirección de este equipo en la red de casa, o "" si no hay red.
static func local_ipv4() -> String:
	return best_local(IP.get_local_interfaces())


static func best_local(interfaces: Array) -> String:
	var best: String = ""
	var best_score: int = 0
	for card: Dictionary in interfaces:
		var label: String = ("%s %s" % [card.get("friendly", ""), card.get("name", "")]).to_lower()
		var virtual: bool = VIRTUAL.any(func(word: String) -> bool: return label.contains(word))
		for address: String in card.get("addresses", []):
			var o: PackedInt32Array = RoomCode.octets_of(address)
			if o.is_empty() or o[0] == 127 or o[0] == 0 or (o[0] == 169 and o[1] == 254):
				continue
			var score: int = 1 if is_public(address) else (4 if o[0] == 192 else 3)
			if virtual:
				score = 0
			if best == "" or score > best_score:
				best = address
				best_score = score
	return best
