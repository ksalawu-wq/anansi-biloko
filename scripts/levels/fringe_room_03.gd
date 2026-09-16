class_name FringeRoom03
extends Node2D
## Controller for Room 3 of the Fringe of Whispers (Proverb Shrine).
##
## Listens for ProphetShrine narrative choice completion and activates
## the exit trigger leading to Room 4.

@onready var prophet_shrine: Area2D = $ProphetShrine
@onready var exit_trigger: ExitTrigger = $ExitTrigger


func _ready() -> void:
	if prophet_shrine == null:
		prophet_shrine = find_child("ProphetShrine", true, false) as Area2D
	if exit_trigger == null:
		exit_trigger = find_child("ExitTrigger", true, false) as ExitTrigger

	if prophet_shrine != null and exit_trigger != null:
		if not prophet_shrine.shrine_used.is_connected(_on_shrine_used):
			prophet_shrine.shrine_used.connect(_on_shrine_used)


func _on_shrine_used(_choice_type: String) -> void:
	if exit_trigger != null:
		exit_trigger.activate()
