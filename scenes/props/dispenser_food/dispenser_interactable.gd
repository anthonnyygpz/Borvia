class_name DispenserInteractable
extends Interactable

@export var product_name: String = "Croquetas"
@onready var shrink: ShrinkComponent = get_node_or_null("ShrinkComponent")


func set_looking(looking: bool, player: Node3D = null) -> void:
	if looking and player:
		_update_prompt_for_player(player)
	super.set_looking(looking, player)


func _is_product_needed() -> bool:
	if OrderManager.instance:
		return OrderManager.instance.is_product_needed(product_name)
	return false


func can_execute_action(player: Node3D) -> bool:
	var held: String = player.get("held_box_product") if (player != null and "held_box_product" in player) else ""
	var held_units: int = player.get("held_box_units") if (player != null and "held_box_units" in player) else 0
	if held == product_name:
		return shrink != null and shrink.can_refill() and held_units > 0
	return _is_product_needed() and (shrink == null or not shrink.is_empty())


func _update_prompt_for_player(player: Node3D) -> void:
	var held: String = player.get("held_box_product") if "held_box_product" in player else ""
	var held_units: int = player.get("held_box_units") if "held_box_units" in player else 0
	var pulls_left: int = shrink.get_pulls_remaining() if shrink else 4
	var max_pulls: int = shrink.pulls if shrink else 4
	if held == product_name:
		if shrink and shrink.can_refill():
			if held_units > 0:
				var needed: int = shrink._pulls_used
				var will_fill: int = mini(needed, held_units)
				prompt_message = "Rellenar " + product_name + " (+" + str(will_fill) + ")"
			else:
				prompt_message = "Caja vacía (0 unidades)"
		else:
			prompt_message = product_name + " (Lleno)"
	else:
		if _is_product_needed():
			if shrink and not shrink.is_empty():
				prompt_message = "Agarrar " + product_name + " (" + str(pulls_left) + "/" + str(max_pulls) + ")"
			else:
				prompt_message = "Agotado (Traer caja de " + product_name + ")"
		else:
			if shrink and shrink.is_empty():
				prompt_message = "Agotado (Traer caja de " + product_name + ")"
			else:
				prompt_message = product_name + " (No pedido en la lista)"


func interact(player: Node3D) -> void:
	if not player_in_range and not player_looking:
		return

	var held: String = player.get("held_box_product") if "held_box_product" in player else ""
	if held == product_name:
		if shrink and shrink.can_refill():
			var needed: int = shrink._pulls_used
			var added: int = 0
			if player.has_method("use_held_box_units"):
				added = player.use_held_box_units(needed)
			else:
				added = needed
			if added > 0:
				shrink.refill_amount(get_parent(), added)
				_update_prompt_for_player(player)
				interaction_executed.emit(player)
		return

	if not _is_product_needed() or (shrink and shrink.is_empty()):
		return

	if OrderManager.instance:
		var collected: bool = OrderManager.instance.collect_product(product_name)
		if collected:
			var target: Node = get_parent()
			for child: Node in get_children():
				if child is InteractionComponent and child is not PickupComponent:
					child.execute(target, player)
			_update_prompt_for_player(player)
			interaction_executed.emit(player)
