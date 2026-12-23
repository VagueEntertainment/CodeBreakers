extends ColorRect

## "Vague Entertainment presents": a second, then it fades over the title.

signal done()

const FADE = 1.0

func _on_wait_timeout() -> void:
	var t = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "modulate:a", 0.0, FADE)
	t.tween_callback(_gone)

func _gone() -> void:
	hide()
	done.emit()
