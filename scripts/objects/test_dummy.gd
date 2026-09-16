class_name TestDummy
extends Area2D
## Target dummy for testing combat interactions (Silk Bite, Silk Snare).
##
## Attach to an Area2D with a CollisionShape2D.

signal dummy_hit(damage: int)
signal dummy_snared(duration: float)

@export_group("Visuals")
@export var default_color: Color = Color.WHITE
@export var flash_color: Color = Color(1.0, 0.2, 0.2, 1.0)
@export var snare_color: Color = Color(0.2, 0.8, 1.0, 1.0)
@export var flash_duration: float = 0.15

var is_snared: bool = false
var _snare_timer: float = 0.0
var _flash_tween: Tween = null


func _ready() -> void:
	modulate = default_color
	# Default to layer 3 (bitmask 4) if not explicitly set, matching Anansi's HitboxArea mask
	if collision_layer == 1:
		collision_layer = 4
	monitorable = true


func _process(delta: float) -> void:
	if is_snared:
		_snare_timer -= delta
		if _snare_timer <= 0.0:
			_revert_snare()


## Struck by melee / attacks: prints a message and flashes red.
func on_hit(damage: int) -> void:
	print("Test Dummy hit for %d damage!" % damage)
	dummy_hit.emit(damage)
	_flash_red()


## Struck by snare: prints 'Dummy Snared!' and turns cyan/blue for the duration.
func apply_snare(duration: float = 3.0) -> void:
	print("Dummy Snared!")
	is_snared = true
	_snare_timer = duration
	dummy_snared.emit(duration)

	# If not currently mid-flash, immediately apply snare color
	if _flash_tween == null or not _flash_tween.is_running():
		modulate = snare_color


## Alias for compatibility with generic damage callers.
func take_damage(damage: int) -> void:
	on_hit(damage)


func _flash_red() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()

	modulate = flash_color
	_flash_tween = create_tween()
	var target_color: Color = snare_color if is_snared else default_color
	_flash_tween.tween_property(self, "modulate", target_color, flash_duration)


func _revert_snare() -> void:
	is_snared = false
	_snare_timer = 0.0
	if _flash_tween == null or not _flash_tween.is_running():
		modulate = default_color
	print("Dummy snare expired.")
