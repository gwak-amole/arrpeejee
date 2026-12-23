extends Control

@export var label: Label
@export var button1: Button
@export var button2: Button
@export var button3: Button
@export var button4: Button
@export var ButtonContainer: VBoxContainer
var rng = RandomNumberGenerator.new()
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
	rng.randomize()
	knowledge = init
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _generate_new_dialogue(probability_next_right: float) -> void:
	print(probability_next_right)
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(self._http_request_completed)
	var data_to_send = {"model": "qwen3:4b-instruct",
						"prompt": str("You are an English tutor. You must choose one of these skills: [fundamental_vocab, directions, food, daily_activities, time_numbers, places_objects, present_tense, past_tense, future_expressions, first_person, second_person, third_person, questions, negation, asking_for_help, following_instructions] Based off of this Bayesian probability of the student getting the next question correct:" + str(probability_next_right) + " generate an English question that tests a skill from that list, and its difficulty should correspond to this Bayesian likelihood. The higher the likelihood the more difficult the question should be, and vice versa. Make sure the question gets meaningfully easier if it's lower, like under 30%. Just one line for this question. And right next to it write an appropriate answer."),
						"format":{"type": "object", "properties": {"question": {"type": "string"}, "answer": {"type":"string"}, "skill_tested":{"type":"string"}}, "required":["question","answer", "skill_tested"]},
						"think": false, 
						"stream": false,  
						"options": {"num_predict": 100, "num_ctx": 2048}, 
						"keep_alive": "10m"}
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
	
	# making ai generated json a readable object
	var response_data = JSON.parse_string(response["response"])
	
	# change the label to be new question
	label.text = str(response_data["question"])
	
	# change the correct button & update correct answer
	correct = rng.randi_range(1,4)
	for button in ButtonContainer.get_children():
		if button.name.contains(str(correct)):
			button.text = str(response_data["answer"])
	
	# to see how long it takes
	print("Total: ", response["total_duration"] / 1e9, " seconds")
	print("Loading: ", response["load_duration"] / 1e9, " seconds")
	print("Generation: ", response["eval_duration"] / 1e9, " seconds")
	print("Tokens generated: ", response["eval_count"])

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
