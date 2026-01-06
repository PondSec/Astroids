extends Node2D

var velocity = Vector2.ZERO
var rotation_speed = 5
var thrust_power = 400.0
var max_speed = 450.0
var friction = 0.99
var alive = true
var radius = 10
var can_shoot = true
var shoot_cooldown = 0.2

# Feedback-Variablen
var hit_flash_timer = 0.0
var hit_flash_duration = 0.3
var invincible_timer = 0.0
var invincible_duration = 1.5
var particle_timer = 0.0
var shake_intensity = 0.0
var shake_decay = 5.0

# Triebwerk-Effekte
var engine_particle_timer = 0.0
var engine_particle_interval = 0.05

func _ready():
	queue_redraw()

func _draw():
	if not alive:
		return
	
	# Hit-Flash Effekt
	var draw_color = Color.WHITE
	if hit_flash_timer > 0:
		var flash_intensity = sin(hit_flash_timer * 50) * 0.7 + 0.3
		draw_color = Color(1, flash_intensity, flash_intensity)
	
	# Unsichtbarkeit während Invincibility
	var alpha = 1.0
	if invincible_timer > 0:
		alpha = 0.3 + sin(invincible_timer * 20) * 0.3
	
	if alpha > 0.1:  # Nur zeichnen wenn nicht komplett unsichtbar
		# Raumschiff im originalen Asteroids-Stil
		draw_polyline(PackedVector2Array([
			Vector2(0, -15),    # Nase
			Vector2(-10, 10),   # Linke Ecke
			Vector2(0, 5),      # Mitte hinten
			Vector2(10, 10),    # Rechte Ecke
			Vector2(0, -15)     # Zurück zur Nase
		]), draw_color, 2.0, alpha)
		
		# Triebwerk wenn gedrückt
		if (Input.is_action_pressed("thrust") or Input.is_action_pressed("thrust_wasd")) and alive:
			var flame_length = 15 + sin(Time.get_ticks_msec() * 0.01) * 5
			# Flammenfarbe variieren
			var flame_color = Color(1, 0.8, 0.3) if hit_flash_timer <= 0 else Color(1, 0.3, 0.1)
			draw_polyline(PackedVector2Array([
				Vector2(-5, 10),
				Vector2(0, 10 + flame_length),
				Vector2(5, 10)
			]), flame_color, 2.0, alpha * 0.8)
			
			# Zusätzliche Flammeneffekte
			var flicker = sin(Time.get_ticks_msec() * 0.02) * 2
			draw_line(Vector2(-3, 10), Vector2(-3, 10 + flame_length * 0.7 + flicker), Color(1, 1, 0.5), 1.0, alpha * 0.6)
			draw_line(Vector2(3, 10), Vector2(3, 10 + flame_length * 0.7 + flicker), Color(1, 1, 0.5), 1.0, alpha * 0.6)
	
	# Hit-Feedback Kreis
	if hit_flash_timer > 0:
		var circle_alpha = hit_flash_timer / hit_flash_duration
		draw_arc(Vector2.ZERO, radius * 1.5, 0, TAU, 16, Color(1, 0.3, 0.1, circle_alpha * 0.5), 2.0)

func _process(delta):
	if not alive:
		return
	
	# Timer aktualisieren
	if hit_flash_timer > 0:
		hit_flash_timer -= delta
	
	if invincible_timer > 0:
		invincible_timer -= delta
	
	if particle_timer > 0:
		particle_timer -= delta
	
	if shake_intensity > 0:
		shake_intensity -= shake_decay * delta
		# Screen Shake auf Kamera anwenden (wenn vorhanden)
		apply_screen_shake()
	
	# Triebwerk-Partikel
	engine_particle_timer += delta
	if (Input.is_action_pressed("thrust") or Input.is_action_pressed("thrust_wasd")) and engine_particle_timer >= engine_particle_interval:
		engine_particle_timer = 0
		if particle_timer <= 0:  # Nur wenn nicht kürzlich getroffen
			spawn_engine_particle()
	
	# Rotation (beide Steuerungsmethoden)
	if Input.is_action_pressed("rotate_left") or Input.is_action_pressed("rotate_left_wasd"):
		rotation -= rotation_speed * delta
	if Input.is_action_pressed("rotate_right") or Input.is_action_pressed("rotate_right_wasd"):
		rotation += rotation_speed * delta
	
	# Schub (beide Steuerungsmethoden)
	var thrusting = false
	if Input.is_action_pressed("thrust") or Input.is_action_pressed("thrust_wasd"):
		thrusting = true
		var thrust_vector = Vector2(0, -1).rotated(rotation)
		velocity += thrust_vector * thrust_power * delta
		
		# Geschwindigkeit begrenzen
		if velocity.length() > max_speed:
			velocity = velocity.normalized() * max_speed
	
	# Reibung
	velocity *= friction
	
	# Bewegen (mit Screen Shake)
	var move_offset = Vector2.ZERO
	if shake_intensity > 0:
		move_offset = Vector2(
			randf_range(-shake_intensity, shake_intensity),
			randf_range(-shake_intensity, shake_intensity)
		)
	
	position += (velocity * delta) + move_offset
	
	# Bildschirmrand wrap-around
	var screen_size = get_viewport().size
	if position.x < -radius: position.x = screen_size.x + radius
	if position.x > screen_size.x + radius: position.x = -radius
	if position.y < -radius: position.y = screen_size.y + radius
	if position.y > screen_size.y + radius: position.y = -radius
	
	# Schießen
	if Input.is_action_pressed("shoot") and can_shoot and alive:
		shoot()
	
	queue_redraw()

func shoot():
	if not can_shoot or not alive:
		return
	
	var game = get_parent()
	var bullet_direction = Vector2(0, -1).rotated(rotation)
	var bullet_pos = position + bullet_direction * 20
	
	game.spawn_bullet(bullet_pos, bullet_direction)
	
	# Schuss-Feedback
	spawn_shoot_particle()
	
	can_shoot = false
	await get_tree().create_timer(shoot_cooldown).timeout
	can_shoot = true

func take_hit():
	if invincible_timer > 0:
		return false  # Kann nicht getroffen werden während Invincibility
	
	alive = false
	hit_flash_timer = hit_flash_duration
	invincible_timer = invincible_duration
	shake_intensity = 8.0
	particle_timer = 0.5  # Verhindert Partikel-Spawning direkt nach Treffer
	
	# Explosionspartikel
	spawn_explosion_particles()
	
	# Screen Shake verstärken
	var game = get_parent()
	if game and game.has_method("add_screen_shake"):
		game.add_screen_shake(10.0)
	
	return true

func apply_screen_shake():
	# Diese Funktion könnte auf eine Kamera-Komponente zugreifen
	# Für ein einfaches Implementierung zeichnen wir einen Shake-Effekt
	pass

func spawn_engine_particle():
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		var particle_pos = position + Vector2(0, 1).rotated(rotation) * 15
		var particle_velocity = velocity * 0.5 + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		var particle_color = Color(1, 0.8, 0.3, 0.7)
		var particle_size = randf_range(1, 3)
		var particle_lifetime = randf_range(0.2, 0.4)
		game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)

func spawn_shoot_particle():
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		var particle_pos = position + Vector2(0, -1).rotated(rotation) * 25
		var particle_velocity = Vector2(0, -1).rotated(rotation) * 100 + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		var particle_color = Color(1, 1, 0.8, 0.9)
		var particle_size = randf_range(2, 4)
		var particle_lifetime = randf_range(0.1, 0.3)
		game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)

func spawn_explosion_particles():
	var game = get_parent()
	if game and game.has_method("spawn_particle"):
		for i in range(12):
			var angle = randf_range(0, TAU)
			var distance = randf_range(0, radius)
			var particle_pos = position + Vector2(cos(angle), sin(angle)) * distance
			var particle_velocity = Vector2(cos(angle), sin(angle)) * randf_range(50, 200) + velocity * 0.5
			
			# Farbverlauf von weiß über gelb zu rot
			var color_lerp = randf()
			var particle_color
			if color_lerp < 0.3:
				particle_color = Color(1, 1, 1, 0.9)  # Weiß
			elif color_lerp < 0.7:
				particle_color = Color(1, 0.8, 0.2, 0.8)  # Gelb
			else:
				particle_color = Color(1, 0.3, 0.1, 0.7)  # Rot
			
			var particle_size = randf_range(3, 6)
			var particle_lifetime = randf_range(0.4, 0.8)
			game.spawn_particle(particle_pos, particle_velocity, particle_color, particle_size, particle_lifetime)

# Zusätzliche Funktion für Respawn
func respawn():
	alive = true
	velocity = Vector2.ZERO
	rotation = 0
	invincible_timer = 2.0  # Längere Invincibility nach Respawn
	queue_redraw()
