extends RefCounted
# Sintetizador de efectos. Cada instancia tiene su propio RNG: usar una por hilo.

const MIX_RATE: int = 22050
const IDS: Array[String] = [
	"swing",
	"thrust",
	"shoot",
	"shotgun",
	"beam",
	"boomerang",
	"slam",
	"cleric_heal",
	"mage_cast",
	"warlock_curse",
	"tesla_zap",
	"turret_deploy",
	"ninja_clone",
	"shuriken",
	"orc_whirlwind",
	"orc_warcry",
	"dash",
	"hit",
	"crit",
	"player_hurt",
	"boss_roar",
	"loot_drop",
	"loot_rare",
	"loot_pickup",
	"equip",
	"potion",
	"level_up",
	"skill_unlock",
	"portal",
	"ui_click",
	"enemy_die",
	"boss_die",
	"die_spore_crawler",
	"die_void_acolyte",
	"die_coil_drone",
	"die_champion",
	"shop_buy",
	"shop_deny",
	"trainer_train",
	"holy_smite",
	"frost",
	"fire_blast",
	"void_summon",
	"mine_beep",
	"explosion",
	"smoke_bomb",
	"blade_flurry",
	"totem",
	"heavy_slam",
	"voice_merchant",
	"voice_merchant2",
	"voice_trainer",
	"voice_trainer2",
	"voice_cook",
	"voice_cook2",
	"voice_juan",
	"voice_juan2",
	"cook_sizzle",
	"meal_bite",
	"dialog_pop",
	"coat_open",
	"emerald_chime",
	"zone_warp",
	"codex_open",
	"codex_page",
	"die_volt_leech",
	"die_bone_sentinel",
	"die_glass_scarab",
	"die_amber_wasp",
	"die_ink_tome",
	"boss_burrow",
	"boss_glass",
	"boss_buzz",
	"boss_honey",
	"boss_shelf",
	"boss_pages",
	"boss_ink",
	"boss_dive",
	"boss_tick",
	"boss_gear",
	"mastery",
	"gunshot",
	"cannon",
	"bell_toll",
	"choir",
	"prism_hum",
	"maw_bite",
	"train_horn",
	"single_cut",
	"slot_lever",
	"slot_spin",
	"slot_stop",
	"slot_win",
	"slot_jackpot",
	"slot_lose",
	"curse_seam",
	"curse_tithe",
	# Portada: los pide ella al abrirse (SoundManager.warm), sin retrasar los de combate
	"ui_start",
	"ui_hover",
	"ui_press",
	"ui_back",
	"ui_open",
	"ui_play",
	"ui_goo",
	"ui_gate",
	# Ruleta: los pide su panel al abrirse
	"roulette_chip",
	"roulette_roll",
	"roulette_hop",
	"roulette_drop",
	"roulette_win",
	"roulette_lose",
	# Blackjack: los pide su panel al abrirse
	"bj_card",
	"bj_flip",
	"bj_chip",
	"bj_win",
	"bj_lose",
]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build(sfx_id: String) -> AudioStreamWAV:
	_rng.seed = 90421 + sfx_id.hash()
	return _finish_wav(_samples_for(sfx_id))


func _samples_for(sfx_id: String) -> PackedFloat32Array:
	match sfx_id:
		"swing":
			return _layer([
				[_boom(0.15, 165.0, 52.0, 0.68), 0.0, 0.72],
				[_make_sweep(0.14, 390.0, 115.0, 0.48, 0.32, "noise_mix"), 0.0, 0.78],
				[_noise(0.13, 0.55, 3400.0, 420.0, 1.9), 0.01, 0.62],
			])
		"thrust":
			return _layer([
				[_boom(0.12, 195.0, 66.0, 0.62), 0.0, 0.68],
				[_make_sweep(0.11, 640.0, 175.0, 0.52, 0.22, "triangle"), 0.0, 0.78],
				[_noise(0.08, 0.48, 4600.0, 760.0, 2.1), 0.0, 0.55],
			])
		"shoot":
			return _make_sweep(0.11, 560.0, 180.0, 0.32, 0.14, "square")
		"shotgun":
			return _make_noise_burst(0.16, 0.45, 220.0, 68.0)
		"beam":
			return _make_sweep(0.20, 920.0, 520.0, 0.26, 0.08, "saw")
		"boomerang":
			return _make_whoosh(0.22, 240.0, 480.0, 0.28)
		"slam":
			return _layer([
				[_boom(0.34, 128.0, 28.0, 0.95), 0.0, 0.95],
				[_noise(0.24, 0.72, 2400.0, 160.0, 1.7), 0.0, 0.78],
				[_noise(0.18, 0.36, 1200.0, 260.0, 1.4), 0.06, 0.45],
			])
		"cleric_heal":
			return _make_chord(0.30, [523.25, 659.25, 783.99], 0.22, "sine")
		"mage_cast":
			return _make_sweep(0.20, 480.0, 980.0, 0.26, 0.08, "triangle")
		"warlock_curse":
			return _make_sweep(0.26, 260.0, 110.0, 0.30, 0.22, "saw")
		"curse_seam":
			return _layer([
				[_noise(0.20, 0.42, 3200.0, 700.0, 1.6), 0.0, 0.8],
				[_make_sweep(0.26, 420.0, 130.0, 0.28, 0.24, "saw"), 0.05, 0.9],
			])
		"curse_tithe":
			return _layer([
				[_boom(0.16, 120.0, 58.0, 0.7), 0.0, 0.8],
				[_boom(0.20, 104.0, 46.0, 0.7), 0.17, 0.8],
				[_ghost(0.42, 210.0, 140.0, 0.35), 0.04, 0.7],
			])
		"tesla_zap":
			return _make_zap(0.15, 780.0, 1850.0, 0.32)
		"turret_deploy":
			return _make_arpeggio([240.0, 340.0, 520.0], 0.055, 0.28, "square")
		"ninja_clone":
			return _make_whoosh(0.24, 580.0, 200.0, 0.32)
		"shuriken":
			return _make_sweep(0.08, 1200.0, 520.0, 0.26, 0.16, "triangle")
		"orc_whirlwind":
			return _make_whoosh(0.28, 170.0, 340.0, 0.36)
		"orc_warcry":
			return _make_roar(0.34, 155.0, 95.0, 0.42)
		"dash":
			return _make_whoosh(0.12, 320.0, 740.0, 0.28)
		"hit":
			return _layer([
				[_boom(0.14, 155.0, 42.0, 0.85), 0.0, 0.82],
				[_make_impact(0.10, 245.0, 74.0, 0.52), 0.0, 0.68],
				[_noise(0.045, 0.55, 4200.0, 880.0, 2.2), 0.0, 0.58],
			])
		"crit":
			return _layer([
				[_boom(0.19, 178.0, 38.0, 0.92), 0.0, 0.86],
				[_noise(0.06, 0.62, 5600.0, 1050.0, 2.0), 0.0, 0.62],
				[_make_chord_sweep(0.16, 480.0, 1060.0, 0.50), 0.01, 0.75],
				[_metal(0.16, [1046.5, 1568.0], 0.24, 2.6), 0.01, 0.45],
			])
		"player_hurt":
			return _layer([
				[_boom(0.19, 165.0, 48.0, 0.88), 0.0, 0.85],
				[_make_impact(0.16, 200.0, 68.0, 0.52), 0.0, 0.72],
				[_noise(0.07, 0.48, 2800.0, 460.0, 1.9), 0.0, 0.55],
			])
		"boss_roar":
			return _make_roar(0.48, 118.0, 48.0, 0.48)
		"loot_drop":
			return _make_arpeggio([440.0, 587.33], 0.045, 0.20, "triangle")
		"loot_rare":
			return _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.06, 0.26, "triangle")
		"loot_pickup":
			return _make_arpeggio([587.33, 880.0], 0.04, 0.22, "sine")
		"equip":
			return _make_impact(0.08, 420.0, 220.0, 0.26)
		"potion":
			return _make_sweep(0.19, 340.0, 760.0, 0.24, 0.06, "sine")
		"level_up":
			# Recogida, golpe y acorde mayor que se abre: casa con LevelUpFx (estalla a los 0,38 s)
			return _layer([
				[_make_sweep(0.38, 180.0, 900.0, 0.16, 0.20, "sine"), 0.0, 0.8],
				[_make_arpeggio([392.0, 493.88, 587.33, 783.99, 987.77], 0.07, 0.26, "triangle"), 0.03, 0.8],
				[_make_impact(0.30, 170.0, 48.0, 0.40), 0.38, 0.9],
				[_make_chord(1.30, [392.0, 587.33, 783.99, 987.77, 1174.66], 0.42, "triangle"), 0.38, 0.9],
			])
		"skill_unlock":
			return _make_arpeggio([440.0, 659.25, 880.0], 0.055, 0.24, "sine")
		"portal":
			return _make_chord(0.32, [220.0, 330.0, 440.0, 660.0], 0.22, "triangle")
		"ui_click":
			return _make_sweep(0.04, 720.0, 480.0, 0.16, 0.0, "sine")
		"ui_hover":
			# Roce de latón, casi nada
			return _layer([[_metal(0.045, [1318.5, 2790.0], 0.30, 3.4), 0.0, 0.7], [_pop(0.03, 700.0, 980.0, 0.25), 0.0, 0.6]])
		"ui_press":
			# Palanca de hierro que cae y pisa un charco de glorp
			return _layer([
				[_boom(0.13, 150.0, 54.0, 0.85), 0.0, 0.9],
				[_metal(0.17, [311.0, 742.0, 1189.0, 1970.0], 0.42, 2.8), 0.0, 0.8],
				[_noise(0.03, 0.55, 5200.0, 1600.0, 2.0), 0.0, 0.6],
				[_squelch(0.15, 250.0, 96.0, 0.62), 0.035, 0.8],
				[_pop(0.05, 340.0, 900.0, 0.5), 0.13, 0.5],
			])
		"ui_back":
			# Lo mismo al revés: succión corta y pestillo
			return _layer([
				[_swell(0.10, 420.0, 170.0, 0.40), 0.0, 0.8],
				[_metal(0.12, [466.0, 1108.0, 1730.0], 0.36, 3.0), 0.095, 0.8],
				[_boom(0.10, 118.0, 62.0, 0.65), 0.095, 0.8],
			])
		"ui_open":
			# Cadenas que corren y compuerta que encaja (la hoja llega a los 0,18 s)
			return _layer([
				[_metal(0.05, [1480.0, 2310.0], 0.30, 3.0), 0.0, 0.6],
				[_metal(0.05, [1330.0, 2090.0], 0.30, 3.0), 0.05, 0.6],
				[_metal(0.05, [1210.0, 1900.0], 0.30, 3.0), 0.10, 0.6],
				[_boom(0.22, 128.0, 42.0, 0.95), 0.17, 0.9],
				[_metal(0.26, [233.0, 587.0, 932.0, 1510.0], 0.40, 2.4), 0.17, 0.8],
				[_noise(0.16, 0.35, 2600.0, 500.0, 1.8), 0.20, 0.5],
			])
		"ui_play":
			# Golpe de forja y quinta de bronce que se abre
			return _layer([
				[_boom(0.42, 140.0, 38.0, 1.0), 0.0, 0.9],
				[_noise(0.05, 0.6, 6000.0, 1800.0, 2.0), 0.0, 0.6],
				[_metal(0.75, [293.66, 440.0, 880.0, 1318.5], 0.40, 1.9), 0.0, 0.8],
				[_squelch(0.18, 200.0, 82.0, 0.5), 0.05, 0.6],
				[_make_chord(0.80, [146.83, 220.0, 293.66, 440.0], 0.42, "saw"), 0.07, 0.5],
				[_make_chord(0.70, [587.33, 880.0, 1174.66], 0.26, "triangle"), 0.18, 0.7],
			])
		"ui_start":
			# Despertar de la máquina: succión, cadenas rotas, golpe hondo y campana con coro de metal
			return _layer([
				[_swell(0.13, 110.0, 620.0, 0.55), 0.0, 0.7],
				[_boom(0.75, 116.0, 27.0, 1.0), 0.12, 1.0],
				[_noise(0.40, 0.6, 5200.0, 260.0, 1.8), 0.12, 0.6],
				[_metal(1.30, [146.83, 369.99, 587.33, 880.0, 1396.9], 0.42, 1.8), 0.12, 0.9],
				[_make_zap(0.16, 500.0, 2400.0, 0.30), 0.14, 0.5],
				[_squelch(0.32, 180.0, 60.0, 0.6), 0.18, 0.7],
				[_make_chord(1.10, [146.83, 220.0, 293.66, 369.99], 0.45, "triangle"), 0.22, 0.8],
				[_pop(0.06, 300.0, 900.0, 0.5), 0.46, 0.5],
				[_pop(0.05, 420.0, 1200.0, 0.4), 0.56, 0.4],
			])
		"ui_goo":
			return _layer([
				[_squelch(0.46, 170.0, 70.0, 0.55), 0.0, 0.9],
				[_noise(0.42, 0.4, 900.0, 260.0, 1.1), 0.0, 0.8],
				[_pop(0.05, 300.0, 820.0, 0.4), 0.20, 0.6],
				[_pop(0.04, 420.0, 1100.0, 0.4), 0.33, 0.5],
			])
		"ui_gate":
			return _layer([
				[_noise(0.24, 0.35, 700.0, 1500.0, 0.6), 0.0, 0.7],
				[_boom(0.30, 104.0, 34.0, 1.0), 0.22, 0.9],
				[_metal(0.30, [196.0, 493.0, 811.0, 1290.0], 0.42, 2.4), 0.22, 0.8],
				[_noise(0.26, 0.3, 1500.0, 600.0, 1.0), 0.30, 0.5],
			])
		"enemy_die":
			return _layer([[_make_sweep(0.18, 280.0, 78.0, 0.30, 0.28, "saw"), 0.0, 1.0], [_noise(0.14, 0.4, 2600.0, 300.0, 2.0), 0.0, 0.7]])
		"boss_die":
			return _layer([
				[_make_roar(1.10, 190.0, 34.0, 0.50), 0.0, 0.9],
				[_boom(0.90, 120.0, 30.0, 0.9), 0.0, 0.8],
				[_noise(0.70, 0.5, 5200.0, 180.0, 1.6), 0.02, 0.6],
				[_boom(1.00, 90.0, 26.0, 0.9), 0.52, 0.9],
				[_noise(0.90, 0.5, 6500.0, 140.0, 1.5), 0.52, 0.7],
				[_metal(0.90, [311.0, 466.2, 622.3, 932.0], 0.25, 2.2), 0.55, 0.6],
			])
		"die_spore_crawler":
			return _layer([
				[_squelch(0.30, 210.0, 62.0, 0.75), 0.0, 1.0],
				[_noise(0.20, 0.7, 1500.0, 260.0, 1.4), 0.0, 0.9],
				[_pop(0.07, 320.0, 980.0, 0.7), 0.05, 0.8],
				[_pop(0.05, 520.0, 1350.0, 0.5), 0.13, 0.6],
				[_pop(0.05, 410.0, 1120.0, 0.5), 0.20, 0.45],
				[_boom(0.16, 150.0, 55.0, 0.7), 0.04, 0.7],
			])
		"die_void_acolyte":
			return _layer([
				[_swell(0.24, 180.0, 940.0, 0.55), 0.0, 0.9],
				[_boom(0.34, 240.0, 38.0, 0.9), 0.23, 0.9],
				[_ghost(0.50, 620.0, 170.0, 0.45), 0.18, 0.9],
				[_noise(0.32, 0.5, 4200.0, 240.0, 1.8), 0.23, 0.5],
			])
		"die_coil_drone":
			return _layer([
				[_make_zap(0.20, 420.0, 2600.0, 0.55), 0.0, 0.9],
				[_make_zap(0.07, 900.0, 3200.0, 0.5), 0.23, 0.6],
				[_metal(0.26, [523.0, 1387.0, 2210.0, 3170.0], 0.55, 2.4), 0.05, 0.9],
				[_metal(0.18, [694.0, 1730.0, 2890.0], 0.5, 3.0), 0.17, 0.7],
				[_metal(0.14, [881.0, 2040.0, 3510.0], 0.45, 3.4), 0.27, 0.5],
				[_boom(0.14, 190.0, 60.0, 0.7), 0.0, 0.7],
			])
		"die_champion":
			return _layer([
				[_boom(0.62, 130.0, 30.0, 1.0), 0.0, 1.0],
				[_noise(0.48, 0.6, 5200.0, 150.0, 1.7), 0.0, 0.7],
				[_metal(0.60, [261.6, 392.0, 523.3, 784.0], 0.35, 1.8), 0.05, 0.7],
			])
		"shop_buy":
			return _layer([
				[_metal(0.16, [1568.0, 2637.0, 3951.0], 0.4, 3.0), 0.0, 0.8],
				[_metal(0.30, [2093.0, 3136.0, 4699.0], 0.4, 2.4), 0.08, 0.9],
				[_noise(0.05, 0.3, 5000.0, 2500.0, 2.0), 0.0, 0.5],
			])
		"shop_deny":
			return _layer([[_make_sweep(0.10, 196.0, 185.0, 0.34, 0.0, "square"), 0.0, 0.8], [_make_sweep(0.16, 147.0, 138.0, 0.36, 0.0, "square"), 0.11, 0.8]])
		"trainer_train":
			return _layer([
				[_boom(0.20, 170.0, 60.0, 0.7), 0.0, 0.8],
				[_make_arpeggio([293.66, 440.0, 587.33], 0.07, 0.30, "triangle"), 0.03, 0.9],
				[_metal(0.40, [587.3, 1174.7, 1760.0], 0.25, 2.0), 0.16, 0.7],
			])
		"holy_smite":
			return _layer([
				[_swell(0.10, 700.0, 1800.0, 0.35), 0.0, 0.6],
				[_boom(0.36, 210.0, 48.0, 0.9), 0.09, 0.9],
				[_make_chord(0.55, [523.25, 783.99, 1046.5, 1318.5], 0.5, "triangle"), 0.09, 0.8],
				[_noise(0.26, 0.5, 7000.0, 900.0, 1.8), 0.09, 0.5],
			])
		"frost":
			return _layer([
				[_noise(0.34, 0.5, 8000.0, 2400.0, 1.4), 0.0, 0.6],
				[_metal(0.40, [1864.0, 2794.0, 4186.0, 5588.0], 0.35, 2.4), 0.0, 0.8],
				[_metal(0.24, [2349.0, 3520.0, 4978.0], 0.35, 2.8), 0.10, 0.6],
			])
		"fire_blast":
			return _layer([
				[_noise(0.50, 0.8, 3400.0, 220.0, 1.3), 0.0, 1.0],
				[_boom(0.40, 160.0, 42.0, 0.9), 0.0, 0.9],
				[_make_whoosh(0.30, 160.0, 90.0, 0.5), 0.05, 0.7],
			])
		"void_summon":
			return _layer([
				[_ghost(0.60, 130.0, 260.0, 0.5), 0.0, 1.0],
				[_swell(0.40, 90.0, 420.0, 0.45), 0.0, 0.7],
				[_boom(0.40, 150.0, 40.0, 0.8), 0.36, 0.8],
			])
		"mine_beep":
			return _layer([[_make_sweep(0.06, 1480.0, 1480.0, 0.34, 0.0, "square"), 0.0, 0.7], [_make_sweep(0.08, 1976.0, 1976.0, 0.34, 0.0, "square"), 0.09, 0.7]])
		"explosion":
			return _layer([
				[_boom(0.60, 170.0, 30.0, 1.0), 0.0, 1.0],
				[_noise(0.65, 0.9, 6000.0, 160.0, 1.6), 0.0, 0.9],
				[_noise(0.05, 0.8, 9000.0, 5000.0, 1.0), 0.0, 0.7],
			])
		"smoke_bomb":
			return _layer([
				[_pop(0.06, 240.0, 90.0, 0.8), 0.0, 0.9],
				[_noise(0.55, 0.6, 2400.0, 500.0, 1.2), 0.02, 0.8],
			])
		"blade_flurry":
			return _layer([
				[_make_whoosh(0.09, 700.0, 1500.0, 0.5), 0.0, 0.9],
				[_metal(0.10, [2489.0, 3729.0], 0.3, 3.0), 0.04, 0.6],
				[_make_whoosh(0.09, 1500.0, 640.0, 0.5), 0.08, 0.9],
				[_metal(0.10, [2793.0, 4186.0], 0.3, 3.0), 0.12, 0.6],
				[_make_whoosh(0.12, 800.0, 1900.0, 0.5), 0.16, 0.9],
			])
		"totem":
			return _layer([
				[_boom(0.24, 200.0, 80.0, 0.9), 0.0, 0.9],
				[_boom(0.28, 150.0, 60.0, 0.9), 0.15, 0.9],
				[_make_roar(0.34, 120.0, 150.0, 0.3), 0.12, 0.6],
				[_noise(0.10, 0.4, 1800.0, 500.0, 2.0), 0.0, 0.6],
			])
		"heavy_slam":
			return _layer([
				[_boom(0.54, 112.0, 25.0, 0.98), 0.0, 0.95],
				[_noise(0.06, 0.72, 4800.0, 1350.0, 2.0), 0.0, 0.65],
				[_noise(0.34, 0.75, 2200.0, 140.0, 1.7), 0.0, 0.82],
				[_noise(0.32, 0.42, 1300.0, 260.0, 1.3), 0.11, 0.50],
			])
		"voice_merchant":
			return _growl(0.085, 112.0, 620.0, 1150.0)
		"voice_merchant2":
			return _growl(0.095, 94.0, 430.0, 900.0)
		"voice_trainer":
			return _layer([[_metal(0.17, [587.3, 1174.7], 0.34, 2.6), 0.0, 0.8], [_noise(0.06, 0.12, 3200.0, 1800.0, 2.0), 0.0, 0.6]])
		"voice_trainer2":
			return _layer([[_metal(0.17, [659.3, 1318.5], 0.34, 2.6), 0.0, 0.8], [_noise(0.06, 0.12, 3200.0, 1800.0, 2.0), 0.0, 0.6]])
		"voice_cook":
			return _meow(0.095, 224.0, 248.0, 166.0, 560.0, 1260.0)
		"voice_cook2":
			return _meow(0.105, 198.0, 216.0, 150.0, 490.0, 1080.0)
		"voice_juan":
			return _calm_voice(0.075, 146.0, 480.0, 1050.0)
		"voice_juan2":
			return _calm_voice(0.082, 134.0, 420.0, 940.0)
		"cook_sizzle":
			return _layer([
				[_sizzle(0.42, 0.72), 0.0, 1.0],
				[_pop(0.04, 420.0, 920.0, 0.32), 0.02, 0.55],
				[_pop(0.035, 520.0, 1180.0, 0.28), 0.15, 0.50],
				[_pop(0.03, 460.0, 1040.0, 0.26), 0.27, 0.45],
			])
		"meal_bite":
			return _layer([
				[_pop(0.055, 310.0, 140.0, 0.72), 0.0, 0.9],
				[_noise(0.065, 0.80, 4200.0, 1100.0, 1.8), 0.0, 0.95],
				[_pop(0.045, 260.0, 115.0, 0.58), 0.055, 0.75],
				[_noise(0.060, 0.68, 3600.0, 920.0, 2.0), 0.055, 0.85],
			])
		"dialog_pop":
			return _layer([[_pop(0.07, 260.0, 620.0, 0.6), 0.0, 0.9], [_noise(0.09, 0.35, 3800.0, 900.0, 2.0), 0.01, 0.6]])
		"coat_open":
			return _layer([
				[_make_whoosh(0.26, 420.0, 180.0, 0.6), 0.0, 1.0],
				[_metal(0.14, [1975.0, 3136.0], 0.3, 3.0), 0.16, 0.6],
				[_metal(0.18, [2489.0, 4186.0], 0.3, 3.0), 0.24, 0.5],
			])
		"emerald_chime":
			return _layer([
				[_metal(0.70, [587.3, 880.0, 1760.0], 0.30, 1.8), 0.0, 0.8],
				[_metal(0.70, [740.0, 1480.0], 0.26, 1.8), 0.12, 0.6],
				[_metal(0.80, [1174.7, 2349.3], 0.22, 1.8), 0.24, 0.5],
			])
		"zone_warp":
			return _layer([
				[_swell(0.55, 110.0, 1250.0, 0.55), 0.0, 0.8],
				[_make_whoosh(0.60, 180.0, 900.0, 0.5), 0.05, 0.8],
				[_boom(0.55, 160.0, 34.0, 0.9), 0.54, 0.9],
				[_make_chord(0.70, [293.66, 440.0, 587.33, 880.0], 0.5, "triangle"), 0.54, 0.7],
				[_noise(0.45, 0.5, 6500.0, 500.0, 1.6), 0.54, 0.5],
			])
		"codex_open":
			return _layer([
				[_noise(0.16, 0.6, 1800.0, 420.0, 1.6), 0.0, 0.9],
				[_boom(0.16, 140.0, 62.0, 0.7), 0.0, 0.7],
				[_noise(0.20, 0.35, 5200.0, 1500.0, 1.2), 0.09, 0.7],
				[_metal(0.60, [440.0, 659.3, 1318.5], 0.22, 2.0), 0.16, 0.7],
			])
		"codex_page":
			return _layer([
				[_noise(0.13, 0.45, 2600.0, 6800.0, 0.8), 0.0, 0.9],
				[_noise(0.06, 0.45, 4200.0, 1600.0, 1.8), 0.12, 0.7],
			])
		"die_volt_leech":
			return _layer([
				[_squelch(0.26, 320.0, 90.0, 0.7), 0.0, 1.0],
				[_make_zap(0.24, 300.0, 1500.0, 0.55), 0.03, 0.9],
				[_make_zap(0.09, 700.0, 2700.0, 0.45), 0.27, 0.6],
				[_pop(0.06, 480.0, 1500.0, 0.5), 0.17, 0.6],
				[_boom(0.18, 170.0, 58.0, 0.7), 0.0, 0.6],
			])
		"die_bone_sentinel":
			return _layer([
				[_boom(0.20, 210.0, 72.0, 0.8), 0.0, 0.8],
				[_noise(0.14, 0.7, 3200.0, 600.0, 2.0), 0.0, 0.8],
				[_clack(620.0), 0.02, 0.9],
				[_clack(840.0), 0.10, 0.8],
				[_clack(540.0), 0.17, 0.75],
				[_clack(1010.0), 0.23, 0.6],
				[_clack(720.0), 0.31, 0.45],
			])
		"boss_burrow":
			# Arena que se hunde y un rugido sordo por debajo
			return _layer([
				[_noise(0.62, 0.8, 1500.0, 220.0, 1.2), 0.0, 1.0],
				[_boom(0.55, 96.0, 32.0, 1.0), 0.04, 0.9],
				[_noise(0.30, 0.5, 5200.0, 1400.0, 1.8), 0.10, 0.45],
			])
		"boss_glass":
			return _layer([
				[_metal(0.42, [1975.0, 2637.0, 3729.0, 4699.0], 0.40, 2.8), 0.0, 0.9],
				[_metal(0.26, [2349.0, 3136.0, 4186.0], 0.34, 3.2), 0.05, 0.7],
				[_noise(0.10, 0.6, 8000.0, 3000.0, 2.2), 0.0, 0.6],
			])
		"boss_buzz":
			return _layer([
				[_make_sweep(0.62, 176.0, 233.0, 0.42, 0.10, "saw"), 0.0, 0.8],
				[_make_sweep(0.62, 183.0, 226.0, 0.38, 0.0, "saw"), 0.0, 0.7],
				[_noise(0.50, 0.35, 2600.0, 1500.0, 1.2), 0.05, 0.4],
			])
		"boss_honey":
			return _layer([
				[_squelch(0.36, 170.0, 54.0, 0.8), 0.0, 1.0],
				[_boom(0.24, 130.0, 48.0, 0.8), 0.0, 0.7],
				[_pop(0.07, 260.0, 720.0, 0.6), 0.12, 0.7],
				[_pop(0.05, 340.0, 940.0, 0.5), 0.21, 0.5],
			])
		"boss_shelf":
			# Rueda por el raíl y golpea con todo su peso
			return _layer([
				[_noise(0.34, 0.5, 900.0, 300.0, 1.0), 0.0, 0.8],
				[_clack(420.0), 0.10, 0.6],
				[_clack(390.0), 0.19, 0.7],
				[_boom(0.42, 118.0, 34.0, 1.0), 0.28, 1.0],
				[_clack(300.0), 0.28, 1.0],
				[_clack(510.0), 0.36, 0.5],
			])
		"boss_pages":
			return _layer([
				[_noise(0.12, 0.6, 6000.0, 1800.0, 1.8), 0.0, 0.9],
				[_noise(0.12, 0.6, 5200.0, 1500.0, 1.8), 0.07, 0.8],
				[_noise(0.12, 0.6, 6600.0, 2000.0, 1.8), 0.14, 0.7],
				[_make_whoosh(0.34, 520.0, 1500.0, 0.5), 0.02, 0.8],
			])
		"boss_ink":
			return _layer([
				[_squelch(0.22, 120.0, 40.0, 0.7), 0.0, 0.9],
				[_noise(0.24, 0.6, 3600.0, 500.0, 1.7), 0.0, 0.8],
				[_boom(0.26, 105.0, 36.0, 0.9), 0.01, 0.8],
			])
		"die_glass_scarab":
			return _layer([
				[_metal(0.34, [1568.0, 2349.0, 3520.0, 4435.0], 0.45, 3.0), 0.0, 0.9],
				[_noise(0.12, 0.6, 7600.0, 2400.0, 2.2), 0.0, 0.8],
				[_metal(0.16, [2093.0, 3322.0], 0.35, 3.6), 0.12, 0.6],
				[_clack(1240.0), 0.20, 0.5],
				[_boom(0.16, 190.0, 64.0, 0.7), 0.0, 0.7],
			])
		"die_amber_wasp":
			return _layer([
				[_make_sweep(0.34, 310.0, 82.0, 0.42, 0.12, "saw"), 0.0, 0.9],
				[_squelch(0.20, 260.0, 80.0, 0.6), 0.10, 0.8],
				[_clack(760.0), 0.02, 0.6],
				[_boom(0.14, 160.0, 60.0, 0.6), 0.10, 0.6],
			])
		"die_ink_tome":
			return _layer([
				[_noise(0.12, 0.6, 5600.0, 1700.0, 1.8), 0.0, 0.9],
				[_noise(0.14, 0.5, 4600.0, 1300.0, 1.6), 0.09, 0.7],
				[_squelch(0.24, 150.0, 50.0, 0.7), 0.06, 0.8],
				[_boom(0.20, 140.0, 48.0, 0.8), 0.0, 0.8],
				[_clack(330.0), 0.03, 0.6],
			])
		"boss_dive":
			return _layer([
				[_make_whoosh(0.50, 760.0, 110.0, 0.7), 0.0, 1.0],
				[_make_roar(0.46, 230.0, 80.0, 0.4), 0.0, 0.6],
				[_boom(0.60, 150.0, 28.0, 1.0), 0.44, 1.0],
				[_noise(0.50, 0.8, 3000.0, 170.0, 1.5), 0.44, 0.9],
			])
		"boss_tick":
			return _layer([
				[_clack(1250.0), 0.0, 0.9],
				[_metal(0.09, [1864.0, 3322.0], 0.35, 3.2), 0.0, 0.6],
				[_boom(0.08, 230.0, 120.0, 0.5), 0.0, 0.5],
			])
		"boss_gear":
			return _layer([
				[_make_sweep(0.46, 82.0, 58.0, 0.45, 0.30, "saw"), 0.0, 0.9],
				[_metal(0.16, [410.0, 1093.0, 1722.0], 0.45, 2.6), 0.0, 0.8],
				[_metal(0.16, [388.0, 1034.0, 1629.0], 0.45, 2.6), 0.11, 0.8],
				[_metal(0.16, [366.0, 975.0, 1536.0], 0.45, 2.6), 0.22, 0.8],
				[_metal(0.34, [345.0, 919.0, 1448.0], 0.50, 2.2), 0.33, 0.9],
				[_boom(0.24, 130.0, 46.0, 0.9), 0.33, 0.8],
			])
		"mastery":
			return _layer([
				[_make_arpeggio([440.0, 554.37, 659.25, 880.0, 1108.73], 0.075, 0.34, "triangle"), 0.0, 0.8],
				[_boom(0.40, 150.0, 50.0, 0.8), 0.36, 0.7],
				[_make_chord(0.95, [440.0, 554.37, 659.25, 880.0, 1318.5], 0.55, "triangle"), 0.36, 0.9],
				[_metal(0.90, [1760.0, 2637.0, 3520.0], 0.24, 2.0), 0.38, 0.6],
			])
		"gunshot":
			# Chasquido seco y un golpe grave corto: pólvora, no láser.
			return _layer([
				[_make_noise_burst(0.10, 0.62, 310.0, 90.0), 0.0, 0.9],
				[_boom(0.13, 170.0, 60.0, 0.6), 0.0, 0.7],
			])
		"cannon":
			return _layer([
				[_make_noise_burst(0.24, 0.55, 150.0, 45.0), 0.0, 0.8],
				[_boom(0.34, 120.0, 38.0, 0.8), 0.0, 0.9],
			])
		"bell_toll":
			return _layer([
				[_boom(0.40, 150.0, 60.0, 0.8), 0.0, 0.8],
				[_metal(1.50, [220.0, 440.0, 523.25, 660.0, 880.0, 1174.7], 0.50, 1.5), 0.0, 1.0],
				[_metal(0.40, [1760.0, 2637.0], 0.25, 2.6), 0.0, 0.5],
			])
		"choir":
			return _layer([
				# Do mayor: coro (do, mi, sol, do) y campanillas de cristal una octava arriba
				[_choir_voices(1.30, [261.63, 329.63, 392.0, 523.25], 0.60), 0.0, 1.0],
				[_metal(1.10, [1046.5, 1318.5, 1568.0], 0.09, 2.2), 0.06, 1.0],
			])
		"prism_hum":
			return _layer([
				[_make_chord(0.46, [329.63, 493.88, 659.25, 987.77], 0.30, "triangle"), 0.0, 0.9],
				[_make_sweep(0.46, 1318.0, 1760.0, 0.12, 0.10, "sine"), 0.0, 0.8],
			])
		"maw_bite":
			return _layer([
				[_squelch(0.24, 240.0, 70.0, 0.8), 0.0, 0.9],
				[_clack(420.0), 0.03, 1.0],
				[_clack(640.0), 0.05, 0.8],
				[_boom(0.26, 130.0, 36.0, 0.9), 0.02, 0.9],
			])
		"train_horn":
			return _layer([
				[_make_chord(0.62, [311.13, 369.99, 466.16], 0.46, "saw"), 0.0, 0.8],
				[_make_chord(0.62, [155.56, 233.08], 0.30, "square"), 0.0, 0.5],
				[_noise(0.55, 0.40, 3000.0, 900.0, 1.1), 0.05, 0.6],
			])
		"single_cut":
			return _layer([
				[_make_whoosh(0.14, 900.0, 2600.0, 0.6), 0.0, 0.9],
				[_metal(0.90, [1864.7, 2793.8, 4186.0], 0.34, 1.8), 0.06, 0.9],
				[_boom(0.36, 160.0, 34.0, 0.9), 0.06, 0.8],
				[_noise(0.10, 0.6, 8000.0, 2200.0, 2.0), 0.05, 0.7],
			])
		"slot_lever":
			# Trinquete que baja y muelle que lo devuelve
			return _layer([
				[_clack(380.0), 0.0, 0.8],
				[_clack(460.0), 0.06, 0.8],
				[_clack(560.0), 0.12, 0.9],
				[_boom(0.16, 170.0, 60.0, 0.8), 0.17, 0.8],
				[_metal(0.24, [622.0, 1480.0, 2217.0], 0.35, 2.6), 0.18, 0.6],
			])
		"slot_spin":
			# Un cuarto de segundo de engranaje; el panel lo repite mientras giran
			return _layer([
				[_clack(900.0), 0.0, 0.45],
				[_clack(980.0), 0.06, 0.45],
				[_clack(900.0), 0.12, 0.45],
				[_clack(980.0), 0.18, 0.45],
				[_noise(0.24, 0.22, 1800.0, 1400.0, 0.6), 0.0, 0.5],
			])
		"slot_stop":
			return _layer([
				[_clack(520.0), 0.0, 1.0],
				[_boom(0.10, 190.0, 80.0, 0.8), 0.0, 0.8],
				[_metal(0.10, [1244.5, 2489.0], 0.3, 3.0), 0.01, 0.5],
			])
		"slot_win":
			return _layer([
				[_make_arpeggio([659.25, 783.99, 1046.5, 1318.5], 0.07, 0.30, "square"), 0.0, 0.5],
				[_metal(0.20, [2093.0, 3136.0, 4699.0], 0.35, 2.8), 0.10, 0.7],
				[_metal(0.20, [1975.0, 2960.0, 4430.0], 0.35, 2.8), 0.19, 0.6],
				[_metal(0.26, [2349.0, 3520.0, 4978.0], 0.35, 2.4), 0.28, 0.7],
			])
		"slot_jackpot":
			# Tres campanadas (una por bolsa) y la fanfarria encima
			return _layer([
				[_metal(0.50, [523.25, 1046.5, 1568.0], 0.45, 2.0), 0.0, 0.8],
				[_metal(0.50, [659.25, 1318.5, 1975.5], 0.45, 2.0), 0.22, 0.8],
				[_metal(0.70, [783.99, 1568.0, 2349.3], 0.45, 1.8), 0.44, 0.9],
				[_boom(0.45, 150.0, 46.0, 0.9), 0.66, 0.8],
				[_make_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0], 0.08, 0.34, "square"), 0.66, 0.5],
				[_make_chord(1.50, [523.25, 659.25, 783.99, 1046.5, 1568.0], 0.55, "triangle"), 1.14, 0.9],
				[_metal(1.20, [2093.0, 3136.0, 4186.0], 0.24, 1.8), 1.14, 0.6],
			])
		"slot_lose":
			return _layer([
				[_make_sweep(0.12, 233.0, 208.0, 0.26, 0.0, "triangle"), 0.0, 0.8],
				[_make_sweep(0.20, 185.0, 139.0, 0.28, 0.0, "triangle"), 0.13, 0.8],
			])
		"roulette_chip":
			# Hueso contra fieltro, con un segundo toque al asentarse
			return _layer([
				[_clack(1250.0), 0.0, 0.7],
				[_clack(1580.0), 0.035, 0.45],
				[_boom(0.05, 210.0, 120.0, 0.5), 0.0, 0.5],
			])
		"roulette_roll":
			# Un cuarto de segundo de marfil sobre madera; el panel lo repite y baja el tono
			return _layer([
				[_noise(0.26, 0.30, 1500.0, 1300.0, 0.4), 0.0, 0.8],
				[_make_sweep(0.26, 96.0, 90.0, 0.20, 0.35, "triangle"), 0.0, 0.7],
				[_clack(700.0), 0.04, 0.10],
				[_clack(760.0), 0.15, 0.10],
			])
		"roulette_hop":
			return _layer([
				[_clack(1050.0), 0.0, 1.0],
				[_metal(0.07, [1864.0, 3120.0], 0.28, 3.2), 0.0, 0.6],
			])
		"roulette_drop":
			# La bola encaja en su casilla
			return _layer([
				[_clack(620.0), 0.0, 1.0],
				[_boom(0.12, 180.0, 74.0, 0.8), 0.0, 0.8],
				[_clack(780.0), 0.07, 0.4],
				[_metal(0.16, [987.8, 1975.5], 0.26, 2.8), 0.01, 0.6],
			])
		"roulette_win":
			# Fichas que se apilan y tres notas de latón
			return _layer([
				[_clack(1250.0), 0.0, 0.6],
				[_clack(1400.0), 0.06, 0.6],
				[_clack(1580.0), 0.12, 0.6],
				[_metal(0.34, [587.33, 1174.7, 1760.0], 0.40, 2.2), 0.10, 0.8],
				[_metal(0.34, [739.99, 1480.0, 2217.5], 0.40, 2.2), 0.21, 0.8],
				[_metal(0.60, [880.0, 1760.0, 2637.0], 0.42, 1.9), 0.32, 0.9],
			])
		"roulette_lose":
			# La raqueta barre el fieltro
			return _layer([
				[_noise(0.26, 0.30, 900.0, 2100.0, 1.0), 0.0, 0.7],
				[_clack(900.0), 0.10, 0.35],
				[_clack(820.0), 0.16, 0.35],
				[_make_sweep(0.22, 174.6, 130.8, 0.26, 0.0, "triangle"), 0.12, 0.7],
			])
		"bj_card":
			# Roce del cartón y golpecito en el tapete
			return _layer([
				[_noise(0.07, 0.42, 5200.0, 1500.0, 1.3), 0.0, 0.8],
				[_boom(0.05, 210.0, 120.0, 0.5), 0.05, 0.6],
				[_noise(0.03, 0.40, 3000.0, 900.0, 2.2), 0.05, 0.7],
			])
		"bj_flip":
			return _layer([
				[_noise(0.05, 0.36, 2600.0, 5200.0, 1.2), 0.0, 0.8],
				[_clack(1500.0), 0.05, 0.35],
				[_noise(0.05, 0.45, 4200.0, 1100.0, 2.0), 0.06, 0.8],
			])
		"bj_chip":
			return _layer([
				[_clack(1900.0), 0.0, 0.7],
				[_metal(0.09, [2637.0, 3951.0], 0.20, 3.2), 0.0, 0.6],
				[_clack(1650.0), 0.045, 0.45],
			])
		"bj_win":
			return _layer([
				[_clack(1900.0), 0.0, 0.6],
				[_clack(2050.0), 0.07, 0.6],
				[_clack(2200.0), 0.14, 0.6],
				[_make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.08, 0.28, "triangle"), 0.04, 0.8],
				[_metal(0.30, [2093.0, 3136.0], 0.24, 2.4), 0.28, 0.6],
			])
		"bj_lose":
			return _layer([
				[_noise(0.16, 0.30, 1800.0, 700.0, 1.0), 0.0, 0.7],
				[_make_sweep(0.14, 220.0, 196.0, 0.26, 0.0, "triangle"), 0.05, 0.8],
				[_make_sweep(0.24, 165.0, 123.0, 0.28, 0.0, "triangle"), 0.20, 0.8],
			])
		_:
			return PackedFloat32Array([0.0])


func _finish_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	for i: int in range(count):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32767, 32767)
		pcm.encode_s16(i * 2, v)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm
	return wav


# Silaba ronca: sierra grave con carraspeo pasada por dos formantes.
func _growl(duration: float, f0: float, formant_a: float, formant_b: float) -> PackedFloat32Array:
	var count: int = int(duration * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var ka: float = 2.0 * sin(PI * formant_a / float(MIX_RATE))
	var kb: float = 2.0 * sin(PI * formant_b / float(MIX_RATE))
	var la: float = 0.0
	var ba: float = 0.0
	var lb: float = 0.0
	var bb: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += f0 * (1.08 - 0.22 * t) * (1.0 + 0.05 * _rng.randf_range(-1.0, 1.0)) / float(MIX_RATE)
		var rasp: float = 0.62 + 0.38 * sin(float(i) / float(MIX_RATE) * TAU * 47.0)
		var src: float = (fposmod(phase, 1.0) * 2.0 - 1.0) * rasp + _rng.randf_range(-0.35, 0.35)
		la += ka * ba
		ba += ka * (src - la - 0.32 * ba)
		lb += kb * bb
		bb += kb * (src - lb - 0.32 * bb)
		out[i] = tanh((ba * 0.55 + bb * 0.32 + la * 0.12) * 1.1) * 0.6 * minf(1.0, t * 9.0) * minf(1.0, (1.0 - t) * 4.0)
	return out


# Maullido grave, corto y seco: vocal nasal con caída firme y leve ronroneo.
func _meow(duration: float, f_start: float, f_peak: float, f_end: float, formant_a: float, formant_b: float) -> PackedFloat32Array:
	var count: int = int(duration * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var la: float = 0.0
	var ba: float = 0.0
	var lb: float = 0.0
	var bb: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(f_start, f_peak, t / 0.28) if t < 0.28 else lerpf(f_peak, f_end, pow((t - 0.28) / 0.72, 1.15))
		phase += f / float(MIX_RATE)
		# Abertura breve de los formantes: "m-ao" muy serio y cortado
		var open: float = sin(clampf(t * 1.25, 0.0, 1.0) * PI)
		var ka: float = 2.0 * sin(PI * (formant_a * (0.86 + 0.32 * open)) / float(MIX_RATE))
		var kb: float = 2.0 * sin(PI * (formant_b * (0.84 + 0.28 * open)) / float(MIX_RATE))
		var purr: float = 0.84 + 0.16 * sin(float(i) / float(MIX_RATE) * TAU * 28.0)
		var saw: float = fposmod(phase, 1.0) * 2.0 - 1.0
		var src: float = (saw * 0.78 + sin(phase * TAU * 2.0) * 0.22) * purr + _rng.randf_range(-0.08, 0.08)
		la += ka * ba
		ba += ka * (src - la - 0.26 * ba)
		lb += kb * bb
		bb += kb * (src - lb - 0.28 * bb)
		var env: float = minf(1.0, t * 14.0) * minf(1.0, (1.0 - t) * 6.0)
		out[i] = tanh((ba * 0.62 + bb * 0.38 + la * 0.10) * 1.15) * 0.58 * env
	return out


# Voz templada y corriente: barítono suave con dos formantes limpios, sin carraspeo.
func _calm_voice(duration: float, f0: float, formant_a: float, formant_b: float) -> PackedFloat32Array:
	var count: int = int(duration * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var ka: float = 2.0 * sin(PI * formant_a / float(MIX_RATE))
	var kb: float = 2.0 * sin(PI * formant_b / float(MIX_RATE))
	var la: float = 0.0
	var ba: float = 0.0
	var lb: float = 0.0
	var bb: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += f0 * (1.02 - 0.08 * t) / float(MIX_RATE)
		var tri: float = 1.0 - 4.0 * absf(fposmod(phase, 1.0) - 0.5)
		var src: float = tri * 0.65 + sin(phase * TAU) * 0.35
		la += ka * ba
		ba += ka * (src - la - 0.42 * ba)
		lb += kb * bb
		bb += kb * (src - lb - 0.45 * bb)
		var env: float = minf(1.0, t * 12.0) * minf(1.0, (1.0 - t) * 5.0)
		out[i] = tanh((ba * 0.58 + bb * 0.28 + la * 0.20) * 1.05) * 0.56 * env
	return out


# Chisporroteo de sartén: ruido agudo filtrado con chasquidos rápidos de aceite.
func _sizzle(duration: float, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var lp: float = 0.0
	var hp: float = 0.0
	var pop_env: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var n: float = _rng.randf_range(-1.0, 1.0)
		lp += 0.62 * (n - lp)
		hp += 0.20 * (lp - hp)
		if _rng.randf() < 0.0045:
			pop_env = _rng.randf_range(0.55, 1.0)
		pop_env *= 0.94
		var crack: float = n * pop_env * 1.4
		var env: float = minf(1.0, t * 16.0) * pow(1.0 - t, 0.75) * minf(1.0, (1.0 - t) * 10.0)
		out[i] = ((lp - hp) * 1.25 + crack) * env * amp
	return out


func _wave_sample(wave_kind: String, phase: float) -> float:
	var s: float = sin(phase * TAU)
	match wave_kind:
		"square":
			return 0.72 if s >= 0.0 else -0.72
		"triangle":
			var frac: float = fposmod(phase, 1.0)
			return (frac * 4.0 - 1.0) if frac < 0.5 else (3.0 - frac * 4.0)
		"saw":
			return fposmod(phase, 1.0) * 2.0 - 1.0
		"noise_mix":
			return s * 0.55 + _rng.randf_range(-1.0, 1.0) * 0.45
		_:
			return s


func _make_sweep(duration: float, f0: float, f1: float, amp: float, noise_mix: float, wave_kind: String) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = (1.0 - t) * (1.0 - t) * minf(1.0, t * 24.0)
		var freq: float = lerpf(f0, f1, t)
		phase += freq / float(MIX_RATE)
		var w: float = _wave_sample(wave_kind, phase)
		var n: float = _rng.randf_range(-1.0, 1.0)
		samples[i] = (w * (1.0 - noise_mix) + n * noise_mix) * env * amp
	return samples


func _make_noise_burst(duration: float, amp: float, f0: float, f1: float) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.55) * minf(1.0, t * 40.0)
		phase += lerpf(f0, f1, t) / float(MIX_RATE)
		var raw_n: float = _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw_n, 0.52)
		samples[i] = (prev * 0.65 + sin(phase * TAU) * 0.35) * env * amp
	return samples


func _make_impact(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 2.2) * minf(1.0, t * 50.0)
		phase += lerpf(f0, f1, pow(t, 0.6)) / float(MIX_RATE)
		var punch: float = sin(phase * TAU)
		var grit: float = _rng.randf_range(-1.0, 1.0) * (1.0 - t) * 0.35
		samples[i] = (punch * 0.8 + grit) * env * amp
	return samples


func _make_whoosh(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = sin(t * PI)
		phase += lerpf(f0, f1, t) / float(MIX_RATE)
		var n: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.14 + 0.32 * env)
		samples[i] = (lp * 0.72 + sin(phase * TAU) * 0.28) * env * amp
	return samples


func _make_zap(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.2) * (0.65 + 0.35 * sin(t * 95.0))
		var freq: float = lerpf(f0, f1, fposmod(t * 5.0, 1.0))
		phase += freq / float(MIX_RATE)
		samples[i] = (_wave_sample("saw", phase) * 0.55 + _rng.randf_range(-1.0, 1.0) * 0.45) * env * amp
	return samples


func _make_roar(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase_a: float = 0.0
	var phase_b: float = 0.0
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = minf(1.0, t * 14.0) * pow(1.0 - t, 1.1)
		var f: float = lerpf(f0, f1, t) + sin(t * 36.0) * 14.0
		phase_a += f / float(MIX_RATE)
		phase_b += (f * 1.49) / float(MIX_RATE)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.22)
		samples[i] = (_wave_sample("saw", phase_a) * 0.45 + sin(phase_b * TAU) * 0.25 + lp * 0.35) * env * amp
	return samples


func _make_chord(duration: float, freqs: Array, amp: float, wave_kind: String) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phases: Array[float] = []
	for _f in freqs:
		phases.append(0.0)
	var inv_n: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = minf(1.0, t * 18.0) * pow(1.0 - t, 1.35)
		var acc: float = 0.0
		for k: int in range(freqs.size()):
			phases[k] += float(freqs[k]) / float(MIX_RATE)
			acc += _wave_sample(wave_kind, phases[k])
		samples[i] = acc * inv_n * env * amp
	return samples


func _make_chord_sweep(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var pa: float = 0.0
	var pb: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = minf(1.0, t * 32.0) * pow(1.0 - t, 1.45)
		var f: float = lerpf(f0, f1, t)
		pa += f / float(MIX_RATE)
		pb += (f * 1.5) / float(MIX_RATE)
		samples[i] = (_wave_sample("triangle", pa) * 0.6 + sin(pb * TAU) * 0.4) * env * amp
	return samples


func _make_arpeggio(freqs: Array, note_len: float, amp: float, wave_kind: String) -> PackedFloat32Array:
	var note_samples: int = maxi(32, int(round(note_len * float(MIX_RATE))))
	var tail_samples: int = int(round(0.06 * float(MIX_RATE)))
	var total: int = freqs.size() * note_samples + tail_samples
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(total)
	var phase: float = 0.0
	for i: int in range(total):
		var note_idx: int = mini(freqs.size() - 1, i / note_samples)
		var local_i: int = i - note_idx * note_samples
		var local_t: float = float(local_i) / float(maxi(1, note_samples))
		var freq: float = float(freqs[note_idx])
		phase += freq / float(MIX_RATE)
		var env: float = minf(1.0, local_t * 16.0) * pow(maxf(0.0, 1.0 - float(i) / float(total)), 0.9)
		if i < freqs.size() * note_samples:
			env *= (1.0 - local_t * 0.35)
		samples[i] = _wave_sample(wave_kind, phase) * env * amp
	return samples


# --- Capas y materiales -------------------------------------------------

# layers: [[muestras, retardo_s, ganancia], ...]; satura suavemente la suma.
func _layer(layers: Array) -> PackedFloat32Array:
	var total: int = 0
	for l: Array in layers:
		total = maxi(total, int(float(l[1]) * MIX_RATE) + (l[0] as PackedFloat32Array).size())
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(total)
	for l: Array in layers:
		var src: PackedFloat32Array = l[0]
		var off: int = int(float(l[1]) * MIX_RATE)
		var g: float = float(l[2])
		for i: int in range(src.size()):
			out[off + i] += src[i] * g
	for i: int in range(total):
		out[i] = tanh(out[i] * 1.2) * 0.52
	return out


# Hueso o madera seca: dos parciales muy cortos con un chasquido.
func _clack(freq: float) -> PackedFloat32Array:
	return _layer([[_metal(0.07, [freq, freq * 2.71], 0.8, 3.6), 0.0, 1.0], [_noise(0.02, 0.6, 6000.0, 2500.0, 2.0), 0.0, 0.6]])


# Golpe grave con caida exponencial de tono y distorsion ligera.
func _boom(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += (f1 + (f0 - f1) * exp(-t * 7.0)) / float(MIX_RATE)
		out[i] = tanh(sin(phase * TAU) * 1.8) * pow(1.0 - t, 1.8) * minf(1.0, float(i) / 40.0) * amp
	return out


# Ruido con filtro paso bajo que barre de c0 a c1 (Hz).
func _noise(duration: float, amp: float, c0: float, c1: float, curve: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var y1: float = 0.0
	var y2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var k: float = 1.0 - exp(-TAU * (c0 * pow(c1 / c0, t)) / float(MIX_RATE))
		y1 += k * (_rng.randf_range(-1.0, 1.0) - y1)
		y2 += k * (y1 - y2)
		# compensa la energia que se pierde al cerrar el filtro
		out[i] = y2 * (0.75 / sqrt(k)) * pow(1.0 - t, curve) * minf(1.0, float(i) / 30.0) * amp
	return out


# Chapoteo: tono grave con vibrato rapido irregular y ruido humedo modulado.
func _squelch(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var gurgle: float = sin(t * 70.0 + sin(t * 23.0) * 3.0)
		phase += lerpf(f0, f1, t) * (1.0 + 0.45 * gurgle) / float(MIX_RATE)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.18 + 0.14 * gurgle)
		out[i] = (sin(phase * TAU) * 0.6 + lp * (0.9 + 0.6 * gurgle)) * pow(1.0 - t, 1.3) * minf(1.0, t * 40.0) * amp
	return out


# Burbuja que revienta: seno corto con subida de tono.
func _pop(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += lerpf(f0, f1, t * t) / float(MIX_RATE)
		out[i] = sin(phase * TAU) * pow(1.0 - t, 1.6) * minf(1.0, float(i) / 24.0) * amp
	return out


# Succion: volumen y tono crecen hasta cortar en seco.
func _swell(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += f0 * pow(f1 / f0, t) / float(MIX_RATE)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.08 + 0.5 * t)
		out[i] = (sin(phase * TAU) * 0.6 + lp * 0.6) * t * t * minf(1.0, float(count - i) / 60.0) * amp
	return out


# Lamento espectral: triada desafinada con tremolo.
func _ghost(duration: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += lerpf(f0, f1, t) * (1.0 + 0.03 * sin(t * 48.0)) / float(MIX_RATE)
		var w: float = sin(phase * TAU) + 0.6 * sin(phase * TAU * 1.189) + 0.45 * sin(phase * TAU * 2.013)
		out[i] = w * 0.5 * sin(PI * pow(t, 0.6)) * (0.75 + 0.25 * sin(t * 90.0)) * amp
	return out


# Voces de coro: tres cantantes algo desafinados por nota, ataque suave y cola breve.
func _choir_voices(duration: float, freqs: Array, amp: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var g: float = amp / float(freqs.size() * 3)
	for f: float in freqs:
		for cents: float in [-5.0, 0.0, 6.0]:
			var step: float = f * pow(2.0, cents / 1200.0) * TAU / float(MIX_RATE)
			var phase: float = _rng.randf() * TAU
			var sway: float = _rng.randf() * TAU
			for i: int in range(count):
				var t: float = float(i) / float(MIX_RATE)
				phase += step * (1.0 + 0.003 * sin(sway + t * 33.0))
				out[i] += (sin(phase) + 0.28 * sin(phase * 2.0) + 0.08 * sin(phase * 3.0)) * g
	for i: int in range(count):
		var k: float = float(i) / float(count)
		out[i] *= smoothstep(0.0, 0.07, k) * pow(1.0 - k, 1.6)
	return out


# Parciales inarmonicos: metal, campanas, cristal, monedas.
func _metal(duration: float, partials: Array, amp: float, curve: float) -> PackedFloat32Array:
	var count: int = int(duration * MIX_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	for k: int in range(partials.size()):
		var step: float = float(partials[k]) * TAU / float(MIX_RATE)
		var g: float = amp / (1.0 + 0.5 * float(k))
		for i: int in range(count):
			var t: float = float(i) / float(count)
			out[i] += sin(step * float(i)) * pow(1.0 - t, curve + float(k) * 0.8) * g
	for i: int in range(mini(30, count)):
		out[i] *= float(i) / 30.0
	return out
