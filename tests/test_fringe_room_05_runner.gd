extends Node
## Verification tests for Fringe Room 05 — Tripwire Corridor.
##
## Dedicated trap room: 5 Bell Tripwires with Firefly Pool safe zones in
## between, a sentry Bell-Stalker (patrol_speed = 0) at the far end, and
## Story Thread #2 behind a wall-crawl vertical shaft at the midpoint.

func _ready() -> void:
	print("--- Running Fringe Room 05 Verification Tests ---")

	# 1. Load and instantiate
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_05.tscn")
	assert(room_scene != null, "Failed to load fringe_room_05.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_05.tscn")
	assert(room.name == "FringeRoom05", "Root node should be named FringeRoom05, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom05")

	# 2. Verify TileMap with corridor + vertical shaft
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing")
	# Floor tiles
	assert(tile_map.get_cell_source_id(0, Vector2i(10, 18)) != -1, "Floor tile missing at (10, 18)")
	assert(tile_map.get_cell_source_id(0, Vector2i(40, 20)) != -1, "Floor tile missing at (40, 20)")
	# Vertical shaft walls (columns 28 and 31, mid-height)
	assert(tile_map.get_cell_source_id(0, Vector2i(28, 10)) != -1, "Shaft left wall missing at (28, 10)")
	assert(tile_map.get_cell_source_id(0, Vector2i(31, 10)) != -1, "Shaft right wall missing at (31, 10)")
	print("✔ TileMap verified: long corridor + vertical shaft for wall-crawl")

	# 3. Verify PlayerSpawn at left edge
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.x < 200.0, "PlayerSpawn should be at left edge (x < 200), got: %.1f" % spawn.position.x)
	print("✔ PlayerSpawn at left edge: %s" % str(spawn.position))

	# ─────────────────────────────────────────────────────────
	# REQUIRED TEST A: 5 BellTripwire instances present
	# ─────────────────────────────────────────────────────────
	var tripwires: Array[BellTripwire] = []
	for child: Node in room.get_children():
		if child is BellTripwire:
			tripwires.append(child as BellTripwire)
	assert(tripwires.size() == 5, "Expected exactly 5 BellTripwire instances, found: %d" % tripwires.size())
	# All tripwires should be on the corridor floor (y > 400)
	for tw: BellTripwire in tripwires:
		assert(tw.position.y > 400.0, "%s should be on corridor floor (y > 400), got: %.1f" % [tw.name, tw.position.y])
	print("✔ 5 BellTripwire instances present on corridor floor")

	# 4. Verify 4 FireflyPool instances in gaps between tripwires
	var fireflies: Array[FireflyPool] = []
	for child: Node in room.get_children():
		if child is FireflyPool:
			fireflies.append(child as FireflyPool)
	assert(fireflies.size() == 4, "Expected exactly 4 FireflyPool instances, found: %d" % fireflies.size())
	print("✔ 4 FireflyPool instances in gaps between tripwires")

	# 5. Verify firefly pools are positioned between adjacent tripwires (safe zones)
	# Sort both by x position
	tripwires.sort_custom(func(a: BellTripwire, b: BellTripwire) -> bool: return a.position.x < b.position.x)
	fireflies.sort_custom(func(a: FireflyPool, b: FireflyPool) -> bool: return a.position.x < b.position.x)
	for i: int in range(fireflies.size()):
		var fw: FireflyPool = fireflies[i]
		# Each firefly pool should sit between tripwire[i] and tripwire[i+1]
		assert(fw.position.x > tripwires[i].position.x,
			"FireflyPool %s (x=%.1f) should be after tripwire %s (x=%.1f)" %
			[fw.name, fw.position.x, tripwires[i].name, tripwires[i].position.x])
		assert(fw.position.x < tripwires[i + 1].position.x,
			"FireflyPool %s (x=%.1f) should be before tripwire %s (x=%.1f)" %
			[fw.name, fw.position.x, tripwires[i + 1].name, tripwires[i + 1].position.x])
	print("✔ Each FireflyPool is positioned between adjacent tripwires")

	# ─────────────────────────────────────────────────────────
	# REQUIRED TEST B: Sentry Bell-Stalker has patrol_speed == 0
	# ─────────────────────────────────────────────────────────
	var sentry: BellStalker = room.get_node_or_null("SentryBellStalker") as BellStalker
	assert(sentry != null, "SentryBellStalker missing")
	assert(sentry.is_in_group("bell_stalker"), "SentryBellStalker should be in group 'bell_stalker'")
	assert(is_zero_approx(sentry.patrol_speed),
		"Sentry Bell-Stalker patrol_speed should be 0 (got: %.1f) — sentry variant" % sentry.patrol_speed)
	assert(sentry.position.x > 1500.0,
		"Sentry should be at the far end of the corridor (x > 1500), got: %.1f" % sentry.position.x)
	print("✔ Sentry Bell-Stalker at far end with patrol_speed = 0")

	# ─────────────────────────────────────────────────────────
	# REQUIRED TEST C: StoryThread_02 calls collect_story_thread()
	# ─────────────────────────────────────────────────────────
	var thread: Area2D = room.get_node_or_null("StoryThread_02") as Area2D
	assert(thread != null, "StoryThread_02 missing")
	assert(thread is StoryThreadCollectible, "StoryThread_02 should use the StoryThreadCollectible script")
	# Story thread should be elevated (wall-crawl required) — in the vertical shaft/alcove area
	assert(thread.position.y < 300.0,
		"StoryThread_02 should be elevated (y < 300) requiring wall-crawl, got: %.1f" % thread.position.y)
	assert(thread.get_node_or_null("CollisionShape2D") != null, "StoryThread_02 missing CollisionShape2D")
	assert(thread.get_node_or_null("Sprite2D") != null, "StoryThread_02 missing Sprite2D")

	var game_state: Node = get_node_or_null("/root/GameState")
	assert(game_state != null, "GameState autoload not found at /root/GameState")
	var threads_before: int = game_state.story_threads
	# Simulate the player entering the collectible
	var mock_player: CharacterBody2D = CharacterBody2D.new()
	mock_player.add_to_group("player")
	add_child(mock_player)
	thread._on_body_entered(mock_player)
	assert(game_state.story_threads == threads_before + 1,
		"StoryThread_02 should call collect_story_thread() (threads: %d -> %d, expected %d)" %
		[threads_before, game_state.story_threads, threads_before + 1])
	print("✔ StoryThread_02 collection calls GameState.collect_story_thread() (%d -> %d)" %
		[threads_before, game_state.story_threads])

	# 6. Verify ExitTrigger at right edge targeting fringe_room_06.tscn
	var exit: ExitTrigger = room.get_node_or_null("ExitTrigger") as ExitTrigger
	assert(exit != null, "ExitTrigger missing")
	assert(exit.position.x > 1500.0, "ExitTrigger should be at right edge (x > 1500), got: %.1f" % exit.position.x)
	assert(exit.target_scene_path == "res://scenes/levels/fringe_of_whispers/fringe_room_06.tscn",
		"ExitTrigger target mismatch: %s" % exit.target_scene_path)
	print("✔ ExitTrigger at right edge targeting fringe_room_06.tscn")

	print("--- ALL FRINGE ROOM 05 TESTS PASSED ---")
	get_tree().quit(0)
