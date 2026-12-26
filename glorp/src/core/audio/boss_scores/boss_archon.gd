extends RefCounted
# Arconte Crono-Viscoso: jefe final en mi frigio dominante. Riff cromatico que hace tictac, bajo de
# corcheas sin descanso y un estribillo heroico que nunca termina de resolver.

const SCORE: Dictionary = {
	"bpm": 184.0, "level": 1.05, "loop_from": 1,
	"instruments": {
		"riff": {"duty": [0.25], "decay": 0.10, "sustain": 0.45, "gate": 0.70, "gain": 1.0},
		"low": {"duty": [0.5], "decay": 0.10, "sustain": 0.45, "gate": 0.70, "gain": 0.85},
		"hero": {"duty": [0.125, 0.25], "decay": 0.35, "sustain": 0.75, "vibrato": 0.28, "vib_delay": 0.12, "slide": -1.0, "echo": 0.30, "echo_steps": 3, "gain": 1.05},
		"twin": {"duty": [0.25], "decay": 0.30, "sustain": 0.60, "vibrato": 0.18, "gain": 0.72},
		"clock": {"duty": [0.125], "decay": 0.06, "sustain": 0.10, "gate": 0.6, "echo": 0.5, "echo_steps": 2, "gain": 0.85},
	},
	"patterns": {
		"intro": {
			"p1": ["hero", "E4:4 F4:4 G#4:4 B4:4 | C5:8 B4:4 G#4:4 | A4:4 G#4:4 F4:4 E4:4 | D#5:2 .:2 D#5:2 .:2 D#5:1 D#5:1 D#5:2 F#5:4"],
			"p2": ["low", "E3:2 .:2 E3:2 .:2 E3:2 .:2 E3:2 .:2 | F3:2 .:2 F3:2 .:2 F3:2 .:2 F3:2 .:2 | F3:2 .:2 F3:2 .:2 D3:2 .:2 D3:2 .:2 | B3:2 .:2 B3:2 .:2 B3:1 B3:1 B3:2 A4:4"],
			"tri": "E2:16 | F2:16 | D2:16 | B1:2 .:2 B1:2 .:2 B1:1 B1:1 B1:2 B2:4",
			"noise": {"crash": "X...............X...............X...............X...............", "tom": "................................................x...x...xxx.XXXX"},
		},
		"riff": {
			"p1": ["riff", "E4:1 E4:1 F4:1 E4:1 G#4:1 E4:1 F4:1 E4:1 B4:1 E4:1 A4:1 E4:1 G#4:1 E4:1 F4:1 E4:1 | E4:1 E4:1 F4:1 E4:1 G#4:1 E4:1 F4:1 E4:1 C5:1 E4:1 B4:1 E4:1 A4:1 G#4:1 F4:1 G#4:1 | F4:1 F4:1 A4:1 F4:1 C5:1 F4:1 A4:1 F4:1 E5:1 F4:1 C5:1 F4:1 A4:1 F4:1 C5:1 A4:1 | D4:1 D4:1 F4:1 D4:1 A4:1 D4:1 F4:1 D4:1 D#4:1 F#4:1 A4:1 B4:1 D#5:1 B4:1 A4:1 F#4:1"],
			"p2": ["low", "B3:3 B3:3 B3:2 B3:3 B3:3 A3:2 | B3:3 B3:3 B3:2 C4:3 B3:3 G#3:2 | C4:3 C4:3 C4:2 A3:3 A3:3 C4:2 | A3:3 A3:3 A3:2 B3:2 B3:2 A3:2 F#3:2"],
			"tri": "E2:2 E2:2 E3:2 E2:2 E2:2 E2:2 E3:2 D3:2 | E2:2 E2:2 E3:2 E2:2 E2:2 E2:2 E3:2 E2:2 | F2:2 F2:2 F3:2 F2:2 F2:2 F2:2 F3:2 F2:2 | D2:2 D2:2 D3:2 D2:2 B1:2 B1:2 B2:2 B1:2",
			"noise": {"kick": "X.x.X.x.X.x.X.x.", "snare": "....X.......X..o", "hat": "xoxoxoxoxoxoxoxo"},
		},
		"theme": {
			"p1": ["hero", "E5:6 F5:2 E5:4 D5:2 C5:2 | B4:6 G#4:2 B4:4 E5:4 | F5:6 G5:2 A5:4 G5:2 F5:2 | E5:8 -:4 B4:2 E5:2 | A5:6 G5:2 F5:4 E5:2 D5:2 | G5:6 F5:2 E5:4 D5:2 C5:2 | F5:4 E5:2 D5:4 C5:2 D5:2 F5:2 | D#5:6 F#5:2 B5:8"],
			"p2": ["twin", "C5:6 D5:2 C5:4 B4:2 A4:2 | G#4:6 E4:2 G#4:4 B4:4 | C5:6 E5:2 F5:4 E5:2 C5:2 | B4:8 -:4 G#4:2 B4:2 | F5:6 E5:2 D5:4 C5:2 A4:2 | E5:6 D5:2 C5:4 B4:2 G4:2 | D5:4 C5:2 A4:4 A4:2 A4:2 D5:2 | B4:6 D#5:2 F#5:8"],
			"tri": "A2:2 A2:1 A2:1 A3:2 A2:2 A2:2 A2:1 A2:1 A3:2 A2:2 | E2:2 E2:1 E2:1 E3:2 E2:2 E2:2 E2:1 E2:1 E3:2 E2:2 | F2:2 F2:1 F2:1 F3:2 F2:2 F2:2 F2:1 F2:1 F3:2 F2:2 | E2:2 E2:1 E2:1 E3:2 E2:2 G#2:2 G#2:1 G#2:1 B2:2 G#2:2 | D2:2 D2:1 D2:1 D3:2 D2:2 D2:2 D2:1 D2:1 D3:2 D2:2 | C2:2 C2:1 C2:1 C3:2 C2:2 C2:2 C2:1 C2:1 C3:2 C2:2 | D2:2 D2:1 D2:1 D3:2 D2:2 F2:2 F2:1 F2:1 F3:2 F2:2 | B1:2 B1:1 B1:1 B2:2 B1:2 B1:2 D#2:2 F#2:2 A2:2",
			"noise": {"kick": "X..xX...X..xX.x.", "snare": "....X.......X...", "hat": "x.x.x.x.x.x.x.xx", "crash": "X..............................................................................................................................."},
		},
		"clock": {
			"p1": ["clock", "E6:2 B5:2 E6:2 B5:2 E6:2 B5:2 E6:2 B5:2 | F6:2 C6:2 F6:2 C6:2 F6:2 C6:2 F6:2 C6:2 | E6:2 A#5:2 E6:2 A#5:2 E6:2 A#5:2 E6:2 A#5:2 | D#6:2 A5:2 D#6:2 A5:2 D#6:1 D#6:1 A5:1 A5:1 F#6:1 F#6:1 B6:1 B6:1"],
			"p2": ["hero", ".:4 E4:2 F4:2 G#4:6 F4:2 | A4:8 C5:4 A4:4 | G4:6 A#4:2 C#5:4 E5:4 | D#5:4 B4:4 A4:4 F#4:4"],
			"tri": "E2:8 .:4 E2:2 E2:2 | F2:8 .:4 F2:2 F2:2 | C#2:8 .:4 C#2:2 C#2:2 | B1:4 B1:4 B1:2 B1:2 B1:2 B1:2",
			"noise": {"kick": "X...........x.x.X...........x.x.X...........x.x.X...X...X.X.XXXX", "snare": "........X...............X...............X...............X...XXXX", "hat": "x...x...x...x..."},
		},
	},
	"order": ["intro", "riff", "riff", "theme", "clock", "riff", "theme"],
}
