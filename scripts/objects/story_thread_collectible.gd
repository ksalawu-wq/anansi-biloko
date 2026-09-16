class_name StoryThreadCollectible
extends Area2D
## Story Thread exploration collectible.
##
## Collectible item found throughout the biomes. When collected by Anansi,
## adds a thread to GameState and is removed from the world.

@export var bob_amplitude: float = 4.0
@export var bob_speed: float = 3.0

var _initial_y: float = 0.0
var _time_elapsed: float = 0.0


func _ready() -> void:
	_initial_y = position.y
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	# Gentle floating bob animation
	_time_elapsed += delta
	position.y = _initial_y + sin(_time_elapsed * bob_speed) * bob_amplitude


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		var collected: bool = false
		var game_state_node: Node = get_node_or_null("/root/GameState")
		if game_state_node != null:
			collected = game_state_node.collect_story_thread()
		elif Engine.has_singleton("GameState"):
			collected = Engine.get_singleton("GameState").collect_story_thread()
		
		if not collected:
			push_warning("StoryThread: GameState already at MAX_THREADS.")
		queue_free()
