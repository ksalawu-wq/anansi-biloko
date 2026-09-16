extends Node
## Autoload singleton — the Choice Ledger system (GDD Section 2.3 / 2.4).
##
## Register in Project → AutoLoad as "ChoiceLedger".
##
## Thread types (GDD Table 2):
##   Gold   (Truth)   — keeping promises, admitting weakness, honest stories.
##   Shadow (Lie)     — breaking bargains, deceiving NPCs, stealing stories.
##   Silver (Cunning) — clever half-truths that benefit both sides.
##
## Endings (GDD Table 3):
##   "the_webs_of_all_stories" — Balanced (Gold + Silver > Shadow).
##   "the_spider_who_cried_wolf" — Too many Shadow threads.
##   "the_honest_fool"          — Too many Gold, no Cunning (Silver == 0).
##   "the_bilokos_tale"         — Broke Nkolo's bargain (override flag).
##   "the_tricksters_oath"      — Balanced + Sankofa hidden quest completed.

# ── Signals ───────────────────────────────────────────────
signal thread_added(thread_type: String, new_total: int)
signal ending_determined(ending_key: String)

# ── Thread type constants ─────────────────────────────────
const GOLD: String = "gold"
const SHADOW: String = "shadow"
const SILVER: String = "silver"
const VALID_TYPES: PackedStringArray = ["gold", "shadow", "silver"]

# ── Runtime state ─────────────────────────────────────────
## Number of Gold (Truth) threads earned through choices.
var gold_threads: int = 0
## Number of Shadow (Lie) threads earned through choices.
var shadow_threads: int = 0
## Number of Silver (Cunning) threads earned through choices.
var silver_threads: int = 0

## Override flag: set to true when the player takes the Rootways
## Story Thread that was promised to Nkolo (GDD Section 2.4).
## Locks the ending to "The Biloko's Tale" regardless of Ledger balance.
var nkolo_bargain_broken: bool = false

## Set to true when the player completes the hidden Sankofa quest.
## Required for the best ending ("The Trickster's Oath").
var sankofa_quest_completed: bool = false


# ── Engine callbacks ──────────────────────────────────────

func _ready() -> void:
	reset()


# ── Public API ────────────────────────────────────────────

## Add a choice thread of the given type.
## Valid types: "gold", "shadow", "silver" (use the constants).
func add_choice(thread_type: String) -> void:
	assert(thread_type in VALID_TYPES, "Invalid thread type: %s" % thread_type)

	match thread_type:
		GOLD:
			gold_threads += 1
			thread_added.emit(GOLD, gold_threads)
		SHADOW:
			shadow_threads += 1
			thread_added.emit(SHADOW, shadow_threads)
		SILVER:
			silver_threads += 1
			thread_added.emit(SILVER, silver_threads)


## Evaluate the Ledger and return the ending key string.
##
## Priority (GDD Section 2.4, Table 3):
##   1. "the_bilokos_tale"         — Nkolo bargain broken (override).
##   2. "the_tricksters_oath"      — Balanced + Sankofa quest done.
##   3. "the_spider_who_cried_wolf" — Shadow is the dominant thread type.
##   4. "the_honest_fool"          — Gold is dominant AND Silver == 0.
##   5. "the_web_of_all_stories"   — Default balanced ending.
func check_ending_condition() -> String:
	# ── 1. Hard override: broke Nkolo's bargain ──
	if nkolo_bargain_broken:
		ending_determined.emit("the_bilokos_tale")
		return "the_bilokos_tale"

	var is_balanced: bool = (gold_threads + silver_threads) > shadow_threads

	# ── 2. Best ending: balanced + Sankofa quest ──
	if is_balanced and sankofa_quest_completed:
		ending_determined.emit("the_tricksters_oath")
		return "the_tricksters_oath"

	# ── 3. Too many Shadow threads ──
	if shadow_threads >= gold_threads and shadow_threads >= silver_threads:
		if not is_balanced:
			ending_determined.emit("the_spider_who_cried_wolf")
			return "the_spider_who_cried_wolf"

	# ── 4. Too many Gold, no Cunning ──
	if gold_threads >= shadow_threads and gold_threads >= silver_threads:
		if silver_threads == 0:
			ending_determined.emit("the_honest_fool")
			return "the_honest_fool"

	# ── 5. Default balanced ──
	ending_determined.emit("the_web_of_all_stories")
	return "the_web_of_all_stories"


## Mark Nkolo's bargain as broken — locks ending to "The Biloko's Tale".
func break_nkolo_bargain() -> void:
	nkolo_bargain_broken = true


## Mark the Sankofa hidden quest as completed.
func complete_sankofa_quest() -> void:
	sankofa_quest_completed = true


## Get thread count by type.
func get_thread_count(thread_type: String) -> int:
	match thread_type:
		GOLD:   return gold_threads
		SHADOW: return shadow_threads
		SILVER: return silver_threads
		_:
			push_warning("ChoiceLedger: unknown thread type '%s'" % thread_type)
			return 0


## Total number of choice threads earned.
func get_total_threads() -> int:
	return gold_threads + shadow_threads + silver_threads


## Reset ledger to a clean state (new game).
func reset() -> void:
	gold_threads = 0
	shadow_threads = 0
	silver_threads = 0
	nkolo_bargain_broken = false
	sankofa_quest_completed = false
