extends PanelContainer

@onready var main_content: PanelContainer = $PanelContainer
@onready var fake_content: PanelContainer = $FakePanelContainer

func _ready() -> void:
	main_content.hide()
	fake_content.hide()
	visibility_changed.connect(func():
		if is_visible_in_tree():
			var tween := create_tween()
			tween.set_trans(Tween.TransitionType.TRANS_CUBIC).set_ease(Tween.EaseType.EASE_OUT)
			fake_content.offset_transform_scale = Vector2.ZERO
			fake_content.show()
			tween.tween_property(fake_content, "offset_transform_scale", Vector2.ONE, 0.5)
			await tween.finished
			fake_content.hide()
			main_content.show()
		else:
			fake_content.hide()
			main_content.hide()
	)
