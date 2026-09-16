extends Node

func _ready() -> void:
	print("--- Running Snare Pit Verification Tests ---")

	# 1. Load and instantiate pit
	var pit_scene: PackedScene = load("res://scenes/objects/snare_pit.tscn")
	assert(pit_scene != null, "Failed to load snare_pit.tscn")

	var pit: SnarePit = pit_scene.instantiate() as SnarePit
	assert(pit != null, "Instantiated node is not of type SnarePit")
	add_child(pit)
	pit.global_position = Vector2(400, 300)

	# 2. Verify export defaults
	assert(is_equal_approx(pit.slow_multiplier, 0.4), "slow_multiplier default mismatch")
	assert(is_equal_approx(pit.slow_duration, 2.0), "slow_duration default mismatch")
	print("✔ Export defaults: slow_multiplier=0.4, slow_duration=2.0")

	# 3. Verify node structure
	assert(pit.get_node_or_null("CollisionShape2D") != null, "CollisionShape2D missing")
	assert(pit.get_node_or_null("PitVisual") != null, "PitVisual missing")
	print("✔ All required child nodes exist")

	# 4. Create player using real AnansiSpider scene
	var player_scene: PackedScene = load("res://scenes/characters/anansi.tscn")
	assert(player_scene != null, "Failed to load anansi.tscn")
	var player: AnansiSpider = player_scene.instantiate() as AnansiSpider
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.global_position = pit.global_position

	var original_run_speed: float = player.run_speed
	assert(original_run_speed > 0.0, "Player run_speed should be > 0")

	# 5. Test signal emission + speed reduction
	var signal_emitted: Array[bool] = [false]
	pit.snare_pit_triggered.connect(func() -> void: signal_emitted[0] = true)

	# Use a short duration so the test resolves quickly
	pit.slow_duration = 0.15

	# Manually call the handler since body_entered requires physics overlap
	pit._on_body_entered(player)

	assert(signal_emitted[0], "snare_pit_triggered signal should be emitted")
	print("✔ snare_pit_triggered signal emits on player contact")

	var expected_slow: float = original_run_speed * pit.slow_multiplier
	assert(is_equal_approx(player.run_speed, expected_slow),
		"run_speed should be reduced to %s, got %s" % [expected_slow, player.run_speed])
	print("✔ Player run_speed reduced to %s (%.0f × %.1f)" % [player.run_speed, original_run_speed, pit.slow_multiplier])

	# 6. Wait for restore, then test multi-trigger
	var timer: SceneTreeTimer = get_tree().create_timer(0.2)
	timer.timeout.connect(func() -> void:
		# Speed should be restored
		assert(is_equal_approx(player.run_speed, original_run_speed),
			"run_speed should restore to %s after duration, got %s" % [original_run_speed, player.run_speed])
		print("✔ Player run_speed restored to %s after slow_duration" % player.run_speed)

		# 7. Multi-trigger test — pit stays active
		signal_emitted[0] = false
		pit._on_body_entered(player)
		assert(signal_emitted[0], "Pit should trigger again on second contact")
		assert(is_equal_approx(player.run_speed, original_run_speed * pit.slow_multiplier),
			"run_speed should be slowed again on second trigger")
		print("✔ Pit triggers multiple times (remains active)")

		# 8. Web Sense glow test
		var pit_visual: ColorRect = pit.get_node("PitVisual") as ColorRect
		var glow: Color = Color(0.478, 0.180, 0.141, 1.0)  # #7A2E24

		# Simulate web_sense_activated
		pit._on_web_sense_activated(0.05)
		assert(pit_visual.color.is_equal_approx(glow),
			"PitVisual color should be glow_color during Web Sense")
		print("✔ Web Sense glow is #7A2E24 (blood-root red)")

		# Wait for glow to fade
		var glow_timer: SceneTreeTimer = get_tree().create_timer(0.1)
		glow_timer.timeout.connect(func() -> void:
			assert(pit_visual.color.is_equal_approx(pit.pit_color),
				"PitVisual color should restore after Web Sense")
			print("✔ Glow fades after sense duration")

			print("--- ALL SNARE PIT TESTS PASSED ---")
			get_tree().quit(0)
		)
	)
