extends Control

@export var label: Label

var correct: int = 1;
var init = 0.2
var transit = 0.15
var guess = 0.1
var slip = 0.2
var knowledge = 0;
var prob_next_right = 0;
var url = "http://localhost:11434/api/generate"
var header = ["Content-Type: application/json"]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _generate_new_dialogue(probability_next_right: float) -> void:
	print(probability_next_right)
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(self._http_request_completed)
	var data_to_send = {"model": "qwen3:4b", "prompt": str("Repeat to me back this following number" + str(probability_next_right) + ". in one line. /no_think"), "stream": false}
	var body = JSON.stringify(data_to_send)
	var response = http_request.request(url, header, HTTPClient.METHOD_POST, body)
	if response != OK:
		push_error("An error occurred in HTTP request")

func _http_request_completed(result, response_code, headers, body):
	print("hello")
	print(result)
	print(response_code)
	var json = JSON.new()
	json.parse(body.get_string_from_utf8())
	var response = json.get_data()
	print(response["response"])
	label.text = str(response["response"])

func _on_button_1_pressed() -> void:
	if correct == 1:
		_correct()
	else:
		incorrect()

func _on_button_2_pressed() -> void:
	if correct == 2:
		_correct()
	else:
		incorrect()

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
	_generate_new_dialogue(prob_next_right)
