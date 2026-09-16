class_name SilkProjectile
extends Area2D
## Silk Snare projectile that travels horizontally and snares targets.

@export var speed: float = 650.0

var direction: Vector2 = Vector2.RIGHT
var max_lifetime: float = 2.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

	var timer: SceneTreeTimer = get_tree().create_timer(max_lifetime)
	timer.timeout.connect(_on_lifetime_expired)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_area_entered(area: Area2D) -> void:
	if area == self:
		return
	if area.has_method("apply_snare"):
		area.apply_snare(3.0)
		queue_free()
		return
	if area.get_parent() and area.get_parent().has_method("apply_snare"):
		area.get_parent().apply_snare(3.0)
		queue_free()
		return


func _on_body_entered(body: Node2D) -> void:
	if body == self:
		return
	# Ignore player collision
	if body.is_in_group("player") or body.name == "Player" or body.name == "Anansi":
		return

	if body.has_method("apply_snare"):
		body.apply_snare(3.0)
		queue_free()
		return

	# Hit a solid wall / obstacle
	queue_free()


func _on_lifetime_expired() -> void:
	if is_inside_tree():
		queue_free()
