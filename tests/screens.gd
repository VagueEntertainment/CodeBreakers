extends SceneTree
## CodeBreakers' screens as PNGs (title, lobby, a 2- and 4-player game, results) in OUT. Run by tests/screens.sh.

func shot(name:String) -> void:
	for i in 4:
		await process_frame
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

func _init():
	await process_frame
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await shot("1-title")
	m.open_lobby("story")
	press(m, "kb")
	press(m, "pad0")
	await shot("2-lobby")
	m.start_game()
	for b in m.boards:
		for t in 3:
			for i in b.picks.size():
				b.picks[i] = (i + t) % b.current.colors + 1
			b.try()
		b.handle("up")
	await shot("3-game-2p")
	m.show_screen("Lobby")
	press(m, "pad1")
	press(m, "pad2")
	m.start_game()
	for b in m.boards:
		for i in b.picks.size():
			b.picks[i] = i % b.current.colors + 1
		b.try()
	await shot("4-game-4p")
	m.end_game()
	await shot("5-results")
	print("SUMMARY  screens")
	quit()
