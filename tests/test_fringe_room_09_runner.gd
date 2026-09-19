extends Node
## Verification tests for Fringe Room 09 — Tolo's Arena (the boss room).
##
## The clearing Tolo is fought in (GDD §8): an oval cave with hanging bells
## around its perimeter, a gate that seals the entrance behind the player, and
## no traps at all. The arena has to be trustworthy so the fight stays about
## reading Tolo rather than about footing — which is why the entrance light
## going out matters: the one cue that meant "safe" is what tells the player
## the room just changed.
##
## Covers the four required checks (BossGate enables on entry, FireflyPool dims
## on boss spawn, ExitTrigger appears after tolo_defeated, 6+ HangingBells) plus
## the invariants that make it a fair arena: the rock shell around the clearing
## must actually be sealed, the entrance must be walkable, the clearing must be
## oval rather than a corridor, and no trap may share the room.
##
## NOTE: tolo.tscn now exists (P2-22), so the player's entry really does spawn
## the boss, and the trigger's spawn wiring is exercised end to end rather than
## stubbed. The tolo_defeated branch is still driven directly, as Room 08 drives
## FakePath's landing handler — this suite owns the arena, and Tolo's own death
## path belongs to test_tolo_runner.gd.

const ROOM_PATH := "res://scenes/levels/fringe_of_whispers/fringe_room_09.tscn"
const END_SCENE := "res://scenes/levels/placeholder_end.tscn"
const PREVIOUS_ROOM := "res://scenes/levels/fringe_of_whispers/fringe_room_08.tscn"
const TOLO_SCENE := "res://scenes/characters/enemies/tolo.tscn"

const TILE := 32
const ROOM_W := 64
const ROOM_H := 34
const FLOOR_ROW := 33
const FLOOR_Y := 1056.0            # FLOOR_ROW * TILE

## The ellipse the clearing was carved from, anchored on the floor line so the
## rock above it is a shell rather than a solid block.
const ARENA_CX := 32               # centre column -> world x 1024
const ARENA_RX := 32
const ARENA_RY := 19

## #8C6A3F bell bronze (Art Bible §6), shared by the bells and the gate slab.
const BELL_COLOR := Color(0.549, 0.416, 0.247)
const BELL_SIZE := Vector2(20.0, 40.0)
const MIN_BELLS := 6
const MAX_BELLS := 8

## Seconds the trigger takes to fade the entrance light (task spec).
const LIGHT_DIM_SECONDS := 1.0
## firefly_pool.gd's clearance rule, applied here to keep the light legible.
const POOL_CLEAR_RADIUS := 96.0

## Columns 0 and ROOM_W-1 are the boundary walls, not clearing.
const ARENA_FIRST_COL := 1
const ARENA_LAST_COL := ROOM_W - 2


func _ready() -> void:
	print("--- Running Fringe Room 09 Verification Tests ---")

	# ── 1. Player first, so every script's _ready() sees a real player ──
	var player_scene: PackedScene = load("res://scenes/characters/anansi.tscn")
	assert(player_scene != null, "Failed to load anansi.tscn")
	var player: AnansiSpider = player_scene.instantiate() as AnansiSpider
	assert(player != null, "anansi.tscn root is not an AnansiSpider")
	player.name = "Player"
	player.position = Vector2(96.0, FLOOR_Y - 32.0)
	player.add_to_group("player")
	add_child(player)
	await get_tree().process_frame

	# ── 2. Load and instantiate the room ─────────────────────
	var room_scene: PackedScene = load(ROOM_PATH)
	assert(room_scene != null, "Failed to load fringe_room_09.tscn")
	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_09.tscn")
	assert(room.name == "FringeRoom09", "Root node should be named FringeRoom09, got: %s" % room.name)
	add_child(room)
	await get_tree().process_frame
	print("✔ Root node is Node2D named FringeRoom09")

	# ── 3. TileMap: oval clearing under a sealed rock shell ──
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing")

	for x: int in range(ROOM_W):
		assert(tile_map.get_cell_source_id(0, Vector2i(x, FLOOR_ROW)) != -1,
			"Clearing floor missing at column %d" % x)
	assert(tile_map.get_cell_source_id(0, Vector2i(ARENA_CX, 0)) != -1,
		"Room needs a ceiling cap above the clearing")

	# The shell is what stands between the clearing and the rock above it: the
	# topmost solid row of a column, and the bottom of the run that starts
	# there. A column whose run stops short of its neighbour's ceiling leaves a
	# row that is clearing on one side and open rock on the other — a hole the
	# player could walk straight through.
	var tops: Array[int] = []
	var bottoms: Array[int] = []
	for x: int in range(ROOM_W):
		var profile: Vector2i = _shell_profile(tile_map, x)
		assert(profile.x != -1, "Column %d has no ceiling row at all" % x)
		tops.append(profile.x)
		bottoms.append(profile.y)

	for x: int in range(ROOM_W - 1):
		assert(bottoms[x] >= tops[x + 1] - 1,
			"Rock shell leaks between columns %d and %d: clearing reaches row %d, but column %d opens at row %d" %
			[x, x + 1, bottoms[x], x + 1, tops[x + 1]])
		assert(bottoms[x + 1] >= tops[x] - 1,
			"Rock shell leaks between columns %d and %d: column %d opens at row %d, but the clearing at %d reaches row %d" %
			[x, x + 1, x, tops[x], x + 1, bottoms[x + 1]])

	# Walkable everywhere inside the shell, and roomy enough at the entrance to
	# step through (the player is 44px tall).
	for x: int in range(ARENA_FIRST_COL, ARENA_LAST_COL + 1):
		var height: int = (FLOOR_ROW - 1) - bottoms[x]
		assert(height >= 4,
			"Clearing is only %d tile(s) tall at column %d — too low to walk through" % [height, x])

	# Oval, not a corridor: the ceiling rises towards the middle and never steps
	# back down on the way there.
	for x: int in range(ARENA_CX + 1, ARENA_LAST_COL + 1):
		assert(tops[x] >= tops[x - 1],
			"Ceiling drops from column %d to %d — the clearing is not oval" % [x - 1, x])
	for x: int in range(ARENA_FIRST_COL, ARENA_CX):
		assert(tops[x] >= tops[x + 1],
			"Ceiling drops from column %d to %d — the clearing is not oval" % [x + 1, x])
	assert(tops[ARENA_FIRST_COL] >= tops[ARENA_CX] + 8,
		"Clearing should open up substantially towards the middle (edge row %d vs centre row %d)" %
		[tops[ARENA_FIRST_COL], tops[ARENA_CX]])
	assert((FLOOR_ROW - 1) - bottoms[ARENA_CX] >= 12,
		"Centre of the clearing needs headroom for a boss fight, got %d tiles" %
		[(FLOOR_ROW - 1) - bottoms[ARENA_CX]])
	print("✔ TileMap: sealed rock shell, oval clearing %d tiles tall at the centre, walkable entrance" %
		[(FLOOR_ROW - 1) - bottoms[ARENA_CX]])

	# ── 4. Spawns ────────────────────────────────────────────
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing")
	assert(spawn.position.y < FLOOR_Y, "PlayerSpawn should sit above the clearing floor, got y=%.1f" % spawn.position.y)
	assert(spawn.position.x < 300.0, "PlayerSpawn should be just inside the left entrance, got x=%.1f" % spawn.position.x)

	var boss_spawn: Marker2D = room.get_node_or_null("BossSpawn") as Marker2D
	assert(boss_spawn != null, "BossSpawn Marker2D missing")
	assert(absf(boss_spawn.position.x - ARENA_CX * TILE) <= TILE,
		"BossSpawn should sit at the arena's centre column (%d), got %.1f" % [ARENA_CX * TILE, boss_spawn.position.x])
	assert(boss_spawn.position.y < FLOOR_Y, "BossSpawn should sit above the clearing floor")

	var gate: BossGate = room.get_node_or_null("BossGate") as BossGate
	assert(gate != null, "BossGate StaticBody2D missing")
	assert(spawn.position.x > gate.position.x,
		"PlayerSpawn must be inside the gate (%s), or the gate would seal the player out" % str(gate.position))
	print("✔ PlayerSpawn just inside the left entrance, BossSpawn at the arena centre")

	# ── 5. HangingBells around the perimeter ─────────────────
	# BossGate is a StaticBody2D too, so the bells are identified by name.
	var bells: Array[StaticBody2D] = []
	for child: Node in room.get_children():
		if child is StaticBody2D and child.name.begins_with("HangingBell"):
			bells.append(child as StaticBody2D)

	# ── REQUIRED TEST A: 6+ HangingBell nodes present ────────
	assert(bells.size() >= MIN_BELLS,
		"Expected at least %d HangingBell nodes, found %d" % [MIN_BELLS, bells.size()])
	assert(bells.size() <= MAX_BELLS,
		"Expected at most %d HangingBell nodes, found %d" % [MAX_BELLS, bells.size()])

	var left_bells: int = 0
	var right_bells: int = 0
	for bell: StaticBody2D in bells:
		var shape: CollisionShape2D = bell.get_node_or_null("CollisionShape2D") as CollisionShape2D
		assert(shape != null, "%s missing its CollisionShape2D" % bell.name)
		assert(shape.shape is RectangleShape2D, "%s needs a RectangleShape2D" % bell.name)
		assert((shape.shape as RectangleShape2D).size.is_equal_approx(BELL_SIZE),
			"%s should be 20x40, got %s" % [bell.name, str((shape.shape as RectangleShape2D).size)])

		var visual: ColorRect = bell.get_node_or_null("BellVisual") as ColorRect
		assert(visual != null, "%s missing its BellVisual" % bell.name)
		assert(visual.color.is_equal_approx(BELL_COLOR),
			"%s should be #8C6A3F, got %s" % [bell.name, str(visual.color)])
		var drawn := Vector2(visual.offset_right - visual.offset_left, visual.offset_bottom - visual.offset_top)
		assert(drawn.is_equal_approx(BELL_SIZE), "%s BellVisual should be 20x40, got %s" % [bell.name, str(drawn)])

		# Hung against the cave wall, not standing in the middle of the fight.
		assert(bell.position.y < FLOOR_Y, "%s should hang above the floor" % bell.name)
		var offset := Vector2(bell.position.x - ARENA_CX * TILE, bell.position.y - FLOOR_Y)
		var ring: float = sqrt(pow(offset.x / (ARENA_RX * TILE), 2.0) + pow(offset.y / (ARENA_RY * TILE), 2.0))
		assert(ring >= 0.7 and ring <= 1.0,
			"%s sits at %.2f of the clearing's radius — the perimeter is the outer ring" % [bell.name, ring])

		# Not embedded in the shell.
		var cell := Vector2i(int(floor(bell.position.x / TILE)), int(floor(bell.position.y / TILE)))
		assert(tile_map.get_cell_source_id(0, cell) == -1,
			"%s is embedded in rock at %s" % [bell.name, str(cell)])

		if bell.position.x < ARENA_CX * TILE:
			left_bells += 1
		else:
			right_bells += 1

	assert(left_bells >= 2 and right_bells >= 2,
		"Bells must ring the whole clearing, found %d left / %d right" % [left_bells, right_bells])
	print("✔ %d HangingBells (#8C6A3F, 20x40) ringing the perimeter: %d left / %d right" %
		[bells.size(), left_bells, right_bells])

	# ── 6. Clean arena — no traps ────────────────────────────
	# GDD §8: the clearing is a straight fight. Nothing that punishes footing
	# belongs in it, and nothing that looks like a trap may sit near the light.
	var stack: Array[Node] = [room]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		assert(not (n is FakePath), "Room 09 must have no traps, found FakePath %s" % n.name)
		var lowered: String = n.name.to_lower()
		assert(not lowered.contains("snare") and not lowered.contains("tripwire"),
			"Room 09 must have no traps, found %s" % n.name)
		assert(not n.is_in_group("enemies"), "Room 09 must be an empty arena on load, found %s" % n.name)
		for c: Node in n.get_children():
			stack.append(c)
	print("✔ No traps and no enemies in the arena")

	# ── 7. One FireflyPool at the entrance ───────────────────
	var pools: Array[FireflyPool] = []
	for child: Node in room.get_children():
		if child is FireflyPool:
			pools.append(child as FireflyPool)
	assert(pools.size() == 1, "Room 09 has exactly one FireflyPool (the entrance light), found %d" % pools.size())
	var pool: FireflyPool = pools[0]
	assert(pool.position.x < 400.0, "The FireflyPool should sit at the entrance, got x=%.1f" % pool.position.x)
	assert(pool.position.y < FLOOR_Y, "The FireflyPool should sit above the clearing floor")
	for bell: StaticBody2D in bells:
		var gap: float = pool.position.distance_to(bell.position)
		assert(gap > POOL_CLEAR_RADIUS,
			"%s is %.1fpx from the entrance light — inside the %.0fpx clear air the light needs" %
			[bell.name, gap, POOL_CLEAR_RADIUS])
	var light: PointLight2D = pool.get_node_or_null("PointLight2D") as PointLight2D
	assert(light != null, "FireflyPool missing its PointLight2D")
	assert(light.energy > 0.0, "The entrance light should start lit, got %.2f" % light.energy)
	print("✔ One FireflyPool at the entrance, lit, with clear air around it")

	# ── 8. BossGate starts disabled, ExitTrigger starts hidden ──
	var gate_shape: CollisionShape2D = gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(gate_shape != null, "BossGate missing its CollisionShape2D")
	assert(gate_shape.shape is RectangleShape2D, "BossGate needs a RectangleShape2D")
	var gate_visual: ColorRect = gate.get_node_or_null("GateVisual") as ColorRect
	assert(gate_visual != null, "BossGate missing its GateVisual")

	assert(gate.is_closed == false, "BossGate should start open")
	assert(gate_shape.disabled, "BossGate collision should start disabled so the player can walk in")
	assert(not gate_visual.visible, "An open gate should not be drawn")

	var trigger: BossEntranceTrigger = room.get_node_or_null("EntranceTrigger") as BossEntranceTrigger
	assert(trigger != null, "EntranceTrigger Area2D missing")
	# The trigger's exported paths are checked by resolving them: a typo in the
	# scene file would otherwise only show up at runtime, mid-fight.
	# Resolved against the trigger, not the room: these paths are authored
	# relative to the node that owns them (../FireflyPool means "my parent's
	# FireflyPool"), so resolving them from the room root finds the room's
	# *parent* instead and reports every one of them as missing.
	var wired: Array[NodePath] = [
		trigger.firefly_pool_path,
		trigger.boss_gate_path,
		trigger.boss_spawn_path,
		trigger.exit_trigger_path,
		trigger.reverse_exit_trigger_path,
	]
	for path: NodePath in wired:
		assert(path != NodePath(), "EntranceTrigger has an unset path export")
		assert(trigger.get_node_or_null(path) != null,
			"EntranceTrigger points at %s, which is not in the room" % str(path))

	var exit_trigger: ExitTrigger = room.get_node_or_null("ExitTrigger") as ExitTrigger
	assert(exit_trigger != null, "ExitTrigger missing")
	assert(exit_trigger.target_scene_path == END_SCENE,
		"ExitTrigger target mismatch: %s" % exit_trigger.target_scene_path)
	assert(not exit_trigger.is_active, "The way out must stay dark until Tolo falls")
	assert(not exit_trigger.visible, "A hidden exit should not be drawn")
	assert(not exit_trigger.monitoring, "A hidden exit should not react to the player")

	# The way back to room 08 waits on the same event, and for a reason: the
	# closed gate does not keep the player out of it — stopped flat against the
	# gate's face their capsule still reaches into the trigger — so a trigger
	# live from the start would be a way out of the sealed arena mid-fight.
	var reverse_exit: ExitTrigger = room.get_node_or_null("ReverseExitTrigger") as ExitTrigger
	assert(reverse_exit != null, "ReverseExitTrigger missing")
	assert(reverse_exit.target_scene_path == PREVIOUS_ROOM,
		"ReverseExitTrigger target mismatch: %s" % reverse_exit.target_scene_path)
	assert(reverse_exit.spawn_marker_name == "PlayerSpawnRight",
		"ReverseExitTrigger should land the player at the right edge, got '%s'" % reverse_exit.spawn_marker_name)
	assert(not reverse_exit.is_active, "The way back must stay shut until Tolo falls")
	assert(not reverse_exit.monitoring, "A shut exit should not react to the player")

	# And it must not be sitting on the default spawn, or the player would be
	# thrown back towards the entrance the instant they walked in.
	var reverse_shape: CollisionShape2D = reverse_exit.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(reverse_shape != null and reverse_shape.shape is RectangleShape2D,
		"ReverseExitTrigger needs a RectangleShape2D collider")
	var reverse_size: Vector2 = (reverse_shape.shape as RectangleShape2D).size
	var reverse_rect := Rect2(reverse_exit.position + reverse_shape.position - reverse_size / 2.0, reverse_size)
	assert(not reverse_rect.has_point(spawn.position),
		"PlayerSpawn %s sits inside the reverse exit %s — arriving in the arena would eject the player straight back out"
			% [str(spawn.position), str(reverse_rect)])
	print("✔ BossGate open and dark, both exits hidden, EntranceTrigger wired to the room")

	# ── 9. Only the player arms the fight ────────────────────
	trigger._on_body_entered(gate)
	assert(gate.is_closed == false, "A body that is not the player must not seal the arena")
	assert(trigger.has_triggered == false, "A body that is not the player must not arm the fight")

	# ═════════════════════════════════════════════════════════
	# REQUIRED TEST B: BossGate enables on player entry
	# ═════════════════════════════════════════════════════════
	# Physics overlap is unreliable in a headless-ish test, so drive the entry
	# handler directly (same approach as test_fringe_room_08_runner.gd).
	trigger._on_body_entered(player)
	assert(trigger.has_triggered == true, "Player entry should arm the fight")
	assert(gate.is_closed == true, "BossGate should close when the player enters the arena")
	assert(gate_visual.visible, "A closed gate should be drawn")

	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(not gate_shape.disabled, "BossGate collision must be enabled once the gate is closed")
	print("✔ BossGate sealed the left entrance on player entry")

	# ═════════════════════════════════════════════════════════
	# REQUIRED TEST C: FireflyPool dims on boss spawn
	# ═════════════════════════════════════════════════════════
	await get_tree().create_timer(LIGHT_DIM_SECONDS + 0.2).timeout
	# Dimming the light is the point, not a side effect: the pool pulses on a
	# looping tween, and a pulse left running would keep writing energy and
	# hold the light up. Reaching 0.0 proves the pulse was stopped, not merely
	# tweened over.
	assert(light.energy < 0.05,
		"The entrance light should be out %.1fs after the boss spawns, got %.3f" %
		[LIGHT_DIM_SECONDS, light.energy])
	var dots: int = 0
	for child: Node in pool.get_children():
		if child is ColorRect:
			dots += 1
			assert((child as ColorRect).modulate.a < 0.05,
				"Firefly %s should fade with the light, got alpha %.3f" % [child.name, (child as ColorRect).modulate.a])
	assert(dots > 0, "The pool should have firefly dots to fade")
	print("✔ FireflyPool dimmed to %.3f on boss spawn (%d fireflies faded with it)" % [light.energy, dots])

	# REQUIRED TEST C2: the boss really spawns, inside the sealed arena.
	assert(ResourceLoader.exists(TOLO_SCENE), "%s is missing — the arena has no guardian" % TOLO_SCENE)
	assert(trigger.boss != null, "The trigger should have spawned Tolo on player entry")
	assert(trigger.boss is Tolo, "The spawned boss should be a Tolo, got %s" % str(trigger.boss))
	var boss: Tolo = trigger.boss as Tolo
	assert(is_instance_valid(boss), "The spawned Tolo should still be alive")
	assert(boss.global_position.x > gate.position.x,
		"Tolo should spawn inside the sealed arena (x=%.1f), not at the entrance" % boss.global_position.x)
	assert(boss.health == boss.max_health, "Tolo should spawn at full health, got %d" % boss.health)
	print("✔ Tolo spawned at %s inside the sealed arena on %d health" % [str(boss.global_position), boss.health])

	# ═════════════════════════════════════════════════════════
	# REQUIRED TEST D: ExitTrigger appears after tolo_defeated
	# ═════════════════════════════════════════════════════════
	trigger._on_tolo_defeated()
	assert(exit_trigger.is_active, "tolo_defeated should arm the exit")
	assert(exit_trigger.visible, "The way out should appear once Tolo falls")
	assert(exit_trigger.monitoring, "The armed exit should react to the player")
	assert(gate.is_closed == false, "tolo_defeated should reopen the gate")
	assert(not gate_visual.visible, "An open gate should not be drawn")
	assert(reverse_exit.is_active, "tolo_defeated should open the way back to room 08 as well")
	assert(reverse_exit.monitoring, "The opened way back should react to the player")

	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(gate_shape.disabled, "An open gate must stop blocking the entrance")
	print("✔ tolo_defeated reopened the gate and revealed both exits")

	# ── 10. The way out actually leads somewhere ─────────────
	var end_scene: PackedScene = load(END_SCENE)
	assert(end_scene != null, "Failed to load %s" % END_SCENE)
	var end_root: Node2D = end_scene.instantiate() as Node2D
	assert(end_root != null, "placeholder_end root should be a Node2D")
	var message: Label = null
	for child: Node in end_root.get_children():
		if child is Label:
			message = child as Label
			break
	assert(message != null, "placeholder_end needs a Label")
	assert(message.text == "Vertical Slice Complete.",
		"placeholder_end label text mismatch: '%s'" % message.text)
	end_root.free()
	print("✔ ExitTrigger targets placeholder_end.tscn (\"Vertical Slice Complete.\")")

	print("--- ALL FRINGE ROOM 09 TESTS PASSED ---")
	get_tree().quit(0)


## Topmost solid row in a column and the bottom of the contiguous run that
## starts there — the two numbers that say whether the rock shell closes.
## Returns (-1, -1) for a column with no rock above the floor.
func _shell_profile(tile_map: TileMap, x: int) -> Vector2i:
	var top: int = -1
	for y: int in range(1, FLOOR_ROW):
		if tile_map.get_cell_source_id(0, Vector2i(x, y)) != -1:
			top = y
			break
	if top == -1:
		return Vector2i(-1, -1)

	var bottom: int = top
	while bottom + 1 < FLOOR_ROW and tile_map.get_cell_source_id(0, Vector2i(x, bottom + 1)) != -1:
		bottom += 1
	return Vector2i(top, bottom)
