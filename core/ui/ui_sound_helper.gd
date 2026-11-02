class_name UISoundHelper
extends RefCounted


static func bind_buttons(
	root: Node,
	hover_player: AudioStreamPlayer,
	click_player: AudioStreamPlayer = null
) -> void:
	if not root:
		return
	for child: Node in root.get_children():
		if child is Button:
			var btn: Button = child as Button
			if hover_player:
				var play_hover: Callable = func() -> void:
					if hover_player.is_inside_tree():
						hover_player.play()
				if not btn.mouse_entered.is_connected(play_hover):
					btn.mouse_entered.connect(play_hover)
				if not btn.focus_entered.is_connected(play_hover):
					btn.focus_entered.connect(play_hover)
			if click_player:
				var play_click: Callable = func() -> void:
					if click_player.is_inside_tree():
						click_player.play()
				if not btn.pressed.is_connected(play_click):
					btn.pressed.connect(play_click)
		bind_buttons(child, hover_player, click_player)
