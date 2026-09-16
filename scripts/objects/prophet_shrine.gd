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
	if is_used:
		return
	is_used = true

	hide_popup()

	var game_state: Node = _get_game_state()
	var choice_ledger: Node = _get_choice_ledger()

	match choice_type:
		"gold":
			if game_state != null:
				game_state.max_health += gold_health_buff
				game_state.health += gold_health_buff
			if choice_ledger != null:
				choice_ledger.add_choice("gold")
		"shadow":
			if game_state != null:
				game_state.spirit_regen_rate += shadow_regen_buff
			if choice_ledger != null:
				choice_ledger.add_choice("shadow")
		"silver":
			if game_state != null:
				game_state.max_spirit += silver_spirit_buff
				game_state.spirit += silver_spirit_buff
			if choice_ledger != null:
				choice_ledger.add_choice("silver")
		_:
			push_error("ProphetShrine: Invalid choice type '%s'." % choice_type)

	# Disable the Area2D permanently so it cannot be triggered again
	monitoring = false
	monitorable = false
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)

	shrine_used.emit(choice_type)


func _on_claim_pressed() -> void:
	select_choice("gold")


func _on_take_pressed() -> void:
	select_choice("shadow")


func _on_share_pressed() -> void:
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
