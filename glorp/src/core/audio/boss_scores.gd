extends RefCounted
# Un tema de 8 bits por jefe, con el id del jefe. Formato en chip_composer.gd.

const SCORES: Dictionary = {
	"boss_matriarch": preload("res://src/core/audio/boss_scores/boss_matriarch.gd").SCORE,
	"boss_colossus": preload("res://src/core/audio/boss_scores/boss_colossus.gd").SCORE,
	"boss_seraph": preload("res://src/core/audio/boss_scores/boss_seraph.gd").SCORE,
	"boss_eel": preload("res://src/core/audio/boss_scores/boss_eel.gd").SCORE,
	"boss_bonewright": preload("res://src/core/audio/boss_scores/boss_bonewright.gd").SCORE,
	"boss_archon": preload("res://src/core/audio/boss_scores/boss_archon.gd").SCORE,
	"boss_scorpion": preload("res://src/core/audio/boss_scores/boss_scorpion.gd").SCORE,
	"boss_queen": preload("res://src/core/audio/boss_scores/boss_queen.gd").SCORE,
	"boss_librarian": preload("res://src/core/audio/boss_scores/boss_librarian.gd").SCORE,
}
