class_name BellTripwire
extends Area2D
## Bell Tripwire trap — Biloko vine-and-bell alarm system.
##
## Touching the wire rings the bells and alerts every Bell-Stalker in the
## current scene. Fits Biloko lore of using sound as a weapon — GDD §6,
## Art Bible §4.3.

# ── Signals ───────────────────────────────────────────────
signal tripwire_triggered

# ── Exports ───────────────────────────────────────────────
@export var bell_color: Color = Color(0.549, 0.416, 0.247, 1.0)  # #8C6A3F
@export var glow_color: Color = Color(0.788, 0.588, 0.173, 1.0)  # #C9962C

# ── Node References ──────────────────────────────────────
@onready var wire_visual: ColorRect = $WireVisual
@onready var bell_left: ColorRect = $BellLeft
@onready var bell_right: ColorRect = $BellRight

# ── State ─────────────────────────────────────────────────
var _triggered: bool = false


# ── Engine Callbacks ─────────────────────────────────────

func _ready() -> void:
	# Apply exported colors to visuals
	_apply_color(bell_color)

	# Connect body detection
	body_entered.connect(_on_body_entered)

	# Connect Web Sense from the player so observant players can spot the
	# wire before touching it — GDD §3
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_signal("web_sense_activated"):
		player.web_sense_activated.connect(_on_web_sense_activated)


# ── Detection ────────────────────────────────────────────

func _on_body_entered(body: Node2D) -> void:
	if _triggered:
		return
	if not body.is_in_group("player"):
		return

	_triggered = true

	# 1. Emit signal — GDD §6
	tripwire_triggered.emit()

	# 2–3. Alert all Bell-Stalkers in the scene — GDD §6
	var stalkers: Array[Node] = get_tree().get_nodes_in_group("bell_stalker")
	for stalker: Node in stalkers:
		if stalker.has_method("alert_from_tripwire"):
			stalker.alert_from_tripwire(global_position)

	# 4. Bell-shake tween — visual feedback for the bell ring
	_play_bell_shake()

	# 5. Disable the Area2D (one-time trigger)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


# ── Visual Feedback ──────────────────────────────────────

func _play_bell_shake() -> void:
	## Shake both bell ColorRects ±4px horizontally over 0.3s.
	for bell: ColorRect in [bell_left, bell_right]:
		if bell == null:
			continue
		var original_x: float = bell.position.x
		var tween: Tween = create_tween()
		# 2 full oscillations + settle = 0.3s total
		tween.tween_property(bell, "position:x", original_x + 4.0, 0.05)
		tween.tween_property(bell, "position:x", original_x - 4.0, 0.1)
		tween.tween_property(bell, "position:x", original_x + 4.0, 0.1)
		tween.tween_property(bell, "position:x", original_x, 0.05)


func _on_web_sense_activated(duration: float) -> void:
	## Briefly highlight the wire with glow_color so the player can spot it
	## before touching it — GDD §3.
	if _triggered:
		return

	# Flash glow color
	_apply_color(glow_color)

	# Restore original color after the sense duration
	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void:
		if is_instance_valid(self) and not _triggered:
			_apply_color(bell_color)
	)


# ── Helpers ──────────────────────────────────────────────

func _apply_color(color: Color) -> void:
	if wire_visual:
		wire_visual.color = color
	if bell_left:
		bell_left.color = color
	if bell_right:
		bell_right.color = color
