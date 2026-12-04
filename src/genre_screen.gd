class_name GenreScreen
extends Control

@export var start_card: Control
@onready var collected_lbl: Label = $MarginContainer/HBoxContainer/Collected
@onready var card_container: Control = $CardContainer
var card_container2: Control
var cards_collected: Array[bool]
var cards: Array[GameCard]
var num_collected := 0
var all_cards_collected := false
var time := 0.0

signal all_collected()
signal pause_music()

func is_all_collected():
	var collected := true
	for c in cards_collected:
		collected = collected and c
	return collected

func _ready() -> void:
	card_container2 = $Thingy if !find_children("Thingy").is_empty() else null
	start_card.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	var children = card_container.get_children()
	if card_container2:
		children.append_array(card_container2.get_children())
	for node in children:
		print(node.name)
		if node is GameCard:
			cards_collected.append(false)
			cards.append(node)
			var idx = cards_collected.size() - 1
			(node as GameCard).collected.connect(func():
				pause_music.emit()
				if cards_collected[idx] == false:
					num_collected += 1
					collected_lbl.text = "(%d/%d)" % [num_collected, cards_collected.size()]
				cards_collected[idx] = true
				if is_all_collected():
					all_cards_collected = true
					all_collected.emit()
			)
			(node as GameCard).uncollected.connect(func():
				if cards_collected[idx] == true:
					num_collected -= 1
					collected_lbl.text = "(%d/%d)" % [num_collected, cards_collected.size()]
				cards_collected[idx] = false
				all_cards_collected = false
			)
			(node as GameCard).focus_entered.connect(func(): time = 0)
	collected_lbl.text = "(%d/%d)" % [num_collected, cards_collected.size()]

func pass_down():
	start_card.grab_focus()

func _process(delta: float) -> void:
	time += delta
	for card: GameCard in cards:
		if card.has_focus():
			card.offset_transform_position_ratio.y = 0.1*sin(1.1*time)
		else:
			card.offset_transform_position_ratio.y = 0
