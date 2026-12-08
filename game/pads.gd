extends RefCounted

## Reads a player's input from any device (couch co-op): the keyboard is one player ("kb": arrows or WASD, Enter or
## Space, Escape), each controller another ("pad0".."pad3": d-pad or left stick, A or Start, B). Mice click the
## boards' own buttons.

const STICK = 0.6
static var _held := {}  # "pad0:x" -> -1, 0, 1: a stick held over, so it moves once per push

## [device, action] for event, action one of left, right, up, down, accept, back; [] if it's none of those.
static func read(e:InputEvent) -> Array:
	if e is InputEventKey and e.pressed and !e.echo:
		var a = {KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right", KEY_UP: "up", KEY_W: "up",
			KEY_DOWN: "down", KEY_S: "down", KEY_ENTER: "accept", KEY_KP_ENTER: "accept", KEY_SPACE: "accept",
			KEY_ESCAPE: "back"}.get(e.physical_keycode, "")
		return ["kb", a] if a != "" else []
	if e is InputEventJoypadButton and e.pressed:
		var a = {JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_DPAD_UP: "up",
			JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_A: "accept", JOY_BUTTON_START: "accept", JOY_BUTTON_B: "back"}.get(e.button_index, "")
		return ["pad%d" % e.device, a] if a != "" else []
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var key = "pad%d:%d" % [e.device, e.axis]
		var dir = 0 if absf(e.axis_value) < STICK else signi(int(signf(e.axis_value)))
		if dir == _held.get(key, 0):
			return []
		_held[key] = dir
		if dir == 0:
			return []
		var a = (["left", "right"] if e.axis == JOY_AXIS_LEFT_X else ["up", "down"])[0 if dir < 0 else 1]
		return ["pad%d" % e.device, a]
	return []

## What a device is called on screen.
static func device_name(device:String) -> String:
	return "Keyboard" if device == "kb" else "Controller %d" % (int(device.trim_prefix("pad")) + 1)
