extends Node
## Verification tests for Tolo the Bell-Ringer (GDD §6, Art Bible §4.4).
##
## Covers P2-22's whole contract: the export defaults, the required node shape,
## the two illusory copies and their cool wash, the 0.4s lag on Anansi's
## movement state, the Web Sense reveal that outlines the real Tolo and removes
## the copies, the damage split that makes only the real Tolo hurtable, the
## stagger, and the defeat that takes the echoes with it.
##
## Timing is stepped by hand — _tick_mimic_delay()/_tick_web_sense() are called
## directly rather than slept through, the same way test_bell_stalker_runner.gd
## drives _process_alert(). Only the snare uses real time, because apply_snare()
## owns a SceneTreeTimer.

const TOLO_SCENE := "res://scenes/characters/enemies/tolo.tscn"
const COPY_SCENE := "res://scenes/characters/enemies/tolo_copy.tscn"
const PLAYER_SCENE := "res://scenes/characters/anansi.tscn"

## #4A3A26 body, #C9962C reveal gold — Art Bible §6.
const BODY_COLOR := Color(0.290196, 0.227451, 0.14902)
const REVEAL_COLOR := Color(0.788235, 0.588235, 0.172549)
## GDD §6: the copies' cool wash and 60% opacity.
const COPY_TINT := Color(0.49, 0.62, 0.69, 0.6)

## AnansiSpider's HitboxArea collides on mask 4, so the damage volumes must be
## on layer 3 for a Silk Bite to find them at all.
const HITBOX_LAYER := 4

const ML: float = 0.05 # slack for float comparisons


func _ready() -> void:
	print("--- Running Tolo the Bell-Ringer Verification Tests ---")

	# ── 1. Player first, so Tolo's _ready() finds something to mimic ──
	var player_scene: PackedScene = load(PLAYER_SCENE)
	assert(player_scene != null, "Failed to load %s" % PLAYER_SCENE)
	var player: AnansiSpider = player_scene.instantiate() as AnansiSpider
	assert(player != null, "anansi.tscn root is not an AnansiSpider")
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	await get_tree().process_frame

	# ── 2. Load Tolo ─────────────────────────────────────────
	var tolo_scene: PackedScene = load(TOLO_SCENE)
	assert(tolo_scene != null, "Failed to load %s" % TOLO_SCENE)
	var tolo: Tolo = tolo_scene.instantiate() as Tolo
	assert(tolo != null, "tolo.tscn root is not a Tolo")
	tolo.name = "Tolo"
	add_child(tolo)

	# ── 3. Export defaults ───────────────────────────────────
	assert(tolo.max_health == 8, "max_health default should be 8, got %d" % tolo.max_health)
	assert(is_equal_approx(tolo.mimic_delay, 0.4), "mimic_delay default should be 0.4, got %f" % tolo.mimic_delay)
	assert(is_equal_approx(tolo.copy_offset_min, 80.0), "copy_offset_min default should be 80.0, got %f" % tolo.copy_offset_min)
	assert(is_equal_approx(tolo.copy_offset_max, 120.0), "copy_offset_max default should be 120.0, got %f" % tolo.copy_offset_max)
	print("✔ Exports: max_health 8, mimic_delay 0.4, copy offsets 80.0–120.0")

	# ── 4. Required node shape ───────────────────────────────
	var sprite: AnimatedSprite2D = tolo.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	assert(sprite != null, "Tolo is missing its AnimatedSprite2D")
	var body_shape: CollisionShape2D = tolo.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(body_shape != null, "Tolo is missing its CollisionShape2D")
	assert(body_shape.shape is CapsuleShape2D, "Tolo's CollisionShape2D must be a CapsuleShape2D")
	var hurt_box: Area2D = tolo.get_node_or_null("HurtBox") as Area2D
	assert(hurt_box != null, "Tolo is missing its HurtBox Area2D")
	assert(tolo.is_in_group("enemies"), "Tolo belongs in the 'enemies' group")

	# The body itself must NOT be on the hitbox layer. Silk Bite damages every
	# overlapping node independently, so a hittable body plus a hittable HurtBox
	# would take 2 damage from one swing.
	assert((tolo.collision_layer & HITBOX_LAYER) == 0,
		"Tolo's body is on layer 3 — a Silk Bite would land on it *and* the HurtBox")
	assert((hurt_box.collision_layer & HITBOX_LAYER) != 0,
		"Tolo's HurtBox must sit on layer 3 (mask %d) or Silk Bite cannot reach it" % HITBOX_LAYER)
	assert(hurt_box.get_node_or_null("CollisionShape2D") != null, "HurtBox has no CollisionShape2D")
	print("✔ Nodes: AnimatedSprite2D, capsule CollisionShape2D, HurtBox on the hitbox layer")

	# ── 5. Initial condition ─────────────────────────────────
	assert(tolo.current_state == Tolo.State.IDLE, "Tolo should start IDLE")
	assert(tolo.health == tolo.max_health, "Tolo should start at full health")
	assert(not tolo.get_node("SenseOutline").visible, "The reveal outline must start hidden")
	print("✔ Starts IDLE at %d health with the outline hidden" % tolo.health)

	# ── 6. Two copies, one either side ───────────────────────
	var copies: Array[Node2D] = tolo.get_copies()
	assert(copies.size() == Tolo.COPY_COUNT,
		"Tolo should spawn exactly %d copies, got %d" % [Tolo.COPY_COUNT, copies.size()])

	var offsets: Array[float] = []
	for copy: Node2D in copies:
		assert(copy.scene_file_path == COPY_SCENE,
			"Copy should come from %s, got %s" % [COPY_SCENE, copy.scene_file_path])
		assert(not copy.is_in_group("enemies"),
			"An illusion must not count as an enemy — %s is in 'enemies'" % copy.name)

		var visual: ColorRect = copy.get_node_or_null("BodyVisual") as ColorRect
		assert(visual != null, "%s is missing its BodyVisual" % copy.name)
		assert(visual.color.is_equal_approx(BODY_COLOR),
			"%s should be #4A3A26, got %s" % [copy.name, str(visual.color)])
		assert(copy.modulate.is_equal_approx(COPY_TINT),
			"%s should wear the cool wash %s, got %s" % [copy.name, str(COPY_TINT), str(copy.modulate)])

		var copy_hurt: Area2D = copy.get_node_or_null("HurtBox") as Area2D
		assert(copy_hurt != null, "%s is missing its HurtBox — Silk Bite could not ring it" % copy.name)
		assert((copy_hurt.collision_layer & HITBOX_LAYER) != 0,
			"%s's HurtBox must sit on layer 3 to be hittable" % copy.name)

		offsets.append(copy.position.x)

	# ±80–120px, mirrored: same distance each way, one left and one right.
	assert(absf(offsets[0]) >= 80.0 - ML and absf(offsets[0]) <= 120.0 + ML,
		"Copy offset %.1f is outside ±80–120px" % offsets[0])
	assert(is_equal_approx(absf(offsets[0]), absf(offsets[1])),
		"Copies should mirror each other: %s" % str(offsets))
	assert(signf(offsets[0]) != signf(offsets[1]),
		"Copies should sit on opposite sides of Tolo: %s" % str(offsets))
	print("✔ 2 copies at %+.0f / %+.0f px, #4A3A26 under %s" % [offsets[0], offsets[1], str(COPY_TINT)])

	# ── 7. Mimicry lags Anansi by mimic_delay ────────────────
	# Driven through the player's real signal, so this also proves _ready()
	# connected to it.
	player.state_changed.emit(AnansiSpider.State.IDLE, AnansiSpider.State.RUN)
	assert(tolo.current_state != Tolo.State.MIMIC,
		"Tolo must not mimic instantly — the delay is the tell")
	assert(tolo.mimicked_state != AnansiSpider.State.RUN,
		"Tolo copied Anansi's new state before mimic_delay elapsed")

	tolo._tick_mimic_delay(tolo.mimic_delay + ML)
	assert(tolo.current_state == Tolo.State.MIMIC, "Tolo should enter MIMIC once the delay elapses")
	assert(tolo.mimicked_state == AnansiSpider.State.RUN,
		"Tolo should now be mimicking RUN, got %d" % tolo.mimicked_state)
	print("✔ Mimicry: RUN copied %.2fs late, not instantly" % tolo.mimic_delay)

	# ── 8. Web Sense reveals Tolo and removes the copies ─────
	player.web_sense_activated.emit(4.0)
	var outline: ColorRect = tolo.get_node("SenseOutline")
	assert(outline.visible, "Web Sense should outline the real Tolo")
	assert(outline.color.is_equal_approx(REVEAL_COLOR),
		"The outline should be #C9962C, got %s" % str(outline.color))
	for copy: Node2D in copies:
		assert(is_zero_approx(copy.modulate.a),
			"%s should be invisible under Web Sense, alpha %.3f" % [copy.name, copy.modulate.a])

	tolo._tick_web_sense(4.0 + ML)
	assert(not outline.visible, "The outline should clear when the sense expires")
	for copy: Node2D in copies:
		assert(copy.modulate.is_equal_approx(COPY_TINT),
			"%s should return to alpha %.1f, got %.3f" % [copy.name, COPY_TINT.a, copy.modulate.a])
	print("✔ Web Sense: Tolo outlined #C9962C, copies hidden, both restored after the duration")

	# ── 9. Only the real Tolo takes damage ───────────────────
	var bells_rung: Array[int] = [0]
	tolo.bell_ring_hit.connect(func() -> void: bells_rung[0] += 1)

	var health_before: int = tolo.health
	var illusion: Node2D = copies[0]
	var illusion_bell: Array[int] = [0]
	illusion.bell_ring_hit.connect(func() -> void: illusion_bell[0] += 1)

	var claimed: int = illusion.on_hit(1)
	assert(claimed == 0, "A copy should claim 0 damage, got %d" % claimed)
	assert(illusion_bell[0] == 1, "A copy should ring its bell when struck")
	assert(tolo.health == health_before, "Hitting an illusion must not hurt Tolo")

	# ...and the same through the HurtBox, which is the route Silk Bite uses.
	var forwarded: int = (illusion.get_node("HurtBox") as Area2D).on_hit(1)
	assert(forwarded == 0, "The copy's HurtBox should forward 0 damage, got %d" % forwarded)
	assert(illusion_bell[0] == 2, "The HurtBox route should ring the bell too")
	assert(tolo.health == health_before, "The HurtBox route must not leak damage to the real Tolo")
	assert(bells_rung[0] == 2, "Tolo should re-raise every copy's bell_ring_hit, got %d" % bells_rung[0])
	print("✔ Silk Bite on a copy deals 0 and rings the bell twice over (%d Tolo-level rings)" % bells_rung[0])

	# The real Tolo, through his own HurtBox.
	var dealt: int = (tolo.get_node("HurtBox") as Area2D).on_hit(1)
	assert(dealt == 1, "Tolo's HurtBox should forward 1 damage, got %d" % dealt)
	assert(tolo.health == health_before - 1,
		"The real Tolo should be at %d health, got %d" % [health_before - 1, tolo.health])
	print("✔ Silk Bite on the real Tolo deals 1 (health %d -> %d)" % [health_before, tolo.health])

	# ── 10. Snare staggers, then he recovers ─────────────────
	var snare_emitted: Array[bool] = [false]
	tolo.snare_applied.connect(func(_duration: float) -> void: snare_emitted[0] = true)

	tolo.apply_snare(0.15)
	assert(tolo.current_state == Tolo.State.STAGGERED, "apply_snare should transition to STAGGERED")
	assert(snare_emitted[0], "snare_applied should be emitted")
	assert(tolo.velocity == Vector2.ZERO, "A staggered Tolo should not be moving")
	print("✔ apply_snare() staggers Tolo and freezes him")

	await get_tree().create_timer(0.25).timeout
	assert(tolo.current_state == Tolo.State.MIMIC,
		"Tolo should resume MIMIC after the stagger, got %d" % tolo.current_state)
	print("✔ Tolo resumes MIMIC once the stagger expires")

	# ── 11. Defeat takes the echoes with him ─────────────────
	var doomed: Array[Node2D] = tolo.get_copies()
	var defeated: Array[bool] = [false]
	tolo.tolo_defeated.connect(func() -> void: defeated[0] = true)

	tolo.on_hit(tolo.health)
	assert(tolo.health <= 0, "Tolo should be out of health, got %d" % tolo.health)
	assert(tolo.current_state == Tolo.State.DEFEATED, "Tolo should end in DEFEATED")
	assert(defeated[0], "tolo_defeated should be emitted — the arena's gate depends on it")
	assert(tolo.get_copies().is_empty(), "The copies should be released with him")
	for copy: Node2D in doomed:
		assert(copy.is_queued_for_deletion(), "%s should be freed alongside Tolo" % copy.name)
	assert(tolo.is_queued_for_deletion(), "Tolo should queue_free() on lethal damage")
	print("✔ Defeat: tolo_defeated emitted, %d copies freed, Tolo queued for deletion" % doomed.size())

	# ── 12. A cleared copy_scene heals itself ────────────────
	# copy_scene defaults to the copy scene, but an Inspector can empty the
	# slot, and an empty slot overrides the default rather than restoring it.
	# Tolo must still walk out with his two doubles and no manual assignment.
	var fallback_tolo: Tolo = tolo_scene.instantiate() as Tolo
	assert(fallback_tolo != null, "Failed to instantiate a second Tolo")
	fallback_tolo.name = "ToloWithoutCopyScene"
	fallback_tolo.copy_scene = null
	add_child(fallback_tolo)

	assert(fallback_tolo.copy_scene != null,
		"A cleared copy_scene should be healed from the built-in default")
	assert(fallback_tolo.get_copies().size() == 2,
		"Tolo should still field 2 copies with no Inspector assignment, got %d"
			% fallback_tolo.get_copies().size())
	for copy: Node2D in fallback_tolo.get_copies():
		assert(copy.scene_file_path == COPY_SCENE,
			"Fallback copy should come from %s, got %s" % [COPY_SCENE, copy.scene_file_path])
	print("✔ A cleared copy_scene falls back to tolo_copy.tscn — 2 copies still spawn")

	print("--- ALL TOLO TESTS PASSED ---")
	get_tree().quit(0)
