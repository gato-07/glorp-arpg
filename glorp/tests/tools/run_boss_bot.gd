extends SceneTree


func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	await (load("res://tests/tools/boss_bot.gd") as GDScript).new().go(self)
	quit()
