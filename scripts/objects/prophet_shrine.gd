class_name ProphetShrine
extends Area2D
## Proverb Shrine object offering Akan narrative choices and permanent player buffs.
##
## When Anansi enters the shrine area, opens a CanvasLayer popup with the proverb
## and three choices (Gold / Shadow / Silver). Making a choice logs a thread to
## ChoiceLedger, applies a permanent stat buff to GameState, emits `shrine_used`,
## and disables the shrine permanently.

# ── Signals ───────────────────────────────────────────────
signal shrine_used(choice_type: String)

# ── Constants ─────────────────────────────────────────────
const DEFAULT_PROVERB: String = "The spider who owns the story owns the world."

# ── Export: Buffs (AGENTS.md: No magic numbers) ───────────
@export_group("Buffs")
## Health mask increase for Gold choice.
@export var gold_health_buff: int = 1
## Spirit regen rate increase (units/sec) for Shadow choice.
@export var shadow_regen_buff: float = 1.0
## Max spirit pool increase for Silver choice.
@export var silver_spirit_buff: float = 10.0

@export_group("Text")
## Akan-inspired proverb displayed at the shrine.
@export var proverb_text: String = DEFAULT_PROVERB

# ── Runtime State ─────────────────────────────────────────
var is_used: bool = false

# ── Node References ───────────────────────────────────────
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var proverb_label: Label = $ProverbLabel
@onready var popup_layer: CanvasLayer = $ShrinePopup
@onready var btn_claim: Button = $ShrinePopup/Dimmer/Panel/VBoxContainer/ChoicesContainer/BtnClaim
@onready var btn_take: Button = $ShrinePopup/Dimmer/Panel/VBoxContainer/ChoicesContainer/BtnTake
@onready var btn_share: Button = $ShrinePopup/Dimmer/Panel/VBoxContainer/ChoicesContainer/BtnShare


# ── Engine Callbacks ──────────────────────────────────────

func _ready() -> void:
	_resolve_nodes()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	if proverb_label != null:
		proverb_label.text = proverb_text

	if popup_layer != null:
		popup_layer.hide()

	_connect_buttons()


# ── Node Resolution & Setup ───────────────────────────────

func _resolve_nodes() -> void:
	if collision_shape == null:
		collision_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if proverb_label == null:
		proverb_label = get_node_or_null("ProverbLabel") as Label
		if proverb_label == null:
			proverb_label = find_child("*Label*", true, false) as Label
	if popup_layer == null:
		popup_layer = get_node_or_null("ShrinePopup") as CanvasLayer
		if popup_layer == null:
			popup_layer = find_child("ShrinePopup", true, false) as CanvasLayer

	if popup_layer != null:
		if btn_claim == null:
			btn_claim = popup_layer.find_child("BtnClaim", true, false) as Button
		if btn_take == null:
			btn_take = popup_layer.find_child("BtnTake", true, false) as Button
		if btn_share == null:
			btn_share = popup_layer.find_child("BtnShare", true, false) as Button


func _connect_buttons() -> void:
	if btn_claim != null and not btn_claim.pressed.is_connected(_on_claim_pressed):
		btn_claim.pressed.connect(_on_claim_pressed)
	if btn_take != null and not btn_take.pressed.is_connected(_on_take_pressed):
		btn_take.pressed.connect(_on_take_pressed)
	if btn_share != null and not btn_share.pressed.is_connected(_on_share_pressed):
		btn_share.pressed.connect(_on_share_pressed)

	# DEBUG: a null button here means the choice can never be pressed at all.
	print("[SHRINE-DBG] wiring: BtnClaim=%s BtnTake=%s BtnShare=%s" % [
		_debug_btn_state(btn_claim, _on_claim_pressed),
		_debug_btn_state(btn_take, _on_take_pressed),
		_debug_btn_state(btn_share, _on_share_pressed),
	])


## DEBUG helper: describes whether a choice button was found and wired up.
func _debug_btn_state(btn: Button, handler: Callable) -> String:
	if btn == null:
		return "<NULL-NOT-FOUND>"
	return "ok/connected=%s" % btn.pressed.is_connected(handler)


## DEBUG helper: the GameState fields a choice is *supposed* to move, and by how
## much. Reading a five-field before/after dump to spot the one field that should
## have moved is how a copy-paste bug between match arms survives a debug session.
func _expected_buffs(choice_type: String) -> Dictionary:
	match choice_type:
		"gold":
			return {"max_health": float(gold_health_buff), "health": float(gold_health_buff)}
		"shadow":
			return {"spirit_regen_rate": shadow_regen_buff}
		"silver":
			return {"max_spirit": silver_spirit_buff, "spirit": silver_spirit_buff}
	return {}


## DEBUG helper: every GameState field select_choice() can touch, or -1 when the
## singleton failed to resolve.
func _snapshot(game_state: Node, choice_ledger: Node) -> Dictionary:
	return {
		"max_health": game_state.max_health if game_state != null else -1,
		"health": game_state.health if game_state != null else -1,
		"spirit_regen_rate": game_state.spirit_regen_rate if game_state != null else -1.0,
		"max_spirit": game_state.max_spirit if game_state != null else -1.0,
		"spirit": game_state.spirit if game_state != null else -1.0,
		"threads": choice_ledger.get_total_threads() if choice_ledger != null else -1,
	}


## DEBUG helper: per-type thread counts. A total alone cannot show that a "gold"
## choice moved the shadow counter.
func _thread_counts(choice_ledger: Node) -> Dictionary:
	if choice_ledger == null:
		return {"gold": -1, "shadow": -1, "silver": -1, "total": -1}
	return {
		"gold": choice_ledger.get_thread_count("gold"),
		"shadow": choice_ledger.get_thread_count("shadow"),
		"silver": choice_ledger.get_thread_count("silver"),
		"total": choice_ledger.get_total_threads(),
	}


# ── Player Detection & Popup ──────────────────────────────

func _on_body_entered(body: Node2D) -> void:
	if is_used:
		return
	if body.is_in_group("player"):
		show_popup()


## Displays the choice popup and focuses the first button.
func show_popup() -> void:
	if is_used:
		return
	if popup_layer != null:
		popup_layer.show()
		if btn_claim != null:
			btn_claim.grab_focus()


## Hides the choice popup.
func hide_popup() -> void:
	if popup_layer != null:
		popup_layer.hide()


# ── Choice Handling ───────────────────────────────────────

## Processes the selected choice ("gold", "shadow", or "silver").
func select_choice(choice_type: String) -> void:
	print("[SHRINE-DBG] STEP 1 select_choice('%s') entered — is_used=%s" % [choice_type, is_used])
	if is_used:
		print("[SHRINE-DBG] ABORT: shrine already used, choice ignored")
		return
	is_used = true

	hide_popup()

	var game_state: Node = _get_game_state()
	var choice_ledger: Node = _get_choice_ledger()

	# DEBUG: both singletons must resolve or the buff/ledger steps silently no-op.
	print("[SHRINE-DBG] STEP 2 singletons: GameState=%s ChoiceLedger=%s" % [
		"found" if game_state != null else "<NULL>",
		"found" if choice_ledger != null else "<NULL>",
	])

	# DEBUG: snapshot before, so the after-print shows a real delta rather than
	# just an absolute value we'd have to eyeball against a default.
	var before: Dictionary = _snapshot(game_state, choice_ledger)
	var threads_before: Dictionary = _thread_counts(choice_ledger)

	# DEBUG: ChoiceLedger raises thread_added from inside add_choice(). A counter
	# delta alone cannot distinguish "add_choice() ran" from "something else moved
	# the counter", so listen at the source and report what the ledger itself says.
	var ledger_events: Array[String] = []
	var on_thread_added: Callable = func(t: String, total: int) -> void:
		ledger_events.append("thread_added('%s', new_total=%d)" % [t, total])
	if choice_ledger != null:
		choice_ledger.connect("thread_added", on_thread_added, CONNECT_ONE_SHOT)

	match choice_type:
		"gold":
			if game_state != null:
				game_state.max_health += gold_health_buff
				game_state.health += gold_health_buff
			if choice_ledger != null:
				print("[SHRINE-DBG] STEP 3 calling ChoiceLedger.add_choice(\"gold\")")
				choice_ledger.add_choice("gold")
		"shadow":
			if game_state != null:
				game_state.spirit_regen_rate += shadow_regen_buff
			if choice_ledger != null:
				print("[SHRINE-DBG] STEP 3 calling ChoiceLedger.add_choice(\"shadow\")")
				choice_ledger.add_choice("shadow")
		"silver":
			if game_state != null:
				game_state.max_spirit += silver_spirit_buff
				game_state.spirit += silver_spirit_buff
			if choice_ledger != null:
				print("[SHRINE-DBG] STEP 3 calling ChoiceLedger.add_choice(\"silver\")")
				choice_ledger.add_choice("silver")
		_:
			push_error("ProphetShrine: Invalid choice type '%s'." % choice_type)

	# DEBUG: proves add_choice() actually ran — the signal fires from inside it.
	print("[SHRINE-DBG] STEP 3 add_choice -> %s" % (
		"NO thread_added RECEIVED — add_choice() did not run" if ledger_events.is_empty()
		else str(ledger_events)
	))
	var threads_after: Dictionary = _thread_counts(choice_ledger)
	print("[SHRINE-DBG] STEP 3 ledger: gold %d->%d | shadow %d->%d | silver %d->%d | total %d->%d" % [
		threads_before["gold"], threads_after["gold"],
		threads_before["shadow"], threads_after["shadow"],
		threads_before["silver"], threads_after["silver"],
		threads_before["total"], threads_after["total"],
	])

	# DEBUG: check the fields this choice should have moved, and say so outright.
	# A verdict per field is the point: the old dump printed all five whether or
	# not they were supposed to change, so a wrong buff sat inside the noise.
	var after: Dictionary = _snapshot(game_state, choice_ledger)
	var expected: Dictionary = _expected_buffs(choice_type)
	if expected.is_empty():
		print("[SHRINE-DBG] STEP 4 no buff expected for choice '%s'" % choice_type)
	for field: String in expected:
		var delta: float = float(after[field]) - float(before[field])
		print("[SHRINE-DBG] STEP 4 buff GameState.%s: %.1f -> %.1f (delta %.1f, expected %.1f) %s" % [
			field,
			float(before[field]),
			float(after[field]),
			delta,
			float(expected[field]),
			"APPLIED" if is_equal_approx(delta, float(expected[field])) else "WRONG OR MISSING",
		])

	# Disable the Area2D permanently so it cannot be triggered again
	monitoring = false
	monitorable = false
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)

	print("[SHRINE-DBG] STEP 5 emitting shrine_used('%s') — popup visible=%s" % [
		choice_type,
		popup_layer.visible if popup_layer != null else false,
	])
	shrine_used.emit(choice_type)


func _on_claim_pressed() -> void:
	print("[SHRINE-DBG] BtnClaim.pressed fired -> gold")
	select_choice("gold")


func _on_take_pressed() -> void:
	print("[SHRINE-DBG] BtnTake.pressed fired -> shadow")
	select_choice("shadow")


func _on_share_pressed() -> void:
	print("[SHRINE-DBG] BtnShare.pressed fired -> silver")
	select_choice("silver")


# ── Singleton Resolvers ───────────────────────────────────

func _get_game_state() -> Node:
	if get_node_or_null("/root/GameState") != null:
		return get_node_or_null("/root/GameState")
	if Engine.has_singleton("GameState"):
		return Engine.get_singleton("GameState")
	return null


func _get_choice_ledger() -> Node:
	if get_node_or_null("/root/ChoiceLedger") != null:
		return get_node_or_null("/root/ChoiceLedger")
	if Engine.has_singleton("ChoiceLedger"):
		return Engine.get_singleton("ChoiceLedger")
	return null
