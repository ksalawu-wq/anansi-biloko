extends SceneTree
## Generates scenes/levels/fringe_of_whispers/fringe_room_03.tscn

func _init() -> void:
	print("Building Fringe Room 03...")
	var root: Node2D = Node2D.new()
	root.name = "FringeRoom03"
	var room_script: GDScript = load("res://scripts/levels/fringe_room_03.gd")
	root.set_script(room_script)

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

	# 2. Create TileMap node (flat ground, medium width ~1472px)
	var tile_map: TileMap = TileMap.new()
	tile_map.name = "TileMap"
	tile_map.tile_set = tile_set
	root.add_child(tile_map)
	tile_map.owner = root

	# Left boundary wall: x = 0, y = 0..21
	for y in range(0, 22):
		tile_map.set_cell(0, Vector2i(0, y), 0, Vector2i(0, 0))

	# Flat ground floor: x = 0 to 46, y = 18..21
	for x in range(0, 47):
		for y in range(18, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Right boundary wall: x = 46, y = 0..21
	for y in range(0, 22):
		tile_map.set_cell(0, Vector2i(46, y), 0, Vector2i(0, 0))

	# 3. Marker2D PlayerSpawn at left edge
	var player_spawn: Marker2D = Marker2D.new()
	player_spawn.name = "PlayerSpawn"
	player_spawn.position = Vector2(96, 544)
	root.add_child(player_spawn)
	player_spawn.owner = root

	# 4. Instance ProphetShrine in center of room
	var shrine_scene: PackedScene = load("res://scenes/objects/prophet_shrine.tscn")
	var shrine: Node = shrine_scene.instantiate()
	shrine.name = "ProphetShrine"
	shrine.position = Vector2(720, 528)
	shrine.set_scene_file_path("res://scenes/objects/prophet_shrine.tscn")
	root.add_child(shrine)
	shrine.owner = root

	# 5. ExitTrigger at right edge (inactive until shrine is used)
	var exit_trigger: Area2D = Area2D.new()
	exit_trigger.name = "ExitTrigger"
	exit_trigger.collision_layer = 0
	exit_trigger.collision_mask = 1
	exit_trigger.position = Vector2(1380, 512)

	var exit_script: GDScript = load("res://scripts/levels/exit_trigger.gd")
	exit_trigger.set_script(exit_script)
	exit_trigger.set("target_scene_path", "res://scenes/levels/fringe_of_whispers/fringe_room_04.tscn")
	exit_trigger.set("is_active", false)

	var exit_shape: CollisionShape2D = CollisionShape2D.new()
	exit_shape.name = "CollisionShape2D"
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(64, 128)
	exit_shape.shape = box
	exit_trigger.add_child(exit_shape)

	# PointLight2D with glow color #C9962C
	var glow: PointLight2D = PointLight2D.new()
	glow.name = "PointLight2D"
	glow.color = Color(0.788235, 0.588235, 0.172549, 1.0)
	glow.energy = 1.5
	glow.enabled = false
	exit_trigger.add_child(glow)

	root.add_child(exit_trigger)
	exit_trigger.owner = root
	exit_shape.owner = root
	glow.owner = root

	# 6. Backtracking arrival marker, used by the reverse exit in room 04: the
	#    same height as the ExitTrigger (a spot the player's body already
	#    reaches), 96px inboard so the 64px-wide exit box and the player's 28px
	#    capsule never overlap. Lands on the flat floor (x = 0..46).
	var player_spawn_right: Marker2D = Marker2D.new()
	player_spawn_right.name = "PlayerSpawnRight"
	player_spawn_right.position = exit_trigger.position + Vector2(-96, 0)
	root.add_child(player_spawn_right)
	player_spawn_right.owner = root

	# 7. Reverse exit at the left edge, back to room 02. 32px wide and flush to
	#    the x=0 wall face (px 32..64) so it clears the x=96 PlayerSpawn and
	#    cannot fire on arrival — the player has to walk back into it. Always
	#    active: only the forward exit waits on the shrine choice.
	var reverse_exit: Area2D = Area2D.new()
	reverse_exit.name = "ReverseExitTrigger"
	reverse_exit.collision_layer = 0
	reverse_exit.collision_mask = 1
	reverse_exit.position = Vector2(48, player_spawn.position.y)

	var reverse_script: GDScript = load("res://scripts/levels/exit_trigger.gd")
	reverse_exit.set_script(reverse_script)
	reverse_exit.set("target_scene_path", "res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn")
	reverse_exit.set("spawn_marker_name", "PlayerSpawnRight")
	reverse_exit.set("spawn_facing", -1.0)

	var reverse_shape: CollisionShape2D = CollisionShape2D.new()
	reverse_shape.name = "CollisionShape2D"
	var reverse_box: RectangleShape2D = RectangleShape2D.new()
	reverse_box.size = Vector2(32, 128)
	reverse_shape.shape = reverse_box
	reverse_exit.add_child(reverse_shape)

	root.add_child(reverse_exit)
	reverse_exit.owner = root
	reverse_shape.owner = root

	# Save scene
	var scene: PackedScene = PackedScene.new()
	scene.pack(root)

	var err: Error = ResourceSaver.save(scene, "res://scenes/levels/fringe_of_whispers/fringe_room_03.tscn")
	if err == OK:
		print("✔ Successfully saved fringe_room_03.tscn")
	else:
		printerr("Failed to save scene: %d" % err)
	quit(0)
