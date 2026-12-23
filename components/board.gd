extends Control

## One player's board: the lock being cracked, the guesses tried, and the code for the next one. Every player at
## the same lock gets the same code (the game's seed), so they race on equal locks. Driven by that player's device
## (handle()) or the mouse.[br][br]
## A lone player's board has the whole screen, as in the Qt version: a robot presents each lock, a card counts it in,
## and a panel keeps the score. In standard mode play waits for them, unless the player skips them. Boards that share
## the screen have neither, so nobody waits: each
## has its player's own robot instead.

signal lock_cracked(board:Node, level:int, guesses:int)
signal done(board:Node)

const Rules = preload("res://game/rules.gd")
const Lines = preload("res://game/lines.gd")
const Piece = preload("res://components/piece.tscn")
const GuessRow = preload("res://components/guess_row.tscn")
const Light = preload("res://components/light.tscn")
const ColumnLock = preload("res://components/column_lock.tscn")
const PlayerRobot = preload("res://components/player_robot.gd")
const EXECUTE = [&"ExecuteTeal", &"ExecuteYellow", &"ExecuteRed"]
const PAUSE = 1.0       # before the robot speaks
const SOLO_WIDTH = 0.4  # of the screen, for a lone player's board
const SHAPE = 0.78      # a board's width to its height, at most: wider, its pieces wouldn't fit below the tries
const LOCK_ALPHA = 0.3

var player := {}       # {slot, name, device, solo}
var solo := false
var mode := "story"
var seed := 0
var difficulty := "normal"
var palette:Array = []
var level := 0         # the lock being cracked, 1 up
var cracked := 0       # locks cracked this game
var score := 0
var hiscore := -1      # the mode's best on the service, -1 until it answers
var turn := 1
var cursor := 0
var picks:Array = []   # colour per column, 0 for none yet
var found:Array = []   # columns found right on this lock
var current := {}      # Rules.lock()
var secs_left := 0
var waiting := false   # for the robot and the card
var finished := false  # no more play
var complete := false  # the mode's last lock is open
var _step := ""        # the intro's: "pause", "talk"
var _hint := ""
var _pop:Tween

func start(p:Dictionary, m:String, s:int, diff:String, pal:Array) -> void:
	player = p
	solo = p.get("solo", false)
	mode = m
	seed = s
	difficulty = diff
	palette = pal
	level = 0
	score = 0
	cracked = 0
	finished = false
	complete = false
	%Who.text = str(p.get("name", "Player")).to_lower()
	if !solo and p.get("device", "") != "":
		_hint = "←→ ↑↓   %s: execute" % ("Enter" if p.device == "kb" else "A")  # little room
	else:
		_hint = "left click: colour before   right click: next" if str(p.get("device", "")) == "" else \
				("←→ column   ↑↓ colour   %s: execute" % ("Enter" if p.device == "kb" else "A"))
	_on_resized()
	for part in [%Head, %Status, %Robot]:
		part.visible = !solo
	%Robot.load_robot(int(p.get("slot", 0)))
	%Info.visible = solo
	%Host.visible = solo
	%Host.start(m)
	%Padlock.visible = m != "time_attack"
	%ClockFace.visible = m == "time_attack"
	for i in (int(Rules.MODES[m].locks) if int(Rules.MODES[m].locks) > 0 else 16):
		var l = Light.instantiate()
		%Lights.add_child(l)
		%Lights.move_child(l, 0)  # the first lock's at the bottom
	next_lock()

func next_lock() -> void:
	level += 1
	current = Rules.lock(level, mode, seed, difficulty)
	turn = 1
	picks = []
	picks.resize(current.columns)
	picks.fill(0)
	found = []
	found.resize(current.columns)
	found.fill(false)
	cursor = 0
	for list in [%History, %ColumnLocks]:
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
	for i in current.columns:
		%ColumnLocks.add_child(ColumnLock.instantiate())
	secs_left = int(Rules.MODES[mode].secs)
	var tier = Rules.tier(level)
	for p in [%Panel, %LightsPanel, %InfoPanel]:
		p.tier = tier
	%Try.theme_type_variation = EXECUTE[tier]
	var lights = %Lights.get_children()
	for i in lights.size():
		lights[i].lit = level > lights.size() - i
	say("")
	pop_lock()
	present()
	show_head()
	show_picker()

## The robot's line, then the card, then play. Only standard mode holds the player until then.
func present() -> void:
	%Intro.stop()
	%Seconds.stop()
	%LevelCard.stop()
	%Host.hush()
	waiting = solo and mode == "story"
	if solo:
		_step = "pause"
		%Intro.start(PAUSE)
	elif secs_left > 0:
		%Seconds.start(1.0)

func _on_intro_timeout() -> void:
	var line = Lines.line(mode, level)
	if _step == "pause" and !line.is_empty():
		_step = "talk"
		%Host.say(line[0], line[1])
		%Intro.start(line[2])
		return
	%Host.hush()
	%LevelCard.play(level, mode == "time_attack")

func _on_level_card_done() -> void:
	waiting = false
	if secs_left > 0:
		%Seconds.start(1.0)
	show_picker()

## Straight to the lock.
func skip() -> void:
	%Intro.stop()
	%LevelCard.stop()
	%Host.hush()
	_on_level_card_done()

## The padlock (or clock) bursts open, then the next lock's closes.
func pop_lock() -> void:
	var face = %ClockFace if mode == "time_attack" else %Padlock
	face.pivot_offset = face.size / 2
	if _pop != null:
		_pop.kill()
	face.scale = Vector2.ONE
	face.modulate.a = LOCK_ALPHA
	_pop = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	_pop.tween_property(face, "scale", Vector2(2, 2), 0.2)
	_pop.parallel().tween_property(face, "modulate:a", 0.0, 0.2)
	_pop.tween_property(face, "scale", Vector2.ONE, 0.2).set_delay(0.8)
	_pop.parallel().tween_property(face, "modulate:a", LOCK_ALPHA, 0.2).set_delay(0.8)

## text, or how to play when there's nothing to say.
func say(text:String) -> void:
	%Message.text = text if text != "" else _hint

func set_hiscore(best:int) -> void:
	hiscore = best
	show_head()

func show_head() -> void:
	var locks = int(Rules.MODES[mode].locks)
	%Lock.text = ("%d/%d" % [level, locks]) if locks > 0 else str(level)
	%Score.text = str(score)
	%Clock.visible = secs_left > 0
	%Clock.text = "%d:%02d" % [secs_left / 60, secs_left % 60]
	%Level.text = "level:%d" % level
	%Turn.text = "turn:%d" % (turn - 1)
	%Points.text = "score:%d" % score
	%Hiscore.visible = hiscore >= 0
	%Hiscore.text = "hiscore:%d" % maxi(hiscore, score)
	%Time.visible = secs_left > 0
	%Time.text = "time:%d" % secs_left
	%Hand.rotation = deg_to_rad(6.0 * (int(Rules.MODES[mode].secs) - secs_left))

func show_picker() -> void:
	for c in %Picker.get_children():
		%Picker.remove_child(c)
		c.queue_free()
	for i in picks.size():
		var p = Piece.instantiate()
		%Picker.add_child(p)
		p.custom_minimum_size = Vector2(0, tile())
		p.load_piece(i, palette[picks[i] - 1] if picks[i] > 0 else null, -1, found[i], i == cursor and !finished)
		p.pressed.connect(_on_piece_pressed)
	%Picker.visible = !waiting
	%Try.disabled = waiting or finished or picks.has(0)
	%ExecuteGlow.visible = !%Try.disabled

## A piece's side: the columns share the board's width.
func tile() -> float:
	return %Scroll.size.x / maxi(picks.size(), 1)

func _on_resized() -> void:
	var share = minf(SOLO_WIDTH if solo else 1.0, size.y * SHAPE / maxf(size.x, 1.0))
	%Play.anchor_left = 0.0 if solo else (1.0 - share) / 2
	%Play.anchor_right = %Play.anchor_left + share

func _on_scroll_resized() -> void:
	if picks.is_empty():
		return
	for p in %Picker.get_children():
		p.custom_minimum_size.y = tile()
	for r in %History.get_children():
		r.set_tile(tile())

## left/right: the column (past those found); up/down: its colour; accept: try the code, or skip the robot.
func handle(action:String) -> void:
	if finished:
		return
	if waiting:
		if action == "accept":
			skip()
		return
	match action:
		"left":
			_move(-1)
		"right":
			_move(1)
		"up":
			_change(1)
		"down":
			_change(-1)
		"accept":
			try()

func _move(by:int) -> void:
	for i in picks.size():
		cursor = posmod(cursor + by, picks.size())
		if !found[cursor]:
			break
	show_picker()

func _change(by:int) -> void:
	if found[cursor]:
		return
	var n = int(current.colors)
	picks[cursor] = (1 if by > 0 else n) if picks[cursor] == 0 else posmod(picks[cursor] - 1 + by, n) + 1
	%Beep.play()
	show_picker()

func _on_piece_pressed(i:int, step:int) -> void:
	if finished or waiting or found[i]:
		return
	cursor = i
	_change(step)

func _on_gui_input(event:InputEvent) -> void:
	if waiting and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		skip()

## Tries the picked code: scores it, adds it to the history, and moves on when the lock opens. Columns found right
## stay for the next try; the others empty.
func try() -> void:
	if finished or waiting:
		return
	if picks.has(0):
		say("Give every column a colour first.")
		return
	%Confirm.play()
	var r = Rules.score(current.code, picks, found, turn)
	score += int(r.points) + int(r.bonus)
	if r.solved:
		var tries = turn
		cracked += 1
		lock_cracked.emit(self, level, tries)
		if Rules.finished(mode, level):
			finish()
			return
		next_lock()
		%Robot.feel(PlayerRobot.HAPPY)
		say(("Cracked in %d! +%d" % [tries, r.bonus]) if r.bonus > 0 else "")
		return
	var row = GuessRow.instantiate()
	%History.add_child(row)
	if r.points == 0:
		%Robot.feel(PlayerRobot.STUCK)
	row.load_guess(picks, r, palette, tile())
	for i in picks.size():
		found[i] = r.found[i] == true
		if found[i]:
			%ColumnLocks.get_child(i).close()
		else:
			picks[i] = 0
	cursor = found.find(false)
	turn += 1
	say("")
	show_head()
	show_picker()

## Keeps the newest try in view as its row slides in.
func _keep_newest() -> void:
	%Scroll.scroll_vertical = int(%Scroll.get_v_scroll_bar().max_value)

func _ready() -> void:
	%Scroll.get_v_scroll_bar().changed.connect(_keep_newest)

func finish() -> void:
	complete = true
	%Robot.feel(PlayerRobot.PROUD)
	stop()
	for l in %Lights.get_children():
		l.lit = true
	say("Access granted." if mode == "story" else "Done!")
	show_head()
	show_picker()
	done.emit(self)

## No more play: the last lock is open, or the game was ended.
func stop() -> void:
	finished = true
	waiting = false
	%Seconds.stop()
	%Intro.stop()
	%LevelCard.stop()
	%Host.hush()

## Time attack: out of time costs points and sends the player back a lock.
func _on_seconds_timeout() -> void:
	if finished or secs_left <= 0:
		return
	secs_left -= 1
	if secs_left > 0:
		show_head()
		return
	score = maxi(score - Rules.TIMEOUT_COST, 0)
	level = maxi(level - 2, 0)
	next_lock()
	%Robot.feel(PlayerRobot.LATE)
	say("Out of time! Back a lock, -%d." % Rules.TIMEOUT_COST)
