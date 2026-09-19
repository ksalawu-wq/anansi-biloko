extends Node
## Verification tests for Fringe Room 03 and ProphetShrine.

func _ready() -> void:
	print("--- Running Fringe Room 03 Verification Tests ---")

	# 1. Load and instantiate Fringe Room 03
	var room_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_03.tscn")
	assert(room_scene != null, "Failed to load fringe_room_03.tscn")

	var room: Node2D = room_scene.instantiate() as Node2D
	assert(room != null, "Failed to instantiate fringe_room_03.tscn")
	assert(room.name == "FringeRoom03", "Root node should be named FringeRoom03, got: %s" % room.name)
	add_child(room)
	print("✔ Root node is Node2D named FringeRoom03")

	# 2. Verify TileMap flat ground geometry
	var tile_map: TileMap = room.get_node_or_null("TileMap") as TileMap
	assert(tile_map != null, "TileMap node missing in FringeRoom03")
	assert(tile_map.get_cell_source_id(0, Vector2i(10, 18)) != -1, "Ground floor tile missing at (10, 18)")
	assert(tile_map.get_cell_source_id(0, Vector2i(25, 18)) != -1, "Ground floor tile missing at (25, 18)")
	assert(tile_map.get_cell_source_id(0, Vector2i(40, 18)) != -1, "Ground floor tile missing at (40, 18)")
	print("✔ TileMap verified with flat ground floor across room")

	# 3. Verify PlayerSpawn Marker2D
	var spawn: Marker2D = room.get_node_or_null("PlayerSpawn") as Marker2D
	assert(spawn != null, "PlayerSpawn Marker2D missing in FringeRoom03")
	assert(spawn.position.x < 300.0 and spawn.position.y > 400.0, "PlayerSpawn position incorrect")
	print("✔ PlayerSpawn Marker2D verified at: %s" % str(spawn.position))

	# 3b. Verify 3 FireflyPool instances — warm gold ambient light (GDD §8)
	var firefly1: Node2D = room.get_node_or_null("FireflyPool1") as Node2D
	var firefly2: Node2D = room.get_node_or_null("FireflyPool2") as Node2D
	var firefly3: Node2D = room.get_node_or_null("FireflyPool3") as Node2D
	assert(firefly1 != null, "FireflyPool1 missing")
	assert(firefly2 != null, "FireflyPool2 missing")
	assert(firefly3 != null, "FireflyPool3 missing")
	for pool: Node2D in [firefly1, firefly2, firefly3]:
		var pool_light: PointLight2D = pool.get_node_or_null("PointLight2D") as PointLight2D
		assert(pool_light != null, "%s missing PointLight2D" % pool.name)
	print("✔ 3 FireflyPool instances verified with PointLight2D children")

	# 4. Verify ProphetShrine instance and in-world proverb label
	var shrine: Area2D = room.get_node_or_null("ProphetShrine") as Area2D
	assert(shrine != null, "ProphetShrine node missing in FringeRoom03")
	assert(shrine.get_node_or_null("CollisionShape2D") != null, "ProphetShrine missing CollisionShape2D")

	var proverb_label: Label = shrine.get_node_or_null("ProverbLabel") as Label
	assert(proverb_label != null, "ProverbLabel missing from ProphetShrine")
	assert(proverb_label.text == "The spider who owns the story owns the world.", "Proverb text mismatch: '%s'" % proverb_label.text)
	print("✔ ProphetShrine in-world label verified: '%s'" % proverb_label.text)

	# 5. Verify ExitTrigger starts inactive and destination room 4 exists
	var exit: ExitTrigger = room.get_node_or_null("ExitTrigger") as ExitTrigger
	assert(exit != null, "ExitTrigger missing in FringeRoom03")
	assert(not exit.is_active, "ExitTrigger should start inactive before narrative choice")
	assert(not exit.visible, "ExitTrigger should be invisible before activation")

	var light: PointLight2D = exit.get_node_or_null("PointLight2D") as PointLight2D
	assert(light != null, "ExitTrigger missing PointLight2D glow")
	assert(not light.enabled, "ExitTrigger PointLight2D should start disabled")
	assert(is_equal_approx(light.color.r, 0.788235) and is_equal_approx(light.color.g, 0.588235), "PointLight2D color should be #C9962C")

	var room4_scene: PackedScene = load("res://scenes/levels/fringe_of_whispers/fringe_room_04.tscn")
	assert(room4_scene != null, "Destination scene fringe_room_04.tscn failed to load")
	print("✔ ExitTrigger starts inactive/invisible with #C9962C PointLight2D and valid destination")

	# 6. Test popup appears on player entry
	var popup: CanvasLayer = shrine.get_node_or_null("ShrinePopup") as CanvasLayer
	assert(popup != null, "ShrinePopup CanvasLayer missing from ProphetShrine")
	assert(not popup.visible, "ShrinePopup should start hidden")

	var player: CharacterBody2D = CharacterBody2D.new()
	player.add_to_group("player")
	add_child(player)

	shrine._on_body_entered(player)
	assert(popup.visible, "ShrinePopup should appear when player enters ProphetShrine area")
	print("✔ Shrine popup appears on player entry")

	# 7. Test Gold choice: ChoiceLedger + GameState max_health buff + ExitTrigger activation
	GameState.reset()
	ChoiceLedger.reset()

	var health_before: int = GameState.max_health
	var signal_fired: Array[bool] = [false]
	shrine.shrine_used.connect(func(_type: String) -> void: signal_fired[0] = true)

	shrine.select_choice("gold")
	assert(signal_fired[0], "shrine_used signal should be emitted on choice selection")
	assert(ChoiceLedger.gold_threads == 1, "ChoiceLedger gold_threads should be 1, got %d" % ChoiceLedger.gold_threads)
	assert(GameState.max_health == health_before + shrine.gold_health_buff, "GameState.max_health should increase by %d" % shrine.gold_health_buff)
	assert(not popup.visible, "ShrinePopup should be hidden after making a choice")
	assert(exit.is_active, "ExitTrigger should activate after shrine_used signal fires")
	assert(exit.visible, "ExitTrigger should become visible after activation")
	assert(light.enabled, "ExitTrigger PointLight2D glow should enable after activation")
	print("✔ Gold choice correctly logs to ChoiceLedger, buffs GameState.max_health, and activates ExitTrigger")

	# 8. Test shrine cannot be triggered twice
	assert(shrine.is_used, "Shrine is_used flag should be true after choice")
	shrine.show_popup()
	assert(not popup.visible, "Shrine cannot show popup once used")
	shrine._on_body_entered(player)
	assert(not popup.visible, "Shrine cannot trigger on body entered once used")
	shrine.select_choice("shadow")
	assert(ChoiceLedger.shadow_threads == 0, "Shrine cannot apply second choice once used")
	print("✔ Shrine cannot be triggered twice")

	# 9. Test Shadow choice branch on fresh shrine
	var shrine_shadow: Area2D = load("res://scenes/objects/prophet_shrine.tscn").instantiate() as Area2D
	add_child(shrine_shadow)
	GameState.reset()
	ChoiceLedger.reset()
	var regen_before: float = GameState.spirit_regen_rate

	shrine_shadow.select_choice("shadow")
	assert(ChoiceLedger.shadow_threads == 1, "ChoiceLedger shadow_threads should be 1")
	assert(is_equal_approx(GameState.spirit_regen_rate, regen_before + shrine_shadow.shadow_regen_buff), "GameState.spirit_regen_rate buff mismatch")
	print("✔ Shadow choice correctly logs to ChoiceLedger and buffs GameState.spirit_regen_rate")
	shrine_shadow.queue_free()

	# 10. Test Silver choice branch on fresh shrine
	var shrine_silver: Area2D = load("res://scenes/objects/prophet_shrine.tscn").instantiate() as Area2D
	add_child(shrine_silver)
	GameState.reset()
	ChoiceLedger.reset()
	var spirit_before: float = GameState.max_spirit

	shrine_silver.select_choice("silver")
	assert(ChoiceLedger.silver_threads == 1, "ChoiceLedger silver_threads should be 1")
	assert(is_equal_approx(GameState.max_spirit, spirit_before + shrine_silver.silver_spirit_buff), "GameState.max_spirit buff mismatch")
	print("✔ Silver choice correctly logs to ChoiceLedger and buffs GameState.max_spirit")
	shrine_silver.queue_free()

	# 11. Button-press path end-to-end: real `pressed` signal -> select_choice ->
	#     ChoiceLedger + GameState buff + ExitTrigger.activate() via the room's
	#     shrine_used handler. Steps 7-10 call select_choice() directly, so this
	#     is the only coverage for the wiring the player actually touches.
	var room_btn: Node2D = room_scene.instantiate() as Node2D
	add_child(room_btn)
	var shrine_btn: ProphetShrine = room_btn.get_node("ProphetShrine") as ProphetShrine
	var exit_btn: ExitTrigger = room_btn.get_node("ExitTrigger") as ExitTrigger
	assert(shrine_btn != null and exit_btn != null, "Button-path room failed to expose shrine/exit")
	assert(shrine_btn.btn_claim != null and shrine_btn.btn_take != null and shrine_btn.btn_share != null,
		"Choice buttons failed to resolve — no choice can ever be pressed")

	GameState.reset()
	ChoiceLedger.reset()
	var btn_health_before: int = GameState.max_health
	shrine_btn.show_popup()
	assert(popup_does_not_block_buttons(shrine_btn), "Popup should be visible before pressing")

	shrine_btn.btn_claim.pressed.emit()

	assert(ChoiceLedger.gold_threads == 1,
		"BtnClaim press should log 1 gold thread, got %d" % ChoiceLedger.gold_threads)
	assert(GameState.max_health == btn_health_before + 1,
		"BtnClaim press should raise max_health by 1, got %d" % GameState.max_health)
	assert(exit_btn.is_active, "ExitTrigger should activate after a real button press")
	assert(exit_btn.visible, "ExitTrigger should become visible after a real button press")
	print("✔ BtnClaim.pressed end-to-end: gold thread logged, max_health buffed, ExitTrigger active")

	# 12. Every button maps to its own choice type (guards against a copy-paste
	#     handler wiring two buttons to the same thread).
	GameState.reset()
	ChoiceLedger.reset()
	var shrine_take: ProphetShrine = load("res://scenes/objects/prophet_shrine.tscn").instantiate() as ProphetShrine
	add_child(shrine_take)
	var regen_before_btn: float = GameState.spirit_regen_rate
	shrine_take.btn_take.pressed.emit()
	assert(ChoiceLedger.shadow_threads == 1 and ChoiceLedger.gold_threads == 0,
		"BtnTake should log exactly one shadow thread")
	assert(is_equal_approx(GameState.spirit_regen_rate, regen_before_btn + shrine_take.shadow_regen_buff),
		"BtnTake should raise spirit_regen_rate")
	shrine_take.queue_free()

	GameState.reset()
	ChoiceLedger.reset()
	var shrine_share: ProphetShrine = load("res://scenes/objects/prophet_shrine.tscn").instantiate() as ProphetShrine
	add_child(shrine_share)
	var spirit_before_btn: float = GameState.max_spirit
	shrine_share.btn_share.pressed.emit()
	assert(ChoiceLedger.silver_threads == 1 and ChoiceLedger.gold_threads == 0,
		"BtnShare should log exactly one silver thread")
	assert(is_equal_approx(GameState.max_spirit, spirit_before_btn + shrine_share.silver_spirit_buff),
		"BtnShare should raise max_spirit")
	shrine_share.queue_free()
	print("✔ BtnTake/BtnShare each map to their own choice type and buff")

	print("--- ALL FRINGE ROOM 03 TESTS PASSED ---")
	get_tree().quit(0)


## True when the shrine's popup is showing (buttons are reachable to the player).
func popup_does_not_block_buttons(shrine: ProphetShrine) -> bool:
	var popup: CanvasLayer = shrine.get_node_or_null("ShrinePopup") as CanvasLayer
	return popup != null and popup.visible
