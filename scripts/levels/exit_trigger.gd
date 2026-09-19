class_name ExitTrigger
extends Area2D
## Level transition trigger for Fringe of Whispers.
##
## Changes active scene when a node in group "player" enters the trigger area.
##
## Forward exits sit at a room's right edge and send the player on to the next
## room's default "PlayerSpawn" (its left edge). Reverse exits sit at the left
## edge and send the player *back*, handing SceneManager a marker name so they
## arrive at the destination's right edge instead — see
## SceneManager.travel_to().

@export_file("*.tscn") var target_scene_path: String = "res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn"
@export var is_active: bool = true

## Marker2D in the destination scene to place the player at. Empty means the
## default "PlayerSpawn" (the left edge), which is what a forward exit wants.
@export var spawn_marker_name: String = ""
## Facing forced on arrival: 0.0 keeps the player's default, -1.0 faces left.
## A reverse exit sets -1.0 so the player arrives facing the way they walked.
@export var spawn_facing: float = 0.0

## False until we know nobody is standing in the area at scene load — see
## _arm_when_clear(). Stops two opposing exits bouncing the player forever.
var _armed: bool = false


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_update_visual_state()

	# A reverse exit drops the player in beside the *forward* exit of the room
	# they just re-entered, so firing on that initial overlap would fling them
	# straight back. Hold the trigger inert until we can confirm the area is
	# clear. Deferred, and then a couple of physics frames, because
	# get_overlapping_bodies() stays empty until the area has been through a
	# step — see _arm_when_clear() for why one frame is not enough.
	_arm_when_clear.call_deferred()


func _on_body_entered(body: Node2D) -> void:
	if not _armed:
		return
	if is_active and body.is_in_group("player"):
		_travel()


func _on_body_exited(body: Node2D) -> void:
	# Whoever was parked in here has left, so a fresh entry is deliberate.
	if body.is_in_group("player"):
		_armed = true


## Arms the trigger unless a player is already inside it. A player spawned
## inside arms it via _on_body_exited when they walk out.
func _arm_when_clear() -> void:
	# Two frames, not one. physics_frame is emitted *before* the step it belongs
	# to, so a single await can resume before the physics server has ever stepped
	# with this area in the space — get_overlapping_bodies() then answers
	# "nothing" for a player standing right there, and the trigger arms into the
	# very bounce loop this guard exists to prevent.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_armed = not _has_player_inside()


func _has_player_inside() -> bool:
	# get_overlapping_bodies() raises "Can't find overlapping bodies when
	# monitoring is off" and returns nothing. An exit that starts deactivated
	# (every way out of the boss arena) has monitoring off at load, so asking is
	# both an error and a lie — with monitoring off this area cannot be holding
	# anything, as far as anyone can tell.
	if not monitoring:
		return false
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			return true
	return false


## Hands the transition (and the arrival intent) to SceneManager, falling back
## to a plain scene change when the autoload isn't present — room tests
## instantiate rooms standalone.
func _travel() -> void:
	var scene_manager: Node = get_node_or_null("/root/SceneManager")
	if scene_manager != null and scene_manager.has_method("travel_to"):
		# Deferred: this runs from body_entered, i.e. mid-physics, and changing
		# the scene from there is not safe.
		scene_manager.call_deferred("travel_to", target_scene_path, spawn_marker_name, spawn_facing)
	else:
		get_tree().call_deferred("change_scene_to_file", target_scene_path)


## Activates the exit trigger, making it visible and enabling light effects.
func activate() -> void:
	is_active = true
	_update_visual_state()
	# Re-arm rather than trust _armed. Switching monitoring back on makes the
	# physics server rediscover whatever is already in the area — and this is
	# called at the exact moment the fight ends, when the player may well be
	# standing on top of an exit (pressed against the arena's gate, or backed
	# into the far corner). Without this, an exit lighting up underfoot would
	# teleport them out of a room nobody asked them to leave. _arm_when_clear()
	# clears the flag only while a player is inside; with the area empty it
	# re-arms and behaves exactly as before.
	_arm_when_clear.call_deferred()


## Deactivates the exit trigger.
func deactivate() -> void:
	is_active = false
	_update_visual_state()


func _update_visual_state() -> void:
	visible = is_active
	monitoring = is_active
	for child in get_children():
		if child is PointLight2D:
			child.enabled = is_active
