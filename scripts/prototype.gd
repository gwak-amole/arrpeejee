extends Control

var correct: int = 1;
var init = 0.2
var transit = 0.15
var guess = 0.1
var slip = 0.2
var knowledge = 0;
var prob_next_right = 0;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	knowledge = init


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_button_1_pressed() -> void:
	if correct == 1:
		_correct()
	else:
		incorrect()


func _on_button_2_pressed() -> void:
	if correct == 2:
		_correct()
	else:
		incorrect() # Replace with function body.


func _on_button_3_pressed() -> void:
	if correct == 3:
		_correct()
	else:
		incorrect() # Replace with function body.


func _on_button_4_pressed() -> void:
	if correct == 4:
		_correct()
	else:
		incorrect() # Replace with function body.

func _correct() -> void:
	var prob_know = ((knowledge*(1-slip))/((knowledge*(1-slip) + (1-knowledge)*(guess))))
	print("Previous knowledge: ", knowledge)
	knowledge = prob_know + (1-prob_know) * transit
	print("Current knowledge: ", knowledge)
	calc_next_right()
	
func incorrect() -> void:
	var prob_know = ((knowledge*(slip))/((knowledge*(slip) + (1-knowledge)*(1-guess))))
	print("Previous knowledge: ", knowledge)
	knowledge = prob_know + (1-prob_know) * transit
	print("Current knowledge: ", knowledge)
	calc_next_right()

func calc_next_right() -> void:
	prob_next_right = (knowledge * (1-slip)) + (1-knowledge) * guess
	print("Probability next is right: ", prob_next_right)
