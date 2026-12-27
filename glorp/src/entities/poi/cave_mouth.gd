class_name CaveMouth
extends PlaceNode
## Boca de una caverna: se entra, se baja a la planta siguiente o se sale.

var target_zone: String = ""
var target_tag: String = "default"

var _prompt: String = ""

static var _art: Dictionary = {}


## from: zona donde está; to: adónde lleva.
func setup(from: String, to: String, tag: String) -> void:
	target_zone = to
	target_tag = tag
	accent = (ZoneRegistry.get_zone(from).get("accent", Color.WHITE) as Color).lightened(0.25)
	halo = 20.0
	title = ZoneRegistry.short_name(to)
	var up: bool = ZoneRegistry.above(from) == to
	if up:
		_prompt = "[E] Subir a la planta anterior" if ZoneRegistry.is_cave(to) else "[E] Salir al exterior"
	else:
		_prompt = "[E] Bajar al fondo" if ZoneRegistry.is_cave(from) else "[E] Entrar en la caverna"
	# Las salidas suben hacia la luz; dentro se baja por un pozo; fuera, cada bioma tiene su boca
	var art: String = "cave_exit" if up else ("cave_down" if ZoneRegistry.is_cave(from) else "cave_mouth_" + from)
	frames = PixelArtFactory.get_animation_frames(art, "idle")
	fps = float(BiomeArt.FPS.get(art, 4.0))


func _ready() -> void:
	super()
	add_to_group("cave_mouths")


func prompt_text(_player: Node2D) -> String:
	return _prompt


func activate(_player: Node2D) -> void:
	SoundManager.play_sfx("portal", 0.08, -10.0)
	EventBus.zone_transition_requested.emit(target_zone, target_tag)


## Marca pequeña para el mapa y el menú de viaje: un arco con su hueco.
static func mark(tone: Color) -> Texture2D:
	var key: String = "mark:" + tone.to_html(false)
	if not _art.has(key):
		var img: Image = PixelBrush.canvas(9, 8)
		for row: Array in [[0, 3, 3], [1, 2, 5], [2, 1, 7], [3, 1, 7], [4, 1, 7], [5, 1, 7], [6, 1, 7]]:
			PixelBrush.rect(img, int(row[1]), int(row[0]) + 1, int(row[2]), 1, tone)
		PixelBrush.rect(img, 3, 3, 3, 5, Color("#0b0912"))
		PixelBrush.outline(img)
		_art[key] = ImageTexture.create_from_image(img)
	return _art[key] as Texture2D
