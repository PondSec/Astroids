extends Node2D

var velocity = Vector2.ZERO
var rotation_speed = randf_range(-1, 1)
var size_type = 1  # 1=large, 2=medium, 3=small
var radius = 40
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
		asteroid_color = Color(1, 0.3, 0.3)  # Rot für Jäger
		rotation_speed *= 2  # Schnellere Rotation
	queue_redraw()

func _draw():
	rotation += rotation_speed * get_process_delta_time()
	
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
		var distance = radius * (0.7 + sin(angle * 3 + Time.get_ticks_msec() * 0.001) * 0.3)
		points.append(Vector2(cos(angle), sin(angle)) * distance)
	
	# Hauptlinien zeichnen
	draw_polyline(points, draw_color, 2.0)
	
	# Linie schließen
	if points.size() > 0:
		draw_line(points[-1], points[0], draw_color, 2.0)
	
	# Jäger bekommen "Augen" (bleibt retro)
	if is_hunter and not is_dying:
		var eye_offset = Vector2(radius * 0.4, 0).rotated(rotation)
		var eye_color = Color.RED if hit_flash_timer <= 0 else Color(1, 1, 0.8)
		draw_circle(eye_offset.rotated(0.5), 2, eye_color)
		draw_circle(eye_offset.rotated(-0.5), 2, eye_color)

func _process(delta):
	if is_dying:
		death_timer += delta
		# Nur leichte Schrumpf-Animation
		scale *= (1.0 - delta * 3)
		
		if death_timer > 0.3:  # Kurze Animation
			queue_free()
		return
	
	position += velocity * delta
	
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
	
	# Bei großen und mittleren Asteroiden: Mehr und schnellere Splitter erzeugen
	if size_type < 3:  # Nur für large (1) und medium (2)
		# Berechne Anzahl der Splitter basierend auf Größe
		var fragment_count = 2
		if size_type == 1:  # Large -> 2 Medium
			fragment_count = 2
		elif size_type == 2:  # Medium -> 2 Small
			fragment_count = 2
		
		# Splitter mit höherer Geschwindigkeit erzeugen
		for i in range(fragment_count):
			var fragment_size = size_type + 1  # Größentyp erhöhen
			var angle_offset = randf_range(-PI/4, PI/4)  # Zufällige Abweichung
			
			# Basiswinkel berechnen (gleichmäßig verteilt)
			var base_angle = (TAU / fragment_count) * i
			var fragment_angle = base_angle + angle_offset
			
			# Geschwindigkeit erhöhen (je kleiner, desto schneller)
			var speed_multiplier = 1.5 + (3 - fragment_size) * 0.5  # Small wird schneller
			var fragment_velocity = Vector2(cos(fragment_angle), sin(fragment_angle)) * speed * speed_multiplier
			
			# Zusätzlich die aktuelle Geschwindigkeit beibehalten und verstärken
			fragment_velocity += velocity * 1.2
			
			# Position leicht versetzt vom Zentrum
			var spawn_distance = radius * 0.6
			var fragment_position = position + Vector2(cos(fragment_angle), sin(fragment_angle)) * spawn_distance
			
			# Fragment erstellen
			spawn_fragment(fragment_position, fragment_velocity, fragment_size)

func spawn_fragment(pos, vel, new_size_type):
	var game = get_parent()
	if game and game.has_method("spawn_asteroid_fragment"):
		# Rufe die Methode im Haupt-Skript auf, um einen neuen Asteroiden zu erstellen
		game.spawn_asteroid_fragment(pos, vel, new_size_type)

func spawn_dust_particle(hit_pos):
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		# 1-2 kleine weiße Punkte
		for i in range(randi() % 2 + 1):
			var angle = randf_range(0, TAU)
			var particle_pos = hit_pos + Vector2(
				randf_range(-3, 3),
				randf_range(-3, 3)
			)
			
			# Leichte Bewegung weg vom Trefferpunkt
			var particle_velocity = Vector2(cos(angle), sin(angle)) * randf_range(20, 60) + velocity * 0.3
			
			# Einfacher weißer Punkt
			var particle_color = Color.WHITE
			var particle_size = randf_range(1, 2)
			var particle_lifetime = randf_range(0.2, 0.4)
			
			game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)

func spawn_minimal_explosion_particles():
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		# Nur 3-4 Partikel für retro feel
		var particle_count = 3 + size_type  # 4-6 Partikel basierend auf Größe
		
		for i in range(particle_count):
			var angle = randf_range(0, TAU)
			var distance = randf_range(0, radius * 0.5)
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
			
			var particle_size = randf_range(1, 3)
			var particle_lifetime = randf_range(0.3, 0.6)
			
			game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)
