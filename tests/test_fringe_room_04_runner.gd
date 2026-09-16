extends Node
## Verification tests for Fringe Room 04 — Grass Ambush.

func _ready() -> void:
	print("--- Running Fringe Room 04 Verification Tests ---")

	# 1. Load and instantiate
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_04.tscn")
	assert(room_scene != null, "Failed to load fringe_room_04.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_04.tscn")
	assert(room.name == "FringeRoom04", "Root node should be named FringeRoom04, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom04")

	# 2. Verify TileMap with lower + upper paths
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing")
	# Lower floor
	assert(tile_map.get_cell_source_id(0, Vector2i(20, 18)) != -1, "Lower floor tile missing at (20, 18)")
	# Upper ledge (from Room 02 tile data — platforms at y=9)
	assert(tile_map.get_cell_source_id(0, Vector2i(12, 9)) != -1, "Upper ledge tile missing at (12, 9)")
	print("✔ TileMap verified with lower corridor + upper ledge path")

	# 3. Verify PlayerSpawn
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.x < 200.0, "PlayerSpawn should be at left edge")
	print("✔ PlayerSpawn at: %s" % str(spawn.position))

	# 4. Verify FireflyPool entrance marker
	var firefly: Node2D = room.get_node_or_null("FireflyPool") as Node2D
	assert(firefly != null, "FireflyPool missing at entrance")
	assert(firefly.position.x < 300.0, "FireflyPool should be near entrance")
	print("✔ FireflyPool at entrance: %s" % str(firefly.position))

	# 5. Verify both Bell-Stalkers exist and are in group "bell_stalker"
	var stalker_a: BellStalker = room.get_node_or_null("BellStalkerA") as BellStalker
	var stalker_b: BellStalker = room.get_node_or_null("BellStalkerB") as BellStalker
	assert(stalker_a != null, "BellStalkerA missing")
	assert(stalker_b != null, "BellStalkerB missing")
	assert(stalker_a.is_in_group("bell_stalker"), "BellStalkerA should be in group 'bell_stalker'")
	assert(stalker_b.is_in_group("bell_stalker"), "BellStalkerB should be in group 'bell_stalker'")
	assert(stalker_a.current_state == BellStalker.State.PATROL, "BellStalkerA should start in PATROL")
	assert(stalker_b.current_state == BellStalker.State.PATROL, "BellStalkerB should start in PATROL")
	print("✔ Both Bell-Stalkers in group 'bell_stalker', initial state PATROL")

	# 6. Verify 4 TallGrass instances on lower path
	var grass1: Node2D = room.get_node_or_null("TallGrass1") as Node2D
	var grass2: Node2D = room.get_node_or_null("TallGrass2") as Node2D
	var grass3: Node2D = room.get_node_or_null("TallGrass3") as Node2D
	var grass4: Node2D = room.get_node_or_null("TallGrass4") as Node2D
	assert(grass1 != null and grass2 != null and grass3 != null and grass4 != null,
		"All 4 TallGrass instances required")
	for grass: Node2D in [grass1, grass2, grass3, grass4]:
		assert(grass.position.y > 400.0, "%s should be on lower path" % grass.name)
	print("✔ 4 TallGrass instances verified on lower path")

	# 7. Verify 2 BellTripwire instances
	var tripwire1: Node2D = room.get_node_or_null("BellTripwire1") as Node2D
	var tripwire2: Node2D = room.get_node_or_null("BellTripwire2") as Node2D
	assert(tripwire1 != null, "BellTripwire1 missing")
	assert(tripwire2 != null, "BellTripwire2 missing")
	assert(tripwire1.position.y > 400.0, "BellTripwire1 should be on lower path")
	assert(tripwire2.position.y > 400.0, "BellTripwire2 should be on lower path")
	print("✔ 2 BellTripwire instances on lower path")

	# 8. Test tripwire alerts both stalkers simultaneously
	assert(stalker_a.current_state == BellStalker.State.PATROL, "StalkerA should be PATROL before tripwire test")
	assert(stalker_b.current_state == BellStalker.State.PATROL, "StalkerB should be PATROL before tripwire test")

	# Manually call tripwire's body_entered handler with a mock player
	var mock_player: CharacterBody2D = CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)

	tripwire1._on_body_entered(mock_player)
	assert(stalker_a.current_state == BellStalker.State.ALERT,
		"BellStalkerA should transition to ALERT when tripwire triggers")
	assert(stalker_b.current_state == BellStalker.State.ALERT,
		"BellStalkerB should transition to ALERT when tripwire triggers")
	print("✔ Tripwire trigger alerts BOTH Bell-Stalkers simultaneously")

	# 9. Verify upper ledge path has no traps
	# All traps (tripwires, grass) should have y > 400 (lower path).
	# Upper ledge is at y ~288 (row 9 × 32px).
	var trap_nodes: Array[Node] = []
	trap_nodes.append_array([tripwire1, tripwire2, grass1, grass2, grass3, grass4])
	for trap: Node2D in trap_nodes:
		assert(trap.position.y > 400.0, "Trap %s at y=%s should not be on upper path" % [trap.name, trap.position.y])
	print("✔ Upper ledge path verified trap-free (all traps on lower path)")

	# 10. Verify ExitTrigger
	var exit: Area2D = room.get_node_or_null("ExitTrigger") as Area2D
	assert(exit != null, "ExitTrigger missing")
	assert(exit.position.x > 1500.0, "ExitTrigger should be at right edge")
	assert(exit.get("target_scene_path") == "res://scenes/levels/fringe_of_whispers/fringe_room_05.tscn",
		"ExitTrigger target mismatch")
	print("✔ ExitTrigger targeting fringe_room_05.tscn")

	print("--- ALL FRINGE ROOM 04 TESTS PASSED ---")
	get_tree().quit(0)
