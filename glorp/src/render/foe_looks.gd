class_name FoeLooks
extends RefCounted
## Qué aspecto, nombre y colores tiene cada enemigo en cada zona. El tipo (IA, daño, botín) es el
## mismo en todas; el dibujo es "<tipo>_<estilo>" y lo deduce cada equipo de su zona, así que no viaja
## por la red. Un tipo sin dibujo en un estilo usa el suyo de siempre. El arte vive en
## `foes/foe_<estilo>.gd` y no se carga hasta que hace falta.

## Estilo de cada zona; las cavernas usan el de la suya.
const ZONES: Dictionary = {
	"overworld": "spore", "ashen_foundry": "ember", "ashfrost_pass": "fridge", "crystal_glacier": "ice", "volt_marsh": "marsh",
	"drowned_rails": "rails", "bone_clockwork": "bone", "dungeon_boss": "crypt",
	"glass_dunes": "dune", "amber_hive": "hive", "endless_archive": "archive",
}
## Qué tipos salen en cada estilo.
const CAST: Dictionary = {
	"spore": ["spore_crawler", "void_acolyte", "coil_drone"],
	"ember": ["spore_crawler", "coil_drone", "void_acolyte"],
	"fridge": ["spore_crawler", "coil_drone", "void_acolyte"],
	"ice": ["spore_crawler", "coil_drone", "void_acolyte"],
	"marsh": ["volt_leech", "spore_crawler", "coil_drone", "void_acolyte"],
	"rails": ["volt_leech", "coil_drone", "bone_sentinel", "void_acolyte"],
	"bone": ["bone_sentinel", "void_acolyte", "coil_drone", "volt_leech"],
	"crypt": ["void_acolyte", "coil_drone", "spore_crawler", "bone_sentinel"],
	"dune": ["glass_scarab", "spore_crawler", "coil_drone", "bone_sentinel"],
	"hive": ["amber_wasp", "spore_crawler", "bone_sentinel", "void_acolyte"],
	"archive": ["ink_tome", "void_acolyte", "coil_drone", "volt_leech"],
}
## Los dibujos de siempre, y el estilo que los usa tal cual.
const ORIGINALS: Dictionary = {"spore_crawler": "spore", "volt_leech": "marsh", "bone_sentinel": "bone", "void_acolyte": "crypt"}
const ORIGINAL_NAMES: Dictionary = {
	"spore_crawler": "Reptador de Esporas", "void_acolyte": "Acólito del Vacío", "coil_drone": "Dron de Bobina",
	"volt_leech": "Sanguijuela Voltaica", "bone_sentinel": "Centinela de Hueso",
}
## Los tipos nuevos no tienen dibujo sin estilo: fuera de su zona llevan el de casa.
const NATIVE: Dictionary = {"glass_scarab": "dune", "amber_wasp": "hive", "ink_tome": "archive"}
const TYPES: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone", "volt_leech", "bone_sentinel", "glass_scarab", "amber_wasp", "ink_tome"]
const CHIEF: String = "_chief"


## Lo que ofrecen los archivos de arte de un estilo, ya reunido.
class Pack:
	extends RefCounted

	var sprites: Dictionary = {}   ## id -> lienzo
	var names: Dictionary = {}
	var raise: Dictionary = {}
	var shots: Dictionary = {}
	var style: Dictionary = {}
	var painters: Dictionary = {}  ## id -> guion que lo dibuja


static var _packs: Dictionary = {}
static var _lock: Mutex = Mutex.new()


## Arte de un estilo. Puede pedirse desde cualquier hilo.
static func pack(style: String) -> Pack:
	_lock.lock()
	var p: Pack = _packs.get(style) as Pack
	if p == null:
		p = Pack.new()
		if style in ["ember", "ice"]:
			_add(p, load("res://src/render/cave_foe_art.gd") as Script, "_" + style)
		var path: String = "res://src/render/foes/foe_%s.gd" % style
		if ZONES.values().has(style) and ResourceLoader.exists(path):
			_add(p, load(path) as Script, "")
		_packs[style] = p
	_lock.unlock()
	return p


static func _add(p: Pack, art: Script, only: String) -> void:
	if art == null or not art.can_instantiate():
		return
	var c: Dictionary = art.get_script_constant_map()
	for id: String in c.get("SPRITES", {}):
		if only == "" or id.contains(only):
			p.sprites[id] = c["SPRITES"][id]
			p.painters[id] = art
	var own: Dictionary = c.get("STYLE", (c.get("STYLES", {}) as Dictionary).get(only.trim_prefix("_"), {}))
	for id: String in c.get("SHOTS", {}):
		p.shots[id] = c["SHOTS"][id]
		p.painters[id] = art
	p.names.merge(c.get("NAMES", {}), true)
	p.raise.merge(c.get("RAISE", {}), true)
	if not own.is_empty():
		p.style = own


# --- Zona -> aspecto ----------------------------------------------------------------------

static func style_of(zone_id: String) -> String:
	return str(ZONES.get(ZoneRegistry.parent_of(zone_id) if ZoneRegistry.is_cave(zone_id) else zone_id, ""))


## Dibujo de un enemigo en una zona. "_chief" es el guardián de esa especie, si tiene uno.
static func sprite_for(enemy_type: String, zone_id: String, guardian: bool = false) -> String:
	return look_in(enemy_type, style_of(zone_id), guardian)


static func look_in(enemy_type: String, style: String, guardian: bool = false) -> String:
	var id: String = "%s_%s" % [enemy_type, style]
	if style != "":
		var p: Pack = pack(style)
		if guardian and p.sprites.has(id + CHIEF):
			return id + CHIEF
		if p.sprites.has(id):
			return id
	return "%s_%s" % [enemy_type, NATIVE[enemy_type]] if NATIVE.has(enemy_type) else enemy_type


## Estilo de un dibujo de enemigo; "" en los de siempre y en lo que no es un enemigo.
static func style_of_look(look: String) -> String:
	var style: String = look.trim_suffix(CHIEF).trim_prefix(base_of(look)).trim_prefix("_")
	return style if CAST.has(style) else ""


## Tipo de enemigo de un dibujo; "" si no lo es.
static func base_of(look: String) -> String:
	for type: String in TYPES:
		if look == type or look.begins_with(type + "_"):
			return type
	return ""


## Colores de un dibujo; vacío en los de siempre.
static func palette(look: String) -> Dictionary:
	var style: String = style_of_look(look)
	return pack(style).style if style != "" else {}


static func raise_of(look: String) -> float:
	var style: String = style_of_look(look)
	return float(pack(style).raise.get(look, pack(style).raise.get(look.trim_suffix(CHIEF), 0.0))) if style != "" else 0.0


static func name_of(look: String) -> String:
	var style: String = style_of_look(look)
	var plain: String = look.trim_suffix(CHIEF)
	if style != "" and pack(style).names.has(plain):
		return str(pack(style).names[plain])
	return str(ORIGINAL_NAMES.get(base_of(look), ""))


## Disparo enemigo en una zona: [dibujo con su estilo, color], o vacío si es el normal. Solo cambia lo que se ve.
static func shot_for(sprite_id: String, zone_id: String) -> Array:
	var style: String = style_of(zone_id)
	var look: Dictionary = pack(style).style if style != "" else {}
	if look.is_empty() or not (look.get("shots", {}) as Dictionary).has(sprite_id):
		return []
	return ["%s@%s" % [look["shots"][sprite_id], style], look["tone"]]


## Dibujos que salen en una zona: su reparto, los guardianes y los `extra` que pueda convocar su jefe.
static func looks_of(zone_id: String, extra: Array = []) -> Array[String]:
	var out: Array[String] = []
	var style: String = style_of(zone_id)
	if style == "":
		return out
	for type: String in (CAST[style] as Array) + extra:
		for chief: bool in [false, true]:
			var look: String = look_in(type, style, chief)
			if not out.has(look):
				out.append(look)
	return out


# --- Dibujo -------------------------------------------------------------------------------

## ¿Es un enemigo con estilo, o un disparo suyo?
static func has_sprite(id: String) -> bool:
	return has_look(id) or is_shot(id)


static func has_look(id: String) -> bool:
	var style: String = style_of_look(id)
	return style != "" and pack(style).sprites.has(id)


## Los disparos van como "<dibujo>@<estilo>": así no chocan con los de jefes y jugadores.
static func is_shot(id: String) -> bool:
	var parts: PackedStringArray = id.split("@")
	return parts.size() == 2 and CAST.has(parts[1]) and pack(parts[1]).shots.has(parts[0])


static func draw(id: String, p: Dictionary) -> Image:
	var parts: PackedStringArray = id.split("@")
	var from: Pack = pack(parts[1] if parts.size() == 2 else style_of_look(id))
	return (from.painters[parts[0]] as Script).call("draw", parts[0], p) as Image
