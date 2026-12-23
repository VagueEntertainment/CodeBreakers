extends Panel

## One of the lights beside a board: lit once its lock is open.

@export var lit := false:
	set(l):
		lit = l
		theme_type_variation = &"LightOn" if l else &"LightOff"
