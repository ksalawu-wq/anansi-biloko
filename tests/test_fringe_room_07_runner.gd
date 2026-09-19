extends Node
## Verification tests for Fringe Room 07 — The Snare Pit Gauntlet.
##
## Combines every introduced threat (tall grass, Snare Pits, Bell-Stalkers,
## a Bell Tripwire) into one room, with Story Thread #3 as the reward behind
## a climb. Web Sense reveals all hidden threats at once.
##
## The pillar at the end of the floor seals the ground route, so the room is
## only completable if the climb over it is actually scaled to the jump. That
## is what the bridge checks below are for: a bridge that is one step too tall
## or one gap too wide is the same as no bridge at all, and nothing about the
## scene file would look wrong.

## Tile size the room's coordinates are authored in.
const TILE := 32
## Rows 18-20 are the floor, so the walkable surface is the top of row 18.
const FLOOR_SURFACE_Y := 576.0
## Row 6 caps the pillar and carries the ledge: one continuous surface at y=192.
const LEDGE_SURFACE_Y := 192.0

const BRIDGE_W := 80.0
const BRIDGE_H := 16.0
const BRIDGE_COUNT := 4
## #4A3A26 path brown (Art Bible §6), shared with Room 08's real platforms.
const BRIDGE_COLOR := Color(0.29, 0.227, 0.149, 1)
## anansi_spider.gd: jump_velocity 520 against gravity 980 rises 520²/(2·980)
## ≈ 137.9px, so a step taller than that can never be landed on.
const MAX_JUMP_RISE := 137.9
## Held back so the climb is comfortable rather than a frame-perfect input.
const RISE_HEADROOM := 8.0
## A step may not be further across than one platform is wide. Rise and gap are
## not independent: the player spends the arc's spare height covering the gap,
## so a 96px step is comfortable across 48px and frame-perfect across 88px. The
## rise check alone once passed a hop that cleared the ledge by 14px — under two
## frames of input at 60fps — which is the same as no bridge at all.
const MAX_STEP_GAP := BRIDGE_W

## Left column of the pillar the climb has to clear.
const PILLAR_LEFT_X := 52.0 * TILE


func _ready() -> void:
	print("--- Running Fringe Room 07 Verification Tests ---")

	# 1. Load and instantiate
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_07.tscn")
	assert(room_scene != null, "Failed to load fringe_room_07.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_07.tscn")
	assert(room.name == "FringeRoom07", "Root node should be named FringeRoom07, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom07")

	# 2. Verify TileMap: wide flat floor + one vertical pillar closing the route
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing")
	# Flat floor across the room (rows 18-20; its surface is y=576)
	assert(tile_map.get_cell_source_id(0, Vector2i(10, 18)) != -1, "Flat floor missing at (10, 18)")
	assert(tile_map.get_cell_source_id(0, Vector2i(40, 20)) != -1, "Flat floor missing at (40, 20)")
	# Vertical pillar (x=52,53 spanning rows 6-17)
	assert(tile_map.get_cell_source_id(0, Vector2i(52, 10)) != -1, "Wall pillar missing at (52, 10)")
	assert(tile_map.get_cell_source_id(0, Vector2i(53, 15)) != -1, "Wall pillar missing at (53, 15)")
	# Upper ledge that the pillar leads to (x=54-62, rows 6-7)
	assert(tile_map.get_cell_source_id(0, Vector2i(58, 6)) != -1, "Upper ledge missing at (58, 6)")
	# The pillar's base sits on the floor rows, so the ground route dead-ends
	# there. It can still be wall-crawled, but the bridge platforms below are
	# what makes the room completable without that.
	assert(tile_map.get_cell_source_id(0, Vector2i(52, 17)) != -1,
		"Wall pillar must extend down to floor level (52, 17) to block the ground path")
	print("✔ TileMap verified: wide flat floor + one vertical pillar to an upper ledge")

	# ─────────────────────────────────────────────────────────
	# Bridge platforms: the climb from the floor to the upper ledge
	# ─────────────────────────────────────────────────────────
	var bridge: Array[StaticBody2D] = []
	for child: Node in room.get_children():
		if child is StaticBody2D and child.name.begins_with("BridgePlatform"):
			bridge.append(child as StaticBody2D)
	assert(bridge.size() == BRIDGE_COUNT,
		"Expected %d BridgePlatform nodes to span the sealed route, found %d" %
		[BRIDGE_COUNT, bridge.size()])

	for i: int in range(bridge.size()):
		var step: StaticBody2D = bridge[i]
		assert(step.name == "BridgePlatform%d" % (i + 1),
			"Bridge platforms should be named in order, found %s at index %d" % [step.name, i])
		assert(step.collision_layer == 1, "%s must be on the solid layer" % step.name)
		assert(step.collision_mask == 0, "%s should not collide with anything itself" % step.name)

		var shape: CollisionShape2D = step.get_node_or_null("CollisionShape2D") as CollisionShape2D
		assert(shape != null, "%s missing its CollisionShape2D" % step.name)
		assert(shape.shape is RectangleShape2D, "%s needs a RectangleShape2D" % step.name)
		var solid := Vector2(BRIDGE_W, BRIDGE_H)
		assert((shape.shape as RectangleShape2D).size.is_equal_approx(solid),
			"%s should be %s, got %s" % [step.name, str(solid), str((shape.shape as RectangleShape2D).size)])

		var visual: ColorRect = step.get_node_or_null("PathVisual") as ColorRect
		assert(visual != null, "%s missing its PathVisual" % step.name)
		assert(visual.color.is_equal_approx(BRIDGE_COLOR),
			"%s should be #4A3A26, got %s" % [step.name, str(visual.color)])
		var drawn := Vector2(visual.offset_right - visual.offset_left, visual.offset_bottom - visual.offset_top)
		assert(drawn.is_equal_approx(solid),
			"%s PathVisual should be %s, got %s" % [step.name, str(solid), str(drawn)])

		var top: float = _bridge_top(step)
		assert(top < FLOOR_SURFACE_Y, "%s should sit above the floor" % step.name)
		assert(top > LEDGE_SURFACE_Y, "%s should sit below the ledge it climbs to" % step.name)

		if i > 0:
			var below: StaticBody2D = bridge[i - 1]
			assert(step.position.x > below.position.x,
				"%s should be right of %s — the climb runs with the room" % [step.name, below.name])
			var rise: float = _bridge_top(below) - top
			assert(rise > 0.0, "%s is not higher than %s — the bridge would step back down" %
				[step.name, below.name])
			assert(rise <= MAX_JUMP_RISE - RISE_HEADROOM,
				"The step from %s to %s is %.1fpx — beyond the %.1fpx jump" %
				[below.name, step.name, rise, MAX_JUMP_RISE])
			var edge_gap: float = (step.position.x - BRIDGE_W / 2.0) - (below.position.x + BRIDGE_W / 2.0)
			assert(edge_gap <= MAX_STEP_GAP,
				"%s is %.1fpx across from %s — further than a platform is wide (%.0fpx), so the " %
				[step.name, edge_gap, below.name, MAX_STEP_GAP] +
				"arc is spent on distance and the step only clears by a frame or two")
			print("  - %s -> %s: %.0fpx up, %.0fpx across" % [below.name, step.name, rise, edge_gap])

	# Off the floor, and into the ledge: a bridge missing either end is scenery.
	var first: StaticBody2D = bridge[0]
	var last: StaticBody2D = bridge[bridge.size() - 1]
	var first_rise: float = FLOOR_SURFACE_Y - _bridge_top(first)
	assert(first_rise <= MAX_JUMP_RISE - RISE_HEADROOM,
		"%s is %.1fpx above the floor — beyond the %.1fpx jump" % [first.name, first_rise, MAX_JUMP_RISE])
	var last_rise: float = _bridge_top(last) - LEDGE_SURFACE_Y
	assert(last_rise <= MAX_JUMP_RISE - RISE_HEADROOM,
		"%s is %.1fpx below the ledge — the climb stops short" % [last.name, last_rise])

	# The climb lands on the upper surface, not in the pillar's side. The pillar
	# cap (53, 6) and the ledge (54, 6) are both solid, so the top step only has
	# to reach that one surface — and must not overshoot into the rock.
	assert(tile_map.get_cell_source_id(0, Vector2i(53, 6)) != -1,
		"The pillar cap must be solid at (53, 6) for the climb to land on it")
	assert(tile_map.get_cell_source_id(0, Vector2i(54, 6)) != -1,
		"The ledge must be solid at (54, 6) where the climb arrives")
	var last_right: float = last.position.x + BRIDGE_W / 2.0
	assert(last_right <= PILLAR_LEFT_X,
		"%s reaches x=%.1f, into the pillar at %.1f — the climb would arrive inside rock" %
		[last.name, last_right, PILLAR_LEFT_X])
	assert(PILLAR_LEFT_X - last_right <= MAX_JUMP_RISE,
		"%s ends %.1fpx short of the upper surface — out of reach" %
		[last.name, PILLAR_LEFT_X - last_right])
	print("✔ Bridge: %d platforms climbing %.0fpx from the floor (y=%.0f) to the ledge (y=%.0f)" %
		[bridge.size(), FLOOR_SURFACE_Y - LEDGE_SURFACE_Y, FLOOR_SURFACE_Y, LEDGE_SURFACE_Y])

	# 3. Verify PlayerSpawn at left edge
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.x < 200.0, "PlayerSpawn should be at left edge (x < 200), got: %.1f" % spawn.position.x)
	print("✔ PlayerSpawn at left edge: %s" % str(spawn.position))

	# 4. Verify FireflyPool safe respite near the entrance
	var firefly: FireflyPool = room.get_node_or_null("FireflyPool") as FireflyPool
	assert(firefly != null, "FireflyPool missing at entrance")
	assert(firefly.position.x < 300.0, "FireflyPool should be near entrance (x < 300), got: %.1f" % firefly.position.x)
	print("✔ FireflyPool respite at entrance: %s" % str(firefly.position))

	# ─────────────────────────────────────────────────────────
	# REQUIRED TEST A: 4 Snare Pits present AND hidden under Tall Grass
	# ─────────────────────────────────────────────────────────
	var pits: Array[SnarePit] = []
	for child: Node in room.get_children():
		if child is SnarePit:
			pits.append(child as SnarePit)
	assert(pits.size() == 4, "Expected exactly 4 SnarePit instances, found: %d" % pits.size())

	var grasses: Array[TallGrass] = []
	for child: Node in room.get_children():
		if child is TallGrass:
			grasses.append(child as TallGrass)
	assert(grasses.size() >= 4,
		"Expected at least 4 TallGrass instances to conceal pits, found: %d" % grasses.size())

	# Each pit must sit under a grass cluster: matching x (within half a
	# cluster width), the pit positioned at/below the grass origin, and the
	# grass drawn in front (higher z_index) so it visually conceals the pit.
	var half_cluster: float = TallGrass.CLUSTER_WIDTH / 2.0
	for pit: SnarePit in pits:
		var covering_grass: TallGrass = null
		for grass: TallGrass in grasses:
			if absf(grass.position.x - pit.position.x) <= half_cluster:
				covering_grass = grass
				break
		assert(covering_grass != null,
			"SnarePit %s at %s has no TallGrass within %.0fpx to hide it" %
			[pit.name, str(pit.position), half_cluster])
		assert(pit.position.y >= covering_grass.position.y,
			"SnarePit %s (y=%.1f) should be positioned beneath its TallGrass (y=%.1f)" %
			[pit.name, pit.position.y, covering_grass.position.y])
		assert(covering_grass.z_index > pit.z_index,
			"TallGrass (z=%d) must draw in front of SnarePit %s (z=%d) to conceal it" %
			[covering_grass.z_index, pit.name, pit.z_index])
		print("  - %s at %s hidden under %s at %s" %
			[pit.name, str(pit.position), covering_grass.name, str(covering_grass.position)])
	print("✔ 4 SnarePits present and each hidden under a TallGrass cluster")

	# 5. Verify 5-6 TallGrass instances spread across the floor
	assert(grasses.size() >= 5 and grasses.size() <= 6,
		"Expected 5-6 TallGrass instances, found: %d" % grasses.size())
	for grass: TallGrass in grasses:
		assert(grass.position.y > 400.0, "%s should be on the floor path (y > 400)" % grass.name)
	print("✔ %d TallGrass instances across the floor" % grasses.size())

	# 6. Verify 2 Bell-Stalkers patrolling
	var stalker_a: BellStalker = room.get_node_or_null("PatrolGroupA/BellStalkerA") as BellStalker
	var stalker_b: BellStalker = room.get_node_or_null("PatrolGroupB/BellStalkerB") as BellStalker
	assert(stalker_a != null, "BellStalkerA missing")
	assert(stalker_b != null, "BellStalkerB missing")
	assert(stalker_a.is_in_group("bell_stalker"), "BellStalkerA should be in group 'bell_stalker'")
	assert(stalker_b.is_in_group("bell_stalker"), "BellStalkerB should be in group 'bell_stalker'")
	assert(stalker_a.current_state == BellStalker.State.PATROL, "BellStalkerA should start in PATROL")
	assert(stalker_b.current_state == BellStalker.State.PATROL, "BellStalkerB should start in PATROL")
	assert(stalker_a.patrol_start != null and stalker_a.patrol_end != null, "BellStalkerA patrol markers missing")
	assert(stalker_b.patrol_start != null and stalker_b.patrol_end != null, "BellStalkerB patrol markers missing")
	print("✔ 2 Bell-Stalkers patrolling (group 'bell_stalker', initial state PATROL)")

	# ─────────────────────────────────────────────────────────
	# REQUIRED TEST B: Story Thread #3 calls collect_story_thread()
	# ─────────────────────────────────────────────────────────
	var thread: Area2D = room.get_node_or_null("StoryThread_03") as Area2D
	assert(thread != null, "StoryThread_03 missing")
	assert(thread is StoryThreadCollectible, "StoryThread_03 should use the StoryThreadCollectible script")
	# Behind the climb, elevated on the ledge above the sealed ground route.
	assert(thread.position.x > 1600.0, "StoryThread_03 should be on the far right (x > 1600), got: %.1f" % thread.position.x)
	assert(thread.position.y < 300.0, "StoryThread_03 should be elevated on the ledge (y < 300), got: %.1f" % thread.position.y)
	assert(thread.get_node_or_null("CollisionShape2D") != null, "StoryThread_03 missing CollisionShape2D")
	assert(thread.get_node_or_null("Sprite2D") != null, "StoryThread_03 missing Sprite2D")

	var game_state: Node = get_node_or_null("/root/GameState")
	assert(game_state != null, "GameState autoload not found at /root/GameState")
	var threads_before: int = game_state.story_threads
	# Simulate the player entering the collectible.
	var mock_player_a: CharacterBody2D = CharacterBody2D.new()
	mock_player_a.add_to_group("player")
	add_child(mock_player_a)
	thread._on_body_entered(mock_player_a)
	assert(game_state.story_threads == threads_before + 1,
		"StoryThread_03 should call collect_story_thread() (threads: %d -> %d, expected %d)" %
		[threads_before, game_state.story_threads, threads_before + 1])
	print("✔ StoryThread_03 collection calls GameState.collect_story_thread() (%d -> %d)" %
		[threads_before, game_state.story_threads])

	# ─────────────────────────────────────────────────────────
	# REQUIRED TEST C: Bell Tripwire near the exit alerts BOTH Bell-Stalkers
	# ─────────────────────────────────────────────────────────
	var tripwire: Node2D = room.get_node_or_null("BellTripwire1") as Node2D
	assert(tripwire != null, "BellTripwire1 missing")
	var exit: ExitTrigger = room.get_node_or_null("ExitTrigger") as ExitTrigger
	assert(exit != null, "ExitTrigger missing")
	# "Near the exit": within ~150px of the exit and on the same (right) side.
	var tripwire_to_exit: float = tripwire.position.distance_to(exit.position)
	assert(tripwire_to_exit <= 150.0,
		"BellTripwire1 should be near the exit (<=150px), got %.1f px" % tripwire_to_exit)
	assert(tripwire.position.x > 1600.0, "BellTripwire1 should be on the far right near the exit")

	# Both stalkers must be patrolling before the wire is tripped.
	assert(stalker_a.current_state == BellStalker.State.PATROL, "StalkerA should be PATROL before tripwire")
	assert(stalker_b.current_state == BellStalker.State.PATROL, "StalkerB should be PATROL before tripwire")

	var mock_player_b: CharacterBody2D = CharacterBody2D.new()
	mock_player_b.add_to_group("player")
	add_child(mock_player_b)
	tripwire._on_body_entered(mock_player_b)
	assert(stalker_a.current_state == BellStalker.State.ALERT,
		"BellStalkerA should transition to ALERT when the exit tripwire triggers")
	assert(stalker_b.current_state == BellStalker.State.ALERT,
		"BellStalkerB should transition to ALERT when the exit tripwire triggers")
	print("✔ Bell Tripwire near the exit (%.1f px away) alerts BOTH Bell-Stalkers" % tripwire_to_exit)

	# 7. Verify ExitTrigger targets fringe_room_08.tscn at the right edge
	assert(exit.position.x > 1600.0, "ExitTrigger should be at right edge (x > 1600), got: %.1f" % exit.position.x)
	assert(exit.target_scene_path == "res://scenes/levels/fringe_of_whispers/fringe_room_08.tscn",
		"ExitTrigger target mismatch: %s" % exit.target_scene_path)
	print("✔ ExitTrigger at right edge targeting fringe_room_08.tscn")

	print("--- ALL FRINGE ROOM 07 TESTS PASSED ---")
	get_tree().quit(0)


## Walkable surface of a bridge platform: its centre less half its height.
func _bridge_top(step: StaticBody2D) -> float:
	return step.position.y - BRIDGE_H / 2.0
