class_name DevEventMenu
extends CanvasLayer

const TOGGLE_KEY: Key = KEY_F9

@onready var panel: PanelContainer = $RootControl/PanelMenu
@onready var buttons_box: VBoxContainer = %VBoxButtons
@onready var label_status: Label = %LabelStatus

var _is_open: bool = false
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	if panel:
		panel.visible = false
	_build_buttons()


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == TOGGLE_KEY:
		_toggle_menu()
		get_viewport().set_input_as_handled()
	elif _is_open and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_set_open(false)
		get_viewport().set_input_as_handled()


func _toggle_menu() -> void:
	_set_open(not _is_open)


func _set_open(open_state: bool) -> void:
	_is_open = open_state
	if panel:
		panel.visible = _is_open
	if _is_open:
		_prev_mouse_mode = Input.get_mouse_mode()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(_prev_mouse_mode)


func _build_buttons() -> void:
	if not buttons_box:
		return
	for child: Node in buttons_box.get_children():
		child.queue_free()

	_add_action_button("▶ Clímax 5:00 AM (Apagón + Shadow en almacén)", _trigger_5am_climax)
	_add_action_button("▶ Final 6:00 AM (Gerente en puerta)", _trigger_shift_ending)
	_add_action_button("Asomarse en puerta del almacén (ShadowEntity)", _trigger_storage_door_peek)
	_add_action_button("Cordura: Bajar -25% (Probar efecto)", _debug_drain_sanity)
	_add_action_button("Cordura: Bajar a 0% (Probar ataque)", _debug_zero_sanity)
	_add_action_button("Cordura: Restaurar 100%", _debug_restore_sanity)
	_add_action_button("Regla #1: Agua en baño (Normal)", _trigger_bathroom_water_normal)
	_add_action_button("Regla #1: Agua en baño (Trampa luz)", _trigger_bathroom_water_trap)
	_add_action_button("Detener evento de baño", _stop_bathroom_water)
	_add_action_button("Regla #2: Caja POS anómala", _trigger_pos_anomaly)
	_add_action_button("Regla #3: Cafetera embrujada", _trigger_coffee_haunt)
	_add_action_button("Regla #4: Llamada falsa del gerente", _trigger_fake_call)
	_add_action_button("Regla #5: Microondas embrujado", _trigger_microwave_haunt)
	_add_action_button("Regla #6: Pasos detrás del jugador", _trigger_stalker_footsteps)
	_add_action_button("Detener pasos detrás", _stop_stalker_footsteps)
	_add_action_button("Restaurar cliente normal", _restore_normal_buyer)
	_add_action_button("Parpadeo de todas las luces", _trigger_all_lights_flicker)
	_add_action_button("Abrir refrigeradores aleatorios", _trigger_fridge_ghost)
	_add_action_button("Forzar llegada de cliente ahora", _trigger_buyer_now)
	_add_action_button("Evento 3:00 AM (ParanormalManager)", _trigger_3am_event)
	_add_action_button("Aparición detrás (ParanormalManager)", _trigger_behind_apparition)
	_add_action_button("Anomalía aleatoria (ParanormalManager)", _trigger_random_anomaly)


func _add_action_button(label_text: String, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 34)
	btn.pressed.connect(callback)
	buttons_box.add_child(btn)


func _set_status(msg: String) -> void:
	if label_status:
		label_status.text = msg


func _trigger_5am_climax() -> void:
	var director: ShiftDirector = _find_node_of_type("ShiftDirector") as ShiftDirector
	if director == null:
		_set_status("No se encontró ShiftDirector en la escena.")
		return
	director.debug_trigger_5am_climax()
	_set_status("5:00 AM activo: ve al almacén a prender la luz (la puerta quedará abierta y se asomará ShadowEntity).")
	_set_open(false)


func _trigger_shift_ending() -> void:
	var director: ShiftDirector = _find_node_of_type("ShiftDirector") as ShiftDirector
	if director == null:
		_set_status("No se encontró ShiftDirector en la escena.")
		return
	director.debug_trigger_ending()
	_set_status("Final 6:00 AM activo: acércate a la puerta principal.")
	_set_open(false)


func _trigger_storage_door_peek() -> void:
	var ev: StorageDoorPeekEvent = _find_node_of_type("StorageDoorPeekEvent") as StorageDoorPeekEvent
	if ev == null:
		_set_status("No se encontró StorageDoorPeekEvent en la escena.")
		return
	var ok: bool = ev.trigger_now(true)
	_set_status(
		"ShadowEntity asomándose en la puerta del almacén (mira hacia la puerta desde el pasillo)."
		if ok
		else "No se pudo activar el asomo en la puerta del almacén ahora."
	)
	_set_open(false)


func _debug_drain_sanity() -> void:
	var hud: HorrorHUD = get_tree().get_first_node_in_group("horror_hud") as HorrorHUD
	if hud == null:
		_set_status("No se encontró HorrorHUD en la escena.")
		return
	var next_sanity: float = SanityPacing.change_sanity(get_tree(), -25.0)
	_set_status("Cordura ajustada a %d%%." % int(round(next_sanity)))
	_set_open(false)


func _debug_zero_sanity() -> void:
	var hud: HorrorHUD = get_tree().get_first_node_in_group("horror_hud") as HorrorHUD
	if hud == null:
		_set_status("No se encontró HorrorHUD en la escena.")
		return
	SanityPacing.change_sanity(get_tree(), -hud.get_current_sanity())
	_set_status("Cordura en 0%: activando ataque del Ente Oscuro.")
	_set_open(false)


func _debug_restore_sanity() -> void:
	var hud: HorrorHUD = get_tree().get_first_node_in_group("horror_hud") as HorrorHUD
	if hud == null:
		_set_status("No se encontró HorrorHUD en la escena.")
		return
	var pm: ParanormalManager = get_tree().get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm:
		pm.sanity = 100.0
	hud.update_sanity(100.0)
	_set_status("Cordura restaurada a 100%.")
	_set_open(false)


func _trigger_stalker_footsteps() -> void:
	var ev: StalkerFootstepsEvent = _find_node_of_type("StalkerFootstepsEvent") as StalkerFootstepsEvent
	if ev == null:
		_set_status("No se encontró StalkerFootstepsEvent en la escena.")
		return
	ev.start_event()
	_set_status("Activo: Pasos detrás del jugador (camina para escucharlos).")
	_set_open(false)


func _stop_stalker_footsteps() -> void:
	var ev: StalkerFootstepsEvent = _find_node_of_type("StalkerFootstepsEvent") as StalkerFootstepsEvent
	if ev == null:
		_set_status("No se encontró StalkerFootstepsEvent.")
		return
	ev.stop_event()
	_set_status("Pasos detrás del jugador detenidos.")


func _trigger_bathroom_water_normal() -> void:
	var ev: BathroomWaterEvent = _find_node_of_type("BathroomWaterEvent") as BathroomWaterEvent
	if ev == null:
		_set_status("No se encontró BathroomWaterEvent en la escena.")
		return
	ev.start_event(0)
	_set_status("Agua corriendo en el baño (normal: cierra la llave).")
	_set_open(false)


func _trigger_bathroom_water_trap() -> void:
	var ev: BathroomWaterEvent = _find_node_of_type("BathroomWaterEvent") as BathroomWaterEvent
	if ev == null:
		_set_status("No se encontró BathroomWaterEvent en la escena.")
		return
	ev.start_event(1)
	_set_status("Agua en el baño (TRAMPA: al entrar se apagará la luz).")
	_set_open(false)


func _stop_bathroom_water() -> void:
	var ev: BathroomWaterEvent = _find_node_of_type("BathroomWaterEvent") as BathroomWaterEvent
	if ev == null:
		_set_status("No se encontró BathroomWaterEvent.")
		return
	ev.stop_event()
	_set_status("Evento de baño detenido y luces restauradas.")


func _trigger_pos_anomaly() -> void:
	var ev: StoreRulesEvents = _find_node_of_type("StoreRulesEvents") as StoreRulesEvents
	if ev == null:
		_set_status("No se encontró StoreRulesEvents en la escena.")
		return
	ev.trigger_pos_anomaly()
	_set_status("Regla #2 activa: Caja POS anómala + cliente anómalo.")
	_set_open(false)


func _trigger_coffee_haunt() -> void:
	var ev: StoreRulesEvents = _find_node_of_type("StoreRulesEvents") as StoreRulesEvents
	if ev == null:
		_set_status("No se encontró StoreRulesEvents en la escena.")
		return
	ev.trigger_coffee_haunt()
	_set_status("Regla #3 activa: La cafetera empezó a hervir sola.")
	_set_open(false)


func _trigger_fake_call() -> void:
	var ev: StoreRulesEvents = _find_node_of_type("StoreRulesEvents") as StoreRulesEvents
	if ev == null:
		_set_status("No se encontró StoreRulesEvents en la escena.")
		return
	ev.trigger_fake_manager_call()
	_set_status("Regla #4 activa: Llamada falsa del gerente ([C] Contestar / Ignorar).")
	_set_open(false)


func _trigger_microwave_haunt() -> void:
	var ev: StoreRulesEvents = _find_node_of_type("StoreRulesEvents") as StoreRulesEvents
	if ev == null:
		_set_status("No se encontró StoreRulesEvents en la escena.")
		return
	ev.trigger_microwave_haunt()
	_set_status("Regla #5 activa: Microondas encendido solo con brillo rojo.")
	_set_open(false)


func _trigger_anomalous_buyer() -> void:
	var buyer: Buyer = get_tree().get_first_node_in_group("buyer") as Buyer
	if buyer == null:
		_set_status("No se encontró ningún Buyer en la escena.")
		return
	buyer.set_anomalous(true)
	if not buyer.waypoints.is_empty():
		buyer.is_waiting = false
		buyer.current_waypoint_index = buyer.door_waypoint_index
		buyer.global_position = buyer.waypoints[buyer.door_waypoint_index] + Vector3(0.0, 0.0, 3.2)
	_set_status("Cliente anómalo activado acercándose a la puerta.")
	_set_open(false)


func _restore_normal_buyer() -> void:
	var buyer: Buyer = get_tree().get_first_node_in_group("buyer") as Buyer
	if buyer == null:
		_set_status("No se encontró ningún Buyer.")
		return
	buyer.set_anomalous(false)
	_set_status("Cliente restaurado a estado normal.")


func _trigger_all_lights_flicker() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var count: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is LightPanel:
			(node as LightPanel)._start_flicker_burst()
			count += 1
		for child: Node in node.get_children():
			stack.append(child)
	_set_status("Parpadeo disparado en %d lámparas." % count)
	_set_open(false)


func _trigger_fridge_ghost() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var fridges: Array[Fridge] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Fridge and not (node as Fridge).is_door_open():
			fridges.append(node as Fridge)
		for child: Node in node.get_children():
			stack.append(child)
	if fridges.is_empty():
		_set_status("No hay refrigeradores cerrados para abrir.")
		return
	fridges.shuffle()
	var opened: int = mini(2, fridges.size())
	for i: int in opened:
		var it: Interactable = fridges[i].get_node_or_null("Interactable") as Interactable
		if it:
			it.force_interact(null)
	_set_status("Se abrieron %d refrigeradores de golpe." % opened)
	_set_open(false)


func _trigger_buyer_now() -> void:
	var buyer: Buyer = get_tree().get_first_node_in_group("buyer") as Buyer
	if buyer == null:
		_set_status("No se encontró ningún Buyer.")
		return
	buyer.is_store_open = true
	buyer.is_waiting = false
	buyer.visible = true
	buyer.current_waypoint_index = 0
	_set_status("Cliente en camino hacia la puerta.")
	_set_open(false)


func _trigger_3am_event() -> void:
	var pm: ParanormalManager = get_tree().get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm == null:
		_set_status("ParanormalManager no está en esta escena.")
		return
	pm.start_3am_event()
	_set_status("Evento 3:00 AM iniciado.")
	_set_open(false)


func _trigger_behind_apparition() -> void:
	var pm: ParanormalManager = get_tree().get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm == null:
		_set_status("ParanormalManager no está en esta escena.")
		return
	var ok: bool = pm.trigger_behind_player_apparition()
	_set_status("Aparición detrás activada." if ok else "No se pudo activar aparición detrás ahora.")
	_set_open(false)


func _trigger_random_anomaly() -> void:
	var pm: ParanormalManager = get_tree().get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm == null:
		_set_status("ParanormalManager no está en esta escena.")
		return
	var triggered: String = pm.trigger_random_anomaly()
	_set_status("Anomalía activada: %s" % triggered)
	_set_open(false)


func _find_node_of_type(type_name: String) -> Node:
	var root: Node = get_tree().current_scene
	if root == null:
		return null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.get_script() != null and node.get_class() == type_name or node.name == type_name:
			return node
		for child: Node in node.get_children():
			stack.append(child)
	return null
