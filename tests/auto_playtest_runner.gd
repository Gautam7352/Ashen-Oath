extends SceneTree

## Headless/windowed launcher for the live automated playtest bot.

const BotScript := preload("res://tests/auto_playtest.gd")


func _init() -> void:
	var bot := Node.new()
	bot.set_script(BotScript)
	root.add_child(bot)
