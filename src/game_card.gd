class_name GameCard
extends PanelContainer

@onready var hover: Panel = $Hover
@onready var collected_hover: Panel = $CollectedHover
@onready var name_lbl: Label = $Card/MarginContainer/VBoxContainer/ColorRect/GameNameLabel
@onready var game_texture: TextureRect = $Card/MarginContainer/VBoxContainer/TextureRect
@export var game_name: String = "Game Name"
@export var texture: Texture2D

signal collected()
signal uncollected()

func _ready() -> void:
	name_lbl.text = game_name
	game_texture.texture = texture
	hover.hide()
	collected_hover.hide()
	focus_entered.connect(hover.show)
	focus_exited.connect(hover.hide)
	mouse_entered.connect(grab_focus)
	mouse_exited.connect(release_focus)

func _unhandled_input(event: InputEvent) -> void:
	if has_focus():
		if Input.is_action_just_released_by_event("ui_accept", event):
			collected.emit()
			# TODO: This command is a placeholder
			ObsWebsocket.send_command("SetCurrentProgramScene", {
				"sceneName": "Scene"
			})
			await get_tree().create_timer(2).timeout
			collected_hover.show()
		elif event is InputEventKey and (event as InputEventKey).keycode == KEY_R:
			uncollected.emit()
			collected_hover.hide()
		
