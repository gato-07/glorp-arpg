extends RefCounted
# Relojero de Hueso: do menor, vals macabro de 3/4 con tictac, marchas mecánicas y campanadas.

const SCORE: Dictionary = {
	"bpm": 190.0, "steps": 12, "level": 1.06, "loop_from": 1,
	"instruments": {
		"clock": {"duty": [0.125], "decay": 0.05, "sustain": 0.12, "gate": 0.55, "echo": 0.42, "echo_steps": 2, "gain": 0.76},
		"bone": {"duty": [0.25], "decay": 0.16, "sustain": 0.50, "gate": 0.88, "vibrato": 0.10, "vib_delay": 0.08, "gain": 0.96},
		"root": {"duty": [0.5], "decay": 0.10, "sustain": 0.48, "gate": 0.90, "gain": 0.86},
		"dance": {"duty": [0.125, 0.25], "decay": 0.30, "sustain": 0.64, "vibrato": 0.24, "vib_delay": 0.12, "slide": 0.5, "echo": 0.20, "echo_steps": 3, "gain": 1.02},
		"bell": {"duty": [0.125], "decay": 0.48, "sustain": 0.38, "gate": 0.92, "arp": [0, 7, 12], "echo": 0.34, "echo_steps": 3, "gain": 0.82},
	},
	"patterns": {
		"intro": {
			"p1": ["clock", "C6:3 G5:3 C6:3 G5:3 | Eb6:3 Bb5:3 Eb6:3 Bb5:3 | F6:3 C6:3 F6:3 C6:3 | G6:3 D6:3 G6:3 D6:3"],
			"p2": ["bone", "C5:4 Eb5:4 G5:4 | Ab4:4 C5:4 Eb5:4 | F4:4 Ab4:4 C5:4 | G4:4 Bb4:4 D5:4"],
			"tri": "C2:6 C3:6 | Ab2:6 Ab3:6 | F2:6 F3:6 | G2:6 G3:6",
			"noise": {"kick": "X...........", "snare": ".....X......", "hat": "x...x...x..."},
		},
		"stanza": {
			"p1": ["clock", "C6:2 G5:2 C6:2 G5:2 C6:2 G5:2 | Eb6:2 Bb5:2 Eb6:2 Bb5:2 Eb6:2 Bb5:2 | F6:2 C6:2 F6:2 C6:2 F6:2 C6:2 | G6:2 D6:2 G6:2 D6:2 G6:2 D6:2 | C6:2 G5:2 C6:2 G5:2 Eb6:2 C6:2 | Ab5:2 Eb5:2 Ab5:2 Eb5:2 C6:2 Ab5:2 | F5:2 C5:2 F5:2 C5:2 G5:2 D5:2 | G5:2 D5:2 G5:2 D5:2 G5:2 G5:2"],
			"p2": ["bone", "C4:3 Eb4:3 G4:3 G4:3 | Ab4:3 Eb4:3 C4:3 Eb4:3 | F4:3 Ab4:3 C5:3 C5:3 | G4:3 Bb4:3 D5:3 G4:3 | C5:3 G4:3 Eb5:3 C5:3 | Ab4:3 C5:3 Eb5:3 Ab4:3 | F4:3 A4:3 C5:3 F4:3 | G4:3 D4:3 F4:3 G4:3"],
			"tri": "C2:4 C2:4 C3:4 | Ab1:4 Ab1:4 Ab2:4 | F2:4 F2:4 F3:4 | G2:4 G2:4 G3:4 | C2:4 C2:4 G2:4 | Ab2:4 Ab2:4 Eb3:4 | F2:4 F2:4 C3:4 | G2:4 G2:4 D3:4",
			"noise": {"kick": "X.....X.....", "snare": "...X......X.", "hat": "x.x.x.x.x.x.", "tom": "........x..."},
		},
		"dance": {
			"p1": ["dance", "C5:3 Eb5:3 G5:3 Ab5:3 | Eb5:3 Ab5:3 C5:3 Ab4:3 | Bb4:3 D5:3 F5:3 G5:3 | Eb5:3 C5:3 G4:3 Eb5:3 | C5:3 G5:3 Eb5:3 C5:3 | Ab5:3 Eb5:3 C5:3 Ab4:3 | F5:3 C5:3 A4:3 F4:3 | G5:3 D5:3 Bb4:3 G4:3"],
			"p2": ["clock", "G5:2 C6:2 G5:2 C6:2 G5:2 C6:2 | C6:2 Eb6:2 C6:2 Eb6:2 C6:2 Eb6:2 | D6:2 G5:2 D6:2 G5:2 D6:2 G5:2 | C6:2 G5:2 C6:2 G5:2 C6:2 G5:2 | Eb6:2 C6:2 Eb6:2 C6:2 Eb6:2 C6:2 | C6:2 Ab5:2 C6:2 Ab5:2 C6:2 Ab5:2 | A5:2 F5:2 A5:2 F5:2 A5:2 F5:2 | D6:2 G5:2 D6:2 G5:2 D6:2 G5:2"],
			"tri": "C2:3 C3:3 G2:3 C2:3 | Ab1:3 Ab2:3 Eb2:3 Ab1:3 | Bb1:3 Bb2:3 F2:3 Bb1:3 | Eb2:3 Eb3:3 Bb2:3 Eb2:3 | C2:3 C3:3 G2:3 C2:3 | Ab1:3 Ab2:3 Eb2:3 Ab1:3 | F2:3 F3:3 C3:3 F2:3 | G2:3 G3:3 D3:3 G2:3",
			"noise": {"kick": "X..X..X..X..", "snare": "...X....X...", "hat": "x.x.x.x.x.x.", "crash": "X..........."},
		},
		"bridge": {
			"p1": ["bell", "C5:6 Eb5:6 | G5:6 C5:6 | C5:6 F5:6 | G4:6 D5:6"],
			"p2": ["dance", "Eb5:4 G5:4 Bb5:4 | C5:4 Eb5:4 G5:4 | F5:4 A5:4 C6:4 | D5:4 F5:4 G5:4"],
			"tri": "C2:6 G2:6 | Eb2:6 Bb2:6 | F2:6 C3:6 | G2:6 D3:6",
			"noise": {"kick": "X.........X.", "snare": ".....X......", "tom": "......X.....", "crash": "X..........."},
		},
		"gear": {
			"p1": ["bone", "C5:2 Eb5:2 G5:2 C6:2 Eb6:2 C6:2 | Ab5:2 Eb5:2 C5:2 Ab4:2 C5:2 Eb5:2 | Ab5:2 C6:2 Eb6:2 Ab6:2 Eb6:2 C6:2 | G5:2 D5:2 G5:2 Bb5:2 D6:2 G5:2 | F5:2 A5:2 C6:2 F6:2 C6:2 A5:2 | Eb5:2 Ab5:2 C6:2 Eb6:2 C6:2 Ab5:2 | D5:2 F5:2 A5:2 D6:2 A5:2 F5:2 | G5:2 D5:2 Bb4:2 G4:2 D5:2 G5:2"],
			"p2": ["root", "C3:4 C3:4 G3:4 | Ab2:4 Ab2:4 Eb3:4 | F2:4 F2:4 C3:4 | G2:4 G2:4 D3:4 | C3:4 Eb3:4 G3:4 | Ab2:4 C3:4 Eb3:4 | F2:4 A2:4 C3:4 | G2:4 Bb2:4 D3:4"],
			"tri": "C2:2 C2:2 C3:2 C2:2 C2:2 C3:2 | Ab1:2 Ab1:2 Ab2:2 Ab1:2 Ab1:2 Ab2:2 | F2:2 F2:2 F3:2 F2:2 F2:2 F3:2 | G2:2 G2:2 G3:2 G2:2 G2:2 G3:2 | C2:2 C2:2 C3:2 C2:2 C2:2 G2:2 | Ab1:2 Ab1:2 Ab2:2 Ab1:2 Ab1:2 Eb2:2 | F2:2 F2:2 F3:2 F2:2 F2:2 C3:2 | G2:2 G2:2 G3:2 G2:2 G2:2 D3:2",
			"noise": {"kick": "X...X...X...", "snare": "...X.....X..", "hat": "x.x.x.x.x.x.", "tom": "......X....."},
		},
		"chorus": {
			"p1": ["dance", "C5:6 Eb5:6 | G5:6 C6:6 | Bb5:6 D6:6 | G5:6 F6:6 | Ab5:6 C6:6 | F5:6 A5:6 | G5:6 D6:6 | C6:12"],
			"p2": ["clock", "Eb4:3 G4:3 C5:3 Eb5:3 | G4:3 C5:3 Eb5:3 G5:3 | D4:3 F4:3 Bb4:3 D5:3 | G4:3 Bb4:3 D5:3 G5:3 | C5:3 Eb5:3 Ab5:3 C6:3 | A4:3 C5:3 F5:3 A5:3 | D5:3 G4:3 Bb4:3 D5:3 | C5:4 G4:4 Eb4:4"],
			"tri": "C2:4 C2:4 G2:4 | Eb2:4 Eb2:4 Bb2:4 | Bb1:4 Bb1:4 F2:4 | G2:4 G2:4 D3:4 | Ab1:4 Ab1:4 Eb2:4 | F2:4 F2:4 C3:4 | G2:4 G2:4 D3:4 | C2:4 C2:4 C3:4",
			"noise": {"kick": "X.....X.....", "snare": ".....X.....X", "hat": "x.x.x.x.x.x.", "crash": "X..........."},
		},
	},
	"order": ["intro", "stanza", "dance", "bridge", "gear", "stanza", "chorus"],
}
