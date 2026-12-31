extends RefCounted
# Partituras de cada tema: datos que interpreta music_composer.gd.
#
# Patrones (un caracter = una semicorchea):
#   bateria : X golpe fuerte, x normal, o suave (en hat, O = abierto), . silencio
#   bajo    : r raiz, 5 quinta, 8 octava, 7 septima, - sostiene, . silencio
#   melodia : x nota nueva, - sostiene, . silencio (abarca 2 compases)
# Acordes: [semitonos sobre la tonica, tipo]. Uno por compas de la seccion.
# Para agregar un tema basta con otra entrada en THEMES.

const CHORDS: Dictionary = {
	"m": [0, 3, 7],
	"M": [0, 4, 7],
	"m7": [0, 3, 7, 10],
	"m9": [0, 3, 7, 10, 14],
	"m11": [0, 3, 10, 14, 17],
	"M7": [0, 4, 7, 11],
	"M9": [0, 4, 7, 11, 14],
	"M9#11": [0, 4, 11, 14, 18],
	"add9": [0, 4, 7, 14],
	"sus2": [0, 2, 7, 14],
	"sus4": [0, 5, 7, 12],
	"7b9": [0, 4, 10, 13],
	"9": [0, 4, 7, 10, 14],
	"dim7": [0, 3, 6, 9],
	"5": [0, 7, 12],
}

const THEMES: Dictionary = {
	# Portada: groove lento e hipnotico, sintes calidos desafinados.
	"title": {
		"bpm": 76.0, "root": 48, "scale": [0, 2, 3, 5, 7, 8, 10], "swing": 0.30, "lofi": true, "level": 1.0,
		"pad": {"wave": "saw", "detune": 0.0075, "cut": 900.0, "cut_end": 620.0, "attack": 0.35, "gain": 0.20, "duck": 0.45},
		"bass": {"wave": "square", "cut": 620.0, "cut_end": 190.0, "gain": 0.22},
		"arp": {"wave": "keys", "cut": 2600.0, "decay": 0.55, "gain": 0.38, "pattern": "x..x..x...x..x..", "order": [0, 2, 1, 3], "octave": 12, "send": 0.45},
		"lead": {"wave": "tri", "cut": 2400.0, "detune": 0.005, "gain": 0.26, "octave": 12, "send": 0.5, "vibrato": 0.006},
		"bell_gain": 0.18, "echo_steps": 3, "echo_feedback": 0.42,
		"drums": {
			"soft": {"kick": "X.........x.....", "rim": "....x.......x...", "hat": "..o...o...o...o."},
			"main": {"kick": "X......x..X.....", "snare": "....X.......X..o", "hat": "x.o.x.oox.o.x.O."},
		},
		"bassline": {"main": "r-----.r--5-.8-.", "sparse": "r---------......"},
		"melody": {
			"A": ["x--x--x-----....x--x--x---x-----", "x-----x-x-------x-----x-----x---"],
			"B": ["....x-x-x---x-------x-x-x-----..", "x---x---x--x--x-....x-x-x-------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m9"], [8, "M9"], [5, "m9"], [7, "7b9"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [8, "M9"], [5, "m9"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[3, "M9"], [10, "9"], [8, "M9"], [7, "sus4"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "B"},
			{"steps": 16, "chords": [[5, "m11"], [10, "9"], [0, "m9"], [7, "7b9"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [8, "M9"], [5, "m9"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
		],
	},
	# Bastion: taberna. Jiga lenta en 6/8 (12 semicorcheas por compas) con melodia escrita.
	# tunes: "grado+duracion" (e corchea, q negra, d negra con puntillo, h blanca con puntillo;
	#        "." silencio), un compas entre barras. lute: x nota de arpegio, s rasgueo, u rasgueo suave.
	"hub": {
		"bpm": 138.0, "root": 50, "scale": [0, 2, 4, 5, 7, 9, 11], "swing": 0.0, "lofi": false, "level": 0.95,
		"acoustic": true, "ambience": 0.030, "room": 0.30,
		"lilt": [0.0, 1.15, 2.28, 3.2, 4.12, 5.05],
		"pad": {"wave": "reed", "detune": 0.0045, "cut": 1700.0, "cut_end": 1500.0, "attack": 0.14, "gain": 0.12, "duck": 0.0},
		"bass": {"wave": "pluck", "gain": 0.50},
		"lute": {"gain": 0.36, "send": 0.35, "patterns": {
			"pick": "x.x.x.x.x.x.", "strum": "s...u.s...u.", "dance": "s.x.u.s.x.u."}},
		"voices": {
			"flute": {"gain": 0.20, "pan": 0.28, "octave": 12, "send": 0.55},
			"fiddle": {"gain": 0.22, "pan": -0.32, "octave": 0, "send": 0.45},
			"lute": {"gain": 0.62, "pan": -0.10, "octave": 0, "send": 0.45},
		},
		"echo_steps": 3, "echo_feedback": 0.22,
		"drums": {
			"soft": {"bodhran": "X.....o.....", "spoon": "....o.....o."},
			"main": {"bodhran": "X...o.x.o.o.", "tamb": "....x.....x.", "spoon": "o.o...o.o..."},
			"feast": {"bodhran": "X.o.o.X.o.x.", "tamb": "x.o.x.x.o.x.", "clap": "......x.....", "spoon": "..o.o...o.o."},
		},
		"bassline": {"sparse": "r-----5-----", "main": "r---..5---..", "walk": "r---r.5---8."},
		"tunes": {
			"A": "4q 2e 4q 5e|7q 5e 4d|5q 3e 3e 4e 5e|4d 1q 2e|5q 5e 7e 6e 5e|3q 5e 4q 3e|4q 2e 1q 2e|0q 2e 4d",
			"A2": "4q 2e 4q 5e|7q 5e 4d|8q 6e 3d|5q 4e 3q 5e|4q 2e 0e 1e 2e|3q 2e 1q 3e|1e 2e 3e 2q 1e|0h",
			"B": "7d 5q 7e|8q 6e 4d|9q 8e 7q 4e|5h|5e 6e 7e 5q 3e|4d 2d|3q 1e 3e 4e 5e|4h",
			"B2": "7d 5q 7e|8q 6e 4d|9q 8e 7q 5e|6q 4e 2d|7q 8e 9q 7e|7q 5e 4q 2e|1e 2e 3e 2q 1e|0h",
			"C": "2d 4d|3q 5e 6d|5q 4e 3d|4h|2d 5d|5q 4e 3q 1e|3q 2e 1q -1e|0h",
		},
		"sections": [
			{"steps": 12, "chords": [[0, "add9"], [10, "M"], [5, "add9"], [7, "sus4"]], "layers": ["lute"], "lute": "pick", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "M"], [0, "M"], [5, "M"], [7, "M"], [9, "m"], [5, "M"], [7, "M"], [0, "M"]], "layers": ["lute", "bass"], "lute": "strum", "drums": "soft", "bass": "main", "tune": "A", "voices": ["flute"]},
			{"steps": 12, "chords": [[0, "M"], [9, "m"], [10, "M"], [5, "M"], [0, "M"], [2, "m"], [7, "M"], [0, "M"]], "layers": ["lute", "bass"], "lute": "strum", "drums": "main", "bass": "main", "tune": "A2", "voices": ["flute"]},
			{"steps": 12, "chords": [[5, "M"], [7, "M"], [0, "M"], [9, "m"], [5, "M"], [0, "M"], [2, "m"], [7, "M"]], "layers": ["lute", "bass", "pad"], "lute": "dance", "drums": "main", "bass": "walk", "tune": "B", "voices": ["fiddle"]},
			{"steps": 12, "chords": [[5, "M"], [7, "M"], [9, "m"], [4, "m"], [5, "M"], [0, "M"], [7, "M"], [0, "M"]], "layers": ["lute", "bass", "pad"], "lute": "dance", "drums": "feast", "bass": "walk", "tune": "B2", "voices": ["fiddle", "flute"]},
			{"steps": 12, "chords": [[0, "add9"], [10, "M"], [5, "add9"], [0, "M"], [9, "m7"], [2, "m"], [7, "M"], [0, "M"]], "layers": ["lute"], "lute": "pick", "bass": "sparse", "tune": "C", "voices": ["lute"]},
			{"steps": 12, "chords": [[0, "M"], [0, "M"], [5, "M"], [7, "M"], [9, "m"], [5, "M"], [7, "M"], [0, "M"]], "layers": ["lute", "bass", "pad"], "lute": "dance", "drums": "main", "bass": "walk", "tune": "A", "voices": ["fiddle", "flute"]},
			{"steps": 12, "chords": [[0, "M"], [9, "m"], [10, "M"], [5, "M"], [0, "M"], [2, "m"], [7, "M"], [0, "M"]], "layers": ["lute", "bass", "pad"], "lute": "dance", "drums": "feast", "bass": "walk", "tune": "A2", "voices": ["flute", "fiddle"]},
		],
	},
	# Paramo de Esporas: synth-rock espacial, dorico, avance constante.
	"overworld": {
		"bpm": 112.0, "root": 50, "scale": [0, 2, 3, 5, 7, 9, 10], "swing": 0.0, "lofi": false, "level": 1.0,
		"pad": {"wave": "saw", "detune": 0.009, "cut": 700.0, "cut_end": 1900.0, "attack": 0.7, "gain": 0.17, "duck": 0.35},
		"bass": {"wave": "saw", "cut": 1100.0, "cut_end": 260.0, "gain": 0.18},
		"arp": {"wave": "saw", "cut": 3000.0, "decay": 0.22, "gain": 0.34, "pattern": "x.xx.xx.x.xx.xx.", "order": [0, 1, 2, 3, 1, 2], "octave": 12, "send": 0.5},
		"lead": {"wave": "saw", "cut": 2600.0, "detune": 0.006, "gain": 0.26, "octave": 12, "send": 0.55, "vibrato": 0.009},
		"bell_gain": 0.14, "echo_steps": 3, "echo_feedback": 0.48,
		"drums": {
			"soft": {"kick": "X.......X.......", "hat": "....x.......x..."},
			"main": {"kick": "X.....x.X..x....", "snare": "....X.......X...", "hat": "x.o.x.o.x.o.x.O."},
			"big": {"kick": "X..x..x.X..x..x.", "snare": "....X.......X..o", "hat": "x.x.O.x.x.x.O.x.", "tom": "..............x."},
		},
		"bassline": {"main": "r.rr.r8.r.rr.75.", "sparse": "r--------------."},
		"melody": {
			"A": ["x-------x-x-x---x-----------....", "x-----x-----x---x-----------x---"],
			"B": ["x---x---x-----x-x-------x-x-x---", "x-x-x-----x-x-----x-x-----------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "sus2"], [0, "m9"], [10, "add9"], [5, "add9"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [0, "m9"], [3, "M7"], [5, "add9"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 16, "chords": [[0, "m9"], [10, "add9"], [3, "M7"], [5, "add9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[8, "M9"], [10, "add9"], [0, "m7"], [7, "m7"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 14, "chords": [[0, "sus2"], [3, "M7"], [10, "sus2"], [5, "sus2"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [10, "add9"], [3, "M7"], [5, "add9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
		],
	},
	# Forja Cenicienta: 7/8 frigio, pesado y mecanico.
	"ashen_foundry": {
		"bpm": 124.0, "root": 45, "scale": [0, 1, 3, 5, 7, 8, 10], "swing": 0.0, "lofi": false, "level": 1.0,
		"pad": {"wave": "square", "detune": 0.010, "cut": 520.0, "cut_end": 1100.0, "attack": 0.25, "gain": 0.15, "duck": 0.5},
		"bass": {"wave": "saw", "cut": 1500.0, "cut_end": 220.0, "gain": 0.20},
		"arp": {"wave": "square", "cut": 1700.0, "decay": 0.14, "gain": 0.34, "pattern": "x.xx.x.x.xx.x.", "order": [0, 2, 1, 0, 3], "octave": 12, "send": 0.35},
		"lead": {"wave": "saw", "cut": 2200.0, "detune": 0.010, "gain": 0.26, "octave": 12, "send": 0.45, "vibrato": 0.007},
		"bell_gain": 0.16, "echo_steps": 2, "echo_feedback": 0.36,
		"drums": {
			"soft": {"kick": "X.......X.....", "tom": "....x.......x."},
			"main": {"kick": "X...x...X..x..", "snare": "......X.....X.", "hat": "x.x.x.x.x.x.x."},
			"big": {"kick": "X.xX....X.x...", "snare": "......X.....X.", "hat": "x.x.O.x.x.x.O.", "tom": "....x......x.x"},
		},
		"bassline": {"main": "r.r.8.r.r.5.7.", "sparse": "r-----r-------"},
		"melody": {
			"A": ["x-----x---x---x-----x-------", "x---x-x-------x---x-x-------"],
			"B": ["x-x-x---x-x---x-x-x---------", "x-----x-x-----x-----x-x---.."],
		},
		"sections": [
			{"steps": 14, "chords": [[0, "5"], [0, "m"], [1, "M7"], [0, "m"]], "layers": ["pad", "bass"], "drums": "soft", "bass": "sparse"},
			{"steps": 14, "chords": [[0, "m7"], [0, "m7"], [1, "M7"], [10, "m7"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 14, "chords": [[0, "m7"], [8, "M7"], [1, "M7"], [10, "m7"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 14, "chords": [[5, "m7"], [8, "M7"], [3, "M"], [1, "M7"]], "layers": ["pad", "bass", "lead"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 14, "chords": [[8, "M7"], [8, "M7"], [1, "M9#11"], [1, "M9#11"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 14, "chords": [[0, "m7"], [0, "m7"], [3, "M"], [1, "M7"]], "layers": ["pad", "bass", "arp"], "drums": "big", "bass": "main"},
			{"steps": 14, "chords": [[0, "m7"], [8, "M7"], [1, "M7"], [10, "m7"]], "layers": ["pad", "bass", "arp", "lead", "bell"], "drums": "big", "bass": "main", "melody": "A"},
		],
	},
	# Paramo Cristalino: 6/8 lidio, campanas y mucho aire.
	"crystal_glacier": {
		"bpm": 96.0, "root": 52, "scale": [0, 2, 4, 6, 7, 9, 11], "swing": 0.0, "lofi": false, "level": 1.0,
		"pad": {"wave": "tri", "detune": 0.007, "cut": 2400.0, "cut_end": 1500.0, "attack": 0.9, "gain": 0.23, "duck": 0.15},
		"bass": {"wave": "tri", "cut": 700.0, "cut_end": 260.0, "gain": 0.20},
		"arp": {"wave": "bell", "cut": 5000.0, "decay": 0.60, "gain": 0.34, "pattern": "x.x.xx.x.x.x", "order": [0, 2, 3, 1, 4, 2], "octave": 12, "send": 0.6},
		"lead": {"wave": "sine", "cut": 4000.0, "detune": 0.004, "gain": 0.29, "octave": 12, "send": 0.6, "vibrato": 0.008},
		"bell_gain": 0.18, "echo_steps": 3, "echo_feedback": 0.52,
		"drums": {
			"soft": {"kick": "X...........", "hat": "......x....."},
			"main": {"kick": "X....x......", "rim": "......X.....", "hat": "x.oo.ox.oo.o"},
			"big": {"kick": "X....xX..x..", "snare": "......X.....", "hat": "x.oO.ox.oO.o"},
		},
		"bassline": {"main": "r--..85-....", "sparse": "r-----------"},
		"melody": {
			"A": ["x-----x---x-x-----------", "x---x-x-----x-----x-----"],
			"B": ["x-x---x-x---x-x---------", "x-----x-x-x-x-----------"],
		},
		"sections": [
			{"steps": 12, "chords": [[0, "M9"], [0, "M9"], [2, "add9"], [2, "add9"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "M9"], [2, "add9"], [9, "m7"], [7, "M9"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 12, "chords": [[0, "M9#11"], [2, "add9"], [9, "m7"], [7, "M9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 12, "chords": [[4, "m7"], [11, "m7"], [9, "m9"], [2, "sus2"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 12, "chords": [[9, "m9"], [9, "m9"], [7, "M9"], [2, "sus2"]], "layers": ["pad", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[4, "m7"], [2, "add9"], [9, "m9"], [7, "M9"]], "layers": ["pad", "bass", "arp", "bell"], "drums": "main", "bass": "main"},
			{"steps": 12, "chords": [[0, "M9#11"], [2, "add9"], [9, "m7"], [7, "M9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
		],
	},
	# Cienaga Voltaica: dub pantanoso a medio tiempo, dorico con cuarta aumentada y ecos largos.
	"volt_marsh": {
		"bpm": 88.0, "root": 43, "scale": [0, 2, 3, 6, 7, 9, 10], "swing": 0.22, "lofi": false, "level": 1.0,
		"pad": {"wave": "organ", "detune": 0.006, "cut": 800.0, "cut_end": 1700.0, "attack": 0.45, "gain": 0.16, "duck": 0.4},
		"bass": {"wave": "tri", "cut": 900.0, "cut_end": 180.0, "gain": 0.27},
		"arp": {"wave": "square", "cut": 2600.0, "decay": 0.10, "gain": 0.34, "pattern": "...x..x....x.xx.", "order": [2, 0, 3, 1, 2], "octave": 12, "send": 0.75},
		"lead": {"wave": "tri", "cut": 3000.0, "detune": 0.006, "gain": 0.30, "octave": 12, "send": 0.6, "vibrato": 0.014},
		"bell_gain": 0.12, "echo_steps": 3, "echo_feedback": 0.56,
		"drums": {
			"soft": {"kick": "X.........o.....", "rim": "........x......."},
			"main": {"kick": "X......o..x.....", "snare": "........X.......", "hat": "o.x.o.x.o.x.o.xx", "rim": "...x........x..."},
			"big": {"kick": "X..x...o..x..x..", "snare": "........X......o", "hat": "x.xxo.x.x.xxo.O.", "tom": ".....x........x.", "rim": "...x........x..."},
		},
		"bassline": {"main": "r--.r.5-..8-r-5.", "sparse": "r-----------5---"},
		"melody": {
			"A": ["x--x--x-----x---x--x--x---------", "..x-x---x-----x-..x-x---x-------"],
			"B": ["x-----x-x-x-----x-----x---x-----", "x--x--x--x--x---....x--x--x-----"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m7"], [0, "m7"], [2, "M"], [0, "m7"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [2, "M"], [0, "m9"], [3, "M7"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 16, "chords": [[0, "m9"], [2, "M"], [7, "m"], [3, "M7"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[3, "M7"], [2, "M"], [9, "dim7"], [7, "m"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 16, "chords": [[0, "5"], [0, "5"], [9, "dim7"], [2, "M"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [2, "M"], [7, "m"], [3, "M7"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
		],
	},
	# Osario Mecanico: vals de caja de musica, menor hungaro, con tictac y huesos por bateria.
	"bone_clockwork": {
		"bpm": 126.0, "root": 42, "scale": [0, 2, 3, 6, 7, 8, 11], "swing": 0.0, "lofi": false, "level": 1.0,
		"acoustic": true, "room": 0.34,
		"pad": {"wave": "reed", "detune": 0.007, "cut": 1500.0, "cut_end": 1100.0, "attack": 0.10, "gain": 0.13, "duck": 0.1},
		"bass": {"wave": "pluck", "gain": 0.52},
		"arp": {"wave": "bell", "cut": 6000.0, "decay": 0.30, "gain": 0.32, "pattern": "x.x.x.x.x.x.", "order": [0, 2, 1, 3, 2, 1], "octave": 24, "send": 0.4},
		"lead": {"wave": "fiddle", "cut": 3200.0, "detune": 0.004, "gain": 0.24, "octave": 12, "send": 0.45, "vibrato": 0.011},
		"bell_gain": 0.16, "echo_steps": 4, "echo_feedback": 0.28,
		"drums": {
			"soft": {"rim": "x.....o.....", "spoon": "...o.....o.."},
			"main": {"bodhran": "X...o...o...", "rim": "o.......x...", "spoon": "x.o.x.o.x.o."},
			"big": {"bodhran": "X...x...x.o.", "rim": "o...x...x...", "spoon": "x.oxx.oxx.ox", "tamb": "....x...x..."},
		},
		"bassline": {"main": "r---5...5...", "walk": "r---5---8---", "sparse": "r-----------"},
		"melody": {
			"A": ["x---x---x---x-------x---", "x-----x-x---x---x-------"],
			"B": ["x-x-x-x-x---x-x-x-------", "x---x-x-x-x-x-------x---"],
		},
		"sections": [
			{"steps": 12, "chords": [[0, "m"], [0, "m"], [8, "M7"], [8, "M7"], [0, "m"], [0, "m"], [7, "M"], [7, "M"]], "layers": ["arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "m"], [0, "m"], [8, "M7"], [7, "M"], [0, "m"], [11, "m"], [7, "M"], [0, "m"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 12, "chords": [[8, "M7"], [8, "M7"], [0, "m"], [0, "m"], [11, "m"], [11, "m"], [7, "M"], [7, "M7"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "walk", "melody": "B"},
			{"steps": 12, "chords": [[0, "5"], [0, "5"], [11, "m"], [11, "m"], [8, "M"], [8, "M"], [7, "M7"], [7, "M"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "m"], [0, "m"], [8, "M7"], [7, "M"], [0, "m"], [11, "m"], [7, "M"], [0, "m"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "walk", "melody": "A"},
		],
	},
	# Catedral de la Bobina Oscura: 5/4 menor armonico, solemne y electrico.
	"dungeon_boss": {
		"bpm": 104.0, "root": 47, "scale": [0, 2, 3, 5, 7, 8, 11], "swing": 0.0, "lofi": false, "level": 1.0,
		"pad": {"wave": "organ", "detune": 0.004, "cut": 2600.0, "cut_end": 1900.0, "attack": 0.12, "gain": 0.19, "duck": 0.3},
		"bass": {"wave": "square", "cut": 800.0, "cut_end": 200.0, "gain": 0.18},
		"arp": {"wave": "square", "cut": 2300.0, "decay": 0.20, "gain": 0.29, "pattern": "x.x.x.x.x.x.x.x.x.x.", "order": [0, 1, 2, 3, 2, 1, 2, 1], "octave": 12, "send": 0.5},
		"lead": {"wave": "saw", "cut": 1700.0, "detune": 0.007, "gain": 0.26, "octave": 12, "send": 0.55, "vibrato": 0.010},
		"bell_gain": 0.22, "echo_steps": 5, "echo_feedback": 0.40,
		"drums": {
			"soft": {"kick": "X.........X.........", "tom": "................x.x."},
			"main": {"kick": "X.....x...X...x.....", "snare": "........X.......X...", "hat": "x.o.x.o.x.o.x.o.x.o."},
			"big": {"kick": "X.....x...X.x.x.....", "snare": "........X.......X..o", "hat": "x.x.O.x.x.x.O.x.x.x.", "tom": "..................xx"},
		},
		"bassline": {"main": "r--r..8.r-r-..5-7-5-", "sparse": "r-------------------"},
		"melody": {
			"A": ["x-------x---x---x---x-------x-------x---", "x-----x-x-------x---x-----------x-------"],
			"B": ["x---x---x-------x---x---x---x-----------", "x-x-x-------x---x---x-x-x---------------"],
		},
		"sections": [
			{"steps": 20, "chords": [[0, "m"], [8, "M7"], [5, "m7"], [7, "7b9"]], "layers": ["pad", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 20, "chords": [[0, "m9"], [8, "M7"], [5, "m7"], [7, "7b9"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 20, "chords": [[0, "m9"], [8, "M7"], [5, "m7"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 20, "chords": [[5, "m7"], [2, "dim7"], [3, "M"], [7, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 20, "chords": [[8, "M7"], [5, "m7"], [2, "dim7"], [7, "sus4"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Combate de jefe: rapido, con seccion B en 7/8.
	"boss": {
		"bpm": 148.0, "root": 48, "scale": [0, 2, 3, 5, 7, 8, 11], "swing": 0.0, "lofi": false, "level": 1.0,
		"pad": {"wave": "saw", "detune": 0.011, "cut": 1100.0, "cut_end": 2200.0, "attack": 0.06, "gain": 0.15, "duck": 0.55},
		"bass": {"wave": "saw", "cut": 2200.0, "cut_end": 320.0, "gain": 0.19},
		"arp": {"wave": "square", "cut": 3200.0, "decay": 0.12, "gain": 0.29, "pattern": "xxxxxxxxxxxxxxxx", "order": [0, 1, 2, 3, 2, 1], "octave": 12, "send": 0.3},
		"lead": {"wave": "saw", "cut": 3200.0, "detune": 0.009, "gain": 0.28, "octave": 12, "send": 0.4, "vibrato": 0.010},
		"bell_gain": 0.16, "echo_steps": 3, "echo_feedback": 0.34,
		"drums": {
			"main": {"kick": "X..xX...X..xX...", "snare": "....X.......X...", "hat": "x.x.x.x.x.x.x.x."},
			"big": {"kick": "X.x.X.x.X.x.X.xx", "snare": "....X..o....X.oo", "hat": "x.O.x.O.x.O.x.O.", "tom": "..............xx"},
			"seven": {"kick": "X.x...X.x.X...", "snare": "....X.......X.", "hat": "x.x.x.x.x.x.O."},
			"half": {"kick": "X.........x.....", "snare": "........X.......", "tom": "............x.xx", "hat": "x...x...x...x..."},
		},
		"bassline": {"main": "r.rrr.rr8.rrr.75", "seven": "r.rr8.r.rr5.7.", "sparse": "r-------r-----5-"},
		"melody": {
			"A": ["x---x---x-x-x---x-----x-x-------", "x-----x-----x---x---x---x-------"],
			"B": ["x-x-x---x-x---x-x-x---------", "x---x-x---x---x-------x-----"],
			"C": ["x-------x-------x-----x-x-------", "x---------x---x-x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m"], [0, "m"], [8, "M7"], [7, "M"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 16, "chords": [[0, "m"], [8, "M7"], [5, "m7"], [7, "M"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[0, "m"], [3, "M"], [8, "M7"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
			{"steps": 14, "chords": [[5, "m7"], [8, "M7"], [3, "M"], [7, "M"]], "layers": ["pad", "bass", "arp"], "drums": "seven", "bass": "seven"},
			{"steps": 14, "chords": [[5, "m7"], [8, "M7"], [2, "dim7"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "seven", "bass": "seven", "melody": "B"},
			{"steps": 16, "chords": [[8, "M7"], [10, "M"], [0, "m9"], [7, "sus4"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "half", "bass": "sparse", "melody": "C"},
			{"steps": 16, "chords": [[8, "M7"], [5, "m7"], [2, "dim7"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "bell"], "drums": "main", "bass": "main"},
			{"steps": 16, "chords": [[0, "m"], [8, "M7"], [5, "m7"], [7, "M"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
		],
	},
	# Cumbre de los Refrigeradores: forja enfriada por ventisca, menor eolico con rozes frigios y campanas heladas.
	"ashfrost_pass": {
		"bpm": 92.0, "root": 45, "scale": [0, 2, 3, 5, 7, 8, 10], "swing": 0.0, "lofi": false, "level": 1.0,
		"room": 0.36,
		"pad": {"wave": "saw", "detune": 0.0085, "cut": 650.0, "cut_end": 1350.0, "attack": 0.65, "gain": 0.18, "duck": 0.30},
		"bass": {"wave": "saw", "cut": 980.0, "cut_end": 220.0, "gain": 0.20},
		"arp": {"wave": "bell", "cut": 4400.0, "decay": 0.48, "gain": 0.33, "pattern": "x...x.x...x.x...", "order": [0, 2, 1, 3, 2], "octave": 12, "send": 0.58},
		"lead": {"wave": "tri", "cut": 2400.0, "detune": 0.006, "gain": 0.27, "octave": 12, "send": 0.55, "vibrato": 0.008},
		"bell_gain": 0.18, "echo_steps": 3, "echo_feedback": 0.48,
		"drums": {
			"soft": {"kick": "X.......o.......", "rim": "....x.......x...", "hat": "..o...o...o...o."},
			"main": {"kick": "X.....x.X.......", "snare": "........X.......", "rim": "....x.......x...", "hat": "x.o.x.o.x.o.x.O."},
			"big": {"kick": "X...x...X..x..x.", "snare": "....X.......X...", "tom": ".............xx.", "hat": "x.o.O.o.x.o.O.o."},
		},
		"bassline": {"sparse": "r-----------5---", "main": "r---r.5-r---7-5."},
		"melody": {
			"A": ["x-------x---x---x---------......", "x-----x---x-x-------x-----------"],
			"B": ["x---x---x-----x-x-------x---x---", "x-----x-x---x-------x-----------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m9"], [0, "m9"], [8, "M7"], [1, "M7"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [8, "M7"], [5, "m7"], [7, "sus4"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[3, "M9"], [1, "M7"], [5, "m9"], [7, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 16, "chords": [[0, "m9"], [8, "M7"], [1, "M7"], [0, "5"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
		],
	},
	# Vias Anegadas: traqueteo ferroviario hundido, dorico oscuro con ecos acuosos y violin gastado.
	"drowned_rails": {
		"bpm": 98.0, "root": 43, "scale": [0, 2, 3, 5, 7, 9, 10], "swing": 0.14, "lofi": false, "level": 1.0,
		"room": 0.38,
		"pad": {"wave": "organ", "detune": 0.006, "cut": 920.0, "cut_end": 1520.0, "attack": 0.42, "gain": 0.15, "duck": 0.30},
		"bass": {"wave": "pluck", "gain": 0.50},
		"arp": {"wave": "keys", "cut": 2500.0, "decay": 0.30, "gain": 0.35, "pattern": "x..x..x.x..x....", "order": [0, 1, 2, 3, 2], "octave": 12, "send": 0.62},
		"lead": {"wave": "fiddle", "cut": 2800.0, "detune": 0.005, "gain": 0.25, "octave": 12, "send": 0.52, "vibrato": 0.011},
		"bell_gain": 0.14, "echo_steps": 3, "echo_feedback": 0.46,
		"drums": {
			"soft": {"bodhran": "X.......o.......", "rim": "....x.......x...", "spoon": "..o...o...o...o."},
			"main": {"bodhran": "X..o..x.X..o....", "rim": "....X.......X...", "spoon": "x.o.x.o.x.o.x.o.", "hat": "......o.......o."},
			"big": {"bodhran": "X..x..x.X..x..o.", "snare": "....X.......X...", "rim": "..x.......x.....", "spoon": "x.oxx.o.x.oxx.o."},
		},
		"bassline": {"sparse": "r-------5-------", "main": "r---r.5-..7-r.5."},
		"melody": {
			"A": ["x---x---x-----..x---x-x---------", "x-----x---x-x---x---------......"],
			"B": ["x-x---x---x-----x---x---x-------", "x-----x-x---x-x-x-----------...."],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m7"], [0, "m7"], [5, "m7"], [2, "m"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [5, "m7"], [10, "M7"], [7, "m7"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[3, "M7"], [9, "dim7"], [5, "m7"], [7, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "main", "melody": "B"},
			{"steps": 16, "chords": [[0, "m9"], [5, "m7"], [2, "m"], [0, "5"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
		],
	},
	# Caverna (respaldo generico): grave, espaciado, inquietante, con eco largo y gotas de galeria.
	"cave": {
		"bpm": 68.0, "root": 38, "scale": [0, 1, 3, 5, 7, 8, 10], "swing": 0.0, "lofi": false, "level": 0.92,
		"room": 0.54, "cave_ambience": 0.042,
		"pad": {"wave": "tri", "detune": 0.009, "cut": 780.0, "cut_end": 460.0, "attack": 1.1, "gain": 0.22, "duck": 0.15},
		"bass": {"wave": "tri", "cut": 520.0, "cut_end": 160.0, "gain": 0.26},
		"arp": {"wave": "bell", "cut": 3200.0, "decay": 0.65, "gain": 0.26, "pattern": "x.........x.....", "order": [0, 2, 1, 3], "octave": 12, "send": 0.78},
		"lead": {"wave": "sine", "cut": 2200.0, "detune": 0.005, "gain": 0.24, "octave": 12, "send": 0.75, "vibrato": 0.009},
		"bell_gain": 0.16, "echo_steps": 6, "echo_feedback": 0.55,
		"drums": {
			"soft": {"bodhran": "X...............", "rim": "..........o....."},
			"main": {"bodhran": "X.........o.....", "rim": "......o.......o."},
		},
		"bassline": {"sparse": "r---------------", "main": "r---------..5---"},
		"melody": {
			"A": ["x-------........x-----x---------", "....x-------....x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "5"], [1, "M7"], [0, "m"]], "layers": ["pad"], "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m"], [8, "M7"], [1, "M7"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[5, "m7"], [1, "M7"], [0, "m"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[0, "5"], [8, "M7"], [0, "m"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Gruta de Esporas: dorico humedo, teclas apagadas y flauta lejana.
	"cave_overworld": {
		"bpm": 70.0, "root": 38, "scale": [0, 2, 3, 5, 7, 9, 10], "swing": 0.0, "lofi": false, "level": 0.92,
		"room": 0.52, "cave_ambience": 0.044,
		"pad": {"wave": "tri", "detune": 0.0085, "cut": 920.0, "cut_end": 540.0, "attack": 1.0, "gain": 0.21, "duck": 0.15},
		"bass": {"wave": "tri", "cut": 560.0, "cut_end": 170.0, "gain": 0.25},
		"arp": {"wave": "keys", "cut": 2400.0, "decay": 0.58, "gain": 0.30, "pattern": "x.....x.....x...", "order": [0, 2, 3, 1], "octave": 12, "send": 0.76},
		"lead": {"wave": "flute", "cut": 2400.0, "detune": 0.004, "gain": 0.24, "octave": 12, "send": 0.72, "vibrato": 0.008},
		"bell_gain": 0.14, "echo_steps": 6, "echo_feedback": 0.54,
		"drums": {
			"soft": {"bodhran": "X...............", "rim": "........o......."},
			"main": {"bodhran": "X.........o.....", "rim": "....o.......o..."},
		},
		"bassline": {"sparse": "r---------------", "main": "r-------..5-----"},
		"melody": {
			"A": ["x---------..x---x-----------....", "....x---x-------x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m9"], [10, "sus2"], [0, "m7"]], "layers": ["pad", "arp"], "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [3, "M7"], [5, "m7"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[5, "m7"], [10, "add9"], [0, "m9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[8, "M7"], [5, "sus2"], [0, "5"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Galerias de Escoria: frigio profundo, golpes sordos de mina y ecos metalicos.
	"cave_ashen_foundry": {
		"bpm": 68.0, "root": 36, "scale": [0, 1, 3, 5, 7, 8, 10], "swing": 0.0, "lofi": false, "level": 0.94,
		"room": 0.50, "cave_ambience": 0.038,
		"pad": {"wave": "saw", "detune": 0.010, "cut": 500.0, "cut_end": 320.0, "attack": 0.95, "gain": 0.18, "duck": 0.25},
		"bass": {"wave": "saw", "cut": 680.0, "cut_end": 160.0, "gain": 0.23},
		"arp": {"wave": "square", "cut": 1400.0, "decay": 0.24, "gain": 0.25, "pattern": "x.......x...x...", "order": [0, 1, 2, 0], "octave": 12, "send": 0.72},
		"lead": {"wave": "saw", "cut": 1350.0, "detune": 0.008, "gain": 0.22, "octave": 12, "send": 0.68, "vibrato": 0.007},
		"bell_gain": 0.16, "echo_steps": 5, "echo_feedback": 0.52,
		"drums": {
			"soft": {"tom": "X...............", "rim": "..........o....."},
			"main": {"kick": "X...............", "tom": "........x.......", "rim": "....o.......o..."},
		},
		"bassline": {"sparse": "r---------------", "main": "r-------r---5---"},
		"melody": {
			"A": ["x-------....x---x-----------....", "x-----x---------x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "5"], [1, "M7"], [0, "5"]], "layers": ["pad"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m"], [1, "M7"], [8, "M7"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "main"},
			{"steps": 16, "chords": [[0, "m7"], [1, "M7"], [10, "m7"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[8, "M7"], [1, "M7"], [0, "5"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Sima Cristalina: cristal hueco, campanas agudas lejanas y reverberacion fria.
	"cave_crystal_glacier": {
		"bpm": 66.0, "root": 40, "scale": [0, 2, 3, 6, 7, 9, 11], "swing": 0.0, "lofi": false, "level": 0.92,
		"room": 0.58, "cave_ambience": 0.040,
		"pad": {"wave": "tri", "detune": 0.007, "cut": 1350.0, "cut_end": 780.0, "attack": 1.2, "gain": 0.22, "duck": 0.10},
		"bass": {"wave": "tri", "cut": 500.0, "cut_end": 180.0, "gain": 0.22},
		"arp": {"wave": "bell", "cut": 4800.0, "decay": 0.72, "gain": 0.28, "pattern": "x.........x.....", "order": [0, 2, 3, 1], "octave": 24, "send": 0.82},
		"lead": {"wave": "sine", "cut": 3200.0, "detune": 0.004, "gain": 0.26, "octave": 12, "send": 0.78, "vibrato": 0.007},
		"bell_gain": 0.20, "echo_steps": 6, "echo_feedback": 0.58,
		"drums": {
			"soft": {"rim": "............o..."},
			"main": {"bodhran": "X...............", "rim": "......o.....o..."},
		},
		"bassline": {"sparse": "r---------------", "main": "r---------..8---"},
		"melody": {
			"A": ["x-----------x---x---------------", "....x-----x-----x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m9"], [0, "m9"], [7, "sus2"]], "layers": ["pad", "arp"], "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [9, "m7"], [7, "M9"]], "layers": ["pad", "bass", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[4, "m7"], [9, "m9"], [0, "m9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[7, "sus2"], [2, "sus2"], [0, "5"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Sumidero Voltaico: dub subterraneo muy lento, gotas y zumbido electrico sordo.
	"cave_volt_marsh": {
		"bpm": 70.0, "root": 39, "scale": [0, 2, 3, 6, 7, 9, 10], "swing": 0.18, "lofi": false, "level": 0.94,
		"room": 0.54, "cave_ambience": 0.048,
		"pad": {"wave": "organ", "detune": 0.007, "cut": 680.0, "cut_end": 420.0, "attack": 0.85, "gain": 0.18, "duck": 0.25},
		"bass": {"wave": "tri", "cut": 620.0, "cut_end": 160.0, "gain": 0.28},
		"arp": {"wave": "square", "cut": 1900.0, "decay": 0.12, "gain": 0.26, "pattern": "....x.......x...", "order": [2, 0, 3, 1], "octave": 12, "send": 0.82},
		"lead": {"wave": "tri", "cut": 2100.0, "detune": 0.006, "gain": 0.26, "octave": 12, "send": 0.74, "vibrato": 0.012},
		"bell_gain": 0.12, "echo_steps": 6, "echo_feedback": 0.58,
		"drums": {
			"soft": {"kick": "X...............", "rim": "........o......."},
			"main": {"kick": "X.........o.....", "rim": "....o.......x..."},
		},
		"bassline": {"sparse": "r---------------", "main": "r-----..5-..r---"},
		"melody": {
			"A": ["..x-----x-------..x-------------", "x-----x-----....x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m7"], [0, "m7"], [2, "M"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [3, "M7"], [9, "dim7"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "main"},
			{"steps": 16, "chords": [[0, "m9"], [7, "m"], [2, "M"]], "layers": ["pad", "bass", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[9, "dim7"], [2, "M"], [0, "5"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Fosa del Osario: cuerda pulsada seca, tictac lejano en la oscuridad y menor hungaro.
	"cave_bone_clockwork": {
		"bpm": 72.0, "root": 42, "scale": [0, 2, 3, 6, 7, 8, 11], "swing": 0.0, "lofi": false, "level": 0.94,
		"acoustic": true, "room": 0.52, "cave_ambience": 0.036,
		"pad": {"wave": "reed", "detune": 0.007, "cut": 1050.0, "cut_end": 680.0, "attack": 0.40, "gain": 0.14, "duck": 0.10},
		"bass": {"wave": "pluck", "gain": 0.50},
		"arp": {"wave": "bell", "cut": 4600.0, "decay": 0.34, "gain": 0.28, "pattern": "x.......x...x...", "order": [0, 2, 1, 3], "octave": 24, "send": 0.65},
		"lead": {"wave": "fiddle", "cut": 2400.0, "detune": 0.005, "gain": 0.22, "octave": 12, "send": 0.68, "vibrato": 0.011},
		"bell_gain": 0.15, "echo_steps": 6, "echo_feedback": 0.45,
		"drums": {
			"soft": {"spoon": "x.......o......."},
			"main": {"bodhran": "X...............", "rim": "........o.......", "spoon": "x...o...x...o..."},
		},
		"bassline": {"sparse": "r---------------", "main": "r-------5-------"},
		"melody": {
			"A": ["x-------x---x---x---------------", "....x---x-------x---------------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m"], [8, "M7"], [7, "M"]], "layers": ["arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m"], [11, "m"], [8, "M7"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "main"},
			{"steps": 16, "chords": [[0, "m"], [8, "M7"], [7, "M7"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[11, "m"], [7, "M"], [0, "5"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Cripta de la Bobina: organo sepulcral, menor armonico y tañidos lentos.
	"cave_dungeon_boss": {
		"bpm": 66.0, "root": 35, "scale": [0, 2, 3, 5, 7, 8, 11], "swing": 0.0, "lofi": false, "level": 0.94,
		"room": 0.58, "cave_ambience": 0.040,
		"pad": {"wave": "organ", "detune": 0.005, "cut": 1400.0, "cut_end": 780.0, "attack": 0.65, "gain": 0.21, "duck": 0.20},
		"bass": {"wave": "square", "cut": 540.0, "cut_end": 160.0, "gain": 0.22},
		"arp": {"wave": "bell", "cut": 3600.0, "decay": 0.55, "gain": 0.26, "pattern": "x.........x.....", "order": [0, 2, 1, 3], "octave": 12, "send": 0.78},
		"lead": {"wave": "saw", "cut": 1450.0, "detune": 0.007, "gain": 0.23, "octave": 12, "send": 0.72, "vibrato": 0.010},
		"bell_gain": 0.22, "echo_steps": 6, "echo_feedback": 0.54,
		"drums": {
			"soft": {"tom": "X..............."},
			"main": {"kick": "X...............", "tom": "..........o.....", "rim": "......o........."},
		},
		"bassline": {"sparse": "r---------------", "main": "r---------..7---"},
		"melody": {
			"A": ["x---------..x---x---------------", "x-----x---------x-----------...."],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m"], [8, "M7"], [7, "7b9"]], "layers": ["pad", "bell"], "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [5, "m7"], [2, "dim7"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "main"},
			{"steps": 16, "chords": [[8, "M7"], [2, "dim7"], [7, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[5, "m7"], [7, "sus4"], [0, "m"]], "layers": ["pad", "bell"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Dunas de Vidrio: caravana lenta, modo frigio mayor, caña al frente y vidrio que tintinea.
	"glass_dunes": {
		"bpm": 100.0, "root": 38, "scale": [0, 1, 4, 5, 7, 8, 10], "swing": 0.10, "lofi": false, "level": 1.0,
		"room": 0.34,
		"pad": {"wave": "saw", "detune": 0.006, "cut": 780.0, "cut_end": 1250.0, "attack": 0.55, "gain": 0.15, "duck": 0.28},
		"bass": {"wave": "pluck", "gain": 0.56},
		"arp": {"wave": "bell", "cut": 5200.0, "decay": 0.30, "gain": 0.26, "pattern": "x..x..x.....x.x.", "order": [0, 2, 1, 2, 3], "octave": 24, "send": 0.60},
		"lead": {"wave": "reed", "cut": 2600.0, "detune": 0.004, "gain": 0.27, "octave": 12, "send": 0.46, "vibrato": 0.013},
		"bell_gain": 0.15, "echo_steps": 3, "echo_feedback": 0.44,
		"drums": {
			"soft": {"bodhran": "X.....o.X.......", "spoon": "..x...x...x...x."},
			"main": {"bodhran": "X..x..o.X...x...", "rim": "......X.....X..o", "spoon": "x.xxx.xxx.xxx.xx"},
			"big": {"bodhran": "X..x..x.X..xx.x.", "kick": "X.......X.......", "rim": "......X.....X.X.", "tom": "..............xx", "spoon": "x.xxx.xxx.xxx.xx"},
		},
		"bassline": {"sparse": "r-----5-r-------", "main": "r--r..5-r---8-5.", "run": "r-r-5-r-8-5-r-5-"},
		"melody": {
			"A": ["x-----x-x-x-----x---x-----------", "x---x-x-----x---x-x-x---------.."],
			"B": ["x-x-x-x---x-----x-x-x-----------", "..x-x---x-x-x---x---------x-----"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "5"], [0, "5"], [1, "M"], [0, "M"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "M"], [1, "M"], [10, "m"], [0, "M"]], "layers": ["bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[5, "m"], [1, "M7"], [10, "m7"], [0, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "run", "melody": "B"},
			{"steps": 16, "chords": [[0, "5"], [1, "M7"], [0, "5"], [10, "m"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "M"], [1, "M"], [5, "m"], [0, "M"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "run", "melody": "A"},
		],
	},
	# Colmena de Ámbar: zumbido obrero, lidio con séptima menor, bajo pegajoso que nunca descansa.
	"amber_hive": {
		"bpm": 118.0, "root": 41, "scale": [0, 2, 4, 6, 7, 9, 10], "swing": 0.22, "lofi": false, "level": 0.98,
		"room": 0.24,
		"pad": {"wave": "saw", "detune": 0.013, "cut": 520.0, "cut_end": 1500.0, "attack": 0.30, "gain": 0.17, "duck": 0.50},
		"bass": {"wave": "saw", "cut": 720.0, "cut_end": 210.0, "gain": 0.23},
		"arp": {"wave": "organ", "cut": 2300.0, "decay": 0.14, "gain": 0.27, "pattern": "xx.xx.xxx.xx.xx.", "order": [0, 1, 2, 1, 3, 2], "octave": 12, "send": 0.24},
		"lead": {"wave": "square", "cut": 1900.0, "detune": 0.006, "gain": 0.17, "octave": 12, "send": 0.38, "vibrato": 0.009},
		"bell_gain": 0.12, "echo_steps": 3, "echo_feedback": 0.32,
		"drums": {
			"soft": {"kick": "X.......X.......", "spoon": "x.xxx.xxx.xxx.xx"},
			"main": {"kick": "X...X...X...X...", "snare": "....x.......x...", "hat": "..x...x...x...xO", "spoon": "x..x..x...x..x.."},
			"big": {"kick": "X...X..xX...X.x.", "snare": "....X.......X..o", "tom": "......x..x....x.", "hat": "x.O.x.O.x.O.x.O."},
		},
		"bassline": {"sparse": "r-----r-----5---", "main": "r.rr.r5.r.rr.7r.", "run": "r.8.r.7.r.8.5.7."},
		"melody": {
			"A": ["x-x-..x-x-..x---x-x-..x---------", "x-x-..x-x-..x-x-x---x-----......"],
			"B": ["x---x---x-x-x---......x-x-x-----", "x-x-x---x---x-x-x-----------...."],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "9"], [0, "9"], [2, "M"], [0, "9"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "9"], [2, "M"], [10, "M7"], [0, "9"]], "layers": ["bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[9, "m7"], [2, "M"], [7, "m7"], [0, "9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "run", "melody": "B"},
			{"steps": 16, "chords": [[10, "M9#11"], [9, "m7"], [2, "M"], [2, "M"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "9"], [2, "M"], [10, "M7"], [2, "M"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "main", "melody": "A"},
		],
	},
	# Archivo sin Fondo: vals de biblioteca a oscuras. Tres por cuatro, teclas y un reloj que cuenta mal.
	"endless_archive": {
		"bpm": 88.0, "root": 40, "scale": [0, 2, 3, 5, 7, 8, 11], "swing": 0.0, "lofi": true, "level": 1.0,
		"room": 0.46,
		"pad": {"wave": "organ", "detune": 0.005, "cut": 860.0, "cut_end": 620.0, "attack": 0.45, "gain": 0.16, "duck": 0.12},
		"bass": {"wave": "pluck", "gain": 0.54},
		"arp": {"wave": "keys", "cut": 3000.0, "decay": 0.42, "gain": 0.36, "pattern": "x...x.x.x.x.", "order": [0, 2, 3, 1, 3], "octave": 12, "send": 0.50},
		"lead": {"wave": "tri", "cut": 2700.0, "detune": 0.004, "gain": 0.30, "octave": 24, "send": 0.60, "vibrato": 0.007},
		"bell_gain": 0.20, "echo_steps": 4, "echo_feedback": 0.46,
		"drums": {
			"soft": {"rim": "x.....o.....", "hat": "....o...o..."},
			"main": {"kick": "X...........", "rim": "x...o...o...", "hat": "..o.x.o.x.o."},
			"big": {"kick": "X.....x.....", "snare": "....o...X...", "rim": "x.o.x.o.x.o.", "hat": "..o.x.o.x.O."},
		},
		"bassline": {"sparse": "r-----------", "main": "r---5---8---", "walk": "r---7---5-8-"},
		"melody": {
			"A": ["x-------x---x-----x-x---", "x---x---x---x-----------"],
			"B": ["x---x-x-x---x---x-x-x---", "x-------x---x-------...."],
		},
		"sections": [
			{"steps": 12, "chords": [[0, "m9"], [8, "M7"], [5, "m9"], [7, "7b9"]], "layers": ["arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "m9"], [5, "m7"], [2, "dim7"], [7, "7b9"], [0, "m9"], [8, "M7"], [5, "m7"], [7, "M"]], "layers": ["bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 12, "chords": [[8, "M9"], [3, "M7"], [5, "m9"], [0, "m9"], [2, "dim7"], [11, "dim7"], [7, "sus4"], [7, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "big", "bass": "walk", "melody": "B"},
			{"steps": 12, "chords": [[0, "m9"], [11, "dim7"], [8, "M7"], [7, "7b9"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "m9"], [5, "m7"], [2, "dim7"], [7, "7b9"], [8, "M7"], [5, "m7"], [7, "7b9"], [0, "m"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "big", "bass": "walk", "melody": "A"},
		],
	},
	# Caverna · Venas de Vidrio: copas frotadas y un pulso muy hondo.
	"cave_glass_dunes": {
		"bpm": 70.0, "root": 38, "scale": [0, 1, 4, 5, 7, 8, 10], "swing": 0.0, "lofi": false, "level": 0.94,
		"room": 0.56, "cave_ambience": 0.034,
		"pad": {"wave": "tri", "detune": 0.004, "cut": 2100.0, "cut_end": 1300.0, "attack": 0.75, "gain": 0.20, "duck": 0.10},
		"bass": {"wave": "pluck", "gain": 0.48},
		"arp": {"wave": "bell", "cut": 5600.0, "decay": 0.60, "gain": 0.24, "pattern": "x....x....x.....", "order": [3, 1, 2, 0], "octave": 24, "send": 0.80},
		"lead": {"wave": "reed", "cut": 1900.0, "detune": 0.004, "gain": 0.20, "octave": 12, "send": 0.70, "vibrato": 0.014},
		"bell_gain": 0.24, "echo_steps": 5, "echo_feedback": 0.55,
		"drums": {
			"soft": {"bodhran": "X..............."},
			"main": {"bodhran": "X.....o.........", "spoon": "........x.....x."},
		},
		"bassline": {"sparse": "r---------------", "main": "r-----5---------"},
		"melody": {
			"A": ["x-------x-x-x-------------------", "x---x-----------x-----------...."],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "5"], [1, "M7"], [0, "M"]], "layers": ["pad", "arp"], "bass": "sparse"},
			{"steps": 16, "chords": [[0, "M"], [10, "m"], [1, "M7"]], "layers": ["pad", "bass", "arp", "bell"], "drums": "soft", "bass": "main"},
			{"steps": 16, "chords": [[5, "m"], [1, "M7"], [0, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[10, "m"], [1, "M"], [0, "5"]], "layers": ["pad", "bell"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Cría y tinajas: el zumbido desde dentro, despacio y muy cerca.
	"cave_amber_hive": {
		"bpm": 78.0, "root": 36, "scale": [0, 2, 4, 6, 7, 9, 10], "swing": 0.12, "lofi": false, "level": 0.94,
		"room": 0.40, "cave_ambience": 0.026,
		"pad": {"wave": "saw", "detune": 0.016, "cut": 420.0, "cut_end": 700.0, "attack": 0.60, "gain": 0.24, "duck": 0.20},
		"bass": {"wave": "saw", "cut": 460.0, "cut_end": 140.0, "gain": 0.24},
		"arp": {"wave": "organ", "cut": 1600.0, "decay": 0.20, "gain": 0.24, "pattern": "xx......xx..x...", "order": [0, 1, 3, 2], "octave": 12, "send": 0.55},
		"lead": {"wave": "tri", "cut": 1700.0, "detune": 0.008, "gain": 0.26, "octave": 12, "send": 0.55, "vibrato": 0.015},
		"bell_gain": 0.12, "echo_steps": 4, "echo_feedback": 0.42,
		"drums": {
			"soft": {"tom": "X......o........"},
			"main": {"kick": "X.......X.......", "tom": "......o......o..", "spoon": "x.x.....x.x....."},
		},
		"bassline": {"sparse": "r---------------", "main": "r-----r---7-----"},
		"melody": {
			"A": ["x-----x-----x---x---------------", "x---x-----x-----x-----------...."],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "9"], [2, "M"], [0, "9"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "9"], [10, "M7"], [2, "M"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 16, "chords": [[9, "m7"], [2, "M"], [0, "9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[10, "M9#11"], [2, "M"], [0, "5"]], "layers": ["pad", "arp"], "drums": "soft", "bass": "sparse"},
		],
	},
	# Caverna · Sótanos del Archivo: el mismo vals, a media luz y con hojas de menos.
	"cave_endless_archive": {
		"bpm": 64.0, "root": 40, "scale": [0, 2, 3, 5, 7, 8, 11], "swing": 0.0, "lofi": true, "level": 0.94,
		"room": 0.58, "cave_ambience": 0.034,
		"pad": {"wave": "organ", "detune": 0.007, "cut": 700.0, "cut_end": 480.0, "attack": 0.60, "gain": 0.18, "duck": 0.08},
		"bass": {"wave": "pluck", "gain": 0.48},
		"arp": {"wave": "keys", "cut": 2100.0, "decay": 0.60, "gain": 0.32, "pattern": "x.....x...x.", "order": [0, 3, 2, 1], "octave": 12, "send": 0.72},
		"lead": {"wave": "keys", "cut": 2400.0, "detune": 0.004, "gain": 0.30, "octave": 24, "send": 0.75, "vibrato": 0.006},
		"bell_gain": 0.20, "echo_steps": 6, "echo_feedback": 0.52,
		"drums": {
			"soft": {"rim": "x.....o....."},
			"main": {"tom": "X...........", "rim": "x...o...o..."},
		},
		"bassline": {"sparse": "r-----------", "main": "r-------5---"},
		"melody": {
			"A": ["x-------x---x-----------", "x---x---x---x-------...."],
		},
		"sections": [
			{"steps": 12, "chords": [[0, "m9"], [8, "M7"], [2, "dim7"], [7, "7b9"]], "layers": ["arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 12, "chords": [[0, "m9"], [5, "m7"], [11, "dim7"], [0, "m"]], "layers": ["pad", "bass", "arp"], "drums": "main", "bass": "main"},
			{"steps": 12, "chords": [[8, "M7"], [3, "M7"], [2, "dim7"], [7, "7b9"]], "layers": ["pad", "bass", "lead", "bell"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 12, "chords": [[5, "m9"], [7, "sus4"], [0, "m9"], [0, "m"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
		],
	},
}
