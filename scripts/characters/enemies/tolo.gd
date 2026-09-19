class_name Tolo
extends CharacterBody2D
## Tolo the Bell-Ringer — guardian of the Fringe of Whispers (GDD §6,
## Art Bible §4.4).
##
## Tolo is a reading test. He shadows Anansi's movement state on a delay, and the
## clearing fills with two illusory copies that move with him. Silk Bite does
## nothing to a copy but ring its bell — only Web Sense separates the real
## bell-ringer from his echoes, and only the real one has health to spend.
##
## The one state he cannot echo is DASH: GDD §6 turns that into a committed
## charge, aimed at where Anansi stood when he dashed. He winds up for
## telegraph_duration first, and every copy winds up with him — so the warning
## alone never says which of the three is about to move.
##
## Damage arrives through the HurtBox child rather than through this body:
## AnansiSpider.perform_silk_bite() calls on_hit() on whatever area it overlaps,
## so a second hit volume on the hitbox's layer would take the same bite twice.
## The charge's own hit box is not a second volume — it sits on layer 0 and only
## listens.

# ── State Enum ────────────────────────────────────────────
enum State { IDLE, MIMIC, TELEGRAPH, CHARGE, STAGGERED, DEFEATED }

# ── Signals ───────────────────────────────────────────────
signal state_changed(old_state: State, new_state: State)
signal snare_applied(duration: float)
signal enemy_damaged(damage: int, remaining_health: int)
## Re-emitted from every copy: a Silk Bite that landed on an illusion. Raised
## here as well so the arena can hear every false hit without reaching into the
## copies themselves.
signal bell_ring_hit
## Tolo's health hit zero. The arena opens its gate and reveals the exit.
signal tolo_defeated

# ── Export: Health ────────────────────────────────────────
@export_group("Health")
@export var max_health: int = 8

# ── Export: Mimicry ───────────────────────────────────────
@export_group("Mimicry")
## Anansi's movement state reaches Tolo this many seconds late (GDD §6).
@export var mimic_delay: float = 0.4
## How fast Tolo shadows Anansi's position while the copied state is RUN.
@export var mimic_speed: float = 90.0

# ── Export: Charge ────────────────────────────────────────
@export_group("Charge")
## The freeze that warns the charge off (GDD §6). Also the length of the glow
## tween, so the light and the state end together rather than a beat apart.
@export var telegraph_duration: float = 0.5
## How fast the charge closes on the locked target.
@export var charge_speed: float = 300.0

# ── Export: Copies ────────────────────────────────────────
@export_group("Copies")
## Illusory copies spawn one either side, this far out and no further.
@export var copy_offset_min: float = 80.0
@export var copy_offset_max: float = 120.0
## The illusions Tolo fights beside. Overridable, but never trustable: _ready()
## replaces an emptied slot with COPY_SCENE.
@export var copy_scene: PackedScene = COPY_SCENE

# ── Export: Web Sense ─────────────────────────────────────
@export_group("Web Sense")
## #C9962C — the same reveal gold the bell tripwires use (Art Bible §6). Kept at
## the exact 8-bit value so the script default agrees with tolo.tscn's
## SenseOutline and the reveal cannot drift a shade between editor and runtime.
@export var reveal_color: Color = Color(0.788235, 0.588235, 0.172549, 1.0)

# ── Export: Physics ───────────────────────────────────────
@export_group("Physics")
@export var gravity: float = 980.0

# ── Constants ─────────────────────────────────────────────
## GDD §6: two copies, one either side of the real Tolo.
const COPY_COUNT: int = 2
## Close enough to Anansi's x to read as a shadow of him rather than a chase.
const MIMIC_DEADZONE: float = 8.0
## Tolo's illusions, shipped with him. _ready() falls back to this whenever the
## export comes up empty, so the fight can never be staged without them.
const COPY_SCENE: PackedScene = preload("res://scenes/characters/enemies/tolo_copy.tscn")
## #7A2E24 — the warning glow that comes up over the wind-up (GDD §6). Held at
## the exact 8-bit value so script, scene and test agree bit-for-bit.
const TELEGRAPH_COLOR: Color = Color(0.478431, 0.180392, 0.141176, 1.0)
## Where the glow lands by the time the charge starts.
const TELEGRAPH_ENERGY: float = 1.5
## How far the silhouette shakes while winding up — the "bell-shake".
const TELEGRAPH_SHAKE: float = 3.0
const TELEGRAPH_SHAKE_STEPS: int = 6
## Past this from the locked x the charge is spent. Larger than one frame of
## charge_speed at 60fps, so a low framerate cannot walk him past the target and
## send him oscillating back and forth across it.
const CHARGE_DEADZONE: float = 8.0
## One mask per charge, however long the bodies stay in contact with each other.
const CHARGE_DAMAGE: int = 1

# ── Runtime State ─────────────────────────────────────────
var current_state: State = State.IDLE
var health: int = 8
var facing_direction: float = 1.0 # 1.0 = right, -1.0 = left
## Anansi's state as Tolo last caught up with it — always mimic_delay behind.
var mimicked_state: int = AnansiSpider.State.IDLE
## Where the charge is aimed: Anansi's position on the frame he dashed, locked in
## before the wind-up starts and never re-read (GDD §6).
var charge_target: Vector2 = Vector2.ZERO

# Internals
var _player: Node2D = null
var _copies: Array[Node2D] = []
var _mimic_timer: float = 0.0
var _pending_mimic_state: int = AnansiSpider.State.IDLE
var _web_sense_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _charge_has_hit: bool = false
var _telegraph_tween: Tween = null
var _shake_tween: Tween = null
var _snare_token: int = 0
var _pre_stagger_state: State = State.IDLE

# Node references
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sense_outline: ColorRect = $SenseOutline
@onready var body_visual: ColorRect = $BodyVisual
@onready var charge_light: PointLight2D = $ChargeLight
@onready var charge_hit_box: Area2D = $ChargeHitBox


# ── Engine Callbacks ──────────────────────────────────────

func _ready() -> void:
	add_to_group("enemies")
	health = max_health

	if sense_outline != null:
		sense_outline.color = reveal_color
		sense_outline.visible = false

	if charge_light != null:
		charge_light.color = TELEGRAPH_COLOR
		charge_light.energy = 0.0
		charge_light.enabled = false

	# Wired here rather than in the scene file, the same way BellStalker connects
	# its HearingRadius: one less thing a re-saved .tscn can quietly drop.
	if charge_hit_box != null and not charge_hit_box.body_entered.is_connected(_on_charge_hit_box_body_entered):
		charge_hit_box.body_entered.connect(_on_charge_hit_box_body_entered)

	_connect_player()

	# An exported PackedScene can be emptied in the Inspector, and an emptied
	# slot overrides the default rather than restoring it — which would leave
	# Tolo alone in the ring with no illusions and nothing to say why. The
	# copies ship with him, so the slot is healed instead of trusted.
	if copy_scene == null:
		copy_scene = COPY_SCENE

	_spawn_copies()
	_play_animation_for_state(current_state)


func _physics_process(delta: float) -> void:
	if current_state == State.DEFEATED:
		return

	# The arena spawns Tolo on the frame the player steps in, but a unit test or
	# a future cutscene may not, so keep looking rather than staying deaf.
	if _player == null or not is_instance_valid(_player):
		_connect_player()

	_tick_mimic_delay(delta)
	_tick_web_sense(delta)
	_tick_telegraph(delta)

	# Stagger and the wind-up are the two states that hold Tolo off the floor
	# entirely — a freeze the player can knock him out of is not a telegraph.
	if current_state != State.STAGGERED and current_state != State.TELEGRAPH:
		if not is_on_floor():
			velocity.y += gravity * delta
		else:
			velocity.y = 0.0

	match current_state:
		State.IDLE:
			_process_idle(delta)
		State.MIMIC:
			_process_mimic(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.CHARGE:
			_process_charge(delta)
		State.STAGGERED:
			_process_staggered(delta)

	move_and_slide()

	# Read after the move, not before: is_on_wall() describes the collision that
	# just happened, which is the one the charge actually ran into.
	if current_state == State.CHARGE and is_on_wall():
		_end_charge()

	_update_visuals()


# ── FSM State Processors ──────────────────────────────────

func _process_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, mimic_speed * 4.0 * delta)


func _process_mimic(delta: float) -> void:
	var braking: float = mimic_speed * 4.0 * delta

	if _player == null or not is_instance_valid(_player):
		velocity.x = move_toward(velocity.x, 0.0, braking)
		return

	# Tolo walks only when the state he is copying walked. IDLE, JUMP, DASH and
	# WALL_CRAWL he simply holds through — this is a delayed echo of Anansi, not
	# a pursuit, and a Tolo that tracked him through every state would give away
	# which of the three was real.
	if mimicked_state != AnansiSpider.State.RUN:
		velocity.x = move_toward(velocity.x, 0.0, braking)
		return

	var dx: float = _player.global_position.x - global_position.x
	if absf(dx) < MIMIC_DEADZONE:
		velocity.x = move_toward(velocity.x, 0.0, braking)
		return

	facing_direction = signf(dx)
	velocity.x = facing_direction * mimic_speed


func _process_staggered(_delta: float) -> void:
	velocity = Vector2.ZERO


# ── State Transitions ─────────────────────────────────────

func _transition_to(new_state: State) -> void:
	if current_state == new_state:
		return

	var old_state: State = current_state
	current_state = new_state
	state_changed.emit(old_state, new_state)

	# A snare or a wind-up has to bite on the frame it lands, not coast a frame
	# first — the state processors would only zero this on the next tick.
	if current_state == State.STAGGERED or current_state == State.TELEGRAPH:
		velocity = Vector2.ZERO

	# Leaving the wind-up puts the glow out, whichever way he left it — into the
	# charge, into a snare, or into death. Zeroing the timer here is what keeps
	# "timer > 0" meaning "he is winding up"; a snare mid-telegraph would
	# otherwise leave it running.
	if old_state == State.TELEGRAPH:
		_telegraph_timer = 0.0
		_set_telegraph_visuals(false, 0.0)

	_play_animation_for_state(current_state)


# ── Mimicry ───────────────────────────────────────────────

## Anansi moved. Don't react yet — GDD §6 puts the delay between his state and
## Tolo's at 0.4s, and the delay is the entire tell.
func _on_player_state_changed(_old_state: int, new_state: int) -> void:
	if current_state == State.DEFEATED:
		return

	# DASH is the one state Tolo cannot echo — GDD §6 replaces the mimicry with a
	# charge, announced by the wind-up instead of by a delay.
	if new_state == AnansiSpider.State.DASH:
		_start_telegraph()
		return

	_pending_mimic_state = new_state
	_mimic_timer = mimic_delay


## Counts Anansi's change down to the moment Tolo catches up with it. Exposed
## rather than folded into _physics_process so a test can step it directly, the
## same way the Bell-Stalker suite drives _process_alert().
func _tick_mimic_delay(delta: float) -> void:
	if _mimic_timer <= 0.0:
		return
	_mimic_timer -= delta
	if _mimic_timer <= 0.0:
		_mimic_timer = 0.0
		_commit_mimic()


func _commit_mimic() -> void:
	if current_state == State.DEFEATED:
		return
	mimicked_state = _pending_mimic_state

	# A charge is a commitment. Without this, Anansi's very next state change —
	# which landing from the dash guarantees — would cancel the attack he just
	# spent 0.5s telegraphing. mimicked_state still advances, so Tolo resumes
	# echoing the freshest state the moment the charge ends.
	if current_state == State.TELEGRAPH or current_state == State.CHARGE:
		return

	_transition_to(State.MIMIC)


# ── Telegraph & Charge ────────────────────────────────────

## Anansi dashed. Lock where he stood *now* — the charge is aimed at the ground
## he left, not the ground he is on when it lands, or it could never be dodged
## (GDD §6). Everything else about the wind-up is deliberately loud, because the
## dodge has to be readable inside telegraph_duration.
func _start_telegraph() -> void:
	charge_target = _player.global_position if _has_player() else global_position

	# Face the lock during the wind-up, the way BellStalker's alert turns on its
	# charge target. Doing it here is what lets _process_charge() treat "the
	# target is behind me" as overshoot rather than as a direction to reverse.
	if not is_equal_approx(charge_target.x, global_position.x):
		facing_direction = signf(charge_target.x - global_position.x)

	# DASH is deliberately never queued for mimicry — a charge announced 0.4s
	# late would be a charge with no warning at all.
	_mimic_timer = 0.0
	_charge_has_hit = false
	_telegraph_timer = telegraph_duration

	_transition_to(State.TELEGRAPH)
	_set_telegraph_visuals(true, telegraph_duration)


## Counts the wind-up down. Exposed rather than folded into _physics_process so a
## test can step it directly, the same way _tick_mimic_delay() is.
func _tick_telegraph(delta: float) -> void:
	if _telegraph_timer <= 0.0:
		return
	_telegraph_timer -= delta
	if _telegraph_timer <= 0.0:
		_telegraph_timer = 0.0
		# Guarded, not assumed: a snare during the wind-up leaves the timer
		# running, and it must not haul him out of STAGGERED and into a charge.
		if current_state == State.TELEGRAPH:
			_transition_to(State.CHARGE)


func _process_telegraph(_delta: float) -> void:
	velocity = Vector2.ZERO


func _process_charge(_delta: float) -> void:
	var dx: float = charge_target.x - global_position.x

	# Arrived, or past it. signf(dx) != facing means the target is now behind
	# him — at charge_speed a single slow frame can clear the deadzone, and
	# without this he would turn and oscillate across the target forever.
	if absf(dx) <= CHARGE_DEADZONE or signf(dx) != facing_direction:
		_end_charge()
		return

	# Horizontal only: Tolo is a grounded boss, and a charge that left the floor
	# would be a different move with a different dodge. BellStalker's is x-only
	# for the same reason.
	velocity.x = facing_direction * charge_speed


## The charge is spent — into a wall, onto the target, or through Anansi. He goes
## back to echoing, which is the state the fight resets to between charges.
func _end_charge() -> void:
	if current_state != State.CHARGE:
		return
	velocity = Vector2.ZERO
	_transition_to(State.MIMIC if _has_player() else State.IDLE)


## The ChargeHitBox is deliberately wider than Tolo's own body, so a charge reads
## as a hit on the frame it reaches Anansi rather than on the frame the two
## bodies have already shoved each other apart and tripped is_on_wall().
func _on_charge_hit_box_body_entered(body: Node2D) -> void:
	if current_state != State.CHARGE or _charge_has_hit:
		return
	if not body.is_in_group("player"):
		return

	# One mask per charge, however long the bodies stay overlapping: GDD §6's
	# charge is a commitment with a single outcome, not a contact hazard that
	# drains a mask per frame of contact.
	_charge_has_hit = true
	GameState.take_damage(CHARGE_DAMAGE)
	_end_charge()


## GDD §6's warning: the silhouette shakes and a #7A2E24 glow comes up over the
## wind-up. Every copy runs the identical tell, so the glow is not a tell at all
## — Web Sense is still the only thing that says which of the three is real.
func _set_telegraph_visuals(active: bool, duration: float) -> void:
	_kill_tween(_telegraph_tween)
	_kill_tween(_shake_tween)

	if charge_light != null:
		charge_light.color = TELEGRAPH_COLOR
		charge_light.energy = 0.0
		charge_light.enabled = active
		if active:
			_telegraph_tween = create_tween()
			_telegraph_tween.tween_property(charge_light, "energy", TELEGRAPH_ENERGY, duration)

	if body_visual != null:
		body_visual.position.x = 0.0
		if active:
			_shake_tween = _make_shake_tween(body_visual, duration)

	for copy: Node2D in _copies:
		if not is_instance_valid(copy):
			continue
		if active and copy.has_method("play_telegraph"):
			copy.call("play_telegraph", duration)
		elif copy.has_method("stop_telegraph"):
			copy.call("stop_telegraph")


## The bell-shake: the silhouette rattling in place for the length of the
## wind-up, returning to centre exactly as the charge starts.
func _make_shake_tween(target: ColorRect, duration: float) -> Tween:
	var tween: Tween = create_tween()
	var interval: float = duration / float(TELEGRAPH_SHAKE_STEPS + 1)
	for step: int in TELEGRAPH_SHAKE_STEPS:
		var offset: float = -TELEGRAPH_SHAKE if step % 2 == 0 else TELEGRAPH_SHAKE
		tween.tween_property(target, "position:x", offset, interval)
	tween.tween_property(target, "position:x", 0.0, interval)
	return tween


func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


# ── Copies ────────────────────────────────────────────────

func _spawn_copies() -> void:
	if copy_scene == null:
		push_warning("Tolo: no copy_scene assigned — the fight will have no illusions.")
		return

	var offsets: Array[float] = _copy_offsets()
	for i: int in offsets.size():
		var copy: Node2D = copy_scene.instantiate() as Node2D
		if copy == null:
			continue
		copy.name = "ToloCopy%d" % (i + 1)
		# Positioned before it enters the tree so its HurtBox never registers a
		# single frame of physics sitting on top of the real Tolo.
		copy.position = Vector2(offsets[i], 0.0)
		add_child(copy)
		_copies.append(copy)

		if copy.has_signal("bell_ring_hit"):
			copy.connect("bell_ring_hit", _on_copy_bell_ring_hit)


## One copy either side at the same distance out, that distance rolled once
## inside [copy_offset_min, copy_offset_max] — GDD §6's ±80–120px.
func _copy_offsets() -> Array[float]:
	var lo: float = minf(copy_offset_min, copy_offset_max)
	var hi: float = maxf(copy_offset_min, copy_offset_max)
	var spread: float = randf_range(lo, hi)

	var offsets: Array[float] = []
	for i: int in COPY_COUNT:
		offsets.append(-spread if i % 2 == 0 else spread)
	return offsets


## The live illusions, in spawn order. Empty once Tolo falls.
func get_copies() -> Array[Node2D]:
	return _copies.duplicate()


func _free_copies() -> void:
	for copy: Node2D in _copies:
		if is_instance_valid(copy):
			copy.queue_free()
	_copies.clear()


func _on_copy_bell_ring_hit() -> void:
	bell_ring_hit.emit()


# ── Web Sense ─────────────────────────────────────────────

func _on_web_sense_activated(duration: float) -> void:
	if current_state == State.DEFEATED:
		return
	_set_revealed(true)
	_web_sense_timer = duration


## Counts the reveal back down. Exposed for the same reason as _tick_mimic_delay.
func _tick_web_sense(delta: float) -> void:
	if _web_sense_timer <= 0.0:
		return
	_web_sense_timer -= delta
	if _web_sense_timer <= 0.0:
		_web_sense_timer = 0.0
		_set_revealed(false)


## Outlines the real Tolo in reveal gold and takes the copies out of the fight
## for as long as the sense lasts (GDD §6, Art Bible §4.4).
func _set_revealed(revealed: bool) -> void:
	if sense_outline != null:
		sense_outline.color = reveal_color
		sense_outline.visible = revealed

	for copy: Node2D in _copies:
		if is_instance_valid(copy) and copy.has_method("set_revealed"):
			copy.call("set_revealed", revealed)


# ── Player Wiring ─────────────────────────────────────────

func _connect_player() -> void:
	var found: Node = get_tree().get_first_node_in_group("player")
	if found is Node2D:
		_player = found as Node2D
	if _player == null:
		return

	# has_signal() rather than a hard type: the arena guarantees an AnansiSpider,
	# but a test may drop in anything wearing the group.
	if not _player.has_signal("state_changed"):
		push_warning("Tolo: player has no 'state_changed' — mimicry disabled.")
	else:
		_try_connect("state_changed", Callable(self, "_on_player_state_changed"))

	if not _player.has_signal("web_sense_activated"):
		push_warning("Tolo: player has no 'web_sense_activated' — the reveal is disabled.")
	else:
		_try_connect("web_sense_activated", Callable(self, "_on_web_sense_activated"))


func _try_connect(signal_name: String, callable: Callable) -> void:
	if _player == null or not _player.has_signal(signal_name):
		return
	if not _player.is_connected(signal_name, callable):
		_player.connect(signal_name, callable)


func _has_player() -> bool:
	return _player != null and is_instance_valid(_player)


# ── Visuals ───────────────────────────────────────────────

func _update_visuals() -> void:
	if animated_sprite != null:
		animated_sprite.flip_h = (facing_direction < 0.0)


func _play_animation_for_state(state: State) -> void:
	# Tolo has no art yet — the #4A3A26 ColorRect carries his silhouette. This
	# guards the empty SpriteFrames the same way BellStalker guards its own, so
	# dropping in a sprite sheet later is the only change needed.
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return

	var wanted: StringName = &""
	match state:
		State.IDLE:
			wanted = &"idle"
		State.MIMIC:
			wanted = &"mimic"
		State.TELEGRAPH:
			wanted = &"telegraph"
		State.CHARGE:
			wanted = &"charge"
		State.STAGGERED:
			wanted = &"staggered"
		State.DEFEATED:
			wanted = &"defeated"

	if wanted != &"" and animated_sprite.sprite_frames.has_animation(wanted):
		animated_sprite.play(wanted)


# ── Public API: Combat & Snare ────────────────────────────

## Called by Silk Snare: freeze movement for duration seconds, then resume.
func apply_snare(duration: float) -> void:
	if current_state == State.DEFEATED:
		return

	# Re-snaring while already staggered only refreshes the timer — the state to
	# come back to is the one captured on the first snare, not STAGGERED itself.
	if current_state != State.STAGGERED:
		_pre_stagger_state = State.MIMIC if _has_player() else State.IDLE
		_transition_to(State.STAGGERED)

	snare_applied.emit(duration)

	_snare_token += 1
	var current_token: int = _snare_token

	var timer: SceneTreeTimer = get_tree().create_timer(duration)
	timer.timeout.connect(func() -> void:
		if _snare_token == current_token and current_state == State.STAGGERED:
			_transition_to(_pre_stagger_state)
	)


## Called by Silk Bite and attacks. Returns the damage taken — always the full
## amount, since only the real Tolo is reachable here at all.
func on_hit(damage: int) -> int:
	if current_state == State.DEFEATED:
		return 0

	health -= damage
	enemy_damaged.emit(damage, health)

	if health <= 0:
		_defeat()

	return damage


## Compatibility alias for generic damage callers.
func take_damage(damage: int) -> int:
	return on_hit(damage)


## Health hit zero: the echoes go out with him and the arena is told, in that
## order — the gate opens on the same frame the boss stops existing.
func _defeat() -> void:
	if current_state == State.DEFEATED:
		return

	health = 0
	_transition_to(State.DEFEATED)
	_free_copies()
	tolo_defeated.emit()
	queue_free()
