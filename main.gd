extends Control

## CodeBreakers: the title, then the challenges (standard, time attack, random), the game, its results and the high
## scores, as in the Qt version. A single player goes straight to a challenge and may log in at the end to keep the
## score; in multiplayer up to four join in the lobby first (each on their own controller or the keyboard, as a guest
## or with their own account) and play side by side.[br][br]
## On an arcade the location's settings apply (Service.request_app_settings): the pieces' palette and the difficulty.
## Logged-in players' scores and achievements go on their accounts; a guest's aren't kept.

const Rules = preload("res://game/rules.gd")
const Pads = preload("res://game/pads.gd")
const Board = preload("res://components/board.tscn")
const ScoreRow = preload("res://components/score_row.tscn")
const PlayerRobot = preload("res://components/player_robot.gd")
const MODE_ORDER = ["story", "time_attack", "random"]  # %ScoreMode's order
const HALL = preload("res://assets/img/background_hall.webp")
const DOOR = preload("res://assets/img/background_door.webp")
const BACKGROUNDS = {"Lobby": preload("res://assets/img/background_lobby.webp"), "Game": DOOR, "End": DOOR}  # others: HALL

## The robot on the results: [the mode's last lock opened, or not].
const END_ROBOTS = {
	"story": [preload("res://assets/img/robots/rb1_angry_handsout.png"), preload("res://assets/img/robots/rb1_happy_handsup.png")],
	"time_attack": [preload("res://assets/img/robots/robot3_happy.png"), preload("res://assets/img/robots/robot3_open.png")],
	"random": [preload("res://assets/img/robots/rb1_happy.png"), preload("res://assets/img/robots/rb1_happy.png")],
}

## Achievements, declared for the game with these keys in the Dashboard: Developer page > CodeBreakers' Details >
## Achievements (see README).
const ACHIEVEMENTS = {
	"first_lock": "Crack your first croma lock",
	"quick_crack": "Crack a lock in two tries or fewer",
	"story_complete": "Open all 16 croma locks",
	"time_attack_complete": "Beat time attack",
	"random_ten": "Crack 10 locks in one random game",
	"full_crew": "Crack a lock with four players at the screen",
}

var mode := "story"
var multi := false     # from the lobby, or a single player
var settings := {"palette": null, "difficulty": "normal"}  # the location's, over the game's own
var boards:Array = []
var unlocked := {}     # slot index -> {key: true}, this game
var saved := false     # a single player's score is on their account
var save_after := false  # they pressed save, and are logging in

func _ready() -> void:
	theme_fallback()
	Config.ensure_loaded()
	%Version.text = str(Config.data.project.version)
	for k in settings:
		var declared = Config.data.get("shared", {}).get(k)
		if declared is Dictionary and declared.has("default"):
			settings[k] = declared.default
	Service.from_peer.connect(_on_from_peer)
	Service.request_app_settings()  # on an arcade: its location's choices
	show_screen("Title")

## Robotica has only lower case letters, digits and a few signs: Godot's own font fills in, and writes the small print.
func theme_fallback() -> void:
	var t = ThemeDB.get_project_theme()
	t.default_font.fallbacks = [ThemeDB.fallback_font]
	for type in ["Plain", "PlainNote", "TooltipLabel"]:
		t.set_font("font", type, ThemeDB.fallback_font)

func _on_splash_done() -> void:
	if %Title.visible:
		%SinglePlayer.grab_focus()

func show_screen(which:String) -> void:
	for s in [%Title, %Challenges, %Lobby, %Game, %End, %Scores]:
		s.visible = s.name == which
	%Background.texture = BACKGROUNDS.get(which, HALL)
	%LoginBox.hide()
	if which == "Title":
		clear_boards()
	var first = {"Title": %SinglePlayer, "Challenges": %Standard, "End": %Again, "Scores": %ScoresBack}.get(which)
	if first != null and !%Splash.visible:
		first.grab_focus()

func clear_boards() -> void:
	for b in boards:
		%Boards.remove_child(b)
		b.queue_free()
	boards = []

func slots() -> Array:
	return %Slots.get_children()

func joined() -> Array:
	return slots().filter(func(s): return s.is_joined())

#### Menus and the lobby

func _on_single_player_pressed() -> void:
	multi = false
	open_challenges()

func _on_multiplayer_pressed() -> void:
	multi = true
	show_screen("Lobby")
	_on_slot_changed(null)

func open_challenges() -> void:
	show_screen("Challenges")

func start_mode(m:String) -> void:
	mode = m
	start_game()

func _on_slot_changed(slot) -> void:
	%Start.disabled = joined().is_empty()
	if slot == null:
		return
	if !slot.is_logged_in():
		%LoginBox.load_player("")
	elif !boards.is_empty():
		for key in unlocked.get(slot.index, {}):
			slot.unlock(key)  # earned in this game, before logging in
	if %End.visible and !multi and slot.index == 0:
		if save_after and slot.is_logged_in():
			save_score()
		save_after = false
		show_mine()

func _input(event:InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit and event is InputEventKey:
		return  # typing a username or password
	var r = Pads.read(event)
	if r.is_empty():
		return
	var device = r[0]
	var action = r[1]
	if %Lobby.visible:
		_lobby_input(device, action)
	elif %Game.visible:
		for b in boards:
			if !multi or str(b.player.get("device", "")) == device:  # a single player may use any
				b.handle(action)
				get_viewport().set_input_as_handled()
	elif action == "back" and !%Title.visible:
		if %LoginBox.visible:
			%LoginBox.hide()
		else:
			show_screen("Lobby" if %Challenges.visible and multi else "Title")
		get_viewport().set_input_as_handled()

## In the lobby: accept joins a free slot, or (by a player already in) goes on to the challenges; back leaves.
func _lobby_input(device:String, action:String) -> void:
	var mine = slots().filter(func(s): return s.device == device)
	if action == "accept":
		if mine.is_empty():
			var free = slots().filter(func(s): return !s.is_joined())
			if !free.is_empty():
				free[0].join(device)
		else:
			open_challenges()
		get_viewport().set_input_as_handled()
	elif action == "back" and !mine.is_empty():
		mine[0].leave()
		get_viewport().set_input_as_handled()

#### The game

func start_game() -> void:
	var players = joined() if multi else [slots()[0]]
	if players.is_empty():
		return
	clear_boards()
	unlocked = {}
	saved = false
	save_after = false
	var seed = randi()
	var pal = Rules.palette(settings.palette)
	show_screen("Game")
	for s in players:
		var b = Board.instantiate()
		%Boards.add_child(b)
		b.start({"slot": s.index, "name": s.player_name(), "device": s.device if multi else _solo_device(), "solo": !multi},
			mode, seed, str(settings.difficulty), pal)
		b.lock_cracked.connect(_on_lock_cracked)
		b.done.connect(_on_board_done)
		boards.append(b)
	%GameNote.text = Rules.MODES[mode].name.to_lower() + (" - %d players" % players.size() if players.size() > 1 else "")
	Service.request_scores(mode, 10)  # the hiscore

## What a single player's hint is about.
func _solo_device() -> String:
	return "pad0" if !Input.get_connected_joypads().is_empty() else "kb"

func slot_of(board:Node) -> Node:
	return slots()[int(board.player.slot)]

func _on_lock_cracked(board:Node, level:int, guesses:int) -> void:
	var s = slot_of(board)
	unlock(s, "first_lock")
	if guesses <= 2:
		unlock(s, "quick_crack")
	if boards.size() == 4:
		unlock(s, "full_crew")
	if mode == "random" and board.cracked >= 10:
		unlock(s, "random_ten")
	if Rules.finished(mode, level):
		unlock(s, {"story": "story_complete", "time_attack": "time_attack_complete"}.get(mode, ""))

func unlock(slot:Node, key:String) -> void:
	if key == "" or unlocked.get(slot.index, {}).has(key):
		return
	unlocked.get_or_add(slot.index, {})[key] = true
	slot.unlock(key)

func _on_board_done(_board:Node) -> void:
	if boards.all(func(b): return b.finished):
		end_game()

## Results. Several players: best score first, and logged-in players' scores are kept. A single player sees their
## score and may save it, logging in first if they haven't.
func end_game() -> void:
	for b in boards:
		b.stop()
	fill(%Results, [])
	fill(%EndScores, [])
	var ranked = boards.duplicate()
	ranked.sort_custom(func(a, b): return a.score > b.score)
	var opened = Rules.MODES[mode].locks > 0 and ranked.any(func(b): return b.complete)
	%EndTitle.text = "access granted" if opened else "game over"
	%EndRobot.texture = END_ROBOTS[mode][0 if opened else 1]
	%Mine.visible = !multi
	%Save.visible = !multi
	%Results.visible = multi
	if multi:
		%EndRobot.texture = PlayerRobot.picture(slot_of(ranked[0]).index, PlayerRobot.PROUD)  # the winner's
		var kept = 0
		var rows = []
		for i in ranked.size():
			var b = ranked[i]
			rows.append([str(i + 1), str(b.player.name), "%d lock%s" % [b.cracked, "" if b.cracked == 1 else "s"], str(b.score)])
			if slot_of(b).is_logged_in():
				slot_of(b).submit_score(mode, b.score)
				kept += 1
		fill(%Results, rows)
		%EndNote.text = "Scores kept for players who logged in." if kept > 0 else "Log in before a game to keep your score."
	else:
		show_mine()
		if slots()[0].is_logged_in():
			save_score()
	show_screen("End")
	Service.request_scores(mode, 10)

## A single player's name and score on the results.
func show_mine() -> void:
	var s = slots()[0]
	%EndName.text = s.player_name().to_lower().left(16)
	%EndScore.text = str(boards[0].score) if !boards.is_empty() else ""
	%Save.disabled = saved
	%Save.text = "saved" if saved else "save"
	%EndNote.text = "" if s.is_logged_in() else "Log in to keep your score."

func save_score() -> void:
	if saved or boards.is_empty():
		return
	saved = true
	slots()[0].submit_score(mode, boards[0].score)
	show_mine()

func _on_save_pressed() -> void:
	if slots()[0].is_logged_in():
		save_score()
		return
	save_after = true
	_on_edit_pressed()

func _on_edit_pressed() -> void:
	%LoginBox.open(slots()[0].username)

func _on_login_box_log_in(username:String, password:String) -> void:
	slots()[0].log_in(username, password)

func _on_login_box_sign_up(username:String, password:String) -> void:
	slots()[0].sign_up(username, password)

func _on_login_box_log_out() -> void:
	slots()[0].log_out()

## How player 1's login goes. "" is the end of it: the box closes, unless it holds a new account's recovery code.
func _on_slot_note(text:String) -> void:
	%LoginBox.note(text)
	if text == "" and %LoginBox.visible:
		%LoginBox.hide()
		%Again.grab_focus()

## list's rows, each [rank, who, detail, score].
func fill(list:Node, rows:Array) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for r in rows:
		var row = ScoreRow.instantiate()
		list.add_child(row)
		row.load_row(r[0], r[1], r[2], r[3])

#### High scores and achievements

func open_scores() -> void:
	show_screen("Scores")
	_on_score_mode_item_selected(%ScoreMode.selected)
	if Service.network_data.get("id", "") != "":
		Service.request_my_achievements(str(Config.data.project.rdns))

func _on_score_mode_item_selected(i:int) -> void:
	%ScoresNote.text = "Loading…"
	Service.request_scores(MODE_ORDER[maxi(i, 0)], 10)

func score_rows(list:Array) -> Array:
	var rows = []
	for i in list.size():
		rows.append([str(i + 1), str(list[i].get("player", "")), str(list[i].get("created_on", "")).left(10), str(list[i].get("score", 0))])
	return rows

func show_scores(list:Array) -> void:
	fill(%ScoreList, score_rows(list))
	%BestName.text = str(list[0].get("player", "")).to_lower() if !list.is_empty() else ""
	%BestScore.text = str(list[0].get("score", 0)) if !list.is_empty() else ""
	%ScoresNote.text = "" if !list.is_empty() else "No scores yet."

func show_achievements(list:Array) -> void:
	fill(%AchievementList, list.map(func(a): return ["★", str(a.get("title", a.get("key", ""))), "", "%d pts" % int(a.get("points", 0))]))

func _on_from_peer(_id, type, data) -> void:
	match type:
		"scores":
			var list = data.get("scores", [])
			if %Scores.visible:
				if data.get("mode", MODE_ORDER[%ScoreMode.selected]) == MODE_ORDER[%ScoreMode.selected]:
					show_scores(list)
			elif data.get("mode", mode) == mode:
				if %End.visible:
					fill(%EndScores, score_rows(list))
				for b in boards:
					b.set_hiscore(int(list[0].get("score", 0)) if !list.is_empty() else 0)
		"score_submitted":
			if %End.visible:
				Service.request_scores(mode, 10)  # with this one in it
		"my_achievements":
			show_achievements(data.get("achievements", []))
		"app_settings":
			var s = data.get("settings", {})
			for k in settings:
				if s is Dictionary and s.get(k) != null:
					settings[k] = s[k]

func _on_quit_pressed() -> void:
	get_tree().quit()
