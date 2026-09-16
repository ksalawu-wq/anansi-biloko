class_name AnansiSpider
extends CharacterBody2D
## Player controller for Anansi.
##
## Finite-state-machine with five movement states:
##   IDLE  →  RUN  →  JUMP  →  WALL_CRAWL  →  DASH
##
## Combat actions (Silk Bite, Silk Snare) and Web Sense overlay on top
## of movement states and can fire from any non-DASH state.
##
## Attach this script to a CharacterBody2D with at least one
## CollisionShape2D child, plus an Area2D child named "HitboxArea"
## for melee range detection.
##
## Inputs read from the project's input map:
##   move_left, move_right, jump, dash
##   attack (X)      — tap for Silk Bite, hold > 0.4s for Silk Snare
##   web_sense (E)   — reveal hidden elements (costs Spirit)
##   ui_up / ui_down — wall-crawl vertical movement

# ── State enum ────────────────────────────────────────────
enum State { IDLE, RUN, JUMP, WALL_CRAWL, DASH }

# ── Signals ───────────────────────────────────────────────
## Emitted on every state transition. Useful for animation trees.
signal state_changed(old_state: State, new_state: State)
## Emitted when Silk Bite lands on one or more targets.
signal silk_bite_hit(targets: Array[Node2D])
## Emitted when a Silk Snare projectile is fired.
signal silk_snare_fired
## Emitted when Web Sense activates successfully.
signal web_sense_activated(duration: float)

# ── Export: Movement ──────────────────────────────────────
@export_group("Movement")
@export var run_speed: float = 300.0
## Downward acceleration (px/s²).
@export var gravity: float = 980.0
## Initial vertical velocity applied on jump (negative = up).
@export var jump_velocity: float = -520.0
## Multiplier applied to vertical velocity when jump is released early.
## 0.5 = cut in half.
@export_range(0.0, 1.0) var variable_jump_damping: float = 0.5

# ── Export: Dash ──────────────────────────────────────────
@export_group("Dash")
## Horizontal speed during dash burst.
@export var dash_speed: float = 650.0
## How long the dash lasts (seconds).
@export var dash_duration: float = 0.2
## Minimum wait between dashes (seconds).
@export var dash_cooldown: float = 0.6

# ── Export: Wall Crawl ────────────────────────────────────
@export_group("Wall Crawl")
## Vertical climb / descend speed while clinging.
@export var wall_crawl_speed: float = 150.0
## Horizontal impulse away from wall on wall-jump.
@export var wall_jump_h_force: float = 350.0
## Vertical impulse on wall-jump (negative = up).
@export var wall_jump_v_force: float = -450.0
## Gentle push into the surface to maintain contact (px/s).
@export var wall_stick_force: float = 25.0

# ── Export: Combat ────────────────────────────────────────
@export_group("Combat")
## Damage dealt by a Silk Bite melee hit.
@export var silk_bite_damage: int = 1
## Hold threshold (seconds) — hold attack longer than this to fire Snare.
const SNARE_CHARGE_THRESHOLD: float = 0.35
## How long the snare status lasts on the target (seconds).
@export var snare_duration: float = 3.0
## Packed scene for the silk projectile.
@export var silk_projectile_scene: PackedScene = preload("res://scenes/objects/silk_projectile.tscn")

# ── Export: Web Sense ─────────────────────────────────────
@export_group("Web Sense")
## Spirit cost per Web Sense activation.
@export var web_sense_cost: float = 15.0
## How long Web Sense reveal lasts (seconds).
@export var web_sense_duration: float = 4.0

# ── Export: Camera ────────────────────────────────────────
@export_group("Camera")
## Position smoothing speed for the follow camera.
@export var smoothing_speed: float = 5.0
## How far the player can move from center before the camera starts scrolling.
@export var cam_drag_left_margin: float = 0.2
@export var cam_drag_right_margin: float = 0.2
@export var cam_drag_top_margin: float = 0.3
@export var cam_drag_bottom_margin: float = 0.3

# ── Runtime state ─────────────────────────────────────────
var current_state: State = State.IDLE
var previous_state: State = State.IDLE
## 1.0 = facing right, -1.0 = facing left.
var facing_direction: float = 1.0

# Dash internals
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: float = 0.0

# Jump internals – tracks whether the player already released
# the jump button during this airborne arc.
var _jump_released: bool = true

# Wall crawl internals – cached so it persists between frames.
var _cached_wall_normal: Vector2 = Vector2.ZERO

# Combat internals
var attack_hold_time: float = 0.0

# Node references (resolved in _ready)
var _hitbox_area: Area2D = null


# ── Engine callbacks ──────────────────────────────────────

func _ready() -> void:
	_change_state(State.IDLE)
	# Resolve optional HitboxArea child for melee detection.
	_hitbox_area = get_node_or_null("HitboxArea") as Area2D
	if _hitbox_area == null:
		push_warning("AnansiSpider: No 'HitboxArea' child found — Silk Bite will have no targets.")

	# Configure Camera2D from exports and clamp to room TileMap bounds.
	_setup_camera()


func _physics_process(delta: float) -> void:
	# Tick global cooldowns
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(_dash_cooldown_timer - delta, 0.0)

	# Dispatch to active state handler
	match current_state:
		State.IDLE:
			_state_idle(delta)
		State.RUN:
			_state_run(delta)
		State.JUMP:
			_state_jump(delta)
		State.WALL_CRAWL:
			_state_wall_crawl(delta)
		State.DASH:
			_state_dash(delta)

	# Combat and abilities overlay — runs in every state except DASH
	if current_state != State.DASH:
		_process_combat_and_abilities(delta)

	move_and_slide()


# ══════════════════════════════════════════════════════════
#  STATE HANDLERS
# ══════════════════════════════════════════════════════════

func _state_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, run_speed)
	velocity.y += gravity * delta

	# -- transitions (order matters) --
	if not is_on_floor():
		_change_state(State.JUMP)
		return
	if _try_jump():
		return
	if _try_dash():
		return

	var h_input: float = Input.get_axis("move_left", "move_right")
	if not is_zero_approx(h_input):
		facing_direction = signf(h_input)
		_change_state(State.RUN)


func _state_run(delta: float) -> void:
	var h_input: float = Input.get_axis("move_left", "move_right")
	velocity.x = h_input * run_speed
	velocity.y += gravity * delta

	if not is_zero_approx(h_input):
		facing_direction = signf(h_input)

	if not is_on_floor():
		_change_state(State.JUMP)
		return
	if _try_jump():
		return
	if _try_dash():
		return
	if is_zero_approx(h_input):
		_change_state(State.IDLE)


func _state_jump(delta: float) -> void:
	velocity.y += gravity * delta

	# ── Variable jump height ──
	# If the player releases jump while still ascending, cut
	# upward velocity by the damping factor (default 50 %).
	if not _jump_released and velocity.y < 0.0:
		if Input.is_action_just_released("jump"):
			velocity.y *= variable_jump_damping
			_jump_released = true

	# Horizontal air control (full authority)
	var h_input: float = Input.get_axis("move_left", "move_right")
	velocity.x = h_input * run_speed
	if not is_zero_approx(h_input):
		facing_direction = signf(h_input)

	# ── Wall-crawl latch ──
	# Only engage if the player is pressing *into* the wall.
	if is_on_wall_only():
		var wall_n: Vector2 = get_wall_normal()
		if not is_zero_approx(h_input) and signf(h_input) != signf(wall_n.x):
			_cached_wall_normal = wall_n
			_change_state(State.WALL_CRAWL)
			return

	if _try_dash():
		return

	# ── Landing ──
	if is_on_floor():
		_change_state(State.RUN if not is_zero_approx(h_input) else State.IDLE)


func _state_wall_crawl(_delta: float) -> void:
	# Verify we still have wall contact (from last frame's move_and_slide).
	if not is_on_wall():
		_change_state(State.JUMP)
		return
	if is_on_floor():
		_change_state(State.IDLE)
		return

	_cached_wall_normal = get_wall_normal()

	# Stick to wall: push gently into surface, override gravity.
	velocity.x = -_cached_wall_normal.x * wall_stick_force
	velocity.y = 0.0

	# Vertical movement via up / down.
	var v_input: float = Input.get_axis("ui_up", "ui_down")
	velocity.y = v_input * wall_crawl_speed

	# ── Wall jump ──
	if Input.is_action_just_pressed("jump"):
		velocity.x = _cached_wall_normal.x * wall_jump_h_force
		velocity.y = wall_jump_v_force
		if not is_zero_approx(_cached_wall_normal.x):
			facing_direction = signf(_cached_wall_normal.x)
		_jump_released = false
		_change_state(State.JUMP)
		return

	if _try_dash():
		return

	# ── Release: player presses away from wall ──
	var h_input: float = Input.get_axis("move_left", "move_right")
	if not is_zero_approx(h_input) and signf(h_input) == signf(_cached_wall_normal.x):
		_change_state(State.JUMP)


func _state_dash(delta: float) -> void:
	_dash_timer -= delta

	# Fixed horizontal burst, zero gravity.
	velocity.x = _dash_direction * dash_speed
	velocity.y = 0.0

	# move_and_slide respects colliders → NO wall phasing.

	if _dash_timer <= 0.0:
		velocity.x = 0.0
		if is_on_floor():
			_change_state(State.IDLE)
		else:
			_change_state(State.JUMP)


# ══════════════════════════════════════════════════════════
#  HELPERS
# ══════════════════════════════════════════════════════════

## Attempt a ground jump. Returns true if successful.
func _try_jump() -> bool:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		_jump_released = false
		_change_state(State.JUMP)
		return true
	return false


## Attempt a dash. Returns true if successful.
func _try_dash() -> bool:
	if Input.is_action_just_pressed("dash") and _dash_cooldown_timer <= 0.0:
		_start_dash()
		return true
	return false


func _start_dash() -> void:
	_dash_direction = facing_direction
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	_change_state(State.DASH)


# ══════════════════════════════════════════════════════════
#  COMBAT & ABILITIES
# ══════════════════════════════════════════════════════════

## Processes attack input (Silk Bite / Silk Snare) and Web Sense.
## Called every physics frame when NOT in DASH state.
func _process_combat_and_abilities(delta: float) -> void:
	# ── Attack: hold tracking & release ──
	if Input.is_action_pressed("attack"):
		attack_hold_time += delta

	if Input.is_action_just_released("attack"):
		if attack_hold_time >= SNARE_CHARGE_THRESHOLD:
			fire_silk_snare()
		else:
			perform_silk_bite()
		attack_hold_time = 0.0

	# ── Web Sense ──
	if Input.is_action_just_pressed("web_sense"):
		_try_web_sense()


## Silk Bite — instant melee hit on targets overlapping the HitboxArea.
func perform_silk_bite() -> void:
	if _hitbox_area == null:
		return

	# Align hitbox to current facing direction
	_hitbox_area.position.x = absf(_hitbox_area.position.x) * facing_direction

	var hit_targets: Array[Node2D] = []
	var candidates: Array[Node2D] = []
	candidates.append_array(_hitbox_area.get_overlapping_bodies())
	candidates.append_array(_hitbox_area.get_overlapping_areas())

	for target: Node2D in candidates:
		if target == self:
			continue
		if target.has_method("on_hit"):
			target.on_hit(silk_bite_damage)
			hit_targets.append(target)
		elif target.has_method("take_damage"):
			target.take_damage(silk_bite_damage)
			hit_targets.append(target)

	if hit_targets.size() > 0:
		silk_bite_hit.emit(hit_targets)


## Compatibility alias
func _perform_silk_bite() -> void:
	perform_silk_bite()


## Silk Snare — fire a projectile that applies a 3-second snare.
func fire_silk_snare() -> void:
	if silk_projectile_scene == null:
		push_warning("AnansiSpider: silk_projectile_scene is not assigned.")
		return

	var projectile: Node2D = silk_projectile_scene.instantiate() as Node2D
	var facing_dir: float = -1.0 if facing_direction < 0.0 else 1.0

	if "direction" in projectile:
		projectile.direction = Vector2(facing_dir, 0.0)

	projectile.global_position = global_position + Vector2(facing_dir * 20.0, 0.0)

	get_parent().add_child(projectile)
	print("[Silk Snare] Fired successfully!")
	silk_snare_fired.emit()


## Compatibility alias
func _fire_silk_snare() -> void:
	fire_silk_snare()


## Web Sense — reveal hidden elements if enough Spirit is available.
func _try_web_sense() -> void:
	if GameState.spend_spirit(web_sense_cost):
		web_sense_activated.emit(web_sense_duration)


func _change_state(new_state: State) -> void:
	if new_state == current_state:
		return
	previous_state = current_state
	current_state = new_state
	state_changed.emit(previous_state, new_state)


# ══════════════════════════════════════════════════════════
#  CAMERA
# ══════════════════════════════════════════════════════════

## Applies exported smoothing / drag-margin values to the child Camera2D and
## clamps camera limits to the current room's TileMap used_rect.
func _setup_camera() -> void:
	var cam: Camera2D = get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return

	# Apply export overrides so designers can tweak from the inspector.
	cam.position_smoothing_speed = smoothing_speed
	cam.drag_left_margin = cam_drag_left_margin
	cam.drag_right_margin = cam_drag_right_margin
	cam.drag_top_margin = cam_drag_top_margin
	cam.drag_bottom_margin = cam_drag_bottom_margin

	# Find the room's TileMap to compute camera bounds.
	# The player is instanced as a child of the room scene, so the TileMap
	# is a sibling or cousin — walk up to the room root and look for it.
	var room: Node = get_parent()
	if room == null:
		return

	var tile_map: TileMap = _find_tilemap(room)
	if tile_map == null:
		return

	var used: Rect2i = tile_map.get_used_rect()
	var tile_size: Vector2i = tile_map.tile_set.tile_size if tile_map.tile_set else Vector2i(32, 32)

	# Convert tile coordinates to world-pixel coordinates, accounting for
	# the TileMap's own global offset.
	var origin: Vector2 = tile_map.global_position
	cam.limit_left   = int(origin.x + used.position.x * tile_size.x)
	cam.limit_top    = int(origin.y + used.position.y * tile_size.y)
	cam.limit_right  = int(origin.x + (used.position.x + used.size.x) * tile_size.x)
	cam.limit_bottom = int(origin.y + (used.position.y + used.size.y) * tile_size.y)


## Recursively searches for a TileMap in the given subtree.
func _find_tilemap(root: Node) -> TileMap:
	if root is TileMap:
		return root as TileMap
	for child: Node in root.get_children():
		var found: TileMap = _find_tilemap(child)
		if found != null:
			return found
	return null
