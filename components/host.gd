extends Control

## The robot beside a lone player's board: bobs, and says its line in its line's pose (game/lines.gd). Standard and
## random locks are RB1's; time attack has its own robot, with two faces.

const RB1 = [preload("res://assets/img/robots/rb1_open.png"), preload("res://assets/img/robots/rb1_happy.png"),
	preload("res://assets/img/robots/rb1_open_pointing.png"), preload("res://assets/img/robots/rb1_happy_pointing.png"),
	preload("res://assets/img/robots/rb1_happy_handsup.png"), preload("res://assets/img/robots/rb1_confused_handsup.png"),
	preload("res://assets/img/robots/rb1_confused_handsout.png"), preload("res://assets/img/robots/rb1_angry_handsup.png"),
	preload("res://assets/img/robots/rb1_angry_handsout.png")]
const TIMER = [preload("res://assets/img/robots/robot2_open.png"), preload("res://assets/img/robots/robot2_happy.png")]

var mode := "story"
var pose := 0

func _ready() -> void:
	var t = create_tween().set_loops().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_method(_bob, -1.0, 1.0, 2.0)
	t.tween_method(_bob, 1.0, -1.0, 2.0)

func _bob(at:float) -> void:
	%Robot.offset_left = -375.0 + 5.0 * at
	%Robot.offset_right = 5.0 * at
	%Robot.offset_top = -4.0 * at
	%Robot.offset_bottom = -4.0 * at

func start(m:String) -> void:
	mode = m
	hush()

func say(words:String, p:int) -> void:
	show_pose(p)
	%Words.text = words
	%Speech.show()
	%Voice.play()

func hush() -> void:
	%Speech.hide()
	show_pose(0)

func show_pose(p:int) -> void:
	pose = p
	%Robot.texture = RB1[p] if mode != "time_attack" else TIMER[1 if p == 1 else 0]
