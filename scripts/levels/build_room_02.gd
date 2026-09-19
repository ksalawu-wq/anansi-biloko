extends SceneTree

func _init() -> void:
	print("Building Fringe Room 02...")
	var root: Node2D = Node2D.new()
	root.name = "FringeRoom02"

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

	# Left boundary wall: x = 0, y = 0..21
	for y in range(0, 22):
		tile_map.set_cell(0, Vector2i(0, y), 0, Vector2i(0, 0))

	# Left entry ground: x = 0 to 12, y = 18..21
	for x in range(0, 13):
		for y in range(18, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Steps to access upper path: x = 8..11, y = 15, 12
	for x in range(6, 10):
		for y in range(15, 18):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))
	for x in range(9, 13):
		for y in range(12, 18):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Lower corridor floor (where Bell-Stalker patrols):
	# x = 12 to 50, y = 18..21
	for x in range(12, 51):
		for y in range(18, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Upper path Platform A (before gap):
	# Ends at x = 22, y = 9..10.
	# Platform A rightmost tile center is x = 22 (pixel 704).
	for x in range(12, 23):
		tile_map.set_cell(0, Vector2i(x, 9), 0, Vector2i(0, 0))
		tile_map.set_cell(0, Vector2i(x, 10), 0, Vector2i(0, 0))

	# Upper path Platform B (after 280px gap):
	# Gap between tile 22 (x_right = 736px) and tile 31 (x_left = 992px) = 256px
	# Between tile 22 (736px) and tile 32 (1024px) = 288px (~280px horizontal gap).
	# Platform B from x = 32 to 44, y = 9..10
	for x in range(32, 45):
		tile_map.set_cell(0, Vector2i(x, 9), 0, Vector2i(0, 0))
		tile_map.set_cell(0, Vector2i(x, 10), 0, Vector2i(0, 0))

	# Exit area on right: x = 50 to 58, y = 18..21
	for x in range(50, 59):
		for y in range(18, 22):
			tile_map.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))

	# Right boundary wall: x = 58, y = 0..21
	for y in range(0, 22):
		tile_map.set_cell(0, Vector2i(58, y), 0, Vector2i(0, 0))

	# 3. Marker2D PlayerSpawn at left edge ground level
	var player_spawn: Marker2D = Marker2D.new()
	player_spawn.name = "PlayerSpawn"
	player_spawn.position = Vector2(96, 544)
	root.add_child(player_spawn)
	player_spawn.owner = root

	# 4. Patrol boundary markers for Bell-Stalker
	var patrol_start: Marker2D = Marker2D.new()
	patrol_start.name = "PatrolStart"
	patrol_start.position = Vector2(450, 550)
	root.add_child(patrol_start)
	patrol_start.owner = root

	var patrol_end: Marker2D = Marker2D.new()
	patrol_end.name = "PatrolEnd"
	patrol_end.position = Vector2(1550, 550)
	root.add_child(patrol_end)
	patrol_end.owner = root

	# 5. Instance BellStalker in lower corridor
	var stalker_scene: PackedScene = load("res://scenes/characters/enemies/bell_stalker.tscn")
	var stalker: CharacterBody2D = stalker_scene.instantiate() as CharacterBody2D
	stalker.name = "BellStalker"
	stalker.position = Vector2(900, 550)
	stalker.set_scene_file_path("res://scenes/characters/enemies/bell_stalker.tscn")
	root.add_child(stalker)
	stalker.owner = root
	stalker.set("patrol_start", patrol_start)
	stalker.set("patrol_end", patrol_end)

	# 5. Area2D StoryThread_01 at far end of upper path
	var story_thread: Area2D = Area2D.new()
	story_thread.name = "StoryThread_01"
	story_thread.collision_layer = 0
	story_thread.collision_mask = 1
	# Position at far end of Platform B (x = 42 * 32 = 1344, y = 8 * 32 = 256)
	story_thread.position = Vector2(1344, 256)

	var thread_script: GDScript = load("res://scripts/objects/story_thread_collectible.gd")
	story_thread.set_script(thread_script)

	var thread_shape: CollisionShape2D = CollisionShape2D.new()
	thread_shape.name = "CollisionShape2D"
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 18.0
	thread_shape.shape = circle
	story_thread.add_child(thread_shape)

	var thread_sprite: Sprite2D = Sprite2D.new()
	thread_sprite.name = "Sprite2D"
	thread_sprite.texture = load("res://assets/art/collectibles/story_thread.svg")
	story_thread.add_child(thread_sprite)

	root.add_child(story_thread)
	story_thread.owner = root
	thread_shape.owner = root
	thread_sprite.owner = root

	# 6. ExitTrigger Area2D at right edge -> fringe_room_03.tscn
	var exit_trigger: Area2D = Area2D.new()
	exit_trigger.name = "ExitTrigger"
	exit_trigger.collision_layer = 0
	exit_trigger.collision_mask = 1
	exit_trigger.position = Vector2(1800, 512)

	var exit_script: GDScript = load("res://scripts/levels/exit_trigger.gd")
	exit_trigger.set_script(exit_script)
	exit_trigger.set("target_scene_path", "res://scenes/levels/fringe_of_whispers/fringe_room_03.tscn")

	var exit_shape: CollisionShape2D = CollisionShape2D.new()
	exit_shape.name = "CollisionShape2D"
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(64, 128)
	exit_shape.shape = box
	exit_trigger.add_child(exit_shape)

	root.add_child(exit_trigger)
	exit_trigger.owner = root
	exit_shape.owner = root

	# 7. Backtracking arrival marker, used by the reverse exit in room 03: the
	#    same height as the ExitTrigger (a spot the player's body already
	#    reaches), 96px inboard so the 64px-wide exit box and the player's 28px
	#    capsule never overlap. Lands on the exit-area floor (x = 50..58).
	var player_spawn_right: Marker2D = Marker2D.new()
	player_spawn_right.name = "PlayerSpawnRight"
	player_spawn_right.position = exit_trigger.position + Vector2(-96, 0)
	root.add_child(player_spawn_right)
	player_spawn_right.owner = root

	# 8. Reverse exit at the left edge, back to room 01. 32px wide and flush to
	#    the x=0 wall face (px 32..64) so it clears the x=96 PlayerSpawn and
	#    cannot fire on arrival — the player has to walk back into it.
	var reverse_exit: Area2D = Area2D.new()
	reverse_exit.name = "ReverseExitTrigger"
	reverse_exit.collision_layer = 0
	reverse_exit.collision_mask = 1
	reverse_exit.position = Vector2(48, player_spawn.position.y)

	var reverse_script: GDScript = load("res://scripts/levels/exit_trigger.gd")
	reverse_exit.set_script(reverse_script)
	reverse_exit.set("target_scene_path", "res://scenes/levels/fringe_of_whispers/fringe_room_01.tscn")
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

	var err: Error = ResourceSaver.save(scene, "res://scenes/levels/fringe_of_whispers/fringe_room_02.tscn")
	if err == OK:
		print("✔ Successfully saved fringe_room_02.tscn")
	else:
		printerr("Failed to save scene: %d" % err)
	quit(0)
