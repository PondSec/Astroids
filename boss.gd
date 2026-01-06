extends Node2D

var velocity = Vector2(0, 1)
var speed = 100
var health = 100
var radius = 40
var movement_timer = 0
var movement_pattern = 0
var move_direction = 1

func _ready():
	queue_redraw()

func _draw():
	# Alien-Mutterschiff Design - komplett schwarz-weiß wie Asteroids
	# Hauptkörper (V-Form wie Raumschiff, aber größer)
	draw_polyline(PackedVector2Array([
		Vector2(-40, 20),
		Vector2(-60, 40),
		Vector2(-40, 60),
		Vector2(40, 60),
		Vector2(60, 40),
		Vector2(40, 20),
		Vector2(0, 0),
		Vector2(-40, 20)
	]), Color.WHITE, 2.0)
	
	# Cockpit (einfacher Kreis)
	draw_arc(Vector2(0, 40), 20, 0, TAU, 12, Color.WHITE, 2.0)
	
	# Details (Linien für Struktur)
	draw_line(Vector2(-30, 60), Vector2(-30, 40), Color.WHITE, 1.5)
	draw_line(Vector2(30, 60), Vector2(30, 40), Color.WHITE, 1.5)
	draw_line(Vector2(-20, 60), Vector2(20, 60), Color.WHITE, 2.0)
	
	# Waffen (einfache Rechtecke)
	draw_line(Vector2(-25, 65), Vector2(-15, 65), Color.WHITE, 3.0)
	draw_line(Vector2(15, 65), Vector2(25, 65), Color.WHITE, 3.0)
	draw_line(Vector2(-5, 65), Vector2(5, 65), Color.WHITE, 3.0)

func _process(delta):
	movement_timer += delta
	
	# Bewegungsmuster
	if movement_timer > 1.0:
		movement_timer = 0
		movement_pattern = randi() % 3
	
	match movement_pattern:
		0:  # Horizontal hin und her
			velocity.x = move_direction * 0.8
			if position.x < 100:
				move_direction = 1
			elif position.x > get_viewport().size.x - 100:
				move_direction = -1
		1:  # Wellenbewegung
			velocity.x = sin(Time.get_ticks_msec() * 0.001) * 0.6
		2:  # Kreisförmig
			var time = Time.get_ticks_msec() * 0.0005
			velocity.x = cos(time) * 0.7
			velocity.y = 0.2 + sin(time) * 0.3
	
	# Vorwärtsbewegung
	velocity.y = 0.3
	
	position += velocity * speed * delta
	
	# Nicht zu tief fliegen lassen
	if position.y > get_viewport().size.y * 0.3:
		position.y = get_viewport().size.y * 0.3
	
	queue_redraw()
