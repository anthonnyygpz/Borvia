extends Node3D

@onready var small_slinding_window: Node3D = $SmallSlindingWindow
@onready var interact_label: Label3D = $SmallSlindingWindow/InteractMaker/Label3D

var is_open: bool = false
var tween: Tween
var player_in_range: bool = false


func _ready() -> void:
	interact_label.visible = false


func show_prompt() -> void:
	if player_in_range:
		interact_label.text = "[E]"


func hide_prompt() -> void:
	if player_in_range:
		interact_label.text = "O"
	else:
		interact_label.visible = false


func toggle_door() -> void:
	hide_prompt()
	if tween and tween.is_running():
		tween.kill()

	tween = create_tween()

	if is_open:
		tween.tween_property(small_slinding_window, "position:x", -0.12, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		tween.tween_property(small_slinding_window, "position:x", -0.513, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	is_open = not is_open


func _process(_delta: float) -> void:
	pass


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = true
		interact_label.text = "O"
		interact_label.visible = true


func _on_area_3d_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		interact_label.visible = false
