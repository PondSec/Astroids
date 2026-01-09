extends CanvasLayer

@onready var ai_agent = get_node("/root/AIAgent")

# UI-Elemente
var font: Font
var training_active: bool = true
var generation_label: Label
var agent_label: Label
var fitness_label: Label
var score_label: Label
var info_label: Label

func _ready():
	# Font laden
	font = ThemeDB.fallback_font
	
	# UI Container erstellen
	create_ui()
	
	# Timer für Updates
	var update_timer = Timer.new()
	update_timer.wait_time = 0.1
	update_timer.autostart = true
	update_timer.timeout.connect(_on_update_timer_timeout)
	add_child(update_timer)

func create_ui():
	# Hauptcontainer
	var container = Panel.new()
	container.custom_minimum_size = Vector2(300, 220)
	container.position = Vector2(10, 10)
	container.set("theme_override_styles/panel", create_panel_style())
	add_child(container)
	
	# Titel
	var title = Label.new()
	title.text = "AI TRAINING"
	title.position = Vector2(10, 10)
	title.set("theme_override_fonts/font", font)
	title.set("theme_override_font_sizes/font_size", 20)
	title.set("theme_override_colors/font_color", Color.YELLOW)
	container.add_child(title)
	
	# Generation Label
	generation_label = Label.new()
	generation_label.position = Vector2(10, 40)
	generation_label.set("theme_override_fonts/font", font)
	generation_label.set("theme_override_font_sizes/font_size", 16)
	container.add_child(generation_label)
	
	# Agent Label
	agent_label = Label.new()
	agent_label.position = Vector2(10, 60)
	agent_label.set("theme_override_fonts/font", font)
	agent_label.set("theme_override_font_sizes/font_size", 16)
	container.add_child(agent_label)
	
	# Fitness Label
	fitness_label = Label.new()
	fitness_label.position = Vector2(10, 80)
	fitness_label.set("theme_override_fonts/font", font)
	fitness_label.set("theme_override_font_sizes/font_size", 16)
	container.add_child(fitness_label)
	
	# Score Label
	score_label = Label.new()
	score_label.position = Vector2(10, 100)
	score_label.set("theme_override_fonts/font", font)
	score_label.set("theme_override_font_sizes/font_size", 16)
	container.add_child(score_label)
	
	# Separator
	var separator = HSeparator.new()
	separator.position = Vector2(10, 125)
	separator.size = Vector2(280, 2)
	container.add_child(separator)
	
	# Info Label
	info_label = Label.new()
	info_label.position = Vector2(10, 140)
	info_label.set("theme_override_fonts/font", font)
	info_label.set("theme_override_font_sizes/font_size", 14)
	info_label.text = "Controls:\nS - Save Best Agent\nL - Load Best Agent\nT - Toggle Training\nP - Pause/Resume"
	container.add_child(info_label)
	
	# Status Label
	var status_label = Label.new()
	status_label.position = Vector2(10, 190)
	status_label.set("theme_override_fonts/font", font)
	status_label.set("theme_override_font_sizes/font_size", 14)
	status_label.set("theme_override_colors/font_color", Color.GREEN)
	status_label.text = "Status: TRAINING"
	status_label.name = "status_label"
	container.add_child(status_label)

func create_panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.7)
	style.border_color = Color.WHITE
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	return style

func _on_update_timer_timeout():
	if not is_inside_tree():
		return
	
	# UI aktualisieren
	update_ui()

func update_ui():
	if not ai_agent:
		return
	
	generation_label.text = "Generation: " + str(ai_agent.generation)
	agent_label.text = "Agent: " + str(ai_agent.current_agent_index + 1) + "/" + str(ai_agent.POPULATION_SIZE)
	fitness_label.text = "Best Fitness: " + str(snapped(ai_agent.best_fitness, 0.01))
	score_label.text = "Best Score: " + str(ai_agent.best_score)
	
	# Status aktualisieren
	var status_label = get_node("Panel/status_label") as Label
	if status_label:
		var current_agent = ai_agent.get_current_agent()
		if current_agent:
			if current_agent.is_alive:
				status_label.text = "Status: ALIVE (Fitness: " + str(snapped(current_agent.fitness, 0.01)) + ")"
				status_label.set("theme_override_colors/font_color", Color.GREEN)
			else:
				status_label.text = "Status: DEAD"
				status_label.set("theme_override_colors/font_color", Color.RED)
		else:
			status_label.text = "Status: NO AGENT"
			status_label.set("theme_override_colors/font_color", Color.YELLOW)

func _input(event):
	if event.is_action_pressed("save_ai"):
		ai_agent.save_best_agent()
		show_notification("Best agent saved!")
	
	if event.is_action_pressed("load_ai"):
		if ai_agent.load_best_agent():
			show_notification("Best agent loaded!")
		else:
			show_notification("No saved agent found!")
	
	if event.is_action_pressed("toggle_training"):
		training_active = !training_active
		get_node("Panel").visible = training_active
		show_notification("Training UI: " + ("ON" if training_active else "OFF"))
	
	if event.is_action_pressed("pause_training"):
		var tree = get_tree()
		tree.paused = !tree.paused
		show_notification("Game: " + ("PAUSED" if tree.paused else "RESUMED"))

func show_notification(text: String):
	# Temporäre Benachrichtigung erstellen
	var notification = Label.new()
	notification.text = text
	notification.position = Vector2(get_viewport().size.x / 2 - 100, get_viewport().size.y - 50)
	notification.set("theme_override_fonts/font", font)
	notification.set("theme_override_font_sizes/font_size", 18)
	notification.set("theme_override_colors/font_color", Color.YELLOW)
	notification.name = "notification"
	
	# Alte Benachrichtigung entfernen
	var old_notification = get_node("notification")
	if old_notification:
		old_notification.queue_free()
	
	add_child(notification)
	
	# Timer für automatisches Entfernen
	var timer = Timer.new()
	timer.wait_time = 2.0
	timer.one_shot = true
	timer.timeout.connect(func(): 
		if is_instance_valid(notification):
			notification.queue_free()
		timer.queue_free()
	)
	add_child(timer)
	timer.start()
