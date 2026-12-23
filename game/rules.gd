extends RefCounted

## CodeBreakers' rules: each lock hides a code of coloured pieces, one per column. A guess shows which columns are
## right, and for each piece how many times its colour is in the code. Story mode has 16 locks; time attack 10, each
## against a clock; random mode keeps making locks of any size.

const MODES = {
	"story": {"name": "Standard", "locks": 16, "secs": 0},
	"time_attack": {"name": "Time attack", "locks": 10, "secs": 45},
	"random": {"name": "Random", "locks": 0, "secs": 0},  # 0: no end
}
const MAX_COLORS = 7
## A lost time-attack lock costs this many points.
const TIMEOUT_COST = 400

## The lock at level (1 up) in mode: {columns, colors, code}. Every player at the same level and seed gets the same
## code, so players race on equal locks. difficulty: "easy" (one colour fewer), "normal" or "hard" (one more).
static func lock(level:int, mode:String, seed:int, difficulty:String = "normal") -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([seed, mode, level])
	var columns:int
	var colors:int
	if mode == "random":
		columns = rng.randi_range(4, 5)
		colors = rng.randi_range(4, 6)
	else:
		columns = 4 if level < 8 else 6
		colors = clampi(level + 2, 3, MAX_COLORS)
	colors = clampi(colors + {"easy": -1, "hard": 1}.get(difficulty, 0), 3, MAX_COLORS)
	var code = []
	for i in columns:
		code.append(rng.randi_range(1, colors))
	return {"columns": columns, "colors": colors, "code": code}

## Scores guess (colours 1 up, one per column) against code. previous: the columns already found right (an Array of
## bools, as this returns them). turn: 1 for the lock's first guess.[br][br]
## Returns {correct: [bool], counts: [int] (how often each piece's colour is in the code), points, solved, bonus,
## found: [bool] (previous with this guess's right columns)}. Each column found right for the first time scores 10;
## a lock solved within as many guesses as it has columns
## adds 100 for each guess to spare (of twice the columns).
static func score(code:Array, guess:Array, previous:Array, turn:int) -> Dictionary:
	var correct = []
	var counts = []
	var found = previous.duplicate()
	found.resize(code.size())
	var points = 0
	for i in code.size():
		var c = int(guess[i]) if i < guess.size() else 0
		correct.append(c == int(code[i]))
		counts.append(code.count(c) if c > 0 else 0)
		if correct[i] and found[i] != true:
			points += 10
			found[i] = true
	var solved = !correct.has(false)
	var bonus = 100 * (code.size() * 2 - turn) if solved and turn < code.size() else 0
	return {"correct": correct, "counts": counts, "points": points, "solved": solved, "bonus": bonus, "found": found}

## True when the mode's last lock is behind level (the one just solved).
static func finished(mode:String, level:int) -> bool:
	var locks = int(MODES.get(mode, {}).get("locks", 0))
	return locks > 0 and level >= locks

## How hard a level looks: 0 teal, 1 yellow (after lock 5), 2 red (after lock 10).
static func tier(level:int) -> int:
	return 2 if level > 10 else (1 if level > 5 else 0)

## The colours of the pieces: the location's palette if it's a list of colours, else the game's.
const PALETTE = ["#ffffff", "#008000", "#ff0000", "#ffa500", "#800080", "#00ffff", "#000000"]

static func palette(setting) -> Array:
	if setting is Array and setting.size() >= MAX_COLORS and setting.all(func(c): return c is String and Color.html_is_valid(c)):
		return setting.slice(0, MAX_COLORS).map(func(c): return Color.html(c))
	return PALETTE.map(func(c): return Color.html(c))
