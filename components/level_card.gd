extends Control

## The card before a lock: slides up with "level:N", says "start", and slides away. In time attack a robot counts it in.

signal done()  # as it starts to slide away: play begins

const SLIDE = 0.4
const SHOW = 2.0
const START = 0.4
const CLOSED = preload("res://assets/img/robots/ta_closed.png")
const HAPPY = preload("res://assets/img/robots/ta_happy.png")
const OPEN = preload("res://assets/img/robots/ta_open.png")
const GO = preload("res://assets/img/robots/ta_go.png")

var _tween:Tween

func play(level:int, robot:bool) -> void:
	stop()
	%Words.text = "level:%d" % level
	%Robot.visible = robot
	%Robot.texture = CLOSED if level == 1 else HAPPY  # a lock was just opened
	_slide(1.0)
	show()
	_tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_method(_slide, 1.0, 0.0, SLIDE)
	_tween.tween_callback(_set_face.bind(OPEN)).set_delay(SHOW / 2 - SLIDE)
	_tween.tween_callback(_start).set_delay(SHOW / 2)
	_tween.tween_callback(done.emit).set_delay(START)
	_tween.tween_method(_slide, 0.0, 1.0, SLIDE)
	_tween.tween_callback(hide)

## Gone at once, without done.
func stop() -> void:
	if _tween != null:
		_tween.kill()
	hide()

func _start() -> void:
	%Words.text = "start"
	_set_face(GO)

func _set_face(face:Texture2D) -> void:
	%Robot.texture = face

## 0 in the middle of the screen, 1 below it.
func _slide(down:float) -> void:
	anchor_top = 0.35 + 0.85 * down
	anchor_bottom = 0.65 + 0.85 * down
