class_name Hud
extends CanvasLayer
## Heads-Up Display (HUD) for Anansi and the Hollow of the Biloko.
##
## Displays health masks, spirit pool, collected story threads, trickster gambit meter,
## and web sense cooldown.
##
## Subscribes to GameState autoload signals and connects to the player node (group "player").

# ── Node References ───────────────────────────────────────
@export_group("Node References")
@export var health_mask_1: TextureRect
@export var health_mask_2: TextureRect
@export var health_mask_3: TextureRect
@export var spirit_bar: TextureProgressBar
@export var story_threads_counter: Label
@export var gambit_meter: TextureProgressBar
@export var web_sense_cooldown: TextureProgressBar

# ── Export: Health Masks ──────────────────────────────────
@export_group("Health Masks")
@export var max_health_masks: int = 3

# ── Export: Spirit ────────────────────────────────────────
@export_group("Spirit Bar")
@export var spirit_min_value: float = 0.0
@export var spirit_max_value: float = 100.0

# ── Export: Story Threads ─────────────────────────────────
@export_group("Story Threads")
@export var total_threads_count: int = 12
@export var threads_text_format: String = "Threads: %d/12"

# ── Export: Gambit Meter ──────────────────────────────────
@export_group("Gambit Meter")
@export var gambit_min_value: float = 0.0
@export var gambit_max_value: float = 100.0

# ── Export: Web Sense Cooldown ────────────────────
@export_group("Web Sense Cooldown")
@export var web_sense_min_value: float = 0.0
@export var web_sense_max_value: float = 100.0
@export var player_group_name: StringName = &"player"

# ── Internals ─────────────────────────────────────────────
var _web_sense_tween: Tween
var _masks: Array[TextureRect] = []


# ── Engine Callbacks ──────────────────────────────────────

func _ready() -> void:
	layer = 10
	_resolve_nodes()
	_init_ui_ranges()
	_connect_game_state()
	_connect_player_node()


# ── Initialization ────────────────────────────────────────

func _resolve_nodes() -> void:
	if health_mask_1 == null:
		health_mask_1 = get_node_or_null("HealthMasks/HealthMask_1") as TextureRect
	if health_mask_2 == null:
		health_mask_2 = get_node_or_null("HealthMasks/HealthMask_2") as TextureRect
	if health_mask_3 == null:
		health_mask_3 = get_node_or_null("HealthMasks/HealthMask_3") as TextureRect

	_masks = [health_mask_1, health_mask_2, health_mask_3]

	if spirit_bar == null:
		spirit_bar = get_node_or_null("SpiritBar") as TextureProgressBar
	if story_threads_counter == null:
		story_threads_counter = get_node_or_null("StoryThreadsCounter") as Label
	if gambit_meter == null:
		gambit_meter = get_node_or_null("GambitMeter") as TextureProgressBar
	if web_sense_cooldown == null:
		web_sense_cooldown = get_node_or_null("WebSenseCooldown") as TextureProgressBar


func _init_ui_ranges() -> void:
	if spirit_bar != null:
		spirit_bar.min_value = spirit_min_value
		spirit_bar.max_value = spirit_max_value
	if gambit_meter != null:
		gambit_meter.min_value = gambit_min_value
		gambit_meter.max_value = gambit_max_value
	if web_sense_cooldown != null:
		web_sense_cooldown.min_value = web_sense_min_value
		web_sense_cooldown.max_value = web_sense_max_value
		web_sense_cooldown.value = web_sense_min_value


func _connect_game_state() -> void:
	var game_state_node: Node = get_node_or_null("/root/GameState")
	if game_state_node == null and Engine.has_singleton("GameState"):
		game_state_node = Engine.get_singleton("GameState")

	if game_state_node != null:
		if game_state_node.has_signal("health_changed") and not game_state_node.health_changed.is_connected(_on_health_changed):
			game_state_node.health_changed.connect(_on_health_changed)
		if game_state_node.has_signal("spirit_changed") and not game_state_node.spirit_changed.is_connected(_on_spirit_changed):
			game_state_node.spirit_changed.connect(_on_spirit_changed)
		if game_state_node.has_signal("story_threads_changed") and not game_state_node.story_threads_changed.is_connected(_on_story_threads_changed):
			game_state_node.story_threads_changed.connect(_on_story_threads_changed)
		if game_state_node.has_signal("gambit_filled") and not game_state_node.gambit_filled.is_connected(_on_gambit_filled):
			game_state_node.gambit_filled.connect(_on_gambit_filled)

		# Sync with current GameState
		if "health" in game_state_node:
			_on_health_changed(game_state_node.health)
		if "spirit" in game_state_node:
			_on_spirit_changed(game_state_node.spirit)
		if "story_threads" in game_state_node:
			_on_story_threads_changed(game_state_node.story_threads)
		if "gambit" in game_state_node:
			_on_gambit_filled(game_state_node.gambit)


func _connect_player_node() -> void:
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
	var players: Array[Node] = get_tree().get_nodes_in_group(player_group_name)
	if not players.is_empty():
		_connect_player(players[0])


func _on_node_added(node: Node) -> void:
	if node.is_in_group(player_group_name):
		_connect_player(node)


func _connect_player(player: Node) -> void:
	if player.has_signal("web_sense_activated"):
		if not player.is_connected("web_sense_activated", Callable(self, "_on_web_sense_activated")):
			player.connect("web_sense_activated", Callable(self, "_on_web_sense_activated"))


# ── Signal Handlers ───────────────────────────────────────

## Hide masks above new_health value.
## e.g. Health 3 -> Mask 1, 2, 3 visible.
##      Health 2 -> Mask 1, 2 visible; Mask 3 hidden.
##      Health 1 -> Mask 1 visible; Mask 2, 3 hidden.
##      Health 0 -> all hidden.
func _on_health_changed(new_health: int) -> void:
	for i in range(_masks.size()):
		var mask: TextureRect = _masks[i]
		if mask != null:
			# Masks are 1-indexed (index 0 is mask 1)
			mask.visible = (i < new_health)


func _on_spirit_changed(new_spirit: float) -> void:
	if spirit_bar != null:
		spirit_bar.value = new_spirit


func _on_story_threads_changed(new_count: int) -> void:
	if story_threads_counter != null:
		story_threads_counter.text = threads_text_format % new_count


func _on_gambit_filled(new_value: float) -> void:
	if gambit_meter != null:
		gambit_meter.value = new_value


## On web_sense_activated(duration): fill bar from 0 to 100 over duration
## seconds using a Tween, then reset to 0.
func _on_web_sense_activated(duration: float) -> void:
	if web_sense_cooldown == null:
		return

	if _web_sense_tween != null and _web_sense_tween.is_valid():
		_web_sense_tween.kill()

	if duration <= 0.0:
		web_sense_cooldown.value = web_sense_min_value
		return

	web_sense_cooldown.value = web_sense_min_value
	_web_sense_tween = create_tween()
	_web_sense_tween.tween_property(web_sense_cooldown, "value", web_sense_max_value, duration)
	_web_sense_tween.tween_callback(func() -> void:
		if web_sense_cooldown != null:
			web_sense_cooldown.value = web_sense_min_value
	)
