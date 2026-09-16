class_name ExitTrigger
extends Area2D
## Level transition trigger for Fringe of Whispers.
##
## Changes active scene when a node in group "player" enters the trigger area.

@export_file("*.tscn") var target_scene_path: String = "res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn"
@export var is_active: bool = true


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_update_visual_state()


func _on_body_entered(body: Node2D) -> void:
	if is_active and body.is_in_group("player"):
		get_tree().call_deferred("change_scene_to_file", target_scene_path)


## Activates the exit trigger, making it visible and enabling light effects.
func activate() -> void:
	is_active = true
	_update_visual_state()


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
