extends Control

## CodeBreakers: the title, the lobby where up to four players join (each on their own controller or the keyboard,
## as a guest or with their own account), the boards side by side, the results and the high scores.[br][br]
## On an arcade the location's settings apply (Service.request_app_settings): the pieces' palette and the difficulty.
## Logged-in players' scores and achievements go on their accounts; a guest's aren't kept.

const Rules = preload("res://game/rules.gd")
const Pads = preload("res://game/pads.gd")
const Board = preload("res://components/board.tscn")
const ScoreRow = preload("res://components/score_row.tscn")
const MODE_ORDER = ["story", "time_attack", "random"]  # %ScoreMode's order

## Achievements, declared for the game on the Dashboard with these keys (see README).
const ACHIEVEMENTS = {
	"first_lock": "Crack your first croma lock",
	"quick_crack": "Crack a lock in two tries or fewer",
	"story_complete": "Open all 16 croma locks",
	"time_attack_complete": "Beat time attack",
	"random_ten": "Crack 10 locks in one random game",
	"full_crew": "Crack a lock with four players at the screen",
}

var mode := "story"
var settings := {"palette": null, "difficulty": "normal"}  # the location's, over the game's own
var boards:Array = []
var unlocked := {}  # slot index -> {key: true}, this session

func _ready() -> void:
	Config.ensure_loaded()
	for k in settings:
		var declared = Config.data.get("shared", {}).get(k)
		if declared is Dictionary and declared.has("default"):
			settings[k] = declared.default
	Service.from_peer.connect(_on_from_peer)
	Service.request_app_settings()  # on an arcade: its location's choices
	show_screen("Title")
	%Story.grab_focus()

func show_screen(which:String) -> void:
	for s in [%Title, %Lobby, %Game, %End, %Scores]:
		s.visible = s.name == which
	if which == "Title":
		for b in boards:
			b.queue_free()
		boards = []

func slots() -> Array:
	return %Slots.get_children()

func joined() -> Array:
	return slots().filter(func(s): return s.is_joined())

#### Lobby

func open_lobby(m:String) -> void:
	mode = m
	%LobbyTitle.text = Rules.MODES[m].name.to_lower()
	show_screen("Lobby")
	_on_slot_changed(null)

func _on_slot_changed(_slot) -> void:
	%Start.disabled = joined().is_empty()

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
			if str(b.player.get("device", "")) == device:
				b.handle(action)
				get_viewport().set_input_as_handled()

## In the lobby: accept joins a free slot, or (by a player already in) starts; back leaves.
func _lobby_input(device:String, action:String) -> void:
	var mine = slots().filter(func(s): return s.device == device)
	if action == "accept":
		if mine.is_empty():
			var free = slots().filter(func(s): return !s.is_joined())
			if !free.is_empty():
				free[0].join(device)
		elif !joined().is_empty():
			start_game()
		get_viewport().set_input_as_handled()
	elif action == "back" and !mine.is_empty():
		mine[0].leave()
		get_viewport().set_input_as_handled()

#### The game

func start_game() -> void:
	var players = joined()
	if players.is_empty():
		return
	for b in boards:
		b.queue_free()
	boards = []
	%Boards.columns = 1 if players.size() == 1 else 2
	var seed = randi()
	var pal = Rules.palette(settings.palette)
	for s in players:
		var b = Board.instantiate()
		%Boards.add_child(b)
		b.start({"slot": s.index, "name": s.player_name(), "device": s.device}, mode, seed, str(settings.difficulty), pal)
		b.lock_cracked.connect(_on_lock_cracked)
		b.done.connect(_on_board_done)
		boards.append(b)
	%GameNote.text = "%s · %d player%s" % [Rules.MODES[mode].name, players.size(), "" if players.size() == 1 else "s"]
	show_screen("Game")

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

## Results: best score first; logged-in players' scores are kept.
func end_game() -> void:
	for c in %Results.get_children():
		%Results.remove_child(c)
		c.queue_free()
	var ranked = boards.duplicate()
	ranked.sort_custom(func(a, b): return a.score > b.score)
	var kept = 0
	for i in ranked.size():
		var b = ranked[i]
		var s = slot_of(b)
		var row = ScoreRow.instantiate()
		%Results.add_child(row)
		row.load_row(str(i + 1), str(b.player.name), "%d lock%s" % [b.cracked, "" if b.cracked == 1 else "s"], str(b.score))
		if s.is_logged_in():
			s.submit_score(mode, b.score)
			kept += 1
	%EndTitle.text = "access granted" if ranked.any(func(b): return b.finished and Rules.MODES[mode].locks > 0) else "game over"
	%EndNote.text = "Scores kept for players who logged in." if kept > 0 else "Log in before a game to keep your score."
	show_screen("End")

#### High scores and achievements

func open_scores() -> void:
	show_screen("Scores")
	_on_score_mode_item_selected(%ScoreMode.selected)
	if Service.network_data.get("id", "") != "":
		Service.request_my_achievements(str(Config.data.project.rdns))

func _on_score_mode_item_selected(i:int) -> void:
	%ScoresNote.text = "Loading…"
	Service.request_scores(MODE_ORDER[maxi(i, 0)], 10)

func show_scores(list:Array) -> void:
	for c in %ScoreList.get_children():
		%ScoreList.remove_child(c)
		c.queue_free()
	for i in list.size():
		var r = ScoreRow.instantiate()
		%ScoreList.add_child(r)
		r.load_row(str(i + 1), str(list[i].get("player", "")), str(list[i].get("created_on", "")).left(10), str(list[i].get("score", 0)))
	%ScoresNote.text = "" if !list.is_empty() else "No scores yet."

func show_achievements(list:Array) -> void:
	for c in %AchievementList.get_children():
		%AchievementList.remove_child(c)
		c.queue_free()
	for a in list:
		var r = ScoreRow.instantiate()
		%AchievementList.add_child(r)
		r.load_row("★", str(a.get("title", a.get("key", ""))), str(a.get("about", "")), "%d pts" % int(a.get("points", 0)))

func _on_from_peer(_id, type, data) -> void:
	match type:
		"scores":
			if %Scores.visible:
				show_scores(data.get("scores", []))
		"my_achievements":
			show_achievements(data.get("achievements", []))
		"app_settings":
			var s = data.get("settings", {})
			for k in settings:
				if s is Dictionary and s.get(k) != null:
					settings[k] = s[k]

func _on_quit_pressed() -> void:
	get_tree().quit()
