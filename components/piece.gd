extends Control

## One piece of a code: its colour (none yet: grey), how many times that colour is in the lock's code, and a gold
## tile when it's in the right column. On the picker, the column being changed is outlined. A left click asks for the
## colour before, a right click for the next one.

signal pressed(index:int, step:int)

const EMPTY = Color(0.5, 0.5, 0.5)

var index := 0
var right := false

## color: the piece's colour, or null for none; count: -1 to show none; in_place: a gold tile; cursor: outlined.
func load_piece(i:int, color, count:int = -1, in_place:bool = false, cursor:bool = false) -> void:
	index = i
	right = in_place
	%Dot.self_modulate = color if color is Color else EMPTY
	%Count.text = str(count) if count > 0 else ""
	%Tile.theme_type_variation = &"TileRight" if in_place else &"Tile"
	%Cursor.visible = cursor

## The count keeps to the piece's size, like the Qt version's.
func _on_resized() -> void:
	%Count.add_theme_font_size_override("font_size", maxi(int(size.y * 0.27), 9))

func is_right() -> bool:
	return right

func _on_gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		pressed.emit(index, -1 if event.button_index == MOUSE_BUTTON_LEFT else 1)
