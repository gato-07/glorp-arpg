class_name PoiCatalog
extends RefCounted
## Lugares de interés: qué son, cómo se llaman y qué cuestan. Los reparte PoiPlacer, los dibuja
## PoiArt y los hace funcionar PoiDirector.

## space: pide un claro para pelear. hidden: busca rincones. uses: veces que se puede usar.
## action: texto del aviso de la tecla E.
const KINDS: Dictionary = {
	"shrine": {"name": "Santuario", "hint": "", "action": "Rezar", "color": Color("#FFE08A"), "weight": 1.5},
	"cursed_chest": {"name": "Cofre Precintado", "hint": "Romper el precinto implica aceptar las condiciones.", "action": "Romper el precinto", "color": Color("#FF5E7A"), "weight": 1.0, "space": true},
	"camp": {"name": "Campamento de Élite", "hint": "Tienen un tesoro y turnos de guardia.", "action": "Abrir el tesoro", "color": Color("#FFB04A"), "weight": 1.0, "space": true},
	"well": {"name": "Pozo de Glorp", "hint": "Acepta sangre por la izquierda y Esquirlas por la derecha.", "action": "", "color": Color("#7CFF9E"), "weight": 1.0},
	"totem": {"name": "Tótem de Reclamaciones", "hint": "Pulsa y saldrá alguien a atenderte. Mal.", "action": "Presentar una queja", "color": Color("#D07BFF"), "weight": 1.0, "space": true},
	"vending": {"name": "Expendedora Averiada", "hint": "Acepta Esquirlas. Lo demás es negociable.", "action": "", "color": Color("#63C5FF"), "weight": 1.0},
	"stash": {"name": "Alijo Escondido", "hint": "Alguien lo guardó para luego. Ya es luego.", "action": "Rebuscar", "color": Color("#FFD94A"), "weight": 1.0, "hidden": true},
	"graveyard": {"name": "Cementerio de Tecnología", "hint": "Descansen en piezas. Una torreta aún parpadea.", "action": "Reparar la torreta", "color": Color("#42F5E6"), "weight": 1.0, "space": true},
}

const SHRINE_TIME: float = 90.0
const IDOL_TIME: float = 60.0
## El ídolo cobra por adelantado esta parte de la vida actual.
const IDOL_PRICE: float = 0.35
const SHRINES: Dictionary = {
	"fury": {"name": "Santuario del Mal Genio", "hint": "Reza flojito. Contesta fuerte.", "color": Color("#FF8A5E"), "icon": "elixir_fury", "gain": "Golpeas más rápido y con peor intención",
		"bonuses": {"attack_speed_bonus": 0.20, "crit_chance_bonus": 0.08}},
	"stone": {"name": "Santuario de la Piedra Paciente", "hint": "Lleva siglos esperando. No le corre prisa.", "color": Color("#C9C2B4"), "icon": "elixir_stone", "gain": "Todo te duele menos",
		"bonuses": {"flat_armor": 40.0, "res_physical": 0.10, "res_white": 0.10, "res_dark": 0.10, "res_tech": 0.10}},
	"haste": {"name": "Santuario del Último Turno", "hint": "Quien llega tarde, corre.", "color": Color("#7CE8FF"), "icon": "elixir_haste", "gain": "Corres más y esperas menos",
		"bonuses": {"move_speed_bonus": 32.0, "cooldown_reduction_bonus": 0.12}},
	"thirst": {"name": "Santuario de la Sed Ajena", "hint": "La copa está vacía. De momento.", "color": Color("#FF7FA8"), "icon": "elixir_hunter", "gain": "Tus golpes te devuelven vida",
		"bonuses": {"life_leech_bonus": 0.05, "flat_hp": 30.0}},
	"idol": {"name": "Ídolo sin Garantía", "hint": "Mucho poder y menos defensa. Se cobra en vida, por adelantado.", "color": Color("#C24BFF"), "icon": "elixir_focus", "gain": "Pegas como nunca. También te pegan como nunca",
		"bonuses": {"attack_speed_bonus": 0.38, "crit_chance_bonus": 0.20, "life_leech_bonus": 0.04, "res_physical": -0.22, "res_white": -0.22, "res_dark": -0.22, "res_tech": -0.22}},
}
const SHRINE_ORDER: Array[String] = ["fury", "stone", "haste", "thirst", "idol"]

const VENDING_PRICES: Array[int] = [6, 10, 16]
const WELL_SHARDS: int = 12
## Parte de la vida máxima que se lleva el pozo. Nunca mata.
const WELL_BLOOD: float = 0.30
const REPAIR_PRICE: int = 8
const WAVES: int = 3


static func info(kind: String) -> Dictionary:
	return KINDS.get(kind, {})


## Nombre, pista y color de un lugar concreto: los santuarios los toman de su variante.
static func title(poi: Dictionary) -> String:
	return str(_face(poi)["name"])


static func hint(poi: Dictionary) -> String:
	return str(_face(poi)["hint"])


static func color(poi: Dictionary) -> Color:
	return _face(poi)["color"] as Color


static func _face(poi: Dictionary) -> Dictionary:
	return SHRINES[poi["variant"]] if str(poi["kind"]) == "shrine" else KINDS[poi["kind"]]


## Veces que se puede usar antes de agotarse.
static func uses(kind: String) -> int:
	return VENDING_PRICES.size() if kind == "vending" else 1
