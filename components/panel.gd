@tool
extends Control

## A panel of the game's: its face (teal, yellow or red as the locks get harder), a grid, a glow and a shadow.

## The faces: teal, yellow, red.
@export var looks:Array[Texture2D] = []:
	set(l):
		looks = l
		_show()
## Which face shows, 0 to 2 (Rules.tier()).
@export_range(0, 2) var tier := 0:
	set(t):
		tier = t
		_show()

func _ready() -> void:
	_show()

func _show() -> void:
	if !is_node_ready() or tier >= looks.size():
		return
	for part in [$Shadow, $Glow, $Face]:
		part.texture = looks[tier]
