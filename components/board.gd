extends PanelContainer

## One player's board: the lock being cracked, the guesses tried, and the picker for the next one. Every player at
## the same lock gets the same code (the game's seed), so they race on equal locks. Driven by that player's device
## (handle()) or the mouse.

signal lock_cracked(board:Node, level:int, guesses:int)
signal done(board:Node)

const Rules = preload("res://game/rules.gd")
const Piece = preload("res://components/piece.tscn")
const GuessRow = preload("res://components/guess_row.tscn")

## RB1, the lock's guardian, on story locks.
const LINES = ["Hello there. Let's start with something easy.", "Well done! Let's make this more interesting: more colours!",
	"So you want to make me work? Very well, human. More colours!", "More colours!", "You're almost computer-like!",
	"This will stop you, for sure.", "How can this be?", "I shouldn't be upset. I should be happy...",
	"See... happy... I'm happy for you.", "Did you know there are still six more croma locks after this one?",
	"You should stop while you're ahead.", "I have an idea: stop, and I'll give you whatever money I have on me.",
	"This one will stop you, for sure.", "How can this be?", "I told them croma locks were a bad idea.",
	"Last one. It can't be done.", "Access granted."]

var player := {}       # {slot, name, device}
var mode := "story"
var seed := 0
var difficulty := "normal"
var palette:Array = []
var level := 0         # the lock being cracked, 1 up
var cracked := 0       # locks cracked this game
var score := 0
var turn := 1
var cursor := 0
var picks:Array = []   # colour per column, 0 for none yet
var found:Array = []   # columns found right on this lock
var current := {}      # Rules.lock()
var secs_left := 0
var finished := false

func start(p:Dictionary, m:String, s:int, diff:String, pal:Array) -> void:
	player = p
	mode = m
	seed = s
	difficulty = diff
	palette = pal
	%Who.text = str(p.get("name", "Player"))
	%Hint.text = "Click a piece to change it" if str(p.get("device", "")) == "" else ("←→ column   ↑↓ colour   %s: try" %
		("Enter" if p.device == "kb" else "A"))
	level = 0
	score = 0
	cracked = 0
	finished = false
	next_lock()

func next_lock() -> void:
	level += 1
	current = Rules.lock(level, mode, seed, difficulty)
	turn = 1
	cursor = 0
	picks = []
	picks.resize(current.columns)
	picks.fill(0)
	found = []
	for c in %History.get_children():
		%History.remove_child(c)
		c.queue_free()
	secs_left = int(Rules.MODES[mode].secs)
	%Clock.visible = secs_left > 0
	if secs_left > 0:
		%Seconds.start(1.0)
	%Message.text = LINES[mini(level - 1, LINES.size() - 2)] if mode == "story" else ""
	show_head()
	show_picker()

func show_head() -> void:
	var locks = int(Rules.MODES[mode].locks)
	%Lock.text = ("Lock %d/%d" % [level, locks]) if locks > 0 else ("Lock %d" % level)
	%Score.text = str(score)
	%Clock.text = str(secs_left)

func show_picker() -> void:
	for c in %Picker.get_children():
		%Picker.remove_child(c)
		c.queue_free()
	for i in picks.size():
		var p = Piece.instantiate()
		%Picker.add_child(p)
		p.load_piece(i, palette[picks[i] - 1] if picks[i] > 0 else null, -1, found.size() > i and found[i] == true, i == cursor and !finished)
		p.pressed.connect(_on_piece_pressed)

## left/right: the column; up/down: its colour; accept: try the code.
func handle(action:String) -> void:
	if finished:
		return
	match action:
		"left":
			cursor = posmod(cursor - 1, picks.size())
		"right":
			cursor = posmod(cursor + 1, picks.size())
		"up":
			picks[cursor] = picks[cursor] % int(current.colors) + 1
		"down":
			picks[cursor] = posmod(picks[cursor] - 2, int(current.colors)) + 1
		"accept":
			try()
			return
		_:
			return
	show_picker()

func _on_piece_pressed(i:int) -> void:
	cursor = i
	handle("up")

## Tries the picked code: scores it, adds it to the history, and moves on when the lock opens.
func try() -> void:
	if finished:
		return
	if picks.has(0):
		%Message.text = "Give every column a colour first."
		return
	var r = Rules.score(current.code, picks, found, turn)
	var row = GuessRow.instantiate()
	%History.add_child(row)
	row.load_guess(turn, picks, r, palette)
	score += int(r.points) + int(r.bonus)
	found = r.found
	if r.solved:
		cracked += 1
		lock_cracked.emit(self, level, turn)
		if Rules.finished(mode, level):
			finish()
			return
		next_lock()
		%Message.text = ("Cracked in %d! +%d" % [turn, r.bonus]) if r.bonus > 0 else %Message.text
		return
	turn += 1
	%Message.text = ""
	show_head()
	show_picker()
	_scroll_down.call_deferred()

## Keeps the newest try in view.
func _scroll_down() -> void:
	await get_tree().process_frame
	%Scroll.scroll_vertical = int(%Scroll.get_v_scroll_bar().max_value)

func finish() -> void:
	finished = true
	%Seconds.stop()
	%Message.text = LINES[-1] if mode == "story" else "Done!"
	show_head()
	show_picker()
	done.emit(self)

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
	%Message.text = "Out of time! Back a lock, -%d." % Rules.TIMEOUT_COST
