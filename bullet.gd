extends Node2D

var velocity = Vector2.ZERO
var lifetime = 1.0
var age = 0.0
var is_enemy_bullet = false  # Für Boss-Laser

func _ready():
	queue_redraw()

func _draw():
	# Einfacher Punkt als Geschoss (wie im Original Asteroids)
	if is_enemy_bullet:
		# Rot für Boss/Gegner
		draw_circle(Vector2.ZERO, 3, Color.RED)
		# Optional: Kleiner leuchtender Kern
		draw_circle(Vector2.ZERO, 1, Color(1, 0.8, 0.8))
	else:
		# Weiß für Spieler
		draw_circle(Vector2.ZERO, 3, Color.WHITE)
		# Optional: Kleiner leuchtender Kern
		draw_circle(Vector2.ZERO, 1, Color(1, 1, 1, 0.8))

func _process(delta):
	position += velocity * delta
	age += delta
	
	if age > lifetime:
		queue_free()
	
	var screen_size = get_viewport().size
	if position.x < 0: position.x = screen_size.x
	if position.x > screen_size.x: position.x = 0
	if position.y < 0: position.y = screen_size.y
	if position.y > screen_size.y: position.y = 0
	
	queue_redraw()
