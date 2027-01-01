class_name StepBook
extends RefCounted
## Qué suena al andar: el héroe según el suelo de la zona (`step_*`) y cada criatura con lo suyo
## (`walk_*`). Las que se mueven igual y son del mismo material comparten sonido. Los .ogg los genera
## tools/sfx/set_steps.py; quien los hace sonar es Footsteps.

## Zona -> suelo. Las cavernas usan el de la suya.
const GROUND: Dictionary = {
	"hub": "step_stone", "overworld": "step_moss", "ashen_foundry": "step_ash", "ashfrost_pass": "step_snow",
	"crystal_glacier": "step_ice", "volt_marsh": "step_mud", "drowned_rails": "step_wet", "bone_clockwork": "step_bone",
	"dungeon_boss": "step_nave", "glass_dunes": "step_sand", "amber_hive": "step_wax", "endless_archive": "step_paper",
}
## Dibujo del enemigo (FoeLooks) -> sonido. Sin fila propia, el de su especie.
const FOES: Dictionary = {
	"spore_crawler": "walk_spore", "spore_crawler_ember": "walk_cinder", "spore_crawler_fridge": "walk_fridge",
	"spore_crawler_ice": "walk_rime", "spore_crawler_marsh": "walk_toad", "spore_crawler_crypt": "walk_gargoyle",
	"spore_crawler_dune": "walk_amphora", "spore_crawler_hive": "walk_grub",
	"void_acolyte": "walk_cloak", "void_acolyte_ice": "walk_cloak", "void_acolyte_ember": "walk_stoker",
	"void_acolyte_fridge": "walk_buried", "void_acolyte_marsh": "walk_reeds", "void_acolyte_rails": "walk_drowned",
	"void_acolyte_bone": "walk_deacon", "void_acolyte_hive": "walk_candle", "void_acolyte_archive": "walk_scribe",
	"coil_drone": "walk_coil", "coil_drone_ember": "walk_boiler", "coil_drone_fridge": "walk_compressor",
	"coil_drone_ice": "walk_prism", "coil_drone_marsh": "walk_bulb", "coil_drone_rails": "walk_signal",
	"coil_drone_bone": "walk_skull", "coil_drone_crypt": "walk_censer", "coil_drone_dune": "walk_obelisk",
	"coil_drone_archive": "walk_lantern",
	"volt_leech": "walk_leech", "volt_leech_rails": "walk_leech", "volt_leech_bone": "walk_spring", "volt_leech_archive": "walk_worm",
	"bone_sentinel": "walk_sentinel", "bone_sentinel_rails": "walk_gatekeeper", "bone_sentinel_crypt": "walk_stained",
	"bone_sentinel_dune": "walk_sandstone", "bone_sentinel_hive": "walk_waxguard",
	"glass_scarab": "walk_scarab", "amber_wasp": "walk_wasp", "ink_tome": "walk_tome",
}
const BOSSES: Dictionary = {
	"boss_matriarch": "walk_matriarch", "boss_colossus": "walk_colossus", "boss_seraph": "walk_seraph",
	"boss_eel": "walk_eel", "boss_bonewright": "walk_bonewright", "boss_archon": "walk_archon",
	"boss_scorpion": "walk_scorpion", "boss_queen": "walk_queen", "boss_librarian": "walk_librarian",
}


static func ground_of(zone_id: String) -> String:
	return str(GROUND.get(ZoneRegistry.parent_of(zone_id) if ZoneRegistry.is_cave(zone_id) else zone_id, "step_stone"))


## look: el dibujo de FoeLooks, con o sin "_chief".
static func of_foe(look: String) -> String:
	return str(FOES.get(look.trim_suffix(FoeLooks.CHIEF), FOES.get(FoeLooks.base_of(look), "")))


static func of_boss(boss_type: String) -> String:
	return str(BOSSES.get(boss_type, ""))


static func all_ids() -> Array[String]:
	var out: Array[String] = []
	for table: Dictionary in [GROUND, FOES, BOSSES]:
		for id: String in table.values():
			if not out.has(id):
				out.append(id)
	return out
