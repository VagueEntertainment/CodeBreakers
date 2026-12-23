extends PanelContainer

## Logging in from the end screen, to put a score on an account.

signal log_in(username:String, password:String)
signal sign_up(username:String, password:String)
signal log_out()

## username: who is logged in, or "".
func open(username:String) -> void:
	%Note.text = ""
	load_player(username)
	show()
	%Username.grab_focus()

func load_player(username:String) -> void:
	%Title.text = "log in" if username == "" else "logged in as %s" % username
	%LogOut.visible = username != ""

func note(text:String) -> void:
	%Note.text = text

func _on_password_text_submitted(_text:String) -> void:
	_on_log_in_pressed()

func _on_log_in_pressed() -> void:
	log_in.emit(%Username.text, %Password.text)

func _on_sign_up_pressed() -> void:
	sign_up.emit(%Username.text, %Password.text)

func _on_log_out_pressed() -> void:
	log_out.emit()

func _on_close_pressed() -> void:
	%Password.text = ""
	hide()
