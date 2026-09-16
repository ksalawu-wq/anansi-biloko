extends Node

func _ready() -> void:
	print("--- Running Bell-Stalker Verification Tests ---")

	# 1. Load scene and instantiate
	var stalker_scene: PackedScene = load("res://scenes/characters/enemies/bell_stalker.tscn")
	assert(stalker_scene != null, "Failed to load bell_stalker.tscn")

	var stalker: BellStalker = stalker_scene.instantiate() as BellStalker
	assert(stalker != null, "Instantiated node is not of type BellStalker")
	add_child(stalker)
	stalker.global_position = Vector2(500, 0)

	# 2. Verify export defaults
	assert(is_equal_approx(stalker.patrol_speed, 80.0), "patrol_speed default mismatch")
	assert(is_equal_approx(stalker.charge_speed, 220.0), "charge_speed default mismatch")
	assert(is_equal_approx(stalker.hearing_radius, 200.0), "hearing_radius default mismatch")
	assert(stalker.max_health == 3, "max_health default mismatch")
	print("✔ Export variables match required defaults (80.0, 220.0, 200.0, 3)")

	# 3. Verify node structure
	assert(stalker.get_node_or_null("AnimatedSprite2D") != null, "AnimatedSprite2D node missing")
	assert(stalker.get_node_or_null("CollisionShape2D") != null, "CollisionShape2D node missing")
	assert(stalker.get_node_or_null("HearingRadius") != null, "HearingRadius node missing")
	assert(stalker.get_node_or_null("HearingRadius/CollisionShape2D") != null, "HearingRadius/CollisionShape2D missing")
	print("✔ All required child nodes and shapes exist")

	# 4. Verify initial state is PATROL
	assert(stalker.current_state == BellStalker.State.PATROL, "Initial state should be PATROL")
	print("✔ Initial FSM state is PATROL")

	# 5. Create player using real AnansiSpider scene
	var player_scene: PackedScene = load("res://scenes/characters/anansi.tscn")
	assert(player_scene != null, "Failed to load anansi.tscn")
	var player: AnansiSpider = player_scene.instantiate() as AnansiSpider
	player.name = "Player"
	player.add_to_group("player")
	player.current_state = AnansiSpider.State.IDLE
	add_child(player)
	player.global_position = stalker.global_position + Vector2(100, 0)

	# While player is IDLE: sound check should return false, stalker stays in PATROL
	var detected_idle: bool = stalker._check_player_sound(player)
	assert(not detected_idle, "IDLE player should not trigger alert")
	assert(stalker.current_state == BellStalker.State.PATROL, "Stalker should remain in PATROL when player is IDLE")
	print("✔ Player in State.IDLE does not trigger alert")

	# While player is RUN: sound check should trigger ALERT
	player.current_state = AnansiSpider.State.RUN
	var detected_run: bool = stalker._check_player_sound(player)
	assert(detected_run, "RUN player should trigger alert")
	assert(stalker.current_state == BellStalker.State.ALERT, "Stalker should transition to ALERT on RUN")
	assert(stalker.charge_target == player.global_position, "charge_target should lock player position at alert")
	print("✔ Player in State.RUN triggers ALERT and locks charge_target")

	# Advance time for alert_duration: should transition to CHARGE
	stalker._process_alert(stalker.alert_duration + 0.05)
	assert(stalker.current_state == BellStalker.State.CHARGE, "Stalker should transition to CHARGE after alert delay")
	print("✔ Stalker transitions to CHARGE toward target")

	# 6. Test apply_snare(0.1)
	var snare_emitted: Array[bool] = [false]
	stalker.snare_applied.connect(func(_dur: float) -> void: snare_emitted[0] = true)
	stalker.apply_snare(0.1)
	assert(stalker.current_state == BellStalker.State.TRAPPED, "apply_snare should transition to TRAPPED")
	assert(snare_emitted[0], "snare_applied signal should be emitted")
	assert(stalker.velocity == Vector2.ZERO, "Velocity should freeze during TRAPPED")
	print("✔ apply_snare() freezes movement and transitions to TRAPPED")

	# Wait for snare timer to expire
	var timer: SceneTreeTimer = get_tree().create_timer(0.13)
	timer.timeout.connect(func() -> void:
		assert(stalker.current_state == BellStalker.State.PATROL, "Stalker should return to PATROL after snare duration")
		print("✔ Stalker resumes PATROL after snare duration expires")

		# 7. Test on_hit (Silk Bite) - damage only, NO trap
		stalker.on_hit(1)
		assert(stalker.health == 2, "Health should decrease from 3 to 2 on on_hit(1)")
		assert(stalker.current_state == BellStalker.State.PATROL, "on_hit should NOT trigger TRAPPED")
		print("✔ on_hit(1) reduces health to 2 and does not trigger TRAPPED")

		# 8. Test on_hit lethal damage
		stalker.on_hit(2)
		assert(stalker.health <= 0, "Health should be <= 0")
		assert(stalker.is_queued_for_deletion(), "Stalker should be queued_free() on lethal damage")
		print("✔ on_hit with lethal damage calls queue_free()")

		print("--- ALL BELL-STALKER TESTS PASSED ---")
		get_tree().quit(0)
	)
