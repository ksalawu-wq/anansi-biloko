class_name BossGate
extends StaticBody2D
## Boss arena gate — seals the Fringe's bell clearing while Tolo lives (GDD §8).
##
## Starts open so the player can walk in; close() slams it shut behind them and
## open() releases it once Tolo falls. Deliberately shaped like ExitTrigger's
## activate()/deactivate(): the room's trigger drives both the same way, and
## neither leaks its internals to the caller.


## Slab shown only while the gate is closed — an open gate is not drawn at all,
## so the entrance reads as ordinary cave mouth until the fight arms.
@onready var gate_visual: ColorRect = $GateVisual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

## True while the gate blocks the entrance.
var is_closed: bool = false


func _ready() -> void:
	_apply_state()


## Blocks the entrance. Called when Tolo spawns.
func close() -> void:
	is_closed = true
	_apply_state()


## Unblocks the entrance. Called when Tolo is defeated.
func open() -> void:
	is_closed = false
	_apply_state()


func _apply_state() -> void:
	if gate_visual:
		gate_visual.visible = is_closed
	if collision_shape:
		# Deferred: close()/open() arrive from an Area2D's body_entered, i.e.
		# mid-physics. Same reason FakePath defers its crumble.
		collision_shape.set_deferred("disabled", not is_closed)
