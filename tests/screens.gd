extends SceneTree
## CodeBreakers' screens as PNGs in OUT. PART picks a group, so that they can run side by side. Run by tests/screens.sh.

func shot(name:String, secs:float = 0.4) -> void:
	await create_timer(secs).timeout
	var img = root.get_texture().get_image()
	img.save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("PASS  " + name)

func press(m, dev:String) -> void:
	var e
	if dev == "kb":
		e = InputEventKey.new()
		e.physical_keycode = KEY_ENTER
	else:
		e = InputEventJoypadButton.new()
		e.device = int(dev.trim_prefix("pad"))
		e.button_index = JOY_BUTTON_A
	e.pressed = true
	m._input(e)

## Wrong tries, each with its first column right.
func tries(b, n:int) -> void:
	for t in n:
		for i in b.picks.size():
			if !b.found[i]:
				b.picks[i] = b.current.code[i] if i == t % 3 and t < 3 else b.current.code[i] % int(b.current.colors) + 1
		if b.picks == b.current.code:
			b.picks[-1] = b.picks[-1] % int(b.current.colors) + 1
		b.try()

func at_level(b, level:int, n:int) -> void:
	b.level = level - 1
	b.next_lock()
	if b.waiting:
		b.skip()
	tries(b, n)

func _init():
	await process_frame
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	var part = OS.get_environment("PART")
	if part == "menus":
		await shot("01-splash")
		m.get_node("%Splash").hide()
		m.show_screen("Title")
		await shot("02-title")
		m._on_single_player_pressed()
		await shot("03-challenges")
		m.open_scores()
		m.show_scores(range(10).map(func(i): return {"player": "player%d" % i, "score": 9000 - 700 * i, "created_on": "2026-12-07"}))
		m.show_achievements([{"title": "Crack your first croma lock", "points": 10}])
		await shot("04-scores")
	m.get_node("%Splash").hide()
	if part == "standard":
		m.start_mode("story")
		var b = m.boards[0]
		b.set_hiscore(4200)
		await shot("10-robot", 1.6)
		b._on_intro_timeout()
		await shot("11-card", 1.0)
		b.skip()
		tries(b, 3)
		b.handle("up")
		await shot("12-lock1", 2.0)
		at_level(b, 7, 5)
		await shot("13-lock7", 1.5)
		at_level(b, 12, 9)
		for i in b.picks.size():
			b.picks[i] = maxi(b.picks[i], 7)
		b.show_picker()
		await shot("14-lock12", 1.5)
		m.end_game()
		await shot("15-end")
		m._on_save_pressed()
		await shot("16-login")
	if part == "time":
		m.start_mode("time_attack")
		var b = m.boards[0]
		await shot("20-robot", 1.6)
		b._on_intro_timeout()
		await shot("21-card", 2.2)
		b.skip()
		tries(b, 2)
		b.secs_left = 25
		b.show_head()
		await shot("22-lock1", 1.5)
		b.finish()
		await shot("23-end")
	if part == "together":
		m._on_multiplayer_pressed()
		press(m, "kb")
		press(m, "pad0")
		m.slots()[1].username = "rosalind"
		m.slots()[1]._show_player()
		await shot("30-lobby")
		m.start_mode("story")
		for b in m.boards:
			tries(b, 3)
		await shot("31-game-2p", 1.5)
		m.show_screen("Lobby")
		press(m, "pad1")
		press(m, "pad2")
		m.start_mode("time_attack")
		for b in m.boards:
			at_level(b, 8, 4)
		await shot("32-game-4p", 1.5)
		m.slots()[1].username = ""  # it has no server to send a score to
		m.end_game()
		await shot("33-results")
	print("SUMMARY  screens " + part)
	quit()
