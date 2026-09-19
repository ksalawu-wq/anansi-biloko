extends SceneTree
## Builds scenes/levels/fringe_of_whispers/fringe_room_08.tscn (Fake Path Puzzle).
##
## Run: godot --headless --path "C:\Users\ADMIN\Documents\Game\anansi-biloko" --script res://scripts/levels/build_room_08.gd
##
## Vertical pit room: left ledge (PlayerSpawn) -> 10 platforms across a
## 9-tile-deep pit -> right exit ledge. 6 real platforms (StaticBody2D +
## #4A3A26 ColorRect, 80x16) and 4 FakePath instances mixed in, left to right.
##
## Platform index i: centre_x = 512 + 112*i, surface_y = 768 (even i) / 736 (odd i).
## Neighbours sit 112 - 80 = 32px apart and skipping one leaves a 144px gap.
## The longest gap on the real-only route is 256px (real #4 -> real #7), well
## inside the player's ~318px flat jump at run_speed 300 / jump_velocity -520 /
## gravity 980 (anansi_spider.gd). The real route, left to right:
##   ledge(24px) r1(144) r2(32) r3(256) r4(32) r5(144) r6(40) exit ledge
##
## The pit is sealed at row 33 rather than left bottomless: the project has no
## fall-death system, so a miss costs a wall-crawl back out (the player has
## wall_crawl_speed / wall_stick_force) instead of an invented instadeath.
##
## NOTE: FakePath ships 96x16 from its shared scene (scenes/objects/fake_path.tscn)
## while the real platforms here are 80x16 per the task spec. The 8px-per-side
## delta is a second, unintended tell on top of the intended cooler tint; the
## shared scene is not resized here because rooms 01-07 instance it at 96x16.

const OUT_PATH := "res://scenes/levels/fringe_of_whispers/fringe_room_08.tscn"
const TILE_TEXTURE := "res://assets/art/environment/fringe_tile.svg"
const FAKE_PATH_SCENE := "res://scenes/objects/fake_path.tscn"
const FIREFLY_SCENE := "res://scenes/objects/firefly_pool.tscn"
const EXIT_SCRIPT := "res://scripts/levels/exit_trigger.gd"
const NEXT_ROOM := "res://scenes/levels/fringe_of_whispers/fringe_room_09.tscn"
const PREV_ROOM := "res://scenes/levels/fringe_of_whispers/fringe_room_07.tscn"

## Backtracking geometry, shared with every other fringe room: the reverse trigger
## hugs the left wall (x = 48, half-width 16 -> px 32..64, flush to the x=0 wall
## face) and the arrival marker sits 96px inboard of the forward exit so the two
## never overlap an arriving player.
const REVERSE_TRIGGER_X := 48
const REVERSE_TRIGGER_SIZE := Vector2(32, 128)
const REVERSE_SPAWN_INSET := 96.0

const TILE := 32
const ROOM_W := 64          # 2048px
const ROOM_H := 34          # 1088px
const LEDGE_TOP := 24       # both ledge surfaces -> surface_y = 768
const LEDGE_SURFACE_Y := 768.0

const PLATFORM_W := 80
const PLATFORM_H := 16
const FIRST_CENTRE_X := 512
const SPACING := 112
## 0-based, left to right. 4 fakes among 10 platforms, never two fakes first or
## last, so the player always steps off the ledge onto a real platform.
const FAKE_INDICES: Array[int] = [1, 4, 5, 8]

## #4A3A26 — solid bark, distinct from FakePath's cooler tint (Art Bible §6).
const REAL_COLOR := Color(0.29, 0.227, 0.149, 1.0)


static func build_scene() -> Node2D:
	var root: Node2D = Node2D.new()
	root.name = "FringeRoom08"

	root.add_child(_build_tile_map())
	var spawn: Marker2D = _build_player_spawn()
	root.add_child(spawn)
	root.add_child(_build_firefly_pool("FireflyPool1", Vector2(160, LEDGE_SURFACE_Y - 48.0)))

	var real_n: int = 0
	var fake_n: int = 0
	for i: int in range(10):
		var centre := Vector2(FIRST_CENTRE_X + SPACING * i, float(_surface_y(i) + PLATFORM_H / 2))
		if i in FAKE_INDICES:
			fake_n += 1
			root.add_child(_build_fake_path("FakePath%d" % fake_n, centre))
		else:
			real_n += 1
			root.add_child(_build_real_platform("RealPlatform%d" % real_n, centre))

	root.add_child(_build_firefly_pool("FireflyPool2", Vector2(1680, LEDGE_SURFACE_Y - 48.0)))

	var exit_pos := Vector2(1960, LEDGE_SURFACE_Y - 64.0)
	root.add_child(_build_exit_trigger(exit_pos))
	root.add_child(_build_player_spawn_right(exit_pos))
	root.add_child(_build_reverse_exit_trigger(spawn.position.y))

	_assign_owners(root, root)
	return root


## PackedScene only saves nodes whose owner is the scene root, and only from
## the root downwards. Instanced sub-scenes (FakePath, FireflyPool) get the
## owner mark but are not recursed into — walking inside them would flatten
## the instance into standalone nodes and break the link to its .tscn.
static func _assign_owners(node: Node, scene_root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = scene_root
		if child.scene_file_path.is_empty():
			_assign_owners(child, scene_root)


## Even indices drop one tile below odd ones, so the crossing reads as a
## deliberate hand-built sequence rather than a flat conveyor.
static func _surface_y(i: int) -> int:
	return 736 if i % 2 else 768


static func _build_tile_map() -> TileMap:
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)

	var atlas_source: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas_source.texture = load(TILE_TEXTURE) as Texture2D
	atlas_source.texture_region_size = Vector2i(TILE, TILE)
	atlas_source.create_tile(Vector2i(0, 0))
	tile_set.add_source(atlas_source, 0)

	var tile_data: TileData = atlas_source.get_tile_data(Vector2i(0, 0), 0)
	tile_data.add_collision_polygon(0)
	tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)
	]))

	var tile_map: TileMap = TileMap.new()
	tile_map.name = "TileMap"
	tile_map.tile_set = tile_set

	for cell: Vector2i in _solid_cells():
		tile_map.set_cell(0, cell, 0, Vector2i(0, 0))
	return tile_map


## Mirrors the generator's layout: sealed border, two ledges, empty centre pit.
static func _solid_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(0, ROOM_W):
		cells.append(Vector2i(x, 0))                       # top border
	for y: int in range(1, ROOM_H):
		cells.append(Vector2i(0, y))                       # left wall
		cells.append(Vector2i(ROOM_W - 1, y))              # right wall
	for x: int in range(1, ROOM_W - 1):
		cells.append(Vector2i(x, ROOM_H - 1))              # pit floor (sealed)
	for x: int in range(1, 14):                            # left starting ledge
		for y: int in range(LEDGE_TOP, ROOM_H - 1):
			cells.append(Vector2i(x, y))
	for x: int in range(50, 63):                           # right exit ledge
		for y: int in range(LEDGE_TOP, ROOM_H - 1):
			cells.append(Vector2i(x, y))
	# Columns 14..49 below row LEDGE_TOP stay empty: the deep pit.
	return cells


static func _build_player_spawn() -> Marker2D:
	var spawn: Marker2D = Marker2D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector2(96, LEDGE_SURFACE_Y - 32.0)   # room 01-07 convention
	return spawn


static func _build_real_platform(node_name: String, centre: Vector2) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = node_name
	body.position = centre
	body.collision_layer = 1
	body.collision_mask = 0

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(PLATFORM_W, PLATFORM_H)
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.name = "CollisionShape2D"
	collider.shape = shape

	# Named PathVisual to mirror FakePath, so the two read side by side: the
	# only differences are this solid colour and the absence of any crumble.
	var visual: ColorRect = ColorRect.new()
	visual.name = "PathVisual"
	visual.color = REAL_COLOR
	visual.offset_left = -PLATFORM_W / 2.0
	visual.offset_top = -PLATFORM_H / 2.0
	visual.offset_right = PLATFORM_W / 2.0
	visual.offset_bottom = PLATFORM_H / 2.0

	body.add_child(collider)
	body.add_child(visual)
	return body


static func _build_fake_path(node_name: String, centre: Vector2) -> Node2D:
	var fake: Node2D = (load(FAKE_PATH_SCENE) as PackedScene).instantiate() as Node2D
	fake.name = node_name
	fake.position = centre
	return fake


static func _build_firefly_pool(node_name: String, pos: Vector2) -> Node2D:
	var pool: Node2D = (load(FIREFLY_SCENE) as PackedScene).instantiate() as Node2D
	pool.name = node_name
	pool.position = pos
	return pool


static func _build_exit_trigger(pos: Vector2) -> Area2D:
	var exit: Area2D = Area2D.new()
	exit.name = "ExitTrigger"
	exit.position = pos
	exit.collision_layer = 0
	exit.set_script(load(EXIT_SCRIPT) as GDScript)
	# Set before adding children so the exported value lands in the saved scene.
	exit.set("target_scene_path", NEXT_ROOM)

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(64, 128)
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.name = "CollisionShape2D"
	collider.shape = shape

	exit.add_child(collider)
	return exit


## Arrival point for a reverse exit crossing back from room 09. Same height as the
## forward exit — a spot the player's body already reaches — and inboard of its
## 64px-wide box. Lands on the right exit ledge (x = 50..62).
static func _build_player_spawn_right(exit_pos: Vector2) -> Marker2D:
	var spawn: Marker2D = Marker2D.new()
	spawn.name = "PlayerSpawnRight"
	spawn.position = exit_pos + Vector2(-REVERSE_SPAWN_INSET, 0.0)
	return spawn


## Reverse exit at the left edge, back to room 07. Flush to the wall face and
## clear of the x=96 PlayerSpawn, so an arriving player never overlaps it — they
## have to walk back into it deliberately.
static func _build_reverse_exit_trigger(spawn_y: float) -> Area2D:
	var exit: Area2D = Area2D.new()
	exit.name = "ReverseExitTrigger"
	exit.position = Vector2(REVERSE_TRIGGER_X, spawn_y)
	exit.collision_layer = 0
	exit.set_script(load(EXIT_SCRIPT) as GDScript)
	exit.set("target_scene_path", PREV_ROOM)
	exit.set("spawn_marker_name", "PlayerSpawnRight")
	exit.set("spawn_facing", -1.0)

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = REVERSE_TRIGGER_SIZE
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.name = "CollisionShape2D"
	collider.shape = shape

	exit.add_child(collider)
	return exit


func _init() -> void:
	print("Building Fringe Room 08...")
	var root: Node2D = build_scene()

	var scene: PackedScene = PackedScene.new()
	scene.pack(root)

	DirAccess.make_dir_recursive_absolute("res://scenes/levels/fringe_of_whispers")
	var err: Error = ResourceSaver.save(scene, OUT_PATH)
	if err == OK:
		print("✔ Successfully saved fringe_room_08.tscn")
	else:
		printerr("Failed to save scene: %d" % err)
	quit(0)
