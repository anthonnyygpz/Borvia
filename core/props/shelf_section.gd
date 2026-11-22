class_name ShelfSection
extends Interactable

@export var product_name: String = ""
@export var max_stock: int = 0
@export var current_stock: int = -1
@export var shelf_filler: ShelfFiller
@export var bay_index: int = 0
@export var interaction_enabled: bool = true
@export var allow_free_pickup: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("product_source")
	add_to_group("shelf_section")
	if shelf_filler:
		shelf_filler.ensure_built()
		var total: int = shelf_filler.get_bay_instance_count(bay_index)
		if max_stock <= 0:
			max_stock = total
	if max_stock <= 0:
		max_stock = 10
	if current_stock < 0 or current_stock > max_stock:
		current_stock = max_stock
	_update_visuals()
	_update_prompt_text()


func set_looking(looking: bool, player: Node3D = null) -> void:
	if looking and player:
		_update_prompt_for_player(player)
	super.set_looking(looking, player)


func can_interact_with(collider: Node) -> bool:
	if not interaction_enabled:
		return false
	return super.can_interact_with(collider)


func can_execute_action(player: Node3D) -> bool:
	if not interaction_enabled:
		return false
	var held: String = player.get("held_box_product") if (player != null and "held_box_product" in player) else ""
	var held_units: int = player.get("held_box_units") if (player != null and "held_box_units" in player) else 0
	if _matches_product(held, product_name):
		return current_stock < max_stock and held_units > 0
	if not held.is_empty() and held_units > 0:
		return false
	return _is_product_needed() and current_stock > 0


func _update_visuals() -> void:
	if not shelf_filler:
		return
	var total: int = shelf_filler.get_bay_instance_count(bay_index)
	if total > 0 and max_stock == total:
		shelf_filler.set_bay_visible_count(bay_index, current_stock)
	elif total > 0:
		var ratio: float = float(current_stock) / float(max_stock) if max_stock > 0 else 0.0
		var visible_count: int = int(round(ratio * float(total)))
		shelf_filler.set_bay_visible_count(bay_index, visible_count)


func _matches_product(held: String, target: String) -> bool:
	if held.is_empty() or target.is_empty():
		return false
	if held == target:
		return true
	return (
		(held == "Sabritas" and target == "Cheetos Flamming")
		or (held == "Cheetos Flamming" and target == "Sabritas")
	)


func _resolve_needed_order_key() -> String:
	if not OrderManager.instance:
		return ""
	if OrderManager.instance.is_product_needed(product_name):
		return product_name
	if product_name == "Cheetos Flamming" and OrderManager.instance.is_product_needed("Sabritas"):
		return "Sabritas"
	if product_name == "Sabritas" and OrderManager.instance.is_product_needed("Cheetos Flamming"):
		return "Cheetos Flamming"
	return ""


func _is_product_needed() -> bool:
	if allow_free_pickup:
		return true
	return not _resolve_needed_order_key().is_empty()


func _update_prompt_for_player(player: Node3D) -> void:
	var held: String = player.get("held_box_product") if (player != null and "held_box_product" in player) else ""
	var held_units: int = player.get("held_box_units") if (player != null and "held_box_units" in player) else 0
	if _matches_product(held, product_name):
		if current_stock < max_stock:
			if held_units > 0:
				var needed: int = max_stock - current_stock
				var will_fill: int = mini(needed, held_units)
				prompt_message = "Colocar " + product_name + " (+" + str(will_fill) + ")"
			else:
				prompt_message = "Caja vacía (0 unidades)"
		else:
			prompt_message = product_name + " (Lleno)"
	elif not held.is_empty() and held_units > 0:
		prompt_message = "Sección de " + product_name + " (Requiere caja de " + product_name + ")"
	else:
		if _is_product_needed():
			if current_stock > 0:
				prompt_message = "Agarrar " + product_name + " (" + str(current_stock) + "/" + str(max_stock) + ")"
			else:
				prompt_message = "Agotado (Traer caja de " + product_name + ")"
		else:
			if current_stock <= 0:
				prompt_message = "Agotado (Traer caja de " + product_name + ")"
			else:
				prompt_message = product_name + " (" + str(current_stock) + "/" + str(max_stock) + ")"


func _update_prompt_text() -> void:
	if _is_product_needed():
		if current_stock > 0:
			prompt_message = "Agarrar " + product_name + " (" + str(current_stock) + "/" + str(max_stock) + ")"
		else:
			prompt_message = "Agotado (Traer caja de " + product_name + ")"
	else:
		if current_stock <= 0:
			prompt_message = "Agotado (Traer caja de " + product_name + ")"
		else:
			prompt_message = product_name + " (" + str(current_stock) + "/" + str(max_stock) + ")"


func refill(amount: int = -1) -> void:
	if amount < 0:
		current_stock = max_stock
	else:
		current_stock = mini(current_stock + amount, max_stock)
	_update_visuals()


func interact(player: Node3D) -> void:
	if not interaction_enabled:
		return
	if not player_in_range and not player_looking:
		return

	var held: String = player.get("held_box_product") if (player != null and "held_box_product" in player) else ""
	if _matches_product(held, product_name):
		if current_stock < max_stock:
			var needed: int = max_stock - current_stock
			var added: int = 0
			if player.has_method("use_held_box_units"):
				added = player.use_held_box_units(needed)
			else:
				added = needed
			if added > 0:
				current_stock += added
				_update_visuals()
				if player != null and player.has_method("play_product_sound"):
					player.call("play_product_sound", product_name, true)
				_update_prompt_for_player(player)
				_update_prompt()
				interaction_executed.emit(player)
		return

	if current_stock <= 0:
		return

	var order_key: String = _resolve_needed_order_key()
	var collected: bool = false
	if not order_key.is_empty() and OrderManager.instance:
		collected = OrderManager.instance.collect_product(order_key)
	elif allow_free_pickup:
		collected = true

	if collected:
		current_stock -= 1
		_update_visuals()
		if player != null and player.has_method("play_product_sound"):
			player.call("play_product_sound", product_name, false)
		elif player != null and player.has_method("play_interact_sound"):
			player.call("play_interact_sound")
		if player != null:
			_update_prompt_for_player(player)
		else:
			_update_prompt_text()
		_update_prompt()
		interaction_executed.emit(player)
