extends SceneTree

## Headless/windowed launcher for the multi-persona virtual player simulator.
## Usage:
##   godot --headless --path . -s res://tests/virtual_players_runner.gd
##   godot --headless --path . -s res://tests/virtual_players_runner.gd -- --persona=brawler
##   godot --headless --path . -s res://tests/virtual_players_runner.gd -- --persona=all

const SimScript := preload("res://tests/virtual_players.gd")


func _init() -> void:
	var sim: Node = Node.new()
	sim.name = "VirtualPlayerSimulator"
	sim.set_script(SimScript)
	root.add_child(sim)
