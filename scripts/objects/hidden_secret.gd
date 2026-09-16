extends ColorRect

@export var reveal_color: Color = Color(0.9, 0.75, 0.2, 1.0) # Golden glow

func _ready() -> void:
	color = reveal_color
	modulate.a = 0.0 # Start fully invisible

	# Find player and connect to the web sense signal
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_signal("web_sense_activated"):
		player.web_sense_activated.connect(_on_web_sense_activated)

func _on_web_sense_activated(duration: float) -> void:
	var tween = create_tween()
	# Fade in fast, wait for duration, then fade out
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_interval(duration)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
