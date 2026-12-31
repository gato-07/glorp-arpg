class_name Expedition
extends RefCounted
## Memoria de la expedición en curso: las zonas pisadas y el portal al Bastión. Vive solo en la
## partida abierta; al cambiar de expedición (o de mundo, en una sala) se suelta entera. El trazado es
## fijo en cada mundo y lo explorado lo recuerda GameState.atlas; cofres, grupos y lugares se sortean.

const PORTAL_TAG: String = "town_portal"

## id de zona -> ZoneMemory
var zones: Dictionary = {}
## Portal abierto: {zone, pos (donde estaba quien lo abrió), at (el portal), owner}; vacío = ninguno
var portal: Dictionary = {}

var _seed: int = 0
var _number: int = -1


## Empieza de cero si el mundo o el número de expedición son otros.
func sync(world_seed: int, number: int) -> void:
	if world_seed != _seed or number != _number:
		_drop()
		_seed = world_seed
		_number = number


func _drop() -> void:
	GameState.atlas.settle()
	zones.clear()


func forget() -> void:
	_drop()
	portal = {}
	_number = -1


func memory(zone_id: String) -> ZoneMemory:
	return zones.get(zone_id) as ZoneMemory


## Cada mundo conserva sus mapas; en cada expedición cambia lo que hay dentro.
func open_zone(zone_id: String, level: int) -> ZoneMemory:
	if not zones.has(zone_id):
		var zone: ZoneData = ZoneGenerator.generate_zone(zone_id, _seed + absi(zone_id.hash()) % 9973, 0 if zone_id == "hub" else maxi(0, _number) + 1)
		GameState.atlas.open(zone, _seed, GameState.run_seed)
		zones[zone_id] = ZoneMemory.new(zone, level)
	var m: ZoneMemory = zones[zone_id] as ZoneMemory
	if not ZoneRegistry.is_cave(zone_id) and not ZoneRegistry.caves_of(zone_id).is_empty() and m.cave != ZoneMemory.Cave.EXPLORED:
		m.cave = ZoneMemory.Cave.EXPLORED if cave_explored(zone_id) else ZoneMemory.Cave.UNSEEN
	return m


## ¿Cayeron en esta expedición los guardianes de todas las plantas de su caverna?
func cave_explored(zone_id: String) -> bool:
	return ZoneRegistry.caves_of(zone_id).all(func(c: String) -> bool: return memory(c) != null and memory(c).guardian_dead)


## Salir del Bastión hacia una zona de combate, salvo por el portal propio, es otra expedición.
static func starts_with(from: String, to: String, tag: String) -> bool:
	return from == "hub" and ZoneRegistry.tier_of(to) > 0 and tag != PORTAL_TAG


## A una caverna solo se entra por su boca, desde la zona o la planta de al lado, o por un portal
## abierto dentro. Las demás zonas no ponen condiciones aquí.
static func can_enter(from: String, to: String, tag: String) -> bool:
	return not ZoneRegistry.is_cave(to) or tag == PORTAL_TAG or ZoneRegistry.above(to) == from or ZoneRegistry.above(from) == to


## ¿Hay un portal abierto que lleve de una zona a la otra?
func portal_links(from: String, to: String) -> bool:
	return not portal.is_empty() and (to == "hub" and from == str(portal["zone"]) or from == "hub" and to == str(portal["zone"]))


## Portal recibido por la red. Vacío o mal formado = no hay portal.
static func clean_portal(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = raw
	if not (d.get("zone") is String and d.get("pos") is Vector2 and d.get("at") is Vector2 and d.get("owner") is int):
		return {}
	if ZoneRegistry.tier_of(d["zone"]) == 0 or not (d["pos"] as Vector2).is_finite() or not (d["at"] as Vector2).is_finite():
		return {}
	return {"zone": d["zone"], "pos": d["pos"], "at": d["at"], "owner": d["owner"]}
