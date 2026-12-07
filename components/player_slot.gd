extends PanelContainer

## One of four places at the screen (couch co-op). A player joins by pressing A (or Enter) on their own controller
## (or the keyboard), then plays as a guest or logs in with their own account, so their scores and achievements are
## theirs. Player 1 is the SDK's Service; the others are added players (Service.add_player()), each with its own
## login over the same connection.

signal changed(slot:Node)

const Pads = preload("res://game/pads.gd")

@export var index := 0
var device := ""      # "kb", "pad0".., or "" when free
var sdk = null        # Service, or this slot's ThicketPlayer, once it logs in
var username := ""    # once logged in
var pending := ""     # "login" or "create" while the service answers

func _ready() -> void:
	%Title.text = "Player %d" % (index + 1)
	if index == 0 and !Engine.is_editor_hint():
		Service.auth.connect(_on_auth)

func is_joined() -> bool:
	return device != ""

func join(dev:String) -> void:
	device = dev
	%Device.text = Pads.device_name(dev)
	%Form.show()
	%Who.show()
	%Leave.show()
	%Who.text = "Playing as a guest"
	%Note.text = ""
	changed.emit(self)

func leave() -> void:
	if username != "" and sdk != null:
		sdk.account_logout()
	if sdk != null and index > 0:
		Service.remove_player(sdk)
	sdk = null
	username = ""
	device = ""
	%Device.text = "Press A or Enter to join"
	%Form.hide()
	%Who.hide()
	%Leave.hide()
	%Note.text = ""
	changed.emit(self)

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
	var s = _sdk()
	if s == null:
		%Note.text = "This connection takes one account; play as a guest."
		return
	if %Username.text.strip_edges() == "" or %Password.text == "":
		%Note.text = "Your username and password."
		return
	pending = "login"
	%Note.text = "Logging in…"
	s.account_login(%Username.text.strip_edges(), %Password.text, false)  # a shared screen: not remembered

func _on_sign_up_pressed() -> void:
	var s = _sdk()
	if s == null:
		%Note.text = "This connection takes one account; play as a guest."
		return
	if %Username.text.strip_edges() == "" or %Password.text.length() < 8:
		%Note.text = "A username, and a password of 8 or more characters."
		return
	pending = "create"
	%Note.text = "Making your account…"
	if index == 0:
		Service.account_create(%Username.text.strip_edges(), %Password.text, "guest")
	else:
		s.act("account_create", [%Username.text.strip_edges(), %Password.text, "guest"])

func _on_auth(type, data) -> void:
	if pending == "" and type != "logout":
		return
	match type:
		"login":
			pending = ""
			username = str(sdk_data().get("username", %Username.text.strip_edges()))
			%Password.text = ""
			%Form.hide()
			%Who.text = "Logged in as %s" % username
			%Note.text = ""
			changed.emit(self)
		"created":
			%Note.text = "Account made. Keep this recovery code safe: %s" % str(data.get("recovery_code", ""))
			pending = "login"
			var s = _sdk()
			s.account_login(%Username.text.strip_edges(), %Password.text, false)
		"auth_error":
			pending = ""
			%Note.text = str(data)
		"logout":
			if username != "":
				username = ""
				%Form.visible = is_joined()
				%Who.text = "Playing as a guest"
				changed.emit(self)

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
