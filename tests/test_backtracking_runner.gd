extends Node
## Verification tests for reverse (backtracking) exits across the Fringe of
## Whispers — rooms 01..09.
##
## Every room already has its own runner covering the forward path. This suite
## covers the return trip: that each room carries the arrival marker the previous
## room's reverse exit sends the player to, that the marker sits on real ground
## and clear of the forward exit, that the reverse trigger is wired to the right
## room, and that the re-entry guard really does hold a trigger inert when a
## player is already standing inside it at load.
##
## Room 09 is the exception. It is a boss arena whose left edge is occupied by
## BossGate, which seals on entry — and the gate alone does not keep the player
## out of a trigger sitting behind it, because a player stopped against the gate's
## face still overlaps it. So room 09's reverse exit waits on Tolo alongside the
## forward one, and this suite checks that it opens when he falls rather than
## letting the player walk out of a sealed fight.

const FIRST_ROOM: int = 1
const LAST_ROOM: int = 9

## The one room whose reverse exit is gated on the boss rather than always live.
const BOSS_ARENA_ROOM: int = 9

const ROOM_PATH_FORMAT: String = "res://scenes/levels/fringe_of_whispers/fringe_room_%02d.tscn"
const PLAYER_SCENE_PATH: String = "res://scenes/characters/anansi.tscn"
const SPAWN_MARKER_NAME: String = "PlayerSpawn"
const ARRIVAL_MARKER_NAME: String = "PlayerSpawnRight"
const REVERSE_TRIGGER_NAME: String = "ReverseExitTrigger"
const FORWARD_TRIGGER_NAME: String = "ExitTrigger"

## The player is dropped at the marker rather than welded to the floor, so a
## short fall is expected. Past this, the marker is floating somewhere
## unreachable and the room needs a second look.
const MAX_DROP_TO_GROUND: float = 160.0

## Rows to scan below a marker before concluding there is no floor under it.
const MAX_GROUND_SCAN_ROWS: int = 20

## Frames to give a trigger's deferred arming check before concluding anything.
## Arming is a call_deferred that then awaits a physics frame, so whether it lands
## before or after the test's own await depends on where the message queue is
## flushed relative to the physics step. A fixed frame count is therefore a race;
## wait on the state instead, with this as the ceiling.
const ARM_SETTLE_FRAMES: int = 10

## Elbow room the player needs from any enemy at the moment they materialise at
## the arrival marker. Room 05 shipped a sentry parked 14px from the arrival x
## with a patrol bound 6px *past* it — shapes that never overlapped, so a bare
## non-overlap assertion would have passed it. This demands a real gap.
const MIN_ENEMY_CLEARANCE: float = 64.0

## Facing a reverse exit forces on arrival: -1.0 = left, the way the player walked.
const EXPECTED_ARRIVAL_FACING: float = -1.0


func _ready() -> void:
	print("--- Running Backtracking (Reverse Exit) Verification Tests ---")

	var player_half: Vector2 = _player_half_extents()
	print("✔ Player collision half-extents read from the player scene: %s" % str(player_half))

	for room_number: int in range(FIRST_ROOM, LAST_ROOM + 1):
		_verify_room(room_number, player_half)

	await _test_reentry_guard()

	print("--- ALL BACKTRACKING TESTS PASSED ---")
	get_tree().quit(0)


## Checks one room's half of the contract: an arrival marker that is genuinely
## standable, plus (rooms 02+) a reverse trigger pointing home.
func _verify_room(room_number: int, player_half: Vector2) -> void:
	var path: String = ROOM_PATH_FORMAT % room_number
	var packed: PackedScene = load(path) as PackedScene
	assert(packed != null, "Failed to load %s" % path)

	var room: Node2D = packed.instantiate() as Node2D
	assert(room != null, "Failed to instantiate %s" % path)
	add_child(room)

	var forward: ExitTrigger = room.get_node_or_null(FORWARD_TRIGGER_NAME) as ExitTrigger
	assert(forward != null, "Room %02d has no forward ExitTrigger" % room_number)

	var arrival: Marker2D = room.get_node_or_null(ARRIVAL_MARKER_NAME) as Marker2D
	assert(arrival != null, "Room %02d is missing %s — a reverse exit here would have nowhere to land"
		% [room_number, ARRIVAL_MARKER_NAME])

	# The arrival spot must sit outside the forward exit. Landing inside it is the
	# bounce: the player arrives already touching the thing that sends them on.
	var forward_rect: Rect2 = _trigger_rect(forward)
	var arrival_rect: Rect2 = Rect2(arrival.position - player_half, player_half * 2.0)
	assert(not forward_rect.intersects(arrival_rect),
		"Room %02d: %s at %s overlaps the forward ExitTrigger rect %s"
			% [room_number, ARRIVAL_MARKER_NAME, str(arrival.position), str(forward_rect)])

	# ...and there has to be actual floor beneath it, or the player falls out of
	# the world the moment they walk back in.
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "Room %02d has no TileMap" % room_number)
	var ground_y: float = _ground_below(tile_map, arrival.position)
	assert(ground_y >= 0.0,
		"Room %02d: no solid tile under %s at %s — the player would fall through"
			% [room_number, ARRIVAL_MARKER_NAME, str(arrival.position)])

	var drop: float = ground_y - arrival.position.y
	assert(drop <= MAX_DROP_TO_GROUND,
		"Room %02d: %s at y=%.0f is %.0fpx above the floor at y=%.0f"
			% [room_number, ARRIVAL_MARKER_NAME, arrival.position.y, drop, ground_y])

	_verify_arrival_clear_of_enemies(room, room_number, arrival, player_half)
	_verify_reverse_trigger(room, room_number, arrival, player_half)
	room.queue_free()


## Rooms 02..09 carry a trigger home; room 01 has nowhere to go back to.
func _verify_reverse_trigger(room: Node2D, room_number: int, arrival: Marker2D, player_half: Vector2) -> void:
	var reverse: ExitTrigger = room.get_node_or_null(REVERSE_TRIGGER_NAME) as ExitTrigger
	var forward_rect: Rect2 = _trigger_rect(room.get_node_or_null(FORWARD_TRIGGER_NAME) as ExitTrigger)

	if room_number == FIRST_ROOM:
		assert(reverse == null,
			"Room %02d is the first room and should not carry a %s" % [room_number, REVERSE_TRIGGER_NAME])
		print("✔ Room %02d: %s standable at %s, no reverse exit (nowhere to return to)"
			% [room_number, ARRIVAL_MARKER_NAME, str(arrival.position)])
		return

	assert(reverse != null, "Room %02d is missing %s" % [room_number, REVERSE_TRIGGER_NAME])

	var expected_previous: String = ROOM_PATH_FORMAT % (room_number - 1)
	assert(reverse.target_scene_path == expected_previous,
		"Room %02d reverse exit targets '%s', expected '%s'"
			% [room_number, reverse.target_scene_path, expected_previous])

	# The destination is the previous room's right edge, facing the way the player
	# walked — not the default left-edge spawn.
	assert(reverse.spawn_marker_name == ARRIVAL_MARKER_NAME,
		"Room %02d reverse exit spawn_marker_name is '%s', expected '%s'"
			% [room_number, reverse.spawn_marker_name, ARRIVAL_MARKER_NAME])
	assert(is_equal_approx(reverse.spawn_facing, EXPECTED_ARRIVAL_FACING),
		"Room %02d reverse exit spawn_facing is %f, expected %f"
			% [room_number, reverse.spawn_facing, EXPECTED_ARRIVAL_FACING])
	# Everywhere but the arena the way back is live from the start: only the
	# forward exit waits on a narrative choice. The arena's waits on the boss.
	if room_number == BOSS_ARENA_ROOM:
		assert(not reverse.is_active,
			"Room %02d reverse exit must wait on the boss — live from the start it is a way "
				% room_number + "out of the sealed arena")
	else:
		assert(reverse.is_active,
			"Room %02d reverse exit must start active — only the forward exit waits on a choice" % room_number)

	# The room being travelled back to must actually have the marker being asked
	# for. Without this the player silently falls back to the left edge and the
	# whole trip quietly does nothing.
	var previous: PackedScene = load(expected_previous) as PackedScene
	assert(previous != null, "Room %02d reverse exit targets a scene that will not load: %s"
		% [room_number, expected_previous])
	var previous_room: Node2D = previous.instantiate() as Node2D
	assert(previous_room.get_node_or_null(ARRIVAL_MARKER_NAME) != null,
		"Room %02d sends the player to '%s', which has no %s to land on"
			% [room_number, expected_previous, ARRIVAL_MARKER_NAME])
	previous_room.free()

	var reverse_rect: Rect2 = _trigger_rect(reverse)
	assert(not reverse_rect.intersects(forward_rect),
		"Room %02d: %s %s overlaps the forward ExitTrigger %s"
			% [room_number, REVERSE_TRIGGER_NAME, str(reverse_rect), str(forward_rect)])

	# A player walking forward into this room spawns at PlayerSpawn; they must not
	# arrive already standing inside the reverse exit, or the return is a trap.
	var spawn: Marker2D = room.get_node_or_null(SPAWN_MARKER_NAME) as Marker2D
	assert(spawn != null, "Room %02d has no %s" % [room_number, SPAWN_MARKER_NAME])
	var spawn_rect: Rect2 = Rect2(spawn.position - player_half, player_half * 2.0)
	assert(not reverse_rect.intersects(spawn_rect),
		"Room %02d: a player spawning at %s %s lands inside %s %s"
			% [room_number, SPAWN_MARKER_NAME, str(spawn.position), REVERSE_TRIGGER_NAME, str(reverse_rect)])

	if room_number == BOSS_ARENA_ROOM:
		_verify_boss_arena_reverse_exit(room, room_number, reverse, player_half)

	print("✔ Room %02d: %s -> %s at %s, arrives %s facing left"
		% [room_number, REVERSE_TRIGGER_NAME, expected_previous.get_file(), str(arrival.position), ARRIVAL_MARKER_NAME])


## Room 09's reverse exit is the one that is not simply always on. Two things have
## to hold: the boss gate must genuinely not be enough to keep the player away
## from the trigger, and the trigger must open when Tolo falls.
func _verify_boss_arena_reverse_exit(
		room: Node2D, room_number: int, reverse: ExitTrigger, player_half: Vector2) -> void:
	var gate: BossGate = room.get_node_or_null("BossGate") as BossGate
	assert(gate != null, "Room %02d has no BossGate — nothing seals the arena" % room_number)
	var entrance: BossEntranceTrigger = room.get_node_or_null("EntranceTrigger") as BossEntranceTrigger
	assert(entrance != null, "Room %02d has no EntranceTrigger to open the way back" % room_number)
	assert(entrance.reverse_exit_trigger != null,
		"Room %02d EntranceTrigger is not wired to %s — it could never open it"
			% [room_number, REVERSE_TRIGGER_NAME])

	# Why this room cannot simply copy rooms 02-08. The player walking left is
	# stopped by the closed gate, but a capsule is wider than the gap between the
	# gate and the trigger, so their body still reaches in and fires it. If this
	# ever stops being true the trigger could be made always-active — so say so
	# here rather than let someone rediscover it.
	var gate_rect: Rect2 = _gate_rect(gate)
	assert(not gate_rect.size.is_zero_approx(), "Room %02d BossGate has no measurable collider" % room_number)
	var stopped_at: Vector2 = Vector2(gate_rect.end.x + player_half.x, reverse.position.y)
	var pressed_against_gate: Rect2 = Rect2(stopped_at - player_half, player_half * 2.0)
	assert(pressed_against_gate.intersects(_trigger_rect(reverse)),
		"Room %02d: a player stopped at the closed gate (%s) no longer reaches %s (%s) — the "
			% [room_number, str(pressed_against_gate), REVERSE_TRIGGER_NAME, str(_trigger_rect(reverse))] +
		"gate no longer hides it, so this trigger can be simplified to an always-active one")

	# The gate starts open so the player can walk in; the trigger still must not be.
	assert(not gate.is_closed, "Room %02d BossGate should start open so the player can enter" % room_number)

	# Tolo falls.
	entrance._on_tolo_defeated()

	assert(not gate.is_closed, "Room %02d BossGate should open when Tolo falls" % room_number)
	assert(reverse.is_active,
		"Room %02d %s should open when Tolo falls, or the arena stays a dead end"
			% [room_number, REVERSE_TRIGGER_NAME])
	assert(reverse.monitoring,
		"Room %02d %s is active but not monitoring — it would never notice the player"
			% [room_number, REVERSE_TRIGGER_NAME])
	print("✔ Room %02d: %s waits on Tolo, opens with the gate"
		% [room_number, REVERSE_TRIGGER_NAME])


## A player materialising at the arrival marker needs real elbow room from every
## enemy in the room, not merely a non-overlap. Room 05's sentry sat 14px from
## the arrival x and could patrol 6px *past* it: far too close to land beside,
## yet neither state is an overlap, so a bare intersection test would have
## passed both. The gap itself is what gets asserted.
func _verify_arrival_clear_of_enemies(room: Node2D, room_number: int, arrival: Marker2D, player_half: Vector2) -> void:
	var arrival_rect: Rect2 = Rect2(arrival.global_position - player_half, player_half * 2.0)
	var tightest: float = INF
	var tightest_name: String = ""

	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not room.is_ancestor_of(enemy):
			continue
		var sweep: Rect2 = _enemy_sweep_rect(enemy)
		if sweep.size.is_zero_approx():
			continue
		var gap: float = _rect_gap(sweep, arrival_rect)
		if gap < tightest:
			tightest = gap
			tightest_name = enemy.name

	if tightest_name == "":
		return

	assert(tightest >= MIN_ENEMY_CLEARANCE,
		"Room %02d: %s leaves the player only %.0fpx from %s (need >= %.0fpx)"
			% [room_number, ARRIVAL_MARKER_NAME, tightest, tightest_name, MIN_ENEMY_CLEARANCE])

	print("✔ Room %02d: %s clear of %s by %.0fpx"
		% [room_number, ARRIVAL_MARKER_NAME, tightest_name, tightest])


## The horizontal span an enemy can actually occupy: its body rect widened to
## whatever PatrolStart/PatrolEnd say it walks between. Those are looked up the
## same way BellStalker looks them up, so a room that nests its markers under a
## group node (room 07's PatrolGroupA/B) resolves identically. An enemy with no
## patrol bounds is simply its own rect.
func _enemy_sweep_rect(enemy: Node2D) -> Rect2:
	var body_rect: Rect2 = _collision_rect(enemy)
	if body_rect.size.is_zero_approx():
		return body_rect

	var half_width: float = body_rect.size.x / 2.0
	var centre_x: float = body_rect.position.x + half_width
	var min_x: float = centre_x
	var max_x: float = centre_x

	var parent: Node = enemy.get_parent()
	if parent != null:
		for marker_name: String in ["PatrolStart", "PatrolEnd"]:
			var marker: Node = parent.get_node_or_null(marker_name)
			if marker is Node2D:
				var marker_x: float = (marker as Node2D).global_position.x
				min_x = minf(min_x, marker_x)
				max_x = maxf(max_x, marker_x)

	return Rect2(
		Vector2(min_x - half_width, body_rect.position.y),
		Vector2(max_x - min_x + body_rect.size.x, body_rect.size.y))


## World-space bounding rect of a body's collision shape. Detection volumes are
## skipped deliberately: BellStalker's HearingRadius is an Area2D wrapping a
## 200px circle, which describes what it can *hear*, not what the player has to
## share space with. Returns an empty rect for a body with no measurable collider.
func _collision_rect(body: Node2D) -> Rect2:
	for child: Node in body.find_children("*", "CollisionShape2D", true, false):
		var collider: CollisionShape2D = child as CollisionShape2D
		if collider == null or collider.disabled or collider.get_parent() is Area2D:
			continue

		var shape: Shape2D = collider.shape
		var size: Vector2 = Vector2.ZERO
		if shape is CapsuleShape2D:
			var capsule: CapsuleShape2D = shape as CapsuleShape2D
			size = Vector2(capsule.radius * 2.0, capsule.height)
		elif shape is RectangleShape2D:
			size = (shape as RectangleShape2D).size
		elif shape is CircleShape2D:
			var radius: float = (shape as CircleShape2D).radius
			size = Vector2(radius * 2.0, radius * 2.0)
		else:
			continue

		return Rect2(collider.global_position - size / 2.0, size)

	return Rect2()


## Separation between two rects along whichever axis they are apart on, or a
## negative number when they overlap. Overlap is not the interesting case here —
## the point is to measure how much clear air sits between them.
func _rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(a.position.x - b.end.x, b.position.x - a.end.x)
	var dy: float = maxf(a.position.y - b.end.y, b.position.y - a.end.y)
	return maxf(dx, dy)


## The hazard this design exists to avoid: a reverse exit drops the player beside
## the destination's own forward exit, and a forward exit with the player already
## standing in it would fling them straight back. The guard keeps a trigger inert
## until it has seen the player leave, so an overlap present at load is ignored.
func _test_reentry_guard() -> void:
	# Case A: nobody inside at load -> arms itself and behaves normally.
	var clear_trigger: ExitTrigger = _make_bare_trigger(Vector2(400.0, 400.0))
	add_child(clear_trigger)
	var armed: bool = await _settle_arming(clear_trigger)
	assert(armed, "A trigger with nobody inside should arm itself on load")
	clear_trigger.queue_free()
	await get_tree().process_frame

	# Case B: a player already inside at load -> stays disarmed until they leave.
	# Placed far from case A so the two triggers never see the same body.
	var occupied_at: Vector2 = Vector2(4000.0, 4000.0)
	var occupied: ExitTrigger = _make_bare_trigger(occupied_at)
	add_child(occupied)
	var body: CharacterBody2D = _make_player_body(occupied_at)
	add_child(body)
	# Waiting here is the point, not a formality: asserting "not armed" after a
	# couple of frames would also pass on a trigger that simply had not got round
	# to arming yet. Give it every opportunity to arm, then insist it did not.
	await _settle_arming(occupied)
	assert(not occupied._armed,
		"A trigger with a player already inside must not arm — that is the bounce-loop guard")

	# Walking out arms it, making the next entry a deliberate one.
	body.global_position = occupied_at + Vector2(0.0, 2000.0)
	var rearmed: bool = await _settle_arming(occupied)
	assert(rearmed, "Leaving the trigger should arm it for the next entry")

	occupied.queue_free()
	body.queue_free()
	print("✔ Re-entry guard: a body already inside at load stays inert until it leaves and returns")


## Waits for a trigger's deferred arming check to have run, returning whether it
## ended up armed. Stops early the moment it arms, so a trigger that arms on the
## first opportunity costs nothing.
func _settle_arming(trigger: ExitTrigger) -> bool:
	for _i: int in range(ARM_SETTLE_FRAMES):
		if trigger._armed:
			return true
		await get_tree().physics_frame
	return trigger._armed


## A minimal reverse-exit-shaped trigger, built by hand so the guard can be tested
## without dragging in a whole room. Points at the project's default target but is
## never entered while armed, so no real transition fires.
func _make_bare_trigger(at: Vector2) -> ExitTrigger:
	var trigger: ExitTrigger = ExitTrigger.new()
	trigger.name = "BareReverseExitTrigger"
	trigger.position = at
	trigger.is_active = true

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(32.0, 128.0)
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.name = "CollisionShape2D"
	collider.shape = shape
	trigger.add_child(collider)
	return trigger


## A stand-in for the player: same group membership and roughly the same footprint,
## which is all the trigger's overlap test looks at.
func _make_player_body(at: Vector2) -> CharacterBody2D:
	var body: CharacterBody2D = CharacterBody2D.new()
	body.name = "GuardTestPlayer"
	body.position = at
	body.add_to_group("player")

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(28.0, 44.0)
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	return body


## Player capsule half-extents, read from the player scene so the clearance maths
## here cannot drift away from the character's real collision shape.
func _player_half_extents() -> Vector2:
	var packed: PackedScene = load(PLAYER_SCENE_PATH) as PackedScene
	assert(packed != null, "Failed to load %s" % PLAYER_SCENE_PATH)
	var player: Node2D = packed.instantiate() as Node2D

	var capsule: CapsuleShape2D = null
	for node: Node in player.find_children("*", "CollisionShape2D", true, false):
		var shape_node: CollisionShape2D = node as CollisionShape2D
		if shape_node.shape is CapsuleShape2D:
			capsule = shape_node.shape as CapsuleShape2D
			break
	player.free()

	assert(capsule != null, "Player scene has no CapsuleShape2D — cannot size arrival clearance")
	return Vector2(capsule.radius, capsule.height / 2.0)


## World-space rect an Area2D actually monitors. Assumes an unrotated, unscaled,
## offset-free RectangleShape2D — true of every exit trigger in the Fringe, and
## asserted so a future one that breaks the assumption fails loudly here.
func _trigger_rect(trigger: Area2D) -> Rect2:
	assert(trigger != null, "Cannot measure a null trigger")
	var shape_node: CollisionShape2D = trigger.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(shape_node != null, "%s has no CollisionShape2D" % trigger.name)
	assert(shape_node.shape is RectangleShape2D, "%s is not a RectangleShape2D" % trigger.name)
	assert(shape_node.position.is_zero_approx(), "%s CollisionShape2D is offset from its area" % trigger.name)

	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	return Rect2(trigger.global_position - size / 2.0, size)


## The span a gate blocks, read straight off its CollisionShape2D. Deliberately
## not _collision_rect(): that skips disabled colliders, and an open gate — which
## is the state room 09 loads in, and the one being measured here — is exactly
## that. The blocker is real even while it is switched off.
func _gate_rect(gate: BossGate) -> Rect2:
	var collider: CollisionShape2D = gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(collider != null, "%s has no CollisionShape2D" % gate.name)
	assert(collider.shape is RectangleShape2D, "%s's collider is not a RectangleShape2D" % gate.name)
	var size: Vector2 = (collider.shape as RectangleShape2D).size
	return Rect2(gate.global_position + collider.position - size / 2.0, size)


## World y of the top edge of the first solid tile in the column under `point`, or
## -1.0 when the column is empty for MAX_GROUND_SCAN_ROWS.
func _ground_below(tile_map: TileMap, point: Vector2) -> float:
	var cell: Vector2i = tile_map.local_to_map(tile_map.to_local(point))
	var tile_height: int = tile_map.tile_set.tile_size.y
	for row: int in range(cell.y, cell.y + MAX_GROUND_SCAN_ROWS):
		if tile_map.get_cell_source_id(0, Vector2i(cell.x, row)) != -1:
			return float(row * tile_height)
	return -1.0
