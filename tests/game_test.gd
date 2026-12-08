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
	ok("score: right columns, colour counts, combo points", s.correct == [true, true, false, true] and s.counts == [1, 2, 1, 1]
		and s.points == 10 + 20 + 30 and !s.solved, s)
	var s2 = Rules.score([1, 2, 2, 3], [1, 2, 2, 3], s.found, 2)
	ok("...only new right columns score; solved early earns the bonus", s2.solved and s2.points == 10 and s2.bonus == 100 * (8 - 2), s2)
	ok("story ends at lock 16, time attack at 10, random never", Rules.finished("story", 16) and !Rules.finished("story", 15)
		and Rules.finished("time_attack", 10) and !Rules.finished("random", 99))
	ok("palette: the location's if it's 7 colours, else the game's", Rules.palette(["#000000"]).size() == 7
		and Rules.palette(["#000001", "#000002", "#000003", "#000004", "#000005", "#000006", "#000007"])[0] == Color.html("#000001"))

	var Pads = load("res://game/pads.gd")
	ok("keyboard: arrows and Enter", Pads.read(key(KEY_LEFT)) == ["kb", "left"] and Pads.read(key(KEY_ENTER)) == ["kb", "accept"])
	ok("controllers: each its own device", Pads.read(pad(2, JOY_BUTTON_A)) == ["pad2", "accept"] and Pads.read(pad(0, JOY_BUTTON_DPAD_UP)) == ["pad0", "up"])
	var stick = InputEventJoypadMotion.new()
	stick.device = 1
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.9
	var first = Pads.read(stick)
	ok("a stick push moves once", first == ["pad1", "right"] and Pads.read(stick) == [], first)

	# A board, driven by its player's device
	var b = load("res://components/board.tscn").instantiate()
	root.add_child(b)
	await process_frame
	b.start({"slot": 0, "name": "Amy", "device": "kb"}, "story", 5, "normal", Rules.palette(null))
	ok("a board starts at lock 1 of 16 with an empty picker", b.get_node("%Lock").text == "Lock 1/16" and b.get_node("%Picker").get_child_count() == 4)
	b.handle("accept")
	ok("it won't try a code with an empty column", b.get_node("%History").get_child_count() == 0 and "every column" in b.get_node("%Message").text)
	var code = b.current.code.duplicate()
	for i in code.size():
		for n in code[i]:
			b.handle("up")
		b.handle("right")
	ok("up sets colours, right moves on", b.picks == code, [b.picks, code])
	b.handle("accept")
	ok("the right code opens the lock: on to lock 2, with the bonus", b.level == 2 and b.cracked == 1 and b.score == 100 + 100 * 7, [b.level, b.score])
	b.picks = b.current.code.duplicate()
	b.picks[0] = b.picks[0] % b.current.colors + 1
	b.try()
	var row = b.get_node("%History").get_child(0)
	ok("a wrong try is listed, the wrong piece not framed", row.pieces().size() == 4 and !row.pieces()[0].is_right() and row.pieces()[1].is_right())
	b.mode = "time_attack"
	b.secs_left = 1
	var before = b.level
	b._on_seconds_timeout()
	ok("time attack: out of time sends the player back a lock", b.level == maxi(before - 1, 1) and "Out of time" in b.get_node("%Message").text, b.level)
	b.queue_free()

	# The game: players join on their own devices, then race on their own boards
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	ok("the title offers story, time attack and random", m.get_node("%Title").visible and m.get_node("%Story").text == "Story")
	m.open_lobby("time_attack")
	ok("the lobby: four free places, Start off", m.slots().size() == 4 and m.joined().is_empty() and m.get_node("%Start").disabled)
	m._input(key(KEY_ENTER))
	m._input(pad(0, JOY_BUTTON_A))
	m._input(pad(1, JOY_BUTTON_START))
	var slots = m.slots()
	ok("each device joins the next free place", slots[0].device == "kb" and slots[1].device == "pad0" and slots[2].device == "pad1" and !slots[3].is_joined())
	ok("joined players play as guests until they log in", slots[1].get_node("%Who").text == "Playing as a guest" and slots[1].player_name() == "Player 2")
	m._input(pad(1, JOY_BUTTON_B))
	ok("B leaves", !slots[2].is_joined() and m.joined().size() == 2)
	m._input(key(KEY_ENTER))
	ok("a joined player's accept starts: one board each", m.get_node("%Game").visible and m.boards.size() == 2 and m.get_node("%Boards").columns == 2)
	ok("every board has the same first lock", m.boards[0].current.code == m.boards[1].current.code)
	ok("time attack's clock shows", m.boards[0].get_node("%Clock").visible)
	m._input(pad(0, JOY_BUTTON_DPAD_UP))
	ok("a controller drives only its own board", m.boards[1].picks[0] == 1 and m.boards[0].picks[0] == 0)
	m.end_game()
	ok("the results list each player, best first", m.get_node("%End").visible and m.get_node("%Results").get_child_count() == 2)
	ok("guests are told to log in to keep scores", "Log in" in m.get_node("%EndNote").text)
	m._on_from_peer(1, "app_settings", {"settings": {"difficulty": "hard"}})
	ok("the location's settings apply", m.settings.difficulty == "hard")
	m.open_scores()
	m._on_from_peer(1, "scores", {"scores": [{"player": "amy", "score": 900, "created_on": "2026-12-07T10:00:00"}]})
	ok("high scores list the service's", m.get_node("%ScoreList").get_child_count() == 1)
	m.queue_free()
	await process_frame
	print("SUMMARY  codebreakers %d failed" % fails)
	quit(1 if fails > 0 else 0)
