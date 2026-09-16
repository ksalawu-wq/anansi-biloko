class_name BellStalker
extends CharacterBody2D
## Bell-Stalker enemy controller for Anansi and the Hollow of the Biloko.
##
## Root/bark spirit that patrols on platforms, listens for Anansi sprinting/dashing,
## alerts with glowing yellow eyes, charges at the last heard position, and can be snared.

# ── State Enum ────────────────────────────────────────────
enum State { PATROL, ALERT, CHARGE, TRAPPED }

# ── Signals ───────────────────────────────────────────────
signal state_changed(old_state: State, new_state: State)
signal snare_applied(duration: float)
signal enemy_damaged(damage: int, remaining_health: int)

# ── Export: Movement & Detection ──────────────────────────
@export_group("Speeds")
@export var patrol_speed: float = 80.0
@export var charge_speed: float = 220.0

@export_group("Detection")
@export var hearing_radius: float = 200.0

@export_group("Health")
@export var max_health: int = 3

@export_group("Timers")
@export var alert_duration: float = 0.35
@export var post_charge_cooldown: float = 0.4

@export_group("Physics")
@export var gravity: float = 980.0

@export_group("Patrol Bounds")
## Optional Marker2D defining the left boundary of patrol.
@export var patrol_start: Marker2D
## Optional Marker2D defining the right boundary of patrol.
@export var patrol_end: Marker2D

# ── Runtime State ─────────────────────────────────────────
var current_state: State = State.PATROL
var health: int = 3
var facing_direction: float = 1.0 # 1.0 = right, -1.0 = left
var charge_target: Vector2 = Vector2.ZERO

# Internals
var _state_timer: float = 0.0
var _snare_timer_token: int = 0

# Node references
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hearing_radius_area: Area2D = $HearingRadius
@onready var hearing_collision_shape: CollisionShape2D = $HearingRadius/CollisionShape2D
@onready var edge_raycast: RayCast2D = $EdgeRayCast


# ── Engine Callbacks ──────────────────────────────────────

func _ready() -> void:
	add_to_group("bell_stalker")
	health = max_health

	# Resolve patrol boundaries from parent scene if not explicitly assigned
	if patrol_start == null and get_parent() != null:
		var start_node: Node = get_parent().get_node_or_null("PatrolStart")
		if start_node is Marker2D:
			patrol_start = start_node as Marker2D
	if patrol_end == null and get_parent() != null:
		var end_node: Node = get_parent().get_node_or_null("PatrolEnd")
		if end_node is Marker2D:
			patrol_end = end_node as Marker2D

	# Configure hearing radius collision shape if applicable
	if hearing_collision_shape != null and hearing_collision_shape.shape is CircleShape2D:
		var circle_shape: CircleShape2D = (hearing_collision_shape.shape as CircleShape2D).duplicate() as CircleShape2D
		circle_shape.radius = hearing_radius
		hearing_collision_shape.shape = circle_shape

	# Connect hearing radius detection
	if hearing_radius_area != null:
		if not hearing_radius_area.body_entered.is_connected(_on_hearing_radius_body_entered):
			hearing_radius_area.body_entered.connect(_on_hearing_radius_body_entered)

	_update_raycasts()
	_play_animation_for_state(current_state)


func _physics_process(delta: float) -> void:
	# Apply gravity in all states except when snared/trapped
	if current_state != State.TRAPPED:
		if not is_on_floor():
			velocity.y += gravity * delta
		else:
			velocity.y = 0.0

	# Process FSM state
	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.ALERT:
			_process_alert(delta)
		State.CHARGE:
			_process_charge(delta)
		State.TRAPPED:
			_process_trapped(delta)

	move_and_slide()
	_update_visuals()


# ── FSM State Processors ──────────────────────────────────

func _process_patrol(_delta: float) -> void:
	# 1. Patrol boundary reversal
	if patrol_start != null and patrol_end != null and is_instance_valid(patrol_start) and is_instance_valid(patrol_end):
		var min_x: float = minf(patrol_start.global_position.x, patrol_end.global_position.x)
		var max_x: float = maxf(patrol_start.global_position.x, patrol_end.global_position.x)
		if facing_direction > 0.0 and global_position.x >= max_x:
			global_position.x = max_x
			_reverse_direction()
		elif facing_direction < 0.0 and global_position.x <= min_x:
			global_position.x = min_x
			_reverse_direction()

	# 2. Wall collision or ledge edge reversal
	if is_on_wall():
		var wall_normal: Vector2 = get_wall_normal()
		# Only reverse if moving towards the wall to prevent back-and-forth jitter/glitching
		if (facing_direction > 0.0 and wall_normal.x < -0.01) or (facing_direction < 0.0 and wall_normal.x > 0.01) or is_zero_approx(wall_normal.x):
			_reverse_direction()
	elif is_on_floor() and not _has_floor_ahead():
		_reverse_direction()

	velocity.x = facing_direction * patrol_speed

	# Also poll overlapping bodies in hearing radius in case player was already inside
	# and transitioned to RUN or DASH while inside
	if hearing_radius_area != null:
		var overlapping_bodies: Array[Node2D] = hearing_radius_area.get_overlapping_bodies()
		for body: Node2D in overlapping_bodies:
			if _check_player_sound(body):
				break


func _process_alert(delta: float) -> void:
	# Decelerate during alert pause
	velocity.x = move_toward(velocity.x, 0.0, charge_speed * 4.0 * delta)

	# Face towards the locked charge target
	if not is_equal_approx(charge_target.x, global_position.x):
		var target_dir: float = 1.0 if charge_target.x > global_position.x else -1.0
		if target_dir != facing_direction:
			facing_direction = target_dir
			_update_raycasts()

	_state_timer -= delta
	if _state_timer <= 0.0:
		_transition_to(State.CHARGE)


func _process_charge(delta: float) -> void:
	velocity.x = facing_direction * charge_speed

	# Check if reached target, boundary, or hit a wall
	var reached_x: bool = false
	if facing_direction > 0.0 and global_position.x >= charge_target.x:
		reached_x = true
	elif facing_direction < 0.0 and global_position.x <= charge_target.x:
		reached_x = true

	var reached_boundary: bool = false
	if patrol_start != null and patrol_end != null and is_instance_valid(patrol_start) and is_instance_valid(patrol_end):
		var min_x: float = minf(patrol_start.global_position.x, patrol_end.global_position.x)
		var max_x: float = maxf(patrol_start.global_position.x, patrol_end.global_position.x)
		if (facing_direction > 0.0 and global_position.x >= max_x) or (facing_direction < 0.0 and global_position.x <= min_x):
			reached_boundary = true
			global_position.x = clampf(global_position.x, min_x, max_x)

	if is_on_wall() or reached_x or reached_boundary:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_reverse_direction()
			_transition_to(State.PATROL)


func _process_trapped(_delta: float) -> void:
	velocity = Vector2.ZERO


# ── State Transitions ─────────────────────────────────────

func _transition_to(new_state: State) -> void:
	if current_state == new_state:
		return

	var old_state: State = current_state
	current_state = new_state
	state_changed.emit(old_state, new_state)

	match current_state:
		State.PATROL:
			_play_animation_for_state(State.PATROL)
		State.ALERT:
			_state_timer = alert_duration
			_play_animation_for_state(State.ALERT)
		State.CHARGE:
			_state_timer = post_charge_cooldown
			_play_animation_for_state(State.CHARGE)
		State.TRAPPED:
			velocity = Vector2.ZERO
			_play_animation_for_state(State.TRAPPED)


# ── Direction & Raycast Management ────────────────────────

func _reverse_direction() -> void:
	facing_direction = -facing_direction
	_update_raycasts()


func _update_raycasts() -> void:
	if edge_raycast != null:
		edge_raycast.position.x = facing_direction * 18.0


func _has_floor_ahead() -> bool:
	if edge_raycast == null:
		return true
	edge_raycast.force_raycast_update()
	return edge_raycast.is_colliding()


func _update_visuals() -> void:
	if animated_sprite != null:
		animated_sprite.flip_h = (facing_direction < 0.0)


func _play_animation_for_state(state: State) -> void:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return

	match state:
		State.PATROL:
			if animated_sprite.sprite_frames.has_animation(&"patrol"):
				animated_sprite.play(&"patrol")
		State.ALERT:
			if animated_sprite.sprite_frames.has_animation(&"alert"):
				animated_sprite.play(&"alert")
		State.CHARGE:
			if animated_sprite.sprite_frames.has_animation(&"charge"):
				animated_sprite.play(&"charge")
		State.TRAPPED:
			if animated_sprite.sprite_frames.has_animation(&"trapped"):
				animated_sprite.play(&"trapped")


# ── Hearing Radius Logic ──────────────────────────────────

func _on_hearing_radius_body_entered(body: Node2D) -> void:
	_check_player_sound(body)


func _check_player_sound(body: Node2D) -> bool:
	# Only alert if in PATROL state
	if current_state != State.PATROL:
		return false

	if not body.is_in_group("player"):
		return false

	# Check player's current state for RUN or DASH
	var player_state: Variant = null
	if "current_state" in body:
		player_state = body.get("current_state")

	var is_noisy: bool = false
	if player_state != null:
		# Check AnansiSpider.State
		if player_state == AnansiSpider.State.RUN or player_state == AnansiSpider.State.DASH:
			is_noisy = true

	if is_noisy:
		charge_target = body.global_position
		_transition_to(State.ALERT)
		return true

	return false


# ── Public API: Combat & Snare ────────────────────────────

## Called by Silk Snare: freeze movement for duration seconds, then return to PATROL.
func apply_snare(duration: float) -> void:
	_transition_to(State.TRAPPED)
	snare_applied.emit(duration)

	_snare_timer_token += 1
	var current_token: int = _snare_timer_token

	var timer: SceneTreeTimer = get_tree().create_timer(duration)
	timer.timeout.connect(func() -> void:
		if _snare_timer_token == current_token and current_state == State.TRAPPED:
			_transition_to(State.PATROL)
	)


## Called by Silk Bite and attacks: reduce health by damage. If health <= 0: queue_free().
## Silk Bite deals damage but does NOT trigger TRAPPED. Only apply_snare() triggers TRAPPED.
func on_hit(damage: int) -> void:
	health -= damage
	enemy_damaged.emit(damage, health)
	if health <= 0:
		queue_free()


## Compatibility alias for generic damage callers
func take_damage(damage: int) -> void:
	on_hit(damage)


## Called by BellTripwire: forced alert bypassing hearing detection — GDD §6.
## Stores the trigger position and transitions ALERT → CHARGE.
func alert_from_tripwire(trigger_position: Vector2) -> void:
	if current_state == State.TRAPPED:
		return
	charge_target = trigger_position
	_transition_to(State.ALERT)
