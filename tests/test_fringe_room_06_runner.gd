extends Node
## Verification tests for Fringe Room 06 — Firefly Grove (Dark Room).

func _ready() -> void:
	print("--- Running Fringe Room 06 Verification Tests ---")

	# 1. Load and instantiate Fringe Room 06
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_06.tscn")
	assert(room_scene != null, "Failed to load fringe_room_06.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_06.tscn")
	assert(room.name == "FringeRoom06", "Root node should be named FringeRoom06, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom06")

	# 2. Verify CanvasModulate node and color #0D0A08
	var canvas_modulate: CanvasModulate = room.get_node_or_null("CanvasModulate") as CanvasModulate
	assert(canvas_modulate != null, "CanvasModulate node missing as child of root")
	var expected_color: Color = Color("#0D0A08")
	assert(canvas_modulate.color.is_equal_approx(expected_color),
		"CanvasModulate color should be #0D0A08 (%s), got: %s" % [expected_color, canvas_modulate.color])
	print("✔ CanvasModulate node present with color #0D0A08 (%s)" % canvas_modulate.color.to_html(false))

	# 3. Verify TileMap with medium room layout (flat + platform variation)
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing")
	# Check flat floor at row 18
	assert(tile_map.get_cell_source_id(0, Vector2i(10, 18)) != -1, "Flat floor missing at (10, 18)")
	assert(tile_map.get_cell_source_id(0, Vector2i(35, 18)) != -1, "Flat floor missing at (35, 18)")
	# Check elevated platform variation (y=15)
	assert(tile_map.get_cell_source_id(0, Vector2i(22, 15)) != -1, "Platform A missing at (22, 15)")
	assert(tile_map.get_cell_source_id(0, Vector2i(48, 15)) != -1, "Platform B missing at (48, 15)")
	print("✔ TileMap verified with flat floor and platform variation")

	# 4. Verify exactly 5 FireflyPools present
	var pools: Array[FireflyPool] = []
	for child: Node in room.get_children():
		if child is FireflyPool:
			pools.append(child as FireflyPool)
	assert(pools.size() == 5, "Expected exactly 5 FireflyPool instances, found: %d" % pools.size())
	for i in range(pools.size()):
		var pool: FireflyPool = pools[i]
		var light: PointLight2D = pool.get_node_or_null("PointLight2D") as PointLight2D
		assert(light != null, "FireflyPool %s missing PointLight2D child" % pool.name)
		print("  - %s at position %s" % [pool.name, str(pool.position)])
	print("✔ Exactly 5 FireflyPool instances present")

	# 5. Verify exactly 3 SnarePits present in dark floor areas between pools
	var pits: Array[SnarePit] = []
	for child: Node in room.get_children():
		if child is SnarePit:
			pits.append(child as SnarePit)
	assert(pits.size() == 3, "Expected exactly 3 SnarePit instances, found: %d" % pits.size())
	for pit: SnarePit in pits:
		# Verify floor height
		assert(pit.position.y > 500.0, "SnarePit %s should be placed on floor level (y > 500)" % pit.name)
		# Art Bible §3.3 / firefly_pool.gd rule: No traps placed within 96px of FireflyPool center
		for pool: FireflyPool in pools:
			var dist: float = pit.position.distance_to(pool.position)
			assert(dist >= 96.0,
				"SnarePit %s at %s is within %.1f px of %s at %s (< 96px safe zone radius!)" %
				[pit.name, str(pit.position), dist, pool.name, str(pool.position)])
		print("  - %s at %s (dark floor area, >96px from all pools)" % [pit.name, str(pit.position)])
	print("✔ Exactly 3 SnarePits present and verified in dark areas between pools")

	# 6. Verify 1 Bell-Stalker with patrol boundary restricted to FireflyPool radius
	var stalker: BellStalker = room.get_node_or_null("BellStalker") as BellStalker
	assert(stalker != null, "BellStalker missing in room")
	assert(stalker.is_in_group("bell_stalker"), "BellStalker must be in group 'bell_stalker'")
	assert(stalker.patrol_start != null, "BellStalker patrol_start Marker2D missing")
	assert(stalker.patrol_end != null, "BellStalker patrol_end Marker2D missing")

	# Find closest pool to patrol center
	var patrol_mid_x: float = (stalker.patrol_start.global_position.x + stalker.patrol_end.global_position.x) / 2.0
	var nearest_pool: FireflyPool = null
	var min_pool_dist: float = 999999.0
	for pool: FireflyPool in pools:
		var d: float = absf(pool.global_position.x - patrol_mid_x)
		if d < min_pool_dist:
			min_pool_dist = d
			nearest_pool = pool

	assert(nearest_pool != null, "Could not find associated FireflyPool for BellStalker")
	var start_dist_to_pool: float = absf(stalker.patrol_start.global_position.x - nearest_pool.global_position.x)
	var end_dist_to_pool: float = absf(stalker.patrol_end.global_position.x - nearest_pool.global_position.x)
	assert(start_dist_to_pool <= 80.0,
		"PatrolStart (x=%.1f) must be within 80px of pool center (x=%.1f), dist: %.1f" %
		[stalker.patrol_start.global_position.x, nearest_pool.global_position.x, start_dist_to_pool])
	assert(end_dist_to_pool <= 80.0,
		"PatrolEnd (x=%.1f) must be within 80px of pool center (x=%.1f), dist: %.1f" %
		[stalker.patrol_end.global_position.x, nearest_pool.global_position.x, end_dist_to_pool])
	print("✔ Bell-Stalker patrol markers are within 80px of %s center (start: %.1f px, end: %.1f px)" %
		[nearest_pool.name, start_dist_to_pool, end_dist_to_pool])

	# 7. Verify Bell-Stalker patrol movement stays strictly within boundary
	var min_patrol_x: float = minf(stalker.patrol_start.global_position.x, stalker.patrol_end.global_position.x)
	var max_patrol_x: float = maxf(stalker.patrol_start.global_position.x, stalker.patrol_end.global_position.x)

	assert(stalker.current_state == BellStalker.State.PATROL, "BellStalker should start in PATROL state")
	stalker.global_position = Vector2((min_patrol_x + max_patrol_x) / 2.0, stalker.global_position.y)
	stalker.facing_direction = 1.0

	# Step through patrol physics process for 120 steps (~2 seconds of game time)
	var delta_time: float = 1.0 / 60.0
	var turned_at_max: bool = false
	var turned_at_min: bool = false

	for step in range(180):
		stalker._process_patrol(delta_time)
		# Manually update position since move_and_slide runs in physics_process
		stalker.global_position.x += stalker.velocity.x * delta_time

		# Boundary check: stalker must never escape [min_patrol_x - 1.0, max_patrol_x + 1.0]
		assert(stalker.global_position.x >= min_patrol_x - 1.0,
			"BellStalker moved past left patrol boundary: x=%.2f, min=%.2f" %
			[stalker.global_position.x, min_patrol_x])
		assert(stalker.global_position.x <= max_patrol_x + 1.0,
			"BellStalker moved past right patrol boundary: x=%.2f, max=%.2f" %
			[stalker.global_position.x, max_patrol_x])

		if stalker.facing_direction < 0.0:
			turned_at_max = true
		if turned_at_max and stalker.facing_direction > 0.0:
			turned_at_min = true

	assert(turned_at_max, "BellStalker should have reversed direction at right patrol boundary")
	assert(turned_at_min, "BellStalker should have reversed direction at left patrol boundary")
	print("✔ Bell-Stalker stays strictly within patrol boundaries [%.1f, %.1f] and reverses correctly" %
		[min_patrol_x, max_patrol_x])

	# 8. Verify PlayerSpawn at left edge near entrance FireflyPool
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.x < 200.0, "PlayerSpawn should be at left edge (x < 200), got: %.1f" % spawn.position.x)
	var spawn_dist_to_pool1: float = spawn.position.distance_to(pools[0].position)
	assert(spawn_dist_to_pool1 <= 96.0,
		"PlayerSpawn should be within FireflyPool1 safe zone (<= 96px), got: %.1f" % spawn_dist_to_pool1)
	print("✔ PlayerSpawn at %s near %s (dist: %.1f px)" % [str(spawn.position), pools[0].name, spawn_dist_to_pool1])

	# 9. Verify ExitTrigger at right edge targeting fringe_room_07.tscn within FireflyPool safe zone
	var exit: ExitTrigger = room.get_node_or_null("ExitTrigger") as ExitTrigger
	assert(exit != null, "ExitTrigger missing")
	assert(exit.position.x > 1600.0, "ExitTrigger should be at right edge (x > 1600), got: %.1f" % exit.position.x)
	assert(exit.target_scene_path == "res://scenes/levels/fringe_of_whispers/fringe_room_07.tscn",
		"ExitTrigger target_scene_path mismatch: %s" % exit.target_scene_path)
	var exit_pool: FireflyPool = pools[pools.size() - 1]
	var exit_dist_to_pool: float = exit.position.distance_to(exit_pool.position)
	assert(exit_dist_to_pool <= 96.0,
		"ExitTrigger should be within %s safe zone (<= 96px), got: %.1f" % [exit_pool.name, exit_dist_to_pool])
	print("✔ ExitTrigger targeting fringe_room_07.tscn at %s within %s safe zone (dist: %.1f px)" %
		[str(exit.position), exit_pool.name, exit_dist_to_pool])

	print("--- ALL FRINGE ROOM 06 TESTS PASSED ---")
	get_tree().quit(0)
