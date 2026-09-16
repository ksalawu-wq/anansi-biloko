class_name FakePath
extends StaticBody2D
## Fake Path platform — Biloko illusion of woven bark that crumbles on contact.
##
## A sharp-eyed player can spot the flicker and cooler tint (Art Bible §6).
## Web Sense makes it fully transparent, confirming it is fake.

# ── Signals ───────────────────────────────────────────────
signal path_crumbled

# ── Exports ───────────────────────────────────────────────
@export var crumble_timer: float = 0.6
@export var respawn_delay: float = 3.0

# ── Visual Constants ─────────────────────────────────────
## Cooler, slightly transparent modulate — the Art Bible §6 "tell".
const DEFAULT_MODULATE: Color = Color(0.8, 0.85, 1.0, 0.75)

# ── Node References ──────────────────────────────────────
@onready var path_visual: ColorRect = $PathVisual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var landing_detector: Area2D = $LandingDetector

# ── State ─────────────────────────────────────────────────
var _crumbling: bool = false
var _flicker_tween: Tween = null


# ── Engine Callbacks ─────────────────────────────────────

func _ready() -> void:
	if path_visual:
		path_visual.modulate = DEFAULT_MODULATE

	if landing_detector:
		landing_detector.body_entered.connect(_on_landing_detected)

	_start_flicker()

	# Connect Web Sense — fully disappears to confirm fake — GDD §3
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_signal("web_sense_activated"):
		player.web_sense_activated.connect(_on_web_sense_activated)


# ── Idle Flicker ─────────────────────────────────────────

func _start_flicker() -> void:
	## Subtle cycling of modulate.a between 0.75 and 0.65 every 1.2s.
	## Slow enough to miss on a run-through, visible on close inspection
	## — Art Bible §6 illusion "tell".
	_stop_flicker()
	if path_visual == null:
		return
	_flicker_tween = create_tween().set_loops()
	_flicker_tween.tween_property(path_visual, "modulate:a", 0.65, 0.6)
	_flicker_tween.tween_property(path_visual, "modulate:a", 0.75, 0.6)


func _stop_flicker() -> void:
	if _flicker_tween and _flicker_tween.is_valid():
		_flicker_tween.kill()
	_flicker_tween = null


# ── Landing Detection ────────────────────────────────────

func _on_landing_detected(body: Node2D) -> void:
	if _crumbling:
		return
	if not body.is_in_group("player"):
		return
	_begin_crumble()


# ── Crumble Sequence ─────────────────────────────────────

func _begin_crumble() -> void:
	_crumbling = true
	_stop_flicker()

	if path_visual == null:
		return

	var original_x: float = path_visual.position.x

	# Shake tween — repeating ±2px over crumble_timer
	var cycles: int = maxi(1, int(crumble_timer / 0.1))
	var shake_tween: Tween = create_tween()
	for i: int in range(cycles):
		shake_tween.tween_property(path_visual, "position:x", original_x + 2.0, 0.025)
		shake_tween.tween_property(path_visual, "position:x", original_x - 2.0, 0.05)
		shake_tween.tween_property(path_visual, "position:x", original_x, 0.025)

	# Fade tween — modulate.a drops to 0.4 over crumble_timer
	var fade_tween: Tween = create_tween()
	fade_tween.tween_property(path_visual, "modulate:a", 0.4, crumble_timer)

	# Crumble completion — disable collision after crumble_timer
	var timer: SceneTreeTimer = get_tree().create_timer(crumble_timer)
	timer.timeout.connect(func() -> void:
		collision_shape.set_deferred("disabled", true)
		path_crumbled.emit()

		# Schedule respawn
		var respawn_timer: SceneTreeTimer = get_tree().create_timer(respawn_delay)
		respawn_timer.timeout.connect(_respawn)
	)


func _respawn() -> void:
	## Re-enable collision, reset visual, restart flicker — platform resets.
	collision_shape.set_deferred("disabled", false)
	if path_visual:
		path_visual.modulate = DEFAULT_MODULATE
		path_visual.position.x = 0.0
	_crumbling = false
	_start_flicker()


# ── Web Sense ────────────────────────────────────────────

func _on_web_sense_activated(duration: float) -> void:
	## Set modulate.a to 0.0 for sense duration — fully disappears,
	## confirming it is fake — Art Bible §6.
	if path_visual == null:
		return

	_stop_flicker()
	var was_crumbling: bool = _crumbling
	path_visual.modulate.a = 0.0

	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void:
		if not is_instance_valid(path_visual):
			return
		if was_crumbling:
			# Don't restore if crumble happened during sense
			return
		path_visual.modulate = DEFAULT_MODULATE
		_start_flicker()
	)
