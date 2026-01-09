extends Node

@onready var ai_agent = get_node("/root/AIAgent")

var agent_start_time: float = 0.0
var agent_score_start: int = 0
var asteroids_destroyed: int = 0
var decision_timer: float = 0.0
var decision_interval: float = 0.1
var is_active: bool = false
var current_game: Node = null

func _ready():
	set_process(false)  # Standardmäßig nicht aktiv
	print("AI Controller loaded")

func start_training():
	is_active = true
	set_process(true)
	print("AI Training started")

func stop_training():
	is_active = false
	set_process(false)
	print("AI Training stopped")

func _process(delta):
	if not is_active:
		return
	
	# Versuche, das Spiel zu finden, wenn wir es noch nicht haben
	if not current_game:
		find_current_game()
		if not current_game:
			return
	
	decision_timer += delta
	
	if decision_timer >= decision_interval:
		decision_timer = 0.0
		
		# Prüfe ob Spiel läuft
		if not is_game_running():
			return
		
		make_decision()

func find_current_game():
	# Versuche, das Hauptspiel zu finden
	current_game = get_tree().current_scene
	
	# Alternative: Suche nach einem Node mit dem Namen "Main"
	if not current_game or not current_game.has_method("_ready"):
		var main_node = get_node("/root/Main")
		if main_node:
			current_game = main_node
	
	if current_game:
		print("Game found: ", current_game.name)
	else:
		print("WARNING: Could not find game node")

func is_game_running() -> bool:
	if not current_game:
		return false
	
	# Prüfe verschiedene mögliche Spielzustände
	var game_running = true
	var in_start_menu = false
	var in_pause_menu = false
	
	# Check for game_running property
	if "game_running" in current_game:
		game_running = current_game.game_running
	
	# Check for menu states
	if "in_start_menu" in current_game:
		in_start_menu = current_game.in_start_menu
	
	if "in_pause_menu" in current_game:
		in_pause_menu = current_game.in_pause_menu
	
	# Das Spiel läuft nur, wenn es nicht in einem Menü ist
	return game_running and not in_start_menu and not in_pause_menu

func make_decision():
	var state = ai_agent.get_game_state()
	var outputs = ai_agent.decide_action(state)
	
	if outputs.size() < 5:
		return
	
	# Finde den Spieler
	var player = find_player()
	if not player:
		return
	
	# Threshold für Aktionen
	var thrust_threshold = 0.7
	var rotate_threshold = 0.6
	var shoot_threshold = 0.8
	
	# Thrust - Vorwärtsbewegung
	if outputs[0] > thrust_threshold:
		if "velocity" in player and "rotation" in player:
			var thrust_vector = Vector2(0, -1).rotated(player.rotation)
			player.velocity += thrust_vector * 400 * decision_interval
	
	# Rotation links
	if outputs[1] > rotate_threshold:
		if "rotation_speed" in player and "rotation" in player:
			player.rotation -= player.rotation_speed * decision_interval
	
	# Rotation rechts
	if outputs[2] > rotate_threshold:
		if "rotation_speed" in player and "rotation" in player:
			player.rotation += player.rotation_speed * decision_interval
	
	# Schießen
	if outputs[3] > shoot_threshold:
		if current_game and current_game.has_method("spawn_bullet"):
			var bullet_direction = Vector2(0, -1).rotated(player.rotation)
			var bullet_pos = player.position + bullet_direction * 20
			current_game.spawn_bullet(bullet_pos, bullet_direction)

func find_player():
	if not current_game:
		return null
	
	# 1. Direkt als Kind mit Namen "Player"
	if current_game.has_node("Player"):
		var player = current_game.get_node("Player")
		if is_instance_valid(player):
			return player
	
	# 2. Durch Suche in allen Children
	for child in current_game.get_children():
		if is_instance_valid(child):
			# Prüfe auf typische Player-Eigenschaften
			if "velocity" in child and "rotation" in child and "radius" in child:
				return child
	
	# 3. Suche im gesamten Baum nach "player" group
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		return players[0]
	
	# 4. Suche nach Skript mit shoot-Methode
	for node in get_tree().get_nodes_in_group("nodes"):
		if node and node.has_method("shoot"):
			return node
	
	return null

func start_agent_session():
	if not ai_agent:
		print("ERROR: AI Agent not found!")
		return
	
	var agent = ai_agent.get_current_agent()
	if agent:
		agent.is_alive = true
		agent_start_time = Time.get_ticks_msec() / 1000.0
		
		# Versuche, den aktuellen Score zu bekommen
		if current_game and "score" in current_game:
			agent_score_start = current_game.score
		else:
			agent_score_start = 0
			
		asteroids_destroyed = 0
		print("Agent session started - Agent ", ai_agent.current_agent_index + 1)

func end_agent_session():
	if not ai_agent:
		return
	
	var agent = ai_agent.get_current_agent()
	if agent and agent.is_alive:
		agent.is_alive = false
		
		var time_alive = Time.get_ticks_msec() / 1000.0 - agent_start_time
		var score_gained = 0
		
		# Hole den aktuellen Score
		if current_game and "score" in current_game:
			score_gained = current_game.score - agent_score_start
		
		ai_agent.update_fitness(score_gained, time_alive, asteroids_destroyed)
		
		print("Agent session ended.")
		print("  Time alive: ", snapped(time_alive, 0.1), "s")
		print("  Score gained: ", score_gained)
		print("  Asteroids destroyed: ", asteroids_destroyed)
		print("  Fitness: ", snapped(agent.fitness, 0.01))
		
		# Move to next agent after delay
		await get_tree().create_timer(0.5).timeout
		ai_agent.next_agent()
		reset_for_next_agent()

func reset_for_next_agent():
	# Reset game for next agent
	if current_game and current_game.has_method("start_game"):
		print("Restarting game for next agent...")
		current_game.start_game()
	
	# Warte kurz, dann starte neue Session
	await get_tree().create_timer(0.5).timeout
	start_agent_session()

func on_asteroid_destroyed():
	asteroids_destroyed += 1

func on_player_destroyed():
	print("Player destroyed - ending agent session")
	end_agent_session()

# Öffentliche Methoden, die von main.gd aufgerufen werden können
func connect_to_game(game_node: Node):
	current_game = game_node
	print("Connected to game: ", game_node.name)

func disconnect_from_game():
	current_game = null
	print("Disconnected from game")

# Debug-Funktion
func print_status():
	print("=== AI Controller Status ===")
	print("Active: ", is_active)
	print("Current Game: ", current_game.name if current_game else "None")
	print("Decision Timer: ", decision_timer)
	print("Asteroids Destroyed: ", asteroids_destroyed)
	
	if ai_agent:
		var agent = ai_agent.get_current_agent()
		if agent:
			print("Current Agent: ", ai_agent.current_agent_index + 1)
			print("Agent Alive: ", agent.is_alive)
			print("Agent Fitness: ", agent.fitness)
