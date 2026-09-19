extends SceneTree

func _init() -> void:
	print("Building Fringe Room 01...")
	var root: Node2D = Node2D.new()
	root.name = "FringeRoom01"

	# 1. Create TileSet with physics layer
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(32, 32)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)

	var atlas_source: TileSetAtlasSource = TileSetAtlasSource.new()
	var tile_texture: Texture2D = load("res://assets/art/environment/fringe_tile.svg")
	atlas_source.texture = tile_texture
	atlas_source.texture_region_size = Vector2i(32, 32)
	atlas_source.create_tile(Vector2i(0, 0))

	tile_set.add_source(atlas_source, 0)

	var tile_data: TileData = atlas_source.get_tile_data(Vector2i(0, 0), 0)
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(-16, -16),
		Vector2(16, -16),
		Vector2(16, 16),
		Vector2(-16, 16)
	])
	tile_data.add_collision_polygon(0)
	tile_data.set_collision_polygon_points(0, 0, poly)

	# 2. Create TileMap node
	var tile_map: TileMap = TileMap.new()
	tile_map.name = "TileMap"
	tile_map.tile_set = tile_set
	root.add_child(tile_map)
	tile_map.owner = root

	# Left boundary wall
	for y in range(0, 22):
		tile_map.set_cell(0, Vector2i(0, y), 0, Vector2i(0, 0))

	# Flat ground section: x = 0 to 20, y = 18..21
	for x in range(0, 21):
		for y in range(18, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# First elevated platform level (requires jump): y = 15, x = 20 to 28
	for x in range(20, 29):
		for y in range(15, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Second elevated platform level (requires jump): y = 12, x = 28 to 36
	for x in range(28, 37):
		for y in range(12, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Vertical wall section (requires wall-crawl to ascend):
	# Extends up to y = 3 from bottom. Wall face at x = 38
	for y in range(3, 22):
		tile_map.set_cell(0, Vector2i(38, y), 0, Vector2i(0, 0))
		tile_map.set_cell(0, Vector2i(39, y), 0, Vector2i(0, 0))

	# Top platform ledge leading to exit: y = 3..6, x = 38 to 60
	for x in range(38, 61):
		for y in range(3, 7):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Right boundary wall: x = 60, y = 0..6
	for y in range(0, 7):
		tile_map.set_cell(0, Vector2i(60, y), 0, Vector2i(0, 0))

	# 3. Marker2D named PlayerSpawn at left edge ground level
	var player_spawn: Marker2D = Marker2D.new()
	player_spawn.name = "PlayerSpawn"
	player_spawn.position = Vector2(96, 544)
	root.add_child(player_spawn)
	player_spawn.owner = root

	# 4. Area2D named ExitTrigger at right edge
	var exit_trigger: Area2D = Area2D.new()
	exit_trigger.name = "ExitTrigger"
	exit_trigger.collision_layer = 0
	exit_trigger.collision_mask = 1
	exit_trigger.position = Vector2(1850, 48)

	var exit_script: GDScript = load("res://scripts/levels/exit_trigger.gd")
	exit_trigger.set_script(exit_script)

	var exit_shape: CollisionShape2D = CollisionShape2D.new()
	exit_shape.name = "CollisionShape2D"
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(64, 128)
	exit_shape.shape = box
	exit_trigger.add_child(exit_shape)

	root.add_child(exit_trigger)
	exit_trigger.owner = root
	exit_shape.owner = root

	# 5. Backtracking arrival marker, used by the reverse exit in room 02: the
	#    same height as the ExitTrigger (a spot the player's body already
	#    reaches), 96px inboard so the 64px-wide exit box and the player's 28px
	#    capsule never overlap. Lands on the top ledge (x = 38..60).
	var player_spawn_right: Marker2D = Marker2D.new()
	player_spawn_right.name = "PlayerSpawnRight"
	player_spawn_right.position = exit_trigger.position + Vector2(-96, 0)
	root.add_child(player_spawn_right)
	player_spawn_right.owner = root

	# Save scene
	var scene: PackedScene = PackedScene.new()
	scene.pack(root)

	DirAccess.make_dir_recursive_absolute("res://scenes/levels/fringe_of_whispers")
	var err: Error = ResourceSaver.save(scene, "res://scenes/levels/fringe_of_whispers/fringe_room_01.tscn")
	if err == OK:
		print("✔ Successfully saved fringe_room_01.tscn")
	else:
		printerr("Failed to save scene: %d" % err)
	quit(0)
