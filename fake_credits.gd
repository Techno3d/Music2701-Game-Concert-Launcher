extends Control

var credits_scene: PackedScene = preload("res://credits.tscn")

@onready var timer: Timer = $Timer
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var progress: ProgressBar = $MarginContainer/HBoxContainer/ProgressBar
@onready var particles: CPUParticles2D = $MarginContainer/HBoxContainer/GPUParticles2D
@onready var left_particles: CPUParticles2D = $Break/Left
@onready var right_particles: CPUParticles2D = $Break/Right
@onready var break_rect: TextureRect = $Break
@onready var secret_level: GameCard = $Break/GameCard
@onready var card_back: Panel = $Break/ColorRect
@onready var crack: AudioStreamPlayer = $Break/Crack
@onready var woosh: AudioStreamPlayer = $Break/Woosh
var votes := 0
@export var threshold = 100

@onready var break_timer: Timer = $BreakCreditsTimer
var already_secret_shown := false
var did_level := false

func _ready() -> void:
	break_rect.hide()
	secret_level.hide()
	card_back.hide()
	progress.max_value = threshold
	BackendServer.data.connect(func(data):
		var parsed_data = JSON.parse_string(data)
		particles.restart()
		if !already_secret_shown:
			votes = parsed_data["votes"]
			progress.value = votes
			if votes > threshold:
				break_the_credits()
	)
	break_timer.timeout.connect(func():
		if !already_secret_shown:
			votes = threshold+10
			break_the_credits()
	)

func break_the_credits():
	crack.play()
	already_secret_shown = true
	secret_level.collected.connect(func(): did_level = true)
	timer.stop()
	timer.timeout.disconnect(BackendServer.poll_encore_status)
	BackendServer.get_encore_result()
	anim_player.stop(true)
	break_rect.show()
	right_particles.emitting = true
	left_particles.emitting = true
	await get_tree().create_timer(2).timeout
	right_particles.emitting = false
	left_particles.emitting = false
	woosh.play()
	secret_level.show()
	card_back.show()

func _input(event: InputEvent) -> void:
	if Input.is_action_just_released_by_event("move_next", event) and !already_secret_shown:
		BackendServer.start_encore()
		timer.timeout.connect(BackendServer.poll_encore_status)
		anim_player.play("Fake Credits")
		break_timer.start()
	if Input.is_action_just_released_by_event("move_next", event) and did_level:
		get_tree().change_scene_to_packed(credits_scene)	
	if Input.is_action_just_released_by_event("ui_down", event):
		print('bruv')
		secret_level.grab_focus()
