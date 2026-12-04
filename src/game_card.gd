class_name GameCard
extends PanelContainer

@onready var collect_sfx: AudioStreamPlayer = $SelectSFX
@onready var hover_sfx: AudioStreamPlayer = $HoverSFX

@onready var hover: Panel = $Hover
@onready var collected_hover: Panel = $CollectedHover
@onready var name_lbl: Label = $Card/MarginContainer/VBoxContainer/ColorRect/GameNameLabel
@onready var game_texture: TextureRect = $Card/MarginContainer/VBoxContainer/TextureRect
@onready var voting_label: Label = $VotingLabel/Label
@export var game_name: String = "Game Name"
@export var texture: Texture2D
@export var change_scene_request: SetCurrentProgramSceneObs
var people_in_attendance := 1.
var is_collected := false

signal collected()
signal uncollected()

func _ready() -> void:
	name_lbl.text = game_name
	game_texture.texture = texture
	hover.hide()
	collected_hover.hide()
	focus_entered.connect(hover.show)
	focus_entered.connect(hover_sfx.play)
	focus_exited.connect(hover.hide)
	mouse_entered.connect(grab_focus)
	mouse_exited.connect(release_focus)
	voting_label.hide()
	SignalBus.vote_started.connect(func():
		if !is_collected:
			voting_label.text = "0%"
			voting_label.show()
	)
	SignalBus.vote_ended.connect(voting_label.hide)
	SignalBus.updated_percentages.connect(func(percentages: String):
		print(percentages)
		var thing = JSON.parse_string(percentages)
		if thing == null:
			return
		var percentages_dict: Dictionary = thing
		if percentages_dict.has(game_name):
			voting_label.text = "%d%%" % [percentages_dict[game_name]/people_in_attendance * 100.]
	)

func _unhandled_input(event: InputEvent) -> void:
	if has_focus():
		if Input.is_action_just_released_by_event("ui_accept", event):
			collect()
		elif event is InputEventKey and (event as InputEventKey).keycode == KEY_R:
			uncollected.emit()
			collected_hover.hide()
		
func collect():
	collect_sfx.play()
	is_collected = true
	change_scene_request.send_request()
	await get_tree().create_timer(1).timeout
	collected.emit()
	collected_hover.show()
