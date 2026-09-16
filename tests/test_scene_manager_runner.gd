extends Node
## Automated verification for SceneManager autoload.

func _ready() -> void:
	print("--- Running SceneManager Verification Tests ---")

	# 1. Verify SceneManager autoload exists
	var scene_manager: Node = get_node_or_null("/root/SceneManager")
	assert(scene_manager != null, "SceneManager autoload not found at /root/SceneManager")
	print("✔ SceneManager autoload is present in SceneTree")

	# 2. Test scene WITHOUT PlayerSpawn
	var empty_scene: Node2D = Node2D.new()
	empty_scene.name = "EmptyTestScene"
	add_child(empty_scene)

	scene_manager._handle_scene_loaded(empty_scene)
	var players_in_empty: Array[Node] = []
	for node in get_tree().get_nodes_in_group("player"):
		if empty_scene.is_ancestor_of(node):
			players_in_empty.append(node)
	assert(players_in_empty.is_empty(), "Scene without PlayerSpawn should not spawn a player")
	print("✔ Scene without PlayerSpawn does not spawn player")
	empty_scene.queue_free()

	# 3. Test scene WITH PlayerSpawn
	var spawn_scene: Node2D = Node2D.new()
	spawn_scene.name = "SpawnTestScene"
	var marker: Marker2D = Marker2D.new()
	marker.name = "PlayerSpawn"
	marker.position = Vector2(175.0, 320.0)
	spawn_scene.add_child(marker)
	add_child(spawn_scene)

	var signal_fired: Array[bool] = [false]
	var spawned_ref: Array[Node2D] = [null]
	var callable: Callable = func(p: Node2D) -> void:
		signal_fired[0] = true
		spawned_ref[0] = p

	scene_manager.player_spawned.connect(callable)

	scene_manager._handle_scene_loaded(spawn_scene)

	scene_manager.player_spawned.disconnect(callable)

	assert(signal_fired[0], "player_spawned signal should be emitted")
	assert(spawned_ref[0] != null, "Spawned player reference should not be null")
	assert(spawned_ref[0].is_in_group("player"), "Spawned player must be in group 'player'")
	assert(spawn_scene.is_ancestor_of(spawned_ref[0]), "Spawned player must be a child of the loaded scene")
	assert(is_equal_approx(spawned_ref[0].global_position.x, 175.0), "Player X position mismatch: got %f" % spawned_ref[0].global_position.x)
	assert(is_equal_approx(spawned_ref[0].global_position.y, 320.0), "Player Y position mismatch: got %f" % spawned_ref[0].global_position.y)
	assert(scene_manager.get_player() == spawned_ref[0], "SceneManager.get_player() should return active player")
	print("✔ Player correctly instanced at PlayerSpawn global_position with group 'player'")

	# 4. Test duplicate prevention
	var player_count_before: int = get_tree().get_nodes_in_group("player").size()
	# Trigger spawn logic again on the same scene with existing player
	scene_manager._last_processed_scene = null # reset guard to test player existence check
	scene_manager._spawn_player_if_spawn_point_exists(spawn_scene)
	var player_count_after: int = get_tree().get_nodes_in_group("player").size()
	assert(player_count_before == player_count_after, "Duplicate player must not be spawned")
	print("✔ Duplicate player prevented when player already exists in scene")

	spawn_scene.queue_free()

	print("--- ALL SCENE_MANAGER TESTS PASSED ---")
	get_tree().quit(0)
