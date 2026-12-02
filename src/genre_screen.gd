class_name GenreScreen
extends Control

@export var start_card: Control
@onready var collected_lbl: Label = $MarginContainer/HBoxContainer/Collected
@onready var card_container: Control = $CardContainer
var cards_collected: Array[bool]
var cards: Array[GameCard]
var num_collected := 0
var all_cards_collected := false

signal all_collected()

func is_all_collected():
	var collected := true
	for c in cards_collected:
		collected = collected and c
	return collected

func _ready() -> void:
	start_card.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	var children = card_container.get_children()
	children.append_array(get_children())
	for node in children:
		if node is GameCard:
			cards_collected.append(false)
			cards.append(node)
			var idx = cards_collected.size() - 1
			(node as GameCard).collected.connect(func():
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
	collected_lbl.text = "(%d/%d)" % [num_collected, cards_collected.size()]

func pass_down():
	start_card.grab_focus()
