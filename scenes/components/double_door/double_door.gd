class_name DoubleDoor
extends Node3D

signal window_opened
signal window_closed

@export var window_node: Node3D
@export var interactable: Interactable
@export var audio_player: AudioStreamPlayer3D
@export var closed_x: float = -0.127
@export var open_x: float = -0.513
@export var animation_duration: float = 0.5

var is_open: bool = false
var tween: Tween


func _ready() -> void:
	if not window_node:
		window_node = get_node_or_null("SmallSlindingWindow")
	if not interactable:
		interactable = get_node_or_null("Interactable")
	if not audio_player:
		audio_player = get_node_or_null("AudioStreamPlayer3D")

	if window_node:
		window_node.position.x = closed_x

	if interactable:
		interactable.interaction_executed.connect(_on_interaction_executed)

	_update_prompt()


func _process(_delta: float) -> void:
	if interactable and interactable.player_looking:
		_update_prompt()


func _update_prompt() -> void:
	if not interactable:
		return

	if not is_open:
		interactable.prompt_message = "Abrir ventanilla"
	elif _can_charge():
		var amount: int = OrderManager.instance.get_scanned_total() if OrderManager.instance else 0
		interactable.prompt_message = "Cobrar $%d" % amount
	elif _can_deliver():
		interactable.prompt_message = "Entregar pedido"
	else:
		interactable.prompt_message = "Cerrar ventanilla"


func _can_charge() -> bool:
	if not is_open:
		return false
	var buyer: Buyer = _find_waiting_buyer()
	if not buyer or not buyer.is_waiting_order:
		return false
	if not OrderManager.instance:
		return false
	return OrderManager.instance.is_all_scanned() and not OrderManager.instance.is_paid


func _can_deliver() -> bool:
	if not is_open:
		return false
	var buyer: Buyer = _find_waiting_buyer()
	if not buyer or not buyer.is_waiting_order:
		return false
	if not OrderManager.instance:
		return false
	return OrderManager.instance.is_all_scanned() and OrderManager.instance.is_paid


func _find_waiting_buyer() -> Buyer:
	for node: Node in get_tree().get_nodes_in_group("buyer"):
		var buyer := node as Buyer
		if buyer and buyer.is_waiting_order:
			return buyer
	return null


func _on_interaction_executed(player: Node3D) -> void:
	if _can_charge():
		OrderManager.instance.collect_payment()
		if player and player.has_method("play_interact_sound"):
			player.call("play_interact_sound", 1.15)
		_update_prompt()
		return

	if _can_deliver():
		var buyer: Buyer = _find_waiting_buyer()
		if buyer:
			buyer.complete_order()
			return

	toggle_window()


func toggle_window() -> void:
	if tween and tween.is_running():
		return
	if not window_node:
		return

	is_open = not is_open

	if audio_player:
		audio_player.play()

	var target_x: float = open_x if is_open else closed_x
	tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(window_node, "position:x", target_x, animation_duration)

	if is_open:
		window_opened.emit()
	else:
		window_closed.emit()


func open_window() -> void:
	if is_open:
		return
	toggle_window()


func close_window() -> void:
	if not is_open:
		return
	if tween and tween.is_running():
		tween.kill()
	is_open = false
	if audio_player:
		audio_player.play()
	var target_x: float = closed_x
	tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(window_node, "position:x", target_x, animation_duration)
	window_closed.emit()
