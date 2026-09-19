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
		# DEBUG: confirms the shrine->exit wire exists before any choice is made.
		print("[SHRINE-DBG] STEP 0 room03 wired shrine_used -> _on_shrine_used (exit_trigger=%s)" % exit_trigger.name)
	else:
		print("[SHRINE-DBG] STEP 0 room03 WIRING FAILED — prophet_shrine=%s exit_trigger=%s" % [prophet_shrine, exit_trigger])


func _on_shrine_used(_choice_type: String) -> void:
	print("[SHRINE-DBG] STEP 6 _on_shrine_used('%s') received" % _choice_type)
	if exit_trigger != null:
		var was_active: bool = exit_trigger.is_active
		exit_trigger.activate()
		var light: PointLight2D = exit_trigger.get_node_or_null("PointLight2D") as PointLight2D
		print("[SHRINE-DBG] STEP 7 ExitTrigger is_active %s -> %s | visible=%s | monitoring=%s | light.enabled=%s" % [
			was_active,
			exit_trigger.is_active,
			exit_trigger.visible,
			exit_trigger.monitoring,
			light.enabled if light != null else "<no PointLight2D>",
		])
	else:
		print("[SHRINE-DBG] STEP 7 FAILED: exit_trigger is null, nothing to activate")
