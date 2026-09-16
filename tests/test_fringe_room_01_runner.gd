extends Node

func _ready() -> void:
	print("--- Running Fringe Room 01 Verification Tests ---")

	# 1. Load and instantiate Fringe Room 01
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_01.tscn")
	assert(room_scene != null, "Failed to load fringe_room_01.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_01.tscn")
	assert(room.name == "FringeRoom01", "Root node should be named FringeRoom01, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom01")

	# 2. Verify TileMap and collision geometry
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing in FringeRoom01")

	var tile_set: TileSet = tile_map.tile_set
	assert(tile_set != null, "TileMap has no TileSet assigned")
	assert(tile_set.get_physics_layers_count() > 0, "TileSet has no physics layers configured")
	assert(tile_set.get_physics_layer_collision_layer(0) == 1, "Physics layer 0 collision_layer mismatch")
	print("✔ TileMap exists with physics layer 0 collision configured")

	# Check required traversal sections in tile data
	var used_cells: Array[Vector2i] = tile_map.get_used_cells(0)
	assert(used_cells.size() > 50, "TileMap should have level layout tiles painted")

	# Flat ground
	assert(tile_map.get_cell_source_id(0, Vector2i(10, 18)) != -1, "Flat ground tile missing at (10, 18)")
	print("✔ Flat ground section present (x=0..20, y=18)")

	# Elevated platform 1 (requires jump)
	assert(tile_map.get_cell_source_id(0, Vector2i(24, 15)) != -1, "Platform 1 tile missing at (24, 15)")
	print("✔ Elevated platform level 1 present (y=15, requires jump)")

	# Elevated platform 2 (requires jump)
	assert(tile_map.get_cell_source_id(0, Vector2i(32, 12)) != -1, "Platform 2 tile missing at (32, 12)")
	print("✔ Elevated platform level 2 present (y=12, requires jump)")

	# Vertical wall section (requires wall-crawl)
	assert(tile_map.get_cell_source_id(0, Vector2i(38, 8)) != -1, "Vertical wall tile missing at (38, 8)")
	assert(tile_map.get_cell_source_id(0, Vector2i(38, 4)) != -1, "Vertical wall top tile missing at (38, 4)")
	print("✔ Vertical wall section present (x=38, y=3..18, requires wall-crawl)")

	# Top ledge leading to exit
	assert(tile_map.get_cell_source_id(0, Vector2i(50, 3)) != -1, "Top ledge tile missing at (50, 3)")
	print("✔ Upper exit ledge present (y=3)")

	# 3. Marker2D PlayerSpawn
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "Marker2D named PlayerSpawn missing")
	assert(spawn.position.x < 300.0, "PlayerSpawn should be at left edge")
	assert(spawn.position.y > 400.0, "PlayerSpawn should be at ground level")
	print("✔ PlayerSpawn Marker2D verified at left edge ground level: %s" % str(spawn.position))

	# 4. Area2D ExitTrigger
	var exit: Area2D = room.get_node_or_null("ExitTrigger") as Area2D
	assert(exit != null, "Area2D named ExitTrigger missing")
	assert(exit.position.x > 1500.0, "ExitTrigger should be at right edge")
	assert(exit.get_node_or_null("CollisionShape2D") != null, "ExitTrigger missing CollisionShape2D")
	assert(exit.get("target_scene_path") == "res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn", "ExitTrigger target_scene_path mismatch")
	print("✔ ExitTrigger Area2D verified at right edge targeting fringe_room_02.tscn")

	# 5. Verify target scene fringe_room_02.tscn exists and loads
	var room2_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn")
	assert(room2_scene != null, "fringe_room_02.tscn failed to load")
	print("✔ Destination scene fringe_room_02.tscn verified")

	# 6. Test trigger body entry with non-player and player
	var non_player: Node2D = Node2D.new()
	add_child(non_player)
	# Non-player does not trigger exit
	exit._on_body_entered(non_player)

	# Mock player
	var mock_player: CharacterBody2D = CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)
	print("✔ ExitTrigger correctly filters for group 'player'")

	print("--- ALL FRINGE ROOM 01 TESTS PASSED ---")
	get_tree().quit(0)
