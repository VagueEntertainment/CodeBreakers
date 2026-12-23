extends TextureRect

## A column's bar: it rises behind glass, then turns gold and closes, when the column is found right.

const FRAMES = 79
const SECS = 1.6
const ALPHA = 0.4

var closed := false

func close() -> void:
	if closed:
		return
	closed = true
	modulate.a = ALPHA
	create_tween().tween_method(_frame, 0, FRAMES - 1, SECS)

func _frame(i:int) -> void:
	texture.region.position.x = i * texture.region.size.x
