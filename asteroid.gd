extends Node2D

var velocity = Vector2.ZERO
var rotation_speed = randf_range(-1, 1)
var size_type = 1  # 1=large, 2=medium, 3=small
# ALLE ASTEROIDEN GRÖSSER: Radius für alle Größen erhöht
var radius = 50  # Vorher: 40
var speed = 50
var score_value = 20

# Schwierigkeits-Eigenschaften
var is_hunter = false
var hunt_speed = 1.0
var asteroid_color = Color.WHITE

# Minimaler Feedback
var hit_flash_timer = 0.0
var hit_flash_duration = 0.15
var is_dying = false
var death_timer = 0.0

func _ready():
	if is_hunter:
		# ROTE AUGEN WEG: Einheitliche Farbe für Jäger-Asteroiden
		asteroid_color = Color(1, 0.3, 0.3)  # Rot für Jäger
		rotation_speed *= 2  # Schnellere Rotation
	queue_redraw()

func _draw():
	# KEINE ROTATION MEHR HIER! Wird jetzt in _process() gehandelt
	
	# Sehr subtiler Hit-Flash
	var draw_color = asteroid_color
	if hit_flash_timer > 0:
		# Nur ein kurzer, heller Blitz
		var flash = sin(hit_flash_timer * 40) > 0
		if flash:
			draw_color = Color(1, 1, 1)  # Kurz komplett weiß
		else:
			draw_color = asteroid_color
	
	# Einfache polygonale Asteroiden-Form (wie original)
	var points = PackedVector2Array()
	var num_points = 8
	
	for i in range(num_points):
		var angle = (TAU / num_points) * i
		# ALLE ASTEROIDEN GRÖSSER: Größere Variation im Radius
		var distance = radius * (0.75 + sin(angle * 3 + Time.get_ticks_msec() * 0.001) * 0.25)
		points.append(Vector2(cos(angle), sin(angle)) * distance)
	
	# Hauptlinien zeichnen
	# ALLE ASTEROIDEN GRÖSSER: Dickere Linien
	draw_polyline(points, draw_color, 3.0)
	
	# Linie schließen
	if points.size() > 0:
		draw_line(points[-1], points[0], draw_color, 3.0)
	
	# ROTE AUGEN WEG: Augen komplett entfernt
	# Keine Augen mehr für Jäger-Asteroiden
	
func _process(delta):
	if is_dying:
		death_timer += delta
		# Nur leichte Schrumpf-Animation
		scale *= (1.0 - delta * 3)
		
		if death_timer > 0.3:  # Kurze Animation
			queue_free()
		return
	
	# Rotation aktualisieren - sicherstellen, dass rotation_speed ein float ist
	if typeof(rotation_speed) == TYPE_FLOAT:
		rotation += rotation_speed * delta
	else:
		# Fallback: rotation_speed auf 0 setzen, wenn es kein float ist
		rotation_speed = 0.0
	
	position += velocity * delta
	
	# ROTE ASTEROIDEN STÄRKER ZUM SPIELER: Verfolgungslogik
	if is_hunter:
		var player = get_parent().get_node("Player")
		if player and is_instance_valid(player):
			var direction_to_player = (player.global_position - global_position).normalized()
			# Stärkeres Anziehen zum Spieler
			velocity = velocity.move_toward(direction_to_player * speed * 1.5, delta * 80)
	
	# Timer aktualisieren
	if hit_flash_timer > 0:
		hit_flash_timer -= delta * 3  # Sehr schnell
	
	# Bildschirmrand wrap-around
	var screen_size = get_viewport().size
	if position.x < -50: position.x = screen_size.x + 50
	if position.x > screen_size.x + 50: position.x = -50
	if position.y < -50: position.y = screen_size.y + 50
	if position.y > screen_size.y + 50: position.y = -50
	
	queue_redraw()
	
func take_hit(hit_pos):
	# Minimaler Flash-Effekt
	hit_flash_timer = hit_flash_duration
	
	# 1-2 kleine Staubpartikel (wie beim Spieler-Schießen)
	spawn_dust_particle(hit_pos)
	
	return true

func destroy():
	if is_dying:
		return
	
	is_dying = true
	death_timer = 0
	
	# Explosionspartikel mit mehr Schwung
	spawn_minimal_explosion_particles()
	
	# WENIGER TEILE: Nur bei großen Asteroiden splitten, nicht bei mittleren
	if size_type == 1:  # Nur für large (nicht mehr für medium)
		# WENIGER TEILE: Nur 2 Splitter statt mehrerer
		var fragment_count = 2
		
		# Splitter mit höherer Geschwindigkeit erzeugen
		for i in range(fragment_count):
			var fragment_size = size_type + 1  # Größentyp erhöhen
			var angle_offset = randf_range(-PI/3, PI/3)  # Mehr Variation
			
			# Basiswinkel berechnen (gleichmäßig verteilt)
			var base_angle = (TAU / fragment_count) * i
			var fragment_angle = base_angle + angle_offset
			
			# Geschwindigkeit erhöhen
			var speed_multiplier = 1.5
			var fragment_velocity = Vector2(cos(fragment_angle), sin(fragment_angle)) * speed * speed_multiplier
			
			# Zusätzlich die aktuelle Geschwindigkeit beibehalten
			fragment_velocity += velocity * 1.2
			
			# Position leicht versetzt vom Zentrum
			var spawn_distance = radius * 0.7  # Größerer Abstand für größere Teile
			var fragment_position = position + Vector2(cos(fragment_angle), sin(fragment_angle)) * spawn_distance
			
			# Fragment erstellen
			spawn_fragment(fragment_position, fragment_velocity, fragment_size)

func spawn_fragment(pos, vel, new_size_type):
	var game = get_parent()
	if game and game.has_method("spawn_asteroid_fragment"):
		# ALLE ASTEROIDEN GRÖSSER: Größere Fragmente erzeugen
		game.spawn_asteroid_fragment(pos, vel, new_size_type, true)  # true = größer

func spawn_dust_particle(hit_pos):
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		# 1-2 kleine weiße Punkte
		for i in range(randi() % 2 + 1):
			var angle = randf_range(0, TAU)
			var particle_pos = hit_pos + Vector2(
				randf_range(-4, 4),  # Größere Variation
				randf_range(-4, 4)
			)
			
			# Leichte Bewegung weg vom Trefferpunkt
			var particle_velocity = Vector2(cos(angle), sin(angle)) * randf_range(20, 60) + velocity * 0.3
			
			# Einfacher weißer Punkt
			var particle_color = Color.WHITE
			var particle_size = randf_range(1.5, 3)  # Größere Partikel
			var particle_lifetime = randf_range(0.2, 0.4)
			
			game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)

func spawn_minimal_explosion_particles():
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		# Weniger Partikel für retro feel
		var particle_count = 2 + size_type  # 3-4 Partikel basierend auf Größe
		
		for i in range(particle_count):
			var angle = randf_range(0, TAU)
			var distance = randf_range(0, radius * 0.6)
			var particle_pos = position + Vector2(cos(angle), sin(angle)) * distance
			
			# Leichte Explosionsbewegung
			var explosion_power = 40 + size_type * 20
			var particle_velocity = Vector2(cos(angle), sin(angle)) * randf_range(explosion_power * 0.5, explosion_power) + velocity * 0.2
			
			# Einfache weiße/gelbe Punkte
			var particle_color
			if randf() < 0.3:
				particle_color = Color(1, 0.9, 0.5)  # Leicht gelblich
			else:
				particle_color = Color.WHITE
			
			var particle_size = randf_range(2, 4)  # Größere Partikel
			var particle_lifetime = randf_range(0.3, 0.6)
			
			game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)
			
func handle_collision_with(other_asteroid):
	if is_dying or other_asteroid.is_dying:
		return
	
	# Berechne Kollisionsvektor
	var collision_vector = position - other_asteroid.position
	var distance = collision_vector.length()
	
	if distance <= 0:
		return
	
	var normal = collision_vector.normalized()
	var relative_velocity = velocity - other_asteroid.velocity
	
	# Nur wenn sich Objekte aufeinander zubewegen
	if relative_velocity.dot(normal) > 0:
		return
	
	# Elastische Kollision (Impulserhaltung)
	var mass1 = radius * radius  # Masse proportional zur Fläche
	var mass2 = other_asteroid.radius * other_asteroid.radius
	
	# Elastizitätsfaktor (0.5-0.9 für realistische Abpraller)
	var elasticity = 0.85
	
	# Geschwindigkeiten entlang der Kollisionsnormale
	var v1n = velocity.dot(normal)
	var v2n = other_asteroid.velocity.dot(normal)
	
	# Neue Geschwindigkeiten nach Kollision
	var new_v1n = ((mass1 - elasticity * mass2) * v1n + (1 + elasticity) * mass2 * v2n) / (mass1 + mass2)
	var new_v2n = ((mass2 - elasticity * mass1) * v2n + (1 + elasticity) * mass1 * v1n) / (mass1 + mass2)
	
	# Geschwindigkeiten aktualisieren
	velocity = velocity - normal * (v1n - new_v1n)
	other_asteroid.velocity = other_asteroid.velocity - normal * (v2n - new_v2n)
	
	# Auseinander schieben (verhindert Kleben)
	var overlap = (radius + other_asteroid.radius) - distance
	if overlap > 0:
		var separation = normal * (overlap * 0.5)
		position += separation
		other_asteroid.position -= separation
	
	# Sehr dezente Partikel nur bei heftigen Kollisionen
	spawn_collision_particles(position, normal, relative_velocity.length())
	
	return true

func spawn_collision_particles(collision_pos, normal, collision_speed):
	# Nur Partikel spawnen, wenn Kollision stark genug ist
	if collision_speed < 30:
		return
	
	var game = get_parent()
	if not game or not game.has_method("spawn_particle"):
		return
	
	# Wenige, dezente Partikel (1-2)
	var particle_count = 1 + int(collision_speed / 60)
	particle_count = min(particle_count, 2)  # Maximal 2 Partikel
	
	for i in range(particle_count):
		# Reflektionsrichtung basierend auf Kollisionsnormale
		var angle_offset = randf_range(-0.3, 0.3)
		var direction = normal.reflect(Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)))
		
		var particle_pos = collision_pos + normal * randf_range(-3, 3)
		
		# Sehr dezente Geschwindigkeit
		var particle_speed = collision_speed * 0.1 + randf_range(5, 20)
		var particle_velocity = direction * particle_speed + velocity * 0.1
		
		# Sehr dezente Farben (Grautöne)
		var gray_value = randf_range(0.6, 0.9)
		var particle_color = Color(gray_value, gray_value, gray_value, 0.8)
		
		# Größere Partikel
		var particle_size = randf_range(1.5, 2.5)
		
		# Kurze Lebensdauer
		var particle_lifetime = randf_range(0.2, 0.4)
		
		game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)
