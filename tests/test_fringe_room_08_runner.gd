extends Node
## Verification tests for Fringe Room 08 — the Fake Path Puzzle.
##
## The last quiet room before Tolo: 10 platforms cross a deep pit, 6 real
## (solid #4A3A26) and 4 fake (cooler-tinted FakePath), mixed in left to right.
## Web Sense blanks the fakes and confirms the safe route — the exact read the
## player needs one room later to pick the real Tolo (GDD §6).
##
## Covers the four required checks (4 FakePaths present, crumble disables
## collision, Web Sense drives modulate.a to 0.0, real platforms never disable)
## plus the invariants that make the puzzle solvable and fair:
## the real-only route must sit inside the player's jump reach, and
## firefly_pool.gd's 96px no-trap radius must hold around both pools.
##
## NOTE: the real platforms are 80x16 per spec while FakePath ships 96x16 from
## its shared scene, so the fakes are 8px wider per side as well as cooler
## tinted. That extra tell is unintentional — resizing FakePath is left alone
## here because rooms 01-07 instance it at 96x16.

const ROOM_PATH := "res://scenes/levels/fringe_of_whispers/fringe_room_08.tscn"
const NEXT_ROOM := "res://scenes/levels/fringe_of_whispers/fringe_room_09.tscn"

## Real platform look — #4A3A26, solid.
const REAL_COLOR := Color(0.29, 0.227, 0.149)
const PLATFORM_SIZE := Vector2(80.0, 16.0)

## Both ledge surfaces sit on tile row 24; tiles are 32px.
const LEDGE_SURFACE_Y := 768.0
const LEFT_LEDGE_RIGHT := 448.0     # tiles 1..13
const RIGHT_LEDGE_LEFT := 1600.0    # tiles 50..62

## Flat-jump reach: run_speed 300 x 2 x (|jump_velocity| 520 / gravity 980).
const JUMP_REACH := 318.0
const POOL_NO_TRAP_RADIUS := 96.0   # firefly_pool.gd design constraint


func _ready() -> void:
	print("--- Running Fringe Room 08 Verification Tests ---")

	# ── 1. Player first ──────────────────────────────────────
	# FakePath._ready() looks up group "player" to connect web_sense_activated,
	# so the player has to be in the tree before the room is instantiated.
	var player_scene: PackedScene = load("res://scenes/characters/anansi.tscn")
	assert(player_scene != null, "Failed to load anansi.tscn")
	var player: AnansiSpider = player_scene.instantiate() as AnansiSpider
	assert(player != null, "anansi.tscn root is not an AnansiSpider")
	player.name = "Player"
	player.position = Vector2(96.0, LEDGE_SURFACE_Y - 32.0)
	player.add_to_group("player")
	add_child(player)
	print("✔ Player instanced and in group 'player' before the room loads")

	# ── 2. Load and instantiate the room ─────────────────────
	var room_scene: PackedScene = load(ROOM_PATH)
	assert(room_scene != null, "Failed to load fringe_room_08.tscn")
	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_08.tscn")
	assert(room.name == "FringeRoom08", "Root node should be named FringeRoom08, got: %s" % room.name)
	add_child(room)
	await get_tree().process_frame
	print("✔ Root node is Node2D named FringeRoom08")

	# ── 3. TileMap: left ledge, deep centre pit, right ledge ──
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing")
	assert(tile_map.get_cell_source_id(0, Vector2i(6, 26)) != -1, "Left starting ledge missing at (6, 26)")
	assert(tile_map.get_cell_source_id(0, Vector2i(56, 26)) != -1, "Right exit ledge missing at (56, 26)")
	# The centre is a vertical pit: empty from the ledge surface (row 24) down.
	for y: int in range(24, 33):
		assert(tile_map.get_cell_source_id(0, Vector2i(32, y)) == -1,
			"Pit centre should be empty at (32, %d)" % y)
	# Sealed at the bottom rather than bottomless: no fall-death system exists
	# in this project, so a miss costs a wall-crawl back out (anansi_spider.gd
	# wall_crawl_speed / wall_stick_force) instead of an invented instadeath.
	assert(tile_map.get_cell_source_id(0, Vector2i(32, 33)) != -1,
		"Pit must be sealed at the bottom (32, 33) — a fall has to be recoverable")
	for y: int in range(24, 33):
		assert(tile_map.get_cell_source_id(0, Vector2i(13, y)) != -1,
			"Pit left wall missing at (13, %d) — the player wall-crawls out here" % y)
	print("✔ TileMap: left ledge, deep centre pit with wall-crawlable walls, right ledge")

	# ── 4. PlayerSpawn on the left ledge ─────────────────────
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.x < 200.0, "PlayerSpawn should be on the left ledge (x < 200), got %.1f" % spawn.position.x)
	assert(spawn.position.y < LEDGE_SURFACE_Y, "PlayerSpawn should sit above the ledge surface, got y=%.1f" % spawn.position.y)
	print("✔ PlayerSpawn on the left ledge: %s" % str(spawn.position))

	# ── 5. Two FireflyPools bookending the safe zones ─────────
	var pools: Array[FireflyPool] = []
	for child: Node in room.get_children():
		if child is FireflyPool:
			pools.append(child as FireflyPool)
	assert(pools.size() == 2, "Expected exactly 2 FireflyPool instances, found: %d" % pools.size())
	var entrance_pool: FireflyPool = null
	var exit_pool: FireflyPool = null
	for pool: FireflyPool in pools:
		if pool.position.x < 300.0:
			entrance_pool = pool
		else:
			exit_pool = pool
	assert(entrance_pool != null, "No FireflyPool on the starting ledge (x < 300)")
	assert(exit_pool != null, "No FireflyPool on the exit ledge")
	assert(exit_pool.position.x > RIGHT_LEDGE_LEFT, "Exit FireflyPool should be on the exit ledge (x > 1600)")
	print("✔ FireflyPools bookend the room: entrance %s, exit %s" %
		[str(entrance_pool.position), str(exit_pool.position)])

	# ── 6. Split the 10 platforms into reals and fakes ───────
	var fakes: Array[FakePath] = []
	var solids: Array[StaticBody2D] = []
	for child: Node in room.get_children():
		if child is FakePath:
			fakes.append(child as FakePath)
		elif child is StaticBody2D:
			solids.append(child as StaticBody2D)

	# ── REQUIRED TEST A: 4 FakePath instances present ────────
	assert(fakes.size() == 4, "Expected exactly 4 FakePath instances, found: %d" % fakes.size())
	assert(solids.size() == 6, "Expected exactly 6 real platform StaticBody2Ds, found: %d" % solids.size())
	fakes.sort_custom(func(a: FakePath, b: FakePath) -> bool: return a.position.x < b.position.x)
	solids.sort_custom(func(a: StaticBody2D, b: StaticBody2D) -> bool: return a.position.x < b.position.x)

	# Mixed in, not bunched at one end: the fakes form at least two separate
	# runs among the reals, so the player cannot skip the whole pit by
	# memorising "fakes are on the left".
	var all_x: Array[float] = []
	for child: Node in room.get_children():
		if child is FakePath or child is StaticBody2D:
			all_x.append((child as Node2D).position.x)
	all_x.sort()
	var fake_runs: int = 0
	var last_was_fake: bool = false
	for x: float in all_x:
		var is_fake: bool = false
		for fake: FakePath in fakes:
			if is_equal_approx(fake.position.x, x):
				is_fake = true
				break
		if is_fake and not last_was_fake:
			fake_runs += 1
		last_was_fake = is_fake
	assert(fake_runs >= 2, "The 4 fakes must be mixed into the 10 platforms (found %d run(s))" % fake_runs)

	# First and last platform must be real, or the player cannot step onto the
	# run from the left ledge and cannot reach the exit on the right.
	var first_node: Node2D = null
	var last_node: Node2D = null
	for child: Node in room.get_children():
		if child is FakePath or child is StaticBody2D:
			var n: Node2D = child as Node2D
			if first_node == null or n.position.x < first_node.position.x:
				first_node = n
			if last_node == null or n.position.x > last_node.position.x:
				last_node = n
	assert(first_node is StaticBody2D, "Leftmost platform must be real, got %s" % first_node.name)
	assert(last_node is StaticBody2D, "Rightmost platform must be real, got %s" % last_node.name)
	print("✔ 4 FakePath + 6 real platforms, fakes mixed in across %d run(s)" % fake_runs)

	# ── 7. Fakes are crumble-driven; reals are plain solid ───
	for fake: FakePath in fakes:
		assert(fake.get_node_or_null("LandingDetector") != null,
			"%s must keep its LandingDetector to crumble on contact" % fake.name)
		assert(fake.get_node_or_null("PathVisual") != null, "%s missing PathVisual" % fake.name)
		var fake_col: CollisionShape2D = fake.get_node("CollisionShape2D") as CollisionShape2D
		assert(not fake_col.disabled, "%s should start solid" % fake.name)
		# The cooler tint is the intended Art Bible §6 tell, not a solid #4A3A26.
		var fake_vis: ColorRect = fake.get_node("PathVisual") as ColorRect
		assert(not fake_vis.modulate.is_equal_approx(Color(1, 1, 1, 1)),
			"%s should carry the cooler-tint tell" % fake.name)

	# ── REQUIRED TEST D (baseline): real platforms never disable ──
	for solid: StaticBody2D in solids:
		assert(solid.get_node_or_null("LandingDetector") == null,
			"Real platform %s must not carry a crumble trigger" % solid.name)
		var col: CollisionShape2D = solid.get_node_or_null("CollisionShape2D") as CollisionShape2D
		assert(col != null, "Real platform %s missing CollisionShape2D" % solid.name)
		assert(not col.disabled, "Real platform %s should start solid" % solid.name)
		assert(col.shape is RectangleShape2D, "Real platform %s needs a RectangleShape2D" % solid.name)
		assert((col.shape as RectangleShape2D).size.is_equal_approx(PLATFORM_SIZE),
			"Real platform %s should be 80x16, got %s" % [solid.name, str((col.shape as RectangleShape2D).size)])
		var vis: ColorRect = solid.get_node_or_null("PathVisual") as ColorRect
		assert(vis != null, "Real platform %s missing PathVisual" % solid.name)
		assert(vis.color.is_equal_approx(REAL_COLOR),
			"Real platform %s should be #4A3A26, got %s" % [solid.name, str(vis.color)])
		var drawn := Vector2(vis.offset_right - vis.offset_left, vis.offset_bottom - vis.offset_top)
		assert(drawn.is_equal_approx(PLATFORM_SIZE),
			"Real platform %s ColorRect should be 80x16, got %s" % [solid.name, str(drawn)])
	print("✔ Real platforms: StaticBody2D, #4A3A26, 80x16, solid, no crumble trigger")

	# ── 8. The real-only route is actually crossable ─────────
	# Web Sense revealing the fakes is worthless if the 6 reals leave a gap the
	# player's jump cannot clear. Walk the route left ledge -> reals -> exit ledge.
	# Each entry is (left edge, right edge) of a standable surface, left to right.
	var edges: Array[Vector2] = [Vector2(0.0, LEFT_LEDGE_RIGHT)]
	for solid: StaticBody2D in solids:
		edges.append(Vector2(solid.position.x - PLATFORM_SIZE.x / 2.0,
			solid.position.x + PLATFORM_SIZE.x / 2.0))
	edges.append(Vector2(RIGHT_LEDGE_LEFT, RIGHT_LEDGE_LEFT + 1000.0))
	var worst_gap: float = 0.0
	for i: int in range(edges.size() - 1):
		var gap: float = edges[i + 1].x - edges[i].y
		assert(gap <= JUMP_REACH,
			"Gap of %.1fpx between platform %d and %d exceeds the %.1fpx jump reach — the revealed safe route is not crossable" %
			[gap, i, i + 1, JUMP_REACH])
		worst_gap = maxf(worst_gap, gap)
	print("✔ Real-only route crossable: worst gap %.1fpx of %.1fpx jump reach" % [worst_gap, JUMP_REACH])

	# ── 9. FireflyPool no-trap radius holds (firefly_pool.gd) ─
	for pool: FireflyPool in pools:
		for fake: FakePath in fakes:
			var d: float = pool.position.distance_to(fake.position)
			assert(d > POOL_NO_TRAP_RADIUS,
				"FakePath %s is %.1fpx from %s — inside the %.0fpx no-trap radius" %
				[fake.name, d, pool.name, POOL_NO_TRAP_RADIUS])
	print("✔ No FakePath within %.0fpx of a FireflyPool (gold light stays trustworthy)" % POOL_NO_TRAP_RADIUS)

	# ── 10. Calm room — no enemies (deliberate contrast) ─────
	var stack: Array[Node] = [room]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		assert(not n.is_in_group("enemies"),
			"Room 08 must have no enemies (calm before the boss), found %s" % n.name)
		for c: Node in n.get_children():
			stack.append(c)
	print("✔ No enemies anywhere in the room")

	# ── 11. ExitTrigger on the right ledge -> room 09 ────────
	var exit: ExitTrigger = room.get_node_or_null("ExitTrigger") as ExitTrigger
	assert(exit != null, "ExitTrigger missing")
	assert(exit.position.x > RIGHT_LEDGE_LEFT, "ExitTrigger should be on the exit ledge (x > 1600), got %.1f" % exit.position.x)
	assert(exit.position.y < LEDGE_SURFACE_Y, "ExitTrigger should sit above the ledge surface")
	assert(exit.target_scene_path == NEXT_ROOM, "ExitTrigger target mismatch: %s" % exit.target_scene_path)
	print("✔ ExitTrigger on the exit ledge targeting fringe_room_09.tscn")

	# ═════════════════════════════════════════════════════════
	# REQUIRED TEST B: FakePath collision disables after crumble_timer
	# ═════════════════════════════════════════════════════════
	var victim: FakePath = fakes[0]
	victim.crumble_timer = 0.15
	victim.respawn_delay = 30.0   # keep respawn out of the test window
	var crumbled: Array[bool] = [false]
	victim.path_crumbled.connect(func() -> void: crumbled[0] = true)

	# Physics overlap is not reliable in a headless-ish test, so drive the
	# landing handler directly (same approach as test_fake_path_runner.gd).
	victim._on_landing_detected(player)
	assert(victim._crumbling, "%s should enter the crumbling state on player landing" % victim.name)

	await get_tree().create_timer(victim.crumble_timer + 0.2).timeout
	var victim_col: CollisionShape2D = victim.get_node("CollisionShape2D") as CollisionShape2D
	assert(victim_col.disabled, "%s collision should be disabled after crumble_timer (%.2fs)" % [victim.name, victim.crumble_timer])
	assert(crumbled[0], "%s should emit path_crumbled" % victim.name)
	print("✔ %s collision disabled after crumble_timer and path_crumbled emitted" % victim.name)

	# The non-victim fakes must be unaffected by one fake crumbling.
	for fake: FakePath in fakes:
		if fake == victim:
			continue
		assert(not (fake.get_node("CollisionShape2D") as CollisionShape2D).disabled,
			"%s should stay solid when another fake crumbles" % fake.name)

	# ═════════════════════════════════════════════════════════
	# REQUIRED TEST C: Web Sense sets FakePath modulate.a to 0.0
	# ═════════════════════════════════════════════════════════
	# Emitted on the real player so this also proves the room's fakes wired
	# themselves up in _ready() rather than the handler working in isolation.
	for fake: FakePath in fakes:
		assert(player.web_sense_activated.is_connected(fake._on_web_sense_activated),
			"%s did not connect to the player's web_sense_activated in _ready()" % fake.name)

	player.web_sense_activated.emit(30.0)
	for fake: FakePath in fakes:
		var vis: ColorRect = fake.get_node("PathVisual") as ColorRect
		assert(is_equal_approx(vis.modulate.a, 0.0),
			"Web Sense should blank %s to alpha 0.0, got %.2f" % [fake.name, vis.modulate.a])
	print("✔ Web Sense set all 4 FakePaths to modulate.a = 0.0 (safe route revealed)")

	# ═════════════════════════════════════════════════════════
	# REQUIRED TEST D: real platforms never disable collision
	# ═════════════════════════════════════════════════════════
	# Re-checked after a crumble and a Web Sense pulse: neither may have
	# touched the real route.
	for solid: StaticBody2D in solids:
		var col: CollisionShape2D = solid.get_node("CollisionShape2D") as CollisionShape2D
		assert(not col.disabled,
			"Real platform %s must never disable collision (crumble + Web Sense both fired)" % solid.name)
		var vis: ColorRect = solid.get_node("PathVisual") as ColorRect
		assert(is_equal_approx(vis.modulate.a, 1.0),
			"Real platform %s must stay fully opaque through Web Sense, got alpha %.2f" % [solid.name, vis.modulate.a])
	print("✔ All 6 real platforms still solid and opaque after crumble + Web Sense")

	print("--- ALL FRINGE ROOM 08 TESTS PASSED ---")
	get_tree().quit(0)
