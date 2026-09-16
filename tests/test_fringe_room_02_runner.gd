extends Node

func _ready() -> void:
	print("--- Running Fringe Room 02 Verification Tests ---")

	# 1. Load and instantiate Fringe Room 02
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn")
	assert(room_scene != null, "Failed to load fringe_room_02.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_02.tscn")
	assert(room.name == "FringeRoom02", "Root node should be named FringeRoom02, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom02")

	# 2. Verify TileMap and upper path gap
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing in FringeRoom02")

	# Lower corridor floor
	assert(tile_map.get_cell_source_id(0, Vector2i(20, 18)) != -1, "Lower corridor floor missing at (20, 18)")
	assert(tile_map.get_cell_source_id(0, Vector2i(35, 18)) != -1, "Lower corridor floor missing at (35, 18)")
	print("✔ Lower corridor floor verified (x=12..50, y=18)")

	# Upper path Platform A ends at x=22
	assert(tile_map.get_cell_source_id(0, Vector2i(22, 9)) != -1, "Platform A end tile missing at (22, 9)")

	# Gap across x=23..31 (9 tiles = 288px ~ 280px gap)
	for x in range(23, 32):
		assert(tile_map.get_cell_source_id(0, Vector2i(x, 9)) == -1, "Tile found inside 280px gap at (%d, 9)" % x)

	# Upper path Platform B starts at x=32
	assert(tile_map.get_cell_source_id(0, Vector2i(32, 9)) != -1, "Platform B start tile missing at (32, 9)")
	print("✔ Upper path 280px horizontal gap verified (empty between x=22 and x=32)")

	# 3. Verify PlayerSpawn
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.x < 300.0 and spawn.position.y > 400.0, "PlayerSpawn position incorrect")
	print("✔ PlayerSpawn Marker2D verified at: %s" % str(spawn.position))

	# 4. Verify Bell-Stalker instance and patrol boundaries in lower corridor
	var patrol_start: Marker2D = room.get_node_or_null("PatrolStart") as Marker2D
	var patrol_end: Marker2D = room.get_node_or_null("PatrolEnd") as Marker2D
	assert(patrol_start != null, "PatrolStart Marker2D missing")
	assert(patrol_end != null, "PatrolEnd Marker2D missing")
	assert(patrol_start.position.x < patrol_end.position.x, "PatrolStart should be to the left of PatrolEnd")
	assert(patrol_end.position.x < 1700.0, "PatrolEnd should stay well before exit trigger to keep stalker in lower corridor")
	print("✔ Patrol boundaries verified: start at %s, end at %s" % [str(patrol_start.position), str(patrol_end.position)])

	var stalker: BellStalker = room.get_node_or_null("BellStalker") as BellStalker
	assert(stalker != null, "BellStalker instance missing from lower corridor")
	assert(stalker.position.y > 450.0, "BellStalker should be located in lower corridor")
	assert(stalker.current_state == BellStalker.State.PATROL, "BellStalker initial state should be PATROL")
	assert(stalker.patrol_start == patrol_start, "BellStalker patrol_start mismatch")
	assert(stalker.patrol_end == patrol_end, "BellStalker patrol_end mismatch")
	print("✔ Bell-Stalker instanced in lower corridor (position: %s, state: PATROL, patrol bounds bound)" % str(stalker.position))

	# Test patrol reversal at boundaries
	stalker.facing_direction = 1.0
	stalker.global_position.x = patrol_end.global_position.x + 5.0
	stalker._process_patrol(0.016)
	assert(stalker.facing_direction == -1.0, "Stalker should reverse to left when reaching PatrolEnd")
	print("✔ Bell-Stalker reverses direction upon reaching PatrolEnd boundary")

	stalker.facing_direction = -1.0
	stalker.global_position.x = patrol_start.global_position.x - 5.0
	stalker._process_patrol(0.016)
	assert(stalker.facing_direction == 1.0, "Stalker should reverse to right when reaching PatrolStart")
	print("✔ Bell-Stalker reverses direction upon reaching PatrolStart boundary")

	# 5. Verify StoryThread_01 at far end of upper path
	var story_thread: Area2D = room.get_node_or_null("StoryThread_01") as Area2D
	assert(story_thread != null, "StoryThread_01 Area2D missing")
	assert(story_thread.position.x > 1200.0, "StoryThread_01 should be at far end of upper path")
	assert(story_thread.position.y < 350.0, "StoryThread_01 should be elevated on upper path")
	assert(story_thread.get_node_or_null("CollisionShape2D") != null, "StoryThread_01 missing CollisionShape2D")
	assert(story_thread.get_node_or_null("Sprite2D") != null, "StoryThread_01 missing Sprite2D")
	print("✔ StoryThread_01 Area2D verified at far end of upper path: %s" % str(story_thread.position))

	# Test StoryThread_01 collection
	GameState.story_threads = 0
	var mock_player: CharacterBody2D = CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)

	story_thread._on_body_entered(mock_player)
	assert(GameState.story_threads == 1, "Story thread count should increment to 1, got %d" % GameState.story_threads)
	assert(story_thread.is_queued_for_deletion(), "StoryThread_01 should be queued for deletion on collection")
	print("✔ StoryThread_01 increments GameState.story_threads and calls queue_free()")

	# 6. Verify ExitTrigger
	var exit: Area2D = room.get_node_or_null("ExitTrigger") as Area2D
	assert(exit != null, "ExitTrigger Area2D missing")
	assert(exit.position.x > 1500.0, "ExitTrigger should be at right edge")
	assert(exit.get("target_scene_path") == "res://scenes/levels/fringe_of_whispers/fringe_room_03.tscn", "ExitTrigger target mismatch")
	print("✔ ExitTrigger Area2D verified targeting fringe_room_03.tscn")

	# 7. Verify destination scene fringe_room_03.tscn
	var room3_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_03.tscn")
	assert(room3_scene != null, "fringe_room_03.tscn failed to load")
	print("✔ Destination scene fringe_room_03.tscn verified")

	print("--- ALL FRINGE ROOM 02 TESTS PASSED ---")
	get_tree().quit(0)
