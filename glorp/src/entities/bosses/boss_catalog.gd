class_name BossCatalog
extends RefCounted
## Ficha de cada jefe: vida, ritmo, colores y patrones. hp = [base, por nivel].
## patterns: [id de animación y ataque, aviso en s, recarga en s]. En fase 1 se usan los `phase1`
## primeros; en fase 2, todos. opener es el que estrena la fase 2.

const DATA: Dictionary = {
	"boss_matriarch": {
		"name": "Matriarca Fúngica", "subtitle": "Reina del Páramo de Esporas",
		"hp": [920.0, 110.0], "speed": 38.0, "xp": 220, "style": "spore",
		"aura": Color("#7CFF9E"), "aura2": Color("#FF7AE0"), "toast": "¡%s libera su Frenesí de Esporas!",
		"patterns": [["spiral", 0.36, 2.4], ["pustules", 0.36, 2.85], ["lunge", 0.42, 2.85]], "phase1": 2, "opener": 2, "minions": ["spore_crawler"],
	},
	"boss_colossus": {
		"name": "Coloso de Escoria", "subtitle": "Guardián de la Forja Cenicienta",
		"hp": [1280.0, 145.0], "speed": 30.0, "xp": 290, "style": "magma",
		"aura": Color("#FF7A2E"), "aura2": Color("#FF3D1F"), "toast": "¡%s fractura la Forja en Erupción!",
		"patterns": [["magma_fan", 0.40, 2.5], ["leap", 0.42, 3.0], ["cross", 0.45, 2.9]], "phase1": 2, "opener": 2, "minions": ["coil_drone"],
	},
	"boss_seraph": {
		"name": "Serafín Criogénico", "subtitle": "Heraldo del Páramo Cristalino",
		"hp": [1600.0, 175.0], "speed": 42.0, "xp": 360, "style": "ice",
		"aura": Color("#63D8FF"), "aura2": Color("#D79CFF"), "toast": "¡%s despierta las Prisiones Astrales!",
		"patterns": [["prism", 0.36, 2.4], ["star", 0.40, 2.7], ["blink", 0.38, 2.85]], "phase1": 2, "opener": 2, "minions": [],
	},
	"boss_eel": {
		"name": "Anguila Madre", "subtitle": "Jefa de la Ciénaga Voltaica",
		"hp": [1780.0, 190.0], "speed": 40.0, "xp": 390, "style": "volt",
		"aura": Color("#5CF2E0"), "aura2": Color("#FFE95A"), "toast": "¡%s desborda la Marea Voltaica!",
		"patterns": [["dive", 0.50, 3.2], ["tail", 0.38, 2.3], ["flood", 0.40, 2.8], ["chain", 0.40, 2.6]], "phase1": 3, "opener": 2, "minions": ["volt_leech"],
	},
	"boss_bonewright": {
		"name": "Relojero de Hueso", "subtitle": "Jefe del Osario Mecánico",
		"hp": [1960.0, 205.0], "speed": 32.0, "xp": 425, "style": "bone",
		"aura": Color("#FFCF5A"), "aura2": Color("#FF6A3C"), "toast": "¡%s da la Última Campanada!",
		"patterns": [["hands", 0.48, 3.6], ["gears", 0.48, 2.4], ["raise", 0.48, 2.9], ["toll", 0.48, 2.9]], "phase1": 3, "opener": 3, "minions": ["bone_sentinel"],
	},
	"boss_archon": {
		"name": "Arconte Crono-Viscoso", "subtitle": "Señor de la Bobina Oscura",
		"hp": [2150.0, 225.0], "speed": 34.0, "xp": 480, "style": "void",
		"aura": Color("#5CE1D6"), "aura2": Color("#C24BFF"), "toast": "¡%s desata el Pulso Crono-Abisal!",
		"patterns": [["void_fan", 0.38, 2.4], ["rings", 0.36, 2.85], ["pulse", 0.50, 2.85]], "phase1": 2, "opener": 2, "minions": ["coil_drone"],
	},
}


static func get_data(boss_type: String) -> Dictionary:
	return DATA.get(boss_type, DATA["boss_archon"]) as Dictionary


static func make_brain(boss_type: String) -> BossBrain:
	match boss_type:
		"boss_matriarch":
			return MatriarchBrain.new()
		"boss_colossus":
			return ColossusBrain.new()
		"boss_seraph":
			return SeraphBrain.new()
		"boss_eel":
			return EelBrain.new()
		"boss_bonewright":
			return BonewrightBrain.new()
	return ArchonBrain.new()
