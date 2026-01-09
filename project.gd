extends Node

func _ready():
	setup_input()

func setup_input():
	var input_map = InputMap
	
	var actions = [
		"rotate_left", "rotate_right", "thrust", 
		"shoot", "restart", "pause",
		"rotate_left_wasd", "rotate_right_wasd", "thrust_wasd",
		"ui_up", "ui_down", "ui_accept", "ui_cancel"
	]
	
	for action in actions:
		if not input_map.has_action(action):
			input_map.add_action(action)
	
	# Bewegung
	var left_event = InputEventKey.new()
	left_event.keycode = KEY_LEFT
	input_map.action_add_event("rotate_left", left_event)
	
	var right_event = InputEventKey.new()
	right_event.keycode = KEY_RIGHT
	input_map.action_add_event("rotate_right", right_event)
	
	var thrust_event = InputEventKey.new()
	thrust_event.keycode = KEY_UP
	input_map.action_add_event("thrust", thrust_event)
	
	# WASD
	var a_event = InputEventKey.new()
	a_event.keycode = KEY_A
	input_map.action_add_event("rotate_left_wasd", a_event)
	input_map.action_add_event("rotate_left", a_event)
	
	var d_event = InputEventKey.new()
	d_event.keycode = KEY_D
	input_map.action_add_event("rotate_right_wasd", d_event)
	input_map.action_add_event("rotate_right", d_event)
	
	var w_event = InputEventKey.new()
	w_event.keycode = KEY_W
	input_map.action_add_event("thrust_wasd", w_event)
	input_map.action_add_event("thrust", w_event)
	
	# Schießen
	var shoot_event = InputEventKey.new()
	shoot_event.keycode = KEY_SPACE
	input_map.action_add_event("shoot", shoot_event)
	
	var ctrl_event = InputEventKey.new()
	ctrl_event.keycode = KEY_CTRL
	input_map.action_add_event("shoot", ctrl_event)
	
	# Pause
	var pause_event = InputEventKey.new()
	pause_event.keycode = KEY_ESCAPE
	input_map.action_add_event("pause", pause_event)
	
	var p_event = InputEventKey.new()
	p_event.keycode = KEY_P
	input_map.action_add_event("pause", p_event)
	
	# Restart
	var restart_event = InputEventKey.new()
	restart_event.keycode = KEY_R
	input_map.action_add_event("restart", restart_event)
	
	# Menü-Navigation
	var up_event = InputEventKey.new()
	up_event.keycode = KEY_UP
	input_map.action_add_event("ui_up", up_event)
	
	var down_event = InputEventKey.new()
	down_event.keycode = KEY_DOWN
	input_map.action_add_event("ui_down", down_event)
	
	var accept_event = InputEventKey.new()
	accept_event.keycode = KEY_ENTER
	input_map.action_add_event("ui_accept", accept_event)
	
	var cancel_event = InputEventKey.new()
	cancel_event.keycode = KEY_ESCAPE
	input_map.action_add_event("ui_cancel", cancel_event)
	
	# AI Controls
	var save_event = InputEventKey.new()
	save_event.keycode = KEY_O
	input_map.action_add_event("save_ai", save_event)
	
	var load_event = InputEventKey.new()
	load_event.keycode = KEY_L
	input_map.action_add_event("load_ai", load_event)
	
	var toggle_event = InputEventKey.new()
	toggle_event.keycode = KEY_T
	input_map.action_add_event("toggle_training", toggle_event)
