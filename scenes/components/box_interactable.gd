class_name BoxInteractable
extends Interactable


func set_looking(looking: bool, player: Node3D = null) -> void:
	if looking and player:
		var box: ProductBox = get_parent() as ProductBox
		if box and not box.product_name.is_empty():
			var held: String = player.get("held_box_product") if "held_box_product" in player else ""
			var held_units: int = player.get("held_box_units") if "held_box_units" in player else 0
			var held_cap: int = player.get("held_box_capacity") if "held_box_capacity" in player else box.box_capacity
			var box_units: int = box.current_units if box.current_units > 0 else box.box_capacity

			if held == box.product_name:
				prompt_message = "Dejar caja de " + box.product_name + " (" + str(held_units) + "/" + str(held_cap) + ")"
			elif not held.is_empty():
				prompt_message = "Cambiar por caja de " + box.product_name + " (" + str(box_units) + "/" + str(box.box_capacity) + ")"
			else:
				prompt_message = "Tomar caja de " + box.product_name + " (" + str(box_units) + "/" + str(box.box_capacity) + ")"
	super.set_looking(looking, player)


func interact(player: Node3D) -> void:
	if not player_in_range and not player_looking:
		return

	var box: ProductBox = get_parent() as ProductBox
	if not box or box.product_name.is_empty():
		return

	if "held_box_product" in player:
		if player.held_box_product == box.product_name:
			# Dejar la caja en el almacén con sus unidades restantes
			box.current_units = player.held_box_units
			if box.current_units <= 0:
				box.current_units = box.box_capacity
			player.set_held_box("", 0, 0)
		else:
			# Tomar la caja del almacén
			var units: int = box.current_units if box.current_units > 0 else box.box_capacity
			player.set_held_box(box.product_name, units, box.box_capacity)
			box.current_units = 0

	interaction_executed.emit(player)
