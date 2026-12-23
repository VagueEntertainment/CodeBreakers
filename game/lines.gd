extends RefCounted

## What the robots say as each lock comes up, as in the Qt version: [text, pose, seconds]. Standard mode's host is RB1;
## time attack has its own. A pose is an index into the host's pictures (components/host.gd).

const OPEN = 0
const HAPPY = 1
const POINTING = 2
const HAPPY_POINTING = 3
const HAPPY_HANDS_UP = 4
const CONFUSED_HANDS_UP = 5
const CONFUSED_HANDS_OUT = 6
const ANGRY_HANDS_UP = 7
const ANGRY_HANDS_OUT = 8

const LINES = {
	"story": [
		["hello there. lets start with something easy.", HAPPY, 6.0],
		["well done! lets make this more interesting and add more colors!!!", POINTING, 6.0],
		["so you want to make me work huh? very well human. more colors!!!!", HAPPY_POINTING, 7.0],
		["more colors!!!!", POINTING, 4.0],
		["you're almost computer like!!", CONFUSED_HANDS_UP, 4.0],
		["this will stop you, for sure", HAPPY, 4.0],
		["how can this be!!!", CONFUSED_HANDS_OUT, 4.0],
		["i shouldn't be upset, i should be happy...", HAPPY, 6.0],
		["see...happy...i'm happy for you", CONFUSED_HANDS_UP, 6.0],
		["did you know there are still 6 more croma locks after this one", HAPPY, 7.0],
		["you should just stop while you're ahead", HAPPY_HANDS_UP, 4.0],
		["hey i have an idea...stop and i'll give you whatever money i have on me", CONFUSED_HANDS_UP, 6.0],
		["this will stop you, for sure", HAPPY, 4.0],
		["how can this be!!!", CONFUSED_HANDS_OUT, 4.0],
		["i told them that croma locks were a bad idea", CONFUSED_HANDS_OUT, 4.0],
		# The Qt version ended on reaching lock 16, so it had no line for it
		["last one. it can't be done!!!", ANGRY_HANDS_UP, 4.0],
	],
	"time_attack": [
		["45 seconds on the clock annnnddd go!", HAPPY, 6.0],
		["well done! lets make this more interesting and add more colors!!!", POINTING, 6.0],
		["not bad human lets add even more colors!!!", HAPPY_POINTING, 7.0],
		["more colors!!!!", POINTING, 4.0],
		["you're almost computer like!!", CONFUSED_HANDS_UP, 4.0],
		["i did this one in 10 seconds flat", HAPPY, 4.0],
		["how can this be!!!", CONFUSED_HANDS_OUT, 4.0],
		["tick-tock goes the clock. can you get it done in time", HAPPY, 6.0],
		["rb1 was right you are good at these!", CONFUSED_HANDS_UP, 6.0],
		["last one! time to bring it home", HAPPY, 7.0],
	],
}

## The line for mode's lock at level (1 up), or [] when its host says nothing (random).
static func line(mode:String, level:int) -> Array:
	var all = LINES.get(mode, [])
	return all[clampi(level, 1, all.size()) - 1] if !all.is_empty() else []
