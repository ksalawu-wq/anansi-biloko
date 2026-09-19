extends Node
## Autoload singleton — handles scene lifecycle and player spawning.
##
## Automatically detects when a new scene loads. If the scene contains a Marker2D
## named "PlayerSpawn", instances "res://scenes/characters/anansi.tscn" at that
## position and adds it to group "player".

# ── Signals ───────────────────────────────────────────────
signal scene_loaded(scene: Node)
signal player_spawned(player: Node2D)

# ── Constants ─────────────────────────────────────────────
const PLAYER_SCENE_PATH: String = "res://scenes/characters/anansi.tscn"
const PLAYER_GROUP: StringName = &"player"
const SPAWN_MARKER_NAME: String = "PlayerSpawn"

# ── Export / Configuration ────────────────────────────────
## PackedScene for player character Anansi.
@export var player_scene: PackedScene = preload(PLAYER_SCENE_PATH)

# ── Runtime state ─────────────────────────────────────────
## Active player reference in the current scene.
var current_player: Node2D = null

## Tracks the last processed scene to prevent duplicate spawns.
var _last_processed_scene: Node = null

## Spawn intent recorded by an ExitTrigger just before a transition: which
## marker to place the player at, and which way they should face. Consumed (and
## cleared) by the very next scene, so it can never leak into a later one.
var pending_spawn_marker: String = ""
var pending_spawn_facing: float = 0.0


# ── Engine callbacks ──────────────────────────────────────

func _ready() -> void:
	# Listen for new nodes added to the root viewport (scene transitions).
	get_tree().node_added.connect(_on_node_added)

	# Handle the initial scene loaded on game boot.
	_check_current_scene.call_deferred()


# ── Internal logic ────────────────────────────────────────

func _on_node_added(node: Node) -> void:
	# Only respond to direct children of root (i.e. top-level scenes), ignoring autoloads.
	if node.get_parent() == get_tree().root and node != self:
		if _is_autoload_or_system(node):
			return

		# Wait until the new scene hierarchy is fully initialized
		if not node.is_node_ready():
			await node.ready

		_handle_scene_loaded(node)


func _check_current_scene() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null:
		_handle_scene_loaded(scene)
	elif get_tree().root.get_child_count() > 0:
		# Fallback: inspect top-level nodes in root
		for child in get_tree().root.get_children():
			if child != self and not _is_autoload_or_system(child):
				_handle_scene_loaded(child)
				break


func _is_autoload_or_system(node: Node) -> bool:
	var system_names: PackedStringArray = [
		"GameState",
		"ChoiceLedger",
		"HUD",
		"SceneManager"
	]
	return node.name in system_names


func _handle_scene_loaded(scene: Node) -> void:
	if scene == null or not is_instance_valid(scene):
		return
	if _last_processed_scene == scene:
		return
	_last_processed_scene = scene

	scene_loaded.emit(scene)
	_spawn_player_if_spawn_point_exists(scene)


func _spawn_player_if_spawn_point_exists(scene: Node) -> void:
	# Consume the pending spawn intent first: it was recorded for *this* scene
	# by the ExitTrigger we just came through, and must not survive into the
	# next transition even if it finds no marker to land on.
	var wanted_marker: String = pending_spawn_marker
	var wanted_facing: float = pending_spawn_facing
	pending_spawn_marker = ""
	pending_spawn_facing = 0.0

	var spawn_marker: Marker2D = _find_player_spawn(scene, wanted_marker)
	if spawn_marker == null and wanted_marker != "":
		# Requested marker is missing (older scene, renamed node) — fall back to
		# the default rather than stranding the player with no spawn at all.
		push_warning("SceneManager: spawn marker '%s' not found in '%s'; falling back to '%s'."
			% [wanted_marker, scene.name, SPAWN_MARKER_NAME])
		spawn_marker = _find_player_spawn(scene, "")

	if spawn_marker == null:
		return

	# Prevent duplicate player instances in the scene
	var existing_player: Node2D = _find_existing_player(scene)
	if existing_player != null:
		current_player = existing_player
		return

	# Instance player
	if player_scene == null:
		player_scene = load(PLAYER_SCENE_PATH) as PackedScene
		if player_scene == null:
			push_error("SceneManager: Could not load player scene at '%s'." % PLAYER_SCENE_PATH)
			return

	var player_instance: Node2D = player_scene.instantiate() as Node2D
	if player_instance == null:
		push_error("SceneManager: Failed to instantiate player from '%s'." % PLAYER_SCENE_PATH)
		return

	# Ensure group membership
	if not player_instance.is_in_group(PLAYER_GROUP):
		player_instance.add_to_group(PLAYER_GROUP)

	# Place it at the spawn marker's global_position
	player_instance.position = spawn_marker.position
	scene.add_child(player_instance)
	player_instance.global_position = spawn_marker.global_position

	# Face the way the player was travelling: walking back out of a room should
	# not leave them staring at the wall they came in through.
	if not is_zero_approx(wanted_facing):
		if player_instance.get("facing_direction") != null:
			player_instance.set("facing_direction", signf(wanted_facing))
		else:
			push_warning("SceneManager: player scene has no 'facing_direction'; arrival facing ignored.")

	current_player = player_instance
	player_spawned.emit(player_instance)


## Resolves the marker to spawn at. `marker_name` empty falls back to the
## conventional "PlayerSpawn"; names match exactly, so a "PlayerSpawnRight"
## marker is never picked up by the default path.
func _find_player_spawn(scene: Node, marker_name: String = "") -> Marker2D:
	var wanted: String = marker_name if marker_name != "" else SPAWN_MARKER_NAME

	var direct: Node = scene.get_node_or_null(wanted)
	if direct is Marker2D:
		return direct as Marker2D

	var recursive: Node = scene.find_child(wanted, true, false)
	if recursive is Marker2D:
		return recursive as Marker2D

	return null


func _find_existing_player(scene: Node) -> Node2D:
	var players: Array[Node] = get_tree().get_nodes_in_group(PLAYER_GROUP)
	for p in players:
		if is_instance_valid(p) and (p == scene or scene.is_ancestor_of(p)):
			return p as Node2D
	return null


# ── Public API ────────────────────────────────────────────

## Transition to target scene file path safely.
func change_scene(scene_path: String) -> Error:
	return get_tree().change_scene_to_file(scene_path)


## Transition to `scene_path`, placing the player at `marker_name` on arrival
## rather than the default "PlayerSpawn". `facing` of 0.0 keeps the player's
## default; -1.0 faces left. Used by ExitTrigger so a reverse exit can drop the
## player at the destination's right edge, walking back the way they came.
func travel_to(scene_path: String, marker_name: String = "", facing: float = 0.0) -> Error:
	pending_spawn_marker = marker_name
	pending_spawn_facing = facing
	return get_tree().change_scene_to_file(scene_path)


## Transition to target PackedScene safely.
func change_scene_to_packed(packed_scene: PackedScene) -> Error:
	return get_tree().change_scene_to_packed(packed_scene)


## Returns the active player instance if present.
func get_player() -> Node2D:
	if current_player != null and is_instance_valid(current_player):
		return current_player
	var found: Node = get_tree().get_first_node_in_group(PLAYER_GROUP)
	if found is Node2D:
		current_player = found as Node2D
		return current_player
	return null
