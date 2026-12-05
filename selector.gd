extends Control

@onready var music: AudioStreamPlayer = $Music

@onready var main_label_pivot: Control = $Pivot
var time := 0.

@export var selector_categories: Array[PackedScene]
@onready var move_selector: MoveSelector = $CanvasLayer/MoveSelector
var selector_list: Array[GenreScreen] = []

@onready var voting_layer: CanvasLayer = $VotingLayer
@onready var timer_label: Label = $VotingLayer/MarginContainer/PanelContainer/TimerLabel
@onready var label_update_timer: Timer = $VotingLayer/MarginContainer/TimerLabelUpdate
@onready var vote_shade: PanelContainer = $VotingLayer/VoteTimeShade
var fake_credits: PackedScene = preload("res://fake_credits.tscn")
var curr_timer: SceneTreeTimer
var hacky_cards_to_be_collected
var is_voting := false

func _ready() -> void:
	var selector_size = selector_categories.size()
	# selector_list.append(self)
	for i in range(selector_size):
		var selector: GenreScreen = selector_categories.get(i).instantiate()
		selector.position = Vector2(size.x*(i+1), 0)
		selector.focus_neighbor_top = move_selector.get_path()
		selector.focus_next = move_selector.get_path()
		selector_list.append(selector)
		selector.all_collected.connect(func():
			var all_cards := true
			for screen in selector_list:
				if !screen.all_cards_collected:
					all_cards = false
			if all_cards:
				get_tree().change_scene_to_packed(fake_credits)
		)
		selector.pause_music.connect(func():
			music.stream_paused = true
		)
		add_child(selector)
	move_selector.setup(selector_list, 0, size.x)
	move_selector.grab_focus()
	label_update_timer.timeout.connect(func():
		timer_label.text = "Time left to vote: %d" % [roundi(curr_timer.time_left)]
		BackendServer.poll_status()
	)
	BackendServer.data.connect(SignalBus.updated_percentages.emit)
	BackendServer.data.connect(vote_grab_most)
	voting_layer.hide()
	
func _input(event: InputEvent) -> void:
	if Input.is_action_just_released_by_event("start_music", event):
		music.stream_paused = !music.stream_paused
	if Input.is_action_just_released_by_event("start_voting", event):
		print("we voting")
		var cards_to_be_collected: Array[GameCard] = []
		var cards_collected := selector_list[move_selector.current_idx-1].cards_collected
		var cards := selector_list[move_selector.current_idx-1].cards
		for i in range(0, cards_collected.size()):
			if !cards_collected[i]:
				cards_to_be_collected.append(cards[i])
		if(cards_to_be_collected.size() > 1):
			start_voting(cards, cards_to_be_collected)
		elif(cards_to_be_collected.size() == 1):
			cards_to_be_collected[0].grab_focus()
			await get_tree().create_timer(0.5).timeout
			cards_to_be_collected[0].collect()
		else:
			print("everything already selected !")

func vote_grab_most(data):
	if is_voting:
		var json_data: Dictionary = JSON.parse_string(data)
		var names := json_data.keys()
		var total_votes := 0.0
		for key in json_data.keys():
			total_votes += json_data[key]
		for card: GameCard in hacky_cards_to_be_collected:
			print(total_votes)
			card.people_in_attendance = max(1., total_votes)
		names.sort_custom(func(a: String, b: String):
			return json_data[a] > json_data[b]
		)
		var card_idx = hacky_cards_to_be_collected.find_custom(func(x: GameCard): return x.game_name == names[0])
		hacky_cards_to_be_collected[card_idx].grab_focus()


func start_voting(cards: Array[GameCard], cards_to_be_collected: Array[GameCard]):
	is_voting = true
	if BackendServer.data.is_connected(process_winner):
		BackendServer.data.disconnect(process_winner)
	grab_focus()
	voting_layer.show()
	vote_shade.show()
	await get_tree().create_timer(2).timeout
	vote_shade.hide()
	
	hacky_cards_to_be_collected = cards_to_be_collected
	var timer = get_tree().create_timer(30)
	curr_timer = timer
	var card_names: Array = cards.map(func(x: GameCard): return x.game_name)
	var cards_to_be_collected_names: Array = cards_to_be_collected.map(func(x: GameCard): return x.game_name)
	BackendServer.send_voting_start(card_names, cards_to_be_collected_names)
	label_update_timer.start()
	SignalBus.vote_started.emit()
	timer.timeout.connect(func():
		is_voting = false
		label_update_timer.stop()
		voting_layer.hide()
		timer_label.text = "Time Left To Vote: 30"
		SignalBus.vote_ended.emit()
		await get_tree().create_timer(0.5).timeout
		BackendServer.get_result()
		BackendServer.data.connect(process_winner)
	)

func process_winner(data):
	print("AHHH ", data)
	var json_data: Dictionary = JSON.parse_string(data)
	var names := json_data.keys()
	names.sort_custom(func(a: String, b: String):
		return json_data[a] > json_data[b]
	)
	var card_idx = hacky_cards_to_be_collected.find_custom(func(x: GameCard): return x.game_name == names[0])
	hacky_cards_to_be_collected[card_idx].grab_focus()
	await get_tree().create_timer(0.5).timeout
	hacky_cards_to_be_collected[card_idx].collect()

func _process(delta: float) -> void:
	time += delta
	main_label_pivot.rotation_degrees = 5 * sin(time)