extends Control

@onready var press_start: Control = $MarginContainer/VBoxContainer/Control3/PanelContainer2
@onready var start_sfx: AudioStreamPlayer = $StartSFX
@onready var select_thing: PanelContainer = $MarginContainer/VBoxContainer/Control3/PanelContainer2/PanelContainer
var selector_scene = preload("res://selector.tscn")
var time := 0.
var original_pos_y: float
var moving_on := false

func _ready() -> void:
	original_pos_y = press_start.position.y
	start_sfx.finished.connect(get_tree().change_scene_to_packed.bind(selector_scene))

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton and !moving_on:
		moving_on = true
		select_thing.show()
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(press_start, "position", Vector2(-165.0, -50), 0.5)
		if !start_sfx.playing:
			start_sfx.play()
		await tween.finished
		

func _process(delta: float) -> void:
	if !moving_on:
		time += delta
		press_start.position.y = original_pos_y + 20.*sin(time)
