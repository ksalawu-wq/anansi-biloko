class_name ToloCopy
extends Node2D
## One of Tolo's two illusions (GDD §6, Art Bible §4.4).
##
## Deliberately indistinguishable from Tolo but for the wash: the same 40x60
## #4A3A26 silhouette, tinted Color(0.49, 0.62, 0.69, 0.6) — the Art Bible's
## "cooler, slightly transparent" tell, the one FakePath already wears. Silk
## Bite passes straight through it and rings its bell instead. Only Web Sense
## takes it out of the fight.
##
## A copy never charges — it has no physics and no target. What it does is wind
## up, wearing the same #7A2E24 glow and the same bell-shake the real Tolo wears,
## so the warning the player reads is never necessarily the warning that lands.
## Web Sense stays the only thing that picks the real one out of the three.

# ── Signals ───────────────────────────────────────────────
## A Silk Bite landed on an illusion. The player's cue that they swung at the
## wrong Tolo.
signal bell_ring_hit

# ── Appearance ────────────────────────────────────────────
## The cool wash, and the alpha Web Sense restores to. Runtime source of truth:
## _ready() re-applies it so the scene file and this cannot drift apart.
const COPY_TINT: Color = Color(0.49, 0.62, 0.69, 0.6)

## #7A2E24 — the charge warning glow (GDD §6), held at the exact 8-bit value so
## this, the scene file and tolo.gd all agree bit-for-bit.
const TELEGRAPH_COLOR: Color = Color(0.478431, 0.180392, 0.141176, 1.0)
const TELEGRAPH_ENERGY: float = 1.5
const TELEGRAPH_SHAKE: float = 3.0
const TELEGRAPH_SHAKE_STEPS: int = 6

# ── Node references ───────────────────────────────────────
@onready var body_visual: ColorRect = $BodyVisual
@onready var charge_light: PointLight2D = $ChargeLight

# Internals
## True while this copy is wearing the wind-up tell, so Web Sense can put the
## glow out with the body and leave it in the right state when the sense ends.
var _telegraphing: bool = false
## True while Web Sense has this copy hidden.
var _hidden: bool = false
var _telegraph_tween: Tween = null
var _shake_tween: Tween = null


func _ready() -> void:
	# Not in "enemies": an echo is not a threat, and counting it as one would
	# make every room's enemy tally wrong.
	modulate = COPY_TINT

	if charge_light != null:
		charge_light.color = TELEGRAPH_COLOR
		charge_light.energy = 0.0
		charge_light.enabled = false


# ── Combat ────────────────────────────────────────────────

## Called through the HurtBox child. An illusion has no health, so the bite
## deals nothing and rings the bell — always 0.
func on_hit(_damage: int) -> int:
	bell_ring_hit.emit()
	return 0


## Compatibility alias for generic damage callers.
func take_damage(damage: int) -> int:
	return on_hit(damage)


# ── Telegraph ─────────────────────────────────────────────

## Tolo started winding up: reproduce his tell exactly, over the same duration.
## A copy that glowed for a different length of time would be the tell.
func play_telegraph(duration: float) -> void:
	_clear_telegraph_tweens()
	_telegraphing = true

	if charge_light != null:
		charge_light.color = TELEGRAPH_COLOR
		charge_light.energy = 0.0
		# Still hidden under Web Sense: the glow stays dark until the sense ends.
		charge_light.enabled = not _hidden
		_telegraph_tween = create_tween()
		_telegraph_tween.tween_property(charge_light, "energy", TELEGRAPH_ENERGY, duration)

	if body_visual != null:
		_shake_tween = _make_shake_tween(body_visual, duration)


## The charge is over, one way or another — it landed, hit a wall, or Tolo was
## snared out of it. The tell goes out with it.
func stop_telegraph() -> void:
	_clear_telegraph_tweens()
	_telegraphing = false

	if charge_light != null:
		charge_light.energy = 0.0
		charge_light.enabled = false

	if body_visual != null:
		body_visual.position.x = 0.0


## The bell-shake — Tolo's silhouette rattling in place for the length of the
## wind-up, back on centre exactly as the charge starts.
func _make_shake_tween(target: ColorRect, duration: float) -> Tween:
	var tween: Tween = create_tween()
	var interval: float = duration / float(TELEGRAPH_SHAKE_STEPS + 1)
	for step: int in TELEGRAPH_SHAKE_STEPS:
		var offset: float = -TELEGRAPH_SHAKE if step % 2 == 0 else TELEGRAPH_SHAKE
		tween.tween_property(target, "position:x", offset, interval)
	tween.tween_property(target, "position:x", 0.0, interval)
	return tween


func _clear_telegraph_tweens() -> void:
	if _telegraph_tween != null and _telegraph_tween.is_valid():
		_telegraph_tween.kill()
	_telegraph_tween = null

	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = null


# ── Web Sense ─────────────────────────────────────────────

## Web Sense does not tint an echo — it removes it. Hiding the copies is the
## whole reveal: Art Bible §4.4 makes the sense the only thing that separates
## Tolo from his doubles.
func set_revealed(revealed: bool) -> void:
	_hidden = revealed

	var tint: Color = COPY_TINT
	if revealed:
		tint.a = 0.0
	modulate = tint

	# The glow has to go out with the body. A light left burning under Web Sense
	# would keep marking where the copy stands, which is exactly what the reveal
	# is supposed to take away — the copies would be invisible but not gone.
	if charge_light != null:
		charge_light.enabled = _telegraphing and not revealed
