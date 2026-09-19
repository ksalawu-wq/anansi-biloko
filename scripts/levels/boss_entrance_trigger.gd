class_name BossEntranceTrigger
extends Area2D
## Arms the boss fight when the player steps into the bell clearing (GDD §8).
##
## One-way: the first player entry seals the arena, snuffs the entrance
## FireflyPool and spawns Tolo; Tolo's death opens the gate and reveals both
## exits — onward, and back to room 08.
##
## Tolo (P2-22) does not exist in this slice yet, so the spawn is guarded by
## ResourceLoader.exists(): the arena still seals, dims and opens its exit
## without a boss, which is what the Room 09 tests exercise.


signal boss_spawned

## Tolo's scene — authored in P2-22. Absent until then, hence the guard.
const TOLO_SCENE := "res://scenes/characters/enemies/tolo.tscn"

## Seconds the entrance light takes to fade once the boss spawns (task spec).
const LIGHT_DIM_SECONDS := 1.0

@export var firefly_pool_path: NodePath
@export var boss_gate_path: NodePath
@export var boss_spawn_path: NodePath
@export var exit_trigger_path: NodePath
## The way back to room 08. Unlike every other room's reverse exit this one waits
## on the boss: the closed gate does not keep the player out of it (stopped at the
## gate's face their capsule still reaches in), so an always-active trigger would
## be a way out of a sealed arena.
@export var reverse_exit_trigger_path: NodePath

@onready var firefly_pool: FireflyPool = get_node_or_null(firefly_pool_path) as FireflyPool
@onready var exit_trigger: ExitTrigger = get_node_or_null(exit_trigger_path) as ExitTrigger
@onready var reverse_exit_trigger: ExitTrigger = get_node_or_null(reverse_exit_trigger_path) as ExitTrigger
@onready var boss_spawn: Marker2D = get_node_or_null(boss_spawn_path) as Marker2D

@onready var boss_gate: BossGate = get_node_or_null(boss_gate_path) as BossGate

## True once the player has walked in; the fight only arms once.
var has_triggered: bool = false
## The live Tolo, when the scene exists. Null in this slice.
var boss: Node = null


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	# The ways out stay dark until the guardian falls.
	if exit_trigger:
		exit_trigger.deactivate()
	if reverse_exit_trigger:
		reverse_exit_trigger.deactivate()


func _on_body_entered(body: Node2D) -> void:
	if has_triggered or not body.is_in_group("player"):
		return
	has_triggered = true

	_seal_arena()
	_dim_safety_light()
	_spawn_boss()


# ── Fight setup ──────────────────────────────────────────

func _seal_arena() -> void:
	if boss_gate:
		boss_gate.close()


func _dim_safety_light() -> void:
	## Kills the gold light at the entrance. Art Bible §3.3: the cue that means
	## "safe" switching off is itself the warning.
	if firefly_pool:
		firefly_pool.dim(LIGHT_DIM_SECONDS)


func _spawn_boss() -> void:
	if not ResourceLoader.exists(TOLO_SCENE):
		push_warning("BossEntranceTrigger: %s not found — arena sealed without a boss." % TOLO_SCENE)
		return

	var scene: PackedScene = load(TOLO_SCENE) as PackedScene
	if scene == null:
		return

	var tolo: Node = scene.instantiate()
	# Sibling of this trigger rather than its child: the boss belongs to the
	# room, and a body parented under an Area2D would be dragged with it.
	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(tolo)
	if boss_spawn and tolo is Node2D:
		(tolo as Node2D).position = boss_spawn.position
	boss = tolo
	boss_spawned.emit()

	if tolo.has_signal("tolo_defeated"):
		tolo.connect("tolo_defeated", _on_tolo_defeated)
	else:
		push_warning("BossEntranceTrigger: %s has no tolo_defeated signal." % TOLO_SCENE)


# ── Fight end ────────────────────────────────────────────

## Tolo falls: the gate opens and the ways out become reachable — onward to the
## ending, and back the way the player came.
func _on_tolo_defeated() -> void:
	if boss_gate:
		boss_gate.open()
	if exit_trigger:
		exit_trigger.activate()
	if reverse_exit_trigger:
		reverse_exit_trigger.activate()
