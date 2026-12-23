extends TextureRect

## A player's robot in multiplayer, one for each place: in the lobby, beside their board, and on the results when they
## win. It shows how their game goes for a moment, then calms down. Only the first has more than two faces; the
## others smile or don't.

const OPEN = "open"
const HAPPY = "happy"
const PROUD = "proud"  # every lock open
const STUCK = "stuck"  # a try that found nothing new
const LATE = "late"    # out of time

const ROBOTS = [
	{OPEN: preload("res://assets/img/robots/robot1_open.png"), HAPPY: preload("res://assets/img/robots/robot1_happy.png"),
		PROUD: preload("res://assets/img/robots/robot1_happy_handsup.png"), STUCK: preload("res://assets/img/robots/robot1_confused_handsup.png"),
		LATE: preload("res://assets/img/robots/robot1_angry_handsout.png")},
	{OPEN: preload("res://assets/img/robots/robot4_open.png"), HAPPY: preload("res://assets/img/robots/robot4_happy.png")},
	{OPEN: preload("res://assets/img/robots/robot5_open.png"), HAPPY: preload("res://assets/img/robots/robot5_happy.png")},
	{OPEN: preload("res://assets/img/robots/robot6_open.png"), HAPPY: preload("res://assets/img/robots/robot6_happy.png")},
]

var place := 0  # the player's, 0 to 3
var mood := OPEN

static func picture(p:int, m:String) -> Texture2D:
	var faces = ROBOTS[p]
	return faces.get(m, faces[HAPPY] if m == PROUD else faces[OPEN])

func load_robot(p:int, m:String = OPEN) -> void:
	place = p
	mood = m
	texture = picture(p, m)

## Shows mood for a moment; for good when it's PROUD.
func feel(m:String) -> void:
	load_robot(place, m)
	if m == PROUD:
		$Calm.stop()
	else:
		$Calm.start()

func _on_calm_timeout() -> void:
	load_robot(place)
