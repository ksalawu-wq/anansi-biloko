extends Node

func _ready() -> void:
	print("--- Running HUD Verification Tests ---")
	
	# 1. Load and instantiate HUD scene
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	assert(hud_scene != null, "HUD scene failed to load from res://scenes/ui/hud.tscn")
	
	var hud: Hud = hud_scene.instantiate() as Hud
	assert(hud != null, "Instantiated node is not of type Hud")
	add_child(hud)
	
	# Verify layer
	assert(hud.layer == 10, "HUD layer should be 10, got %d" % hud.layer)
	print("✔ CanvasLayer layer is 10")
	
	# Verify nodes exist with exact PascalCase names
	var mask1: TextureRect = hud.get_node_or_null("HealthMasks/HealthMask_1") as TextureRect
	var mask2: TextureRect = hud.get_node_or_null("HealthMasks/HealthMask_2") as TextureRect
	var mask3: TextureRect = hud.get_node_or_null("HealthMasks/HealthMask_3") as TextureRect
	var spirit_bar: TextureProgressBar = hud.get_node_or_null("SpiritBar") as TextureProgressBar
	var threads_counter: Label = hud.get_node_or_null("StoryThreadsCounter") as Label
	var gambit_meter: TextureProgressBar = hud.get_node_or_null("GambitMeter") as TextureProgressBar
	var web_sense: TextureProgressBar = hud.get_node_or_null("WebSenseCooldown") as TextureProgressBar
	
	assert(mask1 != null, "HealthMask_1 node not found")
	assert(mask2 != null, "HealthMask_2 node not found")
	assert(mask3 != null, "HealthMask_3 node not found")
	assert(spirit_bar != null, "SpiritBar node not found")
	assert(threads_counter != null, "StoryThreadsCounter node not found")
	assert(gambit_meter != null, "GambitMeter node not found")
	assert(web_sense != null, "WebSenseCooldown node not found")
	print("✔ All HUD nodes exist with correct PascalCase names")
	
	# Verify initial ranges
	assert(spirit_bar.min_value == 0.0 and spirit_bar.max_value == 100.0, "Spirit bar range mismatch")
	assert(gambit_meter.min_value == 0.0 and gambit_meter.max_value == 100.0, "Gambit meter range mismatch")
	assert(web_sense.min_value == 0.0 and web_sense.max_value == 100.0, "Web sense range mismatch")
	print("✔ Progress bars have correct [0, 100] ranges")
	
	# 2. Test GameState health changes
	GameState.health = 3
	assert(mask1.visible and mask2.visible and mask3.visible, "Health 3 should show all masks")
	
	GameState.health = 2
	assert(mask1.visible and mask2.visible and not mask3.visible, "Health 2 should show 2 masks")
	
	GameState.health = 1
	assert(mask1.visible and not mask2.visible and not mask3.visible, "Health 1 should show 1 mask")
	
	GameState.health = 0
	assert(not mask1.visible and not mask2.visible and not mask3.visible, "Health 0 should hide all masks")
	print("✔ Health masks visibility correctly reflects GameState.health_changed")
	
	# 3. Test GameState spirit changes
	GameState.spirit = 42.5
	assert(is_equal_approx(spirit_bar.value, 42.5), "SpiritBar value mismatch: got %f" % spirit_bar.value)
	print("✔ Spirit bar correctly reflects GameState.spirit_changed")
	
	# 4. Test GameState story threads counter
	GameState.story_threads = 7
	assert(threads_counter.text == "Threads: 7/12", "StoryThreadsCounter text mismatch: '%s'" % threads_counter.text)
	print("✔ Story threads counter text correctly formats as 'Threads: %d/12'")
	
	# 5. Test GameState gambit meter
	GameState.gambit = 85.0
	assert(is_equal_approx(gambit_meter.value, 85.0), "GambitMeter value mismatch: got %f" % gambit_meter.value)
	print("✔ Gambit meter correctly reflects GameState.gambit_filled")
	
	# 6. Test Web Sense Cooldown tweening
	var dummy_player: Node2D = Node2D.new()
	dummy_player.name = "DummyPlayer"
	dummy_player.add_user_signal("web_sense_activated", [{"name": "duration", "type": TYPE_FLOAT}])
	dummy_player.add_to_group("player")
	add_child(dummy_player)
	
	# Re-trigger player connection
	hud._connect_player(dummy_player)
	
	dummy_player.emit_signal("web_sense_activated", 0.05)
	
	# Wait for tween to finish
	var timer: SceneTreeTimer = get_tree().create_timer(0.12)
	timer.timeout.connect(func() -> void:
		assert(is_equal_approx(web_sense.value, 0.0), "WebSenseCooldown should reset to 0 after tween, got %f" % web_sense.value)
		print("✔ Web sense cooldown tweens over duration and resets to 0")
		print("--- ALL HUD TESTS PASSED ---")
		get_tree().quit(0)
	)
