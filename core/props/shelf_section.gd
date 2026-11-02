class_name ShelfSection
extends Interactable

@export var product_name: String = ""
@export var max_stock: int = 0
@export var current_stock: int = 0
@export var shelf_filler: ShelfFiller
@export var bay_index: int = 0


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
	if current_stock <= 0 or current_stock > max_stock:
		current_stock = max_stock
	_update_visuals()
	_update_prompt_text()


func set_looking(looking: bool, player: Node3D = null) -> void:
	if looking and player:
		_update_prompt_for_player(player)
	super.set_looking(looking, player)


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


func _is_product_needed() -> bool:
	if OrderManager.instance:
		return OrderManager.instance.is_product_needed(product_name)
	return false


func _update_prompt_for_player(player: Node3D) -> void:
	var held: String = player.get("held_box_product") if "held_box_product" in player else ""
	var held_units: int = player.get("held_box_units") if "held_box_units" in player else 0
	if held == product_name:
		if current_stock < max_stock:
			if held_units > 0:
				var needed: int = max_stock - current_stock
				var will_fill: int = mini(needed, held_units)
				prompt_message = "Rellenar " + product_name + " (+" + str(will_fill) + ")"
			else:
				prompt_message = "Caja vacía (0 unidades)"
		else:
			prompt_message = product_name + " (Lleno)"
	else:
		if _is_product_needed():
			if current_stock > 0:
				prompt_message = "Agarrar " + product_name
			else:
				prompt_message = "Agotado (Traer caja de " + product_name + ")"
		else:
			if current_stock <= 0:
				prompt_message = "Agotado (Traer caja de " + product_name + ")"
			else:
				prompt_message = product_name + " (No pedido en la lista)"


func _update_prompt_text() -> void:
	if _is_product_needed():
		if current_stock > 0:
			prompt_message = "Agarrar " + product_name
		else:
			prompt_message = "Agotado (Traer caja de " + product_name + ")"
	else:
		if current_stock <= 0:
			prompt_message = "Agotado (Traer caja de " + product_name + ")"
		else:
			prompt_message = product_name + " (No pedido en la lista)"


func refill(amount: int = -1) -> void:
	if amount < 0:
		current_stock = max_stock
	else:
		current_stock = mini(current_stock + amount, max_stock)
	_update_visuals()


func interact(player: Node3D) -> void:
	if not player_in_range and not player_looking:
		return

	var held: String = player.get("held_box_product") if "held_box_product" in player else ""
	if held == product_name:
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
				_update_prompt_for_player(player)
				interaction_executed.emit(player)
		return

	if not _is_product_needed() or current_stock <= 0:
		return

	if OrderManager.instance:
		var collected: bool = OrderManager.instance.collect_product(product_name)
		if collected:
			current_stock -= 1
			_update_visuals()
			_update_prompt_for_player(player)
			interaction_executed.emit(player)
