class_name SnarePit
extends Area2D
## Snare Pit trap — Biloko shallow pit concealed under woven grass.
##
## Stepping in tangles Anansi's legs, reducing run_speed for a duration.
## The pit stays active and punishes backtracking — GDD, Art Bible §5.

# ── Signals ───────────────────────────────────────────────
signal snare_pit_triggered

# ── Exports ───────────────────────────────────────────────
@export var slow_multiplier: float = 0.4
@export var slow_duration: float = 2.0
@export var pit_color: Color = Color(0.290, 0.227, 0.149, 1.0)   # #4A3A26
@export var glow_color: Color = Color(0.478, 0.180, 0.141, 1.0)  # #7A2E24

# ── Node References ──────────────────────────────────────
@onready var pit_visual: ColorRect = $PitVisual

# ── State ─────────────────────────────────────────────────
## Token incremented on each trigger — prevents an earlier timer from
## restoring speed after a second trigger has already applied a new slow.
var _restore_token: int = 0


# ── Engine Callbacks ─────────────────────────────────────

func _ready() -> void:
	if pit_visual:
		pit_visual.color = pit_color

	body_entered.connect(_on_body_entered)

	# Connect Web Sense so observant players can spot the pit — GDD §3
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_signal("web_sense_activated"):
		player.web_sense_activated.connect(_on_web_sense_activated)


# ── Detection ────────────────────────────────────────────

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	# 1. Emit signal — GDD §5
	snare_pit_triggered.emit()

	# 2. Slow the player's run_speed
	if not ("run_speed" in body):
		return

	var original_speed: float = body.run_speed
	body.run_speed = original_speed * slow_multiplier

	# Bump token so any previous restore timer becomes stale
	_restore_token += 1
	var expected_token: int = _restore_token

	# 3. Restore after slow_duration
	var timer: SceneTreeTimer = get_tree().create_timer(slow_duration)
	timer.timeout.connect(func() -> void:
		# Only restore if no newer trigger has overridden us
		if _restore_token == expected_token and is_instance_valid(body):
			body.run_speed = original_speed
	)

	# 4. Shake the player ±3px for 0.2s — visual "stuck" feedback
	_play_player_shake(body)


# ── Visual Feedback ──────────────────────────────────────

func _play_player_shake(body: Node2D) -> void:
	## Shake the player node ±3px horizontally over 0.2s.
	var original_x: float = body.position.x
	var tween: Tween = create_tween()
	tween.tween_property(body, "position:x", original_x + 3.0, 0.04)
	tween.tween_property(body, "position:x", original_x - 3.0, 0.08)
	tween.tween_property(body, "position:x", original_x + 3.0, 0.04)
	tween.tween_property(body, "position:x", original_x, 0.04)


func _on_web_sense_activated(duration: float) -> void:
	## Reveal the pit with blood-root red glow — danger color per Art Bible §3.1.
	if pit_visual == null:
		return

	pit_visual.color = glow_color

	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void:
		if is_instance_valid(pit_visual):
			pit_visual.color = pit_color
	)
