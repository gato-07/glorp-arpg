class_name HeroArt
extends RefCounted
## Sprite del jugador según su apariencia: {id_de_opcion: indice}. La pantalla de creación se arma
## recorriendo get_option_ids(); añadir una opción aquí basta para que aparezca allí.
## El valor 0 de cada opción compone el aventurero original de Petrichor.
##
## Cada frame es una HeroPose; el dibujo por capas (capa, piernas, torso, cabeza, brazos) no sabe
## qué animación está sonando. HeroMotion guarda las poses y sus tiempos.

const W: int = 32
const H: int = 32
const CX: int = 16
## Primera fila bajo las botas. El borde inferior del lienzo queda 2 px bajo el origen del personaje.
const GROUND: int = 30

const SKIN: Array = [
	["Trigo", "#e0a878"], ["Porcelana", "#f4d3b4"], ["Canela", "#b87a4c"], ["Ébano", "#7a4a34"],
	["Oliva", "#b89a62"], ["Fúngica", "#7fb069"], ["Abisal", "#8a6cc0"], ["Glacial", "#8fc0d8"],
	["Ceniza", "#9a9aa8"], ["Magma", "#d0563a"],
]
const HAIR_COLORS: Array = [
	["Castaño", "#6e4426"], ["Azabache", "#2e2a3a"], ["Rubio", "#e0b04c"], ["Cobrizo", "#c25a28"],
	["Plata", "#c4ccd8"], ["Carmesí", "#b0283c"], ["Cian éter", "#38c8d0"], ["Violeta", "#8a4ad0"],
	["Verde musgo", "#5a9a48"], ["Rosa", "#e07ab0"],
]
const EYE_COLORS: Array = [
	["Éter", "#36edf5"], ["Ámbar", "#ffb52e"], ["Esmeralda", "#4ae87a"], ["Rubí", "#ff4a50"],
	["Amatista", "#cc7aff"], ["Luna", "#e8f2ff"], ["Azabache", "#4a3a34"], ["Solar", "#fff06a"],
]
const CLOTH: Array = [
	["Azul real", "#2f5380"], ["Carmesí", "#9c2c3c"], ["Verde bosque", "#3a7048"], ["Púrpura", "#64388c"],
	["Carbón", "#3c3e4c"], ["Marfil", "#cdbf9c"], ["Ocre", "#b07a2c"], ["Turquesa", "#24848a"],
	["Vino", "#6a2444"], ["Óxido", "#a8502c"],
]
const ACCENTS: Array = [
	["Latón", "#d9a232"], ["Plata", "#b8c8d4"], ["Cobre", "#cc7040"], ["Cian", "#30d0dc"],
	["Hueso", "#e4d8b8"], ["Esmeralda", "#3cc070"], ["Rubí", "#e04858"], ["Amatista", "#b068f0"],
]
const HAIRS: Array[String] = ["Corto", "Rapado", "Melena", "Coleta", "Cresta", "Rizos", "Moño", "Flequillo", "Trenzas", "Salvaje"]
const FACES: Array[String] = ["Lisa", "Barba corta", "Barba larga", "Bigote", "Cicatriz", "Pintura ritual", "Pecas"]
const HEADGEARS: Array[String] = [
	"Yelmo de Petrichor", "Ninguno", "Capucha", "Sombrero de bruja", "Chistera", "Gafas de éter",
	"Cuernos", "Máscara de cuervo", "Corona", "Escafandra",
]
const OUTFITS: Array[String] = [
	"Coraza", "Túnica", "Jubón de cuero", "Gabardina", "Atuendo sombrío", "Pieles", "Mono de taller", "Gala victoriana",
]
const CAPES: Array[String] = ["Capa larga", "Sin capa", "Media capa", "Capa raída", "Bufanda", "Mochila tesla", "Alas de latón"]

const LABELS: Dictionary = {
	"skin": "Piel", "eyes": "Ojos", "face": "Rostro", "hair": "Peinado", "hair_color": "Tinte",
	"headgear": "Cabeza", "outfit": "Atuendo", "outfit_color": "Tela", "accent_color": "Adornos", "cape": "Espalda",
}

const STEEL: Array[Color] = [Color("#31424d"), Color("#65808f"), Color("#a8c4d1"), Color("#e0f2f8")]
const LEATHER: Array[Color] = [Color("#422a1b"), Color("#6b442c"), Color("#94643e"), Color("#c08c58")]
const DARK: Array[Color] = [Color("#22202e"), Color("#353444"), Color("#4e4e62"), Color("#6c6e84")]
const LINEN: Array[Color] = [Color("#9a8a74"), Color("#d2c4a4"), Color("#efe6cc"), Color("#fffaf0")]


static func get_option_ids() -> Array[String]:
	return ["skin", "eyes", "face", "hair", "hair_color", "headgear", "outfit", "outfit_color", "accent_color", "cape"]


static func option_label(id: String) -> String:
	return str(LABELS.get(id, id.capitalize()))


static func option_count(id: String) -> int:
	return _values(id).size()


static func option_value_name(id: String, idx: int) -> String:
	var v: Array = _values(id)
	if v.is_empty():
		return ""
	var item: Variant = v[clampi(idx, 0, v.size() - 1)]
	return str((item as Array)[0]) if item is Array else str(item)


## Color de muestra; alfa 0 si la opción no es un color.
static func option_swatch(id: String, idx: int) -> Color:
	var v: Array = _values(id)
	if v.is_empty() or not (v[0] is Array):
		return Color.TRANSPARENT
	return Color(str((v[clampi(idx, 0, v.size() - 1)] as Array)[1]))


static func default_appearance() -> Dictionary:
	var a: Dictionary = {}
	for id: String in get_option_ids():
		a[id] = 0
	return a


static func random_appearance(rng: RandomNumberGenerator) -> Dictionary:
	var a: Dictionary = {}
	for id: String in get_option_ids():
		a[id] = rng.randi_range(0, option_count(id) - 1)
	return a


## Rellena claves ausentes y corrige índices imposibles (partidas de otras versiones).
static func sanitize(appearance: Dictionary) -> Dictionary:
	var a: Dictionary = {}
	for id: String in get_option_ids():
		var raw: Variant = appearance.get(id, 0)
		var idx: int = int(raw) if raw is int or raw is float else 0
		a[id] = idx if idx >= 0 and idx < option_count(id) else 0
	return a


static func build_frames(appearance: Dictionary, anim_name: String) -> Array[Image]:
	var look := HeroLook.new(sanitize(appearance))
	var out: Array[Image] = []
	for pose: HeroPose in HeroMotion.poses(anim_name):
		out.append(HeroPainter.paint(look, pose))
	return out


static func _values(id: String) -> Array:
	match id:
		"skin":
			return SKIN
		"eyes":
			return EYE_COLORS
		"face":
			return FACES
		"hair":
			return HAIRS
		"hair_color":
			return HAIR_COLORS
		"headgear":
			return HEADGEARS
		"outfit":
			return OUTFITS
		"outfit_color":
			return CLOTH
		"accent_color":
			return ACCENTS
		"cape":
			return CAPES
	return []
