extends RefCounted

## ALL NUMBERS OF THE FENCING TEST. Times are in seconds, lengths are in metres.
## Change a number here and start again. Nothing else has to change.
## The small Windows test also reads them from the text file numbers.txt beside the .exe.

# --- the rules of the bout ---
static var TOUCHES_TO_WIN := 5.0 # who has this many touches first, wins
static var DOUBLE_TIME := 0.04 # two hits inside this time both count (1/25 of a second, as in real epee)
static var BOUT_TIME := 180.0 # fencing time of one bout, 3 minutes
static var EXTRA_TIME := 60.0 # one more minute when the score is equal after that

# --- distance ---
static var START_GAP := 5.0 # from body to body at "Allez!" (your front feet stand behind the two start lines)
static var STEP_FORWARD := 0.34 # how far one step forward goes
static var STEP_BACK := 0.38 # how far one step back goes
static var STEP_TIME := 0.27 # how long one step takes
static var LUNGE_LENGTH := 0.76 # how far your body goes forward in an attack
static var REACH_GUARD := 1.38 # body to point of the sword when the arm is bent
static var REACH_STRAIGHT := 1.72 # body to point of the sword when the arm is straight
static var BODY := 0.18 # the body starts this far in front of its middle
static var STRAIGHT_ARM_OPEN := 0.20 # a straight arm is easier to hit: it can be hit this much earlier

static var LATE_ARM_OPEN := 0.30 # an arm that only just went out is even easier to hit, so the one who attacks first hits first
static var LATE_ARM_TIME := 0.45 # for this long

# --- attack: first the arm, then the front foot ---
static var ARM_TIME := 0.16 # the arm goes out. After this the front foot goes, and you can't stop any more
static var YOUR_LUNGE_TIME := 0.45 # from your front foot to the end of the lunge. Smaller = you are faster
static var LUNGE_HOLD := 0.08 # how long the point still counts at the end of the lunge
static var RECOVER_TIME := 0.58 # back to standing after a lunge. In this time you are easy to hit
static var RECOVER_NO_BLOCK := 0.16 # in the first part of that way back you can't block

# --- fake attack: only the arm ---
static var FAKE_HOLD := 0.34 # how long your arm stays out after a fake
static var ARM_HOME_TIME := 0.18 # the arm comes back

# --- block ---
static var BLOCK_START := 0.04 # from the key to the moment when the block works
static var BLOCK_WORKS := 0.24 # how long the block works. Bigger = easier
static var BLOCK_AFTER := 0.40 # a block that met nothing: this long you can't block or attack
static var BLOCK_ZONE := 0.72 # the sword can be blocked when its point is this near to the body
static var CAUGHT_TIME := 0.46 # an attack was blocked: this long the attacker can do nothing
static var HIT_BACK_TIME := 0.70 # after your block: in this time your attack is very fast
static var HIT_BACK_ARM_TIME := 0.08 # how fast the arm goes out then

# --- pressing keys without looking ---
static var TIRED := 0.25 # the second move in a row that meets nothing (a block or an attack) costs so much more time, the third one twice as much
static var TIRED_FOR := 3.0 # "in a row" = inside so many seconds

# --- keys ---
static var KEY_MEMORY := 0.14 # a key that is pressed a little too early still counts. "Block, then attack" waits for the block

# --- both people ---
static var FEEL_DISTANCE := 0.12 # they feel a new distance this much later
static var EMPTY_BLOCKS := 3.0 # so many blocks that met nothing ...
static var EMPTY_BLOCKS_IN := 14.0 # ... in so many seconds: they see that you press block without looking. Then the arm goes out and waits for your block
static var WAIT_FOR_BLOCK := 0.9 # how long the arm waits
static var WAIT_NEARER := 0.32 # they stand so much nearer then

# --- person A ---
static var A_LUNGE_TIME := 0.62 # from the front foot to the end of the lunge. Bigger = you have more time to see it
static var A_SEES := 0.20 # how long A needs to see what you do
static var A_RUNS_IN := 0.55 # how often A runs in and attacks at once after "Fence!"
static var A_WAIT_MIN := 0.25 # the shortest time that A stands in front of you before the next attack
static var A_WAIT_MAX := 1.00 # the longest time
static var A_FAKE_THEN_ATTACK := 0.40 # how many attacks start with a fake (0.40 = 40 of 100)
static var A_LEARNS := 0.20 # after every attack that you block, A uses this many more fakes
static var A_ONLY_FAKE := 0.14 # how many are only a fake
static var A_FAKE_HOLD_MIN := 0.36 # how long the arm stays out before the real attack comes
static var A_FAKE_HOLD_MAX := 0.56
static var A_STOPS_YOU := 0.60 # how often A attacks at once when you walk in. The other times A steps back
static var A_BLOCKS := 0.55 # how often A blocks your attack. The other times A steps back or attacks too
static var A_ERROR := 0.10 # how wrong A can be about the distance

# --- person B ---
static var B_LUNGE_TIME := 0.53
static var B_SEES := 0.19 # how long B needs to see what you do
static var B_LIKES_GAP := 2.96 # the distance that B wants to keep
static var B_FALLS_FOR_ARM := 0.60 # how often B blocks when only your arm goes (your fake works then)
static var B_BLOCKS := 0.67 # how often B blocks a real attack. The other times B steps back
static var B_SLEEPS := 0.17 # how often B doesn't see your attack at all
static var B_HITS_MISTAKE := 0.72 # how often B attacks when you make a mistake
static var B_TOO_CLOSE := 2.36 # nearer than this is a mistake

# --- after a touch ---
static var HALT_TIME := 1.7 # from "Halte!" until the referee puts one arm up. This long you can say "Touché"
static var WALK_BACK_TIME := 1.1 # the way back to the start lines after a touch, when it is short
static var WALK_BACK_PER_METRE := 0.85 # a longer way takes so much for each metre, so nobody has to run
static var WALK_BACK_MAX := 2.6
static var EN_GARDE_EARLY := 0.35 # "En garde!" comes this long before both stand at their lines again
static var READY_TIME := 1.1 # from "Prêts?" to "Allez!"


## Reads lines like "ARM_TIME = 0.16" from a text file. Everything after # is only for people. Returns how many numbers changed.
static func read_file(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	var me: GDScript = load("res://scenes/fencing/fencing_numbers.gd")
	var changed: int = 0
	while not file.eof_reached():
		var parts: PackedStringArray = file.get_line().get_slice("#", 0).split("=")
		if parts.size() != 2:
			continue
		var id := StringName(parts[0].strip_edges())
		var text: String = parts[1].strip_edges().replace(",", ".")
		if not (me.get(id) is float) or not text.is_valid_float() or text.to_float() < 0.0:
			continue
		if not is_equal_approx(float(me.get(id)), text.to_float()):
			me.set(id, text.to_float())
			changed += 1
	return changed
