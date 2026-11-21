class_name BoxInteractable
extends Interactable


func set_looking(looking: bool, player: Node3D = null) -> void:
	if looking and player:
		_refresh_prompt(player)
	super.set_looking(looking, player)


func _refresh_prompt(player: Node3D) -> void:
	var box: ProductBox = get_parent() as ProductBox
	if not box or box.product_name.is_empty():
		return
	var held: String = player.get("held_box_product") if "held_box_product" in player else ""
	var held_units: int = player.get("held_box_units") if "held_box_units" in player else 0
	var held_cap: int = player.get("held_box_capacity") if "held_box_capacity" in player else box.box_capacity
	var box_units: int = box.current_units if box.current_units > 0 else box.box_capacity

	if held == box.product_name and held_units > 0:
		prompt_message = "Dejar caja de " + box.product_name + " (" + str(held_units) + "/" + str(held_cap) + ")"
	elif not held.is_empty() and held_units > 0:
		prompt_message = "Cambiar por caja de " + box.product_name + " (" + str(box_units) + "/" + str(box.box_capacity) + ")"
	else:
		prompt_message = "Tomar caja de " + box.product_name + " (" + str(box_units) + "/" + str(box.box_capacity) + ")"


func interact(player: Node3D) -> void:
	if not player_in_range and not player_looking:
		return

	var box: ProductBox = get_parent() as ProductBox
	if not box or box.product_name.is_empty():
		return

	if "held_box_product" in player:
		var held_units: int = player.get("held_box_units") if "held_box_units" in player else 0
		if player.held_box_product == box.product_name and held_units > 0:
			box.current_units = held_units
			player.set_held_box("", 0, 0)
		else:
			var units: int = box.current_units if box.current_units > 0 else box.box_capacity
			player.set_held_box(box.product_name, units, box.box_capacity)
			box.current_units = box.box_capacity
		_refresh_prompt(player)
		_update_prompt()

	interaction_executed.emit(player)
