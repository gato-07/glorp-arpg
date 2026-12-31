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
	## Del decorado: el mismo objeto toda la zona.
	var fixed: bool = false
	## Reparto de LightField: si le toca sitio y lo encendida que está.
	var want: bool = true
	var gain: float = 1.0


const FIRE: Color = Color("#ff8628")
const WARM: Color = Color("#ffb050")
const VOLT: Color = Color("#bfe848")
const TESLA: Color = Color("#48cfff")
const ICE: Color = Color("#50b4ff")
const VIOLET: Color = Color("#a45cf0")
const HOLY: Color = Color("#ffdc78")
const ASTRAL: Color = Color("#6cc0ff")
const JADE: Color = Color("#48e59b")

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
	"prop_glass_lamp": [94.0, Color("#5ce8dc"), 0.60, 0.55, "crystal", 0.76],
	"prop_fulgurite": [64.0, Color("#4fd8c8"), 0.44, 0.45, "crystal", 0.55],
	"prop_wax_candles": [92.0, WARM, 0.66, 0.65, "candle", 0.70],
	"prop_amber_block": [62.0, Color("#ff9a28"), 0.44, 0.55, "crystal", 0.50],
	"prop_paper_lantern": [100.0, Color("#ffc878"), 0.64, 0.60, "lamp", 0.60],
	"prop_ink_well": [46.0, Color("#6a80ff"), 0.26, 0.40, "crystal", 0.55],
	"prop_casino_lamp": [104.0, Color("#ffb070"), 0.72, 0.65, "lamp", 0.72],
	"prop_casino_sign": [92.0, Color("#ff7ac0"), 0.50, 0.60, "signal", 0.45],
	"prop_casino_cage": [54.0, WARM, 0.36, 0.40, "lamp", 0.72],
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
	s.fixed = true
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
		WorldInteractable.Kind.SLOT:
			return make(at + Vector2(0.0, -10.0), 54.0, Color("#ffcf7a"), 0.36, 0.40, "signal", phase)
		WorldInteractable.Kind.BLACKJACK, WorldInteractable.Kind.ROULETTE:
			return make(at + Vector2(0.0, -10.0), 84.0, Color("#ffdca0"), 0.46, 0.45, "lamp", phase)
		WorldInteractable.Kind.STASH:
			return make(at, 48.0, Color("#6fe8a8"), 0.22, 0.35, "lamp", phase)
		WorldInteractable.Kind.CHEST:
			return make(at, 60.0 if dark else 40.0, Color("#ffd98c"), 0.60 if dark else 0.26, 0.25, "lamp", phase)
	return make(at, 58.0, Color("#ffe8c8"), 0.55, 0.0, "lamp", phase) if dark else null


## Pulsos de lo que se mueve: el fuego tiembla, el rayo chispea, el vacío respira, lo sagrado late
## apenas y lo helado es fijo.
const BEATS: Array[String] = ["blaze", "zap", "breath", "halo", "still"]


static func beat(which: int, phase: float, time: float) -> float:
	match which:
		0:
			return FlameArt.power(phase, time * 1.7)
		1:
			return 1.30 if fposmod(sin(floorf(time * 24.0) * 12.9898 + phase) * 43.7585, 1.0) > 0.76 else 0.90
		2:
			return 0.92 + 0.24 * sin(time * 7.0 + phase)
		3:
			return 1.0 + 0.09 * sin(time * 5.0 + phase)
	return 1.0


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


## Entidades de habilidad que alumbran mientras duran: [radio, color, pulso, fuerza]. SmokeCloud no
## está a propósito: es hollín.
const SKILLS: Dictionary = {
	"TeslaFence": [46.0, TESLA, "zap", 0.70], "TeslaCharge": [52.0, TESLA, "zap", 0.70], "HornetDrone": [46.0, TESLA, "zap", 0.50],
	"FieldBattery": [72.0, TESLA, "zap", 0.55], "MagnetHook": [46.0, TESLA, "zap", 0.60], "ScrapExpress": [92.0, FIRE, "blaze", 0.85],
	"PercussiveMine": [32.0, FIRE, "", 0.55], "WarTotem": [74.0, FIRE, "blaze", 0.70], "SeismicFissure": [46.0, FIRE, "blaze", 0.80],
	"MountainBoulder": [58.0, FIRE, "blaze", 0.50], "UndyingRage": [66.0, Color("#ff5038"), "blaze", 0.70],
	"Singularity": [110.0, Color("#9c8cff"), "breath", 0.80], "UmbralTentacle": [56.0, VIOLET, "breath", 0.65],
	"AbyssMaw": [84.0, VIOLET, "breath", 0.70], "DebtMark": [44.0, Color("#ff63a5"), "breath", 0.55],
	"VoidAvatar": [74.0, Color("#c05cf0"), "breath", 0.75], "ReapedSoul": [44.0, Color("#b480ff"), "breath", 0.65],
	"HolyGuard": [68.0, HOLY, "halo", 0.62], "PenanceChains": [60.0, HOLY, "halo", 0.62], "DawnBell": [92.0, HOLY, "halo", 0.75],
	"DawnChoir": [70.0, HOLY, "halo", 0.55], "PrismRay": [54.0, Color("#bfe6ff"), "halo", 0.95], "MirrorEcho": [52.0, ICE, "still", 0.60],
	"SpellTwin": [44.0, ASTRAL, "halo", 0.50], "SwapBomb": [38.0, FIRE, "blaze", 0.65], "SwapMark": [36.0, VIOLET, "breath", 0.62],
	"EndlessStep": [42.0, JADE, "halo", 0.45], "ShadowEcho": [30.0, VIOLET, "breath", 0.55], "ThousandShadows": [60.0, VIOLET, "breath", 0.55],
	"SingleCut": [52.0, JADE, "halo", 0.60], "ThrownBomb": [44.0, FIRE, "blaze", 0.70],
}


static func light_skill(node: Node2D) -> void:
	var id: String = str((node.get_script() as Script).get_global_name())
	if id == "GroundZone" or id == "DelayedStrike":
		var tone: Color = node.get("color") as Color
		var kind: String = str(node.get("kind"))
		if id == "GroundZone":
			tone = {"blizzard": ICE, "crater": FIRE}.get(kind, Color("#ffe08c"))
		var style: String = {"blizzard": "still", "crater": "blaze", "meteor": "blaze"}.get(kind, "halo")
		LightField.glow(node, clampf(float(node.get("radius")) * 1.35, 40.0, 170.0), tone, Vector2.ZERO, style, 0.70)
	elif SKILLS.has(id):
		var d: Array = SKILLS[id]
		LightField.glow(node, d[0], d[1], Vector2(0.0, -6.0), d[2], d[3])


## Lumbre propia de cada enemigo: [color, pulso]. Los de carne y hueso no brillan.
const FOES: Dictionary = {
	"coil_drone": [TESLA, "zap"], "void_acolyte": [VIOLET, "breath"], "volt_leech": [Color("#ffe95a"), "zap"],
	"glass_scarab": [Color("#5be2d4"), "zap"], "amber_wasp": [Color("#ffb52e"), "breath"], "ink_tome": [Color("#7fa8ff"), "breath"],
}


## `tone`: el de su aspecto de caverna; transparente = el normal. Un campeón brilla más que los suyos.
static func light_foe(foe: Node2D, enemy_type: String, tone: Color, champion: bool, guardian: bool) -> void:
	var d: Array = FOES.get(enemy_type, [Color("#5ca8ff"), "halo"])
	if tone.a <= 0.0 and not FOES.has(enemy_type) and not champion:
		return
	var color: Color = Color("#ffd98a") if guardian and tone.a <= 0.0 else tone if tone.a > 0.0 else d[0]
	LightField.glow(foe, 64.0 if guardian else (46.0 if champion else 36.0), color, Vector2(0.0, -10.0), d[1], 0.62 if guardian else (0.50 if champion else 0.40))


# --- Proyectiles --------------------------------------------------------------------------

## dibujo -> [radio, color (transparente = el del tipo de daño), pulso, fuerza, estela]. Lo que es de
## metal o hueso apenas brilla, salvo que lleve magia o un light_tone.
const SHOTS: Dictionary = {
	"proj_magma": [92.0, FIRE, "blaze", 1.0, 104.0], "proj_ember": [80.0, FIRE, "blaze", 0.95, 90.0], "proj_slag": [80.0, FIRE, "blaze", 0.95, 90.0],
	"proj_tech": [80.0, TESLA, "zap", 0.92, 100.0], "proj_ice": [84.0, ICE, "still", 0.95, 112.0], "proj_frost": [80.0, ICE, "still", 0.95, 100.0],
	"proj_void": [88.0, Color.TRANSPARENT, "breath", 1.0, 92.0], "proj_arcane": [92.0, Color("#6fb4ff"), "halo", 1.05, 112.0],
	"proj_holy": [90.0, HOLY, "halo", 0.95, 100.0], "proj_spore": [64.0, Color("#7ce85a"), "breath", 0.75, 60.0],
	"proj_bullet": [36.0, FIRE, "still", 0.55, 90.0], "proj_slug": [42.0, FIRE, "still", 0.60, 110.0], "proj_pellet": [28.0, FIRE, "still", 0.50, 60.0],
	"proj_cannonball": [96.0, FIRE, "blaze", 0.95, 96.0], "proj_gear": [62.0, Color("#ffcf5a"), "halo", 0.62, 70.0],
	"proj_glass": [58.0, Color("#6ff0e0"), "still", 0.62, 80.0], "proj_sting": [52.0, Color("#ffb83a"), "still", 0.55, 70.0], "proj_page": [48.0, Color("#ffe6b0"), "halo", 0.50, 40.0],
}
const COLD_STEEL: Array = [30.0, Color("#dfe6f2"), "still", 0.24, 40.0]
## Metal con magia o con color propio.
const KEEN: Array = [62.0, Color.TRANSPARENT, "halo", 0.75, 80.0]
const BOSS_GROW: float = 1.12


static func _foe_shot(id: String) -> Array:
	var parts: PackedStringArray = id.split("@")
	if parts[0] in ["proj_ember", "proj_slag", "proj_frost"]:
		return (SHOTS[parts[0]] as Array).duplicate()
	return [78.0, FoeLooks.pack(parts[1]).style["tone"], "halo", 0.88, 90.0]


## [radio, color, pulso, fuerza, estela] de un proyectil. `tone` transparente = el que le toca.
static func shot_look(sprite_id: String, damage_type: int, tone: Color = Color.TRANSPARENT) -> Array:
	if sprite_id.contains("@"): # disparo de un enemigo con aspecto propio
		return _foe_shot(sprite_id)
	var d: Array = SHOTS.get(sprite_id, COLD_STEEL)
	if not SHOTS.has(sprite_id) and (tone.a > 0.0 or damage_type != GameEnums.DamageType.PHYSICAL):
		d = KEEN
	d = d.duplicate()
	if tone.a > 0.0:
		d[1] = Color(tone, 1.0)
	elif (d[1] as Color).a <= 0.0:
		d[1] = GameEnums.damage_type_color(damage_type)
	return d


## Lleva su luz mientras vuela y da un destello al salir (el de las balas es de FirearmFx).
static func light_shot(shot: Node2D, sprite_id: String, damage_type: int) -> void:
	var tone: Variant = shot.get("light_tone")
	var d: Array = shot_look(sprite_id, damage_type, tone if tone is Color else Color.TRANSPARENT)
	var big: float = _boss_shot(shot)
	LightField.glow(shot, float(d[0]) * big, d[1], Vector2.ZERO, d[2], d[3], d[4])
	if float(d[3]) >= 0.6 and not ProjectileTuning.is_bullet(sprite_id):
		LightField.flash(shot, shot.global_position, float(d[0]) * 1.1 * big, Color(d[1] as Color, 0.75), 0.14)


## Fin del vuelo. `hit`: contra algo (muro, cuerpo); si no, se apagó por el camino.
static func light_impact(shot: Node2D, sprite_id: String, damage_type: int, hit: bool, dir: Vector2) -> void:
	if ProjectileTuning.is_bullet(sprite_id):
		return # lo hace FirearmFx
	var tone: Variant = shot.get("light_tone")
	var d: Array = shot_look(sprite_id, damage_type, tone if tone is Color else Color.TRANSPARENT)
	var color: Color = d[1]
	if float(d[3]) >= 0.6:
		LightField.flash(shot, shot.global_position, float(d[0]) * (1.5 if hit else 0.95) * _boss_shot(shot), color, 0.30 if hit else 0.18)
	if not hit or FxParticles.crowded() or shot.self_modulate.a <= 0.0: # las habilidades (ArcaneSkin) ponen su propio remate
		return
	var ramp: Array = [Color.WHITE, color.lightened(0.45), color, color.darkened(0.45)]
	match str(d[2]):
		"blaze":
			FxParticles.burst("ember", shot.global_position, 2, ramp, 60.0, -dir)
			FxParticles.burst("spark", shot.global_position, 2, ramp, 100.0, -dir)
		"zap":
			FxParticles.burst("spark", shot.global_position, 3, ramp, 105.0, -dir)
		"still":
			FxParticles.burst("shard" if float(d[3]) >= 0.6 else "spark", shot.global_position, 3, ramp, 70.0, -dir)
		_:
			FxParticles.burst("mote", shot.global_position, 3, ramp, 65.0)


# Los de jefe salen de su cuerpo: así se reconocen también en los equipos invitados.
static func _boss_shot(shot: Node2D) -> float:
	if not shot.is_inside_tree() or shot.get("_from_player") != false:
		return 1.0
	if shot.has_meta("boss_light"):
		return BOSS_GROW
	for b: Node in shot.get_tree().get_nodes_in_group("boss"):
		if (b as Node2D).global_position.distance_squared_to(shot.global_position) < 2500.0:
			shot.set_meta("boss_light", true)
			return BOSS_GROW
	return 1.0
