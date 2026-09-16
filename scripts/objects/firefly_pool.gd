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

	var half: float = pulse_period / 2.0
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(point_light, "energy", pulse_min, half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(point_light, "energy", pulse_max, half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
