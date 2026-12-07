extends PanelContainer

## One piece of a code: its colour (none yet: grey), how many times that colour is in the lock's code, and a gold
## frame when it's in the right column. On the picker, the column being changed is outlined, and a click picks it.

signal pressed(index:int)

const GOLD = Color(1, 0.8, 0.1)
const CURSOR = Color(0.3, 0.8, 1)

var index := 0
var right := false

## color: the piece's colour, or null for none; count: -1 to show none; in_place: a gold frame; cursor: outlined.
func load_piece(i:int, color, count:int = -1, in_place:bool = false, cursor:bool = false) -> void:
	index = i
	right = in_place
	%Dot.self_modulate = color if color is Color else Color(0.45, 0.45, 0.5)
	%Count.text = str(count) if count > 0 else ""
	var frame = get_theme_stylebox("panel").duplicate()
	frame.border_color = CURSOR if cursor else (GOLD if in_place else Color(0.4, 0.4, 0.45))
	frame.bg_color = Color(GOLD, 0.5) if in_place else Color(0.25, 0.25, 0.3, 0.6)
	add_theme_stylebox_override("panel", frame)

func is_right() -> bool:
	return right

func _on_gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(index)
