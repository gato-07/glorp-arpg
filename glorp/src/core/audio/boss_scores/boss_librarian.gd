extends RefCounted
# Bibliotecario sin Fondo: canon a dos voces en do menor. Una voz expone, la otra la copia dos
# compases despues, como quien transcribe; el tramo grave baja por semitonos y no toca fondo.

const SCORE: Dictionary = {
	"bpm": 148.0, "level": 1.0, "loop_from": 1,
	"instruments": {
		"quill": {"duty": [0.25], "decay": 0.16, "sustain": 0.50, "gate": 0.85, "vibrato": 0.12, "vib_delay": 0.2, "echo": 0.18, "echo_steps": 4, "gain": 1.0},
		"copy": {"duty": [0.5], "decay": 0.16, "sustain": 0.45, "gate": 0.85, "gain": 0.80},
		"organ": {"duty": [0.5, 0.25, 0.125, 0.25], "attack": 0.02, "decay": 0.5, "sustain": 0.80, "vibrato": 0.16, "vib_delay": 0.25, "echo": 0.30, "echo_steps": 6, "gain": 1.0},
		"tick": {"duty": [0.125], "decay": 0.05, "sustain": 0.10, "gate": 0.5, "echo": 0.4, "echo_steps": 2, "gain": 0.80},
	},
	"patterns": {
		"intro": {
			"p1": ["organ", "C5:12 D5:4 | D#5:8 D5:4 C5:4 | B4:12 G4:4 | C5:4 .:4 G4:2 G#4:2 A#4:2 B4:2"],
			"p2": ["organ", "D#4:12 F4:4 | G4:8 G4:4 G4:4 | F4:12 D4:4 | D#4:4 .:4 .:8"],
			"tri": "C2:16 | C2:16 | G2:16 | C2:4 .:4 G2:4 G2:4",
			"noise": {"crash": "X...............................................................", "tom": "................................................x.......x.x.xxXX"},
		},
		"canon": {
			"p1": ["quill", "C5:4 G4:2 C5:2 D#5:2 D5:2 C5:2 D5:2 | B4:4 G4:2 B4:2 D5:2 F5:2 D#5:2 D5:2 | D#5:4 C5:2 D#5:2 G5:4 F5:2 D#5:2 | D5:4 B4:2 D5:2 G5:4 F5:2 D5:2 | C6:4 G5:2 C6:2 D#5:2 D5:2 C5:2 D5:2 | F5:4 D5:2 G5:2 B4:2 D5:2 G5:2 F5:2 | D#5:2 G5:2 C5:2 D#5:2 G#5:4 C6:2 F5:2 | D5:2 F5:2 B4:2 D5:2 C5:6 .:2"],
			"p2": ["copy", "D#4:4 .:4 G4:4 .:4 | D4:4 .:4 G4:4 .:4 | C4:4 G3:2 C4:2 D#4:2 D4:2 C4:2 D4:2 | B3:4 G3:2 B3:2 D4:2 F4:2 D#4:2 D4:2 | D#4:4 C4:2 D#4:2 G4:4 F4:2 D#4:2 | D4:4 B3:2 D4:2 G4:4 F4:2 D4:2 | C5:4 G4:2 C5:2 C4:4 G#4:4 | G4:4 G4:2 F4:2 D#4:6 .:2"],
			"tri": "C2:4 G2:4 C3:4 G2:4 | G2:4 D2:4 G2:4 B2:4 | C3:4 G2:4 C2:4 G2:4 | G2:4 D2:4 B1:4 G2:4 | C2:4 G2:4 C3:4 G2:4 | G2:4 D2:4 G2:4 B2:4 | C3:4 G2:4 F2:4 G#2:4 | G2:4 G2:4 C2:4 .:4",
			"noise": {"kick": "X.......X.x.....", "snare": "....x.......x...", "hat": "x.o.x.o.x.o.x.oo"},
		},
		"depth": {
			"p1": ["organ", "G5:8 D#5:4 G5:4 | F#5:8 D5:4 F#5:4 | F5:8 C#5:4 F5:4 | E5:8 C5:4 G5:4 | D#5:6 F5:2 G5:4 C6:4 | C6:8 G#5:4 F5:4 | D5:6 D#5:2 F5:4 G#5:4 | G5:4 F5:4 D5:4 B4:4"],
			"p2": ["tick", "C5:2 G4:2 D#5:2 G4:2 C5:2 G4:2 D#5:2 G4:2 | D5:2 A4:2 D5:2 A4:2 D5:2 A4:2 D5:2 A4:2 | A#4:2 F4:2 C#5:2 F4:2 A#4:2 F4:2 C#5:2 F4:2 | C5:2 G4:2 E5:2 G4:2 C5:2 G4:2 E5:2 G4:2 | C5:2 G4:2 D#5:2 G4:2 C5:2 G4:2 D#5:2 G4:2 | C5:2 G#4:2 F5:2 G#4:2 C5:2 G#4:2 F5:2 G#4:2 | B4:2 G#4:2 F5:2 G#4:2 B4:2 G#4:2 F5:2 G#4:2 | B4:2 G4:2 D5:2 G4:2 B4:2 G4:2 D5:2 G4:2"],
			"tri": "C3:4 .:4 C3:4 C3:4 | D2:4 .:4 D2:4 D2:4 | A#2:4 .:4 A#2:4 A#2:4 | C2:4 .:4 C2:4 E2:4 | G#2:4 .:4 G#2:4 G#2:4 | F2:4 .:4 F2:4 F2:4 | D2:4 .:4 D2:4 F2:4 | G2:4 G2:4 G2:2 F2:2 D2:2 B1:2",
			"noise": {"kick": "X.......x...x...", "tom": "......x.......x.", "hat": "x.x.x.x.x.x.x.x."},
		},
		"index": {
			"p1": ["quill", "C5:1 D5:1 D#5:1 G5:1 C5:1 D5:1 D#5:1 G5:1 C6:2 G5:2 D#5:2 G5:2 | G#4:1 C5:1 D#5:1 G#5:1 G#4:1 C5:1 D#5:1 G#5:1 C6:2 G#5:2 D#5:2 C5:2 | F4:1 G#4:1 C5:1 F5:1 F4:1 G#4:1 C5:1 F5:1 G#5:2 F5:2 C5:2 F5:2 | G4:1 B4:1 D5:1 F5:1 G4:1 B4:1 D5:1 F5:1 G5:2 F5:2 D5:2 B4:2"],
			"p2": ["copy", "G4:4 D#4:4 G4:2 G4:2 D#4:4 | D#4:4 C4:4 D#4:2 D#4:2 G#4:4 | C4:4 G#3:4 C4:2 C4:2 G#4:4 | D4:4 B3:4 D4:2 D4:2 G4:4"],
			"tri": "C2:2 C2:2 C3:2 C2:2 C2:2 C2:2 C3:2 C2:2 | G#2:2 G#2:2 G#3:2 G#2:2 G#2:2 G#2:2 G#3:2 G#2:2 | F2:2 F2:2 F3:2 F2:2 F2:2 F2:2 F3:2 F2:2 | G2:2 G2:2 G3:2 G2:2 G2:2 B2:2 D3:2 G2:2",
			"noise": {"kick": "X...x...X...x...", "snare": "....X.......X.oo", "hat": "x.xxx.x.x.xxx.x."},
		},
	},
	"order": ["intro", "canon", "index", "depth", "canon", "index", "index"],
}
