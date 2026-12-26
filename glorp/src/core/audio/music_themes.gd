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
	# Bastion: mas luminoso, compas de tienda; dorico.
	"hub": {
		"bpm": 88.0, "root": 53, "scale": [0, 2, 3, 5, 7, 9, 10], "swing": 0.24, "lofi": true, "level": 1.0,
		"pad": {"wave": "tri", "detune": 0.006, "cut": 1500.0, "cut_end": 1100.0, "attack": 0.18, "gain": 0.25, "duck": 0.35},
		"bass": {"wave": "tri", "cut": 900.0, "cut_end": 320.0, "gain": 0.22},
		"arp": {"wave": "keys", "cut": 3200.0, "decay": 0.42, "gain": 0.46, "pattern": "x.x..x.x..x.x...", "order": [0, 1, 2, 3, 2, 1], "octave": 0, "send": 0.35},
		"lead": {"wave": "square", "cut": 1500.0, "detune": 0.004, "gain": 0.27, "octave": 12, "send": 0.45, "vibrato": 0.005},
		"bell_gain": 0.16, "echo_steps": 3, "echo_feedback": 0.35,
		"drums": {
			"soft": {"kick": "X.....x.........", "rim": "....x..o....x...", "hat": "x.o.x.o.x.o.x.o."},
			"main": {"kick": "X..x....X.x.....", "snare": "....X.......X...", "rim": ".......o......o.", "hat": "x.oox.o.x.oox.O."},
		},
		"bassline": {"main": "r--r..5-..8-7-5-", "sparse": "r-----..5---...."},
		"melody": {
			"A": ["x-x-x---..x-x---x-x-x---x-------", "x---x-x---x-x---x---x-x-------.."],
			"B": ["..x-x-x-x---x---..x-x-x-x-------", "x--x--x-..x-x---x--x--x---------"],
		},
		"sections": [
			{"steps": 16, "chords": [[0, "m9"], [5, "9"], [0, "m9"], [5, "9"]], "layers": ["pad", "bass", "arp"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [5, "9"], [10, "M9"], [3, "M9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
			{"steps": 16, "chords": [[8, "M9"], [7, "m7"], [5, "m9"], [7, "7b9"]], "layers": ["pad", "bass", "bell", "lead"], "drums": "main", "bass": "main", "melody": "B"},
			{"steps": 16, "chords": [[3, "M9"], [2, "m7"], [10, "add9"], [5, "9"]], "layers": ["pad", "arp", "bell"], "drums": "soft", "bass": "sparse"},
			{"steps": 16, "chords": [[0, "m9"], [5, "9"], [10, "M9"], [7, "7b9"]], "layers": ["pad", "bass", "arp", "lead"], "drums": "main", "bass": "main", "melody": "A"},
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
}
