extends Node2D

var player_scene = load("res://player.gd")
var asteroid_scene = load("res://asteroid.gd")
var bullet_scene = load("res://bullet.gd")
var boss_scene = load("res://boss.gd")
var background_scene = load("res://background.gd")
var background

var ai_controller
var player
var asteroids = []
var bullets = []
var enemy_bullets = []  # Separate Liste für Boss-Geschosse
var boss = null
var score = 0
var lives = 3
var game_running = false
var level = 1
var level_active = false
var level_complete = false
var level_start_time = 0
var level_message_timer = 0
var boss_active = false
var boss_health = 0
var particles = []

# Menü-Variablen
var in_start_menu = true
var in_pause_menu = false
var menu_selection = 0
var menu_options = ["START GAME", "QUIT"]

# Schwierigkeitsvariablen
var base_asteroids = 4
var current_asteroids = 0
var asteroid_speed_multiplier = 1.0
var enemy_asteroids_active = false
var asteroid_acceleration = 0
var max_level_asteroids = 15

@onready var screen_size = get_viewport_rect().size
@onready var font = ThemeDB.fallback_font

# Füge diese Variable hinzu:
var screen_shake_intensity = 0.0
var screen_shake_decay = 8.0

# Diese Funktion:
func add_screen_shake(amount):
	screen_shake_intensity = min(screen_shake_intensity + amount, 15.0)

func _ready():
	randomize()
	
	# Hintergrund erstellen
	background = background_scene.new()
	add_child(background)
	move_child(background, 0)  # Ganz nach hinten
	
	ai_controller = get_node("/root/AIController")
	
	show_start_menu()

func get_camera_offset():
	# Gibt einen leichten Offset basierend auf Spielerposition zurück
	if player and is_instance_valid(player):
		var screen_center = screen_size / 2
		var offset = (player.position - screen_center) * 0.01
		return offset
	return Vector2.ZERO

func show_start_menu():
	in_start_menu = true
	game_running = false
	level_active = false
	menu_selection = 0
	
	# AI Training stoppen
	var ai_controller = get_node("/root/AIController")
	if ai_controller:
		ai_controller.stop_training()
	
	reset_game_state()
	queue_redraw()

func reset_game_state():
	# Alte Objekte entfernen
	for asteroid in asteroids:
		if is_instance_valid(asteroid):
			asteroid.queue_free()
	asteroids.clear()
	
	for bullet in bullets:
		if is_instance_valid(bullet):
			bullet.queue_free()
	bullets.clear()
	
	for bullet in enemy_bullets:
		if is_instance_valid(bullet):
			bullet.queue_free()
	enemy_bullets.clear()
	
	if boss and is_instance_valid(boss):
		boss.queue_free()
	boss = null
	
	if player and is_instance_valid(player):
		player.queue_free()
		player = null
	
	score = 0
	lives = 3
	level = 1
	boss_active = false
	boss_health = 0
	asteroid_speed_multiplier = 1.0
	enemy_asteroids_active = false
	asteroid_acceleration = 0

func start_game():
	in_start_menu = false
	game_running = true
	
	# AI Controller verbinden
	var ai_controller = get_node("/root/AIController")
	if ai_controller:
		ai_controller.connect_to_game(self)
		ai_controller.start_training()
		ai_controller.start_agent_session()
	
	# Spiel zurücksetzen
	reset_game_state()
	
	# Spieler erstellen
	create_player()
	
	start_new_level()

func create_player():
	player = player_scene.new()
	player.position = screen_size / 2
	add_child(player)

func toggle_pause():
	if in_start_menu:
		return
	
	if in_pause_menu:
		in_pause_menu = false
		game_running = true
	else:
		in_pause_menu = true
		game_running = false
		menu_selection = 0
		menu_options = ["RESUME", "RESTART", "MAIN MENU", "QUIT"]
	
	queue_redraw()

func start_new_level():
	print("=== STARTING LEVEL ", level, " ===")
	
	level_active = true
	level_complete = false
	boss_active = false
	boss_health = 0
	level_start_time = Time.get_ticks_msec()
	level_message_timer = 2.0
	
	# Alte Bullets entfernen
	for bullet in bullets:
		if is_instance_valid(bullet):
			bullet.queue_free()
	bullets.clear()
	
	for bullet in enemy_bullets:
		if is_instance_valid(bullet):
			bullet.queue_free()
	enemy_bullets.clear()
	
	# Boss zurücksetzen
	if boss and is_instance_valid(boss):
		boss.queue_free()
		boss = null
	
	update_difficulty()
	
	# Check ob Boss-Level
	if level % 5 == 0:
		start_boss_level()
	else:
		spawn_level_asteroids()
	
	print("Level ", level, " - Asteroids: ", current_asteroids)

func update_difficulty():
	if level % 2 == 0:
		asteroid_speed_multiplier = 1.0 + (level - 1) * 0.3
		print("Speed increased: x", asteroid_speed_multiplier)
	
	base_asteroids = 6 + (level - 1) * 3
	
	if level >= 3 and not enemy_asteroids_active:
		enemy_asteroids_active = true
		print("WARNING: Hunter asteroids activated!")
	
	if base_asteroids > max_level_asteroids:
		base_asteroids = max_level_asteroids
	
	if level >= 3:
		asteroid_acceleration = 0.01 * (level - 2)
		print("Asteroid acceleration: ", asteroid_acceleration)

func start_boss_level():
	print("BOSS LEVEL!")
	boss_active = true
	current_asteroids = 1
	
	boss = boss_scene.new()
	boss.position = Vector2(screen_size.x / 2, -100)
	boss.health = 100 + (level * 20)
	boss_health = boss.health
	boss.speed = 100 + (level * 10)
	add_child(boss)

func spawn_level_asteroids():
	for asteroid in asteroids:
		if is_instance_valid(asteroid):
			asteroid.queue_free()
	asteroids.clear()
	current_asteroids = 0
	
	for i in range(base_asteroids):
		var size_type = get_asteroid_size_type()
		spawn_asteroid(size_type)
		current_asteroids += 1

# Diese Funktion hinzufügen (nach spawn_level_asteroids() oder vor check_collisions()):
func spawn_asteroid_fragment(pos, vel, size_type, rotation_speed = 0.0, make_larger = false):
	var asteroid = asteroid_scene.new()
	asteroid.position = pos
	
	# ALLE ASTEROIDEN GRÖSSER: Basisgrößen erhöhen
	var base_radii = {
		1: 50,  # Large (vorher: 40)
		2: 35,  # Medium (vorher: 25) - WENIGER TEILE: Medium wird nicht mehr gesplittet
		3: 20   # Small (vorher: 15)
	}
	
	var base_speeds = {
		1: 50,
		2: 70,
		3: 90
	}
	
	# Wenn make_larger true ist, noch größer machen
	if make_larger:
		base_radii = {
			1: 60,   # Extra large
			2: 45,   # Extra medium
			3: 30    # Extra small
		}
	
	asteroid.radius = base_radii[size_type]
	asteroid.speed = base_speeds[size_type]
	
	# Score basierend auf Größe setzen
	match size_type:
		1:  # Large
			asteroid.score_value = 20
		2:  # Medium
			asteroid.score_value = 50
		3:  # Small
			asteroid.score_value = 100
	
	asteroid.size_type = size_type
	asteroid.velocity = vel
	asteroid.rotation_speed = rotation_speed
	
	# Zufällige Rotation
	asteroid.rotation = randf_range(0, TAU)
	
	# ROTE ASTEROIDEN STÄRKER ZUM SPIELER: Höhere Chance für Jäger bei Fragmenten
	if enemy_asteroids_active and randf() < 0.2:  # Erhöht auf 20%
		asteroid.is_hunter = true
		asteroid.hunt_speed = 1.2 + (level * 0.05)  # Stärkere Verfolgung
		asteroid.asteroid_color = Color(1, 0.3, 0.3)
		asteroid.rotation_speed *= 2.5  # Schnellere Rotation
	
	add_child(asteroid)
	asteroids.append(asteroid)
	
	# Schwierigkeit anpassen
	var level_speed_boost = (level - 1) * 8
	asteroid.speed += level_speed_boost
	asteroid.speed *= asteroid_speed_multiplier
	
	# ROTE ASTEROIDEN STÄRKER ZUM SPIELER: Extra Geschwindigkeit für Jäger
	if asteroid.is_hunter:
		asteroid.speed *= asteroid.hunt_speed
		# Direkt in Richtung Spieler beschleunigen
		var player = get_node("Player")
		if player and is_instance_valid(player):
			var direction = (player.global_position - asteroid.global_position).normalized()
			asteroid.velocity = direction * asteroid.speed * 1.3  # 30% schneller
	
	print("Spawned fragment: size=", size_type, " speed=", asteroid.speed, " pos=", pos, " larger=", make_larger)

# Diese Funktion hinzufügen (nach spawn_particle() oder am Ende der Klasse):
func handle_asteroid_collisions():
	# Effiziente Kollisionsprüfung mit quadratischen Distanzen
	for i in range(asteroids.size()):
		var asteroid1 = asteroids[i]
		if not is_instance_valid(asteroid1) or asteroid1.is_dying:
			continue
		
		# Nur mit nahen Asteroiden prüfen
		for j in range(i + 1, asteroids.size()):
			var asteroid2 = asteroids[j]
			if not is_instance_valid(asteroid2) or asteroid2.is_dying:
				continue
			
			# Quadratische Distanz für Performance
			var diff = asteroid1.position - asteroid2.position
			var distance_squared = diff.length_squared()
			var min_distance = asteroid1.radius + asteroid2.radius
			var min_distance_squared = min_distance * min_distance
			
			if distance_squared < min_distance_squared:
				# Volle Distanz nur bei tatsächlicher Kollision berechnen
				var distance = sqrt(distance_squared)
				
				# Sicherstellen, dass beide Asteroiden die Methode haben
				if asteroid1.has_method("handle_collision_with") and asteroid2.has_method("handle_collision_with"):
					# Rufe die Kollision auf beiden Seiten auf
					if asteroid1.handle_collision_with(asteroid2):
						# Screen Shake nur bei heftigen Kollisionen
						var relative_speed = (asteroid1.velocity - asteroid2.velocity).length()
						if relative_speed > 80:
							add_screen_shake(relative_speed * 0.008)  # Sehr dezenter Shake
				
				break  # Jeder Asteroid kollidiert nur einmal pro Frame
				
func get_asteroid_size_type():
	var r = randf()
	
	if level < 3:
		return 1
	elif level < 5:
		if r < 0.7: return 1
		else: return 2
	elif level < 7:
		if r < 0.5: return 1
		elif r < 0.8: return 2
		else: return 3
	else:
		if r < 0.4: return 1
		elif r < 0.75: return 2
		else: return 3

func spawn_asteroid(size_type):
	var asteroid = asteroid_scene.new()
	
	var side = randi() % 4
	var margin = 100
	
	match side:
		0: asteroid.position = Vector2(randf_range(margin, screen_size.x - margin), -margin)
		1: asteroid.position = Vector2(screen_size.x + margin, randf_range(margin, screen_size.y - margin))
		2: asteroid.position = Vector2(randf_range(margin, screen_size.x - margin), screen_size.y + margin)
		3: asteroid.position = Vector2(-margin, randf_range(margin, screen_size.y - margin))
	
	asteroid.size_type = size_type
	
	var base_speed = 0
	match size_type:
		1:
			asteroid.radius = 40
			base_speed = 50
			asteroid.score_value = 20
		2:
			asteroid.radius = 25
			base_speed = 70
			asteroid.score_value = 50
		3:
			asteroid.radius = 15
			base_speed = 90
			asteroid.score_value = 100
	
	var level_speed_boost = (level - 1) * 8
	base_speed += level_speed_boost
	asteroid.speed = base_speed * asteroid_speed_multiplier
	
	if enemy_asteroids_active and randf() < 0.05 + (level * 0.015):
		asteroid.is_hunter = true
		asteroid.hunt_speed = 1.0 + (level * 0.05)
	
	var to_center = (screen_size / 2 - asteroid.position).normalized()
	var random_angle = randf_range(-0.5, 0.5)
	var direction = to_center.rotated(random_angle)
	
	if asteroid.is_hunter:
		var to_player = (player.position - asteroid.position).normalized()
		direction = (direction * 0.4 + to_player * 0.6).normalized()
	
	asteroid.velocity = direction * asteroid.speed
	asteroid.rotation_speed = randf_range(-3, 3)
	
	add_child(asteroid)
	asteroids.append(asteroid)

func _process(delta):
	if not game_running:
		return
	
	if level_message_timer > 0:
		level_message_timer -= delta
	
	# Boss Logik
	if boss_active and boss and is_instance_valid(boss):
		if randf() < 0.01 + (level * 0.002):
			boss_shoot()
		
		boss_health = boss.health
		
		if boss.health <= 0:
			boss_defeated()
			return
	
	# Asteroiden beschleunigen
	if asteroid_acceleration > 0 and level_active:
		for asteroid in asteroids:
			if is_instance_valid(asteroid) and asteroid.velocity.length() < 400:
				asteroid.velocity *= (1 + asteroid_acceleration * delta)
	
	# Jäger-Asteroiden
	if enemy_asteroids_active and level_active:
		for asteroid in asteroids:
			if is_instance_valid(asteroid) and asteroid.is_hunter and asteroid.is_inside_tree():
				var to_player = (player.position - asteroid.position).normalized()
				asteroid.velocity = asteroid.velocity.lerp(to_player * asteroid.speed * asteroid.hunt_speed, 0.15 * delta)
	
	# Asteroiden-Kollisionen berechnen (WICHTIGE NEUE ZEILE)
	if asteroids.size() > 1:
		handle_asteroid_collisions()
	
	# Check für Level-Ende
	if level_active and asteroids.size() == 0 and not boss_active and not level_complete:
		complete_level()
		return
	
	# Partikel aktualisieren
	for particle in particles.duplicate():
		particle.age += delta
		particle.position += particle.velocity * delta
		
		if particle.age >= particle.lifetime:
			particles.erase(particle)
	
	# Screen Shake
	if screen_shake_intensity > 0:
		screen_shake_intensity -= screen_shake_decay * delta
	
	check_collisions()
	queue_redraw()

func check_collisions():
	# Spieler mit Asteroiden
	if player and is_instance_valid(player) and player.alive and level_active:
		for asteroid in asteroids.duplicate():
			if is_instance_valid(asteroid) and player.position.distance_to(asteroid.position) < player.radius + asteroid.radius:
				player_destroyed()
				break
	
	# Spieler mit Boss
	if player and is_instance_valid(player) and player.alive and boss_active and boss and is_instance_valid(boss):
		if player.position.distance_to(boss.position) < player.radius + boss.radius:
			player_destroyed()
			return
	
	# Spieler mit Boss-Geschossen
	if player and is_instance_valid(player) and player.alive:
		for bullet in enemy_bullets.duplicate():
			if not is_instance_valid(bullet):
				enemy_bullets.erase(bullet)
				continue
				
			if player.position.distance_to(bullet.position) < player.radius + 3:  # Bullet radius ~3
				player_destroyed()
				bullet.queue_free()
				enemy_bullets.erase(bullet)
				return
	
	# Spieler-Geschosse mit Asteroiden
	for bullet in bullets.duplicate():
		if not is_instance_valid(bullet):
			bullets.erase(bullet)
			continue
			
		for asteroid in asteroids.duplicate():
			if not is_instance_valid(asteroid):
				asteroids.erase(asteroid)
				continue
				
			if bullet.position.distance_to(asteroid.position) < asteroid.radius:
				destroy_asteroid(asteroid, bullet.position)
				bullet.queue_free()
				bullets.erase(bullet)
				
				var bonus = 0
				if asteroid.is_hunter:
					bonus = 75 * level
				
				score += asteroid.score_value + bonus
				current_asteroids -= 1
				
				update_display()
				break
	
	# Spieler-Geschosse mit Boss (NUR Spieler-Geschosse treffen Boss!)
	for bullet in bullets.duplicate():
		if not is_instance_valid(bullet):
			bullets.erase(bullet)
			continue
			
		if boss_active and boss and is_instance_valid(boss):
			var boss_actual_radius = 40
			if bullet.position.distance_to(boss.position) < boss_actual_radius:
				boss.health -= 10
				bullet.queue_free()
				bullets.erase(bullet)
				
				# Score für Treffer
				score += 5
				update_display()
				
				# Boss schlägt zurück bei Treffer
				if randf() < 0.3:
					boss_shoot()
				break



func destroy_asteroid(asteroid, hit_pos):
	if not is_instance_valid(asteroid):
		if asteroids.has(asteroid):
			asteroids.erase(asteroid)
		return
	
	# Minimaler Hit-Feedback
	if asteroid.has_method("take_hit"):
		asteroid.take_hit(hit_pos)
	
	# Score sofort erhöhen
	var bonus = 0
	if asteroid.is_hunter:
		bonus = 75 * level
	
	score += asteroid.score_value + bonus
	current_asteroids -= 1
	update_display()
	
	# Kurze Pause für minimales Feedback
	await get_tree().create_timer(0.03).timeout
	
	# Asteroid zerstören mit minimaler Animation
	if asteroid.has_method("destroy"):
		asteroid.destroy()
	
	# Kleine Asteroiden spawnen (wie original)
	if asteroid.size_type < 3:
		var new_size = asteroid.size_type + 1
		var spawn_count = 2
		
		for i in range(spawn_count):
			var new_asteroid = asteroid_scene.new()
			new_asteroid.position = asteroid.position + Vector2(randf_range(-10, 10), randf_range(-10, 10))
			new_asteroid.size_type = new_size
			new_asteroid.radius = asteroid.radius * 0.6
			new_asteroid.speed = asteroid.speed * 1.3
			
			if asteroid.is_hunter and randf() < 0.2:
				new_asteroid.is_hunter = true
				new_asteroid.hunt_speed = asteroid.hunt_speed * 0.8
			
			match new_size:
				2: new_asteroid.score_value = 50
				3: new_asteroid.score_value = 100
			
			var dir = (new_asteroid.position - hit_pos).normalized().rotated(randf_range(-0.8, 0.8))
			new_asteroid.velocity = dir * new_asteroid.speed
			new_asteroid.rotation_speed = randf_range(-5, 5)
			
			add_child(new_asteroid)
			asteroids.append(new_asteroid)
			current_asteroids += 1
	
	if asteroids.has(asteroid):
		asteroids.erase(asteroid)
		
	var ai_controller = get_node("/root/AIController")
	if ai_controller:
		ai_controller.on_asteroid_destroyed()
	
	# Asteroid wird von seiner eigenen destroy()-Funktion gequeued
	# (nach der minimalen Schrumpf-Animation)
	
func boss_shoot():
	if not boss or not is_instance_valid(boss):
		return
	
	# Boss schießt in Richtung Spieler
	var to_player = (player.position - boss.position).normalized()
	
	# Verschiedene Schusswinkel auf Spieler
	var patterns = [
		[Vector2(0, 1)],  # Gerade nach unten (fallback)
		[to_player],  # Direkt auf Spieler
		[to_player.rotated(-0.2), to_player, to_player.rotated(0.2)],  # Dreifach-Salve
	]
	
	var pattern = patterns[randi() % patterns.size()]
	
	for direction in pattern:
		var boss_bullet = bullet_scene.new()
		boss_bullet.position = boss.position + Vector2(randf_range(-20, 20), 30)
		boss_bullet.velocity = direction.normalized() * 300
		boss_bullet.is_enemy_bullet = true
		add_child(boss_bullet)
		enemy_bullets.append(boss_bullet)  # In separate Liste!

func boss_defeated():
	print("BOSS DEFEATED!")
	
	var boss_bonus = 1000 * (level / 5)
	score += boss_bonus
	print("Boss bonus: +", boss_bonus)
	
	lives += 2
	print("+2 Extra lives!")
	
	if boss and is_instance_valid(boss):
		boss.queue_free()
	boss = null
	boss_active = false
	
	complete_level()

func player_destroyed():
	if not player or not is_instance_valid(player):
		return
	
	# Hit-Feedback auslösen
	if player.has_method("take_hit"):
		player.take_hit()
	
	lives -= 1
	
	if lives <= 0:
		game_over()
		# AI Controller informieren
		var ai_controller = get_node("/root/AIController")
		if ai_controller:
			ai_controller.on_player_destroyed()
	else:
		await get_tree().create_timer(1.0).timeout
		player.position = screen_size / 2
		player.velocity = Vector2.ZERO
		player.rotation = 0
		
		# Respawn mit Feedback
		if player.has_method("respawn"):
			player.respawn()
		else:
			player.alive = true
		
		# Alle Geschosse zurücksetzen
		for bullet in bullets:
			if is_instance_valid(bullet):
				bullet.queue_free()
		bullets.clear()
		
		for bullet in enemy_bullets:
			if is_instance_valid(bullet):
				bullet.queue_free()
		enemy_bullets.clear()
	
	update_display()

func complete_level():
	level_active = false
	level_complete = true
	
	print("Level ", level, " complete!")
	
	var level_bonus = level * 100
	score += level_bonus
	print("Level bonus: +", level_bonus)
	
	if not boss_active and level % 3 == 0:
		lives += 1
		print("Extra life awarded!")
	
	await get_tree().create_timer(2.0).timeout
	
	level += 1
	start_new_level()

func spawn_bullet(pos, direction):
	var bullet = bullet_scene.new()
	bullet.position = pos
	bullet.velocity = direction * 500
	bullets.append(bullet)  # In Spieler-Bullet-Liste
	add_child(bullet)
	
	await get_tree().create_timer(1.0).timeout
	if bullet and bullets.has(bullet):
		if is_instance_valid(bullet):
			bullet.queue_free()
		bullets.erase(bullet)

func game_over():
	game_running = false
	level_active = false
	print("GAME OVER - Final Score: ", score)
	update_display()

func update_display():
	queue_redraw()

# ... (restliche _draw(), _input() und Menü-Funktionen bleiben gleich wie vorher) ...

func _draw():
	# Schwarzer Hintergrund
	draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), Color.BLACK)
	
	# Start-Menü
	if in_start_menu:
		draw_start_menu()
		return
	
	# Pausen-Menü
	if in_pause_menu:
		draw_pause_menu()
		return
		
	# Partikel zeichnen
	for particle in particles:
		var alpha = 1.0 - (particle.age / particle.lifetime)
		draw_circle(particle.position, particle.size, Color(particle.color.r, particle.color.g, particle.color.b, alpha))
	
	# Normales Spiel-HUD
	draw_game_hud()

func draw_start_menu():
	# Titel
	var title = "ASTEROIDS"
	var title_size = 60
	var title_x = screen_size.x/2 - (title.length() * title_size/3)
	draw_string(font, Vector2(title_x, screen_size.y/2 - 100), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color.WHITE)
	
	# Untertitel
	var subtitle = "CLASSIC ARCADE"
	var subtitle_size = 20
	var subtitle_x = screen_size.x/2 - (subtitle.length() * subtitle_size/3)
	draw_string(font, Vector2(subtitle_x, screen_size.y/2 - 40), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, subtitle_size, Color.LIGHT_GRAY)
	
	# Menü-Optionen
	var option_y = screen_size.y/2 + 20
	for i in range(menu_options.size()):
		var option = menu_options[i]
		var option_size = 30
		var option_x = screen_size.x/2 - (option.length() * option_size/4)
		var color = Color.YELLOW if i == menu_selection else Color.WHITE
		
		# Auswahl-Pfeil
		if i == menu_selection:
			draw_string(font, Vector2(option_x - 40, option_y + i * 50), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, option_size, Color.YELLOW)
		
		draw_string(font, Vector2(option_x, option_y + i * 50), option, HORIZONTAL_ALIGNMENT_LEFT, -1, option_size, color)
	
	# Steuerungshinweise
	var controls = [
		"CONTROLS:",
		"WASD / ARROWS - MOVE & ROTATE",
		"SPACE - SHOOT",
		"ESC - PAUSE",
		"ENTER - SELECT"
	]
	
	var controls_y = screen_size.y - 150
	for i in range(controls.size()):
		var control = controls[i]
		var control_size = 16
		var control_x = 20
		var control_color = Color.LIGHT_GRAY if i == 0 else Color.GRAY
		draw_string(font, Vector2(control_x, controls_y + i * 25), control, HORIZONTAL_ALIGNMENT_LEFT, -1, control_size, control_color)

func draw_pause_menu():
	# Halbtransparenter Overlay
	draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), Color(0, 0, 0, 0.7))
	
	# Pause-Titel
	var title = "PAUSED"
	var title_size = 50
	var title_x = screen_size.x/2 - (title.length() * title_size/3)
	draw_string(font, Vector2(title_x, screen_size.y/2 - 100), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color.YELLOW)
	
	# Aktuelle Spiel-Info
	var info = "LEVEL: " + str(level) + "  SCORE: " + str(score) + "  LIVES: " + str(lives)
	var info_size = 20
	var info_x = screen_size.x/2 - (info.length() * info_size/4)
	draw_string(font, Vector2(info_x, screen_size.y/2 - 40), info, HORIZONTAL_ALIGNMENT_LEFT, -1, info_size, Color.WHITE)
	
	# Menü-Optionen
	var option_y = screen_size.y/2 + 20
	for i in range(menu_options.size()):
		var option = menu_options[i]
		var option_size = 30
		var option_x = screen_size.x/2 - (option.length() * option_size/4)
		var color = Color.YELLOW if i == menu_selection else Color.WHITE
		
		if i == menu_selection:
			draw_string(font, Vector2(option_x - 40, option_y + i * 50), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, option_size, Color.YELLOW)
		
		draw_string(font, Vector2(option_x, option_y + i * 50), option, HORIZONTAL_ALIGNMENT_LEFT, -1, option_size, color)

func draw_game_hud():
	# Score
	draw_string(font, Vector2(20, 30), "SCORE: " + str(score))
	
	# Lives
	for i in range(lives):
		var x = screen_size.x - 40 - (i * 30)
		var y = 30
		
		draw_polyline(PackedVector2Array([
			Vector2(x, y - 10),
			Vector2(x - 8, y + 10),
			Vector2(x + 8, y + 10),
			Vector2(x, y - 10)
		]), Color.WHITE, 2.0)
	
	# Level-Anzeige
	var level_text = "LEVEL " + str(level)
	if boss_active:
		level_text = "BOSS " + str(level / 5)
	
	var level_text_width = level_text.length() * 12
	draw_string(font, Vector2(screen_size.x/2 - level_text_width/2, 30), level_text)
	
	# Boss-Gesundheitsbalken
	if boss_active and boss_health > 0:
		var boss_health_width = 300
		var boss_health_height = 15
		var boss_health_x = screen_size.x/2 - boss_health_width/2
		var boss_health_y = 60
		var boss_max_health = 100 + (level * 20)
		var boss_health_fill = (boss_health / boss_max_health) * boss_health_width
		
		draw_rect(Rect2(boss_health_x, boss_health_y, boss_health_width, boss_health_height), Color.DARK_RED)
		draw_rect(Rect2(boss_health_x, boss_health_y, boss_health_fill, boss_health_height), Color.RED)
		draw_string(font, Vector2(boss_health_x + 5, boss_health_y + 12), str(boss_health) + "/" + str(boss_max_health), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	
	# Schwierigkeitsbalken
	if not boss_active:
		var difficulty_bar_width = 200
		var difficulty_bar_height = 8
		var difficulty_bar_x = screen_size.x/2 - difficulty_bar_width/2
		var difficulty_bar_y = 50
		
		var max_difficulty_level = 20
		var current_difficulty = min(1.0, float(level) / max_difficulty_level)
		var difficulty_fill = current_difficulty * difficulty_bar_width
		
		draw_rect(Rect2(difficulty_bar_x, difficulty_bar_y, difficulty_bar_width, difficulty_bar_height), Color.DARK_GRAY)
		
		if current_difficulty < 0.33:
			draw_rect(Rect2(difficulty_bar_x, difficulty_bar_y, difficulty_fill, difficulty_bar_height), Color.GREEN)
		elif current_difficulty < 0.66:
			draw_rect(Rect2(difficulty_bar_x, difficulty_bar_y, difficulty_fill, difficulty_bar_height), Color.YELLOW)
		else:
			draw_rect(Rect2(difficulty_bar_x, difficulty_bar_y, difficulty_fill, difficulty_bar_height), Color.RED)
	
	# Level-Nachricht
	if level_message_timer > 0:
		var message = "LEVEL " + str(level)
		if boss_active:
			message = "BOSS INCOMING!"
		var message_size = 40
		var alpha = min(1.0, level_message_timer * 2)
		draw_string(font, screen_size/2 - Vector2(100, 0), message, HORIZONTAL_ALIGNMENT_LEFT, -1, message_size, Color(1, 1, 1, alpha))
	
	# Asteroiden-Counter
	if level_active and not boss_active:
		var asteroids_left = asteroids.size()
		draw_string(font, Vector2(20, 70), "ASTEROIDS: " + str(asteroids_left))
	
	# Game Over Screen
	if not game_running and not in_start_menu:
		draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), Color(0, 0, 0, 0.7))
		draw_string(font, screen_size/2 - Vector2(150, 20), "GAME OVER")
		draw_string(font, screen_size/2 - Vector2(120, 20) + Vector2(0, 50), "FINAL SCORE: " + str(score))
		draw_string(font, screen_size/2 - Vector2(180, 20) + Vector2(0, 100), "PRESS R TO RESTART")
	
	# Level Complete Anzeige
	if level_complete and not level_active:
		var message = "LEVEL COMPLETE!"
		if boss_active:
			message = "BOSS DEFEATED!"
		draw_string(font, screen_size/2 - Vector2(120, 0), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.YELLOW)
		draw_string(font, screen_size/2 - Vector2(100, 0) + Vector2(0, 40), "GET READY...", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

func _input(event):
	# Start-Menü Navigation
	if in_start_menu:
		if event.is_action_pressed("ui_up"):
			menu_selection = (menu_selection - 1) % menu_options.size()
			queue_redraw()
		
		if event.is_action_pressed("ui_down"):
			menu_selection = (menu_selection + 1) % menu_options.size()
			queue_redraw()
		
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("shoot"):
			match menu_selection:
				0:  # START GAME
					start_game()
				1:  # QUIT
					get_tree().quit()
		
		if event.is_action_pressed("ui_cancel"):
			get_tree().quit()
		
		return
	
	# Pausen-Menü Navigation
	if in_pause_menu:
		if event.is_action_pressed("ui_up"):
			menu_selection = (menu_selection - 1) % menu_options.size()
			queue_redraw()
		
		if event.is_action_pressed("ui_down"):
			menu_selection = (menu_selection + 1) % menu_options.size()
			queue_redraw()
		
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("shoot"):
			match menu_selection:
				0:  # RESUME
					toggle_pause()
				1:  # RESTART
					start_game()
				2:  # MAIN MENU
					show_start_menu()
				3:  # QUIT
					get_tree().quit()
		
		if event.is_action_pressed("ui_cancel"):
			toggle_pause()
		
		return
	
	# Pause-Taste während des Spiels
	if event.is_action_pressed("pause"):
		toggle_pause()
		return
	
	# Game Over Restart
	if not game_running and event.is_action_pressed("restart"):
		start_game()
		return

# Und diese Funktion:
func spawn_particle(pos, velocity, color, size, lifetime):
	var particle = {
		"position": pos,
		"velocity": velocity,
		"color": color,
		"size": size,
		"lifetime": lifetime,
		"age": 0.0
	}
	particles.append(particle)
