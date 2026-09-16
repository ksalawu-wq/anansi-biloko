class_name TallGrass
extends Node2D
## Tall Grass overlay — visual concealment for enemies and pits.
##
## Purely decorative: no collision. Placed over traps and Bell-Stalkers
## to hide them by draw order (z_index = 1). Each blade sways
## independently at randomised periods for organic movement —
## Art Bible §3.2, §5.1.

# ── Exports ───────────────────────────────────────────────
@export var blade_count: int = 5
@export var sway_degrees: float = 8.0
@export var sway_period_min: float = 0.8
@export var sway_period_max: float = 1.4

# ── Visual Constants ─────────────────────────────────────
const BLADE_COLOR: Color = Color(0.180, 0.290, 0.196, 1.0)  # #2E4A32 deep forest green
const GLOW_COLOR: Color = Color(0.788, 0.588, 0.173, 1.0)   # #C9962C web-sense gold
const CLUSTER_WIDTH: float = 64.0

# ── Runtime State ─────────────────────────────────────────
var _blades: Array[ColorRect] = []
var _sway_tweens: Array[Tween] = []


# ── Engine Callbacks ─────────────────────────────────────

func _ready() -> void:
	# Draw above enemies/pits so grass conceals them
	z_index = 1

	_generate_blades()

	# Connect Web Sense — gold tint signals "something is hidden here" — GDD §3
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_signal("web_sense_activated"):
		player.web_sense_activated.connect(_on_web_sense_activated)


# ── Blade Generation ─────────────────────────────────────

func _generate_blades() -> void:
	## Procedurally creates blade_count ColorRect children across ~64px.
	## Randomised widths (4–6px), heights (32–48px), and small x-jitter
	## give each instance a unique silhouette — easily tileable.
	var spacing: float = CLUSTER_WIDTH / float(blade_count)
	var start_x: float = -CLUSTER_WIDTH / 2.0

	for i: int in range(blade_count):
		var w: float = randf_range(4.0, 6.0)
		var h: float = randf_range(32.0, 48.0)
		var x: float = start_x + spacing * (i + 0.5) + randf_range(-2.0, 2.0)

		var blade: ColorRect = ColorRect.new()
		blade.name = "Blade%d" % i
		blade.color = BLADE_COLOR

		# Position: blade grows upward from ground level (y=0 = base)
		blade.position = Vector2(x - w / 2.0, -h)
		blade.size = Vector2(w, h)

		# Pivot at bottom-center so blade sways from its root
		blade.pivot_offset = Vector2(w / 2.0, h)

		add_child(blade)
		_blades.append(blade)
		_start_sway(blade)


# ── Sway Animation ───────────────────────────────────────

func _start_sway(blade: ColorRect) -> void:
	## Looping tween oscillating rotation between ±sway_degrees.
	## Each blade gets a slightly different period (0.8–1.4s) and
	## random starting direction to avoid uniformity.
	var period: float = randf_range(sway_period_min, sway_period_max)
	var half: float = period / 2.0

	# Random starting direction for phase variety
	var starts_positive: bool = randf() > 0.5
	var from_deg: float = sway_degrees if starts_positive else -sway_degrees
	var to_deg: float = -from_deg

	blade.rotation_degrees = from_deg

	var tween: Tween = create_tween().set_loops()
	tween.tween_property(blade, "rotation_degrees", to_deg, half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(blade, "rotation_degrees", from_deg, half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_sway_tweens.append(tween)


# ── Web Sense ────────────────────────────────────────────

func _on_web_sense_activated(duration: float) -> void:
	## Tint blades gold for sense duration — "something is hidden here."
	for blade: ColorRect in _blades:
		if is_instance_valid(blade):
			blade.color = GLOW_COLOR

	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void:
		for blade: ColorRect in _blades:
			if is_instance_valid(blade):
				blade.color = BLADE_COLOR
	)
