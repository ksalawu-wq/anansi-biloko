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

	# 5. A recorded spawn intent picks the named marker over the default
	#    "PlayerSpawn". This is the whole mechanism a reverse exit relies on —
	#    without it the player always arrives at the left edge. travel_to() itself
	#    is not called here because it performs a real scene change; the intent
	#    fields it sets are exercised directly instead.
	var right_scene: Node2D = Node2D.new()
	right_scene.name = "RightMarkerTestScene"
	var default_marker: Marker2D = Marker2D.new()
	default_marker.name = "PlayerSpawn"
	default_marker.position = Vector2(96.0, 320.0)
	right_scene.add_child(default_marker)
	var right_marker: Marker2D = Marker2D.new()
	right_marker.name = "PlayerSpawnRight"
	right_marker.position = Vector2(1000.0, 320.0)
	right_scene.add_child(right_marker)
	add_child(right_scene)

	scene_manager.pending_spawn_marker = "PlayerSpawnRight"
	scene_manager.pending_spawn_facing = -1.0
	scene_manager._spawn_player_if_spawn_point_exists(right_scene)

	var right_player: Node2D = null
	for node: Node in get_tree().get_nodes_in_group("player"):
		if right_scene.is_ancestor_of(node):
			right_player = node as Node2D
	assert(right_player != null, "Player should spawn when a named marker is requested")
	assert(is_equal_approx(right_player.global_position.x, 1000.0),
		"Player should spawn at PlayerSpawnRight (x=1000), got %f" % right_player.global_position.x)
	assert(is_equal_approx(right_player.get("facing_direction"), -1.0),
		"Player should arrive facing left, got %s" % str(right_player.get("facing_direction")))

	# The intent is consumed by the very transition it was recorded for. A stale
	# one would drag the *next* room's spawn to the right edge too.
	assert(scene_manager.pending_spawn_marker == "",
		"pending_spawn_marker should be cleared after spawning, got '%s'" % scene_manager.pending_spawn_marker)
	assert(is_zero_approx(scene_manager.pending_spawn_facing),
		"pending_spawn_facing should be cleared after spawning, got %f" % scene_manager.pending_spawn_facing)
	print("✔ Recorded spawn intent picks the named marker, applies arrival facing, and is consumed")
	right_scene.queue_free()

	# 6. A requested marker the destination does not have must fall back to the
	#    default rather than stranding the player with no spawn at all — and must
	#    still clear the intent, so the miss cannot leak into the following room.
	var miss_scene: Node2D = Node2D.new()
	miss_scene.name = "MissingMarkerTestScene"
	var miss_marker: Marker2D = Marker2D.new()
	miss_marker.name = "PlayerSpawn"
	miss_marker.position = Vector2(96.0, 320.0)
	miss_scene.add_child(miss_marker)
	add_child(miss_scene)

	scene_manager.pending_spawn_marker = "PlayerSpawnRight"
	scene_manager.pending_spawn_facing = -1.0
	scene_manager._spawn_player_if_spawn_point_exists(miss_scene)

	var miss_player: Node2D = null
	for node: Node in get_tree().get_nodes_in_group("player"):
		if miss_scene.is_ancestor_of(node):
			miss_player = node as Node2D
	assert(miss_player != null, "A missing named marker should still spawn at the default")
	assert(is_equal_approx(miss_player.global_position.x, 96.0),
		"Player should fall back to PlayerSpawn (x=96), got %f" % miss_player.global_position.x)
	assert(scene_manager.pending_spawn_marker == "",
		"A missed marker request must still clear the intent, got '%s'" % scene_manager.pending_spawn_marker)
	print("✔ Missing named marker falls back to PlayerSpawn and still clears the intent")
	miss_scene.queue_free()

	print("--- ALL SCENE_MANAGER TESTS PASSED ---")
	get_tree().quit(0)
