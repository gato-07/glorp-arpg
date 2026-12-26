extends RefCounted
# Coloso de Escoria: la menor frigio, forja pesada y riffs lentos que golpean como una avalancha.

const SCORE: Dictionary = {
	"bpm": 144.0, "level": 1.12, "loop_from": 1,
	"instruments": {
		"slag": {"duty": [0.25], "decay": 0.12, "sustain": 0.52, "gate": 0.82, "slide": -1.0, "gain": 1.10},
		"anvil": {"duty": [0.5], "decay": 0.08, "sustain": 0.42, "gate": 0.76, "slide": -2.0, "gain": 0.92},
		"hero": {"duty": [0.125, 0.25], "decay": 0.38, "sustain": 0.76, "vibrato": 0.20, "vib_delay": 0.10, "echo": 0.22, "echo_steps": 4, "gain": 1.04},
		"ember": {"duty": [0.125], "decay": 0.22, "sustain": 0.34, "gate": 0.88, "arp": [0, 12], "gain": 0.66},
	},
	"patterns": {
		"intro": {
			"p1": ["hero", "A4:8 Bb4:4 A4:4 | C5:4 Bb4:4 A4:8"],
			"p2": ["anvil", "A3:4 A3:4 Bb3:4 A3:4 | C4:4 Bb3:4 A3:4 A3:4"],
			"tri": "A2:8 Bb2:4 A2:4 | A2:4 Bb2:4 C3:4 A2:4",
			"noise": {"crash": "X...............", "tom": "X.....X.....X.X.", "kick": "X..............."},
		},
		"iron": {
			"p1": ["slag", "A4:2 A4:2 Bb4:2 A4:2 C5:2 A4:2 Bb4:2 A4:2 | A4:2 A4:2 Bb4:2 A4:2 C5:2 D5:2 C5:2 Bb4:2 | A4:2 A4:2 C5:2 A4:2 Eb5:2 C5:2 Bb4:2 A4:2 | G4:2 G4:2 Bb4:2 G4:2 C5:2 Bb4:2 A4:2 G4:2 | A4:2 A4:2 Bb4:2 A4:2 F5:2 D5:2 C5:2 Bb4:2 | A4:2 C5:2 Eb5:2 D5:2 C5:2 Bb4:2 A4:2 G4:2 | F4:2 A4:2 Bb4:2 C5:2 D5:2 C5:2 Bb4:2 A4:2 | G4:2 Bb4:2 A4:2 F4:2 G4:2 A4:2 Bb4:4"],
			"p2": ["anvil", "A3:2 A3:2 Bb3:2 A3:2 C4:2 A3:2 Bb3:2 A3:2 | A3:2 A3:2 Bb3:2 A3:2 D4:2 C4:2 Bb3:2 A3:2 | F3:2 F3:2 C4:2 F3:2 Eb4:2 C4:2 Bb3:2 A3:2 | G3:2 G3:2 Bb3:2 G3:2 C4:2 Bb3:2 A3:2 G3:2 | D3:2 D3:2 A3:2 D3:2 F3:2 A3:2 C4:2 Bb3:2 | A3:2 C4:2 Eb4:2 D4:2 C4:2 Bb3:2 A3:2 G3:2 | F3:2 A3:2 Bb3:2 C4:2 D4:2 C4:2 Bb3:2 A3:2 | G3:2 Bb3:2 A3:2 F3:2 G3:2 A3:2 Bb3:4"],
			"tri": "A2:2 A2:2 Bb2:2 A2:2 C3:2 A2:2 Bb2:2 A2:2 | A2:2 A2:2 Bb2:2 A2:2 D3:2 C3:2 Bb2:2 A2:2 | F2:2 F2:2 C3:2 F2:2 Eb3:2 C3:2 Bb2:2 A2:2 | G2:2 G2:2 Bb2:2 G2:2 C3:2 Bb2:2 A2:2 G2:2 | D2:2 D2:2 A2:2 D2:2 F2:2 A2:2 C3:2 Bb2:2 | A2:2 C3:2 Eb3:2 D3:2 C3:2 Bb2:2 A2:2 G2:2 | F2:2 A2:2 Bb2:2 C3:2 D3:2 C3:2 Bb2:2 A2:2 | G2:2 Bb2:2 A2:2 F2:2 G2:2 A2:2 Bb2:4",
			"noise": {"kick": "X...X...X...X...", "snare": "X.......X.......", "tom": "......X......X..", "hat": "x.x.x.x.x.x.x.x."},
		},
		"magma": {
			"p1": ["hero", "A5:6 Bb5:2 C6:4 D6:4 | C6:6 Bb5:2 A5:4 G5:4 | F5:4 G5:4 A5:4 C6:4 | Bb5:8 A5:4 G5:4 | G5:6 Bb5:2 Eb6:4 Bb5:4 | C6:4 Bb5:4 A5:4 G5:4 | F5:4 G5:4 Bb5:4 A5:4 | G5:6 Bb5:2 A5:8"],
			"p2": ["ember", "F5:3 C5:3 F5:3 C5:3 F5:3 C5:1 | F5:3 C5:3 F5:3 C5:3 A4:4 | D5:3 A4:3 D5:3 C5:3 A4:4 | G5:3 D5:3 C5:3 A4:3 G4:4 | Eb5:3 Bb4:3 Eb5:3 Bb4:3 G5:4 | C5:3 G4:3 C5:3 G4:3 E5:4 | D5:3 A4:3 F5:3 D5:3 C5:4 | Bb4:3 G4:3 D5:2 C5:4 A4:4"],
			"tri": "A2:4 A2:2 A2:2 A3:4 A2:4 | F2:4 F2:2 F2:2 F3:4 F2:4 | D2:4 D2:2 D2:2 D3:4 D2:4 | G2:4 G2:2 G2:2 G3:4 G2:4 | Eb2:4 Eb2:2 Eb2:2 Eb3:4 Eb2:4 | C2:4 C2:2 C2:2 C3:4 C2:4 | D2:4 D2:2 D2:2 F2:4 A2:4 | G2:4 G2:2 G2:2 A2:4 A2:4",
			"noise": {"kick": "X...X...X...X...", "snare": "....X...X...X...", "tom": "......X....X....", "crash": "X..............."},
		},
		"crack": {
			"p1": ["slag", "A4:1 A4:1 Bb4:1 A4:1 C5:1 Bb4:1 A4:1 G4:1 A4:2 Bb4:2 C5:2 Bb4:2 | D5:2 C5:2 Bb4:2 A4:2 G4:2 F4:2 G4:2 A4:2 | Eb5:2 D5:2 C5:2 Bb4:2 A4:2 G4:2 F4:2 Eb4:2 | A4:4 Bb4:4 C5:4 A4:4"],
			"p2": ["anvil", "A3:2 Bb3:2 C4:2 Bb3:2 A3:2 G3:2 F3:2 A3:2 | D4:2 C4:2 Bb3:2 A3:2 G3:2 F3:2 G3:2 A3:2 | Eb4:2 D4:2 C4:2 Bb3:2 A3:2 G3:2 F3:2 Eb3:2 | A3:4 Bb3:4 C4:4 A3:4"],
			"tri": "A2:2 A2:2 Bb2:2 Bb2:2 C3:2 C3:2 A2:4 | D3:2 C3:2 Bb2:2 A2:2 G2:2 F2:2 G2:2 A2:2 | Eb3:2 D3:2 C3:2 Bb2:2 A2:2 G2:2 F2:2 Eb2:2 | A2:4 Bb2:4 C3:4 A2:4",
			"noise": {"kick": "X...X...X...X...", "snare": ".....X.......X..", "tom": "X.....X...X...X.", "hat": "xxxxxxxxxxxxxxxx"},
		},
	},
	"order": ["intro", "iron", "magma", "crack", "iron", "magma"],
}
