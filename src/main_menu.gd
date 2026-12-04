extends Control

@onready var press_start: Control = $MarginContainer/VBoxContainer/Control3/PanelContainer2
var selector_scene = preload("res://selector.tscn")
var time := 0.
var original_pos_y: float

func _ready() -> void:
	original_pos_y = press_start.position.y

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		get_tree().change_scene_to_packed(selector_scene)

func _process(delta: float) -> void:
	time += delta
	press_start.position.y = original_pos_y + 20.*sin(time)
