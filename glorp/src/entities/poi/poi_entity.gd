class_name PoiEntity
extends PlaceNode
## Un lugar de interés en el mundo. Solo enseña su estado y pasa los intentos de uso a PoiDirector.

var director: PoiDirector = null
var index: int = 0
var poi: Dictionary = {}

var _stage: int = 0
var _uses: int = 0
var _found: bool = false
var _biome: String = ""


func setup(p_director: PoiDirector, p_index: int, p_poi: Dictionary, p_biome: String) -> void:
	director = p_director
	index = p_index
	poi = p_poi
	_biome = p_biome
	accent = PoiCatalog.color(poi)
	title = PoiCatalog.title(poi)
	halo = 18.0


func show_state(state: Dictionary) -> void:
	_stage = int(state["stage"])
	_uses = int(state["n"])
	_found = bool(state["found"])
	frames = PoiArt.frames(str(poi["kind"]), str(poi["variant"]), _biome, _stage)
	refresh_look()
	set_usable(_stage == PoiDirector.IDLE)


func shows_name() -> bool:
	return _found


## En el pozo decide el lado: a la izquierda se ofrece sangre y a la derecha, Esquirlas.
func choice_of(player: Node2D) -> int:
	return PoiDirector.BY_BLOOD if str(poi["kind"]) == "well" and player != null and player.global_position.x < global_position.x else PoiDirector.BY_SHARDS


func prompt_text(player: Node2D) -> String:
	if _stage == PoiDirector.DONE:
		return ""
	var kind_id: String = str(poi["kind"])
	if _stage == PoiDirector.ACTIVE:
		return "Precinto roto: oleada %d de %d" % [_uses, PoiCatalog.WAVES] if kind_id == "cursed_chest" else "Quedan %d" % director.alive(index)
	match kind_id:
		"camp":
			var guards: int = director.alive(index)
			return "Custodiado: quedan %d" % guards if guards > 0 else "[E] Abrir el tesoro"
		"well":
			return "[E] Ofrecer sangre (%d%% de vida)" % int(PoiCatalog.WELL_BLOOD * 100.0) if choice_of(player) == PoiDirector.BY_BLOOD else "[E] Ofrecer %d Esquirlas" % PoiCatalog.well_price(director.memory.level)
		"vending":
			return "[E] Meter %d Esquirlas" % PoiCatalog.vending_price(_uses, director.memory.level)
		"graveyard":
			return "[E] Reparar la torreta (%d Esq.)" % PoiCatalog.repair_price(director.memory.level)
	return "[E] " + str(PoiCatalog.info(kind_id)["action"])


func activate(player: Node2D) -> void:
	director.request(index, choice_of(player))
