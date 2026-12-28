class_name LightSources
extends RefCounted
## Qué alumbra y cómo: datos de cada fuente fija del decorado y de los interactuables, y el pulso de
## cada tipo. El fuego titila con los mismos fotogramas que su llama (FlameArt).


class Source:
	extends RefCounted

	var at: Vector2 = Vector2.ZERO
	var radius: float = 40.0
	var color: Color = Color.WHITE
	var energy: float = 0.6
	var haze: float = 0.5
	## Tipo: decide el pulso y las partículas (SourceFx).
	var style: String = "lamp"
	var phase: float = 0.0
	## Donde nace la luz de verdad (la llama, el farol), para las partículas.
	var tip: Vector2 = Vector2.ZERO


const FIRE: Color = Color("#ff8628")
const WARM: Color = Color("#ffb050")
const VOLT: Color = Color("#bfe848")
const TESLA: Color = Color("#48cfff")
const ICE: Color = Color("#50b4ff")

## prop -> [radio, color, fuerza, neblina, tipo, altura de la luz (parte de la altura del dibujo)]
const PROPS: Dictionary = {
	"prop_brazier": [94.0, FIRE, 0.72, 0.75, "fire", 0.62],
	"prop_cave_torch": [104.0, FIRE, 0.80, 0.75, "torch", 0.74],
	"prop_skull_lantern": [92.0, WARM, 0.72, 0.65, "candle", 0.86],
	"prop_frost_brazier": [88.0, FIRE, 0.66, 0.65, "frostfire", 0.66],
	"prop_ice_ember": [72.0, Color("#ff9e66"), 0.50, 0.55, "ember", 0.44],
	"prop_forge": [116.0, Color("#ff7a30"), 0.80, 0.80, "forge", 0.34],
	"prop_stove": [84.0, Color("#ff9448"), 0.50, 0.50, "forge", 0.18],
	"prop_ash_cairn": [56.0, Color("#ff7a38"), 0.50, 0.50, "ember", 0.30],
	"prop_ribcage": [72.0, WARM, 0.46, 0.50, "ember", 0.40],
	"prop_frozen_chimney": [50.0, ICE, 0.26, 0.40, "chimney", 0.90],
	"prop_lamp": [100.0, WARM, 0.70, 0.65, "lamp", 0.72],
	"prop_orrery": [84.0, Color("#7fe0d8"), 0.42, 0.50, "orrery", 0.58],
	"prop_pylon": [84.0, TESLA, 0.68, 0.60, "tesla", 0.80],
	"prop_rod": [80.0, VOLT, 0.52, 0.60, "volt", 0.86],
	"prop_volt_bulb": [66.0, VOLT, 0.50, 0.60, "bulb", 0.55],
	"prop_dynamo": [106.0, VOLT, 0.58, 0.65, "volt", 0.50],
	"prop_dead_signal": [62.0, Color("#8fe0c0"), 0.46, 0.65, "signal", 0.86],
	"prop_cave_shroom": [78.0, Color("#58e6ac"), 0.56, 0.75, "shroom", 0.62],
	"prop_cave_crystal": [80.0, Color("#6cc8ff"), 0.54, 0.55, "crystal", 0.60],
	"prop_ice_spire": [104.0, Color("#3ca4ff"), 0.80, 0.70, "ice", 0.60],
	"prop_fridge": [62.0, Color("#8fdcff"), 0.24, 0.60, "ice", 0.45],
	"prop_fridge_sunk": [54.0, Color("#8fdcff"), 0.20, 0.55, "ice", 0.40],
	"prop_fridge_heap": [90.0, Color("#8fdcff"), 0.30, 0.65, "ice", 0.45],
	"prop_fridge_container": [128.0, Color("#8fdcff"), 0.42, 0.75, "ice", 0.40],
	"prop_giant_bolt": [46.0, Color("#ff7a30"), 0.34, 0.45, "ember", 0.10],
	"prop_giant_nut": [58.0, Color("#ff7a30"), 0.46, 0.50, "ember", 0.50],
	"prop_giant_gear": [66.0, Color("#ff7a30"), 0.40, 0.50, "ember", 0.12],
	"prop_crucible": [108.0, Color("#ff7a30"), 0.76, 0.75, "forge", 0.55],
	"prop_crystal": [40.0, Color("#8c7cff"), 0.34, 0.45, "crystal", 0.50],
	"prop_arch": [66.0, Color("#b48cff"), 0.28, 0.45, "arch", 0.80],
}


static func make(at: Vector2, radius: float, color: Color, energy: float, haze: float, style: String, phase: float = 0.0) -> Source:
	var s := Source.new()
	s.at = at
	s.tip = at
	s.radius = radius
	s.color = color
	s.energy = energy
	s.haze = haze
	s.style = style
	s.phase = phase
	return s


## Luz de un prop, o null si no alumbra. `foot` es su base y `height` el alto del dibujo.
static func of_prop(prop_id: String, foot: Vector2, height: float, phase: float) -> Source:
	if not PROPS.has(prop_id):
		return null
	var d: Array = PROPS[prop_id]
	var up: float = height * float(d[5])
	var s: Source = make(foot + Vector2(0.0, -minf(up, 12.0)), d[0], d[1], d[2], d[3], d[4], phase)
	s.tip = foot + Vector2(0.0, 0.08 * height - up)
	return s


## Portales, puntos de control, cofres por abrir... En una caverna se marca todo lo que se puede usar.
static func of_interactable(n: Node2D, dark: bool) -> Source:
	var at: Vector2 = n.global_position + Vector2(0.0, -10.0)
	var phase: float = fposmod(at.x * 0.13 + at.y * 0.07, TAU)
	if n is CaveMouth:
		return make(at, 96.0, Color("#ffe2b0") if dark else Color("#a8b4d8"), 0.70 if dark else 0.22, 0.4, "lamp", phase)
	var thing: WorldInteractable = n as WorldInteractable
	if thing == null or thing.opened:
		return null
	match thing.kind:
		WorldInteractable.Kind.PORTAL:
			return make(at + Vector2(0.0, -4.0), 100.0, Color("#7c54ff"), 0.66, 0.7, "portal", phase)
		WorldInteractable.Kind.WAYPOINT:
			return make(at, 72.0, Color("#5ce8e0"), 0.42, 0.55, "portal", phase)
		WorldInteractable.Kind.FOUNTAIN:
			return make(at, 74.0, Color("#ffd890"), 0.44, 0.55, "lamp", phase)
		WorldInteractable.Kind.CODEX, WorldInteractable.Kind.ROOM:
			return make(at, 70.0, Color("#7cc4ff"), 0.42, 0.55, "portal", phase)
		WorldInteractable.Kind.DISPENSER:
			return make(at, 52.0, Color("#7ce8c4"), 0.34, 0.40, "signal", phase)
		WorldInteractable.Kind.CHEST:
			return make(at, 60.0 if dark else 40.0, Color("#ffd98c"), 0.60 if dark else 0.26, 0.25, "lamp", phase)
	return make(at, 58.0, Color("#ffe8c8"), 0.55, 0.0, "lamp", phase) if dark else null


## Pulso 0,5..1,2 según el tipo de fuente.
static func flicker(style: String, phase: float, time: float) -> float:
	match style:
		"fire", "torch", "frostfire", "candle":
			return FlameArt.power(phase, time)
		"forge", "ember":
			return 0.92 + 0.10 * sin(time * 2.1 + phase) + 0.05 * sin(time * 7.3 + phase * 2.0)
		"tesla":
			return 0.94 + 0.08 * sin(time * 4.2 + phase)
		"volt", "bulb":
			return 1.18 if fposmod(time * 1.7 + phase, 2.9) < 0.12 else 0.90 + 0.08 * sin(time * 3.6 + phase)
		"signal":
			return 0.62 if fposmod(time * 1.1 + phase, 1.7) < 0.10 else 0.98
		"lamp":
			return 0.98 + 0.03 * sin(time * 2.2 + phase)
	return 0.94 + 0.09 * sin(time * 1.6 + phase)


## Entidades de habilidad que alumbran mientras duran: [radio, color]. Las que no están no dan luz.
const SKILLS: Dictionary = {
	"TeslaFence": [72.0, TESLA], "TeslaCharge": [44.0, TESLA], "HornetDrone": [40.0, TESLA],
	"PercussiveMine": [30.0, FIRE], "WarTotem": [70.0, FIRE], "SeismicFissure": [80.0, FIRE],
	"Singularity": [104.0, Color("#9c8cff")], "HolyGuard": [62.0, Color("#ffe08c")],
	"PenanceChains": [58.0, Color("#ffe08c")], "UmbralTentacle": [52.0, Color("#a45cf0")],
	"VoidAvatar": [66.0, Color("#c05cf0")], "ReapedSoul": [38.0, Color("#b480ff")],
	"SwapBomb": [32.0, FIRE], "SwapMark": [34.0, Color("#b46bff")], "UndyingRage": [60.0, Color("#ff5038")],
}


static func light_skill(node: Node2D) -> void:
	var id: String = str((node.get_script() as Script).get_global_name())
	if id == "GroundZone" or id == "DelayedStrike":
		var tone: Color = node.get("color") as Color
		if id == "GroundZone":
			tone = {"blizzard": ICE, "crater": FIRE}.get(str(node.get("kind")), Color("#ffe08c"))
		LightField.glow(node, clampf(float(node.get("radius")) * 1.35, 40.0, 170.0), tone)
	elif SKILLS.has(id):
		LightField.glow(node, float(SKILLS[id][0]), SKILLS[id][1] as Color, Vector2(0.0, -6.0))


## Un proyectil mágico lleva su luz; las balas, un punto de brasa; flechas y cuchillas, nada.
static func light_shot(shot: Node2D, sprite_id: String, damage_type: int) -> void:
	if damage_type != GameEnums.DamageType.PHYSICAL:
		LightField.glow(shot, 54.0, GameEnums.damage_type_color(damage_type))
	elif ProjectileTuning.is_bullet(sprite_id):
		LightField.glow(shot, 30.0, FIRE)
