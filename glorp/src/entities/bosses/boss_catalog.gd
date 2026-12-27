class_name BossCatalog
extends RefCounted
## Ficha de cada jefe: vida, ritmo, colores y patrones. hp = [base, por nivel].
## patterns: [id de animación y ataque, aviso en s, recarga en s]. En fase 1 se usan los `phase1`
## primeros; en fase 2, todos. power corrige el daño según lo que se resiste: lo físico topa con la
## armadura y lo mágico casi nunca. opener es el que estrena la fase 2.

const DATA: Dictionary = {
	"boss_matriarch": {
		"name": "Matriarca Fúngica", "subtitle": "Reina del Páramo de Esporas",
		"hp": [920.0, 110.0], "speed": 44.0, "xp": 220, "power": 1.0, "style": "spore",
		"aura": Color("#7CFF9E"), "aura2": Color("#FF7AE0"), "toast": "¡%s libera su Frenesí de Esporas!",
		"patterns": [["spiral", 0.36, 1.9], ["pustules", 0.36, 2.1], ["lunge", 0.46, 2.1]], "phase1": 3, "opener": 2, "minions": ["spore_crawler"],
	},
	"boss_colossus": {
		"name": "Coloso de Escoria", "subtitle": "Guardián de la Forja Cenicienta",
		"hp": [1280.0, 145.0], "speed": 36.0, "xp": 290, "power": 1.3, "style": "magma",
		"aura": Color("#FF7A2E"), "aura2": Color("#FF3D1F"), "toast": "¡%s fractura la Forja en Erupción!",
		"patterns": [["magma_fan", 0.40, 1.8], ["leap", 0.42, 2.2], ["cross", 0.45, 2.0]], "phase1": 3, "opener": 2, "minions": ["coil_drone"],
	},
	"boss_seraph": {
		"name": "Serafín Criogénico", "subtitle": "Heraldo del Páramo Cristalino",
		"hp": [1600.0, 175.0], "speed": 48.0, "xp": 360, "power": 0.9, "style": "ice",
		"aura": Color("#63D8FF"), "aura2": Color("#D79CFF"), "toast": "¡%s despierta las Prisiones Astrales!",
		"patterns": [["prism", 0.36, 1.9], ["star", 0.40, 2.1], ["blink", 0.38, 2.3]], "phase1": 3, "opener": 2, "minions": [],
	},
	"boss_eel": {
		"name": "Anguila Madre", "subtitle": "Jefa de la Ciénaga Voltaica",
		"hp": [1780.0, 190.0], "speed": 44.0, "xp": 390, "power": 1.25, "style": "volt",
		"aura": Color("#5CF2E0"), "aura2": Color("#FFE95A"), "toast": "¡%s desborda la Marea Voltaica!",
		"patterns": [["dive", 0.50, 2.6], ["tail", 0.38, 1.7], ["flood", 0.40, 2.0], ["chain", 0.40, 1.9]], "phase1": 3, "opener": 2, "minions": ["volt_leech"],
	},
	"boss_bonewright": {
		"name": "Relojero de Hueso", "subtitle": "Jefe del Osario Mecánico",
		"hp": [1960.0, 205.0], "speed": 36.0, "xp": 425, "power": 1.25, "style": "bone",
		"aura": Color("#FFCF5A"), "aura2": Color("#FF6A3C"), "toast": "¡%s da la Última Campanada!",
		"patterns": [["hands", 0.48, 3.0], ["gears", 0.48, 1.4], ["raise", 0.48, 1.6], ["toll", 0.48, 1.9]], "phase1": 3, "opener": 3, "minions": ["bone_sentinel"],
	},
	"boss_archon": {
		"name": "Arconte Crono-Viscoso", "subtitle": "Señor de la Bobina Oscura",
		"hp": [2150.0, 225.0], "speed": 42.0, "xp": 480, "power": 0.85, "style": "void",
		"aura": Color("#5CE1D6"), "aura2": Color("#C24BFF"), "toast": "¡%s desata el Pulso Crono-Abisal!",
		"patterns": [["void_fan", 0.38, 1.9], ["rings", 0.36, 2.1], ["pulse", 0.50, 2.3]], "phase1": 3, "opener": 2, "minions": ["coil_drone"],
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
