extends PanelContainer

## One of four places at the screen (couch co-op). A player joins by pressing A (or Enter) on their own controller
## (or the keyboard), then plays as a guest or logs in with their own account, so their scores and achievements are
## theirs. Player 1 is the SDK's Service; the others are added players (Service.add_player()), each with its own
## login over the same connection.

signal changed(slot:Node)
signal note(text:String)  # how a login goes

const PlayerRobot = preload("res://components/player_robot.gd")
const UserKey = preload("res://addons/thicket_sdk/network/user_key.gd")
const Pads = preload("res://game/pads.gd")

@export var index := 0
var device := ""      # "kb", "pad0".., or "" when free
var sdk = null        # Service, or this slot's ThicketPlayer, once it logs in
var username := ""    # once logged in
var pending := ""     # "login" or "create" while the service answers
var _entered := ["", ""]  # the username and password being tried
var _recovery := ""   # a new account's recovery code, until its player has seen it

func _ready() -> void:
	%Title.text = "player %d" % (index + 1)
	_show_robot()
	if index == 0 and !Engine.is_editor_hint():
		Service.auth.connect(_on_auth)

func is_joined() -> bool:
	return device != ""

func join(dev:String) -> void:
	device = dev
	%Device.text = Pads.device_name(dev).to_lower()
	%Leave.show()
	%Note.text = ""
	_show_player()

## Leaves the place, and logs its player out.
func leave() -> void:
	device = ""
	log_out()
	if sdk != null:
		Service.remove_player(sdk)
	sdk = null
	%Device.text = "press A or enter to join"
	%Leave.hide()
	%Note.text = ""
	_show_player()

func _show_player() -> void:
	%Form.visible = is_joined() and !is_logged_in()
	%Who.visible = is_joined()
	%Who.text = "logged in as %s" % username if is_logged_in() else "playing as a guest"
	_show_robot()
	changed.emit(self)

## Dark while the place is free; it smiles at an account.
func _show_robot() -> void:
	%Robot.load_robot(index, PlayerRobot.HAPPY if is_logged_in() else PlayerRobot.OPEN)
	%Robot.modulate = Color.WHITE if is_joined() else Color(0, 0, 0, 0.5)

## The name on the board and score list.
func player_name() -> String:
	return username if username != "" else "Player %d" % (index + 1)

func is_logged_in() -> bool:
	return username != ""

## This slot's SDK player: Service for player 1, else a player added on this connection (null if it takes one).
func _sdk():
	if index == 0:
		return Service
	if sdk == null:
		sdk = Service.add_player()
		if sdk != null:
			sdk.auth.connect(_on_auth)
	return sdk

func _on_log_in_pressed() -> void:
	log_in(%Username.text, %Password.text)

func _on_sign_up_pressed() -> void:
	sign_up(%Username.text, %Password.text)

## Logs this place's player in. What happens arrives as note() and changed(). Also for the end screen's login box.
func log_in(user:String, password:String) -> void:
	var s = _sdk()
	if s == null:
		_say("This connection takes one account; play as a guest.")
		return
	if user.strip_edges() == "" or password == "":
		_say("Your username and password.")
		return
	pending = "login"
	_entered = [user.strip_edges(), password]
	_say("Logging in…")
	s.account_login(_entered[0], password, false)  # a shared screen: not remembered

func sign_up(user:String, password:String) -> void:
	var s = _sdk()
	if s == null:
		_say("This connection takes one account; play as a guest.")
		return
	if user.strip_edges() == "" or password.length() < UserKey.MIN_PASSWORD:
		_say("A username, and a password of %d or more characters." % UserKey.MIN_PASSWORD)
		return
	pending = "create"
	_entered = [user.strip_edges(), password]
	_say("Making your account…")
	if index == 0:
		Service.account_create(_entered[0], password, "guest")
	else:
		s.act("account_create", [_entered[0], password, "guest"])

func log_out() -> void:
	if !is_logged_in():
		return
	username = ""
	_sdk().account_logout()
	_show_player()

func _say(text:String) -> void:
	%Note.text = text
	note.emit(text)

func _on_auth(type, data) -> void:
	if pending == "" and type != "logout":
		return
	match type:
		"login":
			pending = ""
			username = str(sdk_data().get("username", _entered[0]))
			_entered = ["", ""]
			%Password.text = ""
			_say(_recovery)  # a new account's code stays up: it's shown only once
			_recovery = ""
			_show_player()
		"created":
			_recovery = "Account made. Keep this recovery code safe: %s" % str(data.get("recovery_code", ""))
			_say(_recovery)
			pending = "login"
			_sdk().account_login(_entered[0], _entered[1], false)
		"auth_error":
			pending = ""
			_entered = ["", ""]
			_say((_recovery + "\n" if _recovery != "" else "") + str(data))
			_recovery = ""
		"logout":
			if username != "":
				username = ""
				_show_player()

func sdk_data() -> Dictionary:
	return Service.network_data if index == 0 else (sdk.network_data if sdk != null else {})

## Records score in mode for this player, if logged in (a guest's score isn't kept).
func submit_score(mode:String, score:int) -> void:
	if !is_logged_in():
		return
	if index == 0:
		Service.submit_score(mode, username, score)
	else:
		sdk.submit_score(mode, username, score)

## Unlocks achievement key for this player, if logged in.
func unlock(key:String) -> void:
	if !is_logged_in():
		return
	if index == 0:
		Service.unlock_achievement(key)
	else:
		sdk.act("unlock_achievement", [key])
