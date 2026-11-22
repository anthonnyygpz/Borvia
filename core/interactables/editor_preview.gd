@tool
extends Node

var _components: Array[Node] = []
var _target_node: Node = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		return

	_target_node = get_parent()
	if not _target_node or not _target_node.is_inside_tree():
		return

	_components = _find_components_recursive(_target_node)
	if not _components.is_empty():
		_setup_preview_ui()


func _find_components_recursive(node: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child: Node in node.get_children():
		if child is InteractionComponent or (child.has_method("execute") and child.get("script")):
			result.append(child)
		result.append_array(_find_components_recursive(child))
	return result


func _setup_preview_ui() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "PreviewCanvas"
	canvas.layer = 100
	add_child(canvas)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "PreviewPanel"
	panel.offset_left = 10.0
	panel.offset_top = 10.0
	panel.custom_minimum_size = Vector2(180.0, 0.0)
	canvas.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.name = "PreviewVBox"
	panel.add_child(vbox)

	var label: Label = Label.new()
	label.name = "PreviewTitle"
	label.text = "Preview"
	vbox.add_child(label)

	for comp: Node in _components:
		_add_preview_button(vbox, comp.name, _preview_component.bind(comp, _target_node))

	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)

	_add_preview_button(vbox, "All", _preview_all)
	_add_preview_button(vbox, "Reset", _reset)


func _add_preview_button(parent: VBoxContainer, text: String, callback: Callable) -> void:
	var btn: Button = Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(callback)
	parent.add_child(btn)


func _preview_component(comp: Node, target: Node) -> void:
	_save_values(target)
	comp.call("execute", target, null)


func _preview_all() -> void:
	_save_values(_target_node)
	for comp: Node in _components:
		comp.call("execute", _target_node, null)
	await get_tree().create_timer(3.0).timeout
	_reset()


func _reset() -> void:
	if _target_node:
		_restore_values(_target_node)


func _save_values(node: Node) -> void:
	if not node.has_meta("_preview_orig"):
		node.set_meta("_preview_orig", {})

	var meta: Dictionary = node.get_meta("_preview_orig") as Dictionary
	if node is Node3D:
		var node3d: Node3D = node as Node3D
		meta["position"] = node3d.position
		meta["rotation_degrees"] = node3d.rotation_degrees
		meta["scale"] = node3d.scale

	for comp: Node in _components:
		if "target_node" in comp:
			var path: NodePath = comp.get("target_node") as NodePath
			if not path.is_empty():
				var target: Node = node.get_node_or_null(path)
				if target is Node3D:
					var target3d: Node3D = target as Node3D
					if not node.has_meta("_preview_orig_targets"):
						node.set_meta("_preview_orig_targets", {})
					var targets_meta: Dictionary = node.get_meta("_preview_orig_targets") as Dictionary
					targets_meta[path] = {
						"position": target3d.position,
						"rotation_degrees": target3d.rotation_degrees,
						"scale": target3d.scale,
					}


func _restore_values(node: Node) -> void:
	if not node.has_meta("_preview_orig"):
		return

	var meta: Dictionary = node.get_meta("_preview_orig") as Dictionary
	if node is Node3D:
		var node3d: Node3D = node as Node3D
		node3d.position = meta.get("position", node3d.position)
		node3d.rotation_degrees = meta.get("rotation_degrees", node3d.rotation_degrees)
		node3d.scale = meta.get("scale", node3d.scale)

	if node.has_meta("_preview_orig_targets"):
		var targets_meta: Dictionary = node.get_meta("_preview_orig_targets") as Dictionary
		for path: NodePath in targets_meta:
			var target: Node = node.get_node_or_null(path)
			if target is Node3D:
				var target3d: Node3D = target as Node3D
				var orig: Dictionary = targets_meta[path] as Dictionary
				target3d.position = orig.get("position", target3d.position)
				target3d.rotation_degrees = orig.get("rotation_degrees", target3d.rotation_degrees)
				target3d.scale = orig.get("scale", target3d.scale)
