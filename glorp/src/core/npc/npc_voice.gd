class_name NpcVoice
extends RefCounted
## Máquina de escribir con voz: revela un Label letra a letra y emite sílabas del NPC.

const STYLES: Dictionary = {
	"merchant": {"cps": 44.0, "every": 3, "jitter": 0.16, "db": -12.0},
	"trainer": {"cps": 30.0, "every": 3, "jitter": 0.04, "db": -15.0},
	"cook": {"cps": 24.0, "every": 4, "jitter": 0.03, "db": -13.0},
	"juan": {"cps": 35.0, "every": 3, "jitter": 0.05, "db": -12.0},
}

var talking: bool = false

var _npc: String = "merchant"
var _label: Label = null
var _text: String = ""
var _shown: int = 0
var _wait: float = 0.0
var _letters: int = 0


func start(npc_id: String, label: Label, text: String) -> void:
	_npc = npc_id if STYLES.has(npc_id) else "merchant"
	_label = label
	_text = text
	_shown = 0
	_letters = 0
	_wait = 0.05
	talking = text != ""
	label.text = text
	label.visible_characters = 0


func finish() -> void:
	talking = false
	if _label != null:
		_shown = _text.length()
		_label.visible_characters = -1


func tick(delta: float) -> void:
	if not talking:
		return
	var style: Dictionary = STYLES[_npc]
	_wait -= delta
	while _wait <= 0.0 and _shown < _text.length():
		var c: String = _text[_shown]
		_shown += 1
		_wait += 1.0 / float(style["cps"])
		if c in [".", "…", "!", "?", ":"]:
			_wait += 0.16
		elif c in [",", ";"]:
			_wait += 0.07
		elif c != " ":
			if _letters % int(style["every"]) == 0:
				SoundManager.play_sfx("voice_%s%s" % [_npc, "2" if randf() < 0.4 else ""], float(style["jitter"]), float(style["db"]))
			_letters += 1
	_label.visible_characters = _shown
	if _shown >= _text.length():
		finish()
