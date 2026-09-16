extends Node
## Autoload singleton — tracks session-level player resources.
##
## Register in Project → AutoLoad as "GameState".
##
## Managed resources:
##   health          int   (0 … max_health)     — Anansi's woven-heart masks.
##   spirit          float (0.0 … max_spirit)   — Passive-regen ability fuel.
##   story_threads   int   (0 … MAX_THREADS)    — Exploration collectibles.

# ── Signals ───────────────────────────────────────────────
signal health_changed(new_health: int)
signal spirit_changed(new_spirit: float)
signal story_threads_changed(new_count: int)
signal player_died

# ── Constants ─────────────────────────────────────────────
const MAX_THREADS: int = 12

# ── Export: Health ────────────────────────────────────────
@export_group("Health")
## Total mask count Anansi starts with.
@export var max_health: int = 3

# ── Export: Spirit ────────────────────────────────────────
@export_group("Spirit")
## Maximum spirit pool.
@export var max_spirit: float = 100.0
## Passive regeneration rate (units / second).
@export var spirit_regen_rate: float = 5.0
## If false, spirit will not regenerate (e.g. during boss cutscenes).
@export var spirit_regen_enabled: bool = true

# ── Runtime state ─────────────────────────────────────────
var health: int = 3:
	set(value):
		health = clampi(value, 0, max_health)
		health_changed.emit(health)
		if health <= 0:
			player_died.emit()

var spirit: float = 100.0:
	set(value):
		spirit = clampf(value, 0.0, max_spirit)
		spirit_changed.emit(spirit)

var story_threads: int = 0:
	set(value):
		story_threads = clampi(value, 0, MAX_THREADS)
		story_threads_changed.emit(story_threads)

signal gambit_filled(new_value: float)

var gambit: float = 0.0:
	set(value):
		gambit = clampf(value, 0.0, 100.0)
		gambit_filled.emit(gambit)

## Increase gambit meter by amount (call on successful evasion/dodge).
func add_gambit(amount: float = 10.0) -> void:
	gambit += amount

## Reset gambit to zero (call on taking damage or using Gambit ability).
func consume_gambit() -> void:
	gambit = 0.0


# ── Engine callbacks ──────────────────────────────────────

func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	if spirit_regen_enabled and spirit < max_spirit:
		spirit += spirit_regen_rate * delta   # setter clamps


# ── Public API ────────────────────────────────────────────

## Restore everything to starting values.
func reset() -> void:
	health = max_health
	spirit = max_spirit
	story_threads = 0
	gambit = 0.0


## Apply damage. Returns remaining health.
func take_damage(amount: int = 1) -> int:
	health -= amount
	return health


## Heal masks. Returns new health.
func heal(amount: int = 1) -> int:
	health += amount
	return health


## Spend spirit for an ability. Returns true if affordable.
func spend_spirit(cost: float) -> bool:
	if spirit < cost:
		return false
	spirit -= cost
	return true


## Fully restore spirit (e.g. at checkpoints).
func refill_spirit() -> void:
	spirit = max_spirit


## Collect a story thread. Returns true if it was a new pickup
## (i.e. count was below MAX_THREADS).
func collect_story_thread() -> bool:
	if story_threads >= MAX_THREADS:
		return false
	story_threads += 1
	return true
