extends RefCounted
# Reina de Ambar: vals de corte en sol menor, en 3/4 y muy rapido. Melodia ceremoniosa sobre
# bajo-acorde-acorde, un zumbido de trinos por debajo y una marcha final con toda la colmena.

const SCORE: Dictionary = {
	"bpm": 186.0, "steps": 12, "level": 1.0, "loop_from": 1,
	"instruments": {
		"crown": {"duty": [0.5, 0.25], "decay": 0.40, "sustain": 0.75, "vibrato": 0.22, "vib_delay": 0.16, "echo": 0.22, "echo_steps": 4, "gain": 1.05},
		"court": {"duty": [0.25], "decay": 0.08, "sustain": 0.30, "gate": 0.55, "gain": 0.75},
		"buzz": {"duty": [0.125], "arp": [0, 1], "decay": 0.20, "sustain": 0.60, "gain": 0.70},
		"march": {"duty": [0.25], "decay": 0.12, "sustain": 0.50, "gate": 0.75, "gain": 1.0},
	},
	"patterns": {
		"intro": {
			"p1": ["crown", "G4:8 A#4:4 | D5:8 A#4:4 | G5:8 F#5:4 | D5:12 | D#5:8 D5:4 | C5:8 A4:4 | F#4:4 A4:4 C5:4 | D5:8 .:4"],
			"p2": ["buzz", "D4:12 | G4:12 | D5:12 | A#4:12 | G4:12 | D#4:12 | D4:12 | F#4:8 .:4"],
			"tri": "G2:12 | G2:12 | A#2:12 | G2:12 | C2:12 | C2:12 | D2:12 | D2:4 D2:4 D2:4",
			"noise": {"tom": "X...........X...........X...........X...........X...........X...........X...x...x...X.x.x.x.XXXX"},
		},
		"waltz": {
			"p1": ["crown", "D5:6 C5:2 A#4:4 | G4:8 A#4:4 | A4:6 A#4:2 C5:4 | F#4:12 | G4:4 A#4:4 D5:4 | G5:8 F5:4 | D#5:6 D5:2 C5:4 | D5:12 | D5:6 C5:2 A#4:4 | G5:8 D5:4 | D#5:6 F5:2 G5:4 | C5:12 | A#4:4 D5:4 G5:4 | F#5:6 A5:2 F#5:4 | G5:12 | -:8 .:4"],
			"p2": ["court", ".:4 A#3:4 D4:4 | .:4 A#3:4 D4:4 | .:4 D4:4 F#4:4 | .:4 D4:4 C4:4 | .:4 A#3:4 D4:4 | .:4 D4:4 A#4:4 | .:4 G4:4 D#4:4 | .:4 F#4:4 A4:4 | .:4 A#3:4 D4:4 | .:4 D4:4 A#4:4 | .:4 G4:4 A#4:4 | .:4 D#4:4 G4:4 | .:4 D4:4 A#4:4 | .:4 D4:4 C5:4 | .:4 D4:4 A#4:4 | D5:2 A#4:2 G4:2 D4:2 A#3:4"],
			"tri": "G2:8 .:4 | D2:8 .:4 | D2:8 .:4 | A2:8 .:4 | G2:8 .:4 | A#2:8 .:4 | C2:8 .:4 | D2:8 .:4 | G2:8 .:4 | A#2:8 .:4 | D#2:8 .:4 | C2:8 .:4 | G2:8 .:4 | D2:8 .:4 | G2:8 .:4 | G2:4 F2:4 D#2:4",
			"noise": {"kick": "X...........", "snare": "....o...x...", "hat": "x.x.x.x.x.x."},
		},
		"swarm": {
			"p1": ["march", "G5:2 F#5:2 G5:2 D5:2 A#4:2 D5:2 | G5:2 F#5:2 G5:2 A5:2 A#5:2 G5:2 | C5:2 B4:2 C5:2 D#5:2 G5:2 D#5:2 | A5:2 G5:2 F#5:2 D#5:2 D5:2 C5:2 | A#4:2 A4:2 A#4:2 D5:2 G5:2 D5:2 | D#5:2 D5:2 D#5:2 G5:2 A#5:2 G5:2 | A5:2 F#5:2 D5:2 C5:2 A4:2 F#4:2 | G4:4 G5:4 .:4"],
			"p2": ["buzz", "D4:12 | A#3:12 | D#4:12 | F#4:12 | D4:12 | G4:12 | D4:12 | D4:8 .:4"],
			"tri": "G2:2 G2:2 G3:2 G2:2 G3:2 G2:2 | G2:2 G2:2 G3:2 G2:2 G3:2 G2:2 | C2:2 C2:2 C3:2 C2:2 C3:2 C2:2 | D2:2 D2:2 D3:2 D2:2 D3:2 D2:2 | G2:2 G2:2 G3:2 G2:2 G3:2 G2:2 | D#2:2 D#2:2 D#3:2 D#2:2 D#3:2 D#2:2 | D2:2 D2:2 D3:2 D2:2 D3:2 D2:2 | G2:4 D2:4 G2:4",
			"noise": {"kick": "X.....X.....", "snare": "....x...X.x.", "hat": "xxxxxxxxxxxx"},
		},
		"court": {
			"p1": ["crown", "A#5:8 A5:4 | F5:8 D5:4 | G5:8 F5:4 | D#5:12 | C5:4 D#5:4 G5:4 | F5:8 D#5:4 | D5:6 D#5:2 D5:4 | C5:4 A4:4 F#4:4"],
			"p2": ["march", "D5:4 F4:4 D5:4 | A#4:4 F4:4 A#4:4 | A#4:4 G4:4 A#4:4 | G4:4 A#3:4 G4:4 | G4:4 D#4:4 C5:4 | A4:4 F4:4 A4:4 | F4:4 A#4:4 F4:4 | D4:4 F#4:4 A3:4"],
			"tri": "A#2:4 F2:4 F2:4 | A#2:4 F2:4 F2:4 | D#2:4 A#2:4 A#2:4 | D#2:4 A#2:4 A#2:4 | C2:4 G2:4 G2:4 | F2:4 C3:4 C3:4 | A#2:4 F2:4 F2:4 | D2:4 A2:4 D3:4",
			"noise": {"kick": "X.......x...", "snare": "....X...X.oo", "hat": "x.x.x.x.x.x.", "crash": "X..............................................................................................."},
		},
	},
	"order": ["intro", "waltz", "swarm", "court", "waltz", "swarm", "swarm"],
}
