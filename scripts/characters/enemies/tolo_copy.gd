class_name ToloCopy
extends Node2D
## One of Tolo's two illusions (GDD §6, Art Bible §4.4).
##
## Deliberately indistinguishable from Tolo but for the wash: the same 40x60
## #4A3A26 silhouette, tinted Color(0.49, 0.62, 0.69, 0.6) — the Art Bible's
## "cooler, slightly transparent" tell, the one FakePath already wears. Silk
## Bite passes straight through it and rings its bell instead. Only Web Sense
## takes it out of the fight.

# ── Signals ───────────────────────────────────────────────
## A Silk Bite landed on an illusion. The player's cue that they swung at the
## wrong Tolo.
signal bell_ring_hit

# ── Appearance ────────────────────────────────────────────
## The cool wash, and the alpha Web Sense restores to. Runtime source of truth:
## _ready() re-applies it so the scene file and this cannot drift apart.
const COPY_TINT: Color = Color(0.49, 0.62, 0.69, 0.6)


func _ready() -> void:
	# Not in "enemies": an echo is not a threat, and counting it as one would
	# make every room's enemy tally wrong.
	modulate = COPY_TINT


# ── Combat ────────────────────────────────────────────────

## Called through the HurtBox child. An illusion has no health, so the bite
## deals nothing and rings the bell — always 0.
func on_hit(_damage: int) -> int:
	bell_ring_hit.emit()
	return 0


## Compatibility alias for generic damage callers.
func take_damage(damage: int) -> int:
	return on_hit(damage)


# ── Web Sense ─────────────────────────────────────────────

## Web Sense does not tint an echo — it removes it. Hiding the copies is the
## whole reveal: Art Bible §4.4 makes the sense the only thing that separates
## Tolo from his doubles.
func set_revealed(revealed: bool) -> void:
	var tint: Color = COPY_TINT
	if revealed:
		tint.a = 0.0
	modulate = tint
