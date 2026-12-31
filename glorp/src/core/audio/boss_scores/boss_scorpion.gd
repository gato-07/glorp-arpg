extends RefCounted
# Escorpion de Vidrio: danza del desierto en re hijaz con acentos 3-3-2. Melodia arrastrada con
# caidas de semitono, palmas en la caja y un tramo de arpegios agudos que tintinean como cristal.

const SCORE: Dictionary = {
	"bpm": 172.0, "level": 1.0, "loop_from": 1,
	"instruments": {
		"reed": {"duty": [0.25, 0.125], "decay": 0.30, "sustain": 0.70, "vibrato": 0.30, "vib_delay": 0.10, "slide": -1.0, "echo": 0.25, "echo_steps": 3, "gain": 1.05},
		"pluck": {"duty": [0.5, 0.25], "decay": 0.09, "sustain": 0.25, "gate": 0.65, "gain": 0.85},
		"twin": {"duty": [0.25], "decay": 0.25, "sustain": 0.55, "vibrato": 0.20, "gain": 0.70},
		"glass": {"duty": [0.125], "decay": 0.08, "sustain": 0.15, "gate": 0.7, "echo": 0.45, "echo_steps": 3, "gain": 0.90},
	},
	"patterns": {
		"intro": {
			"p1": ["glass", "D6:3 A5:3 F#5:2 D6:3 A5:3 F#5:2 | D#6:3 A#5:3 G5:2 D#6:3 A#5:3 G5:2 | D6:3 A5:3 F#5:2 D6:3 A5:3 F#5:2 | C6:3 G5:3 D#5:2 C6:2 D#6:2 G6:2 A#6:2"],
			"tri": "D2:3 D2:3 D2:2 .:8 | D#2:3 D#2:3 D#2:2 .:8 | D2:3 D2:3 D2:2 .:8 | C2:3 C2:3 C2:2 C2:2 D#2:2 G2:2 A#2:2",
			"noise": {"tom": "X..x..x.........X..x..x.........X..x..x.........X..x..x.x.x.xxXX", "crash": "X..............................................................."},
		},
		"dance": {
			"p1": ["reed", "A4:3 A#4:1 A4:2 G4:2 F#4:4 G4:2 A4:2 | A#4:3 C5:1 A#4:2 A4:2 G4:6 D4:2 | A4:3 A#4:1 A4:2 G4:2 F#4:4 D#4:2 F#4:2 | G4:2 F#4:2 D#4:2 F#4:2 D4:6 .:2 | D5:3 D#5:1 D5:2 C5:2 A#4:4 A4:2 A#4:2 | C5:3 D5:1 C5:2 A#4:2 A4:6 F#4:2 | G4:3 A4:1 A#4:2 G4:2 D#5:4 D5:2 C5:2 | A#4:2 A4:2 G4:2 F#4:2 D4:6 .:2"],
			"p2": ["pluck", "F#4:3 F#4:3 D4:2 F#4:3 F#4:3 D4:2 | G4:3 G4:3 D4:2 D#4:3 D#4:3 A#3:2 | F#4:3 F#4:3 D4:2 F#4:3 F#4:3 D4:2 | D#4:3 D#4:3 C4:2 F#4:3 F#4:3 D4:2 | G4:3 G4:3 D4:2 G4:3 G4:3 D4:2 | D#4:3 D#4:3 C4:2 F#4:3 F#4:3 D4:2 | D#4:3 D#4:3 A#3:2 G4:3 G4:3 D#4:2 | D#4:3 D#4:3 C4:2 F#4:3 F#4:3 D4:2"],
			"tri": "D2:3 D2:3 A2:2 D2:3 D2:3 A2:2 | G2:3 G2:3 D3:2 D#2:3 D#2:3 A#2:2 | D2:3 D2:3 A2:2 D2:3 D2:3 A2:2 | C2:3 C2:3 G2:2 D2:3 D2:3 A2:2 | G2:3 G2:3 D3:2 G2:3 G2:3 D3:2 | C2:3 C2:3 G2:2 D2:3 D2:3 A2:2 | D#2:3 D#2:3 A#2:2 D#2:3 D#2:3 A#2:2 | C2:3 C2:3 G2:2 D2:2 D2:2 D2:2 A2:2",
			"noise": {"kick": "X..x..x.X..x..x.", "snare": "....X.......X.oo", "hat": "x.xxx.x.x.xxx.x."},
		},
		"chase": {
			"p1": ["pluck", "D5:1 D5:1 D#5:1 D5:1 F#5:1 D5:1 D#5:1 D5:1 A5:1 D5:1 G5:1 D5:1 F#5:1 D#5:1 D5:1 C5:1 | D5:1 D5:1 D#5:1 D5:1 F#5:1 D5:1 D#5:1 D5:1 A#5:1 D5:1 A5:1 D5:1 G5:1 F#5:1 D#5:1 D5:1 | D#5:1 D#5:1 G5:1 D#5:1 A#5:1 D#5:1 G5:1 D#5:1 C6:1 D#5:1 A#5:1 D#5:1 G5:1 F5:1 D#5:1 G5:1 | C5:1 C5:1 D#5:1 C5:1 G5:1 C5:1 D#5:1 C5:1 D5:2 F#5:2 A5:2 C6:2"],
			"p2": ["twin", "A4:8 F#4:4 A4:4 | A#4:6 A4:2 G4:4 F#4:4 | G4:8 A#4:4 G4:4 | D#4:8 F#4:4 A4:4"],
			"tri": "D2:1 D2:1 D3:1 D2:1 D2:1 D2:1 D3:1 D2:1 D2:1 D2:1 D3:1 D2:1 D2:1 D2:1 D3:1 D2:1 | D2:1 D2:1 D3:1 D2:1 D2:1 D2:1 D3:1 D2:1 G2:1 G2:1 G3:1 G2:1 D2:1 D2:1 D3:1 D2:1 | D#2:1 D#2:1 D#3:1 D#2:1 D#2:1 D#2:1 D#3:1 D#2:1 D#2:1 D#2:1 D#3:1 D#2:1 D#2:1 D#2:1 D#3:1 D#2:1 | C2:1 C2:1 C3:1 C2:1 C2:1 C2:1 C3:1 C2:1 D2:2 D2:2 D2:2 D3:2",
			"noise": {"kick": "X.x.X.x.X.x.X.x.", "snare": "....X..o....X..x", "hat": "xoxoxoxoxoxoxoxo"},
		},
		"mirage": {
			"p1": ["glass", "D6:2 F#6:2 A6:2 F#6:2 D6:2 F#6:2 A6:2 F#6:2 | D6:2 G6:2 A#6:2 G6:2 D6:2 G6:2 A#6:2 G6:2 | C6:2 D#6:2 G6:2 D#6:2 C6:2 D#6:2 G6:2 D#6:2 | A5:2 D6:2 F#6:2 D6:2 A5:2 D6:2 F#6:2 A6:2"],
			"p2": ["reed", "F#4:6 G4:2 A4:8 | A#4:6 A4:2 G4:8 | G4:4 D#4:4 C5:6 A#4:2 | A4:10 F#4:2 G4:2 A4:2"],
			"tri": "D2:12 A2:4 | G2:12 D3:4 | C2:12 G2:4 | D2:8 D2:2 D2:2 D2:2 D2:2",
			"noise": {"tom": "X.....x.........X.....x.........X.....x.........X.....x.x.x.xxXX", "hat": "x...x...x...x..."},
		},
	},
	"order": ["intro", "dance", "chase", "dance", "mirage", "chase", "chase"],
}
