extends SceneTree
## Writes res://thicket_config.dat: the game's Thicket identity, its shared options (the settings a location may
## change for its arcades) and its store text. Run from the project folder:
##   godot --headless --path . -s tools/make_config.gd
## The SDK's tabs in the editor change the same file afterwards (store images, network).

func _init():
	await process_frame
	var Config = root.get_node("Config")
	Config.open_config()
	var p = Config.data.project
	p.name = "CodeBreakers"
	p.company = "vagueentertainment"
	p.tld = "com"
	p.rdns = "com.vagueentertainment.codebreakers"
	p.version = "2.0.0"
	p.genre = ["Puzzle"]
	p.type = 0  # game
	Config.data.input = {"perfered": "gamepad", "available": ["gamepad", "keyboard", "mouse"]}
	Config.data.shared = {
		"palette": {"description": "The pieces' 7 colours, as #rrggbb, in order", "default": ["#f5f5f5", "#2ecc40", "#ff4136",
			"#ff851b", "#b10dc9", "#39cccc", "#ffdc00"]},
		"difficulty": {"description": "easy (one colour fewer), normal or hard (one more)", "default": "normal"},
	}
	Config.data.store.display_name = "CodeBreakers"
	Config.data.store.about = "Crack the croma locks. Guess each lock's colour code: every try shows which pieces are right and how often each colour is in the code. Story, time attack and random locks, alone or with up to four players racing on one screen."
	Config.write_config()
	print("wrote thicket_config.dat")
	quit()
