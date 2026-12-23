extends SceneTree
## CodeBreakers' headless tests: the rules, and the real scenes driven as players would. No server.
## Run by tests/run.sh.
var fails = 0
func ok(what, cond, detail = ""):
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", what, str(detail)])
	if !cond: fails += 1

func key(code:int) -> InputEventKey:
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e

func pad(device:int, button:int) -> InputEventJoypadButton:
	var e = InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = true
	return e

## A player's place that is logged in without a server, and notes what it would send.
func _slot_double() -> GDScript:
	var g = GDScript.new()
	g.source_code = """extends "res://components/player_slot.gd"
var sent := []
func submit_score(mode, score):
	sent.append(["score", mode, score])
func unlock(key):
	if is_logged_in():
		sent.append(["unlock", key])
"""
	g.reload()
	return g

func _init():
	await process_frame
	var Rules = load("res://game/rules.gd")
	var a = Rules.lock(3, "story", 42)
	ok("the same lock for the same seed and level", a == Rules.lock(3, "story", 42) and a != Rules.lock(4, "story", 42))
	ok("story: 4 columns, colours grow with the level", a.columns == 4 and a.colors == 5 and Rules.lock(9, "story", 1).columns == 6
		and Rules.lock(9, "story", 1).colors == 7, a)
	ok("difficulty: easy one colour fewer, hard one more (3 to 7)", Rules.lock(3, "story", 1, "easy").colors == 4
		and Rules.lock(3, "story", 1, "hard").colors == 6 and Rules.lock(1, "story", 1, "easy").colors == 3)
	var r = Rules.lock(5, "random", 7)
	ok("random: 4-5 columns, 4-6 colours", r.columns in [4, 5] and r.colors >= 4 and r.colors <= 6 and r.code.all(func(c): return c >= 1 and c <= r.colors))
	var s = Rules.score([1, 2, 2, 3], [1, 2, 3, 3], [], 1)
	ok("score: right columns, colour counts, 10 a column", s.correct == [true, true, false, true] and s.counts == [1, 2, 1, 1]
		and s.points == 30 and !s.solved, s)
	var s2 = Rules.score([1, 2, 2, 3], [1, 2, 2, 3], s.found, 2)
	ok("...only new right columns score; solved early earns the bonus", s2.solved and s2.points == 10 and s2.bonus == 100 * (8 - 2), s2)
	ok("story ends at lock 16, time attack at 10, random never", Rules.finished("story", 16) and !Rules.finished("story", 15)
		and Rules.finished("time_attack", 10) and !Rules.finished("random", 99))
	ok("palette: the location's if it's 7 colours, else the game's", Rules.palette(["#000000"]).size() == 7
		and Rules.palette(["#000001", "#000002", "#000003", "#000004", "#000005", "#000006", "#000007"])[0] == Color.html("#000001"))

	ok("locks look harder after 5 and after 10", [1, 5, 6, 10, 11, 16].map(func(l): return Rules.tier(l)) == [0, 0, 1, 1, 2, 2])
	var PlayerRobot = load("res://components/player_robot.gd")
	var Lines = load("res://game/lines.gd")
	ok("the robots have a line for every standard and time attack lock, none for random", Lines.LINES.story.size() == 16
		and Lines.LINES.time_attack.size() == 10 and Lines.line("random", 1) == [] and Lines.line("story", 5)[1] == Lines.CONFUSED_HANDS_UP)
	var Pads = load("res://game/pads.gd")
	ok("keyboard: arrows and Enter", Pads.read(key(KEY_LEFT)) == ["kb", "left"] and Pads.read(key(KEY_ENTER)) == ["kb", "accept"])
	ok("controllers: each its own device", Pads.read(pad(2, JOY_BUTTON_A)) == ["pad2", "accept"] and Pads.read(pad(0, JOY_BUTTON_DPAD_UP)) == ["pad0", "up"])
	ok("the menus' buttons take Enter, and any controller's A and Start", [key(KEY_ENTER), pad(0, JOY_BUTTON_A), pad(3, JOY_BUTTON_START)].all(func(e):
		e.set("keycode", KEY_ENTER)
		return InputMap.event_is_action(e, "ui_accept")))
	var stick = InputEventJoypadMotion.new()
	stick.device = 1
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.9
	var first = Pads.read(stick)
	ok("a stick push moves once", first == ["pad1", "right"] and Pads.read(stick) == [], first)

	# A board among several, driven by its player's device
	var frame = Control.new()
	frame.size = Vector2(1264, 660)
	root.add_child(frame)
	var b = load("res://components/board.tscn").instantiate()
	frame.add_child(b)
	b.size = frame.size
	b.start({"slot": 0, "name": "Amy", "device": "kb"}, "story", 5, "normal", Rules.palette(null))
	await process_frame
	ok("a board starts at lock 1 of 16 with an empty picker, ready", b.get_node("%Lock").text == "1/16" and b.get_node("%Picker").get_child_count() == 4
		and !b.waiting and b.get_node("%Try").disabled and !b.get_node("%Host").visible)
	b.handle("accept")
	ok("it won't try a code with an empty column", b.get_node("%History").get_child_count() == 0 and "every column" in b.get_node("%Message").text)
	b.handle("down")
	ok("down from an empty piece gives the last colour, and beeps", b.picks[0] == b.current.colors and b.get_node("%Beep").playing)
	b.get_node("%Picker").get_child(0).pressed.emit(0, 1)
	ok("a right click asks for the next colour, round to the first", b.picks[0] == 1)
	b.get_node("%Picker").get_child(0).pressed.emit(0, -1)
	ok("a left click for the one before", b.picks[0] == b.current.colors)
	b.picks[0] = 0
	var code = b.current.code.duplicate()
	for i in code.size():
		for n in code[i]:
			b.handle("up")
		b.handle("right")
	ok("up sets colours, right moves on; then execute is ready", b.picks == code and !b.get_node("%Try").disabled and b.get_node("%ExecuteGlow").visible, [b.picks, code])
	b.handle("accept")
	ok("the right code opens the lock: on to lock 2, with the bonus", b.level == 2 and b.cracked == 1 and b.score == 40 + 100 * 7, [b.level, b.score])
	ok("...it sounds, says in how many tries, and a light goes on", b.get_node("%Confirm").playing and "Cracked in 1!" in b.get_node("%Message").text
		and b.get_node("%Lights").get_children().filter(func(l): return l.lit) == [b.get_node("%Lights").get_child(15)])
	b.picks = b.current.code.duplicate()
	var wrong = b.picks[0] % b.current.colors + 1
	b.picks[0] = wrong
	b.try()
	var row = b.get_node("%History").get_child(0)
	ok("a wrong try is listed, its right pieces on gold", row.pieces().size() == 4 and !row.pieces()[0].is_right() and row.pieces()[1].is_right())
	ok("right columns stay for the next try, the others empty", b.picks[0] == 0 and b.picks.slice(1) == b.current.code.slice(1) and b.get_node("%Try").disabled)
	ok("...and close", !b.get_node("%ColumnLocks").get_child(0).closed and b.get_node("%ColumnLocks").get_child(1).closed)
	b.handle("right")
	ok("the cursor passes over them", b.cursor == 0)
	b._on_piece_pressed(1, 1)
	ok("...and a click doesn't change them", b.picks[1] == b.current.code[1])
	await create_timer(0.5).timeout
	ok("bars keep to their own columns, behind the tries", absf(b.get_node("%ColumnLocks").get_child(1).size.x - b.tile()) < 1.0
		and b.get_node("%ColumnLocks").get_index() < b.get_node("%Scroll").get_index() and b.get_node("%ColumnLocks").get_child(0).modulate.a == 0.0)
	ok("the try has slid in above the code", absf(row.size.y - b.tile()) < 1.0 and row.get_global_rect().end.y <= b.get_node("%Picker").global_position.y + 1, row.get_global_rect())
	ok("the code fits on the board", b.get_node("%Picker").get_global_rect().end.y < b.get_node("%Panel").get_global_rect().end.y)
	b.level = 5
	b.next_lock()
	ok("lock 6 turns the board yellow", b.get_node("%Panel").tier == 1 and b.get_node("%Try").theme_type_variation == &"ExecuteYellow")
	b.level = 15
	b.next_lock()
	b.picks = b.current.code.duplicate()
	b.try()
	ok("lock 16 is the last, and every light is on", b.finished and b.complete and b.get_node("%Lights").get_children().all(func(l): return l.lit))
	b.queue_free()

	# A single player's board: the robot, the card, then play
	var one = load("res://components/board.tscn").instantiate()
	frame.add_child(one)
	one.start({"slot": 0, "name": "Amy", "device": "kb", "solo": true}, "story", 5, "normal", Rules.palette(null))
	ok("alone, standard mode waits for the robot", one.waiting and !one.get_node("%Picker").visible and one.get_node("%Info").visible)
	one._on_piece_pressed(0, 1)
	one.handle("up")
	ok("...and takes no colours yet", one.picks[0] == 0)
	one.get_node("%Intro").timeout.emit()
	ok("RB1 speaks, in its pose, with a sound", "hello there" in one.get_node("%Host/%Words").text and one.get_node("%Host/%Speech").visible
		and one.get_node("%Host").pose == Lines.HAPPY and one.get_node("%Host/%Voice").playing)
	one.get_node("%Intro").timeout.emit()
	ok("then the card", one.get_node("%LevelCard").visible and one.get_node("%LevelCard/%Words").text == "level:1" and !one.get_node("%Host/%Speech").visible)
	await create_timer(2.6).timeout
	ok("then play", !one.waiting and one.get_node("%Picker").visible)
	one.next_lock()
	one.get_node("%Intro").timeout.emit()
	one.handle("accept")
	ok("accept skips the robot", !one.waiting and !one.get_node("%Host/%Speech").visible and one.get_node("%Intro").is_stopped())
	one.set_hiscore(900)
	ok("the panel keeps the score", one.get_node("%Level").text == "level:2" and one.get_node("%Turn").text == "turn:0" and one.get_node("%Hiscore").text == "hiscore:900")
	one.queue_free()

	var t = load("res://components/board.tscn").instantiate()
	frame.add_child(t)
	t.start({"slot": 0, "name": "Amy", "device": "kb", "solo": true}, "time_attack", 5, "normal", Rules.palette(null))
	ok("time attack doesn't wait, but its clock does", !t.waiting and t.get_node("%Seconds").is_stopped() and t.get_node("%ClockFace").visible and !t.get_node("%Padlock").visible)
	t.get_node("%LevelCard").done.emit()
	ok("...until the card goes", !t.get_node("%Seconds").is_stopped())
	t.get_node("%Seconds").timeout.emit()
	ok("the hand moves a second", t.secs_left == 44 and is_equal_approx(t.get_node("%Hand").rotation, deg_to_rad(6)))
	t.level = 2
	t.score = 500
	t.secs_left = 1
	t._on_seconds_timeout()
	ok("out of time: back a lock, and 400 points", t.level == 1 and t.score == 100 and "Out of time" in t.get_node("%Message").text, t.level)
	frame.queue_free()

	# The game, alone
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	ok("the splash shows over the title", m.get_node("%Splash").visible and m.get_node("%Title").visible)
	m.get_node("%SinglePlayer").pressed.emit()
	ok("single player: the challenges, vs bot locked", m.get_node("%Challenges").visible and m.get_node("%Standard").text == "standard"
		and m.get_node("Challenges/List/VsBot").disabled)
	m.get_node("%Standard").pressed.emit()
	ok("...then straight to the game, on one big board", m.get_node("%Game").visible and m.boards.size() == 1 and m.boards[0].solo and m.mode == "story")
	m._on_from_peer(1, "scores", {"mode": "story", "scores": [{"player": "amy", "score": 900}]})
	ok("the service's best is the hiscore", m.boards[0].hiscore == 900)
	m._input(pad(3, JOY_BUTTON_A))
	m._input(key(KEY_UP))
	ok("a single player may use any device", !m.boards[0].waiting and m.boards[0].picks[0] == 1)
	m.boards[0].picks = m.boards[0].current.code.duplicate()
	m.boards[0].try()
	m.end_game()
	ok("the end: their score, not saved, and why", m.get_node("%End").visible and m.get_node("%EndScore").text == "740" and m.get_node("%Save").text == "save"
		and m.get_node("%EndTitle").text == "game over" and "Log in" in m.get_node("%EndNote").text)
	ok("an ended board's clocks stop", m.boards[0].finished and m.boards[0].get_node("%Intro").is_stopped())
	m.get_node("%Save").pressed.emit()
	ok("save asks a guest to log in", m.get_node("%LoginBox").visible and !m.saved)
	var first_slot = m.slots()[0]
	var sent = []
	first_slot.set_script(_slot_double())
	first_slot.index = 0
	first_slot.sent = sent
	first_slot.username = "Amy"
	first_slot.note.emit("")
	first_slot.changed.emit(first_slot)
	ok("logged in: the score is saved, and what they earned", m.saved and sent.has(["score", "story", 740]) and sent.has(["unlock", "first_lock"])
		and m.get_node("%Save").text == "saved" and !m.get_node("%LoginBox").visible and m.get_node("%EndName").text == "amy", sent)
	m.get_node("%Save").pressed.emit()
	ok("...once", sent.filter(func(x): return x[0] == "score").size() == 1)
	m.queue_free()
	await process_frame

	# A slot's own login
	var slot = load("res://components/player_slot.tscn").instantiate()
	slot.index = 0
	root.add_child(slot)
	slot.join("kb")
	root.get_node("Service").network_data.username = "amy"
	ok("a guest sees the login fields", slot.get_node("%Form").visible and slot.get_node("%Username") != null and slot.get_node("%Password").secret)
	slot._entered = ["amy", "password1"]
	slot._recovery = "Account made. Keep this recovery code safe: abcd"
	slot.sign_up("amy", "ninechars")
	ok("sign up asks for as long a password as the SDK does", slot.pending == "" and "10 or more" in slot.get_node("%Note").text)
	slot.pending = "login"
	slot._on_auth("login", {})
	ok("a new account's recovery code stays up after its login", "abcd" in slot.get_node("%Note").text and !slot.get_node("%Form").visible)
	slot.queue_free()
	root.get_node("Service").network_data.username = ""

	# The game, together: players join on their own devices, then race on their own boards
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.get_node("Title/Options/Multiplayer").pressed.emit()
	ok("multiplayer: the lobby, four free places, start off", m.get_node("%Lobby").visible and m.slots().size() == 4 and m.joined().is_empty() and m.get_node("%Start").disabled)
	m._input(key(KEY_ENTER))
	m._input(pad(0, JOY_BUTTON_A))
	m._input(pad(1, JOY_BUTTON_START))
	var slots = m.slots()
	ok("each device joins the next free place", slots[0].device == "kb" and slots[1].device == "pad0" and slots[2].device == "pad1" and !slots[3].is_joined())
	ok("joined players play as guests until they log in", slots[1].get_node("%Who").text == "playing as a guest" and slots[1].player_name() == "Player 2")
	m._input(pad(1, JOY_BUTTON_B))
	ok("B leaves", !slots[2].is_joined() and m.joined().size() == 2)
	m._input(key(KEY_ENTER))
	ok("a joined player's accept goes on to the challenges", m.get_node("%Challenges").visible)
	m._input(pad(0, JOY_BUTTON_B))
	ok("B there goes back to the lobby", m.get_node("%Lobby").visible and m.joined().size() == 2)
	m.start_mode("time_attack")
	ok("one board each, side by side", m.get_node("%Game").visible and m.boards.size() == 2 and !m.boards[0].solo and !m.boards[0].waiting)
	ok("every board has the same first lock", m.boards[0].current.code == m.boards[1].current.code)
	ok("time attack's clock shows and runs", m.boards[0].get_node("%Clock").visible and !m.boards[0].get_node("%Seconds").is_stopped())
	ok("each board has its player's own robot", m.boards[0].get_node("%Robot").visible and m.boards[0].get_node("%Robot").texture != m.boards[1].get_node("%Robot").texture)
	m._input(pad(0, JOY_BUTTON_DPAD_UP))
	ok("a controller drives only its own board", m.boards[1].picks[0] == 1 and m.boards[0].picks[0] == 0)
	m.boards[1].picks = m.boards[1].current.code.duplicate()
	m.boards[1].try()
	ok("it smiles when a lock opens", m.boards[1].get_node("%Robot").mood == PlayerRobot.HAPPY)
	m.boards[0].secs_left = 1
	m.boards[0]._on_seconds_timeout()
	ok("...and minds being late", m.boards[0].get_node("%Robot").mood == PlayerRobot.LATE)
	m.boards[0].get_node("%Robot/Calm").timeout.emit()
	ok("...for a moment", m.boards[0].get_node("%Robot").mood == PlayerRobot.OPEN)
	m.end_game()
	ok("the winner's robot is on the results", m.get_node("%EndRobot").texture == PlayerRobot.picture(1, PlayerRobot.PROUD)
		and m.get_node("%Results").get_child(0).get_node("%Who").text == "player 2")
	ok("the results list each player, best first", m.get_node("%End").visible and m.get_node("%Results").get_child_count() == 2 and !m.get_node("%Save").visible)
	ok("guests are told to log in to keep scores", "Log in" in m.get_node("%EndNote").text)
	m._on_from_peer(1, "app_settings", {"settings": {"difficulty": "hard"}})
	m.show_screen("Title")
	m.get_node("Title/Options/Multiplayer").pressed.emit()
	for i in 2:
		m._input(pad(2 + i, JOY_BUTTON_A))
	m.size = Vector2(1280, 720)
	m.start_mode("story")
	await process_frame
	await process_frame
	ok("four boards fit, and nobody's name is cut", m.boards.size() == 4 and m.boards[3].get_global_rect().end.x <= 1280 and m.boards.all(func(x):
		var w = x.get_node("%Who")
		return w.get_theme_font("font").get_string_size(w.text, 0, -1, w.get_theme_font_size("font_size")).x <= w.size.x))
	ok("the location's settings apply", m.settings.difficulty == "hard")
	m.open_scores()
	m._on_from_peer(1, "scores", {"mode": "story", "scores": [{"player": "amy", "score": 900, "created_on": "2026-12-07T10:00:00"}]})
	ok("high scores list the service's", m.get_node("%ScoreList").get_child_count() == 1 and m.get_node("%BestScore").text == "900")
	await create_timer(1.0).timeout
	m.queue_free()
	await process_frame
	print("SUMMARY  codebreakers %d failed" % fails)
	quit(1 if fails > 0 else 0)
