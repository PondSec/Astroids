extends Node

# Neural Network Implementation
class NeuralNetwork:
	var input_nodes: int
	var hidden_nodes: int
	var output_nodes: int
	var weights_ih: Array
	var weights_ho: Array
	var bias_h: Array
	var bias_o: Array
	var learning_rate: float = 0.1
	
	func _init(input: int, hidden: int, output: int):
		input_nodes = input
		hidden_nodes = hidden
		output_nodes = output
		
		# Initialize weights and biases with correct dimensions
		weights_ih = []
		weights_ho = []
		bias_h = []
		bias_o = []
		
		# Input to Hidden weights (hidden_nodes x input_nodes)
		for i in range(hidden_nodes):
			var row = []
			for j in range(input_nodes):
				row.append(randf_range(-1, 1))
			weights_ih.append(row)
		
		# Hidden to Output weights (output_nodes x hidden_nodes)
		for i in range(output_nodes):
			var row = []
			for j in range(hidden_nodes):
				row.append(randf_range(-1, 1))
			weights_ho.append(row)
		
		# Biases for hidden layer
		for i in range(hidden_nodes):
			bias_h.append(randf_range(-1, 1))
		
		# Biases for output layer
		for i in range(output_nodes):
			bias_o.append(randf_range(-1, 1))
	
	func sigmoid(x: float) -> float:
		return 1.0 / (1.0 + exp(-x))
	
	func dsigmoid(y: float) -> float:
		return y * (1.0 - y)
	
	func predict(input_array: Array) -> Array:
		# Sicherstellen, dass input_array die richtige Größe hat
		var inputs = []
		if input_array.size() < input_nodes:
			# Auffüllen mit Nullen
			for i in range(input_nodes):
				if i < input_array.size():
					inputs.append(float(input_array[i]))
				else:
					inputs.append(0.0)
		else:
			inputs = input_array.slice(0, input_nodes).duplicate()
		
		# Calculate hidden layer
		var hidden = []
		for i in range(hidden_nodes):
			var sum = 0.0
			# Sicherstellen, dass weights_ih[i] existiert
			if i < weights_ih.size():
				for j in range(input_nodes):
					if j < weights_ih[i].size() and j < inputs.size():
						sum += inputs[j] * weights_ih[i][j]
			sum += bias_h[i] if i < bias_h.size() else 0.0
			hidden.append(tanh(sum))
		
		# Calculate output layer
		var outputs = []
		for i in range(output_nodes):
			var sum = 0.0
			# Sicherstellen, dass weights_ho[i] existiert
			if i < weights_ho.size():
				for j in range(hidden_nodes):
					if j < weights_ho[i].size() and j < hidden.size():
						sum += hidden[j] * weights_ho[i][j]
			sum += bias_o[i] if i < bias_o.size() else 0.0
			outputs.append(sigmoid(sum))
		
		return outputs
	
	func train(input_array: Array, target_array: Array):
		# Feed forward mit Sicherheitsprüfungen
		var inputs = []
		if input_array.size() < input_nodes:
			for i in range(input_nodes):
				if i < input_array.size():
					inputs.append(float(input_array[i]))
				else:
					inputs.append(0.0)
		else:
			inputs = input_array.slice(0, input_nodes).duplicate()
		
		# Ensure target array has correct size
		var targets = []
		if target_array.size() < output_nodes:
			for i in range(output_nodes):
				if i < target_array.size():
					targets.append(float(target_array[i]))
				else:
					targets.append(0.0)
		else:
			targets = target_array.slice(0, output_nodes).duplicate()
		
		# Hidden layer
		var hidden = []
		var hidden_raw = []
		for i in range(hidden_nodes):
			var sum = 0.0
			if i < weights_ih.size():
				for j in range(input_nodes):
					if j < weights_ih[i].size() and j < inputs.size():
						sum += inputs[j] * weights_ih[i][j]
			sum += bias_h[i] if i < bias_h.size() else 0.0
			hidden_raw.append(sum)
			hidden.append(tanh(sum))
		
		# Output layer
		var outputs = []
		var outputs_raw = []
		for i in range(output_nodes):
			var sum = 0.0
			if i < weights_ho.size():
				for j in range(hidden_nodes):
					if j < weights_ho[i].size() and j < hidden.size():
						sum += hidden[j] * weights_ho[i][j]
			sum += bias_o[i] if i < bias_o.size() else 0.0
			outputs_raw.append(sum)
			outputs.append(sigmoid(sum))
		
		# Backpropagation
		var output_errors = []
		for i in range(output_nodes):
			var error = targets[i] - outputs[i] if i < targets.size() and i < outputs.size() else 0.0
			output_errors.append(error)
		
		var output_gradients = []
		for i in range(output_nodes):
			if i < outputs.size() and i < output_errors.size():
				var gradient = output_errors[i] * dsigmoid(outputs[i])
				output_gradients.append(gradient * learning_rate)
			else:
				output_gradients.append(0.0)
		
		var hidden_errors = []
		for i in range(hidden_nodes):
			var error = 0.0
			for j in range(output_nodes):
				if j < output_gradients.size() and j < weights_ho.size() and i < weights_ho[j].size():
					error += output_gradients[j] * weights_ho[j][i]
			hidden_errors.append(error)
		
		var hidden_gradients = []
		for i in range(hidden_nodes):
			if i < hidden.size() and i < hidden_errors.size():
				var gradient = hidden_errors[i] * (1.0 - hidden[i] * hidden[i])
				hidden_gradients.append(gradient * learning_rate)
			else:
				hidden_gradients.append(0.0)
		
		# Update weights and biases with bounds checking
		# Update weights_ho
		for i in range(output_nodes):
			if i < weights_ho.size():
				for j in range(hidden_nodes):
					if j < weights_ho[i].size() and j < hidden.size() and i < output_gradients.size():
						weights_ho[i][j] += output_gradients[i] * hidden[j]
		
		# Update weights_ih
		for i in range(hidden_nodes):
			if i < weights_ih.size():
				for j in range(input_nodes):
					if j < weights_ih[i].size() and j < inputs.size() and i < hidden_gradients.size():
						weights_ih[i][j] += hidden_gradients[i] * inputs[j]
		
		# Update biases
		for i in range(output_nodes):
			if i < bias_o.size() and i < output_gradients.size():
				bias_o[i] += output_gradients[i]
		
		for i in range(hidden_nodes):
			if i < bias_h.size() and i < hidden_gradients.size():
				bias_h[i] += hidden_gradients[i]
	
	func mutate(rate: float):
		# Mutate weights_ih
		for i in range(hidden_nodes):
			if i < weights_ih.size():
				for j in range(input_nodes):
					if j < weights_ih[i].size():
						if randf() < rate:
							weights_ih[i][j] += randf_range(-0.1, 0.1)
		
		# Mutate weights_ho
		for i in range(output_nodes):
			if i < weights_ho.size():
				for j in range(hidden_nodes):
					if j < weights_ho[i].size():
						if randf() < rate:
							weights_ho[i][j] += randf_range(-0.1, 0.1)
		
		# Mutate biases
		for i in range(hidden_nodes):
			if i < bias_h.size():
				if randf() < rate:
					bias_h[i] += randf_range(-0.1, 0.1)
		
		for i in range(output_nodes):
			if i < bias_o.size():
				if randf() < rate:
					bias_o[i] += randf_range(-0.1, 0.1)
	
	func print_debug_info():
		print("=== Neural Network Debug ===")
		print("Input nodes: ", input_nodes)
		print("Hidden nodes: ", hidden_nodes)
		print("Output nodes: ", output_nodes)
		print("weights_ih size: ", weights_ih.size(), "x", (weights_ih[0].size() if weights_ih.size() > 0 else 0))
		print("weights_ho size: ", weights_ho.size(), "x", (weights_ho[0].size() if weights_ho.size() > 0 else 0))
		print("bias_h size: ", bias_h.size())
		print("bias_o size: ", bias_o.size())

class Agent:
	var brain: NeuralNetwork
	var fitness: float = 0.0
	var score: int = 0
	var lifetime: float = 0.0
	var is_alive: bool = true
	
	func _init(input_nodes: int, hidden_nodes: int, output_nodes: int):
		brain = NeuralNetwork.new(input_nodes, hidden_nodes, output_nodes)
	
	func copy() -> Agent:
		var new_agent = Agent.new(brain.input_nodes, brain.hidden_nodes, brain.output_nodes)
		# Deep copy weights and biases
		new_agent.brain.weights_ih = brain.weights_ih.duplicate(true)
		new_agent.brain.weights_ho = brain.weights_ho.duplicate(true)
		new_agent.brain.bias_h = brain.bias_h.duplicate(true)
		new_agent.brain.bias_o = brain.bias_o.duplicate(true)
		return new_agent

# Genetic Algorithm
var POPULATION_SIZE = 50
var MUTATION_RATE = 0.1
var ELITISM_COUNT = 5

var agents: Array[Agent] = []
var current_agent_index: int = 0
var generation: int = 1
var best_fitness: float = 0.0
var best_score: int = 0

# Training parameters
var input_nodes = 20  # Anzahl der Inputs
var hidden_nodes = 16
var output_nodes = 5  # [thrust, rotate_left, rotate_right, shoot, none]

# Auto-save settings
var AUTO_SAVE_INTERVAL = 60  # Sekunden zwischen Auto-Saves
var auto_save_timer: float = 0.0
var should_auto_save: bool = true
var last_auto_save_generation: int = 0
var best_agent_ever: Agent = null
var best_agent_fitness: float = 0.0

func _ready():
	# Zuerst versuchen, gespeicherten Zustand zu laden
	if load_saved_state():
		print("Gespeicherter Zustand erfolgreich geladen!")
		print("Generation: ", generation)
		print("Beste Fitness: ", best_fitness)
		print("Bester Score: ", best_score)
	else:
		# Falls keine gespeicherten Daten: Neu starten
		initialize_population()
		print("Neue Population initialisiert")
	
	# Auto-save Timer starten
	set_process(true)
	
	# Besten Agenten initialisieren
	if agents.size() > 0:
		best_agent_ever = agents[0].copy()
		best_agent_fitness = 0.0

func _process(delta):
	# Auto-save alle X Sekunden
	if should_auto_save:
		auto_save_timer += delta
		if auto_save_timer >= AUTO_SAVE_INTERVAL:
			auto_save_timer = 0.0
			auto_save_best_agent()

func initialize_population():
	agents.clear()
	for i in range(POPULATION_SIZE):
		var agent = Agent.new(input_nodes, hidden_nodes, output_nodes)
		agents.append(agent)
	current_agent_index = 0
	generation = 1
	best_fitness = 0.0
	best_score = 0

func get_current_agent() -> Agent:
	if current_agent_index < agents.size():
		return agents[current_agent_index]
	return null

func next_agent():
	if current_agent_index >= agents.size() - 1:
		evolve_population()
	else:
		current_agent_index += 1

func get_game_state() -> Array:
	# Collect all game state information for the neural network
	var state = []
	
	var game = get_node("/root/Main")
	if not game or not game is Node2D:
		# Return empty array with correct size
		for i in range(input_nodes):
			state.append(0.0)
		return state
	
	# Player position and velocity (normalized)
	var player = game.get_node("Player")
	if player and is_instance_valid(player):
		var viewport_size = get_viewport().size
		state.append(player.position.x / viewport_size.x)
		state.append(player.position.y / viewport_size.y)
		state.append(player.velocity.x / 500.0)
		state.append(player.velocity.y / 500.0)
		state.append(sin(player.rotation))
		state.append(cos(player.rotation))
	else:
		for i in range(6):
			state.append(0.0)
	
	# Closest asteroid information (up to 4 asteroids)
	var asteroids = []
	if "asteroids" in game:
		asteroids = game.asteroids
	elif game.has_method("get_asteroids"):
		asteroids = game.get_asteroids()
	
	var asteroid_count = min(asteroids.size(), 4)
	var player_pos = player.position if player and is_instance_valid(player) else Vector2.ZERO
	
	for i in range(asteroid_count):
		var asteroid = asteroids[i]
		if is_instance_valid(asteroid):
			# Relative position
			var rel_pos = asteroid.position - player_pos
			state.append(rel_pos.x / 1000.0)
			state.append(rel_pos.y / 1000.0)
			# Velocity
			state.append(asteroid.velocity.x / 200.0)
			state.append(asteroid.velocity.y / 200.0)
			# Size (normalized)
			state.append(asteroid.radius / 50.0)
		else:
			for j in range(5):
				state.append(0.0)
	
	# Fill remaining slots with zeros to reach input_nodes
	while state.size() < input_nodes:
		state.append(0.0)
	
	# Ensure we don't return more than input_nodes
	return state.slice(0, input_nodes)

func decide_action(state: Array) -> Array:
	var agent = get_current_agent()
	if agent and agent.is_alive:
		var outputs = agent.brain.predict(state)
		# Ensure we return exactly output_nodes values
		if outputs.size() < output_nodes:
			for i in range(output_nodes - outputs.size()):
				outputs.append(0.0)
		return outputs.slice(0, output_nodes)
	else:
		# Return neutral outputs if no agent
		var neutral_outputs = []
		for i in range(output_nodes):
			neutral_outputs.append(0.0)
		return neutral_outputs

func update_fitness(score: int, time_alive: float, asteroids_destroyed: int):
	var agent = get_current_agent()
	if agent:
		# Verbesserte Fitness-Berechnung für schnelleres Lernen
		var base_rewards = (
			score * 20.0 +                    # Viel mehr für Score-Punkte
			time_alive * 15.0 +               # Mehr fürs Überleben
			asteroids_destroyed * 100.0       # Viel mehr für Asteroiden
		)
		
		# Bonus für Fortschritt
		var progress_bonus = 0.0
		if score > 0:
			progress_bonus = sqrt(score) * 5.0
		
		# Bonus für Effizienz
		var efficiency_bonus = 0.0
		if time_alive > 0 and asteroids_destroyed > 0:
			efficiency_bonus = (asteroids_destroyed / time_alive) * 50.0
		
		# Überlebens-Bonus (exponentiell für längeres Überleben)
		var survival_bonus = 0.0
		if time_alive > 5.0:
			survival_bonus = pow(time_alive - 4.0, 1.5) * 10.0
		
		# Gesamt-Fitness
		agent.fitness = max(0.1,
			base_rewards + 
			progress_bonus + 
			efficiency_bonus + 
			survival_bonus
		)
		
		agent.score = score
		
		# Prüfe, ob dies der beste Agent aller Zeiten ist
		if agent.fitness > best_agent_fitness:
			best_agent_fitness = agent.fitness
			best_agent_ever = agent.copy()
			print("🔥 NEUER BESTER AGENT! Fitness: ", best_agent_fitness)
		
		# Debug-Ausgabe (nur für die besten 10% der Fitness)
		if agent.fitness > best_fitness * 0.9:
			print("Fitness: ", int(agent.fitness), 
				" | Time: ", snapped(time_alive, 0.1), 
				"s | Asteroids: ", asteroids_destroyed,
				" | Score: ", score)

func evolve_population():
	# Sort agents by fitness
	agents.sort_custom(func(a, b): return a.fitness > b.fitness)
	
	# Update best stats
	if agents.size() > 0:
		var current_best = agents[0]
		if current_best.fitness > best_fitness:
			best_fitness = current_best.fitness
			best_score = current_best.score
			print("🎯 Generation ", generation, " Beste Fitness: ", best_fitness, " Score: ", best_score)
	
	# Create next generation
	var next_generation = []
	
	# Elitism: keep the best agents
	for i in range(ELITISM_COUNT):
		if i < agents.size():
			var elite = agents[i].copy()
			next_generation.append(elite)
	
	# Fill rest with crossover and mutation
	while next_generation.size() < POPULATION_SIZE:
		# Tournament selection
		var parent1 = tournament_selection()
		var parent2 = tournament_selection()
		
		var child = crossover(parent1, parent2)
		child.brain.mutate(MUTATION_RATE)
		
		next_generation.append(child)
	
	agents = next_generation
	current_agent_index = 0
	generation += 1
	
	# Auto-save bei jeder neuen Generation
	if generation - last_auto_save_generation >= 10:  # Alle 10 Generationen
		auto_save_best_agent()
		last_auto_save_generation = generation

func tournament_selection() -> Agent:
	var tournament_size = min(5, agents.size())
	var tournament = []
	
	for i in range(tournament_size):
		var random_index = randi() % agents.size()
		tournament.append(agents[random_index])
	
	tournament.sort_custom(func(a, b): return a.fitness > b.fitness)
	return tournament[0].copy()

func crossover(parent1: Agent, parent2: Agent) -> Agent:
	var child = Agent.new(input_nodes, hidden_nodes, output_nodes)
	
	# Uniform crossover for weights_ih
	for i in range(hidden_nodes):
		for j in range(input_nodes):
			if randf() < 0.5:
				child.brain.weights_ih[i][j] = parent1.brain.weights_ih[i][j]
			else:
				child.brain.weights_ih[i][j] = parent2.brain.weights_ih[i][j]
	
	# Uniform crossover for weights_ho
	for i in range(output_nodes):
		for j in range(hidden_nodes):
			if randf() < 0.5:
				child.brain.weights_ho[i][j] = parent1.brain.weights_ho[i][j]
			else:
				child.brain.weights_ho[i][j] = parent2.brain.weights_ho[i][j]
	
	# Crossover for biases
	for i in range(hidden_nodes):
		if randf() < 0.5:
			child.brain.bias_h[i] = parent1.brain.bias_h[i]
		else:
			child.brain.bias_h[i] = parent2.brain.bias_h[i]
	
	for i in range(output_nodes):
		if randf() < 0.5:
			child.brain.bias_o[i] = parent1.brain.bias_o[i]
		else:
			child.brain.bias_o[i] = parent2.brain.bias_o[i]
	
	return child

# =============================================
# AUTO-SAVE & AUTO-LOAD FUNKTIONEN
# =============================================

func auto_save_best_agent():
	if best_agent_ever:
		save_agent_to_file(best_agent_ever, "user://best_agent_auto.json")
		print("💾 Auto-Save: Bester Agent gespeichert (Gen ", generation, ")")

func save_best_agent_manual():
	if agents.size() > 0:
		# Speichere den besten Agenten der aktuellen Generation
		agents.sort_custom(func(a, b): return a.fitness > b.fitness)
		save_agent_to_file(agents[0], "user://best_agent_manual.json")
		print("💾 Manueller Save: Bester Agent gespeichert")

func save_agent_to_file(agent: Agent, filepath: String):
	var save_data = {
		"generation": generation,
		"best_fitness": best_fitness,
		"best_score": best_score,
		"best_agent_fitness": best_agent_fitness,
		"input_nodes": input_nodes,
		"hidden_nodes": hidden_nodes,
		"output_nodes": output_nodes,
		"weights_ih": agent.brain.weights_ih,
		"weights_ho": agent.brain.weights_ho,
		"bias_h": agent.brain.bias_h,
		"bias_o": agent.brain.bias_o,
		"save_timestamp": Time.get_datetime_string_from_system(),
		"total_generations": generation
	}
	
	var file = FileAccess.open(filepath, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		print("Agent erfolgreich gespeichert: ", filepath)
		return true
	else:
		print("ERROR: Konnte Agent nicht speichern: ", filepath)
		return false

func load_saved_state() -> bool:
	# Zuerst versuchen, auto-save zu laden
	if load_agent_from_file("user://best_agent_auto.json"):
		return true
	
	# Falls kein auto-save, versuche manuellen save
	if load_agent_from_file("user://best_agent_manual.json"):
		return true
	
	# Falls kein save existiert
	return false

func load_agent_from_file(filepath: String) -> bool:
	if not FileAccess.file_exists(filepath):
		print("Keine gespeicherte Datei gefunden: ", filepath)
		return false
	
	var file = FileAccess.open(filepath, FileAccess.READ)
	if file:
		var content = file.get_as_text()
		var data = JSON.parse_string(content)
		
		if data:
			# Update configuration
			if "input_nodes" in data:
				input_nodes = data.input_nodes
			if "hidden_nodes" in data:
				hidden_nodes = data.hidden_nodes
			if "output_nodes" in data:
				output_nodes = data.output_nodes
			
			# Create agent with loaded data
			var loaded_agent = Agent.new(input_nodes, hidden_nodes, output_nodes)
			loaded_agent.brain.weights_ih = data.weights_ih
			loaded_agent.brain.weights_ho = data.weights_ho
			loaded_agent.brain.bias_h = data.bias_h
			loaded_agent.brain.bias_o = data.bias_o
			
			# Update stats
			if "best_fitness" in data:
				best_fitness = data.best_fitness
			if "best_score" in data:
				best_score = data.best_score
			if "best_agent_fitness" in data:
				best_agent_fitness = data.best_agent_fitness
			if "generation" in data:
				generation = data.generation
			if "total_generations" in data:
				generation = data.total_generations
			
			# Set as best agent ever
			best_agent_ever = loaded_agent.copy()
			
			# Create population from loaded agent
			agents.clear()
			for i in range(POPULATION_SIZE):
				var new_agent = loaded_agent.copy()
				# Leichte Mutation für Vielfalt
				if i > 0:  # Erster Agent bleibt original
					new_agent.brain.mutate(MUTATION_RATE * 0.5)
				agents.append(new_agent)
			
			current_agent_index = 0
			
			print("✅ Agent erfolgreich geladen: ", filepath)
			if "save_timestamp" in data:
				print("   Gespeichert am: ", data.save_timestamp)
			print("   Generation: ", generation)
			print("   Beste Fitness: ", best_fitness)
			print("   Bester Score: ", best_score)
			return true
		else:
			print("ERROR: Konnte Agent-Daten nicht parsen: ", filepath)
	else:
		print("ERROR: Konnte Datei nicht öffnen: ", filepath)
	
	return false

func _notification(what):
	# Wird aufgerufen wenn das Spiel beendet wird
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		print("🎮 Spiel wird beendet - speichere besten Agenten...")
		auto_save_best_agent()

func print_status():
	print("=== AI Agent Status ===")
	print("Generation: ", generation)
	print("Current Agent Index: ", current_agent_index)
	print("Population Size: ", agents.size())
	print("Best Fitness (current gen): ", best_fitness)
	print("Best Score (current gen): ", best_score)
	print("Best Agent Ever Fitness: ", best_agent_fitness)
	
	var agent = get_current_agent()
	if agent:
		print("Current Agent Alive: ", agent.is_alive)
		print("Current Agent Fitness: ", agent.fitness)
		print("Current Agent Score: ", agent.score)
