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
var url = "http://localhost:11434/api/generate"
var header = ["Content-Type: application/json"]
var response_data
var skill: String

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	rng.randomize()
	new_skill_testing()
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _generate_new_dialogue(skill: String, probability_next_right: float) -> void:
	disable_buttons()
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(self._http_request_completed)
	var data_to_send = {"model": "qwen3:4b-instruct",
						"prompt": str("You are an English tutor. This is the skill you must test: " + skill + ". Based off of this Bayesian probability of the student getting the next question correct:" + str(PlayerStats.stats[skill]) + " generate an English question that tests a skill from that list, and its difficulty should correspond to this Bayesian likelihood. The higher the likelihood the more difficult the question should be, and vice versa. Make sure the question gets meaningfully easier if it's lower, like under 30%. And determine an appropriate answer for it. It must be a straight question, no doing A/B/C/D style multiple choice, and both the question and answer must be brief."),
						"format":{"type": "object", "properties": {"question": {"type": "string"}, "answer": {"type":"string"}, "skill_tested":{"type":"string"}}, "required":["question","answer", "skill_tested"]},
						"think": false, 
						"stream": false,  
						"options": {"num_predict": 100, "num_ctx": 1024}, 
						"keep_alive": "10m"}
	var body = JSON.stringify(data_to_send)
	var response = http_request.request(url, header, HTTPClient.METHOD_POST, body)
	if response != OK:
		push_error("An error occurred in HTTP request")

func _http_request_completed(result, response_code, headers, body):
	var json = JSON.new()
	json.parse(body.get_string_from_utf8())
	var response = json.get_data()
	print(response["response"])
	
	# semantic validation to make sure it returned a proper object
	if !(response["response"].contains("}")):
		print("not a full object")
		new_skill_testing()
		return
	
	# making ai generated json a readable object
	response_data = JSON.parse_string(response["response"])
	
	# semantic validation of having skill_tested
	if !("skill_tested" in response_data):
		new_skill_testing()
		return
	
	# semantic validation of skill_tested property
	var generated_skill_valid = false
	for i in PlayerStats.stats_list:
		if i == response_data["skill_tested"]:
			generated_skill_valid = true
	
	if !generated_skill_valid:
		print("no skill valid header")
		new_skill_testing()
		return
		
	# semantic validation, if answer is the same as the question
	if response_data["answer"] == response_data["question"]:
		print("answer is the question")
		new_skill_testing()
		return
	
	generate_incorrect_questions()
	
	draw_generated_qna()
		
func generate_incorrect_questions() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(self._http_second_request_completed)
	var data_to_send = {
		"model": "qwen3:4b-instruct",
		"prompt": str("You are a tutor making comprehension tests for English learning students. The question given is: " + response_data["question"] + " and the corresponding answer is " + response_data["answer"] + ". Generate 3 other answers that are related to " + skill + " but are NOT identical and not the same as the correct answer given. Omit articles like 'a' or 'the' in these answers."),
		"format":{"type": "object", "properties": {"answers": {"type": "array", "items": {"type":"string"}}}, "required": ["answers"]},
		"think": false, 
		"stream": false,  
		"options": {"num_predict": 100, "num_ctx": 1024}, 
		"keep_alive": "10m"
	}
	var body = JSON.stringify(data_to_send)
	http_request.request(url, [], HTTPClient.METHOD_POST, body)


func draw_generated_qna() -> void:
	# change the label to be new question
	label.text = str(response_data["question"])
	
	# change the correct button & update correct answer
	correct = rng.randi_range(1,4)
	for button in ButtonContainer.get_children():
		if button.name.contains(str(correct)):
			button.text = str(response_data["answer"])

	# print player stats
	print(PlayerStats.stats)
	

func draw_incorrect_buttons(data: Dictionary):
	print("drawing incorrect buttons")
	print(data["answers"])
	var i = 0;
	for button in ButtonContainer.get_children():
		if !(button.name.contains(str(correct))):
			button.text = data["answers"][i]
			i += 1
	# enable buttons again
	enable_buttons()

func _http_second_request_completed(result, response_code, headers, body):
	var json = JSON.new()
	json.parse(body.get_string_from_utf8())
	var response = json.get_data()
	
	if !(response["response"].contains("}")):
		new_skill_testing()
		return
		
	var incorrect_response_data = JSON.parse_string(response["response"])
	
	print(incorrect_response_data)
	
	draw_incorrect_buttons(incorrect_response_data)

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
	var prob_know = ((PlayerStats.stats_knowledge[skill]*(1-slip))/((PlayerStats.stats_knowledge[skill]*(1-slip) + (1-PlayerStats.stats_knowledge[skill])*(guess))))
	print("Previous knowledge: ", str(skill) + " is " + str(PlayerStats.stats_knowledge[skill]))
	PlayerStats.stats_knowledge[skill] = prob_know + (1-prob_know) * transit
	print("Current knowledge: ", str(skill) + " is " + str(PlayerStats.stats_knowledge[skill]))
	calc_next_right()
	
func incorrect() -> void:
	var prob_know = ((PlayerStats.stats_knowledge[skill]*(slip))/((PlayerStats.stats_knowledge[skill]*(slip) + (1-PlayerStats.stats_knowledge[skill])*(1-guess))))
	print("Previous knowledge: ", str(skill) + " is " + str(PlayerStats.stats_knowledge[skill]))
	PlayerStats.stats_knowledge[skill] = prob_know + (1-prob_know) * transit
	print("Current knowledge: ", str(skill) + " is " + str(PlayerStats.stats_knowledge[skill]))
	calc_next_right()

func calc_next_right() -> void:
	var prob_next_right = (PlayerStats.stats_knowledge[skill] * (1-slip)) + (1-PlayerStats.stats_knowledge[skill]) * guess
	PlayerStats.stats[skill] = prob_next_right
	print("Probability next is right: ", prob_next_right)
	new_skill_testing()
	
func new_skill_testing() -> void:
	# generate new dialogue based on random skill (in json pipeline later) and player's proficiency in it
	skill = PlayerStats.stats_list.pick_random()
	print("This is the skill being tested: " + skill)
	_generate_new_dialogue(skill, PlayerStats.stats[skill])

func disable_buttons(): 
	print("disabling buttons")
	for button in ButtonContainer.get_children():
		button.process_mode = PROCESS_MODE_DISABLED

func enable_buttons():
	print("enabling buttons")
	for button in ButtonContainer.get_children():
		button.process_mode = PROCESS_MODE_PAUSABLE
