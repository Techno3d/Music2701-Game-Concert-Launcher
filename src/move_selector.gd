class_name MoveSelector
extends Panel

var selector_list: Array[GenreScreen]
var current_idx := 0
var length := 0
var screen_width := 0
var is_focused := false

@onready var right_arrow: Control = $MarginContainer/RightArrow
@onready var left_arrow: Control = $MarginContainer/LeftArrow
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var swipe_sfx: AudioStreamPlayer = $SwipeSFX

func setup(selectors: Array[GenreScreen], idx, width) -> void :
	selector_list = selectors
	for screen in selector_list:
		screen.all_collected.connect(func():
			show_arrows()
			grab_focus()
		)
	current_idx = idx
	length = selector_list.size()
	self.screen_width = width

func _ready() -> void:
	focus_entered.connect(func(): 
		is_focused = true
		show()
	)
	focus_exited.connect(func(): 
		is_focused = false
		hide()
	)
	left_arrow.hide()
	anim_player.play("Arrow Suggest")
	var anim := anim_player.get_animation("Arrow Suggest")
	anim.loop_mode = Animation.LOOP_LINEAR

func show_arrows():
	# Right side
	print(current_idx)
	if(current_idx == length or (current_idx-1 >= 0 and !selector_list[current_idx-1].all_cards_collected)):
		right_arrow.hide()
	else:
		right_arrow.show()
	# Left side
	if(current_idx == 0):
		left_arrow.hide()
	else:
		left_arrow.show()

func move_right():
	swipe_sfx.play()
	current_idx += 1
	show_arrows()
	for i in range(length):
		selector_list[i].position.x = screen_width*(i+1-current_idx)

func move_left():
	swipe_sfx.play()
	current_idx -= 1
	show_arrows()
	for i in range(length):
		selector_list[i].position.x = screen_width*(i+1-current_idx)

func move_down():
	if selector_list[current_idx-1].has_method("pass_down"):
		selector_list[current_idx-1].focus_neighbor_top = get_path()
		selector_list[current_idx-1].pass_down()
	else:
		print_debug("No one to pass down to")

func _input(event: InputEvent) -> void:
	if !is_focused:
		if event is InputEventKey and event.is_released():
			if (event as InputEventKey).keycode == KEY_ESCAPE:
				show_arrows()
				grab_focus()
	if is_focused:
		if Input.is_action_just_released_by_event("ui_right", event) and current_idx < length and (selector_list[current_idx-1].all_cards_collected if current_idx - 1 > 0 else true):
			move_right()
		elif Input.is_action_just_released_by_event("ui_left", event) and current_idx > 0:
			move_left()
		elif Input.is_action_just_released_by_event("ui_down", event):
			move_down()