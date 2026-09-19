class_name FireflyPool
extends Node2D
## Firefly Light Pool — warm gold safe-zone marker.
##
## "Light = information" — firefly pools mark safe ground where no
## traps are placed. Never purely decorative — Art Bible §3.2, §3.3.
##
## DESIGN CONSTRAINT (not enforced in code):
##   No traps (Snare Pits, Bell Tripwires, Fake Paths) may be placed
##   within 96px of a FireflyPool center. Level designers must
##   respect this when placing trap objects. This rule ensures the
##   player can trust gold light = safety — Art Bible §3.3.

# ── Exports ───────────────────────────────────────────────
@export var light_color: Color = Color(0.788, 0.588, 0.173, 1.0)  # #C9962C
@export var pulse_min: float = 0.6
@export var pulse_max: float = 1.0
@export var pulse_period: float = 2.0
@export var firefly_count: int = 4

# ── Node References ──────────────────────────────────────
@onready var point_light: PointLight2D = $PointLight2D

# ── Runtime State ─────────────────────────────────────────
## Each entry: { "node": ColorRect, "angle": float, "speed": float,
##               "radius_x": float, "radius_y": float }
var _fireflies: Array[Dictionary] = []
## The looping pulse tween, held rather than left in a local so dim() can stop
## it. An unreferenced tween can never be killed, and a live pulse would keep
## writing PointLight2D.energy on the same frames dim() was tweening it.
var _pulse_tween: Tween = null


# ── Engine Callbacks ─────────────────────────────────────

func _ready() -> void:
	if point_light:
		point_light.color = light_color

	_start_pulse()
	_generate_fireflies()


func _process(delta: float) -> void:
	# Advance each firefly along its elliptical orbit
	for data: Dictionary in _fireflies:
		data["angle"] += data["speed"] * delta
		var node: ColorRect = data["node"]
		if is_instance_valid(node):
			# Offset by -2 to center the 4×4 rect on the orbit point
			node.position.x = cos(data["angle"]) * data["radius_x"] - 2.0
			node.position.y = sin(data["angle"]) * data["radius_y"] - 2.0


# ── Light Pulse ──────────────────────────────────────────

func _start_pulse() -> void:
	## Gently pulse energy between pulse_min and pulse_max over pulse_period.
	## Art Bible §3.3: pulse period ~2–3s.
	if point_light == null:
		return

	_stop_pulse()

	var half: float = pulse_period / 2.0
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(point_light, "energy", pulse_min, half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(point_light, "energy", pulse_max, half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_pulse() -> void:
	## Kills a running pulse, if any, and drops the reference.
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null


# ── Dimming ──────────────────────────────────────────────

func dim(duration: float = 1.0) -> void:
	## Fades the pool's light and its fireflies out to nothing (GDD §8).
	##
	## Used by the boss arena: Tolo's arrival snuffs the entrance pool, so the
	## gold "safe ground" cue disappears at the moment the room stops being
	## safe — Art Bible §3.3, light = information. One-way by design: the cue
	## is meant to stay gone for the length of the fight.
	_stop_pulse()

	if point_light:
		var light_tween: Tween = create_tween()
		light_tween.tween_property(point_light, "energy", 0.0, duration) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	for data: Dictionary in _fireflies:
		var node: ColorRect = data["node"]
		if is_instance_valid(node):
			create_tween().tween_property(node, "modulate:a", 0.0, duration)


# ── Firefly Generation ───────────────────────────────────

func _generate_fireflies() -> void:
	## Spawn firefly_count small gold dots that orbit the pool center
	## in slow elliptical paths. Each has randomised orbit parameters
	## for organic, non-uniform movement.
	for i: int in range(firefly_count):
		var firefly: ColorRect = ColorRect.new()
		firefly.name = "Firefly%d" % i
		firefly.size = Vector2(4.0, 4.0)
		firefly.color = light_color
		add_child(firefly)

		var data: Dictionary = {
			"node": firefly,
			"angle": randf_range(0.0, TAU),        # random starting phase
			"speed": randf_range(0.8, 1.5),         # ~4–8s per orbit
			"radius_x": randf_range(20.0, 40.0),    # horizontal orbit extent
			"radius_y": randf_range(12.0, 24.0),    # vertical (elliptical)
		}
		_fireflies.append(data)
