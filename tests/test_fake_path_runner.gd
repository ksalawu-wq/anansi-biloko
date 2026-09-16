extends Node

func _ready() -> void:
	print("--- Running Fake Path Verification Tests ---")

	# 1. Load and instantiate
	var path_scene: PackedScene = load("res://scenes/objects/fake_path.tscn")
	assert(path_scene != null, "Failed to load fake_path.tscn")

	var fake_path: FakePath = path_scene.instantiate() as FakePath
	assert(fake_path != null, "Instantiated node is not of type FakePath")
	add_child(fake_path)
	fake_path.global_position = Vector2(400, 300)

	# 2. Verify export defaults
	assert(is_equal_approx(fake_path.crumble_timer, 0.6), "crumble_timer default mismatch")
	assert(is_equal_approx(fake_path.respawn_delay, 3.0), "respawn_delay default mismatch")
	print("✔ Export defaults: crumble_timer=0.6, respawn_delay=3.0")

	# 3. Verify node structure
	assert(fake_path.get_node_or_null("CollisionShape2D") != null, "CollisionShape2D missing")
	assert(fake_path.get_node_or_null("PathVisual") != null, "PathVisual missing")
	assert(fake_path.get_node_or_null("LandingDetector") != null, "LandingDetector missing")
	assert(fake_path.get_node_or_null("LandingDetector/CollisionShape2D") != null,
		"LandingDetector/CollisionShape2D missing")
	print("✔ All required child nodes exist")

	# 4. Verify initial modulate (cooler tint)
	var path_visual: ColorRect = fake_path.get_node("PathVisual") as ColorRect
	var expected_mod: Color = FakePath.DEFAULT_MODULATE
	assert(path_visual.modulate.is_equal_approx(expected_mod),
		"PathVisual initial modulate should be cooler tint")
	print("✔ PathVisual has cooler-tint modulate (Art Bible §6 tell)")

	# 5. Verify idle flicker tween is running
	assert(fake_path._flicker_tween != null, "Flicker tween should exist")
	assert(fake_path._flicker_tween.is_valid(), "Flicker tween should be valid/running")
	print("✔ Idle flicker tween is running")

	# 6. Create player
	var player_scene: PackedScene = load("res://scenes/characters/anansi.tscn")
	assert(player_scene != null, "Failed to load anansi.tscn")
	var player: AnansiSpider = player_scene.instantiate() as AnansiSpider
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.global_position = fake_path.global_position + Vector2(0, -30)

	# Use short timers so the test resolves quickly
	fake_path.crumble_timer = 0.15
	fake_path.respawn_delay = 0.2

	# 7. Test crumble sequence
	var crumbled_emitted: Array[bool] = [false]
	fake_path.path_crumbled.connect(func() -> void: crumbled_emitted[0] = true)

	# Manually call the handler (physics overlap not reliable in test)
	fake_path._on_landing_detected(player)
	assert(fake_path._crumbling, "FakePath should be in crumbling state")
	print("✔ Crumble sequence starts on player landing")

	# Wait for crumble_timer to expire
	var crumble_check: SceneTreeTimer = get_tree().create_timer(0.2)
	crumble_check.timeout.connect(func() -> void:
		# Collision should be disabled
		var col: CollisionShape2D = fake_path.get_node("CollisionShape2D") as CollisionShape2D
		assert(col.disabled, "CollisionShape2D should be disabled after crumble")
		assert(crumbled_emitted[0], "path_crumbled signal should be emitted")
		print("✔ Collision disabled after crumble_timer, path_crumbled emitted")

		# Wait for respawn
		var respawn_check: SceneTreeTimer = get_tree().create_timer(0.25)
		respawn_check.timeout.connect(func() -> void:
			assert(not col.disabled, "CollisionShape2D should be re-enabled after respawn")
			assert(not fake_path._crumbling, "Should no longer be crumbling after respawn")
			assert(path_visual.modulate.is_equal_approx(expected_mod),
				"PathVisual modulate should reset after respawn")
			assert(fake_path._flicker_tween != null and fake_path._flicker_tween.is_valid(),
				"Flicker tween should restart after respawn")
			print("✔ Platform resets after respawn_delay (collision + visual + flicker)")

			# 8. Web Sense test
			fake_path._on_web_sense_activated(0.05)
			assert(is_equal_approx(path_visual.modulate.a, 0.0),
				"Web Sense should set modulate.a to 0.0")
			print("✔ Web Sense sets modulate.a to 0.0 (fully transparent)")

			var sense_check: SceneTreeTimer = get_tree().create_timer(0.1)
			sense_check.timeout.connect(func() -> void:
				assert(path_visual.modulate.is_equal_approx(expected_mod),
					"Modulate should restore after sense duration")
				print("✔ Modulate restores after Web Sense duration")

				print("--- ALL FAKE PATH TESTS PASSED ---")
				get_tree().quit(0)
			)
		)
	)
