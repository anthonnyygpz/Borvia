@tool
extends Node

var _components = []
var _target_node: Node

func _ready():
	if not Engine.is_editor_hint():
		return

	_target_node = get_parent()
	if not _target_node or not _target_node.is_inside_tree():
		return

	_components = _find_components_recursive(_target_node)

	if not _components.is_empty():
		_setup_preview_ui()

func _find_components_recursive(node: Node) -> Array:
	var result = []
	for child in node.get_children():
		if child is InteractionComponent:
			result.append(child)
		if child.has_method("execute") and child.get("script"):
			result.append(child)
		result.append_array(_find_components_recursive(child))
	return result

func _setup_preview_ui():
	var canvas = CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	var panel = PanelContainer.new()
	panel.offset_left = 10
	panel.offset_top = 10
	panel.custom_minimum_size = Vector2(180, 0)
	canvas.add_child(panel)

	var vbox = VBoxContainer.new()
	panel.add_child(vbox)

	var label = Label.new()
	label.text = "Preview"
	vbox.add_child(label)

	for comp in _components:
		var btn = Button.new()
		btn.text = comp.name
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_preview_component.bind(comp))
		vbox.add_child(btn)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	var btn_all = Button.new()
	btn_all.text = "All"
	btn_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_all.pressed.connect(_preview_all)
	vbox.add_child(btn_all)

	var btn_reset = Button.new()
	btn_reset.text = "Reset"
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reset.pressed.connect(_reset)
	vbox.add_child(btn_reset)

func _preview_component(comp: Node, target: Node):
	_save_values(target)
	comp.execute(target, null)

func _preview_all():
	_save_values(_target_node)
	for comp in _components:
		comp.execute(_target_node, null)
	await get_tree().create_timer(3.0).timeout
	_reset()

func _reset():
	if _target_node:
		_restore_values(_target_node)

func _save_values(node: Node):
	if not node.has_meta("_preview_orig"):
		node.set_meta("_preview_orig", {})

	var meta = node.get_meta("_preview_orig")
	if node is Node3D:
		meta["position"] = node.position
		meta["rotation_degrees"] = node.rotation_degrees
		meta["scale"] = node.scale

	for comp in _components:
		if comp.has("target_node"):
			var path = comp.target_node
			if path:
				var target = node.get_node(path)
				if target is Node3D:
					if not node.has_meta("_preview_orig_targets"):
						node.set_meta("_preview_orig_targets", {})
					var targets_meta = node.get_meta("_preview_orig_targets")
					targets_meta[path] = {
						"position": target.position,
						"rotation_degrees": target.rotation_degrees,
						"scale": target.scale
					}

func _restore_values(node: Node):
	if not node.has_meta("_preview_orig"):
		return

	var meta = node.get_meta("_preview_orig")
	if node is Node3D:
		node.position = meta.get("position", node.position)
		node.rotation_degrees = meta.get("rotation_degrees", node.rotation_degrees)
		node.scale = meta.get("scale", node.scale)

	if node.has_meta("_preview_orig_targets"):
		var targets_meta = node.get_meta("_preview_orig_targets")
		for path in targets_meta:
			var target = node.get_node(path)
			if target is Node3D:
				var orig = targets_meta[path]
				target.position = orig.get("position", target.position)
				target.rotation_degrees = orig.get("rotation_degrees", target.rotation_degrees)
				target.scale = orig.get("scale", target.scale)
